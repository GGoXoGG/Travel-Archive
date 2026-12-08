import 'dart:async';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/memory_creation_service.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/core/utils/file_manager.dart';

class DelayedPhotoStore implements MemoryPhotoStore {
  DelayedPhotoStore(this.root, int count, {this.failIndex})
    : gates = List.generate(count, (_) => Completer<void>()),
      started = List.generate(count, (_) => Completer<void>());
  final Directory root;
  final int? failIndex;
  final List<Completer<void>> gates, started;
  var calls = 0;
  @override
  Future<StoredMemoryPhoto> persistPhoto({
    required String photoId,
    required String sourcePath,
    required int createdAt,
  }) async {
    final index = calls++;
    final path = await FileManager.persistStagedFile(
      '${root.path}/photos/$photoId.jpg',
      write: (file) async {
        await File(sourcePath).copy(file.path);
        started[index].complete();
        await gates[index].future;
        if (index == failIndex) throw const FileSystemException('ENOSPC');
        return true;
      },
    );
    return StoredMemoryPhoto(
      id: photoId,
      localPath: path!,
      thumbnailPath: null,
      createdAt: createdAt,
    );
  }

  @override
  Future<void> deleteStoredPhotos(Iterable<StoredMemoryPhoto> photos) async {
    for (final photo in photos) {
      await FileManager.deletePhotoFiles(photo.localPath, photo.thumbnailPath);
    }
  }
}

class NoopStatus implements MemoryCreationStatusPropagator {
  @override
  Future<PropagationResult> onMemoryAdded({required String poiId}) async =>
      PropagationResult();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late AppDatabase db;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('memory-commit-');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });
  Future<MemoryCreationRequest> request(int count) async {
    final photos = <MemoryCreationPhotoInput>[];
    for (var i = 0; i < count; i++) {
      final file = File('${root.path}/source-$i.jpg');
      await file.writeAsString('photo-$i');
      photos.add(MemoryCreationPhotoInput(sourcePath: file.path, createdAt: i));
    }
    return MemoryCreationRequest(
      poiId: null,
      title: 'Memory',
      entryDateTime: 1,
      photos: photos,
    );
  }

  for (final count in [0, 1, 3]) {
    test(
      '$count photos: no DB/media references before all files finalize',
      () async {
        final store = DelayedPhotoStore(root, count);
        final service = MemoryCreationService(
          database: db,
          memoryDao: db.memoryDao,
          statusPropagator: NoopStatus(),
          photoStore: store,
        );
        var completed = false;
        final pending = service.createMemory(await request(count)).then((
          value,
        ) {
          completed = true;
          return value;
        });
        for (var i = 0; i < count; i++) {
          await store.started[i].future;
          expect(completed, isFalse);
          expect(await db.select(db.memoryEntries).get(), isEmpty);
          expect(await db.select(db.photos).get(), isEmpty);
          expect(
            await db
                .customSelect('SELECT asset_id FROM patch5_media_references')
                .get(),
            isEmpty,
          );
          store.gates[i].complete();
        }
        final result = await pending;
        expect(result.photoCount, count);
        final photos = await db.select(db.photos).get();
        expect(photos, hasLength(count));
        for (final photo in photos) {
          expect(await File(photo.localPath).exists(), isTrue);
          expect(photo.localPath, isNot(contains('.staging-')));
        }
        expect(
          await root
              .list(recursive: true)
              .where((file) => file.path.contains('.staging-'))
              .length,
          0,
        );
        expect(await db.select(db.memoryEntries).get(), hasLength(1));
      },
    );
  }
  test(
    'second photo write failure removes first finalized file and creates no memory',
    () async {
      final store = DelayedPhotoStore(root, 2, failIndex: 1);
      final service = MemoryCreationService(
        database: db,
        memoryDao: db.memoryDao,
        statusPropagator: NoopStatus(),
        photoStore: store,
      );
      final pending = expectLater(
        service.createMemory(await request(2)),
        throwsA(isA<FileSystemException>()),
      );
      for (var i = 0; i < 2; i++) {
        await store.started[i].future;
        store.gates[i].complete();
      }
      await pending;
      expect(await db.select(db.memoryEntries).get(), isEmpty);
      expect(await db.select(db.photos).get(), isEmpty);
      expect(await Directory('${root.path}/photos').list().length, 0);
    },
  );
}
