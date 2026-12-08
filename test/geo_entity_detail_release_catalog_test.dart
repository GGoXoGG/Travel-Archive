import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/geography/vnext/geo_db_worker.dart';
import 'package:travel_archive/core/geography/vnext/geo_models.dart';
import 'package:path/path.dart' as p;

void main() {
  test(
    'the staged catalog resolves country and destination article identifiers',
    () async {
      final root = Directory.current.path;
      final worker = await GeoDbWorker.open(
        corePath: p.join(
          root,
          'android',
          'geo_seed',
          'src',
          'main',
          'assets',
          'geo_core.db',
        ),
        englishLocalePath: p.join(
          root,
          'android',
          'geo_seed',
          'src',
          'main',
          'assets',
          'geo_locale_en.db',
        ),
        currentLocalePath: p.join(
          root,
          'android',
          'geo_locale_tr',
          'src',
          'main',
          'assets',
          'geo_locale_tr.db',
        ),
      );
      addTearDown(worker.close);

      final country = await worker.loadEntityDetail(
        GeoEntityKind.country,
        'TR',
      );
      expect(country?.stableId, 'country:TR');
      expect(country?.displayName, 'Türkiye');
      expect(country?.wikidataQid, 'Q43');
      expect(country?.localeWikipedia?.pageId, 676);
      expect(country?.englishWikipedia?.pageId, 11125639);

      final destination = await worker.loadEntityDetail(
        GeoEntityKind.destination,
        'tr:istanbul',
      );
      expect(destination?.stableId, 'tr:istanbul');
      expect(destination?.displayName, 'İstanbul');
      expect(destination?.wikidataQid, 'Q406');
      expect(destination?.localeWikipedia?.pageId, 13855);
      expect(destination?.englishWikipedia?.pageId, 3391396);
    },
  );
}
