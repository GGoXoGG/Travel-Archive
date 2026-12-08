import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _source(String path) => File(path).readAsStringSync();

void main() {
  group('Patch 7 coğrafi erişilebilirlik sözleşmesi', () {
    test(
      'Atlas tarayıcısı mevcut ülke sağlayıcısını ve seçim geri çağrılarını kullanır',
      () {
        final browser = _source(
          'lib/features/globe/presentation/atlas_accessible_browser.dart',
        );
        expect(browser, contains('atlasCountriesProvider'));
        expect(browser, contains('onOpenCountry'));
        expect(browser, contains('onShowOnMap'));
        expect(browser, isNot(contains('http.')));
        expect(browser, isNot(contains('DaoProvider')));
      },
    );

    test(
      'Globe varsayılan kalır ve yerel ülke tarayıcısı isteğe bağlı açılır',
      () {
        final globe = _source(
          'lib/features/globe/presentation/globe3d_screen.dart',
        );
        expect(globe, contains('accessibleNavigation'));
        expect(globe, contains('AtlasAccessibleBrowser'));
        expect(globe, contains('a11yBrowseCountries'));
        // The accessible browser's map action is wired to the current Globe
        // command rather than the retired focusCoordinates helper.
        expect(globe, contains('_showCountryOnGlobe(country);'));
        expect(globe, contains('onTap: _openAccessibleCountryBrowser'));
        expect(globe, isNot(contains('if (accessibleNavigation)')));
        expect(globe, isNot(contains('BlockSemantics')));
        expect(globe, isNot(contains('else if (_firstFrameReady)')));
        expect(globe, contains('TickerMode.valuesOf(context).enabled'));
      },
    );

    test(
      'Country ve City yüzeyleri liste alternatifini ve harita özetini taşır',
      () {
        final country = _source(
          'lib/features/country/presentation/country_map_screen.dart',
        );
        final city = _travelMapSource();
        expect(country, contains('a11yBrowseList'));
        expect(country, contains('a11yMapViewHint'));
        expect(country, contains('value: semanticsValue'));
        expect(city, contains('a11yBrowseList'));
        expect(city, contains('mapAccessibleMapSurface'));
        expect(city, contains('a11yMapViewHint'));
        expect(city, contains('totalCount: filteredPois.length'));
      },
    );

    test('Nearby map seçimi erişilebilir tek-yer sahnesine taşınır', () {
      final nearby = _source(
        'lib/features/nearby/presentation/nearby_list_sheet.dart',
      );
      expect(nearby, contains('nearby-results-dock'));
      expect(nearby, contains('DraggableScrollableSheet'));
      expect(nearby, contains('nearby-poi-focus-stage'));
      expect(nearby, contains('Semantics('));
      expect(nearby, contains('nearby-compact-poi-'));
    });
  });
}

String _travelMapSource() {
  final files =
      Directory('lib/features/travel_place/presentation/map')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((left, right) => left.path.compareTo(right.path));
  return files.map((file) => file.readAsStringSync()).join('\n');
}
