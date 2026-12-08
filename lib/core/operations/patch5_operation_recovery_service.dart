import 'dart:convert';

import 'package:drift/drift.dart';

import '../media/media_trash_service.dart';
import '../media/media_reference_store.dart';
import '../database/app_database.dart';
import '../services/status_propagation_service.dart';
import 'patch5_operation_store.dart';

class Patch5RecoveryReport {
  final int completed;
  final int rolledBack;
  final int needsAttention;

  const Patch5RecoveryReport({
    required this.completed,
    required this.rolledBack,
    required this.needsAttention,
  });
}

/// Startup recovery for an operation interrupted by process death. The journal
/// always records the phase boundary before advancing, so recovery either
/// finishes an already-committed DB operation or puts staged files back.
class Patch5OperationRecoveryService {
  final Patch5OperationStore _store;
  final MediaTrashService _mediaTrash;
  final MediaReferenceStore? _mediaReferences;
  final AppDatabase? _database;

  Patch5OperationRecoveryService({
    required Patch5OperationStore store,
    required MediaTrashService mediaTrash,
    MediaReferenceStore? mediaReferences,
    AppDatabase? database,
  }) : _store = store,
       _mediaTrash = mediaTrash,
       _mediaReferences = mediaReferences,
       _database = database;

  Future<Patch5RecoveryReport> recoverInterruptedOperations() async {
    var completed = 0;
    var rolledBack = 0;
    var needsAttention = 0;
    for (final operation in await _store.loadRecoverable()) {
      try {
        if (operation.kind == 'malformed_journal_record') {
          await _store.mark(
            operation.id,
            Patch5OperationState.recoveryRequired,
            errorCode: 'operation_recovery_payload_invalid',
          );
          needsAttention += 1;
          continue;
        }
        if (operation.kind == 'media_purge') {
          final recovered = await _recoverMediaPurge(operation);
          if (recovered) {
            completed += 1;
          } else {
            needsAttention += 1;
          }
          continue;
        }
        if (operation.kind == 'media_orphan_reclaim') {
          final recovered = await _recoverMediaOrphanReclaim(operation);
          if (recovered) {
            completed += 1;
          } else {
            needsAttention += 1;
          }
          continue;
        }
        if (operation.kind == 'status_reconciliation') {
          final recovered = await _recoverStatusReconciliation(operation);
          if (recovered) {
            completed += 1;
          } else {
            needsAttention += 1;
          }
          continue;
        }
        if (operation.kind == 'memory_import') {
          final recovered = await _recoverMemoryImport(operation);
          if (recovered) {
            completed += 1;
          } else {
            rolledBack += 1;
          }
          continue;
        }
        switch (operation.state) {
          case Patch5OperationState.created:
          case Patch5OperationState.prepared:
          case Patch5OperationState.executing:
            await _store.mark(
              operation.id,
              Patch5OperationState.rolledBack,
              errorCode: 'interrupted_before_files',
            );
            rolledBack += 1;
            break;
          case Patch5OperationState.filesStaged:
            final files = _filesFromPayload(operation.payload);
            try {
              if (_isRestore(operation.kind)) {
                await _mediaTrash.returnToTrash(files);
              } else {
                await _mediaTrash.restore(files);
              }
              await _store.mark(
                operation.id,
                Patch5OperationState.failed,
                errorCode: 'recovered_file_rollback',
              );
              rolledBack += 1;
            } catch (_) {
              await _store.mark(
                operation.id,
                Patch5OperationState.recoveryRequired,
                errorCode: 'file_rollback_failed',
              );
              needsAttention += 1;
            }
            break;
          case Patch5OperationState.databaseCommitted:
          case Patch5OperationState.committed:
            await _store.mark(operation.id, Patch5OperationState.completed);
            completed += 1;
            break;
          case Patch5OperationState.undoing:
            // A generic journal cannot safely invent a business inverse. Keep
            // the record visible for deterministic feature recovery instead of
            // pretending that a partially undone operation succeeded.
            await _store.mark(
              operation.id,
              Patch5OperationState.recoveryRequired,
              errorCode: 'interrupted_while_undoing',
            );
            needsAttention += 1;
            break;
          case Patch5OperationState.recoveryRequired:
            needsAttention += 1;
            break;
          case Patch5OperationState.undoPending:
            break;
          case Patch5OperationState.cancelled:
          case Patch5OperationState.rolledBack:
          case Patch5OperationState.completed:
          case Patch5OperationState.undone:
          case Patch5OperationState.recovered:
          case Patch5OperationState.purged:
          case Patch5OperationState.failed:
            break;
        }
      } catch (_) {
        // A malformed journal row is durable attention work, not a reason to
        // skip unrelated file cleanup or another recoverable operation.
        await _store.mark(
          operation.id,
          Patch5OperationState.recoveryRequired,
          errorCode: 'operation_recovery_unexpected_failure',
        );
        needsAttention += 1;
      }
    }
    return Patch5RecoveryReport(
      completed: completed,
      rolledBack: rolledBack,
      needsAttention: needsAttention,
    );
  }

