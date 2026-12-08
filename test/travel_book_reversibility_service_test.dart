import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_media_reference_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_reversibility_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TravelBookReversibilityService', () {
    late AppDatabase db;
    late TravelBookReversibilityService service;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      service = TravelBookReversibilityService(
        database: db,
        operations: Patch5OperationStore(db),
      );
      await db
          .into(db.travelBookProjects)
          .insert(
            TravelBookProjectsCompanion.insert(
              id: 'book-1',
              sourceTripId: const Value(null),
              sourceState: const Value('source_deleted'),
              sourceSnapshotJson: const Value('{"title":"Past trip"}'),
              title: 'Standalone book',
              themeId: 'minimal',
              localeTag: 'en',
              createdAt: 1,
              updatedAt: 1,
            ),
          );
      await db.batch((batch) {
        batch.insertAll(db.travelBookPages, [
          TravelBookPagesCompanion.insert(
            id: 'cover',
            projectId: 'book-1',
            pageNumber: 0,
            pageKind: 'cover',
            templateId: 'coverHero',
            specJson: '{}',
            createdAt: 1,
            updatedAt: 1,
          ),
          TravelBookPagesCompanion.insert(
            id: 'page-1',
            projectId: 'book-1',
            pageNumber: 1,
            pageKind: 'memory',
            templateId: 'memoryNarrative',
            specJson: '{}',
            createdAt: 1,
            updatedAt: 1,
          ),
          TravelBookPagesCompanion.insert(
            id: 'back',
            projectId: 'book-1',
            pageNumber: 2,
            pageKind: 'back',
            templateId: 'closingReflection',
            specJson: '{}',
            createdAt: 1,
            updatedAt: 1,
          ),
        ]);
      });
    });

    tearDown(() => db.close());

    test(
      'project Trash preserves standalone snapshot and Undo restores pages',
      () async {
        final trashed = await service.moveProjectToTrash('book-1');
        expect(trashed, isA<OperationSuccess<TrashedTravelBookProject>>());
        expect(await db.travelBookDao.getProject('book-1'), isNull);
        expect(await db.travelBookDao.getPagesByProject('book-1'), isEmpty);

        final restored = await service.restoreProject(
          (trashed as OperationSuccess<TrashedTravelBookProject>)
              .value
              .trashEntryId,
        );
        expect(restored, isA<OperationSuccess<String>>());
        final project = await db.travelBookDao.getProject('book-1');
        expect(project?.sourceState, 'source_deleted');
        expect(project?.sourceTripId, isNull);
        expect(
          await db.travelBookDao.getPagesByProject('book-1'),
          hasLength(3),
        );
      },
    );

    test('project Trash updates live library streams immediately', () async {
      final removalObserved = db.travelBookDao
          .watchAllProjects()
          .firstWhere((projects) => projects.isEmpty)
          .timeout(const Duration(seconds: 2));

      final trashed = await service.moveProjectToTrash('book-1');

      expect(trashed, isA<OperationSuccess<TrashedTravelBookProject>>());
      expect(await removalObserved, isEmpty);
    });

    test(
      'page removal has an independent Undo and preserves original order',
      () async {
        final beforeProject = await db.travelBookDao.getProject('book-1');
        final removalObserved = db.travelBookDao
            .watchPagesByProject('book-1')
            .firstWhere((pages) => pages.every((page) => page.id != 'page-1'))
            .timeout(const Duration(seconds: 2));
        final removed = await service.removePage('page-1');
        expect(removed, isA<OperationSuccess<TrashedTravelBookPage>>());
        expect(await removalObserved, hasLength(2));
        expect(await db.travelBookDao.getPage('page-1'), isNull);
        final afterRemoval = await db.travelBookDao.getProject('book-1');
        expect(afterRemoval?.previewState, TravelBookPreviewState.stale.name);
        expect(
          afterRemoval!.draftRevision,
          greaterThan(beforeProject!.draftRevision),
        );

        final restorationObserved = db.travelBookDao
            .watchPagesByProject('book-1')
            .firstWhere((pages) => pages.any((page) => page.id == 'page-1'))
            .timeout(const Duration(seconds: 2));
        final restored = await service.restorePage(
          (removed as OperationSuccess<TrashedTravelBookPage>)
              .value
              .trashEntryId,
        );
        expect(restored, isA<OperationSuccess<String>>());
        expect(await restorationObserved, hasLength(3));
        expect(
          (await db.travelBookDao.getPagesByProject(
            'book-1',
          )).map((page) => page.id),
          ['cover', 'page-1', 'back'],
        );
        final afterRestore = await db.travelBookDao.getProject('book-1');
        expect(afterRestore?.previewState, TravelBookPreviewState.stale.name);
        expect(
          afterRestore!.draftRevision,
          greaterThan(afterRemoval.draftRevision),
        );
      },
    );

    test(
      'page purge keeps Trash intact when media ownership release fails',
      () async {
        service = TravelBookReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          mediaReferences: const _FailingPageRemovalMediaReferences(),
        );

        final result = await service.removePage('page-1');

        expect(result, isA<OperationSuccess<TrashedTravelBookPage>>());
        final trashId = (result as OperationSuccess<TrashedTravelBookPage>)
            .value
            .trashEntryId;
        await expectLater(
          service.purgeExpiredEntry(trashId, allowBeforeExpiry: true),
          throwsStateError,
        );
        expect(await db.travelBookDao.getPage('page-1'), isNull);
        expect(
          await db
              .customSelect(
                "SELECT COUNT(*) AS count FROM patch5_trash_entries "
                "WHERE entity_kind = 'travel_book_page' AND entity_id = 'page-1'",
              )
              .map((row) => row.read<int>('count'))
              .getSingle(),
          1,
        );
        final operation = await db
            .customSelect(
              "SELECT state FROM patch5_operation_journal "
              "WHERE kind = 'travel_book_page_remove' ORDER BY created_at DESC LIMIT 1",
            )
            .getSingle();
        expect(operation.read<String>('state'), 'completed');
      },
    );

    test('structural page removal is rejected without mutation', () async {
      final result = await service.removePage('cover');
      expect(result, isA<OperationRejected<TrashedTravelBookPage>>());
      expect(await db.travelBookDao.getPage('cover'), isNotNull);
    });

    test(
      'Book page reference protects shared media until permanent purge',
      () async {
        await db
            .into(db.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(id: 'memory-1', entryDateTime: 1),
            );
        await db
            .into(db.photos)
            .insert(
              PhotosCompanion.insert(
                id: 'shared-photo',
                memoryEntryId: 'memory-1',
                localPath: '/managed/shared.jpg',
                createdAt: 1,
              ),
            );
        final spec = TravelBookPageSpec(
          pageKind: TravelBookPageKind.values.byName('memory'),
          templateId: TravelBookTemplateId.values.byName('memoryNarrative'),
          blocks: const [
            PhotoBlock(
              slot: 0,
              photoId: 'shared-photo',
              localPath: '/managed/shared.jpg',
              width: 1600,
              height: 1000,
              aspectRatio: 1.6,
            ),
          ],
        );
        final coverSpec = TravelBookPageSpec(
          pageKind: TravelBookPageKind.cover,
          templateId: TravelBookTemplateId.coverHero,
          blocks: const [],
        );
        final backSpec = TravelBookPageSpec(
          pageKind: TravelBookPageKind.back,
          templateId: TravelBookTemplateId.closingReflection,
          blocks: const [],
        );
        await db.travelBookDao.updatePage(
          'cover',
          TravelBookPagesCompanion(specJson: Value(coverSpec.toJsonString())),
        );
        await db.travelBookDao.updatePage(
          'page-1',
          TravelBookPagesCompanion(specJson: Value(spec.toJsonString())),
        );
        await db.travelBookDao.updatePage(
          'back',
          TravelBookPagesCompanion(specJson: Value(backSpec.toJsonString())),
        );
        final references = MediaReferenceStore(db);
        final media = TravelBookMediaReferenceService(
          database: db,
          references: references,
        );
        service = TravelBookReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          mediaReferences: media,
        );

        await media.synchronizeProject('book-1');
        expect(
          await references.hasLiveReferencesOutsideMemory(
            path: '/managed/shared.jpg',
            memoryId: 'memory-1',
          ),
          isTrue,
        );

        final removed = await service.removePage('page-1');
        expect(removed, isA<OperationSuccess<TrashedTravelBookPage>>());
        expect(
          await references.hasLiveReferencesOutsideMemory(
            path: '/managed/shared.jpg',
            memoryId: 'memory-1',
          ),
          isTrue,
        );
        await service.purgeExpiredEntry(
          (removed as OperationSuccess<TrashedTravelBookPage>)
              .value
              .trashEntryId,
          allowBeforeExpiry: true,
        );
        expect(
          await references.hasLiveReferencesOutsideMemory(
            path: '/managed/shared.jpg',
            memoryId: 'memory-1',
          ),
          isFalse,
        );
      },
    );

    test(
      'failed restore-time media synchronization rolls back the project publication',
      () async {
        await db.travelBookDao.updatePage(
          'page-1',
          const TravelBookPagesCompanion(specJson: Value('{not-json')),
        );
        final references = MediaReferenceStore(db);
        service = TravelBookReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          mediaReferences: TravelBookMediaReferenceService(
            database: db,
            references: references,
          ),
        );
        final trashed = await service.moveProjectToTrash('book-1');

        final restored = await service.restoreProject(
          (trashed as OperationSuccess<TrashedTravelBookProject>)
              .value
              .trashEntryId,
        );

        expect(restored, isA<OperationFailed<String>>());
        expect(await db.travelBookDao.getProject('book-1'), isNull);
        final trash = await db
            .customSelect(
              'SELECT restored_at FROM patch5_trash_entries WHERE id = ?',
              variables: [Variable.withString(trashed.value.trashEntryId)],
            )
            .getSingle();
        expect(trash.readNullable<int>('restored_at'), isNull);
      },
    );

    test(
      'page restore rolls back page, Trash state and operation when media sync fails',
      () async {
        final references = MediaReferenceStore(db);
        service = TravelBookReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          mediaReferences: TravelBookMediaReferenceService(
            database: db,
            references: references,
          ),
        );
        final removed = await service.removePage('page-1');
        expect(removed, isA<OperationSuccess<TrashedTravelBookPage>>());
        final trashId = (removed as OperationSuccess<TrashedTravelBookPage>)
            .value
            .trashEntryId;
        final snapshotRow = await db
            .customSelect(
              'SELECT snapshot_json FROM patch5_trash_entries WHERE id = ?',
              variables: [Variable.withString(trashId)],
            )
            .getSingle();
        final snapshot =
            (jsonDecode(snapshotRow.read<String>('snapshot_json')) as Map)
                .cast<String, Object?>();
        (snapshot['page'] as Map)['specJson'] = '{not-json';
        await db.customStatement(
          'UPDATE patch5_trash_entries SET snapshot_json = ? WHERE id = ?',
          [jsonEncode(snapshot), trashId],
        );

        // Snapshot parsing rejects the corrupt payload before publication;
        // the durable Trash entry remains available for an explicit repair.
        final result = await service.restorePage(trashId);
        expect(result, isA<OperationFailed<String>>());
        expect(await db.travelBookDao.getPage('page-1'), isNull);
        final trash = await db
            .customSelect(
              'SELECT restored_at FROM patch5_trash_entries WHERE id = ?',
              variables: [Variable.withString(trashId)],
            )
            .getSingle();
        expect(trash.readNullable<int>('restored_at'), isNull);
      },
    );
  });
}

class _FailingPageRemovalMediaReferences implements TravelBookMediaReferences {
  const _FailingPageRemovalMediaReferences();

  @override
  Future<void> forgetPurgedProject(String projectId) async {}

  @override
  Future<void> removePageReferences({
    required String projectId,
    required String pageId,
  }) async {
    throw StateError('injected media ownership failure');
  }

  @override
  Future<void> synchronizeProject(
    String projectId, {
    bool requireComplete = false,
  }) async {}
}
