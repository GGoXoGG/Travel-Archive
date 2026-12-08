import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('country and destination guides are independent routes', () {
    final router = File('lib/app/router.dart').readAsStringSync();
    final country = File(
      'lib/features/country/presentation/country_screen.dart',
    ).readAsStringSync();
    final destination = File(
      'lib/features/travel_place/presentation/travel_place_screen.dart',
    ).readAsStringSync();
    final guide = File(
      'lib/features/geographic_info/presentation/'
      'geographic_information_screen.dart',
    ).readAsStringSync();

    expect(router, contains("path: '/country/:id/info'"));
    expect(
      router,
      contains("path: '/country/:id/destination/:destinationId/info'"),
    );
    expect(country, isNot(contains('GeographicHeroMedia(')));
    expect(country, isNot(contains('GeographicOverviewCard(')));
    expect(destination, isNot(contains('GeographicHeroMedia(')));
    expect(destination, contains('onPressed: _openPlaceInfo'));
    expect(destination, contains('GeoEntityTopBarAction('));
    expect(
      destination.indexOf('icon: Icons.info_outline_rounded'),
      lessThan(destination.indexOf('icon: Icons.add_location_alt_rounded')),
      reason: 'The guide stays visible while Add POI moves into overflow.',
    );
    expect(guide, contains('GeographicHeroMedia('));
    expect(guide, contains('GeographicOverviewCard('));
    expect(
      guide.indexOf('GeographicHeroMedia('),
      lessThan(guide.indexOf('editorialPageTitle')),
    );
  });
}
