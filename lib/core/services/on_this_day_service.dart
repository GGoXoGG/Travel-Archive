import 'package:drift/drift.dart';

import '../database/app_database.dart';

abstract interface class OnThisDayNotificationEligibility {
  Future<Set<OnThisDayMonthDay>> eligibleMonthDays({DateTime? referenceDate});
}

class OnThisDayService implements OnThisDayNotificationEligibility {
  final AppDatabase _db;

  OnThisDayService(this._db);

  Future<List<OnThisDayMemory>> getOnThisDayMemories({
    DateTime? referenceDate,
    int limit = 5,
  }) async {
    final today = referenceDate ?? DateTime.now();
    final month = today.month;
    final day = today.day;

    final results = await _db
        .customSelect(
          '''
      SELECT
        m.id,
        COALESCE(g.reference_poi_stable_id, g.user_poi_id, m.poi_id) AS poi_id,
        m.trip_id,
        m.title,
        m.note,
        m.entry_date_time,
        m.rating,
        t.title AS trip_title,
        CASE WHEN g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL THEN COALESCE(up.name,g.snapshot_name) END AS poi_name,
        g.destination_stable_id AS place_id,
        CASE WHEN g.reference_poi_stable_id IS NULL AND g.user_poi_id IS NULL THEN g.snapshot_name END AS place_name,
        g.country_iso2 AS country_id,
        NULL AS country_name,
        (SELECT COUNT(*) FROM photos WHERE memory_entry_id = m.id) AS photo_count,
        (SELECT local_path FROM photos
          WHERE memory_entry_id = m.id
          ORDER BY created_at ASC, id ASC
          LIMIT 1) AS first_photo_path,
        (SELECT thumbnail_path FROM photos
          WHERE memory_entry_id = m.id
          ORDER BY created_at ASC, id ASC
          LIMIT 1) AS first_thumb_path
      FROM memory_entries m
      LEFT JOIN trips t ON m.trip_id = t.id
      LEFT JOIN memory_geo_links g ON g.memory_id = m.id
      LEFT JOIN user_pois up ON up.id = g.user_poi_id
      WHERE
        CAST(strftime('%m', m.entry_date_time / 1000, 'unixepoch', 'localtime') AS INTEGER) = ?
        AND CAST(strftime('%d', m.entry_date_time / 1000, 'unixepoch', 'localtime') AS INTEGER) = ?
        AND CAST(strftime('%Y', m.entry_date_time / 1000, 'unixepoch', 'localtime') AS INTEGER) < ?
      ORDER BY photo_count DESC, m.entry_date_time DESC
      LIMIT ?
      ''',
          variables: [
            Variable.withInt(month),
            Variable.withInt(day),
            Variable.withInt(today.year),
            Variable.withInt(limit),
          ],
        )
        .get();

    return results.map((row) {
      final entryDate = DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('entry_date_time'),
      );
      return OnThisDayMemory(
        id: row.read<String>('id'),
        poiId: row.readNullable<String>('poi_id'),
        tripId: row.readNullable<String>('trip_id'),
        tripTitle: row.readNullable<String>('trip_title'),
        title: row.readNullable<String>('title'),
        note: row.readNullable<String>('note'),
        entryDateTime: entryDate,
        yearsAgo: today.year - entryDate.year,
        poiName: row.readNullable<String>('poi_name'),
        placeId: row.readNullable<String>('place_id'),
        placeName: row.readNullable<String>('place_name'),
        countryId: row.readNullable<String>('country_id'),
        countryName: row.readNullable<String>('country_name'),
        photoCount: row.read<int>('photo_count'),
        firstPhotoPath: row.readNullable<String>('first_photo_path'),
        firstThumbnailPath: row.readNullable<String>('first_thumb_path'),
        rating: row.readNullable<int>('rating'),
      );
    }).toList();
  }

  Future<bool> hasOnThisDayMemories({DateTime? referenceDate}) async {
    final memories = await getOnThisDayMemories(
      referenceDate: referenceDate,
      limit: 1,
    );
    return memories.isNotEmpty;
  }

  Future<int> getOnThisDayCount({DateTime? referenceDate}) async {
    final today = referenceDate ?? DateTime.now();
    final month = today.month;
    final day = today.day;

    final result = await _db
        .customSelect(
          '''
      SELECT COUNT(*) AS count
      FROM memory_entries
      WHERE
        CAST(strftime('%m', entry_date_time / 1000, 'unixepoch', 'localtime') AS INTEGER) = ?
        AND CAST(strftime('%d', entry_date_time / 1000, 'unixepoch', 'localtime') AS INTEGER) = ?
        AND CAST(strftime('%Y', entry_date_time / 1000, 'unixepoch', 'localtime') AS INTEGER) < ?
      ''',
          variables: [
            Variable.withInt(month),
            Variable.withInt(day),
            Variable.withInt(today.year),
          ],
        )
        .getSingle();

    return result.read<int>('count');
  }

  /// Returns only the month/day keys needed for local scheduling. The query
  /// intentionally exposes no memory title, note, location, photo or user
  /// content to the notification layer.
  @override
  Future<Set<OnThisDayMonthDay>> eligibleMonthDays({
    DateTime? referenceDate,
  }) async {
    final today = referenceDate ?? DateTime.now();
    final rows = await _db
        .customSelect(
          '''
      SELECT DISTINCT
        CAST(strftime('%m', entry_date_time / 1000, 'unixepoch', 'localtime') AS INTEGER) AS month,
        CAST(strftime('%d', entry_date_time / 1000, 'unixepoch', 'localtime') AS INTEGER) AS day
      FROM memory_entries
      WHERE entry_date_time IS NOT NULL
        AND CAST(strftime('%Y', entry_date_time / 1000, 'unixepoch', 'localtime') AS INTEGER) < ?
      ''',
          variables: [Variable.withInt(today.year)],
        )
        .get();
    return rows
        .map(
          (row) =>
              OnThisDayMonthDay(row.read<int>('month'), row.read<int>('day')),
        )
        .toSet();
  }
}

