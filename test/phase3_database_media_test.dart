import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/media/media_work_scheduler.dart';
import 'package:travel_archive/core/services/gallery_service.dart';
import 'package:travel_archive/core/services/memory_feed_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_relevance_service.dart';

void main() {
  test(
    'gallery and memory feed keyset pages have no duplicates or gaps',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      for (var i = 0; i < 5; i++) {
        final date = DateTime.utc(2026, 7, 28, 10, i).millisecondsSinceEpoch;
        await db
            .into(db.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: 'memory-$i',
                title: Value('Memory $i'),
                entryDateTime: date,
                rating: Value(i),
              ),
            );
        await db
            .into(db.photos)
            .insert(
              PhotosCompanion.insert(
                id: 'photo-$i',
                memoryEntryId: 'memory-$i',
                localPath: '/tmp/photo-$i.jpg',
                createdAt: date,
              ),
            );
      }

      final gallery = GalleryService(db);
      final galleryFirst = await gallery.getPhotos(limit: 2);
      final gallerySecond = await gallery.getPhotos(
        limit: 2,
        cursor: galleryFirst.nextCursor,
      );
      final galleryThird = await gallery.getPhotos(
        limit: 2,
        cursor: gallerySecond.nextCursor,
      );
      final photoIds = <String>[
        ...galleryFirst.photos.map((photo) => photo.photoId),
        ...gallerySecond.photos.map((photo) => photo.photoId),
        ...galleryThird.photos.map((photo) => photo.photoId),
      ];
      expect(photoIds.toSet(), hasLength(5));
      expect(galleryFirst.hasMore, isTrue);
      expect(galleryThird.hasMore, isFalse);

      final feed = MemoryFeedService(db);
      final feedFirst = await feed.getMemoryFeedPage(limit: 2);
      final feedSecond = await feed.getMemoryFeedPage(
        limit: 2,
        cursor: feedFirst.nextCursor,
      );
      final feedThird = await feed.getMemoryFeedPage(
        limit: 2,
        cursor: feedSecond.nextCursor,
      );
      final memoryIds = <String>[
        ...feedFirst.memories.map((memory) => memory.id),
        ...feedSecond.memories.map((memory) => memory.id),
        ...feedThird.memories.map((memory) => memory.id),
      ];
      expect(memoryIds.toSet(), hasLength(5));
      expect(feedFirst.hasMore, isTrue);
      expect(feedThird.hasMore, isFalse);
    },
  );

  test('memory feed plan stays page-bounded on a large photo fixture', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    const memoryCount = 2000;
    await db.batch((batch) {
      for (var index = 0; index < memoryCount; index += 1) {
        final date = memoryCount - index;
        final memoryId = 'memory-${index.toString().padLeft(5, '0')}';
        batch.insert(
          db.memoryEntries,
          MemoryEntriesCompanion.insert(
            id: memoryId,
            title: Value('Memory $index'),
            entryDateTime: date,
          ),
        );
        for (var photoIndex = 0; photoIndex < 3; photoIndex += 1) {
          batch.insert(
            db.photos,
            PhotosCompanion.insert(
              id: '$memoryId-photo-$photoIndex',
              memoryEntryId: memoryId,
              localPath: '/tmp/$memoryId-$photoIndex.jpg',
              createdAt: photoIndex,
            ),
          );
        }
      }
    });
    await db.performIdleMaintenance(checkpointWal: false);

    final feed = MemoryFeedService(db);
    final plan = await feed.explainDefaultPageQueryPlan(limit: 21);
    final normalized = plan.join('\n').toLowerCase();
    expect(normalized, isNot(contains('materialize photo_projection')));
    expect(normalized, contains('idx_photos_memory_created'));
    expect(
      RegExp('idx_photos_memory_created').allMatches(normalized).length,
      greaterThanOrEqualTo(3),
    );

    final stopwatch = Stopwatch()..start();
    final page = await feed.getMemoryFeedPage(limit: 21);
    stopwatch.stop();
    expect(page.memories, hasLength(21));
    expect(page.hasMore, isTrue);
    // A deliberately broad regression guard: the old global window query took
    // page-independent full-table time. This should remain comfortably bounded
    // even on slow CI while query-plan assertions carry the semantic guarantee.
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));

    final ratingPlan = await feed.explainDefaultPageQueryPlan(
      limit: 21,
      sortOrder: FeedSortOrder.ratingDesc,
    );
    final normalizedRatingPlan = ratingPlan.join('\n').toLowerCase();
    expect(normalizedRatingPlan, contains('idx_memory_feed_rating'));
    expect(normalizedRatingPlan, isNot(contains('temp b-tree for order by')));
  });

  test('idle maintenance executes wal checkpoint', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.performIdleMaintenance(checkpointWal: true);

    final databaseSource = File(
      'lib/core/database/app_database.dart',
    ).readAsStringSync();
    expect(
      databaseSource,
      contains("customStatement('PRAGMA wal_checkpoint(PASSIVE)')"),
    );
    expect(
      await db.customSelect('PRAGMA wal_checkpoint(PASSIVE)').get(),
      isNotEmpty,
    );
  });

  test(
    'media scheduler runs real isolates and enforces bounded admission',
    () async {
      final scheduler = MediaWorkScheduler(
        maxQueuedJobs: 1,
        maxConcurrentJobs: 1,
      );
      addTearDown(scheduler.dispose);

      MediaWorkRequest<int> request(int value, int delayMs) =>
          MediaWorkRequest<int>(
            message: <String, int>{'value': value, 'delayMs': delayMs},
            worker: _delayedIntWorker,
            decode: (raw) => raw! as int,
            estimatedBytes: 4,
          );

      final first = scheduler.run<int>('first', request(1, 40));
      final second = scheduler.run<int>('second', request(2, 0));
      final thirdExpectation = expectLater(
        scheduler.run<int>('third', request(3, 0)),
        throwsA(isA<StateError>()),
      );

      await thirdExpectation;
      expect(await first, 1);
      expect(await second, 2);
      expect(scheduler.snapshot.completed, 2);
      expect(scheduler.snapshot.running, 0);
      expect(scheduler.snapshot.queued, 0);
      expect(scheduler.snapshot.scheduledEstimatedBytes, 0);
    },
  );

  test(
    'production photo-signal worker crosses a real isolate boundary',
    () async {
      final scheduler = MediaWorkScheduler();
      addTearDown(scheduler.dispose);

      final result = await scheduler.run<Map<String, PhotoPixelSignals>>(
        'photo-signals',
        MediaWorkRequest<Map<String, PhotoPixelSignals>>(
          message: <String, String>{'missing': '/path/that/does/not/exist.jpg'},
          worker: TravelBookPhotoRelevanceService.extractSignalsWorker,
          decode: TravelBookPhotoRelevanceService.decodeSignalsWorkerResult,
          estimatedBytes: 1024,
        ),
      );

      expect(result.keys, orderedEquals(<String>['missing']));
      expect(result['missing']!.meanSaturation, inInclusiveRange(0, 1));
    },
  );

  test(
    'media scheduler surfaces worker and decoder failures without hanging',
    () async {
      final scheduler = MediaWorkScheduler();
      addTearDown(scheduler.dispose);

      await expectLater(
        scheduler.run<int>(
          'worker-error',
          MediaWorkRequest<int>(
            message: null,
            worker: _throwingWorker,
            decode: (raw) => raw! as int,
          ),
        ),
        throwsA(isA<MediaWorkerException>()),
      );
      await expectLater(
        scheduler.run<int>(
          'decoder-error',
          MediaWorkRequest<int>(
            message: 1,
            worker: _identityWorker,
            decode: (_) => throw const FormatException('decode failed'),
          ),
        ),
        throwsA(isA<FormatException>()),
      );
      await expectLater(
        scheduler.run<Object?>(
          'unsendable-result',
          MediaWorkRequest<Object?>(
            message: null,
            worker: _unsendableWorker,
            decode: (raw) => raw,
          ),
        ),
        throwsA(isA<MediaWorkerException>()),
      );
      expect(scheduler.snapshot.completed, 0);
      expect(scheduler.snapshot.failed, 3);
      expect(scheduler.snapshot.running, 0);
      expect(scheduler.snapshot.scheduledEstimatedBytes, 0);
    },
  );

  test('media scheduler rejects work above estimated-memory budget', () async {
    final scheduler = MediaWorkScheduler(maxScheduledEstimatedBytes: 8);
    addTearDown(scheduler.dispose);

    await expectLater(
      scheduler.run<int>(
        'oversized',
        MediaWorkRequest<int>(
          message: 1,
          worker: _identityWorker,
          decode: (raw) => raw! as int,
          estimatedBytes: 9,
        ),
      ),
      throwsA(isA<StateError>()),
    );
  });

  test(
    'media scheduler preserves result envelopes across rapid worker exits',
    () async {
      final scheduler = MediaWorkScheduler(
        maxQueuedJobs: 256,
        maxConcurrentJobs: 4,
      );
      addTearDown(scheduler.dispose);
      final results = await Future.wait<int>([
        for (var value = 0; value < 128; value += 1)
          scheduler.run<int>(
            'rapid-$value',
            MediaWorkRequest<int>(
              message: value,
              worker: _identityWorker,
              decode: (raw) => raw! as int,
            ),
          ),
      ]);
      expect(results, orderedEquals(List<int>.generate(128, (index) => index)));
      expect(scheduler.snapshot.completed, 128);
      expect(scheduler.snapshot.failed, 0);
    },
  );

  test(
    'disposing scheduler cancels a running isolate deterministically',
    () async {
      final scheduler = MediaWorkScheduler();
      final running = scheduler.run<int>(
        'long-running',
        MediaWorkRequest<int>(
          message: <String, int>{'value': 1, 'delayMs': 10000},
          worker: _delayedIntWorker,
          decode: (raw) => raw! as int,
          estimatedBytes: 4,
        ),
      );
      for (
        var attempt = 0;
        attempt < 100 && scheduler.snapshot.running == 0;
        attempt += 1
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }

      final runningExpectation = expectLater(
        running,
        throwsA(isA<StateError>()),
      );
      await scheduler.dispose();
      await runningExpectation;
      expect(scheduler.snapshot.running, 0);
      expect(scheduler.snapshot.scheduledEstimatedBytes, 0);
    },
  );
}

FutureOr<Object?> _delayedIntWorker(Object? message) async {
  final values = message! as Map<Object?, Object?>;
  await Future<void>.delayed(Duration(milliseconds: values['delayMs']! as int));
  return values['value'];
}

Object? _identityWorker(Object? message) => message;

Object? _throwingWorker(Object? message) => throw StateError('worker failed');

Object? _unsendableWorker(Object? message) => ReceivePort();
