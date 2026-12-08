import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../database/daos/memory_dao.dart';
import '../media/media_reference_store.dart';
import '../media/media_trash_service.dart';
import '../operations/patch5_operation_store.dart';
import '../utils/file_manager.dart';
import '../utils/id_generator.dart';
import 'status_propagation_service.dart';

class MemoryCreationRequest {
  /// A photo-led import may intentionally create an unassigned memory when no
  /// reliable place can be resolved. Existing place-led creation flows still
  /// pass a non-null POI and retain their original behavior.
  final String? poiId;
  final String? tripId;
  final String? title;
  final String? note;
  final int entryDateTime;
  final int? rating;
  final List<MemoryCreationPhotoInput> photos;
  final bool clearDraftOnSuccess;
  final MemoryGeoContext? geoContext;

  const MemoryCreationRequest({
    required this.poiId,
    required this.entryDateTime,
    this.tripId,
    this.title,
    this.note,
    this.rating,
    this.photos = const <MemoryCreationPhotoInput>[],
    this.clearDraftOnSuccess = false,
    this.geoContext,
  });
}

class MemoryCreationPhotoInput {
  final String sourcePath;
  final int createdAt;
  final String? fingerprint;

  const MemoryCreationPhotoInput({
    required this.sourcePath,
    required this.createdAt,
    this.fingerprint,
  });
}

class MemoryCreationResult {
  final String memoryId;
  final PropagationResult propagationResult;
  final int photoCount;
  final int skippedDuplicatePhotoCount;

  const MemoryCreationResult({
    required this.memoryId,
    required this.propagationResult,
    required this.photoCount,
    this.skippedDuplicatePhotoCount = 0,
  });
}

class MemoryUpdateRequest {
  final String memoryId;
  final String? tripId;
  final String? title;
  final String? note;
  final int entryDateTime;
  final int? rating;
  final List<MemoryCreationPhotoInput> addedPhotos;
  final List<String> photoIdsToDelete;

  const MemoryUpdateRequest({
    required this.memoryId,
    required this.entryDateTime,
    this.tripId,
    this.title,
    this.note,
    this.rating,
    this.addedPhotos = const <MemoryCreationPhotoInput>[],
    this.photoIdsToDelete = const <String>[],
  });
}

class MemoryUpdateResult {
  final String memoryId;
  final int addedPhotoCount;
  final int deletedPhotoCount;
  final int skippedDuplicatePhotoCount;

  const MemoryUpdateResult({
    required this.memoryId,
    required this.addedPhotoCount,
    required this.deletedPhotoCount,
    this.skippedDuplicatePhotoCount = 0,
  });
}

class StoredMemoryPhoto {
  final String id;
  final String localPath;
  final String? thumbnailPath;
  final int createdAt;

  const StoredMemoryPhoto({
    required this.id,
    required this.localPath,
    required this.thumbnailPath,
    required this.createdAt,
  });
}

abstract class MemoryPhotoStore {
  Future<StoredMemoryPhoto> persistPhoto({
    required String photoId,
    required String sourcePath,
    required int createdAt,
  });

  Future<void> deleteStoredPhotos(Iterable<StoredMemoryPhoto> photos);
}

class AppMemoryPhotoStore implements MemoryPhotoStore {
  const AppMemoryPhotoStore();

  @override
  Future<StoredMemoryPhoto> persistPhoto({
    required String photoId,
    required String sourcePath,
    required int createdAt,
  }) async {
    String? localPath;
    String? thumbnailPath;
    try {
      localPath = await FileManager.savePhotoPath(photoId, sourcePath);
      thumbnailPath = await FileManager.generateThumbnail(photoId, localPath);
      return StoredMemoryPhoto(
        id: photoId,
        localPath: localPath,
        thumbnailPath: thumbnailPath,
        createdAt: createdAt,
      );
    } catch (_) {
      await FileManager.deletePhotoFiles(localPath, thumbnailPath);
      rethrow;
    }
  }

  @override
  Future<void> deleteStoredPhotos(Iterable<StoredMemoryPhoto> photos) async {
    for (final photo in photos) {
      await FileManager.deletePhotoFiles(photo.localPath, photo.thumbnailPath);
    }
  }
}

abstract class MemoryCreationStatusPropagator {
  Future<PropagationResult> onMemoryAdded({required String poiId});
}

class StatusPropagationMemoryAdapter implements MemoryCreationStatusPropagator {
  final StatusPropagationService _delegate;

