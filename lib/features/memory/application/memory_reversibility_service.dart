import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/media/media_reference_store.dart';
import '../../../core/media/media_trash_service.dart';
import '../../../core/operations/patch5_operation_store.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/services/status_propagation_service.dart';
import '../../../core/utils/id_generator.dart';

class TrashedMemory {
  final String trashEntryId;
  final String memoryId;
  final DateTime purgeAfter;

  const TrashedMemory({
    required this.trashEntryId,
    required this.memoryId,
    required this.purgeAfter,
  });
}

/// Snapshot of the optional POI refinement on a stable memory geography link.
/// Destination/country identity remains durable while the POI refinement is
/// unlinked and can be restored without requiring the geographic package.
class MemoryPoiAssociation {
  final String memoryId;
  final String poiId;
  final bool isUserPoi;
  final String destinationStableId;
  final String countryIso2;
  final String? snapshotName;
  final double? snapshotLat;
  final double? snapshotLon;
  final String? snapshotCategoryKey;

  const MemoryPoiAssociation({
    required this.memoryId,
    required this.poiId,
    required this.isUserPoi,
    required this.destinationStableId,
    required this.countryIso2,
    this.snapshotName,
    this.snapshotLat,
    this.snapshotLon,
    this.snapshotCategoryKey,
  });
}

/// Reversible memory deletion joins a relational snapshot to application-owned
/// files in the Trash. The original device-library file is never part of this
/// service: only the copy under Travel Archive's documents directory can move.
class MemoryReversibilityService {
  static const _retention = Duration(days: 30);

  final AppDatabase _db;
  final Patch5OperationStore _operations;
  final MediaTrashService _mediaTrash;
  final MediaReferenceStore _mediaReferences;
  final StatusPropagationService _statusPropagation;
  final OperationCoordinator _coordinator;
  final DateTime Function() _clock;

  MemoryReversibilityService({
    required AppDatabase database,
    required Patch5OperationStore operations,
    required MediaTrashService mediaTrash,
    required StatusPropagationService statusPropagation,
    MediaReferenceStore? mediaReferences,
    OperationCoordinator? coordinator,
    DateTime Function()? clock,
  }) : _db = database,
       _operations = operations,
       _mediaTrash = mediaTrash,
       _mediaReferences = mediaReferences ?? MediaReferenceStore(database),
       _statusPropagation = statusPropagation,
       _coordinator = coordinator ?? OperationCoordinator(),
       _clock = clock ?? DateTime.now;

