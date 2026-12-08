import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/geography/vnext/geo_models.dart';

import 'support/vnext_geo_package_fixture.dart';

void main() {
  test('entity metrics count every row independently of list limits', () async {
    final activation = await openVNextTestGeoActivation();
    try {
      final country = await activation.worker.loadEntityMetrics(
        GeoEntityKind.country,
        'TR',
      );
      final destination = await activation.worker.loadEntityMetrics(
        GeoEntityKind.destination,
        'istanbul',
      );

      expect(country.destinationCount, 2);
      expect(country.poiCount, 5);
      expect(destination.destinationCount, 0);
      expect(destination.poiCount, 4);
    } finally {
      await activation.worker.close();
    }
  });
}
