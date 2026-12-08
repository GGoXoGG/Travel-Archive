import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/geographic_content/geographic_content_repository.dart';
import 'package:travel_archive/core/geography/vnext/geo_models.dart';
import 'package:travel_archive/core/poi_content/poi_content_models.dart';
import 'package:travel_archive/core/poi_content/poi_content_store.dart';
import 'package:travel_archive/core/poi_content/wikimedia_commons_service.dart';
import 'package:travel_archive/core/services/wikipedia_service.dart';

void main() {
  test(
    'uses fixed locale page ID, then fixed English page ID fallback',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'memory-map-geographic-content-',
      );
      final store = PoiContentStore(
        pathOverride: '${directory.path}/geo_cache.db',
      );
      final commons = WikimediaCommonsService();
      addTearDown(() async {
        commons.dispose();
        await store.close();
        await directory.delete(recursive: true);
      });
      final requests = <String>[];
      final repository = GeographicContentRepository(
        store: store,
        commons: commons,
        detailLoader: (_, _) async => const GeoEntityDetailBase(
          kind: GeoEntityKind.destination,
          stableId: 'istanbul',
          displayName: 'İstanbul',
          wikidataQid: 'Q406',
          localeWikipedia: GeoWikipediaRoute(111),
          englishWikipedia: GeoWikipediaRoute(222),
        ),
        summaryLoader: ({required pageId, required languageCode}) async {
          requests.add('$languageCode:$pageId');
          if (languageCode == 'tr') return null;
          return const WikipediaSummary(
            languageCode: 'en',
            title: 'Istanbul',
            summary: 'A destination summary.',
            pageUrl: 'https://en.wikipedia.org/wiki/Istanbul',
          );
        },
        wikidataLoader: ({required wikidataId, required languageCode}) async =>
            null,
        heroTitleLoader:
            ({required wikidataQid, required languageCode}) async => null,
      );

      final result = await repository.load(
        kind: GeoEntityKind.destination,
        id: 'istanbul',
        locale: const Locale('tr'),
      );

      expect(requests, const ['tr:111', 'en:222']);
      expect(result.status, PoiContentStatus.ready);
      expect(
        result.content?.languageOrigin,
        PoiContentLanguageOrigin.englishFallback,
      );
      expect(result.content?.requestedLanguage, 'tr');
      expect(result.content?.resolvedLanguage, 'en');
      expect(result.content?.body, 'A destination summary.');
      expect(result.media, isEmpty);

      final cached = await repository.readCached(
        kind: GeoEntityKind.destination,
        id: 'istanbul',
        locale: const Locale('tr'),
      );
      expect(cached?.content?.body, 'A destination summary.');
    },
  );
}
