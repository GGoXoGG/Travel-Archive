import 'dart:convert';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/media/media_asset_purge_service.dart';
import 'package:travel_archive/core/media/media_trash_service.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/patch5_operation_recovery_service.dart';

class InterruptedUnlink extends MediaTrashService {
  InterruptedUnlink(Directory root)
    : super(documentsDirectoryProvider: () async => root);
  @override
  Future<void> purge(String operationId) async {
    // An OS error after a subset of unlink calls leaves the rest recoverable.
    final files = await super.discoverInterruptedMove(
      operationId: operationId,
      paths: originals,
    );
    if (files.isNotEmpty) await File(files.first.trashPath).delete();
    throw const FileSystemException('interrupted unlink');
  }

  List<String> originals = [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late AppDatabase db;
  late MediaReferenceStore references;
  late MediaTrashService trash;
  late Patch5OperationStore store;
  late List<MediaTrashFile> files;
  late List<String> paths;
  late List<String> assetIds;
  Future<void> seed({
    bool newPayload = true,
    Patch5OperationState state = Patch5OperationState.prepared,
  }) async {
    paths = [];
    assetIds = [];
    for (var i = 0; i < 3; i++) {
      final file = File('${root.path}/photos/$i.jpg');
      await file.parent.create(recursive: true);
      await file.writeAsString('photo-$i');
      paths.add(file.path);
      assetIds.add(await references.ensureAsset(originalPath: file.path));
      await references.markTrashedByPath(file.path);
    }
    files = await trash.moveToTrash(operationId: 'source', paths: paths);
    await store.prepare(
      id: 'source',
      kind: 'memory_trash',
      idempotencyKey: 'source',
      payload: const {},
    );
    await store.mark('source', Patch5OperationState.completed);
    await db.customStatement(
      '''INSERT INTO patch5_trash_entries
      (id,operation_id,entity_kind,entity_id,snapshot_json,trashed_at,purge_after)
      VALUES('entry','source','memory','deleted-memory',?,1,1)''',
      [
        jsonEncode({
          'files': [for (final file in files) file.toJson()],
        }),
      ],
    );
    await store.prepare(
      id: 'purge',
      kind: 'media_purge',
      idempotencyKey: 'purge',
      payload: {
        'trashEntryId': 'entry',
        'paths': paths,
        if (newPayload) 'sourceOperationId': 'source',
        if (newPayload) 'files': [for (final file in files) file.toJson()],
      },
    );
    await store.mark('purge', state);
  }

  Future<Patch5RecoveryReport> recover({MediaTrashService? disk}) =>
      Patch5OperationRecoveryService(
        store: Patch5OperationStore(db),
        mediaTrash: disk ?? trash,
        mediaReferences: MediaReferenceStore(db),
        database: db,
      ).recoverInterruptedOperations();
  setUp(() async {
    root = await Directory.systemTemp.createTemp('purge-recovery-');
    db = AppDatabase.forTesting(
      NativeDatabase(File('${root.path}/user.sqlite')),
    );
    references = MediaReferenceStore(db);
    trash = MediaTrashService(documentsDirectoryProvider: () async => root);
    store = Patch5OperationStore(db);
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });
  for (final removed in [0, 1, 2, 3]) {
    for (final legacy in [false, true]) {
      test(
        'restart after $removed unlinks, legacy=$legacy, removes only intended files exactly once',
        () async {
          await seed(newPayload: !legacy);
          for (final file in files.take(removed)) {
            await File(file.trashPath).delete();
          }
          final report = await recover();
          expect(report.completed, 1);
          expect(report.needsAttention, 0);
          for (final file in files) {
            expect(await File(file.trashPath).exists(), isFalse);
            expect(await File(file.originalPath).exists(), isFalse);
          }
          expect(await references.arePurged(paths), isTrue);
          expect(
            await db.customSelect('SELECT id FROM patch5_trash_entries').get(),
            isEmpty,
          );
          expect((await recover()).completed, 0);
          expect(await db.select(db.memoryEntries).get(), isEmpty);
        },
      );
    }
  }
  test(
    'after all unlinks and snapshot commit, terminal checkpoint retry retains no files',
    () async {
      await seed();
      await trash.purge('source');
      await references.markPurged(paths);
      await db.customStatement(
        "DELETE FROM patch5_trash_entries WHERE id='entry'",
      );
      await store.mark('purge', Patch5OperationState.databaseCommitted);
      expect((await recover()).completed, 1);
      expect((await recover()).completed, 0);
    },
  );
  test(
    'unlink fails mid-recovery, leaves snapshot and safe retry completes',
    () async {
      await seed();
      final disk = InterruptedUnlink(root)..originals = paths;
      expect((await recover(disk: disk)).needsAttention, 1);
      expect(
        await db
            .customSelect(
              "SELECT id FROM patch5_trash_entries WHERE id='entry'",
            )
            .get(),
        hasLength(1),
      );
      expect((await recover()).completed, 1);
      for (final file in files) {
        expect(await File(file.trashPath).exists(), isFalse);
      }
    },
  );
  test(
    'new live reference blocks recovery without deleting any staged file',
    () async {
      await seed();
      await references.link(
        assetId: assetIds.first,
        ownerKind: MediaReferenceOwnerKind.tripCover,
        ownerId: 'new-cover',
      );
      expect((await recover()).needsAttention, 1);
      expect(
        (await db
                .customSelect(
                  "SELECT error_code FROM patch5_operation_journal WHERE id='purge'",
                )
                .getSingle())
            .read<String>('error_code'),
        'media_purge_references_changed',
      );
      for (final file in files) {
        expect(await File(file.trashPath).exists(), isTrue);
      }
      expect(
        await db.customSelect('SELECT id FROM patch5_trash_entries').get(),
        hasLength(1),
      );
    },
  );
  test(
    'unrecorded file or symlink blocks recovery instead of recursive deletion',
    () async {
      await seed();
      final extra = File('${File(files.first.trashPath).parent.path}/unknown');
      await extra.writeAsString('keep');
      expect((await recover()).needsAttention, 1);
      expect(await extra.readAsString(), 'keep');
      await extra.delete();
      final external = File('${root.path}/external');
      await external.writeAsString('keep');
      await Link(extra.path).create(external.path);
      expect((await recover()).needsAttention, 1);
      expect(await external.readAsString(), 'keep');
    },
  );
  test(
    'malformed path set stays recoverable and never drops snapshot',
    () async {
      await seed();
      await store.updatePayload('purge', {
        'trashEntryId': 'entry',
        'paths': [paths.first, 7],
      });
      expect((await recover()).needsAttention, 1);
      expect(
        await db.customSelect('SELECT id FROM patch5_trash_entries').get(),
        hasLength(1),
      );
    },
  );
  test(
    'fresh database instance recovers a durable interrupted unlink',
    () async {
      await seed();
      await File(files.first.trashPath).delete();
      await db.close();
      db = AppDatabase.forTesting(
        NativeDatabase(File('${root.path}/user.sqlite')),
      );
      references = MediaReferenceStore(db);
      store = Patch5OperationStore(db);
      final report = await recover();
      expect(report.completed, 1);
      expect(await references.arePurged(paths), isTrue);
      for (final file in files) {
        expect(await File(file.trashPath).exists(), isFalse);
      }
      expect((await recover()).completed, 0);
    },
  );

  test(
    'normal purge failure before DB mutation is completed by fresh recovery',
    () async {
      await seed();
      await store.mark('purge', Patch5OperationState.cancelled);
      final disk = InterruptedUnlink(root)..originals = paths;
      await MediaAssetPurgeService(
        database: db,
        operations: store,
        references: references,
        trash: disk,
      ).purgeExpiredTrashEntry('entry');
      expect((await recover()).completed, 1);
      for (final file in files) {
        expect(await File(file.trashPath).exists(), isFalse);
      }
    },
  );
}
