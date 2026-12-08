import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/tables.dart';

part 'memory_dao.g.dart';

@DriftAccessor(tables: [MemoryEntries, Photos])
class MemoryDao extends DatabaseAccessor<AppDatabase> with _$MemoryDaoMixin {
  MemoryDao(super.db);

  // --- Memory Entries ---
  Future<List<MemoryEntry>> getMemoriesByPoi(String poiId) =>
      getMemoriesByPoiIds(<String>[poiId]);

  Future<List<MemoryEntry>> getMemoriesByPoiIds(Iterable<String> poiIds) async {
    final ids = _normalizedPoiIds(poiIds);
    if (ids.isEmpty) return const <MemoryEntry>[];
    final placeholders = List.filled(ids.length, '?').join(',');
    final variables = ids.map(Variable.withString).toList(growable: false);
    final rows = await customSelect(
      '''SELECT m.*
         FROM memory_entries m
         WHERE m.id IN (
           SELECT memory_id
           FROM memory_geo_links INDEXED BY idx_memory_geo_reference
           WHERE reference_poi_stable_id IN ($placeholders)
           UNION
           SELECT memory_id
           FROM memory_geo_links INDEXED BY idx_memory_geo_user_poi
           WHERE user_poi_id IN ($placeholders)
         )
         ORDER BY m.entry_date_time DESC''',
      variables: <Variable<String>>[...variables, ...variables],
      readsFrom: {memoryEntries},
    ).get();
    return rows
        .map((row) => attachedDatabase.memoryEntries.map(row.data))
        .toList(growable: false);
  }

  Stream<List<MemoryEntry>> watchMemoriesByPoi(String poiId) =>
      watchMemoriesByPoiIds(<String>[poiId]);

  Stream<List<MemoryEntry>> watchMemoriesByPoiIds(Iterable<String> poiIds) {
    final ids = _normalizedPoiIds(poiIds);
    if (ids.isEmpty) {
      return Stream<List<MemoryEntry>>.value(const <MemoryEntry>[]);
    }
    final placeholders = List.filled(ids.length, '?').join(',');
    final variables = ids.map(Variable.withString).toList(growable: false);
    return customSelect(
      '''SELECT m.*
         FROM memory_entries m
         WHERE m.id IN (
           SELECT memory_id
           FROM memory_geo_links INDEXED BY idx_memory_geo_reference
           WHERE reference_poi_stable_id IN ($placeholders)
           UNION
           SELECT memory_id
           FROM memory_geo_links INDEXED BY idx_memory_geo_user_poi
           WHERE user_poi_id IN ($placeholders)
         )
         ORDER BY m.entry_date_time DESC''',
      variables: <Variable<String>>[...variables, ...variables],
      readsFrom: {memoryEntries},
    ).watch().map(
      (rows) => rows
          .map((row) => attachedDatabase.memoryEntries.map(row.data))
          .toList(growable: false),
    );
  }

  Future<MemoryEntry> getMemory(String id) =>
      (select(memoryEntries)..where((m) => m.id.equals(id))).getSingle();

  Future<List<MemoryEntry>> searchMemories(String query, {int limit = 20}) {
    final normalized = query.trim();
    final selectable = select(memoryEntries)
      ..orderBy([(m) => OrderingTerm.desc(m.entryDateTime)])
      ..limit(limit);
    if (normalized.isNotEmpty) {
      selectable.where(
        (m) => m.title.like('%$normalized%') | m.note.like('%$normalized%'),
      );
    }
    return selectable.get();
  }

  Future<void> insertMemory(MemoryEntriesCompanion entry) =>
      into(memoryEntries).insert(entry);

  Future<void> updateMemory(String id, MemoryEntriesCompanion entry) async {
    await transaction(() async {
      await (update(memoryEntries)..where((m) => m.id.equals(id))).write(entry);
      await _markTravelBookProjectsStaleForMemories([id]);
    });
  }

