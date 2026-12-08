import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';

part 'travel_book_dao.g.dart';

@DriftAccessor(
  tables: [
    TravelBookProjects,
    TravelBookMemorySelections,
    TravelBookPages,
    TravelBookPhotoMetrics,
    MemoryEntries,
    Photos,
  ],
)
class TravelBookDao extends DatabaseAccessor<AppDatabase>
    with _$TravelBookDaoMixin {
  TravelBookDao(super.db);

  // ---------------------------------------------------------------------------
  // Projects
  // ---------------------------------------------------------------------------

  Future<void> insertProject(TravelBookProjectsCompanion project) =>
      into(travelBookProjects).insert(project);

  Future<void> updateProject(String id, TravelBookProjectsCompanion update) =>
      (this.update(
        travelBookProjects,
      )..where((t) => t.id.equals(id))).write(update);

  Future<TravelBookProject?> getProject(String id) => (select(
    travelBookProjects,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<TravelBookProject?> watchProject(String id) => (select(
    travelBookProjects,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<List<TravelBookProject>> getProjectsForTrip(String tripId) =>
      (select(travelBookProjects)
            ..where((t) => t.sourceTripId.equals(tripId))
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .get();

  Stream<List<TravelBookProject>> watchProjectsForTrip(String tripId) =>
      (select(travelBookProjects)
            ..where((t) => t.sourceTripId.equals(tripId))
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .watch();

  /// Books stay readable even when their originating Trip was removed, so the
  /// Home library is intentionally project-based rather than trip-based.
  Stream<List<TravelBookProject>> watchAllProjects() =>
      (select(travelBookProjects)..orderBy([
            (t) => OrderingTerm.desc(t.updatedAt),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
          .watch();

  Future<void> deleteProject(String id) =>
      (delete(travelBookProjects)..where((t) => t.id.equals(id))).go();

  /// Cleanup orphaned drafts older than [cutoff].
  Future<int> cleanupAbandonedDrafts(DateTime cutoff) {
    return (delete(travelBookProjects)..where(
          (t) =>
              t.status.equals('draft') &
              t.createdAt.isSmallerThanValue(cutoff.millisecondsSinceEpoch),
        ))
        .go();
  }

  // ---------------------------------------------------------------------------
  // Memory selections
  // ---------------------------------------------------------------------------

  Future<void> insertMemorySelections(
    List<TravelBookMemorySelectionsCompanion> selections,
  ) => batch((b) => b.insertAll(travelBookMemorySelections, selections));

  Future<List<TravelBookMemorySelection>> getMemorySelections(
    String projectId,
  ) =>
      (select(travelBookMemorySelections)
            ..where((t) => t.projectId.equals(projectId))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  Future<void> deleteMemorySelections(String projectId) => (delete(
    travelBookMemorySelections,
  )..where((t) => t.projectId.equals(projectId))).go();

  /// Replace all selections for a project.
  Future<void> replaceMemorySelections(
    String projectId,
    List<TravelBookMemorySelectionsCompanion> selections,
  ) async {
    await transaction(() async {
      await deleteMemorySelections(projectId);
      if (selections.isNotEmpty) {
        await insertMemorySelections(selections);
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Pages
  // ---------------------------------------------------------------------------

  Future<void> insertPages(List<TravelBookPagesCompanion> pages) =>
      batch((b) => b.insertAll(travelBookPages, pages));

  Future<List<TravelBookPage>> getPagesByProject(String projectId) =>
      (select(travelBookPages)
            ..where((t) => t.projectId.equals(projectId))
            ..orderBy([(t) => OrderingTerm.asc(t.pageNumber)]))
          .get();

  Future<TravelBookPage?> getPage(String id) => (select(
    travelBookPages,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<List<TravelBookPage>> watchPagesByProject(String projectId) =>
      (select(travelBookPages)
            ..where((t) => t.projectId.equals(projectId))
            ..orderBy([(t) => OrderingTerm.asc(t.pageNumber)]))
          .watch();

  Future<void> updatePage(String id, TravelBookPagesCompanion update) =>
      (this.update(
        travelBookPages,
      )..where((t) => t.id.equals(id))).write(update);

  Future<void> deletePage(String id) =>
      (delete(travelBookPages)..where((t) => t.id.equals(id))).go();

  Future<void> deletePagesByProject(String projectId) => (delete(
    travelBookPages,
  )..where((t) => t.projectId.equals(projectId))).go();

  /// Reorder pages by setting sequential page_number values.
  Future<void> reorderPages(List<String> pageIdsInOrder) async {
    await batch((b) {
      for (var i = 0; i < pageIdsInOrder.length; i++) {
        b.update(
          travelBookPages,
          TravelBookPagesCompanion(
            pageNumber: Value(i),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ),
          where: ($TravelBookPagesTable t) => t.id.equals(pageIdsInOrder[i]),
        );
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Photo metrics
  // ---------------------------------------------------------------------------

  Future<void> upsertPhotoMetrics(TravelBookPhotoMetricsCompanion metrics) =>
      into(travelBookPhotoMetrics).insertOnConflictUpdate(metrics);

  Future<void> upsertPhotoMetricsBatch(
    List<TravelBookPhotoMetricsCompanion> batch_,
  ) => batch((b) {
    for (final m in batch_) {
      b.insert(travelBookPhotoMetrics, m, onConflict: DoUpdate((_) => m));
    }
  });

  Future<TravelBookPhotoMetric?> getPhotoMetrics(String photoId) => (select(
    travelBookPhotoMetrics,
  )..where((t) => t.photoId.equals(photoId))).getSingleOrNull();

  Future<List<TravelBookPhotoMetric>> getPhotoMetricsBatch(
    List<String> photoIds,
  ) async {
    if (photoIds.isEmpty) return [];
    return (select(
      travelBookPhotoMetrics,
    )..where((t) => t.photoId.isIn(photoIds))).get();
  }
}
