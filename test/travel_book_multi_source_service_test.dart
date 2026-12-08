import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_source_spec.dart';
import 'support/vnext_geo_package_fixture.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  group('TravelBookSourceService multi-source contract', () {
    late AppDatabase db;
    late TravelBookSourceService service;
    late VNextTestGeoHarness geo;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      geo = await openVNextTestGeoHarness(db);
      service = TravelBookSourceService(
        db,
        db.tripDao,
        geoRepositoryLoader: () async => geo.repository,
      );
      await _seedSourceGraph(db);
    });

    tearDown(() async {
      await geo.close();
      await db.close();
    });

    test('resolves Trip sources from real Trip memories', () async {
      final resolved = await service.resolveSource(
        const TravelBookSourceSpec.trip(
          tripId: 'trip-tr',
          title: 'Turkey Trip',
        ),
      );

      expect(resolved.memories.map((memory) => memory.id), [
        'memory-istanbul',
        'memory-ankara',
      ]);
      expect(resolved.summary.id, 'trip-tr');
      expect(resolved.summary.memoryCount, 2);
      expect(resolved.photoCount, 2);
    });

    test('resolves inclusive date ranges without creating a Trip', () async {
      final before = await db.select(db.trips).get();
      final resolved = await service.resolveSource(
        TravelBookSourceSpec.dateRange(
          startDate: DateTime(2024, 2, 1),
          endDate: DateTime(2024, 2, 29, 23, 59, 59, 999),
          title: 'February',
        ),
      );
      final after = await db.select(db.trips).get();

      expect(resolved.memories.map((memory) => memory.id), ['memory-ankara']);
      expect(resolved.spec.kind, TravelBookSourceKind.dateRange);
      expect(after.length, before.length);
    });

    test('resolves country and city sources independently', () async {
      final country = await service.resolveSource(
        const TravelBookSourceSpec.place(title: 'Turkey', countryId: 'TR'),
      );
      final city = await service.resolveSource(
        const TravelBookSourceSpec.place(
          title: 'Istanbul',
          countryId: 'TR',
          placeId: 'istanbul',
        ),
      );

      expect(country.memories.map((memory) => memory.id), [
        'memory-istanbul',
        'memory-ankara',
      ]);
      expect(city.memories.map((memory) => memory.id), ['memory-istanbul']);
    });

    test('resolves explicit selections in chronological order', () async {
      final resolved = await service.resolveSource(
        const TravelBookSourceSpec.selectedMemories(
          memoryIds: {'memory-berlin', 'memory-istanbul'},
          title: 'My highlights',
        ),
      );

      expect(resolved.memories.map((memory) => memory.id), [
        'memory-istanbul',
        'memory-berlin',
      ]);
      expect(resolved.summary.title, 'My highlights');
      expect(resolved.summary.placeCount, 2);
    });

    test(
      'user memories remain available when the optional geo catalog is unavailable',
      () async {
        final withoutCatalog = TravelBookSourceService(
          db,
          db.tripDao,
          geoRepositoryLoader: () =>
              Future.error(StateError('geo package unavailable')),
        );

        final resolved = await withoutCatalog.resolveSource(
          const TravelBookSourceSpec.selectedMemories(
            memoryIds: {'memory-istanbul', 'memory-berlin'},
            title: 'Offline highlights',
          ),
          localeTag: 'tr',
        );

        expect(resolved.memories.map((memory) => memory.id), [
          'memory-istanbul',
          'memory-berlin',
        ]);
        expect(resolved.photoCount, 2);
        expect(resolved.memories.first.poiName, 'Hagia Sophia');
        expect(resolved.memories.first.countryName, 'Türkiye');
      },
    );

    test('place picker exposes real country and city counts', () async {
      final options = await service.loadPlaceSourceOptions();
      final turkey = options.singleWhere(
        (option) => option.isCountry && option.countryId == 'TR',
      );
      final istanbul = options.singleWhere(
        (option) => !option.isCountry && option.placeId == 'istanbul',
      );

      expect(turkey.memoryCount, 2);
      expect(istanbul.memoryCount, 1);
      expect(options.first.isCountry, isTrue);
    });

    test('selected subset is applied after source resolution', () async {
      final resolved = await service.resolveSource(
        const TravelBookSourceSpec.place(title: 'Turkey', countryId: 'TR'),
        selectedMemoryIds: {'memory-ankara'},
      );

      expect(resolved.memories.map((memory) => memory.id), ['memory-ankara']);
      expect(resolved.photosByMemory.keys.toSet(), {'memory-ankara'});
    });

    test(
      'large explicit selections are chunked and keep a bounded identity',
      () async {
        final ids = List<String>.generate(
          1005,
          (index) => 'bulk-memory-${index.toString().padLeft(4, '0')}',
        );
        await db.batch((batch) {
          batch.insertAll(db.memoryEntries, [
            for (var index = 0; index < ids.length; index++)
              MemoryEntriesCompanion.insert(
                id: ids[index],
                title: Value('Bulk memory $index'),
                entryDateTime: DateTime(
                  2025,
                  1,
                  1,
                ).add(Duration(minutes: index)).millisecondsSinceEpoch,
              ),
          ]);
          batch.insertAll(db.photos, [
            for (var index = 0; index < ids.length; index++)
              PhotosCompanion.insert(
                id: 'bulk-photo-${index.toString().padLeft(4, '0')}',
                memoryEntryId: ids[index],
                localPath: '/photos/bulk-$index.jpg',
                createdAt: DateTime(
                  2025,
                  1,
                  1,
                ).add(Duration(minutes: index)).millisecondsSinceEpoch,
              ),
          ]);
        });

        final spec = TravelBookSourceSpec.selectedMemories(
          memoryIds: ids.toSet(),
          title: 'Large selection',
        );
        final resolved = await service.resolveSource(spec);
        final reordered = await service.resolveSource(
          TravelBookSourceSpec.selectedMemories(
            memoryIds: ids.reversed.toSet(),
            title: 'Large selection',
          ),
        );

        expect(resolved.memories.length, ids.length);
        expect(resolved.photoCount, ids.length);
        expect(resolved.summary.id, reordered.summary.id);
        expect(resolved.summary.id.length, lessThan(64));
        expect(resolved.memories.first.id, ids.first);
        expect(resolved.memories.last.id, ids.last);
      },
    );
  });
}

