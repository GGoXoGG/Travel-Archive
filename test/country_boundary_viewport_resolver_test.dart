import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/utils/geojson_loader.dart';
import 'package:travel_archive/features/country/application/country_boundary_viewport_resolver.dart';
import 'package:travel_archive/features/country/application/country_surface_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Russia entry viewport resolves to its Eurasian mainland', () async {
    final bounds = await CountryBoundaryViewportResolver.boundsFor('RU');

    expect(bounds, isNotNull);
    expect(bounds!.minLat, greaterThan(40));
    expect(bounds.maxLat, lessThan(80));
    expect(bounds.minLon, greaterThan(20));
    expect(bounds.maxLon, greaterThan(170));
    final centerLon = (bounds.minLon + bounds.maxLon) / 2;
    expect(centerLon, inInclusiveRange(90, 115));

    final plan = CountryBoundaryViewportResolver.entryPlan(bounds: bounds);
    expect(plan.centerLon, inInclusiveRange(90, 115));
    expect(plan.maxZoom, 2.65);
  });

  test('all bundled country entry bounds are finite and non-empty', () async {
    final codes = (await GeoJsonLoader.load())
        .map((country) => country.iso2)
        .toSet()
        .toList(growable: false);
    expect(codes.length, greaterThanOrEqualTo(175));

    for (final code in codes) {
      final bounds = await CountryBoundaryViewportResolver.boundsFor(code);
      expect(bounds, isNotNull, reason: code);
      expect(bounds!.minLat.isFinite, isTrue, reason: code);
      expect(bounds.minLon.isFinite, isTrue, reason: code);
      expect(bounds.maxLat, greaterThan(bounds.minLat), reason: code);
      expect(bounds.maxLon, greaterThan(bounds.minLon), reason: code);
      expect(bounds.minLat, greaterThanOrEqualTo(-90), reason: code);
      expect(bounds.maxLat, lessThanOrEqualTo(90), reason: code);
      expect(bounds.minLon, greaterThanOrEqualTo(-180), reason: code);
      expect(bounds.maxLon, lessThanOrEqualTo(180), reason: code);
    }
  });

  test('micro-country bounds are not clamped to a regional overview', () {
    const andorra = SurfaceBounds(
      minLat: 42.42,
      minLon: 1.41,
      maxLat: 42.66,
      maxLon: 1.79,
    );
    const sanMarino = SurfaceBounds(
      minLat: 43.89,
      minLon: 12.40,
      maxLat: 43.99,
      maxLon: 12.52,
    );

    expect(
      CountryBoundaryViewportResolver.entryPlan(bounds: andorra).maxZoom,
      greaterThanOrEqualTo(9),
    );
    expect(
      CountryBoundaryViewportResolver.entryPlan(bounds: sanMarino).maxZoom,
      greaterThanOrEqualTo(9),
    );
  });
}