  const StatusPropagationMemoryAdapter(this._delegate);

  @override
  Future<PropagationResult> onMemoryAdded({required String poiId}) {
    return _delegate.onMemoryAddedStrict(poiId: poiId);
  }
}

class MemoryGeoContext {
  final String destinationStableId;
  final String countryIso2;
  final String? referencePoiStableId;
  final String? userPoiId;
  final String? snapshotName;
  final double? snapshotLat;
  final double? snapshotLon;
  final String? snapshotCategoryKey;

  const MemoryGeoContext({
    required this.destinationStableId,
    required this.countryIso2,
    this.referencePoiStableId,
    this.userPoiId,
    this.snapshotName,
    this.snapshotLat,
    this.snapshotLon,
    this.snapshotCategoryKey,
  });
}

typedef MemoryGeoContextResolver =
    Future<MemoryGeoContext?> Function(String poiId);

class MemoryCreationService {
  final AppDatabase _database;
  final MemoryDao _memoryDao;
  final MemoryCreationStatusPropagator _statusPropagator;
  final MemoryPhotoStore _photoStore;
  final MediaReferenceStore _mediaReferences;
  final Patch5OperationStore _operations;
  final MediaTrashService _mediaTrash;
  final DateTime Function() _clock;
  final MemoryGeoContextResolver? _geoContextResolver;

  MemoryCreationService({
    required AppDatabase database,
    required MemoryDao memoryDao,
    required MemoryCreationStatusPropagator statusPropagator,
    MemoryPhotoStore? photoStore,
    MediaReferenceStore? mediaReferences,
    Patch5OperationStore? operations,
    MediaTrashService? mediaTrash,
    DateTime Function()? clock,
    MemoryGeoContextResolver? geoContextResolver,
  }) : _database = database,
       _memoryDao = memoryDao,
       _statusPropagator = statusPropagator,
       _photoStore = photoStore ?? const AppMemoryPhotoStore(),
       _mediaReferences = mediaReferences ?? MediaReferenceStore(database),
       _operations = operations ?? Patch5OperationStore(database),
       _mediaTrash = mediaTrash ?? MediaTrashService(),
       _clock = clock ?? DateTime.now,
       _geoContextResolver = geoContextResolver;

