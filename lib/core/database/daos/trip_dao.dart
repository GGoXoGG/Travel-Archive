import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';

part 'trip_dao.g.dart';

class TripSummary {
  final String id;
  final String title;
  final String? coverPhotoPath;
  final DateTime createdAt;
  final DateTime? startDate;
  final DateTime? endDate;
  final int memoryCount;
  final int photoCount;
  final int placeCount;
  final DateTime? lastMemoryAt;

  const TripSummary({
    required this.id,
    required this.title,
    required this.coverPhotoPath,
    required this.createdAt,
    required this.startDate,
    required this.endDate,
    required this.memoryCount,
    required this.photoCount,
    required this.placeCount,
    required this.lastMemoryAt,
  });

  bool get hasMemories => memoryCount > 0;
}

@DriftAccessor(tables: [Trips, MemoryEntries, Photos])
class TripDao extends DatabaseAccessor<AppDatabase> with _$TripDaoMixin {
  TripDao(super.db);

  Future<void> insertTrip(TripsCompanion trip) => into(trips).insert(trip);

  Future<void> updateTrip(String id, TripsCompanion trip) async {
    await transaction(() async {
      await (update(trips)..where((t) => t.id.equals(id))).write(trip);
      await _markTravelBookProjectsStaleForTrips([id]);
    });
  }

  /// Legacy/internal primitive. Presentation must use TripReversibilityService;
  /// even this maintenance path preserves Travel Books as standalone content.
  Future<void> deleteTrip(String id) async {
    await transaction(() async {
      final trip = await getTrip(id);
      if (trip == null) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      final deletedAt = DateTime.fromMillisecondsSinceEpoch(
        now,
      ).toUtc().toIso8601String();
      final projects = await customSelect(
        '''SELECT id, title, source_snapshot_json
           FROM travel_book_projects
           WHERE source_trip_id = ?''',
        variables: [Variable.withString(id)],
      ).get();
      for (final project in projects) {
        final projectId = project.read<String>('id');
        final memoryRows = await customSelect(
          '''SELECT memory_id
             FROM travel_book_memory_selections
             WHERE project_id = ? AND is_included = 1
             ORDER BY sort_order ASC, memory_id ASC''',
          variables: [Variable.withString(projectId)],
        ).get();
        final memoryIds = memoryRows
            .map((row) => row.read<String>('memory_id'))
            .toList(growable: false);
        final currentSnapshot = project
            .readNullable<String>('source_snapshot_json')
            ?.trim();
        final sourceSnapshot = memoryIds.isNotEmpty
            ? jsonEncode({
                'version': 1,
                'kind': 'selectedMemories',
                'title': project.read<String>('title'),
                'memoryIds': memoryIds,
                'originTripId': trip.id,
                'sourceDeletedAt': deletedAt,
              })
            : currentSnapshot != null && currentSnapshot.isNotEmpty
            ? currentSnapshot
            : jsonEncode({
                'sourceTripId': trip.id,
                'sourceTitle': trip.title,
                'deletedAt': deletedAt,
              });
        await customStatement(
          '''UPDATE travel_book_projects
             SET source_state = 'source_deleted',
                 source_snapshot_json = ?,
                 updated_at = ?
             WHERE id = ?''',
          [sourceSnapshot, now, projectId],
        );
      }
      await (delete(trips)..where((t) => t.id.equals(id))).go();
    });
  }

