import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/style/map_name_policy.dart';

void main() {
  test('normalizes every supported application map locale', () {
    const locales = <String>[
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
    ];
    for (final locale in locales) {
      expect(MapNamePolicy.normalizeLocale('$locale-REGION'), locale);
      expect(MapNamePolicy.providerExpression(locale)[1], <Object>[
        'get',
        'name:$locale',
      ]);
      expect(
        MapNamePolicy.providerName(<String, String>{
          'name:$locale': 'localized-$locale',
          'name': 'native',
          'name_en': 'english',
        }, locale),
        'localized-$locale',
      );
    }
    expect(MapNamePolicy.supportedLocales, locales.toSet());
  });

  test('provider fallback prefers native generic name before English', () {
    final expression = MapNamePolicy.providerExpression('it');
    expect(expression, <Object>[
      'coalesce',
      <Object>['get', 'name:it'],
      <Object>['get', 'name_it'],
      <Object>['get', 'name'],
      <Object>['get', 'name:en'],
      <Object>['get', 'name_en'],
    ]);
  });

  test('Travel Archive POIs never inherit provider names', () {
    expect(MapNamePolicy.memoryMapPoiName('  Museo  '), 'Museo');
    expect(MapNamePolicy.memoryMapPoiName(null), isEmpty);
  });
}