  Future<void> deleteMemory(String id) async {
    // Legacy/internal relational primitive. Presentation must use
    // MemoryReversibilityService. A database row alone cannot prove that a
    // reused physical asset has no remaining references, so this never
    // deletes files.
    await transaction(() async {
      await _cleanupTravelBookReferencesForMemories([id]);
      await (delete(memoryEntries)..where((m) => m.id.equals(id))).go();
    });
  }

  // --- Photos ---
  Future<List<Photo>> getPhotosByMemory(String memoryEntryId) =>
      (select(photos)
            ..where((p) => p.memoryEntryId.equals(memoryEntryId))
            // A memory's first photo is its cover everywhere in the app.
            ..orderBy([
              (p) => OrderingTerm.asc(p.createdAt),
              (p) => OrderingTerm.asc(p.id),
            ]))
          .get();

  /// Most recent memory-owned local photo for a POI marker.
  ///
  /// This never reads provider/Wikipedia media. The selected City marker is a
  /// personal-memory surface and therefore accepts only rows owned by the
  /// user's memory/photo tables.
  Future<String?> getFirstLocalPhotoPathByPoi(String poiId) async {
    final normalized = poiId.trim();
    if (normalized.isEmpty) return null;
    final row = await customSelect(
      '''SELECT COALESCE(NULLIF(TRIM(ph.thumbnail_path), ''), ph.local_path) AS path
         FROM memory_geo_links g
         JOIN memory_entries m ON m.id = g.memory_id
         JOIN photos ph ON ph.memory_entry_id = m.id
         WHERE g.reference_poi_stable_id = ? OR g.user_poi_id = ?
         ORDER BY m.entry_date_time DESC, ph.created_at ASC, ph.id ASC
         LIMIT 1''',
      variables: <Variable<String>>[
        Variable.withString(normalized),
        Variable.withString(normalized),
      ],
      readsFrom: {memoryEntries, photos},
    ).getSingleOrNull();
    final path = row?.readNullable<String>('path')?.trim();
    return path == null || path.isEmpty ? null : path;
  }

  Stream<List<Photo>> watchPhotosByMemory(String memoryEntryId) =>
      (select(photos)
            ..where((p) => p.memoryEntryId.equals(memoryEntryId))
            ..orderBy([
              (p) => OrderingTerm.asc(p.createdAt),
              (p) => OrderingTerm.asc(p.id),
            ]))
          .watch();

  Future<void> insertPhoto(PhotosCompanion photo) async {
    await transaction(() async {
      await into(photos).insert(photo);
      if (photo.memoryEntryId.present) {
        await _markTravelBookProjectsStaleForMemories([
          photo.memoryEntryId.value,
        ]);
      }
    });
  }

  Future<Photo> getPhoto(String id) =>
      (select(photos)..where((p) => p.id.equals(id))).getSingle();

  Future<String?> getMemoryIdByPhotoFingerprintToken(String token) async {
    final row =
        await (select(photos)
              ..where((p) => p.exifData.equals(token))
              ..limit(1))
            .getSingleOrNull();
    return row?.memoryEntryId;
  }

  Future<void> deletePhoto(String id) async {
    // Relationship-only legacy primitive. Presentation must use
    // MemoryPhotoReversibilityService for a user-facing remove + Undo flow.
    await transaction(() async {
      final rows = await customSelect(
        'SELECT memory_entry_id FROM photos WHERE id = ?',
        variables: [Variable.withString(id)],
        readsFrom: {photos},
      ).get();
      final memoryIds = rows
          .map((row) => row.read<String>('memory_entry_id'))
          .toSet()
          .toList(growable: false);

      await (delete(photos)..where((p) => p.id.equals(id))).go();
      await _markTravelBookProjectsStaleForMemories(memoryIds);
    });
  }

