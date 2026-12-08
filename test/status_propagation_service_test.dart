import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';

import 'support/vnext_geo_package_fixture.dart';

void main() {
  late AppDatabase db;
  late StatusPropagationService service;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = StatusPropagationService(database: db);
    await db.customSelect('SELECT 1').getSingle();
  });

  tearDown(() => db.close());

  test(
    'memory-derived visited does not manufacture a manual relationship toggle',
    () async {
      await db.customStatement(
        "INSERT INTO patch5_visit_records(id,subject_kind,subject_id,source,visited_at,created_at,updated_at) VALUES('memory-visit','poi','poi-1','memory',1,1,1)",
      );
      expect((await service.poiRelationships('poi-1')).visited, isFalse);
      final result = await service.togglePoiStatus(
        poiId: 'poi-1',
        status: 'visited',
      );
      expect(result.poiRelationshipPreviouslySelected, isFalse);
      expect((await service.poiRelationships('poi-1')).visited, isTrue);
      final removed = await service.togglePoiStatus(
        poiId: 'poi-1',
        status: 'visited',
      );
      expect(removed.poiRelationshipPreviouslySelected, isTrue);
      expect((await service.poiRelationships('poi-1')).visited, isFalse);
      expect(removed.poiStatus, 'visited');
    },
  );

  test('manual destination visited state is stable-ID evidence only', () async {
    final marked = await service.setManualPlaceVisited(
      placeId: 'dest:ankara',
      visited: true,
    );
    expect(marked.newStatus, 'visited');
    expect(await service.hasManualPlaceVisit('dest:ankara'), isTrue);

    final unmarked = await service.setManualPlaceVisited(
      placeId: 'dest:ankara',
      visited: false,
    );
    expect(unmarked.newStatus, 'default');
    expect(await service.hasManualPlaceVisit('dest:ankara'), isFalse);
  });

  test(
    'explicit parent removal does not require deleting POI memory evidence',
    () async {
      await db.customStatement(
        'INSERT INTO memory_entries(id,entry_date_time,title) VALUES(?,?,?)',
        ['memory-1', 1000, 'Museum morning'],
      );
      await db.customStatement(
        '''INSERT INTO memory_geo_links(
        memory_id,reference_poi_stable_id,destination_stable_id,country_iso2,
        snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
        VALUES(?,?,?,?,?,?,?,?)''',
        [
          'memory-1',
          'poi:museum',
          'dest:ankara',
          'TR',
          'Museum',
          39.9,
          32.8,
          'museum',
        ],
      );

      await service.setManualPlaceVisited(
        placeId: 'dest:ankara',
        visited: true,
      );
      final place = await service.setManualPlaceVisited(
        placeId: 'dest:ankara',
        visited: false,
      );
      expect(place.newStatus, 'default');
      expect(place.effectiveStatusPreserved, isFalse);
      expect(
        (await service.onMemoryAdded(poiId: 'poi:museum')).newStatus,
        'visited',
      );

      await service.setManualCountryVisited(
        countryStableId: 'country:TR',
        countryIso2: 'TR',
        visited: true,
      );
      final country = await service.setManualCountryVisited(
        countryStableId: 'country:TR',
        countryIso2: 'TR',
        visited: false,
      );
      expect(country.newStatus, 'default');
      expect(country.effectiveStatusPreserved, isFalse);
    },
  );

  test(
    'reference POI planned/favorite state never materializes a POI row',
    () async {
      final planned = await service.onPoiStatusChanged(
        poiId: 'poi:anitkabir',
        newStatus: 'planned',
      );
      expect(planned.newStatus, 'planned');

      final row = await db.customSelect(
        '''SELECT subject_kind,is_favorite,is_planned
         FROM geo_entity_user_relations
         WHERE subject_id='poi:anitkabir' ''',
      ).getSingle();
      expect(row.read<String>('subject_kind'), 'reference_poi');
      expect(row.read<int>('is_favorite'), 0);
      expect(row.read<int>('is_planned'), 1);

      final tables = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='pois'",
          )
          .get();
      expect(tables, isEmpty);
    },
  );

  test(
    'POI planned and wishlist status propagate through destination and country',
    () async {
      final harness = await openVNextTestGeoHarness(db);
      try {
        await service.onPoiStatusChanged(poiId: 'poi-1', newStatus: 'planned');

        expect((await harness.repository.poi('poi-1'))?.status, 'planned');
        expect(
          (await harness.repository.destination('istanbul'))?.status,
          'planned',
        );
        expect((await harness.repository.country('TR'))?.status, 'planned');

        await service.onPoiStatusChanged(poiId: 'poi-1', newStatus: 'wishlist');

        expect(
          (await harness.repository.destination('istanbul'))?.status,
          'wishlist',
        );
        expect((await harness.repository.country('TR'))?.status, 'wishlist');
      } finally {
        await harness.close();
      }
    },
  );

  test('hierarchy keeps the strongest child status', () async {
    final harness = await openVNextTestGeoHarness(db);
    try {
      await service.onPoiStatusChanged(poiId: 'poi-1', newStatus: 'wishlist');
      await service.onPoiStatusChanged(
        poiId: 'poi-galata',
        newStatus: 'planned',
      );
      expect(
        (await harness.repository.destination('istanbul'))?.status,
        'planned',
      );
      expect((await harness.repository.country('TR'))?.status, 'planned');

      await service.onPoiStatusChanged(
        poiId: 'poi-ankara',
        newStatus: 'visited',
      );
      expect((await harness.repository.country('TR'))?.status, 'visited');

      await service.onPoiStatusChanged(
        poiId: 'poi-ankara',
        newStatus: 'default',
      );
      expect((await harness.repository.country('TR'))?.status, 'planned');
    } finally {
      await harness.close();
    }
  });

  test('explicit parent removal leaves the child POI status intact', () async {
    final harness = await openVNextTestGeoHarness(db);
    try {
      await service.onPoiStatusChanged(poiId: 'poi-1', newStatus: 'planned');
      expect((await harness.repository.country('TR'))?.status, 'planned');

      await service.onCountryStatusChanged(
        countryStableId: 'country:TR',
        countryIso2: 'TR',
        newStatus: 'default',
      );
      expect((await harness.repository.country('TR'))?.status, 'default');
      expect((await harness.repository.poi('poi-1'))?.status, 'planned');

      await service.onPlaceStatusChanged(
        placeId: 'istanbul',
        newStatus: 'default',
      );
      expect(
        (await harness.repository.destination('istanbul'))?.status,
        'default',
      );
      expect((await harness.repository.poi('poi-1'))?.status, 'planned');
    } finally {
      await harness.close();
    }
  });

  test('user-created POI planned status also reaches its parents', () async {
    final harness = await openVNextTestGeoHarness(db);
    try {
      final poi = await UserGeoStore(db).createUserPoi(
        destinationStableId: 'berlin',
        countryIso2: 'DE',
        name: 'My cafe',
        lat: 52.52,
        lon: 13.40,
        categoryKey: 'food_drink',
      );

      await service.onPoiStatusChanged(poiId: poi.id, newStatus: 'planned');

      expect(
        (await harness.repository.destination('berlin'))?.status,
        'planned',
      );
      expect((await harness.repository.country('DE'))?.status, 'planned');
    } finally {
      await harness.close();
    }
  });

  test(
    'visit date update and delete preserve the same subject identity',
    () async {
      await service.setManualCountryVisited(
        countryStableId: 'country:TR',
        countryIso2: 'TR',
        visited: true,
      );
      final visits = await service.getVisits(
        subjectKind: Patch5VisitSubject.country,
        subjectId: 'country:TR',
      );
      expect(visits, hasLength(1));

      final updated = await service.updateVisitDate(
        visitId: visits.single.id,
        visitedAt: DateTime.fromMillisecondsSinceEpoch(2000),
      );
      expect(updated.newStatus, 'visited');
      expect(await service.hasManualCountryVisit('country:TR'), isTrue);

      final removed = await service.removeVisit(visits.single.id);
      expect(removed.newStatus, 'default');
      expect(await service.hasManualCountryVisit('country:TR'), isFalse);
    },
  );
}
