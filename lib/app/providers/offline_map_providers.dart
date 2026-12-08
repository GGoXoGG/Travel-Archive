import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/offline_map/offline_map_download_coordinator.dart';
import '../../core/offline_map/offline_map_gateway.dart';
import '../../core/offline_map/offline_map_models.dart';
import '../../core/offline_map/offline_map_repository.dart';
import '../../core/services/provider_log_sanitizer.dart';
import 'database_providers.dart';
import 'geographic_providers.dart';
import 'operations_providers.dart';

/// Production offline flow. This owns MapLibre's native shared offline store;
/// UI code communicates with it only through the repository/coordinator.
final offlineMapRepositoryProvider = Provider<OfflineMapRepository>((ref) {
  return OfflineMapRepository(
    database: ref.watch(databaseProvider),
    nativeGateway: const MapLibreNativeOfflineMapGateway(),
    storageProbe: const PlatformDeviceStorageProbe(),
    networkProbe: const PlatformOfflineNetworkProbe(),
    catalogRevisionResolver: () async =>
        (await ref.read(geoActivationProvider.future)).catalogRevision,
    destinationIdentityResolver: (id) async => (await ref.read(
      geoEntityRepositoryProvider.future,
    )).destinationIdentitySet(id),
  );
});

final offlineMapDownloadCoordinatorProvider =
    Provider<OfflineMapDownloadCoordinator>((ref) {
      final coordinator = OfflineMapDownloadCoordinator(
        ref.read(offlineMapRepositoryProvider),
        operationCoordinator: ref.read(operationCoordinatorProvider),
      );
      ref.listen<OfflineMapRepository>(offlineMapRepositoryProvider, (_, next) {
        unawaited(
          coordinator
              .rebindRepository(next)
              .then<void>(
                (_) {},
                onError: (Object error, StackTrace stackTrace) {
                  PrivacyDiagnostics.error(
                    'offline_map_rebind_failed',
                    error,
                    stackTrace,
                  );
                },
              ),
        );
      });
      ref.onDispose(() {
        unawaited(
          coordinator.dispose().then<void>(
            (_) {},
            onError: (Object error, StackTrace stackTrace) {
              PrivacyDiagnostics.error(
                'offline_map_dispose_failed',
                error,
                stackTrace,
              );
            },
          ),
        );
      });
      return coordinator;
    });

final offlineDestinationsProvider =
    StreamProvider<List<OfflineDestinationRecord>>((ref) {
      return ref.watch(offlineMapRepositoryProvider).watchDestinations();
    });

/// Keeps the most recent native progress visible after the download sheet is
/// dismissed. Each city listens only to its own events.
final offlineMapProgressProvider =
    StreamProvider.family<OfflineMapProgress?, String>((
      ref,
      destinationId,
    ) async* {
      final coordinator = ref.watch(offlineMapDownloadCoordinatorProvider);
      yield coordinator.latestProgressForCity(destinationId);
      await for (final event in coordinator.progress) {
        if (event.destinationId == destinationId) yield event;
      }
    });
