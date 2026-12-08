import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/media/media_asset_purge_service.dart';
import 'package:travel_archive/core/media/media_trash_service.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/patch5_operation_recovery_service.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/core/services/memory_feed_service.dart';
import 'package:travel_archive/core/services/gallery_service.dart';
import 'package:travel_archive/core/services/stats_service.dart';
import 'package:travel_archive/features/memory/application/memory_photo_reversibility_service.dart';
import 'package:travel_archive/features/memory/application/memory_reversibility_service.dart';
import 'package:travel_archive/features/poi/application/poi_relationship_operation_service.dart';
import 'package:travel_archive/features/poi/application/poi_reversibility_service.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Patch 5 completed reversible vertical slices', () {
    late Directory root;
    late AppDatabase db;
    late StatusPropagationService status;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('memory_map_patch5_final_');
      db = AppDatabase.forTesting(NativeDatabase.memory());
      status = StatusPropagationService(database: db);
      await _seedPlaceAndPoi(db);
    });

    tearDown(() async {
      await db.close();
      if (await root.exists()) await root.delete(recursive: true);
    });

    test(
      'shared original remains in place when one memory enters Trash',
      () async {
        final shared = File('${root.path}/photos/shared.jpg');
        await shared.parent.create(recursive: true);
        await shared.writeAsString('shared-original');
        await _insertMemory(db, 'memory-a');
        await _insertMemory(db, 'memory-b');
        await _insertPhoto(db, 'photo-a', 'memory-a', shared.path);
        await _insertPhoto(db, 'photo-b', 'memory-b', shared.path);
        final removalObserved = MemoryFeedService(db)
            .watchMemoryFeed()
            .firstWhere(
              (memories) =>
                  memories.length == 1 && memories.single.id == 'memory-b',
            )
            .timeout(const Duration(seconds: 2));

        final result = await MemoryReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
          mediaReferences: MediaReferenceStore(db),
          statusPropagation: status,
        ).moveMemoryToTrash('memory-a');

        expect(result, isA<OperationSuccess<TrashedMemory>>());
        expect((await removalObserved).single.id, 'memory-b');
        expect(await shared.readAsString(), 'shared-original');
        expect(await db.memoryDao.getPhotosByMemory('memory-b'), hasLength(1));
      },
    );

    test(
      'photo detachment preserves physical media and Undo restores cover',
      () async {
        final original = File('${root.path}/photos/photo.jpg');
        final thumb = File('${root.path}/thumbs/photo.jpg');
        await original.parent.create(recursive: true);
        await thumb.parent.create(recursive: true);
        await original.writeAsString('original');
        await thumb.writeAsString('thumb');
        await _insertMemory(db, 'memory-a');
        await _insertPhoto(
          db,
          'photo-a',
          'memory-a',
          original.path,
          thumb.path,
        );
        await db.customStatement('''
        INSERT INTO travel_book_projects
          (id, source_trip_id, title, theme_id, locale_tag, created_at, updated_at,
           cover_photo_id)
        VALUES ('book-a', NULL, 'Standalone', 'classic', 'en', 1, 1, 'photo-a')
      ''');
        final service = MemoryPhotoReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
          mediaReferences: MediaReferenceStore(db),
        );
        final removalObserved = db.memoryDao
            .watchPhotosByMemory('memory-a')
            .firstWhere((photos) => photos.isEmpty)
            .timeout(const Duration(seconds: 2));

        final detached = await service.detachPhoto('photo-a');
        expect(detached, isA<OperationSuccess<DetachedMemoryPhoto>>());
        expect(await removalObserved, isEmpty);
        expect(await original.exists(), isFalse);
        expect(await thumb.exists(), isFalse);
        expect(await db.memoryDao.getPhotosByMemory('memory-a'), isEmpty);
        expect(
          (await db.travelBookDao.getProject('book-a'))?.coverPhotoId,
          isNull,
        );

        final restorationObserved = db.memoryDao
            .watchPhotosByMemory('memory-a')
            .firstWhere(
              (photos) => photos.any((photo) => photo.id == 'photo-a'),
            )
            .timeout(const Duration(seconds: 2));
        final restored = await service.restoreDetachedPhoto(
          (detached as OperationSuccess<DetachedMemoryPhoto>)
              .value
              .trashEntryId,
        );
        expect(restored, isA<OperationSuccess<String>>());
        expect((await restorationObserved).single.id, 'photo-a');
        expect(await original.readAsString(), 'original');
        expect(await thumb.readAsString(), 'thumb');
        expect(await db.memoryDao.getPhotosByMemory('memory-a'), hasLength(1));
        expect(
          (await db.travelBookDao.getProject('book-a'))?.coverPhotoId,
          'photo-a',
        );
      },
    );

    test(
      'expired Trash purge requires zero references and is idempotent',
      () async {
        final original = File('${root.path}/photos/purge.jpg');
        await original.parent.create(recursive: true);
        await original.writeAsString('original');
        final references = MediaReferenceStore(db);
        final assetId = await references.ensureAsset(
          originalPath: original.path,
        );
        await references.link(
          assetId: assetId,
          ownerKind: MediaReferenceOwnerKind.memoryPhoto,
          ownerId: 'photo-purge',
        );
        final trash = MediaTrashService(
          documentsDirectoryProvider: () async => root,
        );
        final files = await trash.moveToTrash(
          operationId: 'source-operation',
          paths: [original.path],
        );
        await references.unlink(
          assetId: assetId,
          ownerKind: MediaReferenceOwnerKind.memoryPhoto,
          ownerId: 'photo-purge',
        );
        await references.markTrashedByPath(original.path);
        await Patch5OperationStore(db).prepare(
          id: 'source-operation',
          kind: 'memory_trash',
          idempotencyKey: 'source-operation',
          payload: const {},
        );
        await db.customStatement(
          '''
        INSERT INTO patch5_trash_entries
          (id, operation_id, entity_kind, entity_id, snapshot_json,
           trashed_at, purge_after)
        VALUES (?, ?, 'memory', 'memory-purge', ?, 1, 1)
      ''',
          [
            'trash-purge',
            'source-operation',
            '{"files":[${files.map((file) => '{"originalPath":"${file.originalPath}","trashPath":"${file.trashPath}"}').join(',')}]}',
          ],
        );
        final purge = MediaAssetPurgeService(
          database: db,
          operations: Patch5OperationStore(db),
          references: references,
          trash: trash,
          clock: () => DateTime.fromMillisecondsSinceEpoch(2),
        );

        final result = await purge.purgeExpiredTrashEntry('trash-purge');
        expect(
          result,
          isA<OperationSuccess<int>>(),
          reason: result is OperationFailed<int> ? result.safeMessage : null,
        );
        expect(await File(files.single.trashPath).exists(), isFalse);
        final again = await purge.purgeExpiredTrashEntry('trash-purge');
        expect(again, isA<OperationRejected<int>>());
      },
    );

    test(
      'committed media purge remains successful when terminal journal write fails',
      () async {
        final original = File('${root.path}/photos/purge-late-journal.jpg');
        await original.parent.create(recursive: true);
        await original.writeAsString('original');
        final references = MediaReferenceStore(db);
        await references.ensureAsset(originalPath: original.path);
        await references.markTrashedByPath(original.path);
        final trash = MediaTrashService(
          documentsDirectoryProvider: () async => root,
        );
        final files = await trash.moveToTrash(
          operationId: 'late-journal-source',
          paths: [original.path],
        );
        await Patch5OperationStore(db).prepare(
          id: 'late-journal-source',
          kind: 'memory_trash',
          idempotencyKey: 'late-journal-source',
          payload: const {},
        );
        await db.customStatement(
          '''INSERT INTO patch5_trash_entries
               (id, operation_id, entity_kind, entity_id, snapshot_json,
                trashed_at, purge_after)
             VALUES (?, ?, 'memory', 'memory-late-journal', ?, 1, 1)''',
          [
            'late-journal-entry',
            'late-journal-source',
            jsonEncode({'files': files.map((file) => file.toJson()).toList()}),
          ],
        );
        final operations = _FailingPurgedOperationStore(db);

        final result = await MediaAssetPurgeService(
          database: db,
          operations: operations,
          references: references,
          trash: trash,
          clock: () => DateTime.fromMillisecondsSinceEpoch(2),
        ).purgeExpiredTrashEntry('late-journal-entry');

        expect(result, isA<OperationSuccess<int>>());
        expect(await File(files.single.trashPath).exists(), isFalse);
        expect(
          await db
              .customSelect(
                'SELECT id FROM patch5_trash_entries WHERE id = ?',
                variables: [Variable.withString('late-journal-entry')],
              )
              .getSingleOrNull(),
          isNull,
        );
        final journal = await db
            .customSelect(
              "SELECT state FROM patch5_operation_journal "
              "WHERE kind = 'media_purge' ORDER BY created_at DESC LIMIT 1",
            )
            .getSingle();
        expect(journal.read<String>('state'), 'databaseCommitted');
      },
    );

    test('media purge refuses a shared or uncertain asset', () async {
      final references = MediaReferenceStore(db);
      final sharedPath = '${root.path}/photos/shared-purge.jpg';
      final sharedId = await references.ensureAsset(originalPath: sharedPath);
      await references.markTrashedByPath(sharedPath);
      await references.link(
        assetId: sharedId,
        ownerKind: MediaReferenceOwnerKind.tripCover,
        ownerId: 'trip-shared',
      );
      final verification = await references.verifyPurgeCandidates([sharedPath]);
      expect(verification.isSafe, isFalse);
      expect(verification.referenced, [sharedPath]);
      final unknown = await references.verifyPurgeCandidates([
        '${root.path}/outside-catalogue.jpg',
      ]);
      expect(unknown.isSafe, isFalse);
      expect(unknown.uncertain, hasLength(1));
    });

    test('media purge accepts a tracked thumbnail derivative', () async {
      final original = File('${root.path}/photos/thumbnail-purge.jpg');
      final thumbnail = File('${root.path}/thumbs/thumbnail-purge.jpg');
      await original.parent.create(recursive: true);
      await thumbnail.parent.create(recursive: true);
      await original.writeAsString('original');
      await thumbnail.writeAsString('thumbnail');

      final references = MediaReferenceStore(db);
      await references.registerMemoryPhoto(
        photoId: 'photo-thumbnail-purge',
        localPath: original.path,
        thumbnailPath: thumbnail.path,
      );
      final assetId = await references.ensureAsset(originalPath: original.path);
      final trash = MediaTrashService(
        documentsDirectoryProvider: () async => root,
      );
      final files = await trash.moveToTrash(
        operationId: 'thumbnail-source-operation',
        paths: [original.path, thumbnail.path],
      );
      await references.unlink(
        assetId: assetId,
        ownerKind: MediaReferenceOwnerKind.memoryPhoto,
        ownerId: 'photo-thumbnail-purge',
      );
      await references.markTrashedByPath(original.path);
      await Patch5OperationStore(db).prepare(
        id: 'thumbnail-source-operation',
        kind: 'memory_trash',
        idempotencyKey: 'thumbnail-source-operation',
        payload: const {},
      );
      await db.customStatement(
        '''INSERT INTO patch5_trash_entries
             (id, operation_id, entity_kind, entity_id, snapshot_json,
              trashed_at, purge_after)
           VALUES (?, ?, 'memory', 'memory-thumbnail-purge', ?, 1, 1)''',
        [
          'thumbnail-trash-purge',
          'thumbnail-source-operation',
          jsonEncode({'files': files.map((file) => file.toJson()).toList()}),
        ],
      );

      final result = await MediaAssetPurgeService(
        database: db,
        operations: Patch5OperationStore(db),
        references: references,
        trash: trash,
        clock: () => DateTime.fromMillisecondsSinceEpoch(2),
      ).purgeExpiredTrashEntry('thumbnail-trash-purge');

      expect(
        result,
        isA<OperationSuccess<int>>(),
        reason: result is OperationFailed<int> ? result.safeMessage : null,
      );
      expect((result as OperationSuccess<int>).value, 1);
      expect(await File(files[0].trashPath).exists(), isFalse);
      expect(await File(files[1].trashPath).exists(), isFalse);
      expect(await references.arePurged([original.path]), isTrue);
    });

    test(
      'media purge keeps Trash intact when an unrecorded file is present',
      () async {
        final original = File('${root.path}/photos/verified-purge.jpg');
        await original.parent.create(recursive: true);
        await original.writeAsString('original');

        final references = MediaReferenceStore(db);
        await references.ensureAsset(originalPath: original.path);
        await references.markTrashedByPath(original.path);
        final trash = MediaTrashService(
          documentsDirectoryProvider: () async => root,
        );
        final files = await trash.moveToTrash(
          operationId: 'unrecorded-file-operation',
          paths: [original.path],
        );
        final unexpected = File(
          '${File(files.single.trashPath).parent.path}/unrecorded.bin',
        );
        await unexpected.writeAsString('unverified');

        await Patch5OperationStore(db).prepare(
          id: 'unrecorded-file-operation',
          kind: 'memory_trash',
          idempotencyKey: 'unrecorded-file-operation',
          payload: const {},
        );
        await db.customStatement(
          '''INSERT INTO patch5_trash_entries
             (id, operation_id, entity_kind, entity_id, snapshot_json,
              trashed_at, purge_after)
           VALUES (?, ?, 'memory', 'memory-unrecorded-file', ?, 1, 1)''',
          [
            'unrecorded-file-entry',
            'unrecorded-file-operation',
            jsonEncode({'files': files.map((file) => file.toJson()).toList()}),
          ],
        );

        final result = await MediaAssetPurgeService(
          database: db,
          operations: Patch5OperationStore(db),
          references: references,
          trash: trash,
          clock: () => DateTime.fromMillisecondsSinceEpoch(2),
        ).purgeExpiredTrashEntry('unrecorded-file-entry');

        expect(result, isA<OperationRejected<int>>());
        expect(await File(files.single.trashPath).exists(), isTrue);
        expect(await unexpected.exists(), isTrue);
        expect(await references.arePurged([original.path]), isFalse);
        expect(
          await db
              .customSelect(
                'SELECT id FROM patch5_trash_entries WHERE id = ?',
                variables: [Variable.withString('unrecorded-file-entry')],
              )
              .getSingleOrNull(),
          isNotNull,
        );
      },
    );

    test(
      'media purge blocks a newly shared asset and retains its Trash entry',
      () async {
        final original = File('${root.path}/photos/shared-after-trash.jpg');
        await original.parent.create(recursive: true);
        await original.writeAsString('original');

        final references = MediaReferenceStore(db);
        final assetId = await references.ensureAsset(
          originalPath: original.path,
        );
        await references.markTrashedByPath(original.path);
        await references.link(
          assetId: assetId,
          ownerKind: MediaReferenceOwnerKind.tripCover,
          ownerId: 'trip-linked-after-trash',
        );
        final trash = MediaTrashService(
          documentsDirectoryProvider: () async => root,
        );
        final files = await trash.moveToTrash(
          operationId: 'shared-after-trash-operation',
          paths: [original.path],
        );
        await Patch5OperationStore(db).prepare(
          id: 'shared-after-trash-operation',
          kind: 'memory_trash',
          idempotencyKey: 'shared-after-trash-operation',
          payload: const {},
        );
        await db.customStatement(
          '''INSERT INTO patch5_trash_entries
             (id, operation_id, entity_kind, entity_id, snapshot_json,
              trashed_at, purge_after)
           VALUES (?, ?, 'memory', 'memory-shared-after-trash', ?, 1, 1)''',
          [
            'shared-after-trash-entry',
            'shared-after-trash-operation',
            jsonEncode({'files': files.map((file) => file.toJson()).toList()}),
          ],
        );

        final result = await MediaAssetPurgeService(
          database: db,
          operations: Patch5OperationStore(db),
          references: references,
          trash: trash,
          clock: () => DateTime.fromMillisecondsSinceEpoch(2),
        ).purgeExpiredTrashEntry('shared-after-trash-entry');

        expect(result, isA<OperationRejected<int>>());
        expect(await File(files.single.trashPath).exists(), isTrue);
        expect(
          await db
              .customSelect(
                'SELECT id FROM patch5_trash_entries WHERE id = ?',
                variables: [Variable.withString('shared-after-trash-entry')],
              )
              .getSingleOrNull(),
          isNotNull,
        );
      },
    );

    test(
      'media purge reports recovery required when staged media is missing',
      () async {
        final original = '${root.path}/photos/missing-staged.jpg';
        final missingStaged =
            '${root.path}/.memory_map_trash/missing-staged-operation/0000_missing-staged.jpg';
        final references = MediaReferenceStore(db);
        await references.ensureAsset(originalPath: original);
        await references.markTrashedByPath(original);
        final trash = MediaTrashService(
          documentsDirectoryProvider: () async => root,
        );
        await Patch5OperationStore(db).prepare(
          id: 'missing-staged-operation',
          kind: 'memory_trash',
          idempotencyKey: 'missing-staged-operation',
          payload: const {},
        );
        await db.customStatement(
          '''INSERT INTO patch5_trash_entries
             (id, operation_id, entity_kind, entity_id, snapshot_json,
              trashed_at, purge_after)
           VALUES (?, ?, 'memory', 'memory-missing-staged', ?, 1, 1)''',
          [
            'missing-staged-entry',
            'missing-staged-operation',
            jsonEncode({
              'files': [
                {'originalPath': original, 'trashPath': missingStaged},
              ],
            }),
          ],
        );

        final result = await MediaAssetPurgeService(
          database: db,
          operations: Patch5OperationStore(db),
          references: references,
          trash: trash,
          clock: () => DateTime.fromMillisecondsSinceEpoch(2),
        ).purgeExpiredTrashEntry('missing-staged-entry');

        expect(result, isA<OperationFailed<int>>());
        expect(
          await db
              .customSelect(
                'SELECT id FROM patch5_trash_entries WHERE id = ?',
                variables: [Variable.withString('missing-staged-entry')],
              )
              .getSingleOrNull(),
          isNotNull,
        );
      },
    );

    test(
      'interrupted physical purge is finalized exactly once at recovery',
      () async {
        final original = File('${root.path}/photos/recover-purge.jpg');
        await original.parent.create(recursive: true);
        await original.writeAsString('original');
        final references = MediaReferenceStore(db);
        await references.ensureAsset(originalPath: original.path);
        await references.markTrashedByPath(original.path);
        final trash = MediaTrashService(
          documentsDirectoryProvider: () async => root,
        );
        final files = await trash.moveToTrash(
          operationId: 'purge-source',
          paths: [original.path],
        );
        final store = Patch5OperationStore(db);
        await store.prepare(
          id: 'purge-source',
          kind: 'memory_trash',
          idempotencyKey: 'purge-source',
          payload: const {},
        );
        await db.customStatement(
          '''
        INSERT INTO patch5_trash_entries
          (id, operation_id, entity_kind, entity_id, snapshot_json, trashed_at, purge_after)
        VALUES ('purge-entry', 'purge-source', 'memory', 'memory-recovery', ?, 1, 1)
      ''',
          [
            '{"files":[{"originalPath":"${files.single.originalPath}","trashPath":"${files.single.trashPath}"}]}',
          ],
        );
        await store.prepare(
          id: 'purge-op',
          kind: 'media_purge',
          idempotencyKey: 'purge-op',
          payload: {
            'trashEntryId': 'purge-entry',
            'paths': [original.path],
          },
        );
        await store.mark('purge-op', Patch5OperationState.filesStaged);
        await trash.purge('purge-source');

        final recovery = await Patch5OperationRecoveryService(
          store: store,
          mediaTrash: trash,
          mediaReferences: references,
          database: db,
        ).recoverInterruptedOperations();
        expect(recovery.completed, 1);
        expect(await references.arePurged([original.path]), isTrue);
        expect(
          await db
              .customSelect(
                'SELECT id FROM patch5_trash_entries WHERE id = ?',
                variables: [Variable.withString('purge-entry')],
              )
              .getSingleOrNull(),
          isNull,
        );
        expect(
          (await Patch5OperationRecoveryService(
            store: store,
            mediaTrash: trash,
            mediaReferences: references,
            database: db,
          ).recoverInterruptedOperations()).completed,
          0,
        );
      },
    );

    test(
      'malformed recovery record does not block a valid pending operation',
      () async {
        final store = Patch5OperationStore(db);
        await db.customStatement('''
        INSERT INTO patch5_operation_journal
          (id, kind, state, idempotency_key, payload_json, created_at, updated_at)
        VALUES ('malformed-op', 'memory_trash', 'prepared', 'malformed-op',
                '{not-json', 1, 1)
      ''');
        await store.prepare(
          id: 'valid-op',
          kind: 'memory_trash',
          idempotencyKey: 'valid-op',
          payload: const {},
        );

        final report = await Patch5OperationRecoveryService(
          store: store,
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
          database: db,
        ).recoverInterruptedOperations();

        expect(report.needsAttention, 1);
        expect(report.rolledBack, 1);
        final rows = await db.customSelect(
          '''SELECT id, state, error_code FROM patch5_operation_journal
           WHERE id IN ('malformed-op', 'valid-op') ORDER BY id''',
        ).get();
        expect(rows[0].read<String>('state'), 'recoveryRequired');
        expect(
          rows[0].read<String>('error_code'),
          'operation_recovery_payload_invalid',
        );
        expect(rows[1].read<String>('state'), 'rolledBack');

        final second = await Patch5OperationRecoveryService(
          store: store,
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
          database: db,
        ).recoverInterruptedOperations();
        expect(second.rolledBack, 0);
        expect(second.needsAttention, 1);
      },
    );

    test(
      'partial derivative metadata is disposable without touching original',
      () async {
        final references = MediaReferenceStore(db);
        final original = '${root.path}/photos/original.jpg';
        final assetId = await references.ensureAsset(originalPath: original);
        await db.customStatement(
          '''
        INSERT INTO patch5_media_derivatives
          (id, asset_id, derivative_kind, path, state, created_at, updated_at)
        VALUES ('partial-thumb', ?, 'thumbnail', ?, 'partial', 1, 1)
      ''',
          [assetId, '${root.path}/thumbs/original.jpg.partial'],
        );
        expect(await references.partialDerivativePaths(), hasLength(1));
        await references.forgetDerivative(
          '${root.path}/thumbs/original.jpg.partial',
        );
        expect(await references.partialDerivativePaths(), isEmpty);
        expect(
          await db
              .customSelect(
                'SELECT id FROM patch5_media_assets WHERE id = ?',
                variables: [Variable.withString(assetId)],
              )
              .getSingleOrNull(),
          isNotNull,
        );
      },
    );

    test(
      'user POI Trash undo restores POI and only null relationships',
      () async {
        await seedUserPoi(
          db,
          id: 'user-poi',
          destinationStableId: 'place-1',
          countryIso2: 'TR',
          name: 'My café',
          lat: 41.1,
          lon: 29.1,
          categoryKey: 'cafe',
        );
        await _insertMemory(db, 'memory-user', poiId: 'user-poi');
        final service = PoiReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          statusPropagation: status,
        );
        final removalObserved = db.memoryDao
            .watchMemoriesByPoi('user-poi')
            .firstWhere((memories) => memories.isEmpty)
            .timeout(const Duration(seconds: 2));

        final trashed = await service.moveUserPoiToTrash('user-poi');
        expect(trashed, isA<OperationSuccess<TrashedUserPoi>>());
        expect(await removalObserved, isEmpty);
        final detached = await db.memoryDao.getMemory('memory-user');
        expect(detached.poiId, isNull);
        expect(detached.travelPlaceId, 'place-1');

        final restorationObserved = db.memoryDao
            .watchMemoriesByPoi('user-poi')
            .firstWhere(
              (memories) =>
                  memories.any((memory) => memory.id == 'memory-user'),
            )
            .timeout(const Duration(seconds: 2));
        final restored = await service.restoreUserPoi(
          (trashed as OperationSuccess<TrashedUserPoi>).value.trashEntryId,
        );
        expect(restored, isA<OperationSuccess<String>>());
        expect((await restorationObserved).single.id, 'memory-user');
        expect((await db.memoryDao.getMemory('memory-user')).poiId, 'user-poi');
      },
    );

    test('provider POI deletion is rejected without mutation', () async {
      final service = PoiReversibilityService(
        database: db,
        operations: Patch5OperationStore(db),
        statusPropagation: status,
      );
      final result = await service.moveUserPoiToTrash('poi-1');
      expect(result, isA<OperationRejected<TrashedUserPoi>>());
      final userPoi = await db
          .customSelect(
            'SELECT id FROM user_pois WHERE id=?',
            variables: [Variable.withString('poi-1')],
          )
          .getSingleOrNull();
      expect(userPoi, isNull);
    });

    test(
      'POI unlink keeps city relationship and Undo only restores the POI',
      () async {
        await _insertMemory(db, 'memory-unlink');
        final service = MemoryReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
          mediaReferences: MediaReferenceStore(db),
          statusPropagation: status,
        );
        final unlinked = await service.unlinkPoi('memory-unlink');
        expect(unlinked, isA<OperationSuccess<MemoryPoiAssociation>>());
        final detached = await db.memoryDao.getMemory('memory-unlink');
        expect(detached.poiId, isNull);
        expect(detached.travelPlaceId, 'place-1');

        final restored = await service.restorePoi(
          (unlinked as OperationSuccess<MemoryPoiAssociation>).value,
        );
        expect(restored, isA<OperationSuccess<String>>());
        final linked = await db.memoryDao.getMemory('memory-unlink');
        expect(linked.poiId, 'poi-1');
        expect(linked.travelPlaceId, 'place-1');
      },
    );

    test(
      'city feed, gallery and statistics survive a POI-only unlink',
      () async {
        await _insertMemory(db, 'memory-city');
        await _insertPhoto(
          db,
          'photo-city',
          'memory-city',
          '${root.path}/photos/city.jpg',
        );
        final service = MemoryReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
          mediaReferences: MediaReferenceStore(db),
          statusPropagation: status,
        );
        final unlinked = await service.unlinkPoi('memory-city');
        expect(unlinked, isA<OperationSuccess<MemoryPoiAssociation>>());

        final feed = await MemoryFeedService(
          db,
        ).getMemoryFeed(travelPlaceId: 'place-1');
        expect(feed.map((item) => item.id), contains('memory-city'));

        final gallery = await GalleryService(
          db,
        ).getPhotos(filter: const GalleryFilterState(placeId: 'place-1'));
        expect(
          gallery.photos.map((item) => item.memoryId),
          contains('memory-city'),
        );

        final stats = await TravelStatsService(db).loadDashboardData();
        expect(stats.totalDestinations, 1);
        expect(
          stats.topDestinations.map((item) => item.id),
          contains('place-1'),
        );
      },
    );

    test('visited toggle Undo restores the prior user relationship', () async {
      final service = PoiRelationshipOperationService(
        database: db,
        propagation: status,
        operations: Patch5OperationStore(db),
      );
      final changed = await service.toggleStatus(
        poiId: 'poi-1',
        status: 'visited',
      );
      expect(changed, isA<OperationSuccess<PoiRelationshipChange>>());
      expect(
        await status.getVisits(
          subjectKind: Patch5VisitSubject.poi,
          subjectId: 'poi-1',
        ),
        hasLength(1),
      );

      final undone = await service.undo(
        (changed as OperationSuccess<PoiRelationshipChange>).value.undoToken,
      );
      expect(undone, isA<OperationSuccess<String>>());
      expect(
        await status.getVisits(
          subjectKind: Patch5VisitSubject.poi,
          subjectId: 'poi-1',
        ),
        isEmpty,
      );
    });

    test(
      'visit date edit and visit removal both restore their exact evidence',
      () async {
        final service = PoiRelationshipOperationService(
          database: db,
          propagation: status,
          operations: Patch5OperationStore(db),
        );
        final visited = await service.toggleStatus(
          poiId: 'poi-1',
          status: 'visited',
        );
        expect(visited, isA<OperationSuccess<PoiRelationshipChange>>());
        final firstVisit = (await status.getVisits(
          subjectKind: Patch5VisitSubject.poi,
          subjectId: 'poi-1',
        )).single;
        final correctedDate = DateTime.utc(2024, 5, 1);
        final edited = await service.updateVisitDate(
          visitId: firstVisit.id,
          visitedAt: correctedDate,
        );
        expect(edited, isA<OperationSuccess<PoiRelationshipChange>>());
        expect(
          (await status.getVisits(
            subjectKind: Patch5VisitSubject.poi,
            subjectId: 'poi-1',
          )).single.visitedAt.millisecondsSinceEpoch,
          correctedDate.millisecondsSinceEpoch,
        );
        await service.undo(
          (edited as OperationSuccess<PoiRelationshipChange>).value.undoToken,
        );
        expect(
          (await status.getVisits(
            subjectKind: Patch5VisitSubject.poi,
            subjectId: 'poi-1',
          )).single.visitedAt.millisecondsSinceEpoch,
          firstVisit.visitedAt.millisecondsSinceEpoch,
        );

        final removed = await service.removeVisit(firstVisit.id);
        expect(removed, isA<OperationSuccess<PoiRelationshipChange>>());
        expect(
          await status.getVisits(
            subjectKind: Patch5VisitSubject.poi,
            subjectId: 'poi-1',
          ),
          isEmpty,
        );
        await service.undo(
          (removed as OperationSuccess<PoiRelationshipChange>).value.undoToken,
        );
        expect(
          await status.getVisits(
            subjectKind: Patch5VisitSubject.poi,
            subjectId: 'poi-1',
          ),
          hasLength(1),
        );
      },
    );
  });
}

