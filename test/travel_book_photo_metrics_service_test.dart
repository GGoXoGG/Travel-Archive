import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_metrics_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late TravelBookPhotoMetricsService service;
  late Directory temp;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db
        .into(db.memoryEntries)
        .insert(
          MemoryEntriesCompanion.insert(id: 'metrics-memory', entryDateTime: 1),
        );
    await db.batch((batch) {
      batch.insertAll(db.photos, [
        for (final photoId in const <String>{
          'p1',
          'p2',
          'fallback',
          'reappeared',
          'replacement',
          'missing',
          'corrupt',
          'uri',
        })
          PhotosCompanion.insert(
            id: photoId,
            memoryEntryId: 'metrics-memory',
            localPath: '/fixture/$photoId',
            createdAt: 1,
          ),
      ]);
    });
    service = TravelBookPhotoMetricsService(db.travelBookDao);
    temp = await Directory.systemTemp.createTemp('travel_book_metrics_');
  });

  tearDown(() async {
    await db.close();
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  test(
    'original print asset wins over a differently cropped thumbnail',
    () async {
      final original = File('${temp.path}/original.png');
      final thumbnail = File('${temp.path}/thumbnail.png');
      await original.writeAsBytes(
        img.encodePng(img.Image(width: 160, height: 90)),
        flush: true,
      );
      await thumbnail.writeAsBytes(
        img.encodePng(img.Image(width: 80, height: 80)),
        flush: true,
      );

      final metrics = await service.ensureMetrics([
        (
          photoId: 'p1',
          localPath: original.path,
          thumbnailPath: thumbnail.path,
        ),
      ]);

      expect(metrics['p1']?.width, 160);
      expect(metrics['p1']?.height, 90);
      expect(metrics['p1']?.orientation, PhotoOrientation.landscape);
      expect(metrics['p1']?.aspectRatio, closeTo(16 / 9, 0.001));
    },
  );

  test('thumbnail is probed only when the original no longer exists', () async {
    final thumbnail = File('${temp.path}/thumbnail.png');
    await thumbnail.writeAsBytes(
      img.encodePng(img.Image(width: 90, height: 160)),
      flush: true,
    );

    final metrics = await service.ensureMetrics([
      (
        photoId: 'p2',
        localPath: '${temp.path}/missing-original.png',
        thumbnailPath: thumbnail.path,
      ),
    ]);

    expect(metrics['p2']?.width, 90);
    expect(metrics['p2']?.height, 160);
    expect(metrics['p2']?.orientation, PhotoOrientation.portrait);
  });

  test(
    'cached original metrics are replaced when export falls back to a differently shaped thumbnail',
    () async {
      final original = File('${temp.path}/fallback-original.png');
      final thumbnail = File('${temp.path}/fallback-thumbnail.png');
      await original.writeAsBytes(
        img.encodePng(img.Image(width: 160, height: 90)),
        flush: true,
      );
      await thumbnail.writeAsBytes(
        img.encodePng(img.Image(width: 80, height: 80)),
        flush: true,
      );

      final first = await service.ensureMetrics([
        (
          photoId: 'fallback',
          localPath: original.path,
          thumbnailPath: thumbnail.path,
        ),
      ]);
      expect(first['fallback']?.aspectRatio, closeTo(16 / 9, 0.001));

      await original.delete();
      final fallback = await service.ensureMetrics([
        (
          photoId: 'fallback',
          localPath: original.path,
          thumbnailPath: thumbnail.path,
        ),
      ]);

      expect(fallback['fallback']?.width, 80);
      expect(fallback['fallback']?.height, 80);
      expect(fallback['fallback']?.orientation, PhotoOrientation.square);
      expect(fallback['fallback']?.aspectRatio, closeTo(1, 0.001));
    },
  );

  test(
    'older original reappearing after thumbnail fallback invalidates cached geometry by source identity',
    () async {
      final original = File('${temp.path}/reappeared-original.png');
      final thumbnail = File('${temp.path}/reappeared-thumbnail.png');
      await thumbnail.writeAsBytes(
        img.encodePng(img.Image(width: 80, height: 80)),
        flush: true,
      );

      final fallback = await service.ensureMetrics([
        (
          photoId: 'reappeared',
          localPath: original.path,
          thumbnailPath: thumbnail.path,
        ),
      ]);
      expect(fallback['reappeared']?.orientation, PhotoOrientation.square);

      await original.writeAsBytes(
        img.encodePng(img.Image(width: 180, height: 100)),
        flush: true,
      );
      // Deliberately older than the thumbnail-cache creation time. A simple
      // `mtime > cacheUpdatedAt` check would miss this source transition and
      // keep square thumbnail geometry for a landscape print original.
      await original.setLastModified(DateTime.utc(2020, 1, 1));

      final restored = await service.ensureMetrics([
        (
          photoId: 'reappeared',
          localPath: original.path,
          thumbnailPath: thumbnail.path,
        ),
      ]);
      expect(restored['reappeared']?.width, 180);
      expect(restored['reappeared']?.height, 100);
      expect(restored['reappeared']?.orientation, PhotoOrientation.landscape);
      expect(restored['reappeared']?.aspectRatio, closeTo(1.8, 0.001));
    },
  );

  test('newer replacement original invalidates cached geometry', () async {
    final original = File('${temp.path}/replacement.png');
    await original.writeAsBytes(
      img.encodePng(img.Image(width: 160, height: 90)),
      flush: true,
    );

    final first = await service.ensureMetrics([
      (photoId: 'replacement', localPath: original.path, thumbnailPath: null),
    ]);
    expect(first['replacement']?.orientation, PhotoOrientation.landscape);

    await original.writeAsBytes(
      img.encodePng(img.Image(width: 90, height: 160)),
      flush: true,
    );
    await original.setLastModified(
      DateTime.now().add(const Duration(seconds: 2)),
    );

    final replacement = await service.ensureMetrics([
      (photoId: 'replacement', localPath: original.path, thumbnailPath: null),
    ]);
    expect(replacement['replacement']?.width, 90);
    expect(replacement['replacement']?.height, 160);
    expect(replacement['replacement']?.orientation, PhotoOrientation.portrait);
  });

  test(
    'missing or corrupt media never receives invented square metrics',
    () async {
      final corrupt = File('${temp.path}/corrupt.jpg');
      await corrupt.writeAsString('not an image', flush: true);

      final metrics = await service.ensureMetrics([
        (
          photoId: 'missing',
          localPath: '${temp.path}/does-not-exist.jpg',
          thumbnailPath: null,
        ),
        (photoId: 'corrupt', localPath: corrupt.path, thumbnailPath: null),
      ]);

      expect(metrics, isEmpty);
      expect(await service.getMetrics('missing'), isNull);
      expect(await service.getMetrics('corrupt'), isNull);
    },
  );

  test('file URI paths are normalized before probing', () async {
    final original = File('${temp.path}/uri.png');
    await original.writeAsBytes(
      img.encodePng(img.Image(width: 120, height: 120)),
      flush: true,
    );

    final metrics = await service.ensureMetrics([
      (photoId: 'uri', localPath: original.uri.toString(), thumbnailPath: null),
    ]);

    expect(metrics['uri']?.width, 120);
    expect(metrics['uri']?.height, 120);
    expect(metrics['uri']?.orientation, PhotoOrientation.square);
  });
}