Future<void> _seedSourceGraph(AppDatabase db) async {
  await db.batch((batch) {
    batch.insertAll(db.trips, [
      TripsCompanion.insert(
        id: 'trip-tr',
        title: 'Turkey Trip',
        createdAt: DateTime(2024, 1, 1).millisecondsSinceEpoch,
      ),
      TripsCompanion.insert(
        id: 'trip-de',
        title: 'Berlin Trip',
        createdAt: DateTime(2024, 3, 1).millisecondsSinceEpoch,
      ),
    ]);
    batch.insertAll(db.memoryEntries, [
      MemoryEntriesCompanion.insert(
        id: 'memory-istanbul',
        poiId: const Value('poi-istanbul'),
        travelPlaceId: const Value('istanbul'),
        tripId: const Value('trip-tr'),
        title: const Value('Istanbul morning'),
        entryDateTime: DateTime(2024, 1, 10, 9).millisecondsSinceEpoch,
      ),
      MemoryEntriesCompanion.insert(
        id: 'memory-ankara',
        poiId: const Value('poi-ankara'),
        travelPlaceId: const Value('ankara'),
        tripId: const Value('trip-tr'),
        title: const Value('Ankara afternoon'),
        entryDateTime: DateTime(2024, 2, 10, 14).millisecondsSinceEpoch,
      ),
      MemoryEntriesCompanion.insert(
        id: 'memory-berlin',
        poiId: const Value('poi-berlin'),
        travelPlaceId: const Value('berlin'),
        tripId: const Value('trip-de'),
        title: const Value('Berlin evening'),
        entryDateTime: DateTime(2024, 3, 10, 18).millisecondsSinceEpoch,
      ),
    ]);
    batch.insertAll(db.photos, [
      PhotosCompanion.insert(
        id: 'photo-istanbul',
        memoryEntryId: 'memory-istanbul',
        localPath: '/photos/istanbul.jpg',
        createdAt: DateTime(2024, 1, 10, 9).millisecondsSinceEpoch,
      ),
      PhotosCompanion.insert(
        id: 'photo-ankara',
        memoryEntryId: 'memory-ankara',
        localPath: '/photos/ankara.jpg',
        createdAt: DateTime(2024, 2, 10, 14).millisecondsSinceEpoch,
      ),
      PhotosCompanion.insert(
        id: 'photo-berlin',
        memoryEntryId: 'memory-berlin',
        localPath: '/photos/berlin.jpg',
        createdAt: DateTime(2024, 3, 10, 18).millisecondsSinceEpoch,
      ),
    ]);
  });

  await seedReferenceMemoryGeoLink(
    db,
    memoryId: 'memory-istanbul',
    referencePoiStableId: 'poi-istanbul',
    destinationStableId: 'istanbul',
    countryIso2: 'TR',
    snapshotName: 'Hagia Sophia',
    lat: 41,
    lon: 29,
    categoryKey: 'historic',
  );
  await seedReferenceMemoryGeoLink(
    db,
    memoryId: 'memory-ankara',
    referencePoiStableId: 'poi-ankara',
    destinationStableId: 'ankara',
    countryIso2: 'TR',
    snapshotName: 'Anitkabir',
    lat: 39.9,
    lon: 32.8,
    categoryKey: 'historic',
  );
  await seedReferenceMemoryGeoLink(
    db,
    memoryId: 'memory-berlin',
    referencePoiStableId: 'poi-berlin',
    destinationStableId: 'berlin',
    countryIso2: 'DE',
    snapshotName: 'Brandenburg Gate',
    lat: 52.5,
    lon: 13.4,
    categoryKey: 'historic',
  );
}
