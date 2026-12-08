import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/wikidata_service.dart';

void main() {
  group('WikidataService.extractLocalizedNamesFromTags', () {
    test(
      'prefers name:lang as primary and keeps other localized tags as aliases',
      () {
        final result = WikidataService.extractLocalizedNamesFromTags({
          'name:tr': 'Ayasofya',
          'official_name:tr': 'Ayasofya-i Kebir Cami-i Şerifi',
          'short_name:tr': 'Ayasofya Camii',
          'loc_name:tr': 'Ayasofya',
          'alt_name:tr': 'Hagia Sophia',
          'old_name:tr': 'Ayasofya Müzesi',
        }, 'tr');

        expect(result.primaryName, 'Ayasofya');
        expect(
          result.aliases,
          containsAll([
            'Ayasofya-i Kebir Cami-i Şerifi',
            'Ayasofya Camii',
            'Hagia Sophia',
            'Ayasofya Müzesi',
          ]),
        );
        expect(result.aliases, isNot(contains('Ayasofya')));
      },
    );

    test('falls back to official_name:lang when name:lang is missing', () {
      final result = WikidataService.extractLocalizedNamesFromTags({
        'official_name:de': 'Kölner Dom',
        'short_name:de': 'Dom',
      }, 'de');

      expect(result.primaryName, 'Kölner Dom');
      expect(result.aliases, contains('Dom'));
      expect(result.aliases, isNot(contains('Kölner Dom')));
    });

    test(
      'falls back to short_name:lang when stronger localized names are missing',
      () {
        final result = WikidataService.extractLocalizedNamesFromTags({
          'short_name:fr': 'Tour Eiffel',
          'alt_name:fr': 'La Tour Eiffel',
        }, 'fr');

        expect(result.primaryName, 'Tour Eiffel');
        expect(result.aliases, contains('La Tour Eiffel'));
      },
    );

    test('treats loc_name and old_name as aliases only', () {
      final result = WikidataService.extractLocalizedNamesFromTags({
        'loc_name:ja': '浅草寺',
        'old_name:ja': '金龍山浅草寺',
      }, 'ja');

      expect(result.primaryName, isNull);
      expect(result.aliases, ['浅草寺', '金龍山浅草寺']);
    });

    test('dedupes aliases using normalized form', () {
      final result = WikidataService.extractLocalizedNamesFromTags({
        'name:tr': 'Ayasofya',
        'official_name:tr': 'Ayasofya',
        'short_name:tr': 'AYASOFYA',
        'alt_name:tr': 'ayasofya',
      }, 'tr');

      expect(result.primaryName, 'Ayasofya');
      expect(result.aliases, isEmpty);
    });

    test('returns empty set for english locale', () {
      final result = WikidataService.extractLocalizedNamesFromTags({
        'name:en': 'Blue Mosque',
        'official_name:en': 'Sultan Ahmed Mosque',
      }, 'en');

      expect(result.primaryName, isNull);
      expect(result.aliases, isEmpty);
    });
  });
}