  Future<OperationResult<TrashedMemory>> moveMemoryToTrash(
    String memoryId, {
    OperationCancellationToken? cancellationToken,
  }) async {
    final normalizedId = memoryId.trim();
    final operationId = IdGenerator.uuid();
    if (normalizedId.isEmpty) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.invalidEntityId,
          safeArgs: <String, Object?>{'entity': 'memory'},
        ),
      );
    }
    return _coordinator.run(
      key: 'trash-memory:$normalizedId',
      operationId: operationId,
      resources: <String>['data-plane/memory:$normalizedId'],
      action: () => _moveMemoryToTrash(
        normalizedId,
        operationId: operationId,
        cancellationToken: cancellationToken,
      ),
    );
  }

  Future<OperationResult<MemoryPoiAssociation>> unlinkPoi(
    String memoryId,
  ) async {
    final operationId = IdGenerator.uuid();
    final normalized = memoryId.trim();
    if (normalized.isEmpty) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.invalidEntityId,
          safeArgs: <String, Object?>{'entity': 'memory'},
        ),
      );
    }
    String? candidatePoiId;
    return _coordinator.runWithRevalidatedResources(
      key: 'unlink-memory-poi:$normalized',
      operationId: operationId,
      resolveResources: () async {
        final current = await _db
            .customSelect(
              '''SELECT COALESCE(reference_poi_stable_id,user_poi_id) AS poi_id
             FROM memory_geo_links WHERE memory_id=? LIMIT 1''',
              variables: [Variable.withString(normalized)],
            )
            .getSingleOrNull();
        candidatePoiId = current?.readNullable<String>('poi_id');
        return <OperationResource>[
          OperationResource.memory(normalized),
          if (candidatePoiId != null) OperationResource.poi(candidatePoiId!),
        ];
      },
      validateResources: (_) async {
        final current = await _db
            .customSelect(
              '''SELECT COALESCE(reference_poi_stable_id,user_poi_id) AS poi_id
             FROM memory_geo_links WHERE memory_id=? LIMIT 1''',
              variables: [Variable.withString(normalized)],
            )
            .getSingleOrNull();
        return current?.readNullable<String>('poi_id') == candidatePoiId;
      },
      action: () => _unlinkPoi(normalized, operationId),
    );
  }

  Future<OperationResult<MemoryPoiAssociation>> _unlinkPoi(
    String memoryId,
    String operationId,
  ) async {
    final row = await _db
        .customSelect(
          '''SELECT reference_poi_stable_id,user_poi_id,destination_stable_id,country_iso2,
                snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key
         FROM memory_geo_links WHERE memory_id=? LIMIT 1''',
          variables: [Variable.withString(memoryId)],
        )
        .getSingleOrNull();
    final referencePoiId = row?.readNullable<String>('reference_poi_stable_id');
    final userPoiId = row?.readNullable<String>('user_poi_id');
    final poiId = referencePoiId ?? userPoiId;
    if (row == null || poiId == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.relationshipMissing,
          safeArgs: <String, Object?>{'entity': 'memory', 'relation': 'poi'},
        ),
      );
    }
    final association = MemoryPoiAssociation(
      memoryId: memoryId,
      poiId: poiId,
      isUserPoi: userPoiId != null,
      destinationStableId: row.read<String>('destination_stable_id'),
      countryIso2: row.read<String>('country_iso2'),
      snapshotName: row.readNullable<String>('snapshot_name'),
      snapshotLat: row.readNullable<double>('snapshot_lat'),
      snapshotLon: row.readNullable<double>('snapshot_lon'),
      snapshotCategoryKey: row.readNullable<String>('snapshot_category_key'),
    );
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'memory_poi_unlink',
        idempotencyKey: 'unlink-memory-poi:$memoryId',
        payload: {'memoryId': memoryId, 'poiId': poiId},
        inverse: {
          'kind': 'restore_memory_poi',
          'memoryId': memoryId,
          'poiId': poiId,
          'isUserPoi': association.isUserPoi,
          'destinationStableId': association.destinationStableId,
          'countryIso2': association.countryIso2,
        },
      );
      await _db.transaction(() async {
        await _db.customStatement(
          '''UPDATE memory_geo_links
             SET reference_poi_stable_id=NULL,user_poi_id=NULL
             WHERE memory_id=?''',
          [memoryId],
        );
        // Legacy presentation ABI column only; not reference truth.
        await _db.customStatement(
          'UPDATE memory_entries SET poi_id=NULL WHERE id=?',
          [memoryId],
        );
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _db.notifyUserGeographyChanged(
        scopes: UserGeographyChangeScope.poi,
        targets: [
          UserGeographyTarget(
            scope: UserGeographyChangeScope.poi,
            kind: association.isUserPoi ? 'user_poi' : 'reference_poi',
            id: poiId,
          ),
        ],
      );
      await _statusPropagation.onMemoryRemoved(poiId: poiId);
      await _operations.mark(operationId, Patch5OperationState.completed);
      return OperationSuccess(
        operationId: operationId,
        undoLabel: 'Undo',
        value: association,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          undoLabel: 'Undo',
          value: association,
        );
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'memory_poi_unlink_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.relationshipUpdateFailed,
          safeArgs: <String, Object?>{'entity': 'memory', 'relation': 'poi'},
        ),
      );
    }
  }

  Future<OperationResult<String>> restorePoi(
    MemoryPoiAssociation association,
  ) async {
    final operationId = IdGenerator.uuid();
    return _coordinator.run(
      key: 'restore-memory-poi:${association.memoryId}',
      operationId: operationId,
      resources: <String>[
        'data-plane/memory:${association.memoryId}',
        'data-plane/poi:${association.poiId}',
      ],
      action: () => _restorePoi(association, operationId),
    );
  }

  Future<OperationResult<String>> _restorePoi(
    MemoryPoiAssociation association,
    String operationId,
  ) async {
    var databaseCommitted = false;
    try {
      if (association.isUserPoi) {
        final exists = await _db
            .customSelect(
              'SELECT 1 FROM user_pois WHERE id=? LIMIT 1',
              variables: [Variable.withString(association.poiId)],
            )
            .getSingleOrNull();
        if (exists == null) {
          return OperationRejected(
            operationId: operationId,
            failure: const OperationFailure(
              code: OperationFailureCode.entityNotFound,
              safeArgs: <String, Object?>{'entity': 'userPoi'},
            ),
          );
        }
      }
      await _operations.prepare(
        id: operationId,
        kind: 'memory_poi_restore',
        idempotencyKey: 'restore-memory-poi:${association.memoryId}',
        payload: {'memoryId': association.memoryId, 'poiId': association.poiId},
      );
      await _db.transaction(() async {
        await _db.customStatement(
          '''UPDATE memory_geo_links SET
               reference_poi_stable_id=?,user_poi_id=?,
               snapshot_name=COALESCE(snapshot_name,?),
               snapshot_lat=COALESCE(snapshot_lat,?),
               snapshot_lon=COALESCE(snapshot_lon,?),
               snapshot_category_key=COALESCE(snapshot_category_key,?)
             WHERE memory_id=?
               AND reference_poi_stable_id IS NULL AND user_poi_id IS NULL''',
          [
            association.isUserPoi ? null : association.poiId,
            association.isUserPoi ? association.poiId : null,
            association.snapshotName,
            association.snapshotLat,
            association.snapshotLon,
            association.snapshotCategoryKey,
            association.memoryId,
          ],
        );
        await _db.customStatement(
          'UPDATE memory_entries SET poi_id=? WHERE id=? AND poi_id IS NULL',
          [association.poiId, association.memoryId],
        );
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _db.notifyUserGeographyChanged(
        scopes: UserGeographyChangeScope.poi,
        targets: [
          UserGeographyTarget(
            scope: UserGeographyChangeScope.poi,
            kind: association.isUserPoi ? 'user_poi' : 'reference_poi',
            id: association.poiId,
          ),
        ],
      );
      await _statusPropagation.onMemoryAdded(poiId: association.poiId);
      await _operations.mark(operationId, Patch5OperationState.completed);
      return OperationSuccess(
        operationId: operationId,
        value: association.memoryId,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          value: association.memoryId,
        );
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'memory_poi_restore_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.restoreFailed,
          safeArgs: <String, Object?>{'entity': 'memoryPoiRelation'},
        ),
      );
    }
  }

  Future<OperationResult<TrashedMemory>> _moveMemoryToTrash(
    String memoryId, {
    required String operationId,
    OperationCancellationToken? cancellationToken,
  }) async {
    var files = <MediaTrashFile>[];
    var databaseCommitted = false;
    late final TrashedMemory trashedMemory;
    try {
      cancellationToken?.throwIfCancelled();
      final snapshot = await _loadSnapshot(memoryId);
      if (snapshot == null) {
        return OperationRejected(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.entityNotFound,
            safeArgs: <String, Object?>{'entity': 'memory'},
          ),
        );
      }
      final now = _clock();
      final purgeAfter = now.add(_retention);
      final trashEntryId = IdGenerator.uuid();
      trashedMemory = TrashedMemory(
        trashEntryId: trashEntryId,
        memoryId: memoryId,
        purgeAfter: purgeAfter,
      );
      final idempotencyKey = 'trash-memory:$memoryId';
      final existing = await _operations.findActiveByKey(idempotencyKey);
      if (existing != null) {
        return OperationRejected(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.entityBusy,
            safeArgs: <String, Object?>{'entity': 'memory'},
          ),
        );
      }
      await _operations.prepare(
        id: operationId,
        kind: 'memory_trash',
        idempotencyKey: idempotencyKey,
        payload: {'memoryId': memoryId, 'trashEntryId': trashEntryId},
        inverse: {'kind': 'restore_memory', 'trashEntryId': trashEntryId},
      );
      cancellationToken?.throwIfCancelled();

      await _registerSnapshotMedia(snapshot);
      final pathsToTrash = await _pathsEligibleForTrash(snapshot);
      files = await _mediaTrash.moveToTrash(
        operationId: operationId,
        paths: pathsToTrash,
      );
      await _operations.updatePayload(operationId, {
        'memoryId': memoryId,
        'trashEntryId': trashEntryId,
        'files': files.map((file) => file.toJson()).toList(),
      });
      await _operations.mark(operationId, Patch5OperationState.filesStaged);
      cancellationToken?.throwIfCancelled();

      final encodedSnapshot = snapshot.toJson(files: files);
      await _db.transaction(() async {
        await _db.customStatement(
          '''
          INSERT INTO patch5_trash_entries (
            id, operation_id, entity_kind, entity_id, snapshot_json,
            trashed_at, purge_after
          ) VALUES (?, ?, 'memory', ?, ?, ?, ?)
          ''',
          [
            trashEntryId,
            operationId,
            memoryId,
            jsonEncode(encodedSnapshot),
            now.millisecondsSinceEpoch,
            purgeAfter.millisecondsSinceEpoch,
          ],
        );
        await _db.customStatement(
          'DELETE FROM travel_book_pages WHERE memory_id = ?',
          [memoryId],
        );
        await _db.customStatement(
          'DELETE FROM travel_book_memory_selections WHERE memory_id = ?',
          [memoryId],
        );
        await _db.customStatement('DELETE FROM memory_entries WHERE id = ?', [
          memoryId,
        ]);
        for (final photo in snapshot.photos) {
          final assetId = await _mediaReferences.ensureAsset(
            originalPath: photo.localPath,
          );
          await _mediaReferences.unlink(
            assetId: assetId,
            ownerKind: MediaReferenceOwnerKind.memoryPhoto,
            ownerId: photo.id,
          );
        }
        for (final file in files) {
          await _mediaReferences.markTrashedByPath(file.originalPath);
        }
        await _markProjectsStale(snapshot.projectIds);
        // This phase boundary must commit with the feature rows. If the app
        // dies after the transaction, recovery must never restore files for a
        // memory that SQLite has already deleted.
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyMemoryGraphChanged();
      _notifyMemoryGeoLink(snapshot.geoLink);

      final removedPoiId =
          (snapshot.geoLink?['reference_poi_stable_id'] as String?) ??
          (snapshot.geoLink?['user_poi_id'] as String?);
      if (removedPoiId != null) {
        await _statusPropagation.onMemoryRemoved(poiId: removedPoiId);
      }
      await _operations.mark(operationId, Patch5OperationState.completed);
      return OperationSuccess(
        operationId: operationId,
        undoLabel: 'Undo',
        value: trashedMemory,
      );
    } on OperationCancelledException {
      final rolledBack = await _rollbackFilesIfNeeded(
        files: files,
        databaseCommitted: databaseCommitted,
      );
      await _operations.mark(
        operationId,
        rolledBack
            ? Patch5OperationState.failed
            : Patch5OperationState.recoveryRequired,
        errorCode: 'cancelled',
      );
      return OperationCancelled(operationId: operationId);
    } catch (_) {
      // Cache/status propagation and the final journal mark run after the
      // durable transaction. They cannot turn a committed deletion into a
      // failed user operation; startup recovery can finish the journal.
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          undoLabel: 'Undo',
          value: trashedMemory,
        );
      }
      final rolledBack = await _rollbackFilesIfNeeded(
        files: files,
        databaseCommitted: databaseCommitted,
      );
      await _operations.mark(
        operationId,
        rolledBack
            ? Patch5OperationState.failed
            : Patch5OperationState.recoveryRequired,
        errorCode: 'memory_trash_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.deleteFailed,
          safeArgs: <String, Object?>{'entity': 'memory'},
        ),
        recoveryRequired: !rolledBack,
      );
    }
  }

  Future<OperationResult<String>> restoreMemory(String trashEntryId) async {
    final entryId = trashEntryId.trim();
    final operationId = IdGenerator.uuid();
    if (entryId.isEmpty) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.invalidEntityId,
          safeArgs: <String, Object?>{'entity': 'trashEntry'},
        ),
      );
    }
    final trashEntry = await _db
        .customSelect(
          '''
      SELECT entity_id FROM patch5_trash_entries
      WHERE id = ? AND entity_kind = 'memory' AND restored_at IS NULL
      LIMIT 1
      ''',
          variables: [Variable.withString(entryId)],
        )
        .getSingleOrNull();
    final memoryId = trashEntry?.readNullable<String>('entity_id')?.trim();
    if (memoryId == null || memoryId.isEmpty) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'trashedMemory'},
        ),
      );
    }
    return _coordinator.run(
      key: 'restore-memory:$entryId',
      operationId: operationId,
      resources: <String>['data-plane/memory:$memoryId'],
      action: () => _restoreMemory(entryId, operationId: operationId),
    );
  }

  Future<OperationResult<String>> _restoreMemory(
    String trashEntryId, {
    required String operationId,
  }) async {
    late final _MemoryTrashSnapshot snapshot;
    var filesRestored = false;
    var databaseCommitted = false;
    final entry = await _db
        .customSelect(
          '''
      SELECT operation_id, snapshot_json FROM patch5_trash_entries
      WHERE id = ? AND entity_kind = 'memory' AND restored_at IS NULL
      LIMIT 1
      ''',
          variables: [Variable.withString(trashEntryId)],
        )
        .getSingleOrNull();
    if (entry == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'trashedMemory'},
        ),
      );
    }
    snapshot = _MemoryTrashSnapshot.fromJson(
      (jsonDecode(entry.read<String>('snapshot_json')) as Map)
          .cast<String, Object?>(),
    );
    try {
      final existing = await _operations.findActiveByKey(
        'restore-memory:$trashEntryId',
      );
      if (existing != null) {
        return OperationRejected(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.entityBusy,
            safeArgs: <String, Object?>{'entity': 'memory'},
          ),
        );
      }
      await _operations.prepare(
        id: operationId,
        kind: 'memory_restore',
        idempotencyKey: 'restore-memory:$trashEntryId',
        payload: {
          'trashEntryId': trashEntryId,
          'memoryId': snapshot.memoryId,
          'files': snapshot.files.map((file) => file.toJson()).toList(),
        },
      );
      await _mediaTrash.restore(snapshot.files);
      filesRestored = true;
      await _operations.mark(operationId, Patch5OperationState.filesStaged);
      await _db.transaction(() async {
        final userPoiId = await _existingUserPoiId(
          snapshot.geoLink?['user_poi_id'] as String?,
        );
        final referencePoiId =
            snapshot.geoLink?['reference_poi_stable_id'] as String?;
        final poiId = referencePoiId ?? userPoiId;
        final travelPlaceId =
            snapshot.geoLink?['destination_stable_id'] as String?;
        final tripId = await _existingId('trips', snapshot.tripId);
        await _db.customStatement(
          '''
          INSERT INTO memory_entries
            (id, poi_id, travel_place_id, trip_id, title, note, entry_date_time, rating)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            snapshot.memoryId,
            poiId,
            travelPlaceId,
            tripId,
            snapshot.title,
            snapshot.note,
            snapshot.entryDateTime,
            snapshot.rating,
          ],
        );
        final geo = snapshot.geoLink;
        if (geo != null) {
          await _db.customStatement(
            '''INSERT INTO memory_geo_links
               (memory_id,reference_poi_stable_id,user_poi_id,destination_stable_id,
                country_iso2,snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
               VALUES(?,?,?,?,?,?,?,?,?)''',
            [
              snapshot.memoryId,
              referencePoiId,
              userPoiId,
              geo['destination_stable_id'],
              geo['country_iso2'],
              geo['snapshot_name'],
              geo['snapshot_lat'],
              geo['snapshot_lon'],
              geo['snapshot_category_key'],
            ],
          );
        }
        for (final photo in snapshot.photos) {
          await _db.customStatement(
            '''
            INSERT INTO photos
              (id, memory_entry_id, local_path, thumbnail_path, created_at, exif_data)
            VALUES (?, ?, ?, ?, ?, ?)
            ''',
            [
              photo.id,
              snapshot.memoryId,
              photo.localPath,
              photo.thumbnailPath,
              photo.createdAt,
              photo.exifData,
            ],
          );
          await _mediaReferences.registerMemoryPhoto(
            photoId: photo.id,
            localPath: photo.localPath,
            thumbnailPath: photo.thumbnailPath,
          );
        }
        for (final metric in snapshot.photoMetrics) {
          await _db.customStatement(
            '''
            INSERT OR REPLACE INTO travel_book_photo_metrics
              (photo_id, width, height, orientation, dominant_color_hex, updated_at)
            VALUES (?, ?, ?, ?, ?, ?)
            ''',
            [
              metric.photoId,
              metric.width,
              metric.height,
              metric.orientation,
              metric.dominantColorHex,
              metric.updatedAt,
            ],
          );
        }
        await _restoreBookReferences(snapshot);
        await _db.customStatement(
          'UPDATE patch5_trash_entries SET restored_at = ? WHERE id = ?',
          [_clock().millisecondsSinceEpoch, trashEntryId],
        );
        await _markProjectsStale(snapshot.projectIds);
        // Keep the journal and restored rows atomic for crash recovery.
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyMemoryGraphChanged();
      _notifyMemoryGeoLink(snapshot.geoLink);
      final effectivePoiId =
          (snapshot.geoLink?['reference_poi_stable_id'] as String?) ??
          await _existingUserPoiId(snapshot.geoLink?['user_poi_id'] as String?);
      if (effectivePoiId != null) {
        await _statusPropagation.onMemoryAdded(poiId: effectivePoiId);
      }
      await _operations.mark(operationId, Patch5OperationState.completed);
      await _operations.mark(
        entry.read<String>('operation_id'),
        Patch5OperationState.undone,
      );
      return OperationSuccess(
        value: snapshot.memoryId,
        operationId: operationId,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          value: snapshot.memoryId,
          operationId: operationId,
        );
      }
      final rolledBack = await _rollbackRestoreFilesIfNeeded(
        files: snapshot.files,
        filesRestored: filesRestored,
        databaseCommitted: databaseCommitted,
      );
      await _operations.mark(
        operationId,
        rolledBack
            ? Patch5OperationState.failed
            : Patch5OperationState.recoveryRequired,
        errorCode: 'memory_restore_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.restoreFailed,
          safeArgs: <String, Object?>{'entity': 'memory'},
        ),
        recoveryRequired: !rolledBack,
      );
    }
  }

  Future<bool> _rollbackFilesIfNeeded({
    required List<MediaTrashFile> files,
    required bool databaseCommitted,
  }) async {
    if (databaseCommitted) return false;
    if (files.isEmpty) return true;
    try {
      await _mediaTrash.restore(files);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _rollbackRestoreFilesIfNeeded({
    required List<MediaTrashFile> files,
    required bool filesRestored,
    required bool databaseCommitted,
  }) async {
    if (databaseCommitted) return false;
    if (!filesRestored || files.isEmpty) return true;
    try {
      await _mediaTrash.returnToTrash(files);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<int> purgeExpiredTrash() async {
    final now = _clock().millisecondsSinceEpoch;
    final rows = await _db
        .customSelect(
          '''
      SELECT id, operation_id FROM patch5_trash_entries
      WHERE entity_kind = 'memory' AND restored_at IS NULL AND purge_after <= ?
      ''',
          variables: [Variable.withInt(now)],
        )
        .get();
    var purged = 0;
    for (final row in rows) {
      await _mediaTrash.purge(row.read<String>('operation_id'));
      await _db.customStatement(
        'DELETE FROM patch5_trash_entries WHERE id = ?',
        [row.read<String>('id')],
      );
      purged += 1;
    }
    return purged;
  }

  Future<_MemoryTrashSnapshot?> _loadSnapshot(String memoryId) async {
    final memory = await _db
        .customSelect(
          '''
      SELECT id, poi_id, travel_place_id, trip_id, title, note, entry_date_time, rating
      FROM memory_entries WHERE id = ? LIMIT 1
      ''',
          variables: [Variable.withString(memoryId)],
        )
        .getSingleOrNull();
    if (memory == null) return null;
    final photos = await _db
        .customSelect(
          '''
      SELECT id, local_path, thumbnail_path, created_at, exif_data
      FROM photos WHERE memory_entry_id = ? ORDER BY created_at ASC, id ASC
      ''',
          variables: [Variable.withString(memoryId)],
        )
        .get();
    final selections = await _db
        .customSelect(
          '''
      SELECT project_id, sort_order, is_included
      FROM travel_book_memory_selections WHERE memory_id = ?
      ''',
          variables: [Variable.withString(memoryId)],
        )
        .get();
    final photoMetrics = await _db
        .customSelect(
          '''
      SELECT metrics.photo_id, metrics.width, metrics.height,
             metrics.orientation, metrics.dominant_color_hex, metrics.updated_at
      FROM travel_book_photo_metrics AS metrics
      INNER JOIN photos AS photo ON photo.id = metrics.photo_id
      WHERE photo.memory_entry_id = ?
      ''',
          variables: [Variable.withString(memoryId)],
        )
        .get();
    final pages = await _db
        .customSelect(
          '''
      SELECT id, project_id, page_number, page_kind, template_id,
             is_manual, spec_json, created_at, updated_at
      FROM travel_book_pages WHERE memory_id = ?
      ''',
          variables: [Variable.withString(memoryId)],
        )
        .get();
    final geo = await _db
        .customSelect(
          '''SELECT reference_poi_stable_id,user_poi_id,destination_stable_id,country_iso2,
                snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key
         FROM memory_geo_links WHERE memory_id=? LIMIT 1''',
          variables: [Variable.withString(memoryId)],
        )
        .getSingleOrNull();
    return _MemoryTrashSnapshot(
      memoryId: memory.read<String>('id'),
      poiId: memory.readNullable<String>('poi_id'),
      travelPlaceId: memory.readNullable<String>('travel_place_id'),
      geoLink: geo?.data.cast<String, Object?>(),
      tripId: memory.readNullable<String>('trip_id'),
      title: memory.readNullable<String>('title'),
      note: memory.readNullable<String>('note'),
      entryDateTime: memory.read<int>('entry_date_time'),
      rating: memory.readNullable<int>('rating'),
      photos: photos
          .map(
            (row) => _MemoryTrashPhoto(
              id: row.read<String>('id'),
              localPath: row.read<String>('local_path'),
              thumbnailPath: row.readNullable<String>('thumbnail_path'),
              createdAt: row.read<int>('created_at'),
              exifData: row.readNullable<String>('exif_data'),
            ),
          )
          .toList(growable: false),
      selections: selections
          .map(
            (row) => _BookSelectionSnapshot(
              projectId: row.read<String>('project_id'),
              sortOrder: row.read<int>('sort_order'),
              included: row.read<int>('is_included') == 1,
            ),
          )
          .toList(growable: false),
      pages: pages
          .map(
            (row) => _BookPageSnapshot(
              id: row.read<String>('id'),
              projectId: row.read<String>('project_id'),
              pageNumber: row.read<int>('page_number'),
              pageKind: row.read<String>('page_kind'),
              templateId: row.read<String>('template_id'),
              isManual: row.read<int>('is_manual') == 1,
              specJson: row.read<String>('spec_json'),
              createdAt: row.read<int>('created_at'),
              updatedAt: row.read<int>('updated_at'),
            ),
          )
          .toList(growable: false),
      photoMetrics: photoMetrics
          .map(
            (row) => _TravelBookPhotoMetricSnapshot(
              photoId: row.read<String>('photo_id'),
              width: row.read<int>('width'),
              height: row.read<int>('height'),
              orientation: row.read<String>('orientation'),
              dominantColorHex: row.readNullable<String>('dominant_color_hex'),
              updatedAt: row.read<int>('updated_at'),
            ),
          )
          .toList(growable: false),
    );
  }

  Future<String?> _existingUserPoiId(String? id) async {
    if (id == null || id.isEmpty) return null;
    final row = await _db
        .customSelect(
          'SELECT id FROM user_pois WHERE id=? LIMIT 1',
          variables: [Variable.withString(id)],
        )
        .getSingleOrNull();
    return row == null ? null : id;
  }

  Future<String?> _existingId(String table, String? id) async {
    if (id == null || id.isEmpty) return null;
    final row = await _db
        .customSelect(
          'SELECT id FROM $table WHERE id = ? LIMIT 1',
          variables: [Variable.withString(id)],
        )
        .getSingleOrNull();
    return row == null ? null : id;
  }

  void _notifyMemoryGraphChanged() {
    _db.notifyUpdates({
      TableUpdate.onTable(_db.memoryEntries),
      TableUpdate.onTable(_db.photos),
      TableUpdate.onTable(_db.travelBookPages),
      TableUpdate.onTable(_db.travelBookMemorySelections),
      TableUpdate.onTable(_db.travelBookProjects),
      const TableUpdate('memory_geo_links', kind: UpdateKind.update),
    });
  }

  void _notifyMemoryGeoLink(Map<String, Object?>? geoLink) {
    if (geoLink == null) return;
    _db.notifyMemoryGeographyChanged(
      countryId: geoLink['country_iso2'] as String?,
      destinationId: geoLink['destination_stable_id'] as String?,
      referencePoiId: geoLink['reference_poi_stable_id'] as String?,
      userPoiId: geoLink['user_poi_id'] as String?,
    );
  }

  Future<void> _registerSnapshotMedia(_MemoryTrashSnapshot snapshot) async {
    for (final photo in snapshot.photos) {
      await _mediaReferences.registerMemoryPhoto(
        photoId: photo.id,
        localPath: photo.localPath,
        thumbnailPath: photo.thumbnailPath,
      );
    }
  }

  Future<List<String?>> _pathsEligibleForTrash(
    _MemoryTrashSnapshot snapshot,
  ) async {
    final eligible = <String?>[];
    for (final photo in snapshot.photos) {
      final usedElsewhere = await _mediaReferences
          .hasLiveReferencesOutsideMemory(
            path: photo.localPath,
            memoryId: snapshot.memoryId,
          );
      if (!usedElsewhere) {
        eligible.add(photo.localPath);
        if (photo.thumbnailPath != null) eligible.add(photo.thumbnailPath);
      }
    }
    return eligible;
  }

  Future<void> _restoreBookReferences(_MemoryTrashSnapshot snapshot) async {
    for (final selection in snapshot.selections) {
      final exists = await _existingId(
        'travel_book_projects',
        selection.projectId,
      );
      if (exists == null) continue;
      await _db.customStatement(
        '''
        INSERT OR IGNORE INTO travel_book_memory_selections
          (project_id, memory_id, sort_order, is_included)
        VALUES (?, ?, ?, ?)
        ''',
        [
          selection.projectId,
          snapshot.memoryId,
          selection.sortOrder,
          selection.included ? 1 : 0,
        ],
      );
    }
    for (final page in snapshot.pages) {
      final exists = await _existingId('travel_book_projects', page.projectId);
      if (exists == null) continue;
      await _db.customStatement(
        '''
        INSERT OR IGNORE INTO travel_book_pages
          (id, project_id, page_number, page_kind, template_id, memory_id,
           is_manual, spec_json, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          page.id,
          page.projectId,
          page.pageNumber,
          page.pageKind,
          page.templateId,
          snapshot.memoryId,
          page.isManual ? 1 : 0,
          page.specJson,
          page.createdAt,
          page.updatedAt,
        ],
      );
    }
  }

  Future<void> _markProjectsStale(Iterable<String> projectIds) async {
    final ids = projectIds.toSet().toList(growable: false);
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    await _db.customStatement(
      '''
      UPDATE travel_book_projects
      SET preview_state = 'stale', updated_at = ?
      WHERE id IN ($placeholders)
      ''',
      [_clock().millisecondsSinceEpoch, ...ids],
    );
  }
}

