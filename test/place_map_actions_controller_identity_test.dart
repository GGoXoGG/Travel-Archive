import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';
import 'package:travel_archive/core/services/osm_identity_resolver.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/features/place_map/application/place_map_actions_controller.dart';

void main() {
  group('PlaceMapActionsController tile identity persistence', () {
    late AppDatabase db;
    late PlaceMapActionsController controller;
    late TravelDestination place;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      await db.customSelect('SELECT 1').getSingle();
      place = TravelDestination(
        id: 'destination:test-place',
        countryId: 'TR',
        name: 'Test Place',
        source: 'geo_vnext',
        hydrationState: 'hydrated',
        status: 'default',
        visitedAt: null,
        lat: 1,
        lon: 2,
        geonameId: null,
        featureCode: 'PPL',
        adminLevel: 0,
        parentId: null,
        population: 0,
        importanceScore: 0,
        isLoaded: true,
        lastSeededAt: null,
        poiHydrationState: 'vnext',
        poisHydratedAt: null,
        isCapital: false,
        userPromoted: false,
      );
      controller = PlaceMapActionsController(
        userStore: UserGeoStore(db),
        statusPropagation: StatusPropagationService(database: db),
      );
    });

    tearDown(() => db.close());

    test('stores explicit tile OSM identity on user_pois', () async {
      final poiId = await controller.createUserPoi(
        place: place,
        name: 'Tapped Building',
        type: 'monument',
        lat: 1.1,
        lon: 2.2,
        action: PlaceMapPoiCreateAction.saveOnly,
        tileOsmIdentity: const OsmIdentity(
          osmType: OsmElementType.way,
          osmId: 155197582,
          source: OsmIdentitySource.tileFeatureDecoded,
        ),
      );

      final row = await db
          .customSelect(
            'SELECT stable_id,osm_type,osm_id FROM user_pois WHERE id=?',
            variables: [Variable.withString(poiId)],
          )
          .getSingle();
      expect(row.read<String>('stable_id'), 'user:$poiId');
      expect(row.read<String>('osm_type'), 'way');
      expect(row.read<int>('osm_id'), 155197582);
    });

    test(
      'unsafe tile identity is stored as a custom POI without OSM identity',
      () async {
        final poiId = await controller.createUserPoi(
          place: place,
          name: 'Manual Point',
          type: 'general',
          lat: 1.2,
          lon: 2.3,
          action: PlaceMapPoiCreateAction.saveOnly,
          tileOsmIdentity: OpenFreeMapFeatureIdCodec.decodeFeatureId('unsafe'),
        );
        final row = await db
            .customSelect(
              'SELECT osm_type,osm_id FROM user_pois WHERE id=?',
              variables: [Variable.withString(poiId)],
            )
            .getSingle();
        expect(row.readNullable<String>('osm_type'), isNull);
        expect(row.readNullable<int>('osm_id'), isNull);
      },
    );
  });
}
