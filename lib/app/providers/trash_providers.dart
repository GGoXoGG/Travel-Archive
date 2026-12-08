import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/trash/trash_service.dart';
import 'database_providers.dart';
import 'operations_providers.dart';
import 'travel_book_providers.dart';

final trashServiceProvider = Provider<TrashService>((ref) {
  return TrashService(
    database: ref.watch(databaseProvider),
    memories: ref.watch(memoryReversibilityServiceProvider),
    photos: ref.watch(memoryPhotoReversibilityServiceProvider),
    trips: ref.watch(tripReversibilityServiceProvider),
    pois: ref.watch(poiReversibilityServiceProvider),
    travelBooks: ref.watch(travelBookReversibilityServiceProvider),
    mediaPurge: ref.watch(mediaAssetPurgeServiceProvider),
    mediaReclamation: ref.watch(mediaOrphanReclamationServiceProvider),
  );
});

/// UI mutations invalidate this projection after a completed Trash action.
/// The operation journal maintains the Trash table through raw SQL.
final trashItemsProvider = FutureProvider.autoDispose<List<TrashItem>>((ref) {
  return ref.watch(trashServiceProvider).loadActiveItems();
});