  Future<MemoryCreationResult> createMemory(
    MemoryCreationRequest request,
  ) async {
    final poiId = _normalizeNullableText(request.poiId);

    final memoryId = IdGenerator.uuid();
    final geoContext =
        request.geoContext ??
        (poiId == null ? null : await _geoContextResolver?.call(poiId));
    final placeId = geoContext?.destinationStableId;

    final storedPhotos = <StoredMemoryPhoto>[];
    final fingerprintTokensByPhotoId = <String, String>{};
    final seenFingerprintTokens = <String>{};
    var skippedDuplicatePhotoCount = 0;
    String? duplicateMemoryId;

    try {
      for (final input in request.photos) {
        final sourcePath = input.sourcePath.trim();
        if (sourcePath.isEmpty) {
          throw ArgumentError.value(
            input.sourcePath,
            'sourcePath',
            'sourcePath cannot be empty',
          );
        }

        final fingerprintToken = await _photoFingerprintTokenForInput(input);
        if (fingerprintToken != null) {
          if (!seenFingerprintTokens.add(fingerprintToken)) {
            skippedDuplicatePhotoCount++;
            continue;
          }
          final existingMemoryId = await _memoryDao
              .getMemoryIdByPhotoFingerprintToken(fingerprintToken);
          if (existingMemoryId != null) {
            duplicateMemoryId ??= existingMemoryId;
            skippedDuplicatePhotoCount++;
            continue;
          }
        }

        final storedPhoto = await _photoStore.persistPhoto(
          photoId: IdGenerator.uuid(),
          sourcePath: sourcePath,
          createdAt: input.createdAt,
        );
        storedPhotos.add(storedPhoto);
        if (fingerprintToken != null) {
          fingerprintTokensByPhotoId[storedPhoto.id] = fingerprintToken;
        }
      }

      if (storedPhotos.isEmpty &&
          request.photos.isNotEmpty &&
          duplicateMemoryId != null &&
          !_hasNonPhotoMemoryContent(
            title: request.title,
            note: request.note,
            rating: request.rating,
            tripId: request.tripId,
          )) {
        if (request.clearDraftOnSuccess) {
          await _database.delete(_database.memoryDrafts).go();
        }
        return MemoryCreationResult(
          memoryId: duplicateMemoryId,
          propagationResult: PropagationResult(),
          photoCount: 0,
          skippedDuplicatePhotoCount: skippedDuplicatePhotoCount,
        );
      }

      late final PropagationResult propagationResult;
      await _database.transaction(() async {
        await _memoryDao.insertMemory(
          MemoryEntriesCompanion(
            id: Value(memoryId),
            poiId: Value(poiId),
            travelPlaceId: Value(placeId),
            tripId: Value(_normalizeNullableText(request.tripId)),
            title: Value(_normalizeNullableText(request.title)),
            note: Value(_normalizeNullableText(request.note)),
            entryDateTime: Value(request.entryDateTime),
            rating: Value(request.rating),
          ),
        );

        if (geoContext != null) {
          await _database.customStatement(
            '''INSERT INTO memory_geo_links(
                 memory_id,reference_poi_stable_id,user_poi_id,
                 destination_stable_id,country_iso2,snapshot_name,
                 snapshot_lat,snapshot_lon,snapshot_category_key)
               VALUES(?,?,?,?,?,?,?,?,?)''',
            [
              memoryId,
              geoContext.referencePoiStableId,
              geoContext.userPoiId,
              geoContext.destinationStableId,
              geoContext.countryIso2,
              geoContext.snapshotName,
              geoContext.snapshotLat,
              geoContext.snapshotLon,
              geoContext.snapshotCategoryKey,
            ],
          );
        }

        for (final photo in storedPhotos) {
          await _memoryDao.insertPhoto(
            PhotosCompanion(
              id: Value(photo.id),
              memoryEntryId: Value(memoryId),
              localPath: Value(photo.localPath),
              thumbnailPath: Value(photo.thumbnailPath),
              createdAt: Value(photo.createdAt),
              exifData: Value(fingerprintTokensByPhotoId[photo.id]),
            ),
          );
          await _mediaReferences.registerMemoryPhoto(
            photoId: photo.id,
            localPath: photo.localPath,
            thumbnailPath: photo.thumbnailPath,
          );
        }

        propagationResult = poiId == null
            ? PropagationResult()
            : await _statusPropagator.onMemoryAdded(poiId: poiId);
        if (request.clearDraftOnSuccess) {
          await _database.delete(_database.memoryDrafts).go();
        }
      });
      if (geoContext != null) {
        _database.notifyMemoryGeographyChanged(
          countryId: geoContext.countryIso2,
          destinationId: geoContext.destinationStableId,
          referencePoiId: geoContext.referencePoiStableId,
          userPoiId: geoContext.userPoiId,
        );
      }

      return MemoryCreationResult(
        memoryId: memoryId,
        propagationResult: propagationResult,
        photoCount: storedPhotos.length,
        skippedDuplicatePhotoCount: skippedDuplicatePhotoCount,
      );
    } catch (_) {
      await _cleanupStoredPhotos(storedPhotos);
      rethrow;
    }
  }

