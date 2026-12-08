import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/stats_service.dart';

void main() {
  test(
    'stats stream publishes committed user-truth mutations without refresh',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);

      final service = TravelStatsService(database);
      final initial = Completer<StatsDashboardData>();
      final updated = Completer<StatsDashboardData>();
      final subscription = service.watchDashboardData().listen((data) {
        if (data.totalMemories == 0 && !initial.isCompleted) {
          initial.complete(data);
        }
        if (data.totalMemories == 1 && !updated.isCompleted) {
          updated.complete(data);
        }
      });
      addTearDown(subscription.cancel);

      expect(
        (await initial.future.timeout(
          const Duration(seconds: 2),
        )).totalMemories,
        0,
      );

      await database.transaction(() async {
        await database
            .into(database.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: 'memory-1',
                entryDateTime: DateTime(2026, 7, 20).millisecondsSinceEpoch,
                title: const Value('Museum'),
              ),
            );
        await database.customStatement(
          '''INSERT INTO memory_geo_links(
               memory_id,reference_poi_stable_id,destination_stable_id,country_iso2,
               snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
             VALUES(?,?,?,?,?,?,?,?)''',
          [
            'memory-1',
            'poi:museum',
            'dest:istanbul',
            'TR',
            'Museum',
            41.01,
            29.01,
            'museum',
          ],
        );
      });

      final next = await updated.future.timeout(const Duration(seconds: 2));
      expect(next.totalMemories, 1);
      expect(next.totalPlaces, 1);
      expect(next.totalDestinations, 1);
      expect(next.totalCountries, 1);
      // Catalog-derived status totals are unavailable without a mounted
      // GeoEntityRepository; the user snapshot count above remains truthful.
      expect(next.visitedCountries, 0);
    },
  );
}
