import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import '../database/app_database.dart';
import '../geography/vnext/geo_entity_repository.dart';
import '../poi/poi_category_catalog.dart';

class MemoryFeedCursor {
  final int entryDateTimeMillis;
  final int? rating;
  final String memoryId;

  const MemoryFeedCursor({
    required this.entryDateTimeMillis,
    required this.rating,
    required this.memoryId,
  });

  factory MemoryFeedCursor.after(FeedMemory memory) => MemoryFeedCursor(
    entryDateTimeMillis: memory.entryDateTime.millisecondsSinceEpoch,
    rating: memory.rating,
    memoryId: memory.id,
  );
}

class MemoryFeedPage {
  final List<FeedMemory> memories;
  final bool hasMore;
  final MemoryFeedCursor? nextCursor;

  const MemoryFeedPage({
    required this.memories,
    required this.hasMore,
    required this.nextCursor,
  });
}

class MemoryFeedService {
  final AppDatabase _db;
  final Future<GeoEntityRepository> Function()? _geoRepositoryLoader;

  MemoryFeedService(
    this._db, {
    Future<GeoEntityRepository> Function()? geoRepositoryLoader,
  }) : _geoRepositoryLoader = geoRepositoryLoader;

  /// Joined feeds need an explicit invalidation set.  This makes an open trip
  /// update when an attached photo, its memory, or its place metadata changes.
  Stream<List<FeedMemory>> watchMemoryFeed({
    String? countryId,
    String? travelPlaceId,
    String? poiId,
    String? categoryKey,
    String? tripId,
    bool triplessOnly = false,
    int limit = 20,
    int offset = 0,
    FeedSortOrder sortOrder = FeedSortOrder.dateDesc,
    DateTime? startDate,
    DateTime? endDateExclusive,
  }) async* {
    Future<List<FeedMemory>> load() => getMemoryFeed(
      countryId: countryId,
      travelPlaceId: travelPlaceId,
      poiId: poiId,
      categoryKey: categoryKey,
      tripId: tripId,
      triplessOnly: triplessOnly,
      limit: limit,
      offset: offset,
      sortOrder: sortOrder,
      startDate: startDate,
      endDateExclusive: endDateExclusive,
    );

    yield await load();
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.memoryEntries, _db.photos, _db.trips]),
    )) {
      yield await load();
    }
  }

  Future<List<FeedMemory>> getMemoryFeed({
    String? countryId,
    String? travelPlaceId,
    String? poiId,
    String? categoryKey,
    String? tripId,
    bool triplessOnly = false,
    int limit = 20,
    @Deprecated('Use getMemoryFeedPage with a keyset cursor.') int offset = 0,
    FeedSortOrder sortOrder = FeedSortOrder.dateDesc,
    DateTime? startDate,
    DateTime? endDateExclusive,
  }) async {
    MemoryFeedCursor? cursor;
    if (offset > 0) {
      final prefix = await getMemoryFeedPage(
        countryId: countryId,
        travelPlaceId: travelPlaceId,
        poiId: poiId,
        categoryKey: categoryKey,
        tripId: tripId,
        triplessOnly: triplessOnly,
        limit: offset,
        sortOrder: sortOrder,
        startDate: startDate,
        endDateExclusive: endDateExclusive,
      );
      cursor = prefix.nextCursor;
      if (cursor == null) return const <FeedMemory>[];
    }
    return (await getMemoryFeedPage(
      countryId: countryId,
      travelPlaceId: travelPlaceId,
      poiId: poiId,
      categoryKey: categoryKey,
      tripId: tripId,
      triplessOnly: triplessOnly,
      limit: limit,
      cursor: cursor,
      sortOrder: sortOrder,
      startDate: startDate,
      endDateExclusive: endDateExclusive,
    )).memories;
  }

  Future<MemoryFeedPage> getMemoryFeedPage({
    String? countryId,
    String? travelPlaceId,
    String? poiId,
    String? categoryKey,
    String? tripId,
    bool triplessOnly = false,
    int limit = 20,
    MemoryFeedCursor? cursor,
    FeedSortOrder sortOrder = FeedSortOrder.dateDesc,
    DateTime? startDate,
    DateTime? endDateExclusive,
  }) async {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
    final whereClauses = <String>[];
    final variables = <Variable<Object>>[];

    if (startDate != null) {
      whereClauses.add('m.entry_date_time >= ?');
      variables.add(Variable.withInt(startDate.millisecondsSinceEpoch));
    }
    if (endDateExclusive != null) {
      whereClauses.add('m.entry_date_time < ?');
      variables.add(Variable.withInt(endDateExclusive.millisecondsSinceEpoch));
    }

    if (countryId != null) {
      whereClauses.add('g.country_iso2 = ?');
      variables.add(Variable.withString(countryId));
    }

    if (travelPlaceId != null) {
      final ids = await _destinationIdentitySet(travelPlaceId);
      final placeholders = List.filled(ids.length, '?').join(',');
      whereClauses.add('g.destination_stable_id IN ($placeholders)');
      variables.addAll(ids.map(Variable.withString));
    }

    if (poiId != null) {
      final ids = await _poiIdentitySet(poiId);
      final placeholders = List.filled(ids.length, '?').join(',');
      whereClauses.add('''(
        g.reference_poi_stable_id IN ($placeholders)
        OR g.user_poi_id IN ($placeholders)
        OR up.stable_id IN ($placeholders)
      )''');
      final poiVars = ids.map(Variable.withString).toList(growable: false);
      variables.addAll(<Variable<Object>>[...poiVars, ...poiVars, ...poiVars]);
    }

    if (categoryKey != null && categoryKey.trim().isNotEmpty) {
      final categoryExpression = PoiCategoryCatalog.canonicalSqlExpression(
        'COALESCE(up.category_key, g.snapshot_category_key)',
      );
      whereClauses.add('$categoryExpression = ?');
      variables.add(
        Variable.withString(PoiCategoryCatalog.canonicalize(categoryKey)),
      );
    }

    if (triplessOnly) {
      whereClauses.add('m.trip_id IS NULL');
    } else if (tripId != null && tripId.isNotEmpty) {
      whereClauses.add('m.trip_id = ?');
      variables.add(Variable.withString(tripId));
    }

    if (cursor != null) {
      switch (sortOrder) {
        case FeedSortOrder.dateDesc:
          whereClauses.add('''
            (m.entry_date_time < ? OR
              (m.entry_date_time = ? AND m.id < ?))
          ''');
          variables.addAll(<Variable<Object>>[
            Variable.withInt(cursor.entryDateTimeMillis),
            Variable.withInt(cursor.entryDateTimeMillis),
            Variable.withString(cursor.memoryId),
          ]);
          break;
        case FeedSortOrder.dateAsc:
          whereClauses.add('''
            (m.entry_date_time > ? OR
              (m.entry_date_time = ? AND m.id > ?))
          ''');
          variables.addAll(<Variable<Object>>[
            Variable.withInt(cursor.entryDateTimeMillis),
            Variable.withInt(cursor.entryDateTimeMillis),
            Variable.withString(cursor.memoryId),
          ]);
          break;
        case FeedSortOrder.ratingDesc:
          if (cursor.rating == null) {
            whereClauses.add('''
              (m.rating IS NULL AND
                (m.entry_date_time < ? OR
                  (m.entry_date_time = ? AND m.id < ?)))
            ''');
            variables.addAll(<Variable<Object>>[
              Variable.withInt(cursor.entryDateTimeMillis),
              Variable.withInt(cursor.entryDateTimeMillis),
              Variable.withString(cursor.memoryId),
            ]);
          } else {
            whereClauses.add('''
              (m.rating IS NULL OR m.rating < ? OR
                (m.rating = ? AND
                  (m.entry_date_time < ? OR
                    (m.entry_date_time = ? AND m.id < ?))))
            ''');
            variables.addAll(<Variable<Object>>[
              Variable.withInt(cursor.rating!),
              Variable.withInt(cursor.rating!),
              Variable.withInt(cursor.entryDateTimeMillis),
              Variable.withInt(cursor.entryDateTimeMillis),
              Variable.withString(cursor.memoryId),
            ]);
          }
          break;
      }
    }

    final whereClause = whereClauses.isNotEmpty
        ? 'WHERE ${whereClauses.join(' AND ')}'
        : '';

    final orderBy = switch (sortOrder) {
      FeedSortOrder.dateDesc => 'ORDER BY m.entry_date_time DESC, m.id DESC',
      FeedSortOrder.dateAsc => 'ORDER BY m.entry_date_time ASC, m.id ASC',
      FeedSortOrder.ratingDesc =>
        'ORDER BY m.rating DESC, m.entry_date_time DESC, m.id DESC',
    };

    variables.add(Variable.withInt(limit + 1));

    // The feed page is deliberately driven by the memory keyset index.
    // Correlated photo lookups are bounded by `limit + 1` and use the
    // `(memory_entry_id, created_at, id)` index. A global window/CTE here would
    // materialize the complete photos table before LIMIT and turns an 8-row
    // page into O(all photos) work.
    final results = await _db
        .customSelect(
          _memoryFeedPageSql(whereClause: whereClause, orderBy: orderBy),
          variables: variables,
        )
        .get();

    final hasMore = results.length > limit;
    final visibleRows = hasMore ? results.take(limit) : results;
    final memories = visibleRows
        .map(FeedMemory.fromRow)
        .toList(growable: false);
    return MemoryFeedPage(
      memories: memories,
      hasMore: hasMore,
      nextCursor: memories.isEmpty
          ? null
          : MemoryFeedCursor.after(memories.last),
    );
  }

  Future<List<String>> _destinationIdentitySet(String id) async {
    final normalized = id.trim();
    if (normalized.isEmpty) return const <String>[];
    final loader = _geoRepositoryLoader;
    if (loader == null) return <String>[normalized];
    final ids = await (await loader()).destinationIdentitySet(normalized);
    final ordered = ids.toList(growable: false)..sort();
    return ordered;
  }

  Future<List<String>> _poiIdentitySet(String id) async {
    final normalized = id.trim();
    if (normalized.isEmpty) return const <String>[];
    final loader = _geoRepositoryLoader;
    if (loader == null) return <String>[normalized];
    final ids = await (await loader()).poiIdentitySet(normalized);
    final ordered = ids.toList(growable: false)..sort();
    return ordered;
  }

  /// Semantic query-plan probe used by CI/profile fixtures. Tests assert
  /// bounded correlated index lookups instead of snapshotting SQLite's
  /// version-specific EXPLAIN formatting.
  Future<List<String>> explainDefaultPageQueryPlan({
    int limit = 20,
    FeedSortOrder sortOrder = FeedSortOrder.dateDesc,
  }) async {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
    final orderBy = switch (sortOrder) {
      FeedSortOrder.dateDesc => 'ORDER BY m.entry_date_time DESC, m.id DESC',
      FeedSortOrder.dateAsc => 'ORDER BY m.entry_date_time ASC, m.id ASC',
      FeedSortOrder.ratingDesc =>
        'ORDER BY m.rating DESC, m.entry_date_time DESC, m.id DESC',
    };
    final rows = await _db
        .customSelect(
          'EXPLAIN QUERY PLAN ${_memoryFeedPageSql(whereClause: '', orderBy: orderBy)}',
          variables: <Variable<Object>>[Variable.withInt(limit + 1)],
        )
        .get();
    return rows
        .map((row) => row.read<String>('detail'))
        .toList(growable: false);
  }

  static String _memoryFeedPageSql({
    required String whereClause,
    required String orderBy,
  }) =>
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
        CASE WHEN g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
          THEN COALESCE(up.name, g.snapshot_name) END AS poi_name,
        CASE WHEN g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
          THEN COALESCE(up.category_key, g.snapshot_category_key) END AS poi_type,
        g.destination_stable_id AS travel_place_id,
        CASE WHEN g.reference_poi_stable_id IS NULL AND g.user_poi_id IS NULL
          THEN g.snapshot_name END AS place_name,
        g.country_iso2 AS country_id,
        NULL AS country_name,
        (
          SELECT COUNT(*)
          FROM photos ph
          WHERE ph.memory_entry_id = m.id
        ) AS photo_count,
        (
          SELECT ph.id
          FROM photos ph
          WHERE ph.memory_entry_id = m.id
          ORDER BY ph.created_at ASC, ph.id ASC
          LIMIT 1
        ) AS first_photo_id,
        (
          SELECT ph.local_path
          FROM photos ph
          WHERE ph.memory_entry_id = m.id
          ORDER BY ph.created_at ASC, ph.id ASC
          LIMIT 1
        ) AS first_photo_path,
        (
          SELECT ph.thumbnail_path
          FROM photos ph
          WHERE ph.memory_entry_id = m.id
          ORDER BY ph.created_at ASC, ph.id ASC
          LIMIT 1
        ) AS first_thumb_path,
        (
          SELECT pm.width
          FROM photos ph
          LEFT JOIN travel_book_photo_metrics pm ON pm.photo_id = ph.id
          WHERE ph.memory_entry_id = m.id
          ORDER BY ph.created_at ASC, ph.id ASC
          LIMIT 1
        ) AS first_photo_width,
        (
          SELECT pm.height
          FROM photos ph
          LEFT JOIN travel_book_photo_metrics pm ON pm.photo_id = ph.id
          WHERE ph.memory_entry_id = m.id
          ORDER BY ph.created_at ASC, ph.id ASC
          LIMIT 1
        ) AS first_photo_height
      FROM memory_entries m
      LEFT JOIN trips t ON m.trip_id = t.id
      LEFT JOIN memory_geo_links g ON g.memory_id = m.id
      LEFT JOIN user_pois up ON up.id = g.user_poi_id
      $whereClause
      $orderBy
      LIMIT ?
      ''';

  Future<List<FeedMemory>> getRecentMemories({int limit = 10}) async {
    final thirtyDaysAgo = DateTime.now()
        .subtract(const Duration(days: 30))
        .millisecondsSinceEpoch;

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
        CASE WHEN g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
          THEN COALESCE(up.name, g.snapshot_name) END AS poi_name,
        CASE WHEN g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
          THEN COALESCE(up.category_key, g.snapshot_category_key) END AS poi_type,
        g.destination_stable_id AS travel_place_id,
        CASE WHEN g.reference_poi_stable_id IS NULL AND g.user_poi_id IS NULL
          THEN g.snapshot_name END AS place_name,
        g.country_iso2 AS country_id,
        NULL AS country_name,
        (SELECT COUNT(*) FROM photos WHERE memory_entry_id = m.id) AS photo_count,
        (SELECT id FROM photos WHERE memory_entry_id = m.id ORDER BY created_at ASC LIMIT 1) AS first_photo_id,
        (SELECT local_path FROM photos WHERE memory_entry_id = m.id ORDER BY created_at ASC LIMIT 1) AS first_photo_path,
        (SELECT thumbnail_path FROM photos WHERE memory_entry_id = m.id ORDER BY created_at ASC LIMIT 1) AS first_thumb_path,
        (SELECT pm.width FROM photos ph LEFT JOIN travel_book_photo_metrics pm ON pm.photo_id=ph.id WHERE ph.memory_entry_id=m.id ORDER BY ph.created_at ASC,ph.id ASC LIMIT 1) AS first_photo_width,
        (SELECT pm.height FROM photos ph LEFT JOIN travel_book_photo_metrics pm ON pm.photo_id=ph.id WHERE ph.memory_entry_id=m.id ORDER BY ph.created_at ASC,ph.id ASC LIMIT 1) AS first_photo_height
      FROM memory_entries m
      LEFT JOIN trips t ON m.trip_id = t.id
      LEFT JOIN memory_geo_links g ON g.memory_id = m.id
      LEFT JOIN user_pois up ON up.id = g.user_poi_id
      WHERE m.entry_date_time >= ?
      ORDER BY m.entry_date_time DESC
      LIMIT ?
      ''',
          variables: [Variable.withInt(thirtyDaysAgo), Variable.withInt(limit)],
        )
        .get();

    return results.map((row) => FeedMemory.fromRow(row)).toList();
  }

  Future<int> getTotalMemoryCount() async {
    final result = await _db
        .customSelect('SELECT COUNT(*) AS count FROM memory_entries')
        .getSingle();
    return result.read<int>('count');
  }

  Future<Map<DateTime, int>> getMemoryCountByDate({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final start = startDate ?? DateTime(2000);
    final end = endDate ?? DateTime.now();

    final results = await _db
        .customSelect(
          '''
      SELECT
        DATE(entry_date_time / 1000, 'unixepoch', 'localtime') AS date,
        COUNT(*) AS count
      FROM memory_entries
      WHERE entry_date_time >= ? AND entry_date_time <= ?
      GROUP BY DATE(entry_date_time / 1000, 'unixepoch', 'localtime')
      ''',
          variables: [
            Variable.withInt(start.millisecondsSinceEpoch),
            Variable.withInt(end.millisecondsSinceEpoch),
          ],
        )
        .get();

    final map = <DateTime, int>{};
    for (final row in results) {
      final dateStr = row.read<String>('date');
      final parts = dateStr.split('-');
      if (parts.length == 3) {
        final date = DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
        map[date] = row.read<int>('count');
      }
    }
    return map;
  }
}

