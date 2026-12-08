import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/trip_dao.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/database_diagnostics_service.dart';
import '../../core/services/gallery_service.dart';
import '../../core/services/memory_feed_service.dart';
import '../../core/services/on_this_day_service.dart';
import '../../core/services/stat_drilldown_service.dart';
import '../../core/services/stats_service.dart';
import 'database_providers.dart';
import 'geographic_providers.dart';
import 'operations_providers.dart';

final onThisDayServiceProvider = Provider<OnThisDayService>((ref) {
  return OnThisDayService(ref.watch(databaseProvider));
});

final memoryFeedServiceProvider = Provider<MemoryFeedService>((ref) {
  return MemoryFeedService(
    ref.watch(databaseProvider),
    geoRepositoryLoader: () => ref.read(geoEntityRepositoryProvider.future),
  );
});

final recentTripSummariesProvider = StreamProvider<List<TripSummary>>((ref) {
  ref.watch(destinationUserGeoRevisionProvider);
  return ref.watch(tripDaoProvider).watchTripSummaries(limit: 5);
});

final allTripSummariesProvider = StreamProvider<List<TripSummary>>((ref) {
  ref.watch(destinationUserGeoRevisionProvider);
  return ref.watch(tripDaoProvider).watchTripSummaries();
});

final tripSummaryProvider = StreamProvider.family<TripSummary?, String>((
  ref,
  tripId,
) {
  ref.watch(destinationUserGeoRevisionProvider);
  return ref.watch(tripDaoProvider).watchTripSummary(tripId);
});

final tripProvider = StreamProvider.family<Trip?, String>(
  (ref, tripId) => ref.watch(tripDaoProvider).watchTrip(tripId),
);

final travelStatsServiceProvider = Provider<TravelStatsService>((ref) {
  return TravelStatsService(
    ref.watch(databaseProvider),
    geoRepositoryLoader: () => ref.read(geoEntityRepositoryProvider.future),
  );
});

final statDrilldownServiceProvider = Provider<StatDrilldownService>((ref) {
  return StatDrilldownService(
    ref.watch(databaseProvider),
    geoRepositoryLoader: () => ref.read(geoEntityRepositoryProvider.future),
  );
});

final galleryServiceProvider = Provider<GalleryService>((ref) {
  return GalleryService(
    ref.watch(databaseProvider),
    geoRepositoryLoader: () => ref.read(geoEntityRepositoryProvider.future),
  );
});

final travelStatsProvider = StreamProvider<StatsDashboardData>((ref) {
  // Dashboard stats join raw V1 geography relations/link tables in addition
  // to generated memory/photo/trip tables.
  ref.watch(userGeoRevisionProvider);
  return ref.read(travelStatsServiceProvider).watchDashboardData();
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    database: ref.watch(databaseProvider),
    operationCoordinator: ref.watch(operationCoordinatorProvider),
  );
});

final databaseDiagnosticsServiceProvider = Provider<DatabaseDiagnosticsService>(
  (ref) {
    return DatabaseDiagnosticsService(
      database: ref.watch(databaseProvider),
      geoRepositoryLoader: () => ref.read(geoEntityRepositoryProvider.future),
    );
  },
);
