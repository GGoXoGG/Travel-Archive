import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/poi_content/poi_content_models.dart';
import 'package:travel_archive/core/poi_content/poi_content_store.dart';

void main() {
  late Directory temp;
  late PoiContentStore store;
  var now = 1000;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('memory_map_geo_cache_test');
    store = PoiContentStore(
      pathOverride: '${temp.path}/geo_cache.db',
      now: () => now,
    );
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  test(
    'stores canonical identity independently from mutable AppDatabase',
    () async {
      const canonical = CanonicalPoi(
        poiId: 'poi:anitkabir',
        canonicalKey: 'poi:poi:anitkabir',
        wikidataId: 'Q208037',
        resolutionSource: 'geo_vnext',
        resolvedAt: 1,
      );
      await store.upsertCanonicalPoi(canonical);
      final read = await store.readCanonicalPoi(canonical.poiId);
      expect(read?.wikidataId, 'Q208037');
      expect(File('${temp.path}/geo_cache.db').existsSync(), isTrue);
    },
  );

  test(
    'text cache preserves requested locale and English fallback provenance',
    () async {
      const content = PoiContent(
        canonicalKey: 'poi:poi:anitkabir',
        requestedLanguage: 'tr',
        resolvedLanguage: 'en',
        languageOrigin: PoiContentLanguageOrigin.englishFallback,
        body: 'Cached English fallback.',
        source: 'wikipedia',
        fetchedAt: 1000,
        expiresAt: 2000,
      );
      await store.writeContent(
        canonicalKey: content.canonicalKey,
        requestedLanguage: 'tr',
        status: PoiContentStatus.ready,
        content: content,
        expiresAt: 2000,
      );

      final read = await store.readContent(
        canonicalKey: content.canonicalKey,
        requestedLanguage: 'tr',
      );
      expect(read?.status, PoiContentStatus.ready);
      expect(read?.content?.resolvedLanguage, 'en');
      expect(
        read?.content?.languageOrigin,
        PoiContentLanguageOrigin.englishFallback,
      );
    },
  );

  test('retryable failure blocks retry until its explicit retry_at', () async {
    await store.writeContent(
      canonicalKey: 'poi:poi:failure',
      requestedLanguage: 'tr',
      status: PoiContentStatus.retryableError,
      expiresAt: 1000,
      retryAt: 2000,
      failureCode: 'network',
    );
    var read = await store.readContent(
      canonicalKey: 'poi:poi:failure',
      requestedLanguage: 'tr',
    );
    expect(read?.retryBlockedAt(now), isTrue);
    now = 2001;
    read = await store.readContent(
      canonicalKey: 'poi:poi:failure',
      requestedLanguage: 'tr',
    );
    expect(read?.retryBlockedAt(now), isFalse);
  });

  test('bounded maintenance removes expired rows incrementally', () async {
    await store.writeContent(
      canonicalKey: 'poi:expired',
      requestedLanguage: 'en',
      status: PoiContentStatus.empty,
      expiresAt: 999,
    );
    await store.maintain(batchSize: 1);
    final read = await store.readContent(
      canonicalKey: 'poi:expired',
      requestedLanguage: 'en',
    );
    expect(read, isNull);
  });
}
