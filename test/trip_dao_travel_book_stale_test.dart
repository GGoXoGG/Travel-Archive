import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_source_spec.dart';

void main() {
  group('TripDao Travel Book freshness', () {
    late AppDatabase db;
    late TripDao tripDao;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      tripDao = TripDao(db);
      final now = DateTime(2024, 1, 1).millisecondsSinceEpoch;

      await db
          .into(db.trips)
          .insert(
            TripsCompanion.insert(id: 'trip-1', title: 'Trip', createdAt: now),
          );
      await db
          .into(db.travelBookProjects)
          .insert(
            TravelBookProjectsCompanion.insert(
              id: 'book-1',
              sourceTripId: const Value('trip-1'),
              title: 'Book',
              themeId: TravelBookThemeId.minimal.name,
              localeTag: 'en',
              sourceState: const Value('linked'),
              sourceSnapshotJson: Value(
                const TravelBookSourceSpec.trip(
                  tripId: 'trip-1',
                  title: 'Trip',
                ).toJsonString(),
              ),
              previewState: Value(TravelBookPreviewState.ready.name),
              draftRevision: const Value(1),
              generatedRevision: const Value(1),
              createdAt: now,
              updatedAt: now,
            ),
          );
    });

    tearDown(() async {
      await db.close();
    });

    test('trip deletion preserves the durable source snapshot', () async {
      final before = await (db.select(
        db.travelBookProjects,
      )..where((row) => row.id.equals('book-1'))).getSingle();

      await tripDao.deleteTrip('trip-1');

      final after = await (db.select(
        db.travelBookProjects,
      )..where((row) => row.id.equals('book-1'))).getSingle();
      expect(await tripDao.getTrip('trip-1'), isNull);
      expect(after.sourceState, 'source_deleted');
      expect(after.sourceSnapshotJson, before.sourceSnapshotJson);
      final spec = TravelBookSourceSpec.fromJsonString(
        after.sourceSnapshotJson!,
      );
      expect(spec.kind, TravelBookSourceKind.trip);
      expect(spec.tripId, 'trip-1');
      expect(spec.title, 'Trip');
    });

    test('trip title and cover changes mark source projects stale', () async {
      await tripDao.updateTrip(
        'trip-1',
        const TripsCompanion(title: Value('Renamed trip')),
      );
      expect(await _previewState(db), TravelBookPreviewState.stale.name);

      await _markReady(db);
      await tripDao.updateTrip(
        'trip-1',
        const TripsCompanion(coverPhotoPath: Value('/covers/new.jpg')),
      );
      expect(await _previewState(db), TravelBookPreviewState.stale.name);
    });
  });
}

Future<String?> _previewState(AppDatabase db) async {
  final project = await (db.select(
    db.travelBookProjects,
  )..where((row) => row.id.equals('book-1'))).getSingleOrNull();
  return project?.previewState;
}

Future<void> _markReady(AppDatabase db) async {
  await (db.update(
    db.travelBookProjects,
  )..where((row) => row.id.equals('book-1'))).write(
    TravelBookProjectsCompanion(
      previewState: Value(TravelBookPreviewState.ready.name),
    ),
  );
}
