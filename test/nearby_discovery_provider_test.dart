import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/database/daos/memory_dao.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';
import 'package:travel_archive/features/nearby/application/nearby_discovery_provider.dart';

import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/features/poi/application/poi_relationship_operation_service.dart';

import 'support/vnext_geo_package_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('NearbyDiscoveryRepository VNext behavior', () {
    late AppDatabase database;
    late UserGeoStore userStore;
    late VNextTestGeoHarness geo;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      userStore = UserGeoStore(database);
      geo = await openVNextTestGeoHarness(database);
    });

    tearDown(() async {
      await geo.close();
      await database.close();
    });

    test(
      'combines immutable and user POIs without remote placeholders',
      () async {
        final userPoi = await userStore.createUserPoi(
          destinationStableId: 'istanbul',
          countryIso2: 'TR',
          name: 'Corner Cafe',
          lat: 41.0087,
          lon: 28.9803,
          categoryKey: 'cafe',
        );

        final items = await const NearbyDiscoveryRepository().load(
          const NearbyDiscoveryRequest(
            lat: 41.0086,
            lon: 28.9802,
            refreshTick: 0,
            languageCode: 'en',
            radiusMeters: 1500,
          ),
          geoRepository: geo.repository,
          userStore: userStore,
          memoryDao: MemoryDao(database),
        );

        expect(items.map((item) => item.key), contains('poi-1'));
        expect(items.map((item) => item.key), contains(userPoi.id));
        expect(
          items.firstWhere((item) => item.key == 'poi-1').source,
          NearbyPoiItemSource.reference,
        );
        expect(
          items.firstWhere((item) => item.key == userPoi.id).source,
          NearbyPoiItemSource.user,
        );
        expect(items.every((item) => item.isLocal), isTrue);
      },
    );

    test('overlays memory counts onto the matching user POI only', () async {
      final userPoi = await userStore.createUserPoi(
        destinationStableId: 'istanbul',
        countryIso2: 'TR',
        name: 'Memory Cafe',
        lat: 41.0087,
        lon: 28.9803,
        categoryKey: 'cafe',
      );
      await database.customStatement(
        'INSERT INTO memory_entries(id,entry_date_time) VALUES(?,?)',
        ['memory-1', 1],
      );
      await database.customStatement(
        '''INSERT INTO memory_geo_links(
             memory_id,user_poi_id,destination_stable_id,country_iso2,
             snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
           VALUES(?,?,?,?,?,?,?,?)''',
        [
          'memory-1',
          userPoi.id,
          'istanbul',
          'TR',
          userPoi.name,
          userPoi.lat,
          userPoi.lon,
          userPoi.categoryKey,
        ],
      );

      final items = await const NearbyDiscoveryRepository().load(
        const NearbyDiscoveryRequest(
          lat: 41.0086,
          lon: 28.9802,
          refreshTick: 1,
          languageCode: 'en',
          radiusMeters: 1500,
        ),
        geoRepository: geo.repository,
        userStore: userStore,
        memoryDao: MemoryDao(database),
      );

      final item = items.firstWhere((candidate) => candidate.key == userPoi.id);
      expect(item.memoryCount, 1);
      expect(item.hasMemory, isTrue);
      expect(
        items.where((candidate) => candidate.key != userPoi.id),
        everyElement(
          predicate<NearbyPoiItem>((candidate) => candidate.memoryCount == 0),
        ),
      );
    });

    for (final custom in [false, true]) {
      for (final initial in [
        'default',
        'visited',
        'planned',
        'visited_wishlist',
        'visited_planned',
      ]) {
        test(
          'wishlist add preserves evidence and reloads custom=$custom initial=$initial',
          () async {
            final id = custom
                ? (await userStore.createUserPoi(
                    destinationStableId: 'istanbul',
                    countryIso2: 'TR',
                    name: 'Cafe',
                    lat: 41.0087,
                    lon: 28.9803,
                    categoryKey: 'cafe',
                  )).id
                : 'poi-1';
            final propagation = StatusPropagationService(database: database);
            if (initial.startsWith('visited')) {
              await propagation.togglePoiStatus(poiId: id, status: 'visited');
            }
            if (initial.endsWith('planned')) {
              await propagation.togglePoiStatus(poiId: id, status: 'planned');
            }
            if (initial == 'visited_wishlist') {
              await propagation.togglePoiStatus(poiId: id, status: 'wishlist');
            }
            final visitsBefore = await database
                .customSelect('SELECT * FROM patch5_visit_records ORDER BY id')
                .get();
            final operations = PoiRelationshipOperationService(
              database: database,
              propagation: propagation,
              operations: Patch5OperationStore(database),
            );
            final first = await operations.addToWishlist(poiId: id);
            expect(first, isA<OperationSuccess<PoiRelationshipChange>>());
            expect(
              (first as OperationSuccess<PoiRelationshipChange>)
                  .value
                  .previouslySelected,
              initial == 'visited_wishlist',
            );
            for (var refresh = 0; refresh < 2; refresh++) {
              final items = await const NearbyDiscoveryRepository().load(
                NearbyDiscoveryRequest(
                  lat: 41.0086,
                  lon: 28.9802,
                  refreshTick: refresh,
                  languageCode: 'en',
                  radiusMeters: 1500,
                ),
                geoRepository: geo.repository,
                userStore: userStore,
                memoryDao: MemoryDao(database),
              );
              final item = items.firstWhere((item) => item.key == id);
              expect(item.isWishlisted, isTrue);
              expect(item.withDisplayName('Localized').isWishlisted, isTrue);
              expect(
                item.status,
                initial.startsWith('visited') ? 'visited' : 'wishlist',
              );
            }
            final repeated = await operations.addToWishlist(poiId: id);
            expect(repeated, isA<OperationSuccess<PoiRelationshipChange>>());
            expect(
              (repeated as OperationSuccess<PoiRelationshipChange>)
                  .value
                  .previouslySelected,
              isTrue,
            );
            expect((await propagation.poiRelationships(id)).wishlist, isTrue);
            expect(
              (await database
                      .customSelect(
                        'SELECT * FROM patch5_visit_records ORDER BY id',
                      )
                      .get())
                  .map((r) => r.data),
              visitsBefore.map((r) => r.data),
            );
            await operations.undo(repeated.value.undoToken);
            await operations.undo(first.value.undoToken);
            final restored = await propagation.poiRelationships(id);
            expect(restored.visited, initial.startsWith('visited'));
            expect(restored.wishlist, initial == 'visited_wishlist');
            expect(restored.planned, initial.endsWith('planned'));
          },
        );
      }
    }

    test('normalizes empty locale and caps the product radius', () {
      final request = NearbyDiscoveryRequest.fromPosition(
        lat: 41,
        lon: 29,
        refreshTick: 2,
        languageCode: '  ',
      );

      expect(request.languageCode, 'en');
      expect(request.radiusMeters, NearbyProductContract.maxRadiusMeters);
    });
  });
}
