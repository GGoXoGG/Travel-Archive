import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/database_providers.dart';

class ArchiveMemoryPreview {
  final String memoryId;
  final String? title;
  final String? imagePath;
  final int? imageWidth, imageHeight;
  double? get aspectRatio =>
      imageWidth != null &&
          imageHeight != null &&
          imageWidth! > 0 &&
          imageHeight! > 0
      ? imageWidth! / imageHeight!
      : null;

  const ArchiveMemoryPreview({
    required this.memoryId,
    this.title,
    this.imagePath,
    this.imageWidth,
    this.imageHeight,
  });
}

class ArchiveOverview {
  final int memories;
  final int photos;
  final int trips;
  final int books;
  final List<ArchiveMemoryPreview> previews;

  const ArchiveOverview({
    required this.memories,
    required this.photos,
    required this.trips,
    required this.books,
    this.previews = const [],
  });
}

/// A small, local-only archive snapshot. Opening the archive never waits for
/// geography packages, image decoding or a network request. Trash operations
/// remove live rows, so these counts also follow delete/undo and restore.
final archiveOverviewProvider = StreamProvider.autoDispose<ArchiveOverview>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        '''
    WITH recent AS (
      SELECT id, title, entry_date_time,
        (SELECT COALESCE(NULLIF(thumbnail_path, ''), local_path)
         FROM photos WHERE memory_entry_id = m.id
         ORDER BY created_at ASC, id ASC LIMIT 1) AS image_path,
        (SELECT id FROM photos WHERE memory_entry_id = m.id ORDER BY created_at ASC, id ASC LIMIT 1) AS photo_id
      FROM memory_entries m
      ORDER BY entry_date_time DESC, id DESC LIMIT 3
    )
    SELECT
      (SELECT COUNT(*) FROM memory_entries) AS memories,
      (SELECT COUNT(*) FROM photos) AS photos,
      (SELECT COUNT(*) FROM trips) AS trips,
      (SELECT COUNT(*) FROM travel_book_projects) AS books,
      recent.id AS memory_id, recent.title, recent.image_path, metrics.width AS image_width, metrics.height AS image_height
    FROM (SELECT 1) LEFT JOIN recent ON 1 = 1
    LEFT JOIN travel_book_photo_metrics metrics ON metrics.photo_id = recent.photo_id
    ORDER BY recent.entry_date_time DESC, recent.id DESC
  ''',
        readsFrom: {
          db.memoryEntries,
          db.photos,
          db.travelBookPhotoMetrics,
          db.trips,
          db.travelBookProjects,
        },
      )
      .watch()
      .map(
        (rows) => ArchiveOverview(
          memories: rows.first.read<int>('memories'),
          photos: rows.first.read<int>('photos'),
          trips: rows.first.read<int>('trips'),
          books: rows.first.read<int>('books'),
          previews: [
            for (final row in rows)
              if (row.readNullable<String>('memory_id') case final String id)
                ArchiveMemoryPreview(
                  memoryId: id,
                  title: row.readNullable<String>('title'),
                  imagePath: row.readNullable<String>('image_path'),
                  imageWidth: row.readNullable<int>('image_width'),
                  imageHeight: row.readNullable<int>('image_height'),
                ),
          ],
        ),
      );
});
