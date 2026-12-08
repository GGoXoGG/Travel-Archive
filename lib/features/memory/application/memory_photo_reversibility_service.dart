import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/media/media_trash_service.dart';
import '../../../core/media/media_reference_store.dart';
import '../../../core/operations/patch5_operation_store.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/utils/id_generator.dart';

class DetachedMemoryPhoto {
  final String trashEntryId;
  final String photoId;
  final String memoryId;
  final DateTime purgeAfter;

  const DetachedMemoryPhoto({
    required this.trashEntryId,
    required this.photoId,
    required this.memoryId,
    required this.purgeAfter,
  });
}

/// Removes a *relationship* between a Memory and a photo. An unshared,
/// application-owned file is moved to reversible Trash; shared media remains
/// active until its final verified reference is removed.
class MemoryPhotoReversibilityService {
  static const _retention = Duration(days: 30);

  final AppDatabase _db;
  final Patch5OperationStore _operations;
  final MediaReferenceStore _mediaReferences;
  final MediaTrashService _mediaTrash;
  final OperationCoordinator _coordinator;
  final DateTime Function() _clock;

  MemoryPhotoReversibilityService({
    required AppDatabase database,
    required Patch5OperationStore operations,
    required MediaReferenceStore mediaReferences,
    MediaTrashService? mediaTrash,
    OperationCoordinator? coordinator,
    DateTime Function()? clock,
  }) : _db = database,
       _operations = operations,
       _mediaReferences = mediaReferences,
       _mediaTrash = mediaTrash ?? MediaTrashService(),
       _coordinator = coordinator ?? OperationCoordinator(),
       _clock = clock ?? DateTime.now;