class _MemoryTrashSnapshot {
  final String memoryId;
  final String? poiId;
  final String? travelPlaceId;
  final Map<String, Object?>? geoLink;
  final String? tripId;
  final String? title;
  final String? note;
  final int entryDateTime;
  final int? rating;
  final List<_MemoryTrashPhoto> photos;
  final List<_BookSelectionSnapshot> selections;
  final List<_BookPageSnapshot> pages;
  final List<_TravelBookPhotoMetricSnapshot> photoMetrics;
  final List<MediaTrashFile> files;

  const _MemoryTrashSnapshot({
    required this.memoryId,
    required this.poiId,
    required this.travelPlaceId,
    required this.geoLink,
    required this.tripId,
    required this.title,
    required this.note,
    required this.entryDateTime,
    required this.rating,
    required this.photos,
    required this.selections,
    required this.pages,
    required this.photoMetrics,
    this.files = const [],
  });

  List<String?> get photoPaths => [
    for (final photo in photos) photo.localPath,
    for (final photo in photos) photo.thumbnailPath,
  ];

  List<String> get projectIds => {
    ...selections.map((item) => item.projectId),
    ...pages.map((item) => item.projectId),
  }.toList(growable: false);

  Map<String, Object?> toJson({required List<MediaTrashFile> files}) => {
    'memoryId': memoryId,
    'poiId': poiId,
    'travelPlaceId': travelPlaceId,
    'geoLink': geoLink,
    'tripId': tripId,
    'title': title,
    'note': note,
    'entryDateTime': entryDateTime,
    'rating': rating,
    'photos': photos.map((item) => item.toJson()).toList(),
    'selections': selections.map((item) => item.toJson()).toList(),
    'pages': pages.map((item) => item.toJson()).toList(),
    'photoMetrics': photoMetrics.map((item) => item.toJson()).toList(),
    'files': files.map((item) => item.toJson()).toList(),
  };

