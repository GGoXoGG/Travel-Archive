import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/app_database.dart';
import '../operations/patch5_operation_store.dart';
import '../operations/reversible_operation.dart';
import '../utils/id_generator.dart';
import 'media_reference_store.dart';
import 'media_trash_service.dart';

/// Reclaims application-owned media after its final durable owner disappears.
///
/// The shared media catalogue is the fast ownership graph. Live legacy rows
/// and unexpired Trash snapshots are checked as a conservative second source
/// before a file is staged, so an incremental backfill can never become data
/// loss. Physical deletion is journaled and recoverable across process death.
class MediaOrphanReclamationService {
  MediaOrphanReclamationService({
    required AppDatabase database,
    required Patch5OperationStore operations,
    required MediaReferenceStore references,
    required MediaTrashService trash,
    OperationCoordinator? coordinator,
    Future<Directory> Function()? documentsDirectoryProvider,
    DateTime Function()? clock,
  }) : _db = database,
       _operations = operations,
       _references = references,
       _trash = trash,
       _coordinator = coordinator ?? OperationCoordinator(),
       _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final Patch5OperationStore _operations;
  final MediaReferenceStore _references;
  final MediaTrashService _trash;
  final OperationCoordinator _coordinator;
  final Future<Directory> Function() _documentsDirectoryProvider;
  final DateTime Function() _clock;

  Future<OperationResult<int>> reclaimUnownedAssets() {
    final operationId = IdGenerator.uuid();
    return _coordinator.run(
      key: 'reclaim-unowned-media',
      operationId: operationId,
      resources: const <String>['data-plane/media-orphan-reclamation'],
      action: () => _reclaim(operationId),
    );
  }

  Future<OperationResult<int>> _reclaim(String operationId) async {
    final documents = await _documentsDirectoryProvider();
    final protectedPaths = await _protectedPaths();
    final rows = await _db.customSelect('''
      SELECT a.id, a.original_path
      FROM patch5_media_assets AS a
      LEFT JOIN patch5_media_references AS r ON r.asset_id = a.id
      WHERE a.state = 'active'
      GROUP BY a.id
      HAVING COUNT(r.asset_id) = 0
      ORDER BY a.updated_at ASC, a.id ASC
    ''').get();

    final originalPaths = <String>[];
    final allPaths = <String?>[];
    for (final row in rows) {
      final original = row.read<String>('original_path').trim();
      if (!_isAppMediaPath(documents, original) ||
          protectedPaths.contains(original)) {
        continue;
      }
      final derivatives = await _db
          .customSelect(
            '''SELECT path FROM patch5_media_derivatives
               WHERE asset_id = ? AND state = 'ready' ORDER BY path''',
            variables: [Variable.withString(row.read<String>('id'))],
          )
          .get();
      final derivativePaths = derivatives
          .map((item) => item.read<String>('path').trim())
          .where((path) => path.isNotEmpty)
          .toList(growable: false);
      if (derivativePaths.any(
        (path) =>
            !_isAppMediaPath(documents, path) || protectedPaths.contains(path),
      )) {
        continue;
      }
      originalPaths.add(original);
      allPaths
        ..add(original)
        ..addAll(derivativePaths);
    }

    if (originalPaths.isEmpty) {
      return OperationSuccess(operationId: operationId, value: 0);
    }

    var files = <MediaTrashFile>[];
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'media_orphan_reclaim',
        idempotencyKey: 'reclaim-unowned-media:$operationId',
        payload: <String, Object?>{
          'originalPaths': originalPaths,
          'movePaths': allPaths.whereType<String>().toList(growable: false),
          'files': const <Map<String, Object?>>[],
        },
      );
      files = await _trash.moveToTrash(
        operationId: operationId,
        paths: allPaths,
      );
      await _operations.updatePayload(operationId, <String, Object?>{
        'originalPaths': originalPaths,
        'movePaths': allPaths.whereType<String>().toList(growable: false),
        'files': files.map((file) => file.toJson()).toList(),
      });
      await _operations.mark(operationId, Patch5OperationState.filesStaged);
      await _db.transaction(() async {
        for (final path in originalPaths) {
          await _references.markTrashedByPath(path);
        }
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      await _trash.purge(operationId);
      await _references.markPurged(originalPaths);
      await _operations.mark(operationId, Patch5OperationState.purged);
      return OperationSuccess(
        operationId: operationId,
        value: originalPaths.length,
      );
    } catch (_) {
      if (!databaseCommitted) {
        try {
          await _trash.restore(files, requireEveryFile: false);
          await _operations.mark(
            operationId,
            Patch5OperationState.failed,
            errorCode: 'media_orphan_reclaim_rolled_back',
          );
          return OperationFailed(
            operationId: operationId,
            safeMessage: 'Unused media could not be cleaned up safely.',
          );
        } catch (_) {
          // Recovery owns the staged file set recorded in the journal.
        }
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.recoveryRequired,
        errorCode: 'media_orphan_reclaim_recovery_required',
      );
      return OperationFailed(
        operationId: operationId,
        safeMessage: 'Unused media cleanup requires recovery.',
        recoveryRequired: true,
      );
    }
  }

