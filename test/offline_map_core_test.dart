import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/offline_map/offline_destination_coverage_resolver.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/offline_map/offline_map_download_coordinator.dart';
import 'package:travel_archive/core/offline_map/offline_map_gateway.dart';
import 'package:travel_archive/core/offline_map/offline_map_models.dart';
import 'package:travel_archive/core/offline_map/offline_map_provider_policy.dart';
import 'package:travel_archive/core/offline_map/offline_map_repository.dart';
import 'package:travel_archive/core/offline_map/offline_map_size_estimator.dart';
import 'package:travel_archive/core/offline_map/offline_map_storage_policy.dart';
import 'package:travel_archive/core/offline_map/offline_tile_count_calculator.dart';

void main() {
  const calculator = OfflineTileCountCalculator();
  const vector = OfflineTileSource(
    id: 'vector',
    canonicalUrl: 'https://tiles.openfreemap.org/planet',
    minZoom: 0,
    maxZoom: 14,
  );

  group('OfflineDestinationCoverageResolver', () {
    const resolver = OfflineDestinationCoverageResolver();

    test('uses explicit urban bounds before other geometry', () {
      const urban = OfflineDestinationBounds(
        south: 39.84,
        west: 32.72,
        north: 40.04,
        east: 33.02,
      );
      final result = resolver.resolve(
        const OfflineDestinationCoverageInput(
          destinationId: 'ankara',
          destinationName: 'Ankara',
          latitude: 39.9334,
          longitude: 32.8597,
          population: 5663000,
          explicitDownloadBounds: urban,
        ),
      );

      expect(result.bounds, urban);
      expect(result.source, 'explicit-city-download-bounds');
      expect(result.boundsHash, hasLength(64));
    });

    test('uses overview POI geometry instead of an administrative extent', () {
      final result = resolver.resolve(
        const OfflineDestinationCoverageInput(
          destinationId: 'ankara',
          destinationName: 'Ankara',
          latitude: 39.9334,
          longitude: 32.8597,
          population: 5663000,
          overviewCoordinates: <OfflineDestinationCoordinate>[
            OfflineDestinationCoordinate(39.89, 32.77),
            OfflineDestinationCoordinate(39.98, 32.95),
          ],
        ),
      );

      expect(result.source, 'city-overview-poi-extent');
      expect(result.bounds.latitudeSpan, lessThan(0.2));
      expect(result.bounds.longitudeSpan, lessThan(0.3));
    });

    test('rejects province-sized and antimeridian-corrupt bounds', () {
      expect(
        () => resolver.resolve(
          const OfflineDestinationCoverageInput(
            destinationId: 'ankara',
            destinationName: 'Ankara',
            latitude: 39.9334,
            longitude: 32.8597,
            population: 5663000,
            explicitDownloadBounds: OfflineDestinationBounds(
              south: 38.0,
              west: 30.0,
              north: 41.5,
              east: 34.5,
            ),
          ),
        ),
        throwsA(_failure(OfflineDestinationFailureCode.regionTooLarge)),
      );
      expect(
        () => resolver.resolve(
          const OfflineDestinationCoverageInput(
            destinationId: 'wrap',
            destinationName: 'Wrap',
            latitude: 1,
            longitude: 179,
            population: 1,
            explicitDownloadBounds: OfflineDestinationBounds(
              south: 0,
              west: 179,
              north: 2,
              east: -179,
            ),
          ),
        ),
        throwsA(
          _failure(OfflineDestinationFailureCode.invalidDestinationBounds),
        ),
      );
    });

    test('uses the historic POI-discovery box plus 12 percent padding', () {
      final coverage = resolver.resolve(
        const OfflineDestinationCoverageInput(
          destinationId: 'istanbul',
          destinationName: 'Istanbul',
          latitude: 41.0138,
          longitude: 28.9497,
          population: 15600000,
        ),
      );
      final tiles = calculator.calculate(
        bounds: coverage.bounds,
        minZoom: OpenFreeMapOfflinePolicy.offlineMinZoom.toInt(),
        maxZoom: OpenFreeMapOfflinePolicy.offlineMaxZoom.toInt(),
        sources: const [vector],
        includeIdeographs: false,
      );
      final estimate = const OfflineMapSizeEstimator().estimate(
        tileCount: tiles,
        measurements: const <OfflineMapMeasurement>[],
        providerVersion: OpenFreeMapOfflinePolicy.providerVersion,
        lightStyleVersion: OpenFreeMapResourceGraph.lightStyleVersion,
        darkStyleVersion: OpenFreeMapResourceGraph.darkStyleVersion,
        includeIdeographs: false,
        themeSelection: OfflineThemeSelection.light,
      );

      expect(coverage.source, 'deterministic-city-centroid-fallback');
      // A >10M city starts with a 0.25 degree half-span. The legacy fallback
      // adds 12% of its 0.50 degree full span on each side: 0.31 degree.
      expect(coverage.bounds.latitudeSpan, closeTo(0.62, 0.000001));
      expect(coverage.bounds.longitudeSpan, greaterThan(0.80));
      expect(coverage.bounds.longitudeSpan, lessThan(0.85));
      expect(tiles.totalUniqueBaseTiles, lessThan(1000));
      expect(
        estimate.estimatedMaxBytes,
        lessThan(OpenFreeMapOfflinePolicy.maxCityPackageBytes),
      );
    });
  });

  group('OfflineTileCountCalculator', () {
    test('uses the established z10 through z13 offline city profile', () {
      final result = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 39.92,
          west: 32.84,
          north: 39.95,
          east: 32.89,
        ),
        minZoom: OpenFreeMapOfflinePolicy.offlineMinZoom.toInt(),
        maxZoom: OpenFreeMapOfflinePolicy.offlineMaxZoom.toInt(),
        sources: const [vector],
        includeIdeographs: false,
      );

      expect(result.requestedTilesByZoom.keys, [10, 11, 12, 13]);
      expect(result.requestedTilesByZoom.containsKey(14), isFalse);
    });

    test('counts all requested integer zooms for a small urban square', () {
      final result = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 39.92,
          west: 32.84,
          north: 39.95,
          east: 32.89,
        ),
        minZoom: 10,
        maxZoom: 14,
        sources: const [vector],
        includeIdeographs: false,
      );

      expect(result.requestedTilesByZoom.keys, [10, 11, 12, 13, 14]);
      expect(result.totalUniqueBaseTiles, greaterThan(0));
      expect(
        result.totalUniqueBaseTiles,
        result.newUniqueBaseTilesByZoom.values.reduce((a, b) => a + b),
      );
    });

    test('calculates a deterministic Ankara-like urban footprint', () {
      final result = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 39.84,
          west: 32.72,
          north: 40.04,
          east: 33.02,
        ),
        minZoom: 10,
        maxZoom: 14,
        sources: const [vector],
        includeIdeographs: true,
      );

      expect(result.totalUniqueBaseTiles, greaterThan(100));
      expect(result.styleResourceCountEstimate, 16);
      expect(result.requestedTilesByZoom[14], greaterThan(0));
    });

    test('does not calculate a profile zoom above the fixed z14 contract', () {
      final result = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 39.92,
          west: 32.84,
          north: 39.95,
          east: 32.89,
        ),
        minZoom: 13,
        maxZoom: 14,
        sources: const [
          OfflineTileSource(
            id: 'openmaptiles',
            canonicalUrl: 'https://tiles.openfreemap.org/planet',
            minZoom: 0,
            maxZoom: 13,
          ),
        ],
        includeIdeographs: false,
      );

      expect(result.requestedTilesByZoom[14], result.requestedTilesByZoom[13]);
      expect(result.newUniqueBaseTilesByZoom[14], 0);
    });

    test('handles wide and high-latitude bounds without wrapping', () {
      final wide = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 35,
          west: 25,
          north: 42,
          east: 40,
        ),
        minZoom: 4,
        maxZoom: 5,
        sources: const [vector],
        includeIdeographs: false,
      );
      final highLatitude = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 78,
          west: 10,
          north: 80,
          east: 15,
        ),
        minZoom: 6,
        maxZoom: 7,
        sources: const [vector],
        includeIdeographs: false,
      );

      expect(wide.totalUniqueBaseTiles, greaterThan(0));
      expect(highLatitude.totalUniqueBaseTiles, greaterThan(0));
    });

    test('counts an exact tile boundary only once per source tile', () {
      final result = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: -1,
          west: -180,
          north: 0,
          east: 0,
        ),
        minZoom: 1,
        maxZoom: 1,
        sources: const [
          OfflineTileSource(
            id: 'single',
            canonicalUrl: 'https://example.test/{z}/{x}/{y}',
            minZoom: 1,
            maxZoom: 1,
          ),
        ],
        includeIdeographs: false,
      );

      expect(result.totalUniqueBaseTiles, 1);
    });

    test('deduplicates shared Light and Dark canonical sources', () {
      final shared = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 39.92,
          west: 32.84,
          north: 39.95,
          east: 32.89,
        ),
        minZoom: 10,
        maxZoom: 12,
        sources: const [
          OfflineTileSource(
            id: 'light-openmaptiles',
            canonicalUrl: 'https://tiles.openfreemap.org/planet',
            minZoom: 0,
            maxZoom: 14,
          ),
          OfflineTileSource(
            id: 'dark-openmaptiles',
            canonicalUrl: 'https://tiles.openfreemap.org/planet',
            minZoom: 0,
            maxZoom: 14,
          ),
        ],
        includeIdeographs: false,
      );
      final one = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 39.92,
          west: 32.84,
          north: 39.95,
          east: 32.89,
        ),
        minZoom: 10,
        maxZoom: 12,
        sources: const [vector],
        includeIdeographs: false,
      );

      expect(shared.sourceCount, 1);
      expect(shared.totalUniqueBaseTiles, one.totalUniqueBaseTiles);
    });

    test('rejects invalid and antimeridian bounds', () {
      expect(
        () => calculator.calculate(
          bounds: const OfflineDestinationBounds(
            south: 1,
            west: 179,
            north: 2,
            east: -179,
          ),
          minZoom: 10,
          maxZoom: 14,
          sources: const [vector],
          includeIdeographs: false,
        ),
        throwsA(
          _failure(OfflineDestinationFailureCode.invalidDestinationBounds),
        ),
      );
    });
  });

  group('Offline safety and estimates', () {
    test('accepts estimates through the 50 MB provider download limit', () {
      const policy = OfflineMapStoragePolicy();
      const atLimit = OfflineMapSizeEstimate(
        estimatedMinBytes: 1,
        estimatedMaxBytes: 50 * 1000 * 1000,
        confidence: OfflineEstimateConfidence.conservative,
        modelVersion: 'test',
      );
      const overLimit = OfflineMapSizeEstimate(
        estimatedMinBytes: 1,
        estimatedMaxBytes: 50 * 1000 * 1000 + 1,
        confidence: OfflineEstimateConfidence.conservative,
        modelVersion: 'test',
      );

      expect(OpenFreeMapOfflinePolicy.maxCityPackageBytes, 50 * 1000 * 1000);
      expect(
        () => policy.validateBeforeDownload(
          availableStorageBytes:
              atLimit.estimatedMaxBytes +
              OpenFreeMapOfflinePolicy.minimumFreeStorageReserveBytes,
          estimate: atLimit,
        ),
        returnsNormally,
      );
      expect(
        () => policy.validateBeforeDownload(
          availableStorageBytes:
              overLimit.estimatedMaxBytes +
              OpenFreeMapOfflinePolicy.minimumFreeStorageReserveBytes,
          estimate: overLimit,
        ),
        throwsA(_failure(OfflineDestinationFailureCode.regionTooLarge)),
      );
    });

    test('enforces both city and device-wide tile safety caps', () {
      const policy = OfflineMapStoragePolicy();
      expect(OpenFreeMapOfflinePolicy.perCityHardTileCap, 3000);
      expect(OpenFreeMapOfflinePolicy.maxRequests, lessThanOrEqualTo(4));
      expect(
        () => policy.validateTileBudgets(
          cityTileCount: OpenFreeMapOfflinePolicy.perCityHardTileCap + 1,
          existingLogicalTileCount: 0,
        ),
        throwsA(_failure(OfflineDestinationFailureCode.tileLimitExceeded)),
      );
      expect(
        () => policy.validateTileBudgets(
          cityTileCount: 2000,
          existingLogicalTileCount:
              OpenFreeMapOfflinePolicy.globalNativeTileLimit - 1999,
        ),
        throwsA(_failure(OfflineDestinationFailureCode.tileLimitExceeded)),
      );
    });

    test('uses a broad conservative range without measurements', () {
      final tiles = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 39.92,
          west: 32.84,
          north: 39.95,
          east: 32.89,
        ),
        minZoom: 10,
        maxZoom: 14,
        sources: const [vector],
        includeIdeographs: false,
      );
      const estimator = OfflineMapSizeEstimator();
      final estimate = estimator.estimate(
        tileCount: tiles,
        measurements: const <OfflineMapMeasurement>[],
        providerVersion: OpenFreeMapOfflinePolicy.providerVersion,
        lightStyleVersion: OpenFreeMapResourceGraph.lightStyleVersion,
        darkStyleVersion: OpenFreeMapResourceGraph.darkStyleVersion,
        includeIdeographs: false,
        themeSelection: OfflineThemeSelection.both,
      );

      expect(estimate.confidence, OfflineEstimateConfidence.conservative);
      expect(
        estimate.estimatedMaxBytes,
        greaterThan(estimate.estimatedMinBytes),
      );

      final singleTheme = estimator.estimate(
        tileCount: tiles,
        measurements: const <OfflineMapMeasurement>[],
        providerVersion: OpenFreeMapOfflinePolicy.providerVersion,
        lightStyleVersion: OpenFreeMapResourceGraph.lightStyleVersion,
        darkStyleVersion: OpenFreeMapResourceGraph.darkStyleVersion,
        includeIdeographs: false,
        themeSelection: OfflineThemeSelection.dark,
      );
      expect(
        estimate.estimatedMinBytes,
        greaterThan(singleTheme.estimatedMinBytes),
      );
    });

    test('does not use a two-theme measurement for a light-only estimate', () {
      final tiles = calculator.calculate(
        bounds: const OfflineDestinationBounds(
          south: 39.92,
          west: 32.84,
          north: 39.95,
          east: 32.89,
        ),
        minZoom: 10,
        maxZoom: 14,
        sources: const [vector],
        includeIdeographs: false,
      );
      const estimator = OfflineMapSizeEstimator();
      const combinedMeasurement = OfflineMapMeasurement(
        tileCount: 100,
        completedResourceBytes: 80 * 1024 * 1024,
        themeSelection: OfflineThemeSelection.both,
        providerVersion: OpenFreeMapOfflinePolicy.providerVersion,
        lightStyleVersion: OpenFreeMapResourceGraph.lightStyleVersion,
        darkStyleVersion: OpenFreeMapResourceGraph.darkStyleVersion,
      );

      final light = estimator.estimate(
        tileCount: tiles,
        measurements: const [combinedMeasurement],
        providerVersion: OpenFreeMapOfflinePolicy.providerVersion,
        lightStyleVersion: OpenFreeMapResourceGraph.lightStyleVersion,
        darkStyleVersion: OpenFreeMapResourceGraph.darkStyleVersion,
        includeIdeographs: false,
        themeSelection: OfflineThemeSelection.light,
      );

      expect(light.confidence, OfflineEstimateConfidence.conservative);
    });

    test('keeps online and offline style URLs canonical and locale-aware', () {
      const resolver = OfflineMapStyleResolver();
      expect(
        resolver.styleUrlFor(OfflineThemeVariant.light),
        'https://tiles.openfreemap.org/styles/liberty',
      );
      expect(
        resolver.styleUrlFor(OfflineThemeVariant.dark),
        'https://tiles.openfreemap.org/styles/dark',
      );
      expect(resolver.includeIdeographsForLocale('tr-TR'), isFalse);
      expect(resolver.includeIdeographsForLocale('ja-JP'), isTrue);
      expect(OpenFreeMapOfflinePolicy.offlineMaxZoom, 13);
    });
  });

  group('Offline logical destination lifecycle', () {
    test('redirect aliases reconnect stored destination metadata', () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final repository = OfflineMapRepository(
        database: database,
        nativeGateway: _FakeNativeOfflineGateway(),
        storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
        networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
        catalogRevisionResolver: () async => 'test-catalog-r2',
        destinationIdentityResolver: (id) async =>
            id == 'dest:new' || id == 'dest:old'
            ? <String>{'dest:new', 'dest:old'}
            : <String>{id},
      );
      final plan = await repository.prepareDownload(
        input: const OfflineDestinationCoverageInput(
          destinationId: 'dest:old',
          destinationName: 'Old City Snapshot',
          latitude: 39.9334,
          longitude: 32.8597,
          population: 1000000,
          explicitDownloadBounds: OfflineDestinationBounds(
            south: 39.92,
            west: 32.84,
            north: 39.95,
            east: 32.89,
          ),
        ),
        localeLanguageCode: 'tr',
      );
      final stored = await repository.createOrReplacePendingRecord(
        plan,
        OfflineThemeSelection.light,
      );

      final resolved = await repository.destinationForId('dest:new');
      expect(resolved, isNotNull);
      expect(resolved!.logicalRegionId, stored.logicalRegionId);
      // Keep native ownership metadata byte-compatible; the alias is resolved
      // at the lookup boundary instead of mutating an existing native region.
      expect(resolved.destinationId, 'dest:old');
    });

    test(
      'verified deletion retries boundedly and removes only owned orphan',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway();
        final delays = <Duration>[];
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
          verificationDelay: (delay) async => delays.add(delay),
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);
        await coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        final record = (await repository.destinationForId('ankara'))!;
        final ownedId = record.lightNativeRegionId!;
        await repository.removeMetadata(record.logicalRegionId);
        await gateway.download(
          bounds: record.bounds,
          styleUrl: 'foreign',
          minZoom: record.minZoom,
          maxZoom: record.maxZoom,
          includeIdeographs: false,
          metadata: const {'owner': 'another-app'},
          onEvent: (_) {},
        );

        final report = await repository.reconcile();
        expect(report.deletedOwnedOrphanRegionIds, [ownedId]);
        expect(report.foreignRegionIds, hasLength(1));
        expect(
          (await gateway.listRegions()).map((region) => region.id),
          isNot(contains(ownedId)),
        );
        expect(delays, isNotEmpty);
      },
    );

    test(
      'downloads two native theme regions as one completed logical destination',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway();
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final plan = await repository.prepareDownload(
          input: const OfflineDestinationCoverageInput(
            destinationId: 'ankara',
            destinationName: 'Ankara',
            latitude: 39.9334,
            longitude: 32.8597,
            population: 5663000,
            explicitDownloadBounds: OfflineDestinationBounds(
              south: 39.92,
              west: 32.84,
              north: 39.95,
              east: 32.89,
            ),
          ),
          localeLanguageCode: 'tr',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);

        await coordinator.start(
          plan: plan,
          activeTheme: OfflineThemeVariant.dark,
          themeSelection: OfflineThemeSelection.both,
          allowMobileData: false,
        );

        final city = await repository.destinationForId('ankara');
        expect(city, isNotNull);
        expect(city!.state, OfflineDestinationState.completed);
        expect(city.lightNativeRegionId, isNotNull);
        expect(city.darkNativeRegionId, isNotNull);
        expect(gateway.createdStyleUrls, [
          'https://tiles.openfreemap.org/styles/dark',
          'https://tiles.openfreemap.org/styles/liberty',
        ]);
        expect(city.actualBytes, 4096);

        gateway.remove(city.darkNativeRegionId!);
        await repository.reconcile();
        final repaired = await repository.destinationForId('ankara');
        expect(repaired!.state, OfflineDestinationState.partial);
        expect(
          repaired.failureCode,
          OfflineDestinationFailureCode.partialThemeCoverage,
        );
      },
    );

    test(
      'cancel cleans an incomplete first theme without orphan metadata',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);
        final plan = await _planForLifecycle(repository);

        final started = coordinator.start(
          plan: plan,
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.both,
          allowMobileData: false,
        );
        final pending = await _waitForCityWithAnyNativeRegion(repository);
        await coordinator.cancel(pending.destinationId);
        await started;

        expect(await repository.destinationForId('ankara'), isNull);
        expect(await gateway.listRegions(), isEmpty);
      },
    );

    test(
      'retains latest city progress for management UI until deletion',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);

        final started = coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        final active = await _waitForCityWithAnyNativeRegion(repository);
        gateway.progress(
          active.lightNativeRegionId!,
          completedResourceCount: 10,
          requiredResourceCount: 20,
        );
        await Future<void>.delayed(Duration.zero);

        final latest = coordinator.latestProgressForCity('ankara');
        expect(latest, isNotNull);
        expect(latest!.destinationId, 'ankara');
        expect(latest.requiredResourceCount, greaterThan(0));

        await coordinator.delete('ankara');
        await started;
        expect(coordinator.latestProgressForCity('ankara'), isNull);
      },
    );

    test(
      'pause survives an early region-id race and explicit resume completes',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);
        final plan = await _planForLifecycle(repository);

        final started = coordinator.start(
          plan: plan,
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.both,
          allowMobileData: false,
        );
        final first = await _waitForCityWithAnyNativeRegion(repository);
        final firstId = first.lightNativeRegionId!;
        await coordinator.pause(first.destinationId);
        expect(
          (await repository.destinationForId('ankara'))!.state,
          OfflineDestinationState.paused,
        );
        expect(gateway.pausedIds, contains(firstId));

        await coordinator.resume(
          destinationId: first.destinationId,
          activeTheme: OfflineThemeVariant.light,
          allowMobileData: false,
        );
        expect(gateway.resumedIds, contains(firstId));
        gateway.complete(firstId);
        final second = await _waitForCityWithRegionOtherThan(
          repository,
          firstId,
        );
        gateway.complete(second);
        await started;

        expect(
          (await repository.destinationForId('ankara'))!.state,
          OfflineDestinationState.completed,
        );
      },
    );

    test(
      'pause failure is persisted truthfully instead of reporting paused',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);
        final started = coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        final active = await _waitForCityWithAnyNativeRegion(repository);
        gateway.failPauseIds.add(active.lightNativeRegionId!);

        await expectLater(
          coordinator.pause(active.destinationId),
          throwsA(
            isA<OfflineMapException>().having(
              (error) => error.code,
              'code',
              OfflineDestinationFailureCode.pauseFailed,
            ),
          ),
        );
        final failed = await repository.destinationForId(active.destinationId);
        expect(failed!.state, OfflineDestinationState.failed);
        expect(failed.failureCode, OfflineDestinationFailureCode.pauseFailed);

        gateway.failPauseIds.clear();
        await coordinator.cancel(active.destinationId);
        await started;
      },
    );

    test(
      'resume failure is persisted truthfully instead of reporting downloading',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);
        final started = coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        final active = await _waitForCityWithAnyNativeRegion(repository);
        await coordinator.pause(active.destinationId);
        gateway.failResumeIds.add(active.lightNativeRegionId!);

        await expectLater(
          coordinator.resume(
            destinationId: active.destinationId,
            activeTheme: OfflineThemeVariant.light,
            allowMobileData: false,
          ),
          throwsA(
            isA<OfflineMapException>().having(
              (error) => error.code,
              'code',
              OfflineDestinationFailureCode.resumeFailed,
            ),
          ),
        );
        final failed = await repository.destinationForId(active.destinationId);
        expect(failed!.state, OfflineDestinationState.failed);
        expect(failed.failureCode, OfflineDestinationFailureCode.resumeFailed);

        gateway.failResumeIds.clear();
        await coordinator.cancel(active.destinationId);
        await started;
      },
    );

    test(
      'data-plane quiesce pauses and drains an active native download',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final operations = OperationCoordinator();
        final coordinator = OfflineMapDownloadCoordinator(
          repository,
          operationCoordinator: operations,
        );
        addTearDown(coordinator.dispose);
        final started = coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        final active = await _waitForCityWithAnyNativeRegion(repository);

        await coordinator.quiesce();
        await started;

        final paused = await repository.destinationForId(active.destinationId);
        expect(paused!.state, OfflineDestinationState.paused);
        expect(gateway.pausedIds, contains(active.lightNativeRegionId));
        expect(operations.isIdle, isTrue);
        expect(coordinator.isQuiescing, isTrue);
      },
    );

    test(
      'quiesce drains admitted data validation before it can start native work',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final storage = _GateStorageProbe(1024 * 1024 * 1024);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: storage,
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);
        final plan = await _planForLifecycle(repository);

        storage.gateEnabled = true;
        final started = coordinator.start(
          plan: plan,
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        await storage.entered.future.timeout(const Duration(seconds: 2));

        var quiesced = false;
        final quiesceFuture = coordinator.quiesce().then(
          (_) => quiesced = true,
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(quiesced, isFalse);

        storage.release.complete();
        await quiesceFuture;
        await expectLater(started, throwsA(isA<OfflineMapException>()));
        expect(gateway.createdStyleUrls, isEmpty);
      },
    );

    test(
      'repository rebind drains an admitted pause control operation',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);
        final started = coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        final active = await _waitForCityWithAnyNativeRegion(repository);

        gateway.pauseEntered = Completer<void>();
        gateway.pauseGate = Completer<void>();
        final pauseFuture = coordinator.pause(active.destinationId);
        await gateway.pauseEntered!.future.timeout(const Duration(seconds: 2));

        final reboundRepository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        var rebound = false;
        final rebindFuture = coordinator
            .rebindRepository(reboundRepository)
            .then((_) => rebound = true);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(rebound, isFalse);
        expect(coordinator.isQuiescing, isTrue);

        gateway.pauseGate!.complete();
        await pauseFuture;
        await rebindFuture;
        await started;

        expect(rebound, isTrue);
        expect(coordinator.ownerSnapshot.state, OfflineMapOwnerState.ready);
        expect(coordinator.ownerSnapshot.repositoryGeneration, 1);
        expect(
          (await reboundRepository.destinationForId(
            active.destinationId,
          ))!.state,
          OfflineDestinationState.paused,
        );
      },
    );

    test(
      'one selected dark theme is a completed logical destination',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway();
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);

        await coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.dark,
          themeSelection: OfflineThemeSelection.dark,
          allowMobileData: false,
        );

        final city = await repository.destinationForId('ankara');
        expect(city!.state, OfflineDestinationState.completed);
        expect(city.themeSelection, OfflineThemeSelection.dark);
        expect(city.lightNativeRegionId, isNull);
        expect(city.darkNativeRegionId, isNotNull);
        expect(gateway.createdStyleUrls, [
          'https://tiles.openfreemap.org/styles/dark',
        ]);

        await repository.reconcile();
        expect(
          (await repository.destinationForId('ankara'))!.state,
          OfflineDestinationState.completed,
        );
      },
    );

    test(
      'watch stream removes a deleted city immediately and duplicate taps share work',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway();
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);

        final emissions = <List<OfflineDestinationRecord>>[];
        final downloaded = Completer<void>();
        final deleted = Completer<void>();
        var observedDownloaded = false;
        final subscription = repository.watchDestinations().listen((cities) {
          emissions.add(cities);
          if (cities.isNotEmpty) {
            observedDownloaded = true;
            if (!downloaded.isCompleted) downloaded.complete();
          } else if (observedDownloaded && !deleted.isCompleted) {
            deleted.complete();
          }
        });
        addTearDown(subscription.cancel);

        await coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.both,
          allowMobileData: false,
        );
        await downloaded.future.timeout(const Duration(seconds: 2));
        final record = await repository.destinationForId('ankara');
        expect(record, isNotNull);
        final nativeIds = [
          record!.lightNativeRegionId,
          record.darkNativeRegionId,
        ].whereType<int>().toList(growable: false);

        await Future.wait<void>([
          coordinator.delete('ankara'),
          coordinator.delete('ankara'),
        ]);
        await deleted.future.timeout(const Duration(seconds: 2));

        expect(await repository.destinationForId('ankara'), isNull);
        expect(await gateway.listRegions(), isEmpty);
        expect(emissions.last, isEmpty);
        for (final id in nativeIds) {
          expect(gateway.deleteCalls[id], 1);
        }
      },
    );

    test(
      'delete waits for an active download and verifies physical cleanup',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);

        final download = coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        final active = await _waitForCityWithAnyNativeRegion(repository);
        final nativeId = active.lightNativeRegionId!;

        await coordinator.delete('ankara');
        await download;

        expect(await repository.destinationForId('ankara'), isNull);
        expect(await gateway.listRegions(), isEmpty);
        expect(gateway.deleteCalls[nativeId], greaterThanOrEqualTo(1));
      },
    );

    test(
      'active delete cannot lose metadata when native cancellation fails',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway(autoComplete: false);
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);

        final download = coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        final active = await _waitForCityWithAnyNativeRegion(repository);
        final nativeId = active.lightNativeRegionId!;
        gateway.failDeleteIds.add(nativeId);

        await expectLater(
          coordinator.delete('ankara').timeout(const Duration(seconds: 2)),
          throwsA(isA<StateError>()),
        );
        await download.timeout(const Duration(seconds: 2));

        final failed = await repository.destinationForId('ankara');
        expect(failed, isNotNull);
        expect(failed!.state, OfflineDestinationState.failed);
        expect(failed.failureCode, OfflineDestinationFailureCode.deleteFailed);
        expect(
          (await gateway.listRegions()).map((region) => region.id),
          contains(nativeId),
        );
      },
    );

    test(
      'keeps metadata when native storage deletion cannot be verified',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway();
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);

        await coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        final record = (await repository.destinationForId('ankara'))!;
        gateway.failDeleteIds.add(record.lightNativeRegionId!);

        await expectLater(
          coordinator.delete('ankara'),
          throwsA(isA<StateError>()),
        );

        final failed = await repository.destinationForId('ankara');
        expect(failed, isNotNull);
        expect(failed!.state, OfflineDestinationState.failed);
        expect(failed.failureCode, OfflineDestinationFailureCode.deleteFailed);
        expect(
          (await gateway.listRegions()).map((region) => region.id),
          contains(record.lightNativeRegionId),
        );
      },
    );

    test('reconciles a persisted delete failure after restart', () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final gateway = _FakeNativeOfflineGateway();
      final repository = OfflineMapRepository(
        database: database,
        nativeGateway: gateway,
        storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
        networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
        catalogRevisionResolver: () async => 'test-catalog-r1',
        verificationDelay: (_) async {},
      );
      final coordinator = OfflineMapDownloadCoordinator(repository);
      addTearDown(coordinator.dispose);

      await coordinator.start(
        plan: await _planForLifecycle(repository),
        activeTheme: OfflineThemeVariant.light,
        themeSelection: OfflineThemeSelection.light,
        allowMobileData: false,
      );
      final record = (await repository.destinationForId('ankara'))!;
      gateway.failDeleteIds.add(record.lightNativeRegionId!);
      await expectLater(
        coordinator.delete('ankara'),
        throwsA(isA<StateError>()),
      );
      expect(
        (await repository.destinationForId('ankara'))!.failureCode,
        OfflineDestinationFailureCode.deleteFailed,
      );

      gateway.failDeleteIds.clear();
      final restartedRepository = OfflineMapRepository(
        database: database,
        nativeGateway: gateway,
        storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
        networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
        catalogRevisionResolver: () async => 'test-catalog-r1',
        verificationDelay: (_) async {},
      );
      await restartedRepository.reconcile();

      expect(await restartedRepository.destinationForId('ankara'), isNull);
      expect(await gateway.listRegions(), isEmpty);
    });

    test(
      'temporary native list failure does not produce false delete success',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        final gateway = _FakeNativeOfflineGateway()..listFailuresRemaining = 1;
        final repository = OfflineMapRepository(
          database: database,
          nativeGateway: gateway,
          storageProbe: const _FixedStorageProbe(1024 * 1024 * 1024),
          networkProbe: const _FixedNetworkProbe(OfflineNetworkKind.wifi),
          catalogRevisionResolver: () async => 'test-catalog-r1',
          verificationDelay: (_) async {},
        );
        final coordinator = OfflineMapDownloadCoordinator(repository);
        addTearDown(coordinator.dispose);

        await coordinator.start(
          plan: await _planForLifecycle(repository),
          activeTheme: OfflineThemeVariant.light,
          themeSelection: OfflineThemeSelection.light,
          allowMobileData: false,
        );
        await coordinator.delete('ankara');

        expect(await repository.destinationForId('ankara'), isNull);
        expect(gateway.listCalls, greaterThanOrEqualTo(2));
      },
    );
  });
}

