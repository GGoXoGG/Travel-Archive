import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/media/photo_derivative_recovery_service.dart';
import 'package:travel_archive/core/media/photo_image_policy.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PhotoImagePolicy', () {
    test('grid cache dimensions are bounded by rendered-density policy', () {
      expect(
        PhotoImagePolicy.thumbnailPixelsFor(
          logicalTileWidth: 80,
          devicePixelRatio: 1,
        ),
        PhotoImagePolicy.thumbnailMinPixels,
      );
      expect(
        PhotoImagePolicy.thumbnailPixelsFor(
          logicalTileWidth: 600,
          devicePixelRatio: 3,
        ),
        PhotoImagePolicy.thumbnailMaxPixels,
      );
    });

    test('viewer preserves the original even for very large files', () async {
      final root = await Directory.systemTemp.createTemp('photo_policy_');
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/large.jpg');
      await file.create();
      await file.open(mode: FileMode.write).then((handle) async {
        await handle.truncate(PhotoImagePolicy.guardedOriginalBytes);
        await handle.close();
      });
      expect(PhotoImagePolicy.needsGuardedPreview(file.path), isFalse);
      expect(
        PhotoImagePolicy.viewerProvider(
          path: file.path,
          requestOriginal: false,
        ),
        isA<FileImage>(),
      );
      expect(
        PhotoImagePolicy.viewerProvider(path: file.path, requestOriginal: true),
        isA<FileImage>(),
      );
    });

    test(
      'derivative recovery updates only thumbnail metadata and preserves original',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'derivative_recovery_',
        );
        addTearDown(() => root.delete(recursive: true));
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        final original = File('${root.path}/original.jpg');
        await original.writeAsString('original-content');
        await db
            .into(db.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(id: 'memory-1', entryDateTime: 1),
            );
        await db
            .into(db.photos)
            .insert(
              PhotosCompanion.insert(
                id: 'photo-1',
                memoryEntryId: 'memory-1',
                localPath: original.path,
                thumbnailPath: Value('${root.path}/missing.jpg'),
                createdAt: 1,
              ),
            );
        final thumbnail = File('${root.path}/recovered.jpg');
        final service = PhotoDerivativeRecoveryService(
          database: db,
          references: MediaReferenceStore(db),
          generateThumbnail: (photoId, sourcePath) async {
            await thumbnail.writeAsString('thumbnail-content');
            return thumbnail.path;
          },
        );

        final result = await service.ensureThumbnail('photo-1');
        expect(result, isA<OperationSuccess<RecoveredPhotoDerivative>>());
        expect(await original.readAsString(), 'original-content');
        expect(
          (await db.memoryDao.getPhotosByMemory(
            'memory-1',
          )).single.thumbnailPath,
          thumbnail.path,
        );
      },
    );

    test('missing original returns a typed derivative failure', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(id: 'memory-2', entryDateTime: 1),
          );
      await db
          .into(db.photos)
          .insert(
            PhotosCompanion.insert(
              id: 'missing-photo',
              memoryEntryId: 'memory-2',
              localPath: '/not-present/original.jpg',
              createdAt: 1,
            ),
          );
      final result = await PhotoDerivativeRecoveryService(
        database: db,
        references: MediaReferenceStore(db),
      ).ensureThumbnail('missing-photo');
      expect(result, isA<OperationFailed<RecoveredPhotoDerivative>>());
    });
  });
}
