import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/memory_dao.dart';
import '../../core/database/daos/trip_dao.dart';
import '../../core/services/status_propagation_service.dart';

class DatabaseGenerationNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final databaseGenerationProvider =
    NotifierProvider<DatabaseGenerationNotifier, int>(
      DatabaseGenerationNotifier.new,
    );

final databaseProvider = Provider<AppDatabase>((ref) {
  ref.watch(databaseGenerationProvider);
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final memoryDaoProvider = Provider<MemoryDao>((ref) {
  return ref.watch(databaseProvider).memoryDao;
});

final tripDaoProvider = Provider<TripDao>((ref) {
  return ref.watch(databaseProvider).tripDao;
});

final statusPropagationProvider = Provider<StatusPropagationService>((ref) {
  return StatusPropagationService(database: ref.watch(databaseProvider));
});

/// Reactive manual-visit evidence for status controls.
///
/// `patch5_visit_records` is maintained through raw SQL so it can participate
/// in the reversible operation journal independently of generated Drift tables. The
/// AppDatabase-owned geographic revision is published only after a durable
/// geo-relevant commit; the visit table remains the persisted source of truth.
final manualVisitIdsProvider = StreamProvider.autoDispose
    .family<Set<String>, Patch5VisitSubject>((ref, subject) async* {
      final database = ref.watch(databaseProvider);

      Future<Set<String>> load() async {
        final rows = await database
            .customSelect(
              '''
          SELECT subject_id
          FROM patch5_visit_records
          WHERE subject_kind = ?
            AND source = 'manual'
            AND deleted_at IS NULL
          ''',
              variables: [Variable.withString(subject.name)],
            )
            .get();
        return rows.map((row) => row.read<String>('subject_id')).toSet();
      }

      final scope = switch (subject) {
        Patch5VisitSubject.poi => UserGeographyChangeScope.poi,
        Patch5VisitSubject.place => UserGeographyChangeScope.destination,
        Patch5VisitSubject.country => UserGeographyChangeScope.country,
      };
      await for (final _ in database.watchUserGeographyRevision(
        scopes: scope,
      )) {
        yield await load();
      }
    });

final manualVisitActiveProvider = StreamProvider.autoDispose
    .family<bool, ({Patch5VisitSubject subject, String subjectId})>((
      ref,
      args,
    ) async* {
      final database = ref.watch(databaseProvider);

      Future<bool> load() async {
        final row = await database
            .customSelect(
              '''
          SELECT EXISTS(
            SELECT 1
            FROM patch5_visit_records
            WHERE subject_kind = ?
              AND subject_id = ?
              AND source = 'manual'
              AND deleted_at IS NULL
          ) AS is_active
          ''',
              variables: [
                Variable.withString(args.subject.name),
                Variable.withString(args.subjectId),
              ],
            )
            .getSingle();
        return row.read<int>('is_active') == 1;
      }

      final scope = switch (args.subject) {
        Patch5VisitSubject.poi => UserGeographyChangeScope.poi,
        Patch5VisitSubject.place => UserGeographyChangeScope.destination,
        Patch5VisitSubject.country => UserGeographyChangeScope.country,
      };
      await for (final _ in database.watchUserGeographyRevision(
        scopes: scope,
      )) {
        yield await load();
      }
    });

/// Detail controls subscribe to the DB revision; no competing widget state.
final poiRelationshipStateProvider = StreamProvider.autoDispose
    .family<PoiRelationshipState, String>((ref, poiId) async* {
      final database = ref.watch(databaseProvider);
      final propagation = ref.watch(statusPropagationProvider);
      await for (final _ in database.watchUserGeographyRevision(
        scopes:
            UserGeographyChangeScope.poi | UserGeographyChangeScope.customPoi,
      )) {
        yield await propagation.poiRelationships(poiId);
      }
    });
