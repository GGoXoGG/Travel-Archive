import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/media/media_asset_purge_service.dart';
import '../../core/media/media_orphan_reclamation_service.dart';
import '../../core/media/media_reference_store.dart';
import '../../core/media/media_trash_service.dart';
import '../../core/media/photo_derivative_recovery_service.dart';
import '../../core/operations/patch5_operation_recovery_service.dart';
import '../../core/operations/patch5_operation_store.dart';
import '../../core/operations/reversible_operation.dart';
import '../../core/services/memory_creation_service.dart';
import '../../core/services/memory_draft_service.dart';
import '../../core/services/photo_library_service.dart';
import '../../features/memory/application/memory_photo_reversibility_service.dart';
import '../../features/memory/application/memory_reversibility_service.dart';
import '../../features/poi/application/poi_relationship_operation_service.dart';
import '../../features/poi/application/poi_reversibility_service.dart';
import '../../features/trips/application/trip_reversibility_service.dart';
import 'database_providers.dart';
import 'geographic_providers.dart';

final memoryCreationServiceProvider = Provider<MemoryCreationService>((ref) {
  return MemoryCreationService(
    database: ref.watch(databaseProvider),
    memoryDao: ref.watch(memoryDaoProvider),
    statusPropagator: StatusPropagationMemoryAdapter(
      ref.watch(statusPropagationProvider),
    ),
    mediaReferences: ref.watch(mediaReferenceStoreProvider),
    geoContextResolver: (poiId) async {
      if (poiId.startsWith('destination:')) {
        final destinationId = poiId.substring('destination:'.length);
        final repository = await ref.read(geoEntityRepositoryProvider.future);
        final destination = await repository.immutableDestination(
          destinationId,
        );
        if (destination == null) return null;
        return MemoryGeoContext(
          destinationStableId: destination.stableId,
          countryIso2: destination.countryIso2,
          snapshotName: destination.name,
          snapshotLat: destination.lat,
          snapshotLon: destination.lon,
          snapshotCategoryKey: 'destination',
        );
      }
      if (poiId.startsWith('country:')) {
        final countryId = poiId.substring('country:'.length);
        final repository = await ref.read(geoEntityRepositoryProvider.future);
        final country = await repository.immutableCountry(countryId);
        if (country == null) return null;
        return MemoryGeoContext(
          destinationStableId: 'country:${country.iso2}',
          countryIso2: country.iso2,
          snapshotName: country.name,
          snapshotLat: country.lat,
          snapshotLon: country.lon,
          snapshotCategoryKey: 'country',
        );
      }
      final user = await ref.read(userGeoStoreProvider).userPoi(poiId);
      if (user != null) {
        return MemoryGeoContext(
          destinationStableId: user.destinationStableId,
          countryIso2: user.countryIso2,
          userPoiId: user.id,
          snapshotName: user.name,
          snapshotLat: user.lat,
          snapshotLon: user.lon,
          snapshotCategoryKey: user.categoryKey,
        );
      }
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final detail = await repository.immutablePoiDetail(poiId);
      if (detail == null) return null;
      final destination = await repository.immutableDestination(
        detail.poi.destinationStableId,
      );
      if (destination == null) return null;
      return MemoryGeoContext(
        destinationStableId: destination.stableId,
        countryIso2: destination.countryIso2,
        referencePoiStableId: detail.poi.stableId,
        snapshotName: detail.poi.name,
        snapshotLat: detail.poi.lat,
        snapshotLon: detail.poi.lon,
        snapshotCategoryKey: detail.poi.categoryKey,
      );
    },
  );
});

final patch5OperationStoreProvider = Provider<Patch5OperationStore>((ref) {
  return Patch5OperationStore(ref.watch(databaseProvider));
});

/// One application-scoped lease graph coordinates every destructive feature.
/// Service-local coordinators only deduplicate identical buttons and cannot
/// see cross-feature conflicts on the same memory, POI, trip or media asset.
final operationCoordinatorProvider = Provider<OperationCoordinator>((ref) {
  return OperationCoordinator();
});

final mediaTrashServiceProvider = Provider<MediaTrashService>((ref) {
  return MediaTrashService();
});

final mediaReferenceStoreProvider = Provider<MediaReferenceStore>((ref) {
  return MediaReferenceStore(ref.watch(databaseProvider));
});

