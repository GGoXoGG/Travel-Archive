import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';
import 'package:travel_archive/core/services/poi_match_service.dart';

import 'support/vnext_geo_package_fixture.dart';

void main() {
  group('PoiMatchService VNext identity contract', () {
    late AppDatabase database;
    late UserGeoStore userStore;
    late VNextTestGeoHarness geo;
    late PoiMatchService service;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      userStore = UserGeoStore(database);
      geo = await openVNextTestGeoHarness(database);
      service = PoiMatchService(
        repositoryLoader: () async => geo.repository,
        userStore: userStore,
      );
    });

    tearDown(() async {
      await geo.close();
      await database.close();
    });

    test('nearby candidates combine immutable and user-owned POIs', () async {
      final userPoi = await userStore.createUserPoi(
        destinationStableId: 'istanbul',
        countryIso2: 'TR',
        name: 'My Bosphorus View',
        lat: 41.0087,
        lon: 28.9803,
        categoryKey: 'viewpoint',
      );

      final candidates = await service.findCandidates(
        41.0086,
        28.9802,
        radiusMeters: 1500,
      );

      expect(candidates.map((candidate) => candidate.poiId), contains('poi-1'));
      expect(
        candidates.map((candidate) => candidate.poiId),
        contains(userPoi.id),
      );
      expect(candidates.every((candidate) => candidate.isLocal), isTrue);
      expect(
        candidates,
        orderedEquals(
          [...candidates]..sort(
            (left, right) =>
                left.distanceMeters.compareTo(right.distanceMeters),
          ),
        ),
      );
    });

    test(
      'resolving an immutable candidate preserves stable identity',
      () async {
        final candidates = await service.findCandidates(
          41.0086,
          28.9802,
          radiusMeters: 1500,
        );
        final candidate = candidates.firstWhere(
          (item) => item.poiId == 'poi-1',
        );

        final selection = await service.resolveCandidate(candidate);

        expect(selection.poiId, 'poi-1');
        expect(selection.placeId, 'istanbul');
        expect(selection.poiName, isNotEmpty);
      },
    );

    test(
      'custom candidates require a real VNext destination identity',
      () async {
        const invalid = PoiMatchCandidate(
          name: 'Unanchored place',
          type: 'other',
          lat: 41,
          lon: 29,
          distanceMeters: 0,
          isLocal: false,
        );

        await expectLater(service.resolveCandidate(invalid), throwsStateError);
        final rows = await database
            .customSelect('SELECT id FROM user_pois')
            .get();
        expect(rows, isEmpty);
      },
    );
  });
}