Future<void> _seedPlaceAndPoi(AppDatabase db) async {}

Future<void> _insertMemory(
  AppDatabase db,
  String id, {
  String? poiId = 'poi-1',
}) async {
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: id,
          poiId: Value(poiId),
          travelPlaceId: const Value('place-1'),
          entryDateTime: 1,
        ),
      );
  if (poiId == 'user-poi') {
    await seedUserPoiMemoryGeoLink(
      db,
      memoryId: id,
      userPoiId: 'user-poi',
      destinationStableId: 'place-1',
      countryIso2: 'TR',
      snapshotName: 'My café',
      lat: 41.1,
      lon: 29.1,
      categoryKey: 'cafe',
    );
  } else {
    await seedReferenceMemoryGeoLink(
      db,
      memoryId: id,
      referencePoiStableId: poiId,
      destinationStableId: 'place-1',
      countryIso2: 'TR',
      snapshotName: poiId == null ? 'Istanbul' : 'Museum',
      lat: 41,
      lon: 29,
      categoryKey: poiId == null ? null : 'museum',
    );
  }
}

Future<void> _insertPhoto(
  AppDatabase db,
  String id,
  String memoryId,
  String localPath, [
  String? thumbnailPath,
]) {
  return db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: id,
          memoryEntryId: memoryId,
          localPath: localPath,
          thumbnailPath: Value(thumbnailPath),
          createdAt: 1,
        ),
      );
}

class _FailingPurgedOperationStore extends Patch5OperationStore {
  _FailingPurgedOperationStore(super.database);

  @override
  Future<void> mark(
    String id,
    Patch5OperationState state, {
    String? errorCode,
  }) {
    if (state == Patch5OperationState.purged) {
      throw StateError('injected terminal journal failure');
    }
    return super.mark(id, state, errorCode: errorCode);
  }
}