  factory _MemoryTrashSnapshot.fromJson(Map<String, Object?> json) {
    List<Map<String, Object?>> maps(String key) =>
        ((json[key] as List?) ?? const [])
            .map((item) => (item as Map).cast<String, Object?>())
            .toList(growable: false);
    return _MemoryTrashSnapshot(
      memoryId: json['memoryId']! as String,
      poiId: json['poiId'] as String?,
      travelPlaceId: json['travelPlaceId'] as String?,
      geoLink: (json['geoLink'] as Map?)?.cast<String, Object?>(),
      tripId: json['tripId'] as String?,
      title: json['title'] as String?,
      note: json['note'] as String?,
      entryDateTime: json['entryDateTime']! as int,
      rating: json['rating'] as int?,
      photos: maps('photos').map(_MemoryTrashPhoto.fromJson).toList(),
      selections: maps(
        'selections',
      ).map(_BookSelectionSnapshot.fromJson).toList(),
      pages: maps('pages').map(_BookPageSnapshot.fromJson).toList(),
      photoMetrics: maps(
        'photoMetrics',
      ).map(_TravelBookPhotoMetricSnapshot.fromJson).toList(),
      files: maps('files').map(MediaTrashFile.fromJson).toList(),
    );
  }
}

class _MemoryTrashPhoto {
  final String id;
  final String localPath;
  final String? thumbnailPath;
  final int createdAt;
  final String? exifData;

