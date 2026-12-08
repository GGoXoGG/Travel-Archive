import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/media/media_trash_service.dart';
import 'package:travel_archive/core/operations/patch5_operation_recovery_service.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/features/memory/application/memory_reversibility_service.dart';
import 'package:travel_archive/features/memory/application/memory_photo_reversibility_service.dart';
import 'package:travel_archive/features/poi/application/poi_relationship_operation_service.dart';
import 'package:travel_archive/features/trips/application/trip_reversibility_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_reversibility_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Patch 5 representative persisted operation flows', () {
    late Directory root;
    late AppDatabase db;
    late StatusPropagationService status;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('patch5_integration_');
      db = AppDatabase.forTesting(NativeDatabase.memory());
      status = StatusPropagationService(database: db);
    });

    tearDown(() async {
      await db.close();
      await root.delete(recursive: true);
    });

    test('Memory delete then Undo restores rows and staged media', () async {
      final file = File('${root.path}/photos/memory.jpg');
      await file.parent.create(recursive: true);
      await file.writeAsString('original');
      await _memory(db, 'memory-1');
      await _photo(db, 'photo-1', 'memory-1', file.path);
      final service = _memoryService(db, root, status);

      final deleted = await service.moveMemoryToTrash('memory-1');
      expect(deleted, isA<OperationSuccess<TrashedMemory>>());
      expect(await file.exists(), isFalse);
      final restored = await service.restoreMemory(
        (deleted as OperationSuccess<TrashedMemory>).value.trashEntryId,
      );
      expect(restored, isA<OperationSuccess<String>>());
      final restoredLink = await db.customSelect(
        '''SELECT destination_stable_id,reference_poi_stable_id
           FROM memory_geo_links WHERE memory_id='memory-1' ''',
      ).getSingle();
      expect(restoredLink.read<String>('destination_stable_id'), 'istanbul');
      expect(restoredLink.read<String>('reference_poi_stable_id'), 'poi-1');
      expect(await file.readAsString(), 'original');
    });

    test('Trip delete keeps Book standalone and Undo reconnects it', () async {
      await db
          .into(db.trips)
          .insert(
            TripsCompanion.insert(id: 'trip-1', title: 'Trip', createdAt: 1),
          );
      await _memory(db, 'memory-trip', tripId: 'trip-1');
      await db.customStatement('''
        INSERT INTO travel_book_projects
          (id, source_trip_id, title, theme_id, locale_tag, created_at, updated_at)
        VALUES ('book-1', 'trip-1', 'Book', 'minimal', 'en', 1, 1)
      ''');
      final service = TripReversibilityService(
        database: db,
        operations: Patch5OperationStore(db),
        mediaTrash: MediaTrashService(
          documentsDirectoryProvider: () async => root,
        ),
      );
      final deleted = await service.moveTripToTrash('trip-1');
      expect(deleted, isA<OperationSuccess<TrashedTrip>>());
      final standalone = await db.travelBookDao.getProject('book-1');
      expect(standalone?.sourceTripId, isNull);
      expect(standalone?.sourceState, 'source_deleted');
      expect((await db.memoryDao.getMemory('memory-trip')).tripId, isNull);

      await service.restoreTrip(
        (deleted as OperationSuccess<TrashedTrip>).value.trashEntryId,
      );
      expect(
        (await db.travelBookDao.getProject('book-1'))?.sourceTripId,
        'trip-1',
      );
    });

    test(
      'visited Undo and interrupted media recovery are deterministic',
      () async {
        final relationships = PoiRelationshipOperationService(
          database: db,
          propagation: status,
          operations: Patch5OperationStore(db),
        );
        final visited = await relationships.toggleStatus(
          poiId: 'poi-1',
          status: 'visited',
        );
        expect(visited, isA<OperationSuccess<PoiRelationshipChange>>());
        await relationships.undo(
          (visited as OperationSuccess<PoiRelationshipChange>).value.undoToken,
        );
        expect(await status.hasManualPoiVisit('poi-1'), isFalse);
        expect(
          await db.customSelect(
            '''SELECT 1 FROM geo_entity_user_relations
               WHERE subject_kind='reference_poi' AND subject_id='poi-1' ''',
          ).get(),
          isEmpty,
        );

        final original = File('${root.path}/photos/interrupted.jpg');
        await original.parent.create(recursive: true);
        await original.writeAsString('keep');
        final trash = MediaTrashService(
          documentsDirectoryProvider: () async => root,
        );
        final staged = await trash.moveToTrash(
          operationId: 'interrupted',
          paths: [original.path],
        );
        final store = Patch5OperationStore(db);
        await store.prepare(
          id: 'interrupted',
          kind: 'memory_trash',
          idempotencyKey: 'interrupted',
          payload: {'files': staged.map((file) => file.toJson()).toList()},
        );
        await store.mark('interrupted', Patch5OperationState.filesStaged);
        final report = await Patch5OperationRecoveryService(
          store: store,
          mediaTrash: trash,
        ).recoverInterruptedOperations();
        expect(report.rolledBack, 1);
        expect(await original.readAsString(), 'keep');
      },
    );

    test('detaching shared photo keeps the physical original', () async {
      final original = File('${root.path}/photos/shared.jpg');
      await original.parent.create(recursive: true);
      await original.writeAsString('shared');
      await _memory(db, 'memory-photo');
      await _memory(db, 'memory-photo-owner');
      await _photo(db, 'shared-photo', 'memory-photo', original.path);
      await _photo(
        db,
        'shared-photo-owner',
        'memory-photo-owner',
        original.path,
      );
      final result = await MemoryPhotoReversibilityService(
        database: db,
        operations: Patch5OperationStore(db),
        mediaTrash: MediaTrashService(
          documentsDirectoryProvider: () async => root,
        ),
        mediaReferences: MediaReferenceStore(db),
      ).detachPhoto('shared-photo');
      expect(result, isA<OperationSuccess<DetachedMemoryPhoto>>());
      expect(await original.readAsString(), 'shared');
      expect(await db.memoryDao.getPhotosByMemory('memory-photo'), isEmpty);
      expect(
        await db.memoryDao.getPhotosByMemory('memory-photo-owner'),
        hasLength(1),
      );
    });

    test('Travel Book Trash Undo restores an independent document', () async {
      await db.customStatement('''
        INSERT INTO travel_book_projects
          (id, source_trip_id, source_state, source_snapshot_json, title,
           theme_id, locale_tag, created_at, updated_at)
        VALUES ('book-trash', NULL, 'source_deleted', '{"sourceTitle":"Trip"}',
                'Standalone Book', 'minimal', 'en', 1, 1)
      ''');
      final books = TravelBookReversibilityService(
        database: db,
        operations: Patch5OperationStore(db),
      );
      final deleted = await books.moveProjectToTrash('book-trash');
      expect(deleted, isA<OperationSuccess<TrashedTravelBookProject>>());
      final restored = await books.restoreProject(
        (deleted as OperationSuccess<TrashedTravelBookProject>)
            .value
            .trashEntryId,
      );
      expect(restored, isA<OperationSuccess<String>>());
      expect(
        (await db.travelBookDao.getProject('book-trash'))?.sourceState,
        'source_deleted',
      );
    });

    test('duplicate destructive tap creates only one Memory Trash', () async {
      await _memory(db, 'memory-duplicate');
      final service = _memoryService(db, root, status);
      final results = await Future.wait([
        service.moveMemoryToTrash('memory-duplicate'),
        service.moveMemoryToTrash('memory-duplicate'),
      ]);
      expect(
        results.whereType<OperationSuccess<TrashedMemory>>(),
        hasLength(1),
      );
      expect(
        await db
            .customSelect(
              'SELECT 1 FROM memory_entries WHERE id = ?',
              variables: [Variable.withString('memory-duplicate')],
            )
            .getSingleOrNull(),
        isNull,
      );
    });
  });
}

MemoryReversibilityService _memoryService(
  AppDatabase db,
  Directory root,
  StatusPropagationService status,
) => MemoryReversibilityService(
  database: db,
  operations: Patch5OperationStore(db),
  mediaTrash: MediaTrashService(documentsDirectoryProvider: () async => root),
  mediaReferences: MediaReferenceStore(db),
  statusPropagation: status,
);

Future<void> _memory(AppDatabase db, String id, {String? tripId}) async {
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: id,
          tripId: Value(tripId),
          entryDateTime: 1,
        ),
      );
  await db.customStatement(
    '''INSERT INTO memory_geo_links(
         memory_id,reference_poi_stable_id,destination_stable_id,country_iso2,
         snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
       VALUES(?,?,?,?,?,?,?,?)''',
    [id, 'poi-1', 'istanbul', 'TR', 'Museum', 41.0, 29.0, 'museum'],
  );
}

Future<void> _photo(AppDatabase db, String id, String memoryId, String path) =>
    db
        .into(db.photos)
        .insert(
          PhotosCompanion.insert(
            id: id,
            memoryEntryId: memoryId,
            localPath: path,
            createdAt: 1,
          ),
        );