class OnThisDayMonthDay {
  final int month;
  final int day;

  const OnThisDayMonthDay(this.month, this.day);

  @override
  bool operator ==(Object other) =>
      other is OnThisDayMonthDay && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(month, day);
}

class OnThisDayMemory {
  final String id;
  final String? poiId;
  final String? tripId;
  final String? tripTitle;
  final String? title;
  final String? note;
  final DateTime entryDateTime;
  final int yearsAgo;
  final String? poiName;
  final String? placeId;
  final String? placeName;
  final String? countryId;
  final String? countryName;
  final int photoCount;
  final String? firstPhotoPath;
  final String? firstThumbnailPath;
  final int? rating;

  const OnThisDayMemory({
    required this.id,
    this.poiId,
    this.tripId,
    this.tripTitle,
    this.title,
    this.note,
    required this.entryDateTime,
    required this.yearsAgo,
    this.poiName,
    this.placeId,
    this.placeName,
    this.countryId,
    this.countryName,
    required this.photoCount,
    this.firstPhotoPath,
    this.firstThumbnailPath,
    this.rating,
  });

  /// This model stays locale-neutral. Presentation chooses a translated
  /// fallback title when neither a memory title nor a POI name is available.
  String get displayTitle {
    final normalizedTitle = title?.trim();
    if (normalizedTitle?.isNotEmpty == true) return normalizedTitle!;
    return poiName?.trim() ?? '';
  }

  String get locationString {
    final parts = <String>[];
    if (poiName != null) parts.add(poiName!);
    if (placeName != null) parts.add(placeName!);
    if (countryName != null) parts.add(countryName!);
    return parts.join(', ');
  }

  bool get hasPhoto => photoCount > 0;
}
