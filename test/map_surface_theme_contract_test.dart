import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nearby, country and city maps keep the light cartographic surface', () {
    final nearby = File(
      'lib/features/nearby/presentation/nearby_map_widget.dart',
    ).readAsStringSync();
    final country = File(
      'lib/features/country/presentation/country_map_screen.dart',
    ).readAsStringSync();
    final city = File(
      'lib/features/travel_place/presentation/map/travel_place_map_host.dart',
    ).readAsStringSync();

    expect(nearby, contains('const mapTheme = MapTheme.light'));
    expect(country, contains('const mapTheme = MapTheme.light'));
    expect(
      city,
      contains('static const MapTheme mapCityMapTheme = MapTheme.light'),
    );
    expect(
      city,
      isNot(contains('MapTheme _mapThemeFor(BuildContext context)')),
    );
  });
}