  Future<Set<String>> _protectedPaths() async {
    final protected = <String>{};
    void addRows(List<QueryRow> rows) {
      for (final row in rows) {
        for (final value in row.data.values) {
          if (value is String && value.trim().isNotEmpty) {
            protected.add(value.trim());
          }
        }
      }
    }

    addRows(
      await _db.customSelect("""SELECT local_path, thumbnail_path FROM photos
          WHERE local_path != ''""").get(),
    );
    addRows(
      await _db.customSelect(
        """SELECT cover_photo_path FROM trips
          WHERE cover_photo_path IS NOT NULL AND cover_photo_path != ''""",
      ).get(),
    );
    for (final tableAndColumn in const <(String, String)>[
      ('travel_book_pages', 'spec_json'),
      ('travel_book_projects', 'source_snapshot_json'),
      ('travel_book_projects', 'editor_state_json'),
    ]) {
      final rows = await _db
          .customSelect(
            'SELECT ${tableAndColumn.$2} FROM ${tableAndColumn.$1} '
            'WHERE ${tableAndColumn.$2} IS NOT NULL',
          )
          .get();
      for (final row in rows) {
        _collectJsonPaths(row.data.values.first, protected);
      }
    }
    final trashRows = await _db
        .customSelect(
          '''SELECT snapshot_json FROM patch5_trash_entries
             WHERE restored_at IS NULL AND purge_after > ?''',
          variables: [Variable.withInt(_clock().millisecondsSinceEpoch)],
        )
        .get();
    for (final row in trashRows) {
      _collectJsonPaths(row.read<String>('snapshot_json'), protected);
    }
    return protected;
  }

  void _collectJsonPaths(Object? raw, Set<String> paths) {
    Object? value = raw;
    if (raw is String) {
      final text = raw.trim();
      if (text.isEmpty) return;
      if (p.isAbsolute(text)) paths.add(text);
      try {
        value = jsonDecode(text);
      } on FormatException {
        return;
      }
    }
    if (value is List) {
      for (final item in value) {
        _collectJsonPaths(item, paths);
      }
    } else if (value is Map) {
      for (final item in value.values) {
        _collectJsonPaths(item, paths);
      }
    }
  }

  bool _isAppMediaPath(Directory documents, String path) {
    final root = p.normalize(p.absolute(documents.path));
    final normalized = p.normalize(p.absolute(path));
    if (!p.isWithin(root, normalized)) return false;
    final relative = p.split(p.relative(normalized, from: root));
    return relative.length == 2 &&
        (relative.first == 'photos' || relative.first == 'thumbs');
  }
}