  const _MemoryTrashPhoto({
    required this.id,
    required this.localPath,
    required this.thumbnailPath,
    required this.createdAt,
    required this.exifData,
  });

  Map<String, Object?> toJson() => {
    'id': id,
    'localPath': localPath,
    'thumbnailPath': thumbnailPath,
    'createdAt': createdAt,
    'exifData': exifData,
  };

  factory _MemoryTrashPhoto.fromJson(Map<String, Object?> json) =>
      _MemoryTrashPhoto(
        id: json['id']! as String,
        localPath: json['localPath']! as String,
        thumbnailPath: json['thumbnailPath'] as String?,
        createdAt: json['createdAt']! as int,
        exifData: json['exifData'] as String?,
      );
}

class _BookSelectionSnapshot {
  final String projectId;
  final int sortOrder;
  final bool included;
  const _BookSelectionSnapshot({
    required this.projectId,
    required this.sortOrder,
    required this.included,
  });
  Map<String, Object?> toJson() => {
    'projectId': projectId,
    'sortOrder': sortOrder,
    'included': included,
  };
  factory _BookSelectionSnapshot.fromJson(Map<String, Object?> json) =>
      _BookSelectionSnapshot(
        projectId: json['projectId']! as String,
        sortOrder: json['sortOrder']! as int,
        included: json['included']! as bool,
      );
}