  Future<MemoryUpdateResult> updateMemory(MemoryUpdateRequest request) async {
    final memoryId = request.memoryId.trim();
    if (memoryId.isEmpty) {
      throw ArgumentError.value(
        request.memoryId,
        'memoryId',
        'memoryId cannot be empty',
      );
    }

    final existingMemory = await _memoryDao.getMemory(memoryId);
    final geoEvidenceDateChanged =
        existingMemory.entryDateTime != request.entryDateTime;

    final storedPhotos = <StoredMemoryPhoto>[];
    final fingerprintTokensByPhotoId = <String, String>{};
    final seenFingerprintTokens = <String>{};
    var skippedDuplicatePhotoCount = 0;
    final photoIdsToDelete = request.photoIdsToDelete
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    var databaseCommitted = false;

    try {
      for (final input in request.addedPhotos) {
        final sourcePath = input.sourcePath.trim();
        if (sourcePath.isEmpty) {
          throw ArgumentError.value(
            input.sourcePath,
            'sourcePath',
            'sourcePath cannot be empty',
          );
        }

        final fingerprintToken = await _photoFingerprintTokenForInput(input);
        if (fingerprintToken != null) {
          if (!seenFingerprintTokens.add(fingerprintToken)) {
            skippedDuplicatePhotoCount++;
            continue;
          }
          final existingMemoryId = await _memoryDao
              .getMemoryIdByPhotoFingerprintToken(fingerprintToken);
          if (existingMemoryId != null) {
            skippedDuplicatePhotoCount++;
            continue;
          }
        }

        final storedPhoto = await _photoStore.persistPhoto(
          photoId: IdGenerator.uuid(),
          sourcePath: sourcePath,
          createdAt: input.createdAt,
        );
        storedPhotos.add(storedPhoto);
        if (fingerprintToken != null) {
          fingerprintTokensByPhotoId[storedPhoto.id] = fingerprintToken;
        }
      }

      final deletedPhotos = <_MemoryPhotoRemovalSnapshot>[];
      for (final photoId in photoIdsToDelete) {
        final photo = await _memoryDao.getPhoto(photoId);
        if (photo.memoryEntryId != memoryId) {
          throw StateError('A photo can only be removed from its own memory.');
        }
        deletedPhotos.add(await _snapshotForRemoval(photo));
      }

      final removal = await _stagePhotoRemovals(
        memoryId: memoryId,
        photos: deletedPhotos,
      );

      try {
        await _database.transaction(() async {
          await _memoryDao.updateMemory(
            memoryId,
            MemoryEntriesCompanion(
              tripId: Value(_normalizeNullableText(request.tripId)),
              title: Value(_normalizeNullableText(request.title)),
              note: Value(_normalizeNullableText(request.note)),
              entryDateTime: Value(request.entryDateTime),
              rating: Value(request.rating),
            ),
          );

          for (final photo in storedPhotos) {
            await _memoryDao.insertPhoto(
              PhotosCompanion(
                id: Value(photo.id),
                memoryEntryId: Value(memoryId),
                localPath: Value(photo.localPath),
                thumbnailPath: Value(photo.thumbnailPath),
                createdAt: Value(photo.createdAt),
                exifData: Value(fingerprintTokensByPhotoId[photo.id]),
              ),
            );
            await _mediaReferences.registerMemoryPhoto(
              photoId: photo.id,
              localPath: photo.localPath,
              thumbnailPath: photo.thumbnailPath,
            );
          }

          for (final photo in deletedPhotos) {
            final trashEntryId = removal.trashEntryIds[photo.photoId]!;
            await _database.customStatement(
              '''INSERT INTO patch5_trash_entries
                 (id, operation_id, entity_kind, entity_id, snapshot_json,
                  trashed_at, purge_after)
                 VALUES (?, ?, 'memory_photo', ?, ?, ?, ?)''',
              [
                trashEntryId,
                removal.operationId,
                photo.photoId,
                jsonEncode(
                  photo.toJson(files: removal.filesByPhoto[photo.photoId]),
                ),
                removal.now.millisecondsSinceEpoch,
                removal.now
                    .add(const Duration(days: 30))
                    .millisecondsSinceEpoch,
              ],
            );
            await _memoryDao.deletePhoto(photo.photoId);
            await _database.customStatement(
              '''UPDATE travel_book_projects
                 SET cover_photo_id = NULL, preview_state = 'stale', updated_at = ?
                 WHERE cover_photo_id = ?''',
              [removal.now.millisecondsSinceEpoch, photo.photoId],
            );
            final assetId = await _mediaReferences.ensureAsset(
              originalPath: photo.localPath,
            );
            await _mediaReferences.unlink(
              assetId: assetId,
              ownerKind: MediaReferenceOwnerKind.memoryPhoto,
              ownerId: photo.photoId,
            );
          }
          for (final file in removal.stagedFiles) {
            await _mediaReferences.markTrashedByPath(file.originalPath);
          }
          if (removal.operationId != null) {
            await _operations.mark(
              removal.operationId!,
              Patch5OperationState.databaseCommitted,
            );
          }
        });
        databaseCommitted = true;
        if (geoEvidenceDateChanged ||
            storedPhotos.isNotEmpty ||
            deletedPhotos.isNotEmpty) {
          final linkedGeo = await _database
              .customSelect(
                '''SELECT country_iso2,destination_stable_id,
                      reference_poi_stable_id,user_poi_id
               FROM memory_geo_links WHERE memory_id=? LIMIT 1''',
                variables: [Variable.withString(memoryId)],
              )
              .getSingleOrNull();
          if (linkedGeo != null) {
            _database.notifyMemoryGeographyChanged(
              countryId: linkedGeo.readNullable<String>('country_iso2'),
              destinationId: linkedGeo.readNullable<String>(
                'destination_stable_id',
              ),
              referencePoiId: linkedGeo.readNullable<String>(
                'reference_poi_stable_id',
              ),
              userPoiId: linkedGeo.readNullable<String>('user_poi_id'),
            );
          }
        }
      } catch (_) {
        await _rollbackStagedPhotoRemovals(removal);
        rethrow;
      }
      if (removal.operationId != null) {
        try {
          await _operations.mark(
            removal.operationId!,
            Patch5OperationState.completed,
          );
        } catch (_) {
          // The memory/photo/media transaction is already durable. Never turn
          // a terminal journal write failure into data loss or a false failed
          // save; startup recovery can complete databaseCommitted operations.
        }
      }

      return MemoryUpdateResult(
        memoryId: memoryId,
        addedPhotoCount: storedPhotos.length,
        deletedPhotoCount: deletedPhotos.length,
        skippedDuplicatePhotoCount: skippedDuplicatePhotoCount,
      );
    } catch (_) {
      if (!databaseCommitted) {
        await _cleanupStoredPhotos(storedPhotos);
      }
      rethrow;
    }
  }

