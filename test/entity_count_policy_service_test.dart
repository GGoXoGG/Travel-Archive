import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/core/services/stats_service.dart';

void main() {
  group('Entity count policy', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      await _seedCountFixture(db);
    });

    tearDown(() async => db.close());

    test(
      'stats exclude destination/country anchors from POI and city counts',
      () async {
        final stats = await TravelStatsService(db).loadDashboardData();

        expect(stats.totalPlaces, 1);
        expect(stats.totalDestinations, 1);
        expect(stats.totalCountries, 1);
        expect(stats.topPlaces.map((item) => item.id), contains('poi-real'));
        expect(
          stats.topPlaces.map((item) => item.id),
          isNot(contains('country:TR')),
        );
      },
    );

    test(
      'trip summaries count distinct real destinations, not country anchors',
      () async {
        final summaries = await TripDao(db).getTripSummaries();

        expect(summaries, hasLength(1));
        expect(summaries.single.memoryCount, 3);
        expect(summaries.single.placeCount, 1);
      },
    );
  });
}

Future<void> _seedCountFixture(AppDatabase db) async {
  final now = DateTime(2024, 1, 1).millisecondsSinceEpoch;
  await db
      .into(db.trips)
      .insert(
        TripsCompanion.insert(id: 'trip-1', title: 'Trip', createdAt: now),
      );
  for (final row in <(String, int)>[
    ('memory-real-poi', now),
    ('memory-place-anchor', now + 1),
    ('memory-country-anchor', now + 2),
  ]) {
    await db.customStatement(
      'INSERT INTO memory_entries(id,trip_id,entry_date_time) VALUES(?,?,?)',
      [row.$1, 'trip-1', row.$2],
    );
  }
  await db.customStatement(
    '''INSERT INTO memory_geo_links(
         memory_id,reference_poi_stable_id,destination_stable_id,country_iso2,
         snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
       VALUES(?,?,?,?,?,?,?,?)''',
    [
      'memory-real-poi',
      'poi-real',
      'dest:istanbul',
      'TR',
      'Museum',
      41.0,
      29.0,
      'museum',
    ],
  );
  await db.customStatement(
    '''INSERT INTO memory_geo_links(
         memory_id,destination_stable_id,country_iso2,snapshot_name,snapshot_lat,snapshot_lon)
       VALUES(?,?,?,?,?,?)''',
    ['memory-place-anchor', 'dest:istanbul', 'TR', 'Istanbul', 41.0, 29.0],
  );
  await db.customStatement(
    '''INSERT INTO memory_geo_links(
         memory_id,destination_stable_id,country_iso2,snapshot_name,snapshot_lat,snapshot_lon)
       VALUES(?,?,?,?,?,?)''',
    ['memory-country-anchor', 'country:TR', 'TR', 'Turkey', 39.0, 35.0],
  );
}
