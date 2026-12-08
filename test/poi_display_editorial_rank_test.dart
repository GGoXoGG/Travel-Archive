import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/place_map/application/poi_display_name_resolver.dart';

void main() {
  test('catalog editorial rank survives every personal-state projection', () {
    const resolver = PoiDisplayNameResolver();
    for (final status in <String>[
      'default',
      'visited',
      'planned',
      'wishlist',
    ]) {
      final displays = resolver.resolvePois(
        <Poi>[_poi(status)],
        languageCode: 'en',
        editorialRanks: const <String, int>{'poi-120': 120},
      );
      expect(displays.single.editorialRank, 120);
    }
  });
}

Poi _poi(String status) => Poi(
  id: 'poi-120',
  travelPlaceId: 'city',
  name: 'Editorial discovery',
  source: 'geo_vnext',
  hydrationState: 'hydrated',
  type: 'museum',
  status: status,
  lat: 39.92,
  lon: 32.85,
  isPredefined: true,
  isUserCreated: false,
);
