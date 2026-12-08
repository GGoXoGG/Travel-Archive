import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/poi_content/poi_content_models.dart';
import 'package:travel_archive/core/poi_content/poi_content_request_session.dart';
import 'package:travel_archive/core/poi_content/poi_content_store.dart';
import 'package:travel_archive/core/poi_content/poi_media_disk_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('persists a validated thumbnail and writes its cache metadata', () async {
    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'memory-map-poi-media-',
    );
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final store = PoiContentStore(
      supportDirectory: () async => temporaryDirectory,
      now: () => 1000,
    );
    final client = MockClient((request) async {
      expect(
        request.headers['user-agent'],
        'TravelArchive/1.0.0 (https://travelarchive.app/; support@travelarchive.app)',
      );
      expect(
        request.headers['referer'],
        'https://commons.wikimedia.org/wiki/File:Example.jpg',
      );
      return http.Response.bytes(
        <int>[1, 2, 3, 4],
        200,
        headers: const <String, String>{'content-type': 'image/jpeg'},
      );
    });
    final cache = PoiMediaDiskCache(
      store,
      client: client,
      supportDirectory: () async => temporaryDirectory,
    );
    const asset = PoiMediaAsset(
      canonicalKey: 'wikidata:Q42',
      assetKey: 'commons:example',
      position: 0,
      origin: 'wikidata_p18',
      fileTitle: 'File:Example.jpg',
      thumbnailUrl: 'https://upload.wikimedia.org/example-thumb.jpg',
      originalUrl: 'https://upload.wikimedia.org/example.jpg',
      sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:Example.jpg',
      mimeType: 'image/jpeg',
      width: 1200,
      height: 800,
      licenseName: 'CC BY-SA 4.0',
      attributionRequired: true,
      fetchedAt: 1000,
      expiresAt: 2000,
    );

    try {
      await store.replaceMedia(asset.canonicalKey, const <PoiMediaAsset>[
        asset,
      ]);

      final file = await cache.thumbnailFile(asset);
      final stored = await store.readMedia(asset.canonicalKey);

      expect(file, isNotNull);
      expect(await file!.readAsBytes(), <int>[1, 2, 3, 4]);
      expect(stored.single.thumbnailCachePath, file.path);
      expect(stored.single.thumbnailCacheBytes, 4);
    } finally {
      cache.dispose();
      await database.close();
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test(
    'accepts a valid Commons JPEG when an intermediary strips MIME headers',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'memory-map-poi-media-signature-',
      );
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final store = PoiContentStore(
        supportDirectory: () async => temporaryDirectory,
        now: () => 1000,
      );
      final client = MockClient(
        (request) async => http.Response.bytes(
          <int>[0xff, 0xd8, 0xff, 0xe0, 1, 2, 3],
          200,
          headers: const <String, String>{
            'content-type': 'application/octet-stream',
          },
        ),
      );
      final cache = PoiMediaDiskCache(
        store,
        client: client,
        supportDirectory: () async => temporaryDirectory,
      );
      const asset = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:signature-example',
        position: 0,
        origin: 'wikidata_p18',
        fileTitle: 'File:Example.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/example-thumb.jpg',
        originalUrl: 'https://upload.wikimedia.org/example.jpg',
        sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:Example.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );

      try {
        await store.replaceMedia(asset.canonicalKey, const <PoiMediaAsset>[
          asset,
        ]);

        final file = await cache.thumbnailFile(asset);

        expect(file, isNotNull);
        expect(await file!.readAsBytes(), <int>[
          0xff,
          0xd8,
          0xff,
          0xe0,
          1,
          2,
          3,
        ]);
      } finally {
        cache.dispose();
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test('warms all requested thumbnails', () async {
    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'memory-map-poi-media-prefetch-',
    );
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final store = PoiContentStore(
      supportDirectory: () async => temporaryDirectory,
      now: () => 1000,
    );
    final requested = <String>[];
    final client = MockClient((request) async {
      requested.add(request.url.path);
      return http.Response.bytes(
        <int>[0xff, 0xd8, 0xff, 0xe0, 1, 2, 3],
        200,
        headers: const <String, String>{'content-type': 'image/jpeg'},
      );
    });
    final cache = PoiMediaDiskCache(
      store,
      client: client,
      supportDirectory: () async => temporaryDirectory,
    );
    final assets = List<PoiMediaAsset>.generate(
      5,
      (index) => PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:prefetch-$index',
        position: index,
        origin: 'wikimedia_commons_category',
        fileTitle: 'File:Example-$index.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/thumb-$index.jpg',
        originalUrl: 'https://upload.wikimedia.org/original-$index.jpg',
        sourcePageUrl:
            'https://commons.wikimedia.org/wiki/File:Example-$index.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      ),
    );

    try {
      await store.replaceMedia('wikidata:Q42', assets);
      await cache.prefetchThumbnails(assets);
      final stored = await store.readMedia('wikidata:Q42');

      expect(requested, hasLength(5));
      expect(
        requested,
        unorderedEquals(<String>[
          '/thumb-0.jpg',
          '/thumb-1.jpg',
          '/thumb-2.jpg',
          '/thumb-3.jpg',
          '/thumb-4.jpg',
        ]),
      );
      expect(
        stored.map((asset) => asset.hasCachedThumbnail),
        everyElement(true),
      );
    } finally {
      cache.dispose();
      await database.close();
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test(
    'honors a Commons 429 cooldown instead of retrying every page',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'memory-map-poi-media-rate-limit-',
      );
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final store = PoiContentStore(
        supportDirectory: () async => temporaryDirectory,
        now: () => 1000,
      );
      var requestCount = 0;
      final now = DateTime(2026, 7, 29, 12);
      final cache = PoiMediaDiskCache(
        store,
        client: MockClient((request) async {
          requestCount++;
          return http.Response.bytes(
            <int>[1, 2, 3],
            429,
            headers: const <String, String>{'retry-after': '120'},
          );
        }),
        supportDirectory: () async => temporaryDirectory,
        clock: () => now,
      );
      const first = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:rate-limit-first',
        position: 0,
        origin: 'wikidata_p18',
        fileTitle: 'File:First.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/first-thumb.jpg',
        originalUrl: 'https://upload.wikimedia.org/first.jpg',
        sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:First.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );
      const second = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:rate-limit-second',
        position: 1,
        origin: 'wikimedia_commons_category',
        fileTitle: 'File:Second.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/second-thumb.jpg',
        originalUrl: 'https://upload.wikimedia.org/second.jpg',
        sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:Second.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );

      try {
        expect(await cache.thumbnailFile(first), isNull);
        expect(await cache.thumbnailFile(second), isNull);
        expect(requestCount, 1);
      } finally {
        cache.dispose();
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test(
    'uses a 30 second initial cooldown when Commons omits Retry-After',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'memory-map-poi-media-fallback-cooldown-',
      );
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final store = PoiContentStore(
        supportDirectory: () async => temporaryDirectory,
        now: () => 1000,
      );
      var requestCount = 0;
      var now = DateTime(2026, 7, 29, 12);
      final cache = PoiMediaDiskCache(
        store,
        client: MockClient((request) async {
          requestCount++;
          return http.Response.bytes(<int>[1, 2, 3], 429);
        }),
        supportDirectory: () async => temporaryDirectory,
        clock: () => now,
      );
      const asset = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:fallback-cooldown',
        position: 0,
        origin: 'wikidata_p18',
        fileTitle: 'File:Fallback.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/fallback-thumb.jpg',
        originalUrl: 'https://upload.wikimedia.org/fallback.jpg',
        sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:Fallback.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );

      try {
        expect(await cache.thumbnailFile(asset), isNull);
        expect(await cache.thumbnailFile(asset), isNull);
        expect(requestCount, 1);

        now = now.add(const Duration(seconds: 30));
        expect(await cache.thumbnailFile(asset), isNull);
        expect(requestCount, 2);
      } finally {
        cache.dispose();
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test(
    'persists host backoff and defers a later instance without waiting',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'memory-map-poi-media-persistent-backoff-',
      );
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final store = PoiContentStore(
        supportDirectory: () async => temporaryDirectory,
        now: () => 1000,
      );
      var firstRequestCount = 0;
      var secondRequestCount = 0;
      final waits = <Duration>[];
      final now = DateTime(2026, 7, 29, 12);
      const asset = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:persistent-backoff',
        position: 0,
        origin: 'wikidata_p18',
        fileTitle: 'File:PersistentBackoff.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/persistent-backoff.jpg',
        originalUrl: 'https://upload.wikimedia.org/persistent-backoff.jpg',
        sourcePageUrl:
            'https://commons.wikimedia.org/wiki/File:PersistentBackoff.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );
      final firstCache = PoiMediaDiskCache(
        store,
        client: MockClient((request) async {
          firstRequestCount++;
          return http.Response.bytes(<int>[1, 2, 3], 429);
        }),
        supportDirectory: () async => temporaryDirectory,
        clock: () => now,
        minimumRequestSpacing: Duration.zero,
      );
      final secondCache = PoiMediaDiskCache(
        store,
        client: MockClient((request) async {
          secondRequestCount++;
          return http.Response.bytes(<int>[1, 2, 3], 429);
        }),
        supportDirectory: () async => temporaryDirectory,
        clock: () => now,
        minimumRequestSpacing: Duration.zero,
        delay: (duration) async => waits.add(duration),
      );

      try {
        expect(await firstCache.thumbnailFile(asset), isNull);
        expect(firstRequestCount, 1);

        expect(await secondCache.retryThumbnail(asset), isNull);
        expect(secondRequestCount, 0);
        expect(waits, isEmpty);

        final stored = await store.readMediaRequestBackoff(
          'upload.wikimedia.org',
        );
        expect(stored?.failureCount, 1);
        expect(stored?.retryAt, now.add(const Duration(seconds: 30)));
      } finally {
        firstCache.dispose();
        secondCache.dispose();
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test('does not automatically retry a thumbnail after Retry-After', () async {
    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'memory-map-poi-media-auto-retry-',
    );
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final store = PoiContentStore(
      supportDirectory: () async => temporaryDirectory,
      now: () => 1000,
    );
    var requestCount = 0;
    final waits = <Duration>[];
    final now = DateTime(2026, 8, 23, 10);
    final cache = PoiMediaDiskCache(
      store,
      client: MockClient((request) async {
        requestCount++;
        if (requestCount == 1) {
          return http.Response.bytes(
            <int>[1, 2, 3],
            429,
            headers: const <String, String>{'retry-after': '29'},
          );
        }
        return http.Response.bytes(
          <int>[0xff, 0xd8, 0xff, 0xe0, 1, 2, 3],
          200,
          headers: const <String, String>{'content-type': 'image/jpeg'},
        );
      }),
      supportDirectory: () async => temporaryDirectory,
      clock: () => now,
      minimumRequestSpacing: Duration.zero,
      delay: (duration) async => waits.add(duration),
    );
    const asset = PoiMediaAsset(
      canonicalKey: 'wikidata:Q42',
      assetKey: 'commons:auto-retry',
      position: 0,
      origin: 'wikidata_p18',
      fileTitle: 'File:AutoRetry.jpg',
      thumbnailUrl: 'https://upload.wikimedia.org/auto-retry.jpg',
      originalUrl: 'https://upload.wikimedia.org/auto-retry-original.jpg',
      sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:AutoRetry.jpg',
      mimeType: 'image/jpeg',
      width: 1200,
      height: 800,
      licenseName: 'CC BY-SA 4.0',
      attributionRequired: true,
      fetchedAt: 1000,
      expiresAt: 2000,
    );

    try {
      await store.replaceMedia(asset.canonicalKey, const [asset]);
      final file = await cache.thumbnailFile(asset);

      expect(file, isNull);
      expect(requestCount, 1);
      expect(waits, isEmpty);
      expect(
        await store.readMediaRequestBackoff('upload.wikimedia.org'),
        isNotNull,
      );
    } finally {
      cache.dispose();
      await database.close();
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test(
    'invalidating a loading thumbnail makes retry issue a fresh request',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'memory-map-poi-media-retry-',
      );
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final store = PoiContentStore(
        supportDirectory: () async => temporaryDirectory,
        now: () => 1000,
      );
      final firstResponse = Completer<http.Response>();
      var requestCount = 0;
      final client = MockClient((request) {
        requestCount++;
        if (requestCount == 1) return firstResponse.future;
        return Future<http.Response>.value(
          http.Response.bytes(
            <int>[0xff, 0xd8, 0xff, 0xe0, 1, 2, 3],
            200,
            headers: const <String, String>{'content-type': 'image/jpeg'},
          ),
        );
      });
      final cache = PoiMediaDiskCache(
        store,
        client: client,
        supportDirectory: () async => temporaryDirectory,
      );
      const asset = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:retry-example',
        position: 0,
        origin: 'wikidata_p18',
        fileTitle: 'File:Example.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/example-thumb.jpg',
        originalUrl: 'https://upload.wikimedia.org/example.jpg',
        sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:Example.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );

      try {
        await store.replaceMedia(asset.canonicalKey, const <PoiMediaAsset>[
          asset,
        ]);
        final first = cache.thumbnailFile(asset);
        final retried = cache.retryThumbnail(asset);

        firstResponse.complete(
          http.Response.bytes(
            <int>[0xff, 0xd8, 0xff, 0xe0, 4, 5, 6],
            200,
            headers: const <String, String>{'content-type': 'image/jpeg'},
          ),
        );
        expect(await first, isNotNull);
        expect(await retried, isNotNull);
        expect(requestCount, 2);
      } finally {
        cache.dispose();
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test(
    'shares one transfer for assets backed by the same Commons SHA-1',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'memory-map-poi-media-shared-',
      );
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final store = PoiContentStore(
        supportDirectory: () async => temporaryDirectory,
        now: () => 1000,
      );
      var requestCount = 0;
      final cache = PoiMediaDiskCache(
        store,
        client: MockClient((request) async {
          requestCount++;
          return http.Response.bytes(
            <int>[0xff, 0xd8, 0xff, 0xe0, 1, 2, 3],
            200,
            headers: const <String, String>{'content-type': 'image/jpeg'},
          );
        }),
        supportDirectory: () async => temporaryDirectory,
      );
      const first = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:first-title',
        position: 0,
        origin: 'wikidata_p18',
        fileTitle: 'File:First title.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/first-thumb.jpg',
        originalUrl: 'https://upload.wikimedia.org/original.jpg',
        sourcePageUrl:
            'https://commons.wikimedia.org/wiki/File:First_title.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        sha1: 'same-commons-file',
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );
      const duplicate = PoiMediaAsset(
        canonicalKey: 'wikidata:Q999',
        assetKey: 'commons:second-title',
        position: 0,
        origin: 'wikimedia_commons_category',
        fileTitle: 'File:Second title.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/second-thumb.jpg',
        originalUrl: 'https://upload.wikimedia.org/original.jpg',
        sourcePageUrl:
            'https://commons.wikimedia.org/wiki/File:Second_title.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        sha1: 'same-commons-file',
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );

      try {
        await store.replaceMedia(first.canonicalKey, const [first]);
        await store.replaceMedia(duplicate.canonicalKey, const [duplicate]);

        final files = await Future.wait([
          cache.thumbnailFile(first),
          cache.thumbnailFile(duplicate),
        ]);

        expect(requestCount, 1);
        expect(files[0], isNotNull);
        expect(files[1]?.path, files[0]?.path);
      } finally {
        cache.dispose();
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test(
    'paces consecutive Commons thumbnail requests without delaying first result',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'memory-map-poi-media-pacing-',
      );
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final store = PoiContentStore(
        supportDirectory: () async => temporaryDirectory,
        now: () => 1000,
      );
      final delayGate = Completer<void>();
      var requestCount = 0;
      var delayCount = 0;
      final cache = PoiMediaDiskCache(
        store,
        client: MockClient((request) async {
          requestCount++;
          return http.Response.bytes(
            <int>[0xff, 0xd8, 0xff, 0xe0, requestCount],
            200,
            headers: const <String, String>{'content-type': 'image/jpeg'},
          );
        }),
        supportDirectory: () async => temporaryDirectory,
        minimumRequestSpacing: const Duration(milliseconds: 250),
        delay: (_) {
          delayCount++;
          return delayGate.future;
        },
      );
      const first = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:pacing-first',
        position: 0,
        origin: 'wikidata_p18',
        fileTitle: 'File:PacingFirst.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/pacing-first.jpg',
        originalUrl: 'https://upload.wikimedia.org/pacing-first-original.jpg',
        sourcePageUrl:
            'https://commons.wikimedia.org/wiki/File:PacingFirst.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );
      const second = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:pacing-second',
        position: 1,
        origin: 'wikimedia_commons_category',
        fileTitle: 'File:PacingSecond.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/pacing-second.jpg',
        originalUrl: 'https://upload.wikimedia.org/pacing-second-original.jpg',
        sourcePageUrl:
            'https://commons.wikimedia.org/wiki/File:PacingSecond.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );

      try {
        await store.replaceMedia(first.canonicalKey, const [first, second]);
        final firstFuture = cache.thumbnailFile(first);
        final secondFuture = cache.thumbnailFile(second);

        expect(await firstFuture, isNotNull);
        expect(
          requestCount,
          1,
          reason: 'the second request must wait for pacing',
        );
        expect(delayCount, 1);

        delayGate.complete();
        expect(await secondFuture, isNotNull);
        expect(requestCount, 2);
      } finally {
        cache.dispose();
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test('downloads and reuses a separate 1280px HD derivative', () async {
    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'memory-map-poi-media-hd-',
    );
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final store = PoiContentStore(
      supportDirectory: () async => temporaryDirectory,
      now: () => 1000,
    );
    var requestCount = 0;
    Uri? requestedUri;
    final client = MockClient((request) async {
      requestCount++;
      requestedUri = request.url;
      return http.Response.bytes(
        <int>[0xff, 0xd8, 0xff, 0xe0, 1, 2, 3],
        200,
        headers: const <String, String>{'content-type': 'image/jpeg'},
      );
    });
    final cache = PoiMediaDiskCache(
      store,
      client: client,
      supportDirectory: () async => temporaryDirectory,
      minimumRequestSpacing: Duration.zero,
    );
    const asset = PoiMediaAsset(
      canonicalKey: 'wikidata:Q42',
      assetKey: 'commons:hd-example',
      position: 0,
      origin: 'wikidata_p18',
      fileTitle: 'File:Example.jpg',
      thumbnailUrl:
          'https://upload.wikimedia.org/wikipedia/commons/thumb/a/ab/Example.jpg/500px-Example.jpg',
      originalUrl:
          'https://upload.wikimedia.org/wikipedia/commons/a/ab/Example.jpg',
      sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:Example.jpg',
      mimeType: 'image/jpeg',
      width: 2400,
      height: 1600,
      licenseName: 'CC BY-SA 4.0',
      attributionRequired: true,
      fetchedAt: 1000,
      expiresAt: 2000,
    );

    try {
      final first = await cache.highDefinitionFile(asset);
      final second = await cache.highDefinitionFile(asset);

      expect(first, isNotNull);
      expect(second?.path, first?.path);
      expect(requestCount, 1);
      expect(requestedUri.toString(), contains('/1280px-Example.jpg'));
      expect(first?.path, contains('poi_wikimedia_hd'));
    } finally {
      cache.dispose();
      await database.close();
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test(
    'aborts an active thumbnail request when the POI surface closes',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'memory-map-poi-media-cancel-',
      );
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final store = PoiContentStore(
        supportDirectory: () async => temporaryDirectory,
        now: () => 1000,
      );
      final requestStarted = Completer<void>();
      var requestCount = 0;
      final cache = PoiMediaDiskCache(
        store,
        client: MockClient.streaming((request, _) async {
          requestCount++;
          if (!requestStarted.isCompleted) requestStarted.complete();
          final abortTrigger = (request as http.AbortableRequest).abortTrigger;
          await abortTrigger;
          throw http.RequestAbortedException(request.url);
        }),
        supportDirectory: () async => temporaryDirectory,
        minimumRequestSpacing: Duration.zero,
      );
      final session = PoiContentRequestSession();
      const asset = PoiMediaAsset(
        canonicalKey: 'wikidata:Q42',
        assetKey: 'commons:cancel-retry',
        position: 0,
        origin: 'wikidata_p18',
        fileTitle: 'File:Cancel.jpg',
        thumbnailUrl: 'https://upload.wikimedia.org/cancel.jpg',
        originalUrl: 'https://upload.wikimedia.org/cancel-original.jpg',
        sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:Cancel.jpg',
        mimeType: 'image/jpeg',
        width: 1200,
        height: 800,
        licenseName: 'CC BY-SA 4.0',
        attributionRequired: true,
        fetchedAt: 1000,
        expiresAt: 2000,
      );

      try {
        final result = cache.thumbnailFile(asset, session: session);
        await requestStarted.future;
        session.cancel();

        expect(await result.timeout(const Duration(seconds: 1)), isNull);
        expect(requestCount, 1);
      } finally {
        cache.dispose();
        await database.close();
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );
}
