import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/geography/models/discovery_poi.dart';
import 'package:travel_archive/core/services/discovery_visibility_service.dart';

void main() {
  const service = DiscoveryVisibilityService();

  test('nearby discovery hides noisy low-quality POIs', () {
    final visible = service.filterNearbySurfacePois(
      const [
        TripPoi(
          xid: 'good_museum',
          name: 'City Museum',
          kinds: 'museums,cultural',
          rate: 3,
          lat: 41.01,
          lng: 28.98,
        ),
        TripPoi(
          xid: 'blank',
          name: '',
          kinds: 'interesting_places',
          rate: 7,
          lat: 41.01,
          lng: 28.98,
        ),
        TripPoi(
          xid: 'shop',
          name: 'Shop',
          kinds: 'shops',
          rate: 3,
          lat: 41.01,
          lng: 28.98,
        ),
        TripPoi(
          xid: 'low_rate',
          name: 'Minor Bench',
          kinds: 'other',
          rate: 0,
          lat: 41.01,
          lng: 28.98,
        ),
      ],
      userLat: 41.0082,
      userLon: 28.9784,
    );

    expect(visible.map((poi) => poi.xid), const ['good_museum']);
  });

  test('nearby discovery ranks strong cultural places before weaker ones', () {
    final visible = service.filterNearbySurfacePois(
      const [
        TripPoi(
          xid: 'monument',
          name: 'Historic Monument',
          kinds: 'monuments,historic',
          rate: 2,
          lat: 41.0084,
          lng: 28.9786,
        ),
        TripPoi(
          xid: 'world_heritage',
          name: 'Heritage Site',
          kinds: 'world_heritage,interesting_places',
          rate: 3,
          lat: 41.012,
          lng: 28.98,
        ),
      ],
      userLat: 41.0082,
      userLon: 28.9784,
    );

    expect(visible.first.xid, 'world_heritage');
  });
}