  Future<_StagedMemoryPhotoRemovals> _stagePhotoRemovals({
    required String memoryId,
    required List<_MemoryPhotoRemovalSnapshot> photos,
  }) async {
    if (photos.isEmpty) return _StagedMemoryPhotoRemovals.empty();

    final operationId = IdGenerator.uuid();
    final now = _clock();
    final filesByPhoto = <String, List<MediaTrashFile>>{};
    final uniquePaths = <String>{};
    final removedPhotoIds = photos.map((photo) => photo.photoId).toSet();
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'memory_update_photo_removal',
        idempotencyKey: 'memory-update:$memoryId:$operationId',
        payload: {
          'memoryId': memoryId,
          'photoIds': photos.map((p) => p.photoId).toList(),
        },
      );
      for (final photo in photos) {
        await _mediaReferences.registerMemoryPhoto(
          photoId: photo.photoId,
          localPath: photo.localPath,
          thumbnailPath: photo.thumbnailPath,
        );
        final shared = await _mediaReferences.hasLiveReferencesOutsideMemory(
          path: photo.localPath,
          memoryId: memoryId,
          excludedPhotoIds: removedPhotoIds,
        );
        if (!shared) {
          uniquePaths.add(photo.localPath);
          if (photo.thumbnailPath != null) {
            uniquePaths.add(photo.thumbnailPath!);
          }
        }
      }
      final staged = await _mediaTrash.moveToTrash(
        operationId: operationId,
        paths: uniquePaths,
      );
      final byOriginalPath = {
        for (final file in staged) file.originalPath: file,
      };
      final claimedPaths = <String>{};
      for (final photo in photos) {
        final files = <MediaTrashFile>[];
        for (final path in [photo.localPath, photo.thumbnailPath]) {
          if (path == null || !claimedPaths.add(path)) continue;
          final file = byOriginalPath[path];
          if (file != null) files.add(file);
        }
        filesByPhoto[photo.photoId] = files;
      }
      await _operations.updatePayload(operationId, {
        'memoryId': memoryId,
        'photoIds': photos.map((photo) => photo.photoId).toList(),
        'files': staged.map((file) => file.toJson()).toList(),
      });
      await _operations.mark(operationId, Patch5OperationState.filesStaged);
      return _StagedMemoryPhotoRemovals(
        operationId: operationId,
        now: now,
        stagedFiles: staged,
        filesByPhoto: filesByPhoto,
        trashEntryIds: {
          for (final photo in photos) photo.photoId: IdGenerator.uuid(),
        },
      );
    } catch (_) {
      try {
        await _mediaTrash.restore(
          filesByPhoto.values.expand((files) => files),
          requireEveryFile: false,
        );
        await _operations.mark(
          operationId,
          Patch5OperationState.rolledBack,
          errorCode: 'memory_update_photo_staging_failed',
        );
      } catch (_) {
        await _operations.mark(
          operationId,
          Patch5OperationState.recoveryRequired,
          errorCode: 'memory_update_photo_staging_rollback_failed',
        );
      }
      rethrow;
    }
  }

  Future<void> _rollbackStagedPhotoRemovals(
    _StagedMemoryPhotoRemovals removals,
  ) async {
    if (removals.operationId == null) return;
    try {
      if (removals.stagedFiles.isNotEmpty) {
        await _mediaTrash.restore(removals.stagedFiles);
      }
      await _operations.mark(
        removals.operationId!,
        Patch5OperationState.rolledBack,
        errorCode: 'memory_update_database_rollback',
      );
    } catch (_) {
      await _operations.mark(
        removals.operationId!,
        Patch5OperationState.recoveryRequired,
        errorCode: 'memory_update_database_rollback_failed',
      );
    }
  }

  Future<_MemoryPhotoRemovalSnapshot> _snapshotForRemoval(Photo photo) async {
    final metric = await _database
        .customSelect(
          '''SELECT width, height, orientation, dominant_color_hex, updated_at
             FROM travel_book_photo_metrics WHERE photo_id = ? LIMIT 1''',
          variables: [Variable.withString(photo.id)],
        )
        .getSingleOrNull();
    final covers = await _database
        .customSelect(
          'SELECT id FROM travel_book_projects WHERE cover_photo_id = ?',
          variables: [Variable.withString(photo.id)],
        )
        .get();
    return _MemoryPhotoRemovalSnapshot(
      photoId: photo.id,
      memoryId: photo.memoryEntryId,
      localPath: photo.localPath,
      thumbnailPath: photo.thumbnailPath,
      createdAt: photo.createdAt,
      exifData: photo.exifData,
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
      coverProjectIds: covers.map((cover) => cover.read<String>('id')).toList(),
    );
  }

  String? _normalizeNullableText(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  bool _hasNonPhotoMemoryContent({
    required String? title,
    required String? note,
    required int? rating,
    required String? tripId,
  }) {
    return _normalizeNullableText(title) != null ||
        _normalizeNullableText(note) != null ||
        _normalizeNullableText(tripId) != null ||
        rating != null;
  }

  Future<String?> _photoFingerprintTokenForInput(
    MemoryCreationPhotoInput input,
  ) async {
    // Resolve every file-backed flow (imported assets included) to the same
    // content identity. Asset IDs are platform-local and cannot catch the
    // same image added later through quick-add or a file picker.
    try {
      final source = File(input.sourcePath);
      if (await source.exists()) {
        final digest = await sha256.bind(source.openRead()).first;
        return 'memory_map_photo_sha256:$digest';
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('memory_photo_fingerprint_failed type=${error.runtimeType}');
      }
    }
    return _photoFingerprintToken(input.fingerprint);
  }

  String? _photoFingerprintToken(String? fingerprint) {
    final normalized = fingerprint?.trim();
    if (normalized == null || normalized.isEmpty) return null;
    return 'memory_map_photo_fingerprint:$normalized';
  }

  Future<void> _cleanupStoredPhotos(
    List<StoredMemoryPhoto> storedPhotos,
  ) async {
    try {
      await _photoStore.deleteStoredPhotos(storedPhotos);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('memory_photo_cleanup_failed type=${error.runtimeType}');
      }
    }
  }
}