  List<String> _normalizedPoiIds(Iterable<String> ids) => ids
      .map((id) => id.trim())
      .where((id) => id.isNotEmpty)
      .toSet()
      .toList(growable: false);

  Future<Map<String, int>> getMemoryCountsByPoiIds(
    Iterable<String> poiIds,
  ) async {
    final ids = poiIds.where((id) => id.isNotEmpty).toSet().toList();
    if (ids.isEmpty) return const {};
    final placeholders = List.filled(ids.length, '?').join(',');
    final variables = ids.map(Variable.withString).toList(growable: false);
    final rows = await customSelect(
      '''SELECT subject_id, COUNT(*) AS cnt FROM (
           SELECT reference_poi_stable_id AS subject_id
           FROM memory_geo_links
           WHERE reference_poi_stable_id IN ($placeholders)
           UNION ALL
           SELECT user_poi_id AS subject_id
           FROM memory_geo_links
           WHERE user_poi_id IN ($placeholders)
         )
         WHERE subject_id IS NOT NULL
         GROUP BY subject_id''',
      variables: [...variables, ...variables],
      readsFrom: {memoryEntries},
    ).get();
    return {
      for (final row in rows)
        if (row.readNullable<String>('subject_id') case final String id)
          id: row.read<int>('cnt'),
    };
  }

  /// Get all photo paths for a memory (for file cleanup)
  Future<List<Map<String, String?>>> getPhotoPathsByMemory(
    String memoryEntryId,
  ) async {
    final result = await (select(
      photos,
    )..where((p) => p.memoryEntryId.equals(memoryEntryId))).get();
    return result
        .map(
          (p) => {'localPath': p.localPath, 'thumbnailPath': p.thumbnailPath},
        )
        .toList();
  }

  Future<void> _cleanupTravelBookReferencesForMemories(
    List<String> memoryIds,
  ) async {
    final ids = memoryIds.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return;

    final affectedProjectIds = await _travelBookProjectIdsForMemories(ids);
    final placeholders = List.filled(ids.length, '?').join(',');

    await customStatement(
      'DELETE FROM travel_book_pages WHERE memory_id IN ($placeholders)',
      ids,
    );
    await customStatement(
      'DELETE FROM travel_book_memory_selections WHERE memory_id IN ($placeholders)',
      ids,
    );
    await _markTravelBookProjectsStale(affectedProjectIds);
  }

  Future<void> _markTravelBookProjectsStaleForMemories(
    List<String> memoryIds,
  ) async {
    final ids = memoryIds.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return;
    await _markTravelBookProjectsStale(
      await _travelBookProjectIdsForMemories(ids),
    );
  }

  Future<List<String>> _travelBookProjectIdsForMemories(
    List<String> memoryIds,
  ) async {
    if (memoryIds.isEmpty) return const <String>[];
    final placeholders = List.filled(memoryIds.length, '?').join(',');
    final variables = memoryIds
        .map(Variable.withString)
        .toList(growable: false);
    final rows = await customSelect(
      '''
          SELECT DISTINCT project_id
          FROM travel_book_memory_selections
          WHERE memory_id IN ($placeholders)
          UNION
          SELECT DISTINCT project_id
          FROM travel_book_pages
          WHERE memory_id IN ($placeholders)
          ''',
      variables: [...variables, ...variables],
      readsFrom: {
        attachedDatabase.travelBookMemorySelections,
        attachedDatabase.travelBookPages,
      },
    ).get();
    return rows
        .map((row) => row.read<String>('project_id'))
        .toSet()
        .toList(growable: false);
  }

  Future<void> _markTravelBookProjectsStale(List<String> projectIds) async {
    final ids = projectIds.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    await customStatement(
      '''
      UPDATE travel_book_projects
      SET preview_state = 'stale',
          updated_at = ?
      WHERE id IN ($placeholders)
      ''',
      [DateTime.now().millisecondsSinceEpoch, ...ids],
    );
  }
}