/// The sole application entry point for permanent physical-media cleanup.
/// Presentation surfaces must request this service rather than deleting paths.
final mediaAssetPurgeServiceProvider = Provider<MediaAssetPurgeService>((ref) {
  return MediaAssetPurgeService(
    database: ref.watch(databaseProvider),
    operations: ref.watch(patch5OperationStoreProvider),
    references: ref.watch(mediaReferenceStoreProvider),
    trash: ref.watch(mediaTrashServiceProvider),
    coordinator: ref.watch(operationCoordinatorProvider),
  );
});

final mediaOrphanReclamationServiceProvider =
    Provider<MediaOrphanReclamationService>((ref) {
      return MediaOrphanReclamationService(
        database: ref.watch(databaseProvider),
        operations: ref.watch(patch5OperationStoreProvider),
        references: ref.watch(mediaReferenceStoreProvider),
        trash: ref.watch(mediaTrashServiceProvider),
        coordinator: ref.watch(operationCoordinatorProvider),
      );
    });

final photoDerivativeRecoveryServiceProvider =
    Provider<PhotoDerivativeRecoveryService>((ref) {
      return PhotoDerivativeRecoveryService(
        database: ref.watch(databaseProvider),
        references: ref.watch(mediaReferenceStoreProvider),
      );
    });

final memoryReversibilityServiceProvider = Provider<MemoryReversibilityService>(
  (ref) {
    return MemoryReversibilityService(
      database: ref.watch(databaseProvider),
      operations: ref.watch(patch5OperationStoreProvider),
      mediaTrash: ref.watch(mediaTrashServiceProvider),
      mediaReferences: ref.watch(mediaReferenceStoreProvider),
      statusPropagation: ref.watch(statusPropagationProvider),
      coordinator: ref.watch(operationCoordinatorProvider),
    );
  },
);

final memoryPhotoReversibilityServiceProvider =
    Provider<MemoryPhotoReversibilityService>((ref) {
      return MemoryPhotoReversibilityService(
        database: ref.watch(databaseProvider),
        operations: ref.watch(patch5OperationStoreProvider),
        mediaTrash: ref.watch(mediaTrashServiceProvider),
        mediaReferences: ref.watch(mediaReferenceStoreProvider),
        coordinator: ref.watch(operationCoordinatorProvider),
      );
    });

final tripReversibilityServiceProvider = Provider<TripReversibilityService>((
  ref,
) {
  return TripReversibilityService(
    database: ref.watch(databaseProvider),
    operations: ref.watch(patch5OperationStoreProvider),
    mediaTrash: ref.watch(mediaTrashServiceProvider),
    mediaReferences: ref.watch(mediaReferenceStoreProvider),
    coordinator: ref.watch(operationCoordinatorProvider),
  );
});

final patch5OperationRecoveryServiceProvider =
    Provider<Patch5OperationRecoveryService>((ref) {
      return Patch5OperationRecoveryService(
        store: ref.watch(patch5OperationStoreProvider),
        mediaTrash: ref.watch(mediaTrashServiceProvider),
        mediaReferences: ref.watch(mediaReferenceStoreProvider),
        database: ref.watch(databaseProvider),
      );
    });

final poiReversibilityServiceProvider = Provider<PoiReversibilityService>((
  ref,
) {
  return PoiReversibilityService(
    database: ref.watch(databaseProvider),
    operations: ref.watch(patch5OperationStoreProvider),
    statusPropagation: ref.watch(statusPropagationProvider),
    coordinator: ref.watch(operationCoordinatorProvider),
  );
});

final poiRelationshipOperationServiceProvider =
    Provider<PoiRelationshipOperationService>((ref) {
      return PoiRelationshipOperationService(
        database: ref.watch(databaseProvider),
        propagation: ref.watch(statusPropagationProvider),
        operations: ref.watch(patch5OperationStoreProvider),
        coordinator: ref.watch(operationCoordinatorProvider),
      );
    });

final photoLibraryServiceProvider = Provider<PhotoLibraryService>((ref) {
  return PhotoLibraryService();
});

final memoryDraftServiceProvider = Provider<MemoryDraftService>((ref) {
  return MemoryDraftService(ref.watch(databaseProvider));
});
