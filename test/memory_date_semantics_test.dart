import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/memory_feed_service.dart';
import 'package:travel_archive/core/services/on_this_day_service.dart';

void main() {
  group('local date memory semantics', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('On This Day matches the local calendar day near midnight', () async {
      final oldLocalTime = DateTime(2023, 5, 19, 0, 30);
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'midnight-memory',
              title: const Value('Local midnight'),
              entryDateTime: oldLocalTime.millisecondsSinceEpoch,
            ),
          );

      final memories = await OnThisDayService(
        db,
      ).getOnThisDayMemories(referenceDate: DateTime(2024, 5, 19, 12));

      expect(memories.map((memory) => memory.id), contains('midnight-memory'));
    });

    test('feed date counts group by local calendar date', () async {
      final localTime = DateTime(2024, 5, 19, 0, 30);
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'feed-memory',
              title: const Value('Local day'),
              entryDateTime: localTime.millisecondsSinceEpoch,
            ),
          );

      final counts = await MemoryFeedService(db).getMemoryCountByDate(
        startDate: DateTime(2024, 5, 19),
        endDate: DateTime(2024, 5, 20),
      );

      expect(counts[DateTime(2024, 5, 19)], 1);
    });
  });
}