  Future<OperationResult<DetachedMemoryPhoto>> detachPhoto(
    String photoId,
  ) async {
    final operationId = IdGenerator.uuid();
    final normalized = photoId.trim();
    if (normalized.isEmpty) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.invalidEntityId,
          safeArgs: <String, Object?>{'entity': 'photo'},
        ),
      );
    }
    String? candidateMemoryId;
    return _coordinator.runWithRevalidatedResources(
      key: 'detach-memory-photo:$normalized',
      operationId: operationId,
      resolveResources: () async {
        final owner = await _db
            .customSelect(
              'SELECT memory_entry_id FROM photos WHERE id = ? LIMIT 1',
              variables: [Variable.withString(normalized)],
            )
            .getSingleOrNull();
        candidateMemoryId = owner?.readNullable<String>('memory_entry_id');
        return <OperationResource>[
          OperationResource.photo(normalized),
          if (candidateMemoryId != null)
            OperationResource.memoryPhoto(candidateMemoryId!, normalized),
        ];
      },
      validateResources: (_) async {
        final owner = await _db
            .customSelect(
              'SELECT memory_entry_id FROM photos WHERE id = ? LIMIT 1',
              variables: [Variable.withString(normalized)],
            )
            .getSingleOrNull();
        return owner?.readNullable<String>('memory_entry_id') ==
            candidateMemoryId;
      },
      action: () => _detach(normalized, operationId),
    );
  }

  Future<OperationResult<DetachedMemoryPhoto>> _detach(
    String photoId,
    String operationId,
  ) async {
    final snapshot = await _loadSnapshot(photoId);
    if (snapshot == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.relationshipMissing,
          safeArgs: <String, Object?>{'entity': 'photo', 'relation': 'memory'},
        ),
      );
    }
    final existing = await _operations.findActiveByKey(
      'detach-memory-photo:$photoId',
    );
    if (existing != null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityBusy,
          safeArgs: <String, Object?>{'entity': 'photo'},
        ),
      );
    }

    final now = _clock();
    final trashEntryId = IdGenerator.uuid();
    var staged = const <MediaTrashFile>[];
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'memory_photo_detach',
        idempotencyKey: 'detach-memory-photo:$photoId',
        payload: {'photoId': photoId, 'memoryId': snapshot.memoryId},
        inverse: {'kind': 'restore_memory_photo', 'trashEntryId': trashEntryId},
      );
      await _mediaReferences.registerMemoryPhoto(
        photoId: snapshot.photoId,
        localPath: snapshot.localPath,
        thumbnailPath: snapshot.thumbnailPath,
      );
      final shared = await _mediaReferences.hasLiveReferencesOutsideMemory(
        path: snapshot.localPath,
        memoryId: snapshot.memoryId,
        excludedPhotoIds: {snapshot.photoId},
      );
      if (!shared) {
        staged = await _mediaTrash.moveToTrash(
          operationId: operationId,
          paths: [snapshot.localPath, snapshot.thumbnailPath],
        );
        await _operations.updatePayload(operationId, {
          'photoId': photoId,
          'memoryId': snapshot.memoryId,
          'trashEntryId': trashEntryId,
          'files': staged.map((file) => file.toJson()).toList(),
        });
        await _operations.mark(operationId, Patch5OperationState.filesStaged);
      }
      await _db.transaction(() async {
        await _db.customStatement(
          '''INSERT INTO patch5_trash_entries
             (id, operation_id, entity_kind, entity_id, snapshot_json,
              trashed_at, purge_after)
             VALUES (?, ?, 'memory_photo', ?, ?, ?, ?)''',
          [
            trashEntryId,
            operationId,
            photoId,
            jsonEncode(snapshot.toJson(files: staged)),
            now.millisecondsSinceEpoch,
            now.add(_retention).millisecondsSinceEpoch,
          ],
        );
        await _db.customStatement('DELETE FROM photos WHERE id = ?', [photoId]);
        await _db.customStatement(
          '''UPDATE travel_book_projects
             SET cover_photo_id = NULL, preview_state = 'stale', updated_at = ?
             WHERE cover_photo_id = ?''',
          [now.millisecondsSinceEpoch, photoId],
        );
        final assetId = await _mediaReferences.ensureAsset(
          originalPath: snapshot.localPath,
        );
        await _mediaReferences.unlink(
          assetId: assetId,
          ownerKind: MediaReferenceOwnerKind.memoryPhoto,
          ownerId: photoId,
        );
        for (final file in staged) {
          await _mediaReferences.markTrashedByPath(file.originalPath);
        }
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyPhotoGraphChanged();
      await _operations.mark(operationId, Patch5OperationState.completed);
      return OperationSuccess(
        operationId: operationId,
        undoLabel: 'Undo',
        value: DetachedMemoryPhoto(
          trashEntryId: trashEntryId,
          photoId: photoId,
          memoryId: snapshot.memoryId,
          purgeAfter: now.add(_retention),
        ),
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          undoLabel: 'Undo',
          value: DetachedMemoryPhoto(
            trashEntryId: trashEntryId,
            photoId: photoId,
            memoryId: snapshot.memoryId,
            purgeAfter: now.add(_retention),
          ),
        );
      }
      if (!databaseCommitted && staged.isNotEmpty) {
        try {
          await _mediaTrash.restore(staged, requireEveryFile: false);
        } catch (_) {
          await _operations.mark(
            operationId,
            Patch5OperationState.recoveryRequired,
            errorCode: 'memory_photo_detach_file_rollback_failed',
          );
          return OperationFailed(
            operationId: operationId,
            failure: const OperationFailure(
              code: OperationFailureCode.mediaRecoveryRequired,
              safeArgs: <String, Object?>{'entity': 'photo'},
            ),
            recoveryRequired: true,
          );
        }
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.recoveryRequired,
        errorCode: 'memory_photo_detach_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.deleteFailed,
          safeArgs: <String, Object?>{'entity': 'photo'},
        ),
        recoveryRequired: true,
      );
    }
  }

  Future<OperationResult<String>> restoreDetachedPhoto(
    String trashEntryId,
  ) async {
    final operationId = IdGenerator.uuid();
    final entry = await _db
        .customSelect(
          '''SELECT operation_id, snapshot_json FROM patch5_trash_entries
         WHERE id = ? AND entity_kind = 'memory_photo' AND restored_at IS NULL
         LIMIT 1''',
          variables: [Variable.withString(trashEntryId)],
        )
        .getSingleOrNull();
    if (entry == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'detachedPhoto'},
        ),
      );
    }
    final snapshot = _MemoryPhotoSnapshot.fromJson(
      (jsonDecode(entry.read<String>('snapshot_json')) as Map)
          .cast<String, Object?>(),
    );
    var filesRestored = false;
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'memory_photo_restore',
        idempotencyKey: 'restore-memory-photo:$trashEntryId',
        payload: {'trashEntryId': trashEntryId, 'photoId': snapshot.photoId},
      );
      if (snapshot.files.isNotEmpty) {
        await _mediaTrash.restore(snapshot.files);
        filesRestored = true;
        await _operations.mark(operationId, Patch5OperationState.filesStaged);
      }
      await _db.transaction(() async {
        final memory = await _db
            .customSelect(
              'SELECT 1 FROM memory_entries WHERE id = ? LIMIT 1',
              variables: [Variable.withString(snapshot.memoryId)],
            )
            .getSingleOrNull();
        if (memory == null) {
          throw StateError('The parent memory is no longer available.');
        }
        await _db.customStatement(
          '''INSERT INTO photos
             (id, memory_entry_id, local_path, thumbnail_path, created_at, exif_data)
             VALUES (?, ?, ?, ?, ?, ?)''',
          [
            snapshot.photoId,
            snapshot.memoryId,
            snapshot.localPath,
            snapshot.thumbnailPath,
            snapshot.createdAt,
            snapshot.exifData,
          ],
        );
        if (snapshot.metric != null) {
          await _db.customStatement(
            '''INSERT OR REPLACE INTO travel_book_photo_metrics
               (photo_id, width, height, orientation, dominant_color_hex, updated_at)
               VALUES (?, ?, ?, ?, ?, ?)''',
            [
              snapshot.photoId,
              snapshot.metric!['width'],
              snapshot.metric!['height'],
              snapshot.metric!['orientation'],
              snapshot.metric!['dominantColorHex'],
              snapshot.metric!['updatedAt'],
            ],
          );
        }
        for (final projectId in snapshot.coverProjectIds) {
          await _db.customStatement(
            '''UPDATE travel_book_projects
               SET cover_photo_id = ?, preview_state = 'stale', updated_at = ?
               WHERE id = ? AND cover_photo_id IS NULL''',
            [snapshot.photoId, _clock().millisecondsSinceEpoch, projectId],
          );
        }
        await _mediaReferences.registerMemoryPhoto(
          photoId: snapshot.photoId,
          localPath: snapshot.localPath,
          thumbnailPath: snapshot.thumbnailPath,
        );
        await _mediaReferences.markActiveByPath(snapshot.localPath);
        await _db.customStatement(
          'UPDATE patch5_trash_entries SET restored_at = ? WHERE id = ?',
          [_clock().millisecondsSinceEpoch, trashEntryId],
        );
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyPhotoGraphChanged();
      await _operations.mark(operationId, Patch5OperationState.completed);
      await _operations.mark(
        entry.read<String>('operation_id'),
        Patch5OperationState.undone,
      );
      return OperationSuccess(
        operationId: operationId,
        value: snapshot.photoId,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          value: snapshot.photoId,
        );
      }
      if (filesRestored) {
        try {
          await _mediaTrash.returnToTrash(snapshot.files);
        } catch (_) {
          await _operations.mark(
            operationId,
            Patch5OperationState.recoveryRequired,
            errorCode: 'memory_photo_restore_file_rollback_failed',
          );
          return OperationFailed(
            operationId: operationId,
            failure: const OperationFailure(
              code: OperationFailureCode.mediaRecoveryRequired,
              safeArgs: <String, Object?>{'entity': 'photo'},
            ),
            recoveryRequired: true,
          );
        }
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'memory_photo_restore_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.restoreFailed,
          safeArgs: <String, Object?>{'entity': 'photo'},
        ),
      );
    }
  }

  Future<_MemoryPhotoSnapshot?> _loadSnapshot(String photoId) async {
    final photo = await _db
        .customSelect(
          '''SELECT id, memory_entry_id, local_path, thumbnail_path, created_at, exif_data
         FROM photos WHERE id = ? LIMIT 1''',
          variables: [Variable.withString(photoId)],
        )
        .getSingleOrNull();
    if (photo == null) return null;
    final metric = await _db
        .customSelect(
          '''SELECT width, height, orientation, dominant_color_hex, updated_at
         FROM travel_book_photo_metrics WHERE photo_id = ? LIMIT 1''',
          variables: [Variable.withString(photoId)],
        )
        .getSingleOrNull();
    final covers = await _db
        .customSelect(
          'SELECT id FROM travel_book_projects WHERE cover_photo_id = ?',
          variables: [Variable.withString(photoId)],
        )
        .get();
    return _MemoryPhotoSnapshot(
      photoId: photo.read<String>('id'),
      memoryId: photo.read<String>('memory_entry_id'),
      localPath: photo.read<String>('local_path'),
      thumbnailPath: photo.readNullable<String>('thumbnail_path'),
      createdAt: photo.read<int>('created_at'),
      exifData: photo.readNullable<String>('exif_data'),
      metric: metric == null
          ? null
          : {
              'width': metric.read<int>('width'),
              'height': metric.read<int>('height'),
              'orientation': metric.read<String>('orientation'),
              'dominantColorHex': metric.readNullable<String>(
                'dominant_color_hex',
              ),
              'updatedAt': metric.read<int>('updated_at'),
            },
      coverProjectIds: covers
          .map((row) => row.read<String>('id'))
          .toList(growable: false),
    );
  }

  void _notifyPhotoGraphChanged() {
    _db.notifyUpdates({
      TableUpdate.onTable(_db.photos),
      TableUpdate.onTable(_db.travelBookPhotoMetrics),
      TableUpdate.onTable(_db.travelBookProjects),
    });
  }
}

