import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/memory_feed_service.dart';
import 'package:drift/native.dart';

void main() {
  test(
    'feed exposes first-photo geometry before the detail hero starts',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'memory-portrait',
              entryDateTime: 1,
            ),
          );
      await db
          .into(db.photos)
          .insert(
            PhotosCompanion.insert(
              id: 'photo-portrait',
              memoryEntryId: 'memory-portrait',
              localPath: '/tmp/portrait.jpg',
              createdAt: 1,
            ),
          );
      await db
          .into(db.travelBookPhotoMetrics)
          .insert(
            TravelBookPhotoMetricsCompanion.insert(
              photoId: 'photo-portrait',
              width: 900,
              height: 1600,
              orientation: 'portrait',
              updatedAt: 1,
            ),
          );

      final page = await MemoryFeedService(db).getMemoryFeedPage(limit: 10);

      expect(page.memories, hasLength(1));
      expect(page.memories.single.firstPhotoWidth, 900);
      expect(page.memories.single.firstPhotoHeight, 1600);
      expect(
        page.memories.single.firstPhotoAspectRatio,
        closeTo(0.5625, 0.0001),
      );
    },
  );
}
