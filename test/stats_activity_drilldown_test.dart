import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/memory_feed_service.dart';
import 'package:travel_archive/core/services/stats_service.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  test('stats exposes exact streak ranges for activity drilldowns', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final today = DateTime.now();
    final dates = <DateTime>[
      DateTime(today.year, today.month, today.day, 12),
      DateTime(today.year, today.month, today.day - 1, 12),
      DateTime(2024, 2, 12, 12),
      DateTime(2024, 2, 11, 12),
      DateTime(2024, 2, 10, 12),
    ];
    for (var index = 0; index < dates.length; index++) {
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'memory-$index',
              entryDateTime: dates[index].millisecondsSinceEpoch,
            ),
          );
    }

    final stats = await TravelStatsService(db).loadDashboardData();

    expect(stats.currentStreak, 2);
    expect(
      stats.currentStreakStart,
      DateTime(today.year, today.month, today.day - 1),
    );
    expect(
      stats.currentStreakEndExclusive,
      DateTime(today.year, today.month, today.day + 1),
    );
    expect(stats.longestStreak, 3);
    expect(stats.longestStreakStart, DateTime(2024, 2, 10));
    expect(stats.longestStreakEndExclusive, DateTime(2024, 2, 13));
  });

  test('memory feed date bounds are inclusive then exclusive', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final dates = <DateTime>[
      DateTime(2024, 6, 30, 23, 59),
      DateTime(2024, 7, 1),
      DateTime(2024, 7, 31, 23, 59),
      DateTime(2024, 8, 1),
    ];
    for (var index = 0; index < dates.length; index++) {
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'memory-$index',
              title: Value('Memory $index'),
              entryDateTime: dates[index].millisecondsSinceEpoch,
            ),
          );
    }

    final page = await MemoryFeedService(db).getMemoryFeedPage(
      startDate: DateTime(2024, 7),
      endDateExclusive: DateTime(2024, 8),
      limit: 20,
    );

    expect(page.memories.map((memory) => memory.id), ['memory-2', 'memory-1']);
    expect(page.hasMore, isFalse);
  });

  test(
    'stats merges legacy Other keys and category feed matches its count',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      for (final entry in const <(String, String)>[
        ('museum-memory', 'museum'),
        ('general-memory', 'general'),
        ('unknown-memory', 'legacy_unknown_category'),
      ]) {
        await db
            .into(db.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: entry.$1,
                entryDateTime: DateTime(2024, 8, 24).millisecondsSinceEpoch,
              ),
            );
        await seedReferenceMemoryGeoLink(
          db,
          memoryId: entry.$1,
          referencePoiStableId: 'poi-${entry.$1}',
          destinationStableId: 'destination-1',
          countryIso2: 'TR',
          categoryKey: entry.$2,
        );
      }

      final stats = await TravelStatsService(db).loadDashboardData();
      expect(
        stats.topCategories.map((item) => (item.type, item.count)),
        containsAll(<(String, int)>[('museum', 1), ('other', 2)]),
      );
      expect(
        stats.topCategories.where((item) => item.type == 'other'),
        hasLength(1),
      );

      final feed = MemoryFeedService(db);
      final museum = await feed.getMemoryFeedPage(categoryKey: 'museum');
      final other = await feed.getMemoryFeedPage(categoryKey: 'other');

      expect(museum.memories.map((item) => item.id), ['museum-memory']);
      expect(other.memories.map((item) => item.id).toSet(), {
        'general-memory',
        'unknown-memory',
      });
    },
  );
}