class _TravelBookPhotoMetricSnapshot {
  final String photoId;
  final int width;
  final int height;
  final String orientation;
  final String? dominantColorHex;
  final int updatedAt;

  const _TravelBookPhotoMetricSnapshot({
    required this.photoId,
    required this.width,
    required this.height,
    required this.orientation,
    required this.dominantColorHex,
    required this.updatedAt,
  });

  Map<String, Object?> toJson() => {
    'photoId': photoId,
    'width': width,
    'height': height,
    'orientation': orientation,
    'dominantColorHex': dominantColorHex,
    'updatedAt': updatedAt,
  };

  factory _TravelBookPhotoMetricSnapshot.fromJson(Map<String, Object?> json) =>
      _TravelBookPhotoMetricSnapshot(
        photoId: json['photoId']! as String,
        width: json['width']! as int,
        height: json['height']! as int,
        orientation: json['orientation']! as String,
        dominantColorHex: json['dominantColorHex'] as String?,
        updatedAt: json['updatedAt']! as int,
      );
}

class _BookPageSnapshot {
  final String id;
  final String projectId;
  final int pageNumber;
  final String pageKind;
  final String templateId;
  final bool isManual;
  final String specJson;
  final int createdAt;
  final int updatedAt;
  const _BookPageSnapshot({
    required this.id,
    required this.projectId,
    required this.pageNumber,
    required this.pageKind,
    required this.templateId,
    required this.isManual,
    required this.specJson,
    required this.createdAt,
    required this.updatedAt,
  });
  Map<String, Object?> toJson() => {
    'id': id,
    'projectId': projectId,
    'pageNumber': pageNumber,
    'pageKind': pageKind,
    'templateId': templateId,
    'isManual': isManual,
    'specJson': specJson,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
  factory _BookPageSnapshot.fromJson(Map<String, Object?> json) =>
      _BookPageSnapshot(
        id: json['id']! as String,
        projectId: json['projectId']! as String,
        pageNumber: json['pageNumber']! as int,
        pageKind: json['pageKind']! as String,
        templateId: json['templateId']! as String,
        isManual: json['isManual']! as bool,
        specJson: json['specJson']! as String,
        createdAt: json['createdAt']! as int,
        updatedAt: json['updatedAt']! as int,
      );
}