enum FeedSortOrder { dateDesc, dateAsc, ratingDesc }

class FeedMemory {
  final String id;
  final String? poiId;
  final String? tripId;
  final String? tripTitle;
  final String? title;
  final String? note;
  final DateTime entryDateTime;
  final String? poiName;
  final String? poiType;
  final String? travelPlaceId;
  final String? placeName;
  final String? countryId;
  final String? countryName;
  final int photoCount;
  final String? firstPhotoId;
  final String? firstPhotoPath;
  final String? firstThumbnailPath;
  final int? firstPhotoWidth;
  final int? firstPhotoHeight;
  final int? rating;

  const FeedMemory({
    required this.id,
    this.poiId,
    this.tripId,
    this.tripTitle,
    this.title,
    this.note,
    required this.entryDateTime,
    this.poiName,
    this.poiType,
    this.travelPlaceId,
    this.placeName,
    this.countryId,
    this.countryName,
    required this.photoCount,
    this.firstPhotoId,
    this.firstPhotoPath,
    this.firstThumbnailPath,
    this.firstPhotoWidth,
    this.firstPhotoHeight,
    this.rating,
  });

  factory FeedMemory.fromRow(QueryRow row) {
    return FeedMemory(
      id: row.read<String>('id'),
      poiId: row.readNullable<String>('poi_id'),
      tripId: row.readNullable<String>('trip_id'),
      tripTitle: row.readNullable<String>('trip_title'),
      title: row.readNullable<String>('title'),
      note: row.readNullable<String>('note'),
      entryDateTime: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('entry_date_time'),
      ),
      poiName: row.readNullable<String>('poi_name'),
      poiType: row.readNullable<String>('poi_type'),
      travelPlaceId: row.readNullable<String>('travel_place_id'),
      placeName: row.readNullable<String>('place_name'),
      countryId: row.readNullable<String>('country_id'),
      countryName: row.readNullable<String>('country_name'),
      photoCount: row.read<int>('photo_count'),
      firstPhotoId: row.readNullable<String>('first_photo_id'),
      firstPhotoPath: row.readNullable<String>('first_photo_path'),
      firstThumbnailPath: row.readNullable<String>('first_thumb_path'),
      firstPhotoWidth: row.readNullable<int>('first_photo_width'),
      firstPhotoHeight: row.readNullable<int>('first_photo_height'),
      rating: row.readNullable<int>('rating'),
    );
  }

  bool get hasPhoto => photoCount > 0;

  double? get firstPhotoAspectRatio {
    final width = firstPhotoWidth;
    final height = firstPhotoHeight;
    if (width == null || height == null || width <= 0 || height <= 0) {
      return null;
    }
    return width / height;
  }

  String get displayTitle => title?.isNotEmpty == true ? title! : poiName ?? '';

  String displayTitleOr(String localizedFallback) =>
      displayTitle.isEmpty ? localizedFallback : displayTitle;

  String get locationString {
    final parts = <String>[];
    if (placeName != null) parts.add(placeName!);
    if (countryName != null) parts.add(countryName!);
    return parts.join(', ');
  }

  String formattedDate(String localeName) {
    return DateFormat.yMMMd(localeName).format(entryDateTime);
  }
}
