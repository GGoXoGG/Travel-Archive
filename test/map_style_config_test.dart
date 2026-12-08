import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/map_style_config.dart';

void main() {
  group('MapStyleConfig', () {
    test('uses separated OpenFreeMap style URLs for light and dark themes', () {
      expect(
        MapStyleConfig.styleUrlFor(MapTheme.light),
        MapStyleConfig.memoryMapLibertyStyleAsset,
      );
      expect(
        MapStyleConfig.styleUrlFor(MapTheme.dark),
        MapStyleConfig.memoryMapDarkStyleAsset,
      );
    });

    test('does not mark dark theme as a placeholder', () {
      expect(MapStyleConfig.isPlaceholderTheme(MapTheme.light), isFalse);
      expect(MapStyleConfig.isPlaceholderTheme(MapTheme.dark), isFalse);
    });

    test('exposes the supported app label locale allowlist', () {
      expect(MapStyleConfig.supportedLabelLocales, {
        'de',
        'en',
        'es',
        'fr',
        'it',
        'ja',
        'ko',
        'pt',
        'ru',
        'tr',
        'zh',
      });
    });

    test('normalizes supported locale subtags', () {
      expect(MapStyleConfig.normalizeLabelLocale('tr-TR'), 'tr');
      expect(MapStyleConfig.normalizeLabelLocale('pt_BR'), 'pt');
      expect(MapStyleConfig.normalizeLabelLocale('ZH-hant'), 'zh');
      expect(MapStyleConfig.normalizeLabelLocale('it-IT'), 'it');
      expect(MapStyleConfig.normalizeLabelLocale('ru_RU'), 'ru');
    });

    test('falls back unsupported and empty locales to English', () {
      expect(MapStyleConfig.normalizeLabelLocale(null), 'en');
      expect(MapStyleConfig.normalizeLabelLocale(''), 'en');
      expect(MapStyleConfig.normalizeLabelLocale('system'), 'en');
      expect(MapStyleConfig.normalizeLabelLocale('ar'), 'en');
    });

    test('builds localized label expression in required fallback order', () {
      expect(MapStyleConfig.localizedLabelExpressionFor('tr-TR'), [
        'coalesce',
        ['get', 'name:tr'],
        ['get', 'name_tr'],
        ['get', 'name'],
        ['get', 'name:en'],
        ['get', 'name_en'],
      ]);
    });

    test('uses Italian and Russian fields without English normalization', () {
      expect(MapStyleConfig.localizedLabelExpressionFor('it'), [
        'coalesce',
        ['get', 'name:it'],
        ['get', 'name_it'],
        ['get', 'name'],
        ['get', 'name:en'],
        ['get', 'name_en'],
      ]);
      expect(
        MapStyleConfig.localizedLabelExpressionFor('ru').first,
        'coalesce',
      );
    });

    test('patches only symbol layers with existing text fields', () {
      final styleJson = <String, dynamic>{
        'version': 8,
        'layers': [
          {
            'id': 'place-label',
            'type': 'symbol',
            'layout': {
              'text-field': ['get', 'name'],
              'icon-image': 'dot',
            },
          },
          {
            'id': 'poi-icon',
            'type': 'symbol',
            'layout': {'icon-image': 'museum'},
          },
          {
            'id': 'water',
            'type': 'fill',
            'paint': {'fill-color': '#a0c8f0'},
          },
        ],
      };
      final originalTextField =
          (styleJson['layers'] as List).first['layout']['text-field'];

      final patched = MapStyleConfig.patchLocalizedStyleJson(
        styleJson,
        locale: 'fr-FR',
      );
      final patchedLayers = patched['layers'] as List;

      expect(patchedLayers.first['layout']['text-field'], [
        'coalesce',
        ['get', 'name:fr'],
        ['get', 'name_fr'],
        ['get', 'name'],
        ['get', 'name:en'],
        ['get', 'name_en'],
      ]);
      expect(patchedLayers[0]['layout']['icon-image'], 'dot');
      expect(patchedLayers[1]['layout'], {'icon-image': 'museum'});
      expect(patchedLayers[2]['paint'], {'fill-color': '#a0c8f0'});
      expect(
        (styleJson['layers'] as List).first['layout']['text-field'],
        same(originalTextField),
      );
    });

    test('encodes patched style JSON for MapLibre styleString usage', () {
      final encoded = MapStyleConfig.encodePatchedStyleJson({
        'version': 8,
        'layers': [
          {
            'id': 'country-label',
            'type': 'symbol',
            'layout': {
              'text-field': ['get', 'name'],
            },
          },
        ],
      }, locale: 'ko');

      final decoded = jsonDecode(encoded) as Map<String, dynamic>;
      expect(decoded['layers'].first['layout']['text-field'], [
        'coalesce',
        ['get', 'name:ko'],
        ['get', 'name_ko'],
        ['get', 'name'],
        ['get', 'name:en'],
        ['get', 'name_en'],
      ]);
    });

    test('identifies OpenFreeMap base POI symbol layers only', () {
      final styleJson = <String, dynamic>{
        'version': 8,
        'layers': [
          {
            'id': 'poi_r1',
            'type': 'symbol',
            'source': 'openmaptiles',
            'source-layer': 'poi',
            'layout': {
              'text-field': ['get', 'name'],
            },
          },
          {
            'id': 'highway-name-major',
            'type': 'symbol',
            'source': 'openmaptiles',
            'source-layer': 'transportation_name',
            'layout': {
              'text-field': ['get', 'name'],
            },
          },
          {
            'id': MapStyleConfig.basePoiCompanionPriorityLayerId,
            'type': 'symbol',
            'source': 'openmaptiles',
            'source-layer': 'poi',
            'layout': {
              'text-field': ['get', 'name'],
            },
          },
          {
            'id': 'custom-poi-label',
            'type': 'symbol',
            'source': 'memorymap',
            'source-layer': 'poi',
            'layout': {
              'text-field': ['get', 'name'],
            },
          },
          {
            'id': 'label_city',
            'type': 'symbol',
            'source': 'openmaptiles',
            'source-layer': 'place',
            'layout': {
              'text-field': ['get', 'name'],
            },
          },
          {'id': 'poi-fill', 'type': 'fill', 'source-layer': 'poi'},
        ],
      };

      expect(MapStyleConfig.basePoiSymbolLayerIds(styleJson), <String>[
        'poi_r1',
      ]);
      expect(
        MapStyleConfig.knownOpenFreeMapBasePoiSymbolLayerIds,
        containsAll(<String>['poi_r20', 'poi_r7', 'poi_r1', 'poi_transit']),
      );
      expect(
        MapStyleConfig.knownOpenFreeMapSettlementLabelLayerIds,
        contains('label_other'),
      );
    });
  });
}