class _MemoryPhotoSnapshot {
  final String photoId;
  final String memoryId;
  final String localPath;
  final String? thumbnailPath;
  final int createdAt;
  final String? exifData;
  final Map<String, Object?>? metric;
  final List<String> coverProjectIds;
  final List<MediaTrashFile> files;

  const _MemoryPhotoSnapshot({
    required this.photoId,
    required this.memoryId,
    required this.localPath,
    required this.thumbnailPath,
    required this.createdAt,
    required this.exifData,
    required this.metric,
    required this.coverProjectIds,
    this.files = const <MediaTrashFile>[],
  });

  Map<String, Object?> toJson({Iterable<MediaTrashFile>? files}) => {
    'photoId': photoId,
    'memoryId': memoryId,
    'localPath': localPath,
    'thumbnailPath': thumbnailPath,
    'createdAt': createdAt,
    'exifData': exifData,
    'metric': metric,
    'coverProjectIds': coverProjectIds,
    'files': (files ?? this.files).map((file) => file.toJson()).toList(),
  };

  factory _MemoryPhotoSnapshot.fromJson(Map<String, Object?> json) {
    return _MemoryPhotoSnapshot(
      photoId: json['photoId']! as String,
      memoryId: json['memoryId']! as String,
      localPath: json['localPath']! as String,
      thumbnailPath: json['thumbnailPath'] as String?,
      createdAt: json['createdAt']! as int,
      exifData: json['exifData'] as String?,
      metric: (json['metric'] as Map?)?.cast<String, Object?>(),
      coverProjectIds: ((json['coverProjectIds'] as List?) ?? const [])
          .cast<String>(),
      files: ((json['files'] as List?) ?? const [])
          .whereType<Map>()
          .map((raw) => MediaTrashFile.fromJson(raw.cast<String, Object?>()))
          .toList(growable: false),
    );
  }
}
