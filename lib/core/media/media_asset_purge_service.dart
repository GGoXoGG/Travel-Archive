import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../operations/patch5_operation_store.dart';
import '../operations/reversible_operation.dart';
import '../utils/id_generator.dart';
import 'media_reference_store.dart';
import 'media_trash_service.dart';

/// Permanently reclaims only assets that have already been moved to Trash and
/// whose *current* relationship count is zero.  The service deliberately does
/// not infer ownership from a filename and never touches external paths.
///
/// This is an explicit maintenance action.  Retention expiry merely makes an
/// entry eligible; it never triggers background deletion on its own.
class MediaAssetPurgeService {
  final AppDatabase _db;
  final Patch5OperationStore _operations;
  final MediaReferenceStore _references;
  final MediaTrashService _trash;
  final OperationCoordinator _coordinator;
  final DateTime Function() _clock;

  MediaAssetPurgeService({
    required AppDatabase database,
    required Patch5OperationStore operations,
    required MediaReferenceStore references,
    required MediaTrashService trash,
    OperationCoordinator? coordinator,
    DateTime Function()? clock,
  }) : _db = database,
       _operations = operations,
       _references = references,
       _trash = trash,
       _coordinator = coordinator ?? OperationCoordinator(),
       _clock = clock ?? DateTime.now;

  /// Permanently deletes the application Trash directory represented by an
  /// expired entry.  Every file mentioned by the entry must have a catalogue
  /// row in `trashed` state with zero live references.  Unknown files are
  /// uncertain and are intentionally retained.
  Future<OperationResult<int>> purgeExpiredTrashEntry(
    String trashEntryId, {
    bool allowBeforeExpiry = false,
  }) {
    final operationId = IdGenerator.uuid();
    final normalized = trashEntryId.trim();
    if (normalized.isEmpty) {
      return Future.value(
        OperationRejected(
          operationId: operationId,
          reason: 'A Trash entry id is required.',
        ),
      );
    }
    return _coordinator.run(
      key: 'purge-media-trash:$normalized',
      operationId: operationId,
      resources: <String>['data-plane/media-trash:$normalized'],
      action: () =>
          _purge(normalized, operationId, allowBeforeExpiry: allowBeforeExpiry),
    );
  }

  Future<OperationResult<int>> _purge(
    String trashEntryId,
    String operationId, {
    required bool allowBeforeExpiry,
  }) async {
    final entry = await _db
        .customSelect(
          '''SELECT operation_id, snapshot_json, purge_after, restored_at
         FROM patch5_trash_entries WHERE id = ? LIMIT 1''',
          variables: [Variable.withString(trashEntryId)],
        )
        .getSingleOrNull();
    if (entry == null) {
      return OperationRejected(
        operationId: operationId,
        reason: 'This Trash entry no longer exists.',
      );
    }
    if (entry.readNullable<int>('restored_at') != null) {
      return OperationRejected(
        operationId: operationId,
        reason: 'Restored content cannot be purged from Trash.',
      );
    }
    if (!allowBeforeExpiry &&
        entry.read<int>('purge_after') > _clock().millisecondsSinceEpoch) {
      return OperationRejected(
        operationId: operationId,
        reason: 'This Trash entry is still within its Undo retention period.',
      );
    }

    final files = _assetFiles(entry.read<String>('snapshot_json'));
    if (files == null) {
      return OperationRejected(
        operationId: operationId,
        reason: 'Trash media could not be safely verified.',
      );
    }
    final staged = await _trash.verifyPurgeFiles(
      operationId: entry.read<String>('operation_id'),
      files: files,
    );
    if (!staged.isSafe) {
      return staged.requiresRecovery
          ? OperationFailed(
              operationId: operationId,
              safeMessage: 'Trash media needs recovery before deletion.',
              recoveryRequired: true,
            )
          : OperationRejected(
              operationId: operationId,
              reason: 'Trash media could not be safely verified.',
            );
    }
    final paths = files
        .map((file) => file.originalPath)
        .toSet()
        .toList(growable: false);
    final verification = paths.isEmpty
        ? null
        : await _references.verifyPurgeCandidates(paths);
    if (verification != null && !verification.isSafe) {
      return OperationRejected(
        operationId: operationId,
        reason: verification.safeMessage,
      );
    }

    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'media_purge',
        idempotencyKey: 'purge-media-trash:$trashEntryId',
        payload: {
          'trashEntryId': trashEntryId,
          'sourceOperationId': entry.read<String>('operation_id'),
          'paths': paths,
          'files': [for (final file in files) file.toJson()],
        },
      );
      // The journal survives a process death even if this SQLite transaction
      // rolls back. The transaction serializes reference changes; it does NOT
      // make physical deletion atomic with SQLite.
      await _db.transaction(() async {
        final current = await _references.verifyPurgeCandidates(paths);
        if (!current.isSafe) throw StateError('Purge references changed');
        await _trash.purge(entry.read<String>('operation_id'));
        await _operations.mark(operationId, Patch5OperationState.filesStaged);
        await _references.markPurged(current.primaryPaths);
        await _db.customStatement(
          'DELETE FROM patch5_trash_entries WHERE id = ?',
          [trashEntryId],
        );
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      await _operations.mark(operationId, Patch5OperationState.purged);
      return OperationSuccess(
        operationId: operationId,
        value: verification?.primaryPaths.length ?? 0,
      );
    } catch (_) {
      if (databaseCommitted) {
        // Physical deletion and catalogue/Trash publication already committed.
        // A late terminal-journal write is completion work, not user failure.
        return OperationSuccess(
          operationId: operationId,
          value: verification?.primaryPaths.length ?? 0,
        );
      }
      // Files may already be gone while the DB checkpoint was not written.
      // Recovery can deterministically re-run `markPurged` because it is
      // idempotent; no original or externally owned file is ever recreated.
      await _operations.mark(
        operationId,
        Patch5OperationState.recoveryRequired,
        errorCode: 'media_purge_checkpoint_failed',
      );
      return OperationFailed(
        operationId: operationId,
        safeMessage: 'Media could not be permanently cleaned up yet.',
        recoveryRequired: true,
      );
    }
  }

  List<MediaTrashFile>? _assetFiles(String snapshotJson) {
    try {
      final decoded = (jsonDecode(snapshotJson) as Map).cast<String, Object?>();
      final rawFiles = decoded['files'];
      if (rawFiles is! List) return null;
      final files = <MediaTrashFile>[];
      for (final raw in rawFiles) {
        if (raw is! Map) return null;
        final json = raw.cast<String, Object?>();
        final original = json['originalPath'];
        final staged = json['trashPath'];
        if (original is! String ||
            original.trim().isEmpty ||
            staged is! String ||
            staged.trim().isEmpty) {
          return null;
        }
        files.add(
          MediaTrashFile(
            originalPath: original.trim(),
            trashPath: staged.trim(),
          ),
        );
      }
      return files;
    } catch (_) {
      return null;
    }
  }
}