class _StagedMemoryPhotoRemovals {
  final String? operationId;
  final DateTime now;
  final List<MediaTrashFile> stagedFiles;
  final Map<String, List<MediaTrashFile>> filesByPhoto;
  final Map<String, String> trashEntryIds;

  const _StagedMemoryPhotoRemovals({
    required this.operationId,
    required this.now,
    required this.stagedFiles,
    required this.filesByPhoto,
    required this.trashEntryIds,
  });

  _StagedMemoryPhotoRemovals.empty()
    : operationId = null,
      now = DateTime.fromMillisecondsSinceEpoch(0),
      stagedFiles = const <MediaTrashFile>[],
      filesByPhoto = const <String, List<MediaTrashFile>>{},
      trashEntryIds = const <String, String>{};
}

class _MemoryPhotoRemovalSnapshot {
  final String photoId;
  final String memoryId;
  final String localPath;
  final String? thumbnailPath;
  final int createdAt;
  final String? exifData;
  final Map<String, Object?>? metric;
  final List<String> coverProjectIds;

  const _MemoryPhotoRemovalSnapshot({
    required this.photoId,
    required this.memoryId,
    required this.localPath,
    required this.thumbnailPath,
    required this.createdAt,
    required this.exifData,
    required this.metric,
    required this.coverProjectIds,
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
    'files': (files ?? const <MediaTrashFile>[])
        .map((file) => file.toJson())
        .toList(growable: false),
  };
}