  Future<Trip?> getTrip(String id) =>
      (select(trips)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<Trip?> watchTrip(String id) =>
      (select(trips)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Stream<List<Trip>> watchAllTrips() =>
      (select(trips)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<List<Trip>> searchTrips(String query, {int limit = 20}) {
    final normalized = query.trim();
    final selectable = select(trips)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
      ..limit(limit);
    if (normalized.isNotEmpty) {
      selectable.where((t) => t.title.like('%$normalized%'));
    }
    return selectable.get();
  }

  Future<List<TripSummary>> getTripSummaries({
    int? limit,
    String? query,
    bool recentFirst = true,
  }) async {
    final sql = StringBuffer('''
      SELECT
        t.id AS trip_id,
        t.title AS trip_title,
        t.cover_photo_path AS trip_cover_photo_path,
        t.created_at AS trip_created_at,
        MIN(m.entry_date_time) AS start_date,
        MAX(m.entry_date_time) AS end_date,
        COUNT(DISTINCT m.id) AS memory_count,
        COUNT(DISTINCT ph.id) AS photo_count,
        COUNT(DISTINCT CASE WHEN g.destination_stable_id NOT LIKE 'country:%' THEN g.destination_stable_id END) AS place_count,
        MAX(m.entry_date_time) AS last_memory_at,
        (
          SELECT COALESCE(t.cover_photo_path, ph2.thumbnail_path, ph2.local_path)
          FROM memory_entries m2
          LEFT JOIN photos ph2 ON ph2.memory_entry_id = m2.id
          WHERE m2.trip_id = t.id
          ORDER BY m2.entry_date_time ASC, ph2.created_at ASC
          LIMIT 1
        ) AS resolved_cover_photo_path
      FROM trips t
      LEFT JOIN memory_entries m ON m.trip_id = t.id
      LEFT JOIN photos ph ON ph.memory_entry_id = m.id
      LEFT JOIN memory_geo_links g ON g.memory_id = m.id
    ''');
    final variables = <Variable<Object>>[];

    final normalized = query?.trim() ?? '';
    if (normalized.isNotEmpty) {
      sql.write(' WHERE t.title LIKE ? ');
      variables.add(Variable.withString('%$normalized%'));
    }

    sql.write('''
      GROUP BY t.id, t.title, t.cover_photo_path, t.created_at
      ORDER BY
    ''');
    sql.write(
      recentFirst
          ? 'COALESCE(MAX(m.entry_date_time), t.created_at) DESC, t.title COLLATE NOCASE ASC'
          : 't.title COLLATE NOCASE ASC',
    );

    if (limit != null) {
      sql.write(' LIMIT ?');
      variables.add(Variable.withInt(limit));
    }

    final rows = await customSelect(
      sql.toString(),
      variables: variables,
      readsFrom: {trips, memoryEntries, photos},
    ).get();
    return rows.map(_summaryFromRow).toList();
  }

  Stream<List<TripSummary>> watchTripSummaries({int? limit}) {
    final sql = StringBuffer('''
      SELECT
        t.id AS trip_id,
        t.title AS trip_title,
        t.cover_photo_path AS trip_cover_photo_path,
        t.created_at AS trip_created_at,
        MIN(m.entry_date_time) AS start_date,
        MAX(m.entry_date_time) AS end_date,
        COUNT(DISTINCT m.id) AS memory_count,
        COUNT(DISTINCT ph.id) AS photo_count,
        COUNT(DISTINCT CASE WHEN g.destination_stable_id NOT LIKE 'country:%' THEN g.destination_stable_id END) AS place_count,
        MAX(m.entry_date_time) AS last_memory_at,
        (
          SELECT COALESCE(t.cover_photo_path, ph2.thumbnail_path, ph2.local_path)
          FROM memory_entries m2
          LEFT JOIN photos ph2 ON ph2.memory_entry_id = m2.id
          WHERE m2.trip_id = t.id
          ORDER BY m2.entry_date_time ASC, ph2.created_at ASC
          LIMIT 1
        ) AS resolved_cover_photo_path
      FROM trips t
      LEFT JOIN memory_entries m ON m.trip_id = t.id
      LEFT JOIN photos ph ON ph.memory_entry_id = m.id
      LEFT JOIN memory_geo_links g ON g.memory_id = m.id
      GROUP BY t.id, t.title, t.cover_photo_path, t.created_at
      ORDER BY COALESCE(MAX(m.entry_date_time), t.created_at) DESC,
               t.title COLLATE NOCASE ASC
    ''');
    final variables = <Variable<Object>>[];
    if (limit != null) {
      sql.write(' LIMIT ?');
      variables.add(Variable.withInt(limit));
    }
    return customSelect(
      sql.toString(),
      variables: variables,
      readsFrom: {trips, memoryEntries, photos},
    ).watch().map((rows) => rows.map(_summaryFromRow).toList());
  }

  Stream<TripSummary?> watchTripSummary(String tripId) {
    return customSelect(
      '''
      SELECT
        t.id AS trip_id,
        t.title AS trip_title,
        t.cover_photo_path AS trip_cover_photo_path,
        t.created_at AS trip_created_at,
        MIN(m.entry_date_time) AS start_date,
        MAX(m.entry_date_time) AS end_date,
        COUNT(DISTINCT m.id) AS memory_count,
        COUNT(DISTINCT ph.id) AS photo_count,
        COUNT(DISTINCT CASE WHEN g.destination_stable_id NOT LIKE 'country:%' THEN g.destination_stable_id END) AS place_count,
        MAX(m.entry_date_time) AS last_memory_at,
        (
          SELECT COALESCE(t.cover_photo_path, ph2.thumbnail_path, ph2.local_path)
          FROM memory_entries m2
          LEFT JOIN photos ph2 ON ph2.memory_entry_id = m2.id
          WHERE m2.trip_id = t.id
          ORDER BY m2.entry_date_time ASC, ph2.created_at ASC
          LIMIT 1
        ) AS resolved_cover_photo_path
      FROM trips t
      LEFT JOIN memory_entries m ON m.trip_id = t.id
      LEFT JOIN photos ph ON ph.memory_entry_id = m.id
      LEFT JOIN memory_geo_links g ON g.memory_id = m.id
      WHERE t.id = ?
      GROUP BY t.id, t.title, t.cover_photo_path, t.created_at
      LIMIT 1
      ''',
      variables: [Variable.withString(tripId)],
      readsFrom: {trips, memoryEntries, photos},
    ).watchSingleOrNull().map(
      (row) => row == null ? null : _summaryFromRow(row),
    );
  }

  Future<List<Trip>> getRecentlyUsedTrips({int limit = 5}) async {
    final rows = await customSelect(
      '''
      SELECT t.*
      FROM trips t
      LEFT JOIN memory_entries m ON m.trip_id = t.id
      GROUP BY t.id, t.title, t.cover_photo_path, t.created_at
      ORDER BY COALESCE(MAX(m.entry_date_time), t.created_at) DESC,
               t.title COLLATE NOCASE ASC
      LIMIT ?
      ''',
      variables: [Variable.withInt(limit)],
      readsFrom: {trips, memoryEntries},
    ).get();
    return rows
        .map(
          (row) => Trip(
            id: row.read<String>('id'),
            title: row.read<String>('title'),
            coverPhotoPath: row.readNullable<String>('cover_photo_path'),
            createdAt: row.read<int>('created_at'),
          ),
        )
        .toList();
  }

  TripSummary _summaryFromRow(QueryRow row) {
    final explicitCover = row.readNullable<String>('trip_cover_photo_path');
    final fallbackCover = row.readNullable<String>('resolved_cover_photo_path');
    return TripSummary(
      id: row.read<String>('trip_id'),
      title: row.read<String>('trip_title'),
      coverPhotoPath: explicitCover ?? fallbackCover,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('trip_created_at'),
      ),
      startDate: _readEpochDate(row, 'start_date'),
      endDate: _readEpochDate(row, 'end_date'),
      memoryCount: row.read<int>('memory_count'),
      photoCount: row.read<int>('photo_count'),
      placeCount: row.read<int>('place_count'),
      lastMemoryAt: _readEpochDate(row, 'last_memory_at'),
    );
  }

  DateTime? _readEpochDate(QueryRow row, String column) {
    final value = row.readNullable<int>(column);
    if (value == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(value);
  }

  Future<void> _markTravelBookProjectsStaleForTrips(
    List<String> tripIds,
  ) async {
    final ids = tripIds.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    await customStatement(
      '''
      UPDATE travel_book_projects
      SET preview_state = 'stale',
          updated_at = ?
      WHERE source_trip_id IN ($placeholders)
      ''',
      [DateTime.now().millisecondsSinceEpoch, ...ids],
    );
  }
}
