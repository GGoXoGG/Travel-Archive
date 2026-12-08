import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/media/media_orphan_reclamation_service.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/media/media_trash_service.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MediaOrphanReclamationService', () {
    late Directory root;
    late AppDatabase database;
    late MediaReferenceStore references;
    late MediaOrphanReclamationService service;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('media_orphan_reclaim_');
      database = AppDatabase.forTesting(NativeDatabase.memory());
      references = MediaReferenceStore(database);
      service = MediaOrphanReclamationService(
        database: database,
        operations: Patch5OperationStore(database),
        references: references,
        trash: MediaTrashService(documentsDirectoryProvider: () async => root),
        documentsDirectoryProvider: () async => root,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1000),
      );
    });

    tearDown(() async {
      await database.close();
      if (await root.exists()) await root.delete(recursive: true);
    });

    test(
      'purges an active app-owned asset after its final owner disappears',
      () async {
        final original = File('${root.path}/photos/orphan.jpg');
        final thumbnail = File('${root.path}/thumbs/orphan.jpg');
        await original.parent.create(recursive: true);
        await thumbnail.parent.create(recursive: true);
        await original.writeAsString('original');
        await thumbnail.writeAsString('thumbnail');
        await references.registerMemoryPhoto(
          photoId: 'photo-owner',
          localPath: original.path,
          thumbnailPath: thumbnail.path,
        );
        final assetId = await references.ensureAsset(
          originalPath: original.path,
        );
        await references.unlink(
          assetId: assetId,
          ownerKind: MediaReferenceOwnerKind.memoryPhoto,
          ownerId: 'photo-owner',
        );

        final result = await service.reclaimUnownedAssets();

        expect(result, isA<OperationSuccess<int>>());
        expect((result as OperationSuccess<int>).value, 1);
        expect(await original.exists(), isFalse);
        expect(await thumbnail.exists(), isFalse);
        final state = await database
            .customSelect(
              'SELECT state FROM patch5_media_assets WHERE id = ?',
              variables: [drift.Variable.withString(assetId)],
            )
            .getSingle();
        expect(state.read<String>('state'), 'purged');
      },
    );

    test(
      'keeps a zero-reference asset while an unexpired Trash snapshot owns it',
      () async {
        final original = File('${root.path}/photos/restorable.jpg');
        await original.parent.create(recursive: true);
        await original.writeAsString('restorable');
        await references.ensureAsset(originalPath: original.path);
        await Patch5OperationStore(database).prepare(
          id: 'operation-1',
          kind: 'travel_book_page_remove',
          idempotencyKey: 'trash-page-1',
          payload: const <String, Object?>{'pageId': 'page-1'},
        );
        await database.customStatement(
          '''INSERT INTO patch5_trash_entries
             (id, operation_id, entity_kind, entity_id, snapshot_json,
              trashed_at, purge_after)
           VALUES (?, ?, ?, ?, ?, ?, ?)''',
          [
            'trash-1',
            'operation-1',
            'travel_book_page',
            'page-1',
            jsonEncode(<String, Object?>{
              'page': <String, Object?>{'localPath': original.path},
            }),
            500,
            2000,
          ],
        );

        final result = await service.reclaimUnownedAssets();

        expect(result, isA<OperationSuccess<int>>());
        expect((result as OperationSuccess<int>).value, 0);
        expect(await original.exists(), isTrue);
      },
    );

    test(
      'discovers and restores a move interrupted before journaling',
      () async {
        final first = File('${root.path}/photos/first.jpg');
        final second = File('${root.path}/photos/second.jpg');
        await first.parent.create(recursive: true);
        await first.writeAsString('first');
        await second.writeAsString('second');
        final trash = MediaTrashService(
          documentsDirectoryProvider: () async => root,
        );
        await trash.moveToTrash(
          operationId: 'partial-operation',
          paths: <String>[first.path],
        );

        final discovered = await trash.discoverInterruptedMove(
          operationId: 'partial-operation',
          paths: <String>[first.path, second.path],
        );
        expect(discovered, hasLength(1));
        await trash.restore(discovered, requireEveryFile: false);

        expect(await first.readAsString(), 'first');
        expect(await second.readAsString(), 'second');
      },
    );
  });
}