Future<OfflineMapDownloadPlan> _planForLifecycle(
  OfflineMapRepository repository,
) => repository.prepareDownload(
  input: const OfflineDestinationCoverageInput(
    destinationId: 'ankara',
    destinationName: 'Ankara',
    latitude: 39.9334,
    longitude: 32.8597,
    population: 5663000,
    explicitDownloadBounds: OfflineDestinationBounds(
      south: 39.92,
      west: 32.84,
      north: 39.95,
      east: 32.89,
    ),
  ),
  localeLanguageCode: 'tr',
);

Future<OfflineDestinationRecord> _waitForCityWithAnyNativeRegion(
  OfflineMapRepository repository,
) async {
  for (var attempt = 0; attempt < 60; attempt += 1) {
    final city = await repository.destinationForId('ankara');
    if (city?.lightNativeRegionId != null || city?.darkNativeRegionId != null) {
      return city!;
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  throw StateError('native region was not persisted in time');
}

Future<int> _waitForCityWithRegionOtherThan(
  OfflineMapRepository repository,
  int existingId,
) async {
  for (var attempt = 0; attempt < 60; attempt += 1) {
    final city = await repository.destinationForId('ankara');
    final ids = [
      city?.lightNativeRegionId,
      city?.darkNativeRegionId,
    ].whereType<int>();
    for (final id in ids) {
      if (id != existingId) return id;
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  throw StateError('second native theme region was not persisted in time');
}

Matcher _failure(OfflineDestinationFailureCode code) =>
    isA<OfflineMapException>().having((error) => error.code, 'code', code);

class _FixedStorageProbe implements DeviceStorageProbe {
  const _FixedStorageProbe(this.value);

  final int value;

  @override
  Future<int?> availableBytes() async => value;
}

class _GateStorageProbe implements DeviceStorageProbe {
  _GateStorageProbe(this.value);

  final int value;
  final Completer<void> entered = Completer<void>();
  final Completer<void> release = Completer<void>();
  bool gateEnabled = false;

  @override
  Future<int?> availableBytes() async {
    if (gateEnabled) {
      if (!entered.isCompleted) entered.complete();
      await release.future;
    }
    return value;
  }
}

class _FixedNetworkProbe implements OfflineNetworkProbe {
  const _FixedNetworkProbe(this.value);

  final OfflineNetworkKind value;

  @override
  Future<OfflineNetworkKind> currentNetwork() async => value;
}

class _FakeNativeOfflineGateway implements NativeOfflineMapGateway {
  _FakeNativeOfflineGateway({this.autoComplete = true});

  final bool autoComplete;
  int _nextId = 1;
  final Map<int, _FakeRegion> _regions = <int, _FakeRegion>{};
  final Map<int, void Function(NativeOfflineDownloadEvent)> _events =
      <int, void Function(NativeOfflineDownloadEvent)>{};
  final List<String> createdStyleUrls = <String>[];
  final Set<int> pausedIds = <int>{};
  final Set<int> resumedIds = <int>{};
  final Set<int> failDeleteIds = <int>{};
  final Set<int> failPauseIds = <int>{};
  final Set<int> failResumeIds = <int>{};
  final Map<int, int> deleteCalls = <int, int>{};
  int listFailuresRemaining = 0;
  int listCalls = 0;
  Completer<void>? pauseEntered;
  Completer<void>? pauseGate;

  @override
  Future<void> configure({
    required int globalTileLimit,
    required int maxRequests,
    required int maxRequestsPerHost,
  }) async {}

  @override
  Future<void> delete(int nativeRegionId) async {
    deleteCalls.update(nativeRegionId, (count) => count + 1, ifAbsent: () => 1);
    if (failDeleteIds.contains(nativeRegionId)) {
      throw StateError('forced native delete failure');
    }
    _events[nativeRegionId]?.call(
      const NativeOfflineDownloadEvent.failure('regionDeleted'),
    );
    _events.remove(nativeRegionId);
    _regions.remove(nativeRegionId);
  }

  @override
  Future<NativeOfflineRegion> download({
    required OfflineDestinationBounds bounds,
    required String styleUrl,
    required double minZoom,
    required double maxZoom,
    required bool includeIdeographs,
    required Map<String, dynamic> metadata,
    required void Function(NativeOfflineDownloadEvent event) onEvent,
  }) async {
    final id = _nextId++;
    _regions[id] = _FakeRegion(
      NativeOfflineRegion(
        id: id,
        metadata: metadata,
        minZoom: minZoom,
        maxZoom: maxZoom,
      ),
      isComplete: autoComplete,
    );
    _events[id] = onEvent;
    createdStyleUrls.add(styleUrl);
    // This intentional synchronous terminal callback guards the coordinator
    // against the native callback-before-return race.
    if (autoComplete) {
      onEvent(const NativeOfflineDownloadEvent.success());
    }
    return _regions[id]!.region;
  }

  @override
  Future<List<NativeOfflineRegion>> listRegions() async {
    listCalls += 1;
    if (listFailuresRemaining > 0) {
      listFailuresRemaining -= 1;
      throw StateError('forced native list failure');
    }
    return _regions.values.map((value) => value.region).toList(growable: false);
  }

  @override
  Future<void> pause(int nativeRegionId) async {
    if (failPauseIds.contains(nativeRegionId)) {
      throw StateError('forced native pause failure');
    }
    final entered = pauseEntered;
    if (entered != null && !entered.isCompleted) entered.complete();
    final gate = pauseGate;
    if (gate != null) await gate.future;
    pausedIds.add(nativeRegionId);
  }

  void remove(int nativeRegionId) {
    _events.remove(nativeRegionId);
    _regions.remove(nativeRegionId);
  }

  @override
  Future<void> resume(int nativeRegionId) async {
    if (failResumeIds.contains(nativeRegionId)) {
      throw StateError('forced native resume failure');
    }
    resumedIds.add(nativeRegionId);
  }

  void complete(int nativeRegionId) {
    final value = _regions[nativeRegionId];
    if (value == null) return;
    _regions[nativeRegionId] = _FakeRegion(value.region, isComplete: true);
    _events[nativeRegionId]?.call(const NativeOfflineDownloadEvent.success());
  }

  void progress(
    int nativeRegionId, {
    required int completedResourceCount,
    required int requiredResourceCount,
  }) {
    _events[nativeRegionId]?.call(
      NativeOfflineDownloadEvent.progress(
        completedResourceCount: completedResourceCount,
        requiredResourceCount: requiredResourceCount,
        completedResourceSize: completedResourceCount * 1024,
      ),
    );
  }

  @override
  Future<void> setExplicitOfflineTestMode(bool enabled) async {}

  @override
  Future<NativeOfflineRegionStatus> status(int nativeRegionId) async {
    final region = _regions[nativeRegionId];
    if (region == null) {
      throw StateError('missing native region');
    }
    return NativeOfflineRegionStatus(
      completedResourceCount: region.isComplete ? 20 : 0,
      requiredResourceCount: 20,
      completedResourceSize: 2048,
      isComplete: region.isComplete,
    );
  }

  @override
  Future<void> updateMetadata(
    int nativeRegionId,
    Map<String, dynamic> metadata,
  ) async {
    final value = _regions[nativeRegionId];
    if (value == null) return;
    _regions[nativeRegionId] = _FakeRegion(
      NativeOfflineRegion(
        id: nativeRegionId,
        metadata: metadata,
        minZoom: value.region.minZoom,
        maxZoom: value.region.maxZoom,
      ),
      isComplete: value.isComplete,
    );
  }
}

class _FakeRegion {
  const _FakeRegion(this.region, {required this.isComplete});

  final NativeOfflineRegion region;
  final bool isComplete;
}
