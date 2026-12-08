import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/restore_service.dart';
import 'database_providers.dart';
import 'operations_providers.dart';
import 'offline_map_providers.dart';
import 'travel_book_providers.dart';

final restoreServiceProvider = Provider<RestoreService>((ref) {
  return RestoreService();
});

final restoreCoordinatorProvider = Provider<RestoreCoordinator>((ref) {
  return RestoreCoordinator(
    database: ref.watch(databaseProvider),
    restoreService: ref.watch(restoreServiceProvider),
    operationCoordinator: ref.watch(operationCoordinatorProvider),
    quiesceDataPlane: () async {
      await ref.read(offlineMapDownloadCoordinatorProvider).quiesce();
      await ref
          .read(travelBookProjectServiceProvider)
          .quiesceForDataPlaneRestore();
    },
    resumeDataPlane: () async {
      ref
          .read(offlineMapDownloadCoordinatorProvider)
          .resumeAcceptingOperations();
      ref.read(travelBookProjectServiceProvider).resumeAfterDataPlaneRestore();
    },
    onDatabaseReplaced: () {
      ref.read(databaseGenerationProvider.notifier).bump();
    },
  );
});