  bool _isRestore(String kind) => kind.endsWith('_restore');

  /// A gallery import commits one complete memory at a time. Process death can
  /// therefore never leave half a memory, but it can leave a truthful partial
  /// import. Preserve completed groups, make the journal terminal, and let the
  /// Import History surface offer the same guarded undo as a normal result.
  Future<bool> _recoverMemoryImport(Patch5OperationRecord operation) async {
    final rawMemories = operation.payload['importedMemories'];
    final importedCount = rawMemories is List ? rawMemories.length : 0;
    if (importedCount == 0) {
      await _store.mark(
        operation.id,
        Patch5OperationState.cancelled,
        errorCode: 'memory_import_interrupted_before_commit',
      );
      return false;
    }
    final payload = Map<String, Object?>.from(operation.payload)
      ..['cancelled'] = true
      ..['partial'] = true
      ..['terminal'] = true
      ..['completedAt'] = DateTime.now().toUtc().toIso8601String();
    await _store.updatePayload(operation.id, payload);
    await _store.mark(
      operation.id,
      Patch5OperationState.completed,
      errorCode: 'memory_import_interrupted_partial',
    );
    return true;
  }

  List<MediaTrashFile> _filesFromPayload(Map<String, Object?> payload) {
    final raw = payload['files'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => MediaTrashFile.fromJson(item.cast<String, Object?>()))
        .toList(growable: false);
  }

  Future<bool> _recoverMediaPurge(Patch5OperationRecord operation) async {
    final references = _mediaReferences;
    final database = _database;
    final rawPaths = operation.payload['paths'];
    final trashEntryId = operation.payload['trashEntryId'];
    if (references == null ||
        database == null ||
        rawPaths is! List ||
        trashEntryId is! String) {
      await _store.mark(
        operation.id,
        Patch5OperationState.recoveryRequired,
        errorCode: 'media_purge_recovery_dependencies_missing',
      );
      return false;
    }
    var failureCode = 'media_purge_recovery_failed';
    try {
      if (rawPaths.any((path) => path is! String || path.trim().isEmpty)) {
        throw const FormatException('Invalid purge paths');
      }
      final paths = rawPaths.cast<String>();
      await database.transaction(() async {
        final entry = await database
            .customSelect(
              'SELECT operation_id,snapshot_json,restored_at FROM patch5_trash_entries WHERE id=?',
              variables: [Variable.withString(trashEntryId)],
            )
            .getSingleOrNull();
        if (entry?.readNullable<int>('restored_at') != null) {
          throw StateError('Restored Trash cannot be purged');
        }
        final verified = await references.verifyPurgeCandidates(paths);
        final alreadyPurged = await references.arePurged(paths);
        if (!verified.isSafe && !alreadyPurged) {
          failureCode = 'media_purge_references_changed';
          throw StateError('Purge references changed');
        }
        // Older intents lack `files`/sourceOperationId: recover ownership from
        // the still-durable Trash snapshot rather than guessing from filenames.
        final sourceId =
            entry?.read<String>('operation_id') ??
            operation.payload['sourceOperationId'];
        final snapshot = entry == null
            ? null
            : jsonDecode(entry.read<String>('snapshot_json'));
        final rawFiles = snapshot is Map
            ? snapshot['files']
            : operation.payload['files'];
        if (sourceId is! String || rawFiles is! List) {
          // Legacy final-checkpoint failure: old purge wrote this phase only
          // after all files were removed and the snapshot transaction committed.
          if (entry == null &&
              alreadyPurged &&
              operation.state == Patch5OperationState.databaseCommitted) {
            return;
          }
          throw const FormatException('Purge ownership unavailable');
        }
        final files = <MediaTrashFile>[];
        for (final raw in rawFiles) {
          if (raw is! Map ||
              raw['originalPath'] is! String ||
              raw['trashPath'] is! String) {
            throw const FormatException('Invalid purge file');
          }
          files.add(MediaTrashFile.fromJson(raw.cast<String, Object?>()));
        }
        final originals = files.map((file) => file.originalPath).toSet();
        if (originals.length != paths.toSet().length ||
            !originals.containsAll(paths)) {
          throw const FormatException('Purge file set changed');
        }
        final disk = await _mediaTrash.verifyPurgeFiles(
          operationId: sourceId,
          files: files,
          allowMissingFiles: true,
        );
        if (!disk.isSafe) throw StateError('Purge files could not be verified');
        // Re-run unlink even for `prepared`: process death can interrupt a
        // recursive delete before the filesStaged checkpoint exists.
        await _mediaTrash.purge(sourceId);
        if (verified.isSafe) await references.markPurged(verified.primaryPaths);
        await database.customStatement(
          'DELETE FROM patch5_trash_entries WHERE id = ?',
          [trashEntryId],
        );
        await _store.mark(operation.id, Patch5OperationState.databaseCommitted);
      });
      await _store.mark(operation.id, Patch5OperationState.recovered);
      return true;
    } catch (_) {
      await _store.mark(
        operation.id,
        Patch5OperationState.recoveryRequired,
        errorCode: failureCode,
      );
      return false;
    }
  }

