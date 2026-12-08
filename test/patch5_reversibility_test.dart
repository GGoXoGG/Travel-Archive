import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/media/media_trash_service.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/operations/patch5_operation_recovery_service.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/features/memory/application/memory_reversibility_service.dart';
import 'package:travel_archive/features/trips/application/trip_reversibility_service.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Patch 5 reversible operations', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('memory_map_patch5_test_');
    });

    tearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });

    test('Trash moves only the application copy and restores it', () async {
      final source = File('${root.path}/photos/photo.jpg');
      await source.parent.create(recursive: true);
      await source.writeAsString('original-photo');
      final trash = MediaTrashService(
        documentsDirectoryProvider: () async => root,
      );

      final staged = await trash.moveToTrash(
        operationId: 'op-1',
        paths: [source.path],
      );

      expect(await source.exists(), isFalse);
      expect(staged, hasLength(1));
      expect(
        await File(staged.single.trashPath).readAsString(),
        'original-photo',
      );

      await trash.restore(staged);
      expect(await source.readAsString(), 'original-photo');
    });

    test(
      'startup recovery restores staged files before database commit',
      () async {
        final source = File('${root.path}/photos/photo.jpg');
        await source.parent.create(recursive: true);
        await source.writeAsString('original-photo');
        final trash = MediaTrashService(
          documentsDirectoryProvider: () async => root,
        );
        final staged = await trash.moveToTrash(
          operationId: 'op-2',
          paths: [source.path],
        );
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final store = Patch5OperationStore(db);
        await store.prepare(
          id: 'op-2',
          kind: 'memory_trash',
          idempotencyKey: 'memory:1',
          payload: {'files': staged.map((file) => file.toJson()).toList()},
        );
        await store.mark('op-2', Patch5OperationState.filesStaged);

        final report = await Patch5OperationRecoveryService(
          store: store,
          mediaTrash: trash,
        ).recoverInterruptedOperations();

        expect(report.rolledBack, 1);
        expect(await source.readAsString(), 'original-photo');
        expect((await store.loadRecoverable()), isEmpty);
      },
    );

    test('coordinator rejects a duplicate destructive tap', () async {
      final coordinator = OperationCoordinator();
      final entered = Completer<void>();
      final release = Completer<void>();
      final first = coordinator.run<String>(
        key: 'memory:1',
        operationId: 'first',
        action: () async {
          entered.complete();
          await release.future;
          return const OperationSuccess(value: 'done', operationId: 'first');
        },
      );
      await entered.future;
      final second = await coordinator.run<String>(
        key: 'memory:1',
        operationId: 'second',
        action: () async => const OperationSuccess(
          value: 'should-not-run',
          operationId: 'second',
        ),
      );

      expect(second, isA<OperationRejected<String>>());
      release.complete();
      expect(await first, isA<OperationSuccess<String>>());
    });

    test('coordinator rejects parent-child resource conflicts', () async {
      final coordinator = OperationCoordinator();
      final entered = Completer<void>();
      final release = Completer<void>();
      final import = coordinator.run<String>(
        key: 'backup-import',
        operationId: 'import',
        resources: const ['data-plane'],
        action: () async {
          entered.complete();
          await release.future;
          return const OperationSuccess(value: 'done', operationId: 'import');
        },
      );
      await entered.future;

      final mutation = await coordinator.run<String>(
        key: 'detach-photo',
        operationId: 'mutation',
        resources: const ['data-plane/memory:1/photo:2'],
        action: () async => const OperationSuccess(
          value: 'must-not-run',
          operationId: 'mutation',
        ),
      );

      expect(mutation, isA<OperationRejected<String>>());
      expect(coordinator.activeOperationCount, 1);
      release.complete();
      await import;
      expect(coordinator.isIdle, isTrue);
    });

    test(
      'exclusive barrier drains existing work and blocks new child mutations',
      () async {
        final coordinator = OperationCoordinator();
        final existingEntered = Completer<void>();
        final releaseExisting = Completer<void>();
        final exclusiveEntered = Completer<void>();
        final releaseExclusive = Completer<void>();

        final existing = coordinator.run<void>(
          key: 'memory-save',
          operationId: 'existing',
          resources: const ['data-plane/memory:1'],
          action: () async {
            existingEntered.complete();
            await releaseExisting.future;
            return const OperationSuccess<void>(
              value: null,
              operationId: 'existing',
            );
          },
        );
        await existingEntered.future;

        final exclusive = coordinator.runExclusive<void>(
          key: 'backup-import',
          operationId: 'exclusive',
          resources: const ['data-plane'],
          action: () async {
            exclusiveEntered.complete();
            await releaseExclusive.future;
            return const OperationSuccess<void>(
              value: null,
              operationId: 'exclusive',
            );
          },
        );
        await Future<void>.delayed(Duration.zero);
        expect(exclusiveEntered.isCompleted, isFalse);

        final blockedWhileDraining = await coordinator.run<void>(
          key: 'poi-delete',
          operationId: 'blocked-draining',
          resources: const ['data-plane/poi:9'],
          action: () async => const OperationSuccess<void>(
            value: null,
            operationId: 'blocked-draining',
          ),
        );
        expect(blockedWhileDraining, isA<OperationRejected<void>>());

        releaseExisting.complete();
        await exclusiveEntered.future;
        final blockedWhileExclusive = await coordinator.run<void>(
          key: 'trip-delete',
          operationId: 'blocked-exclusive',
          resources: const ['data-plane/trip:3'],
          action: () async => const OperationSuccess<void>(
            value: null,
            operationId: 'blocked-exclusive',
          ),
        );
        expect(blockedWhileExclusive, isA<OperationRejected<void>>());

        releaseExclusive.complete();
        expect(await existing, isA<OperationSuccess<void>>());
        expect(await exclusive, isA<OperationSuccess<void>>());
        expect(coordinator.isIdle, isTrue);
      },
    );

    test('coordinator releases leases after a synchronous throw', () async {
      final coordinator = OperationCoordinator();
      await expectLater(
        coordinator.run<String>(
          key: 'memory:1',
          operationId: 'throwing',
          resources: const ['data-plane/memory:1'],
          action: () => throw StateError('boom'),
        ),
        throwsStateError,
      );
      expect(coordinator.isIdle, isTrue);
      expect(coordinator.activeResources, isEmpty);
    });

    test('undo restores travel-book photo metrics with the photo', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _insertMemoryFixture(db);

      final photo = File('${root.path}/photos/photo.jpg');
      final thumbnail = File('${root.path}/thumbs/photo.jpg');
      await photo.parent.create(recursive: true);
      await thumbnail.parent.create(recursive: true);
      await photo.writeAsString('photo');
      await thumbnail.writeAsString('thumbnail');
      await db
          .into(db.photos)
          .insert(
            PhotosCompanion.insert(
              id: 'photo-1',
              memoryEntryId: 'memory-1',
              localPath: photo.path,
              thumbnailPath: Value(thumbnail.path),
              createdAt: 10,
            ),
          );
      await db
          .into(db.travelBookPhotoMetrics)
          .insert(
            TravelBookPhotoMetricsCompanion.insert(
              photoId: 'photo-1',
              width: 1600,
              height: 900,
              orientation: 'landscape',
              dominantColorHex: const Value('#123456'),
              updatedAt: 11,
            ),
          );

      final service = MemoryReversibilityService(
        database: db,
        operations: Patch5OperationStore(db),
        mediaTrash: MediaTrashService(
          documentsDirectoryProvider: () async => root,
        ),
        statusPropagation: StatusPropagationService(database: db),
      );

      final trashed = await service.moveMemoryToTrash('memory-1');
      expect(trashed, isA<OperationSuccess<TrashedMemory>>());
      final trashEntryId =
          (trashed as OperationSuccess<TrashedMemory>).value.trashEntryId;
      expect(
        await (db.select(
          db.travelBookPhotoMetrics,
        )..where((row) => row.photoId.equals('photo-1'))).get(),
        isEmpty,
      );

      final restored = await service.restoreMemory(trashEntryId);
      expect(restored, isA<OperationSuccess<String>>());
      final metric = await (db.select(
        db.travelBookPhotoMetrics,
      )..where((row) => row.photoId.equals('photo-1'))).getSingle();
      expect(metric.width, 1600);
      expect(metric.height, 900);
      expect(metric.orientation, 'landscape');
      expect(metric.dominantColorHex, '#123456');
      expect(await photo.readAsString(), 'photo');
      expect(await thumbnail.readAsString(), 'thumbnail');
    });

    test('trip undo preserves a newer memory assignment', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db
          .into(db.trips)
          .insert(
            TripsCompanion.insert(
              id: 'trip-a',
              title: 'Original',
              createdAt: 1,
            ),
          );
      await db
          .into(db.trips)
          .insert(
            TripsCompanion.insert(id: 'trip-b', title: 'New', createdAt: 2),
          );
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'memory-1',
              tripId: const Value('trip-a'),
              entryDateTime: 3,
            ),
          );
      await db.customStatement('''
        INSERT INTO travel_book_projects
          (id, source_trip_id, title, theme_id, locale_tag, created_at, updated_at)
        VALUES ('book-a', 'trip-a', 'Original book', 'classic', 'en', 4, 4)
        ''');
      await db.customStatement('''
        INSERT INTO travel_book_memory_selections
          (project_id, memory_id, sort_order, is_included)
        VALUES ('book-a', 'memory-1', 0, 1)
        ''');
      final service = TripReversibilityService(
        database: db,
        operations: Patch5OperationStore(db),
        mediaTrash: MediaTrashService(
          documentsDirectoryProvider: () async => root,
        ),
      );
      final removalObserved = db.tripDao
          .watchAllTrips()
          .firstWhere((trips) => trips.every((trip) => trip.id != 'trip-a'))
          .timeout(const Duration(seconds: 2));

      final trashed = await service.moveTripToTrash('trip-a');
      expect(trashed, isA<OperationSuccess<TrashedTrip>>());
      expect(await removalObserved, hasLength(1));
      await (db.update(db.memoryEntries)
            ..where((row) => row.id.equals('memory-1')))
          .write(const MemoryEntriesCompanion(tripId: Value('trip-b')));

      final restorationObserved = db.tripDao
          .watchAllTrips()
          .firstWhere((trips) => trips.any((trip) => trip.id == 'trip-a'))
          .timeout(const Duration(seconds: 2));
      final restored = await service.restoreTrip(
        (trashed as OperationSuccess<TrashedTrip>).value.trashEntryId,
      );
      expect(restored, isA<OperationSuccess<String>>());
      expect(await restorationObserved, hasLength(2));
      final memory = await (db.select(
        db.memoryEntries,
      )..where((row) => row.id.equals('memory-1'))).getSingle();
      expect(memory.tripId, 'trip-b');
      expect(
        await db.customSelect(
          '''SELECT memory_id FROM travel_book_memory_selections
                 WHERE project_id = 'book-a' ''',
        ).get(),
        hasLength(1),
      );
      final book = await db.customSelect(
        '''SELECT source_trip_id, source_state FROM travel_book_projects
           WHERE id = 'book-a' ''',
      ).getSingle();
      expect(book.readNullable<String>('source_trip_id'), 'trip-a');
      expect(book.read<String>('source_state'), 'linked');
    });

    test(
      'Trip cover change and Memory reassignment are independently undoable',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        await db
            .into(db.trips)
            .insert(
              TripsCompanion.insert(
                id: 'trip-cover',
                title: 'Cover',
                coverPhotoPath: Value('${root.path}/old.jpg'),
                createdAt: 1,
              ),
            );
        await db
            .into(db.trips)
            .insert(
              TripsCompanion.insert(
                id: 'trip-next',
                title: 'Next',
                createdAt: 2,
              ),
            );
        await db
            .into(db.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: 'memory-cover',
                tripId: const Value('trip-cover'),
                entryDateTime: 3,
              ),
            );
        final service = TripReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
          mediaReferences: MediaReferenceStore(db),
        );

        final publishedCover = db.tripDao
            .watchTripSummary('trip-cover')
            .where((trip) => trip?.coverPhotoPath == '${root.path}/new.jpg')
            .first
            .timeout(const Duration(seconds: 2));
        final changed = await service.setTripCover(
          tripId: 'trip-cover',
          coverPath: '${root.path}/new.jpg',
        );
        expect(changed, isA<OperationSuccess<TripCoverChange>>());
        expect((await publishedCover)?.coverPhotoPath, '${root.path}/new.jpg');
        final undoneCover = await service.undoTripCoverChange(
          (changed as OperationSuccess<TripCoverChange>).value,
        );
        expect(undoneCover, isA<OperationSuccess<TripCoverChange>>());
        expect(
          (await db.tripDao.getTrip('trip-cover'))?.coverPhotoPath,
          '${root.path}/old.jpg',
        );

        final moved = await service.setMemoryTrip(
          memoryId: 'memory-cover',
          tripId: 'trip-next',
        );
        expect(moved, isA<OperationSuccess<MemoryTripAssociation>>());
        final reverted = await service.undoMemoryTripAssociation(
          (moved as OperationSuccess<MemoryTripAssociation>).value,
        );
        expect(reverted, isA<OperationSuccess<MemoryTripAssociation>>());
        expect(
          (await db.memoryDao.getMemory('memory-cover')).tripId,
          'trip-cover',
        );
      },
    );

    test('Trip cover ownership is released only by permanent purge', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final cover = '${root.path}/photos/trip-cover.jpg';
      final references = MediaReferenceStore(db);
      await db
          .into(db.trips)
          .insert(
            TripsCompanion.insert(
              id: 'trip-purge',
              title: 'Purge',
              coverPhotoPath: Value(cover),
              createdAt: 1,
            ),
          );
      await references.registerTripCover(
        tripId: 'trip-purge',
        localPath: cover,
      );
      final service = TripReversibilityService(
        database: db,
        operations: Patch5OperationStore(db),
        mediaTrash: MediaTrashService(
          documentsDirectoryProvider: () async => root,
        ),
        mediaReferences: references,
      );

      final trashed = await service.moveTripToTrash('trip-purge');
      expect(trashed, isA<OperationSuccess<TrashedTrip>>());
      expect(
        await references.hasLiveReferencesOutsideMemory(
          path: cover,
          memoryId: 'not-a-memory',
        ),
        isTrue,
      );

      await service.purgeEntry(
        (trashed as OperationSuccess<TrashedTrip>).value.trashEntryId,
        allowBeforeExpiry: true,
      );

      expect(
        await references.hasLiveReferencesOutsideMemory(
          path: cover,
          memoryId: 'not-a-memory',
        ),
        isFalse,
      );
    });
  });
}

Future<void> _insertMemoryFixture(AppDatabase db) async {
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-1',
          poiId: const Value('poi-1'),
          travelPlaceId: const Value('place-1'),
          entryDateTime: 1,
        ),
      );
  await seedReferenceMemoryGeoLink(
    db,
    memoryId: 'memory-1',
    referencePoiStableId: 'poi-1',
    destinationStableId: 'place-1',
    countryIso2: 'TR',
    snapshotName: 'Museum',
    lat: 41,
    lon: 29,
    categoryKey: 'museum',
  );
}
