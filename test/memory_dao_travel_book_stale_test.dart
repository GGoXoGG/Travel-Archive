import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/database/daos/memory_dao.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  group('MemoryDao Travel Book freshness', () {
    late AppDatabase db;
    late MemoryDao memoryDao;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      memoryDao = MemoryDao(db);

      final now = DateTime(2024, 1, 1).millisecondsSinceEpoch;
      await db
          .into(db.trips)
          .insert(
            TripsCompanion.insert(id: 'trip-1', title: 'Trip', createdAt: now),
          );
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'memory-1',
              poiId: const Value('poi-1'),
              tripId: const Value('trip-1'),
              title: const Value('First memory'),
              entryDateTime: now,
            ),
          );
      await seedReferenceMemoryGeoLink(
        db,
        memoryId: 'memory-1',
        referencePoiStableId: 'poi-1',
        destinationStableId: 'place-1',
        countryIso2: 'TR',
        snapshotName: 'Museum',
        lat: 41.0,
        lon: 29.0,
        categoryKey: 'museum',
      );
      await db
          .into(db.travelBookProjects)
          .insert(
            TravelBookProjectsCompanion.insert(
              id: 'book-1',
              sourceTripId: const Value('trip-1'),
              title: 'Book',
              themeId: 'classic',
              localeTag: 'en',
              previewState: Value(TravelBookPreviewState.ready.name),
              draftRevision: const Value(1),
              generatedRevision: const Value(1),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.travelBookMemorySelections)
          .insert(
            TravelBookMemorySelectionsCompanion.insert(
              projectId: 'book-1',
              memoryId: 'memory-1',
              sortOrder: 0,
            ),
          );
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'memory edits and photo mutations mark dependent projects stale',
      () async {
        await memoryDao.updateMemory(
          'memory-1',
          const MemoryEntriesCompanion(title: Value('Updated memory')),
        );
        expect(await _previewState(db), TravelBookPreviewState.stale.name);

        await _markReady(db);
        await memoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: 'photo-1',
            memoryEntryId: 'memory-1',
            localPath: '/photos/photo-1.jpg',
            createdAt: DateTime(2024, 1, 2).millisecondsSinceEpoch,
          ),
        );
        expect(await _previewState(db), TravelBookPreviewState.stale.name);

        await _markReady(db);
        await memoryDao.deletePhoto('photo-1');
        expect(await _previewState(db), TravelBookPreviewState.stale.name);
      },
    );

    test(
      'DAO deletion preserves physical media and marks its book stale',
      () async {
        final dir = await Directory.systemTemp.createTemp('memory_dao_delete_');
        addTearDown(() => dir.delete(recursive: true));
        final photoFile = File('${dir.path}/photo.jpg')..writeAsBytesSync([1]);
        final thumbFile = File('${dir.path}/thumb.jpg')..writeAsBytesSync([2]);
        await memoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: 'photo-delete',
            memoryEntryId: 'memory-1',
            localPath: photoFile.path,
            thumbnailPath: Value(thumbFile.path),
            createdAt: DateTime(2024, 1, 2).millisecondsSinceEpoch,
          ),
        );
        await _markReady(db);

        await memoryDao.deleteMemory('memory-1');

        expect(await photoFile.exists(), isTrue);
        expect(await thumbFile.exists(), isTrue);
        expect(
          await (db.select(
            db.memoryEntries,
          )..where((row) => row.id.equals('memory-1'))).getSingleOrNull(),
          isNull,
        );
        expect(await _previewState(db), TravelBookPreviewState.stale.name);
      },
    );

    test(
      'direct photo relationship deletion preserves both files and marks its book stale',
      () async {
        final dir = await Directory.systemTemp.createTemp('memory_dao_photo_');
        addTearDown(() => dir.delete(recursive: true));
        final photoFile = File('${dir.path}/photo.jpg')..writeAsBytesSync([1]);
        final thumbFile = File('${dir.path}/thumb.jpg')..writeAsBytesSync([2]);
        await memoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: 'photo-direct-delete',
            memoryEntryId: 'memory-1',
            localPath: photoFile.path,
            thumbnailPath: Value(thumbFile.path),
            createdAt: DateTime(2024, 1, 2).millisecondsSinceEpoch,
          ),
        );
        await _markReady(db);

        await memoryDao.deletePhoto('photo-direct-delete');

        expect(await photoFile.exists(), isTrue);
        expect(await thumbFile.exists(), isTrue);
        expect(
          await (db.select(db.photos)
                ..where((row) => row.id.equals('photo-direct-delete')))
              .getSingleOrNull(),
          isNull,
        );
        expect(await _previewState(db), TravelBookPreviewState.stale.name);
      },
    );

    test(
      'photo fingerprint uniqueness rejects concurrent duplicate rows',
      () async {
        const fingerprint = 'memory_map_photo_sha256:same-image';
        await memoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: 'photo-fingerprint-a',
            memoryEntryId: 'memory-1',
            localPath: '/photos/a.jpg',
            createdAt: DateTime(2024, 1, 2).millisecondsSinceEpoch,
            exifData: const Value(fingerprint),
          ),
        );

        await expectLater(
          memoryDao.insertPhoto(
            PhotosCompanion.insert(
              id: 'photo-fingerprint-b',
              memoryEntryId: 'memory-1',
              localPath: '/photos/b.jpg',
              createdAt: DateTime(2024, 1, 3).millisecondsSinceEpoch,
              exifData: const Value(fingerprint),
            ),
          ),
          throwsA(isA<Object>()),
        );
      },
    );

    test(
      'selected marker media resolves only the memory-owned photo path',
      () async {
        await memoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: 'photo-for-map-marker',
            memoryEntryId: 'memory-1',
            localPath: '/personal/original.jpg',
            thumbnailPath: const Value('/personal/thumbnail.jpg'),
            createdAt: DateTime(2024, 1, 2).millisecondsSinceEpoch,
          ),
        );

        expect(
          await memoryDao.getFirstLocalPhotoPathByPoi('poi-1'),
          '/personal/thumbnail.jpg',
        );
        expect(
          await memoryDao.getFirstLocalPhotoPathByPoi('unknown-poi'),
          isNull,
        );
      },
    );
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