  Future<bool> _recoverMediaOrphanReclaim(
    Patch5OperationRecord operation,
  ) async {
    final references = _mediaReferences;
    final rawPaths = operation.payload['originalPaths'];
    if (references == null || rawPaths is! List) {
      await _store.mark(
        operation.id,
        Patch5OperationState.recoveryRequired,
        errorCode: 'media_orphan_reclaim_payload_invalid',
      );
      return false;
    }
    final paths = rawPaths.whereType<String>().toList(growable: false);
    try {
      if (await references.areTrashedAndUnreferenced(paths)) {
        await _mediaTrash.purge(operation.id);
        await references.markPurged(paths);
        await _store.mark(operation.id, Patch5OperationState.recovered);
        return true;
      }
      if (operation.state == Patch5OperationState.filesStaged) {
        final recorded = _filesFromPayload(operation.payload);
        final rawMovePaths = operation.payload['movePaths'];
        final files = recorded.isNotEmpty || rawMovePaths is! List
            ? recorded
            : await _mediaTrash.discoverInterruptedMove(
                operationId: operation.id,
                paths: rawMovePaths.whereType<String>(),
              );
        await _mediaTrash.restore(files, requireEveryFile: false);
        await _store.mark(
          operation.id,
          Patch5OperationState.failed,
          errorCode: 'media_orphan_reclaim_recovered_rollback',
        );
        return true;
      }
      if (operation.state == Patch5OperationState.prepared ||
          operation.state == Patch5OperationState.executing) {
        final rawMovePaths = operation.payload['movePaths'];
        if (rawMovePaths is List) {
          final files = await _mediaTrash.discoverInterruptedMove(
            operationId: operation.id,
            paths: rawMovePaths.whereType<String>(),
          );
          await _mediaTrash.restore(files, requireEveryFile: false);
          await _store.mark(
            operation.id,
            Patch5OperationState.failed,
            errorCode: 'media_orphan_reclaim_recovered_partial_move',
          );
          return true;
        }
      }
    } catch (_) {
      // Fall through to a durable attention state.
    }
    await _store.mark(
      operation.id,
      Patch5OperationState.recoveryRequired,
      errorCode: 'media_orphan_reclaim_recovery_failed',
    );
    return false;
  }

  Future<bool> _recoverStatusReconciliation(
    Patch5OperationRecord operation,
  ) async {
    final database = _database;
    final subjectName = operation.payload['subject'];
    final subjectId = operation.payload['subjectId'];
    if (database == null || subjectName is! String || subjectId is! String) {
      await _store.mark(
        operation.id,
        Patch5OperationState.recoveryRequired,
        errorCode: 'status_reconciliation_payload_invalid',
      );
      return false;
    }
    try {
      await StatusPropagationService(database: database).reconcilePending(
        subject: Patch5VisitSubject.values.byName(subjectName),
        subjectId: subjectId,
      );
      await _store.mark(operation.id, Patch5OperationState.completed);
      return true;
    } catch (_) {
      await _store.mark(
        operation.id,
        Patch5OperationState.recoveryRequired,
        errorCode: 'status_reconciliation_retry_failed',
      );
      return false;
    }
  }
}
