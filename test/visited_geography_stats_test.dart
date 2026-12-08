import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:travel_archive/app/providers/dashboard_providers.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/geography/vnext/geo_db_worker.dart';
import 'package:travel_archive/core/geography/vnext/geo_entity_repository.dart';
import 'package:travel_archive/core/geography/vnext/geo_package_manager.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/services/stat_destination_resolver.dart';
import 'package:travel_archive/core/services/stat_drilldown_service.dart';
import 'package:travel_archive/core/services/stats_service.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/features/globe/application/atlas_country_summary_service.dart';
import 'package:travel_archive/features/poi/application/poi_relationship_operation_service.dart';
import 'package:travel_archive/features/poi/application/poi_reversibility_service.dart';

import 'support/vnext_geo_package_fixture.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late VNextTestGeoHarness harness;
  late StatusPropagationService status;
  late TravelStatsService stats;
  late StatDrilldownService lists;
  late AtlasCountrySummaryService atlas;

  void bindServices() {
    stats = TravelStatsService(
      db,
      geoRepositoryLoader: () async => harness.repository,
    );
    lists = StatDrilldownService(
      db,
      geoRepositoryLoader: () async => harness.repository,
    );
    atlas = AtlasCountrySummaryService(
      db,
      geoRepositoryLoader: () async => harness.repository,
    );
  }

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    harness = await openVNextTestGeoHarness(db);
    status = StatusPropagationService(database: db);
    bindServices();
  });
  tearDown(() async {
    await harness.close();
    await db.close();
  });

  Future<void> memory(
    String id, {
    String? poi = 'poi-1',
    String destination = 'istanbul',
    String country = 'TR',
  }) async {
    await db.customStatement(
      'INSERT INTO memory_entries(id,entry_date_time) VALUES(?,?)',
      [id, 1000],
    );
    await seedReferenceMemoryGeoLink(
      db,
      memoryId: id,
      referencePoiStableId: poi,
      destinationStableId: destination,
      countryIso2: country,
      snapshotName: 'Snapshot',
      categoryKey: 'museum',
    );
    db.notifyUserGeographyChanged();
  }

  Future<void> counts(
    int places,
    int destinations,
    int countries, {
    int memories = 0,
  }) async {
    final data = await stats.loadDashboardData();
    expect(
      [data.totalPlaces, data.totalDestinations, data.totalCountries],
      [places, destinations, countries],
    );
    expect(data.visitedCountries, countries);
    expect(data.totalMemories, memories);
    expect(data.totalPhotos, 0);
    expect((await lists.getPlaces(mode: 'visited')).length, places);
    expect((await lists.getDestinations(mode: 'visited')).length, destinations);
    expect((await lists.getCountries(mode: 'visited')).length, countries);
  }

  test(
    'manual-only POI updates totals, drilldowns and Atlas without inventing memories',
    () async {
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await counts(1, 1, 1);
      final card = (await atlas.fetchCountrySummary('TR'))!;
      expect(
        [card.placeCount, card.locationCount, card.memoryCount],
        [1, 1, 0],
      );
      expect(card.status, 'visited');
      final place = (await lists.getPlaces(mode: 'visited')).single;
      expect(place.poiId, 'poi-1');
      expect(place.placeId, 'istanbul');
      expect(place.countryId, 'TR');
      expect(place.name, isNot('poi-1'));
      expect(place.memoryCount, 0);
      expect(
        (await lists.getDestinations(mode: 'visited')).single.placeCount,
        1,
      );
      final country = (await lists.getCountries(mode: 'visited')).single;
      expect(
        [country.destinationCount, country.placeCount, country.memoryCount],
        [1, 1, 0],
      );
      final data = await stats.loadDashboardData();
      expect(data.topPlaces, isEmpty);
      expect(data.topCategories, isEmpty);
      expect(data.currentStreak, 0);
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await counts(0, 0, 0);
    },
  );

  test(
    'manual visits and multiple memories count once and survive either evidence removal',
    () async {
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await memory('m1');
      await memory('m2');
      await counts(1, 1, 1, memories: 2);
      expect((await lists.getPlaces(mode: 'visited')).single.memoryCount, 2);
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await counts(1, 1, 1, memories: 2);
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await db.customStatement('DELETE FROM memory_geo_links');
      await db.customStatement('DELETE FROM memory_entries');
      db.notifyUserGeographyChanged();
      await counts(1, 1, 1);
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await counts(0, 0, 0);
    },
  );

  test(
    'distinct POIs share parents while planned and wishlist do not count as visits',
    () async {
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await status.togglePoiStatus(poiId: 'poi-galata', status: 'visited');
      await status.togglePoiStatus(poiId: 'poi-ankara', status: 'planned');
      await status.togglePoiStatus(poiId: 'poi-berlin', status: 'wishlist');
      await counts(2, 1, 1);
      expect(
        (await lists.getPlaces(mode: 'planned')).single.poiId,
        'poi-ankara',
      );
      expect(
        (await lists.getPlaces(mode: 'wishlist')).single.poiId,
        'poi-berlin',
      );
      await memory('m1');
      await memory('m2', poi: 'poi-galata');
      await counts(2, 1, 1, memories: 2);
      expect((await atlas.fetchCountrySummary('TR'))!.placeCount, 2);
    },
  );

  test(
    'direct destination and country visits never manufacture child visits',
    () async {
      await status.setManualPlaceVisited(placeId: 'istanbul', visited: true);
      await counts(0, 1, 1);
      expect((await atlas.fetchCountrySummary('TR'))!.locationCount, 1);
      await status.setManualCountryVisited(
        countryStableId: 'country:DE',
        countryIso2: 'DE',
        visited: true,
      );
      await counts(0, 1, 2);
      await status.setManualPlaceVisited(placeId: 'istanbul', visited: false);
      await counts(0, 0, 1);
      await status.setManualCountryVisited(
        countryStableId: 'country:DE',
        countryIso2: 'DE',
        visited: false,
      );
      await counts(0, 0, 0);
    },
  );

  test(
    'explicit parent override stays authoritative without removing child evidence',
    () async {
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await memory('m1');
      await status.onPlaceStatusChanged(
        placeId: 'istanbul',
        newStatus: 'default',
      );
      final data = await stats.loadDashboardData();
      expect(data.totalPlaces, 1);
      expect(data.totalDestinations, 0);
      expect(await lists.getDestinations(mode: 'visited'), isEmpty);
      await status.onCountryStatusChanged(
        countryStableId: 'country:TR',
        countryIso2: 'TR',
        newStatus: 'default',
      );
      await counts(1, 0, 0, memories: 1);
      final card = (await atlas.fetchCountrySummary('TR'))!;
      expect(
        [card.placeCount, card.locationCount, card.memoryCount],
        [1, 0, 1],
      );
      expect(card.status, 'default');
    },
  );

  test('user POI id and stable id visits merge with memory evidence', () async {
    await seedUserPoi(
      db,
      id: 'custom',
      stableId: 'user:custom',
      destinationStableId: 'berlin',
      countryIso2: 'DE',
      name: 'My cafe',
      lat: 52.52,
      lon: 13.4,
    );
    await status.togglePoiStatus(poiId: 'custom', status: 'visited');
    await status.togglePoiStatus(poiId: 'user:custom', status: 'visited');
    await counts(1, 1, 1);
    await db.customStatement(
      "INSERT INTO memory_entries(id,entry_date_time) VALUES('user-memory',1000)",
    );
    await seedUserPoiMemoryGeoLink(
      db,
      memoryId: 'user-memory',
      userPoiId: 'custom',
      destinationStableId: 'berlin',
      countryIso2: 'DE',
      snapshotName: 'My cafe',
      lat: 52.52,
      lon: 13.4,
    );
    db.notifyUserGeographyChanged();
    await counts(1, 1, 1, memories: 1);
    final place = (await lists.getPlaces(mode: 'visited')).single;
    expect(place.poiId, 'custom');
    expect(place.memoryCount, 1);
    expect((await atlas.fetchCountrySummary('DE'))!.placeCount, 1);
  });

  test(
    'trash and restore do not leave a phantom user POI visit through an alias',
    () async {
      await seedUserPoi(
        db,
        id: 'custom',
        stableId: 'user:custom',
        destinationStableId: 'berlin',
        countryIso2: 'DE',
        name: 'My cafe',
        lat: 52.52,
        lon: 13.4,
      );
      await status.togglePoiStatus(poiId: 'custom', status: 'visited');
      await status.togglePoiStatus(poiId: 'user:custom', status: 'visited');
      await counts(1, 1, 1);
      final trash = PoiReversibilityService(
        database: db,
        operations: Patch5OperationStore(db),
        statusPropagation: status,
      );
      final result = await trash.moveUserPoiToTrash('custom');
      expect(result, isA<OperationSuccess<TrashedUserPoi>>());
      await counts(0, 0, 0);
      final entryId =
          (result as OperationSuccess<TrashedUserPoi>).value.trashEntryId;
      expect(
        await trash.restoreUserPoi(entryId),
        isA<OperationSuccess<String>>(),
      );
      await counts(1, 1, 1);
    },
  );

  test('undoing removal restores the same visited universe', () async {
    final operations = PoiRelationshipOperationService(
      database: db,
      propagation: status,
      operations: Patch5OperationStore(db),
    );
    expect(
      await operations.toggleStatus(poiId: 'poi-1', status: 'visited'),
      isA<OperationSuccess<PoiRelationshipChange>>(),
    );
    await counts(1, 1, 1);
    final removed = await operations.toggleStatus(
      poiId: 'poi-1',
      status: 'visited',
    );
    expect(removed, isA<OperationSuccess<PoiRelationshipChange>>());
    await counts(0, 0, 0);
    final token =
        (removed as OperationSuccess<PoiRelationshipChange>).value.undoToken;
    expect(await operations.undo(token), isA<OperationSuccess<String>>());
    await counts(1, 1, 1);
  });

  test(
    'country-only memory counts a country but no destination or POI',
    () async {
      await memory('country-memory', poi: null, destination: 'country:TR');
      await counts(0, 0, 1, memories: 1);
      final card = (await atlas.fetchCountrySummary('TR'))!;
      expect(
        [card.placeCount, card.locationCount, card.memoryCount],
        [0, 0, 1],
      );
    },
  );

  test(
    'existing live stats provider reacts to visit addition and removal',
    () async {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          geoEntityRepositoryProvider.overrideWith(
            (ref) async => harness.repository,
          ),
        ],
      );
      addTearDown(container.dispose);
      final added = Completer<void>();
      final removed = Completer<void>();
      var sawVisit = false;
      final subscription = container.listen(travelStatsProvider, (_, next) {
        next.whenData((data) {
          if (data.totalPlaces == 1 && !added.isCompleted) {
            sawVisit = true;
            added.complete();
          }
          if (sawVisit && data.totalPlaces == 0 && !removed.isCompleted) {
            removed.complete();
          }
        });
      });
      addTearDown(subscription.close);
      expect((await container.read(travelStatsProvider.future)).totalPlaces, 0);
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await added.future.timeout(const Duration(seconds: 3));
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await removed.future.timeout(const Duration(seconds: 3));
    },
  );

  test('dashboard routes open the same visited universe as the counters', () {
    expect(
      StatDestinationResolver.resolve(StatType.statsPlaces).location,
      '/places?mode=visited',
    );
    expect(
      StatDestinationResolver.resolve(StatType.statsDestinations).location,
      '/destinations?mode=visited',
    );
    expect(
      StatDestinationResolver.resolve(StatType.statsCountries).location,
      '/countries?mode=visited',
    );
  });

  test(
    'redirected POI and destination evidence is deduplicated across visits and memories',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'visited-redirects-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final location = await const VNextTestGeoPackageLocator().locate('en');
      final core = await File(
        location.corePath,
      ).copy('${directory.path}/core.db');
      final catalog = sqlite.sqlite3.open(core.path);
      catalog.execute(
        "INSERT INTO entity_redirects VALUES(4,'old-poi','poi-1',1),(3,'old-city','istanbul',1)",
      );
      catalog.close();
      final worker = await GeoDbWorker.open(
        corePath: core.path,
        englishLocalePath: location.englishLocalePath,
        currentLocalePath: location.currentLocalePath,
      );
      await harness.close();
      final activation = GeoPackageActivation(
        worker: worker,
        locale: 'en',
        catalogRevision: 'redirect-test',
        buildId: 'test',
        generation: 2,
      );
      harness = VNextTestGeoHarness(
        activation: activation,
        repository: GeoEntityRepository(
          activation: activation,
          userStore: UserGeoStore(db),
        ),
      );
      bindServices();
      await status.togglePoiStatus(poiId: 'old-poi', status: 'visited');
      await status.togglePoiStatus(poiId: 'poi-1', status: 'visited');
      await memory('old-memory', poi: 'old-poi', destination: 'old-city');
      await memory('new-memory');
      await counts(1, 1, 1, memories: 2);
      final place = (await lists.getPlaces(mode: 'visited')).single;
      expect(place.poiId, 'poi-1');
      expect(place.placeId, 'istanbul');
      expect(place.memoryCount, 2);
      final card = (await atlas.fetchCountrySummary('TR'))!;
      expect(
        [card.placeCount, card.locationCount, card.memoryCount],
        [1, 1, 2],
      );
    },
  );
}
