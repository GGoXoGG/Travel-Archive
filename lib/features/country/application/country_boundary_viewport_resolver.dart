import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../../../core/utils/geojson_loader.dart';
import 'country_map_viewport_resolver.dart';
import 'country_surface_models.dart';

/// Country entry must be derived from the territorial outline, never from the
/// currently disclosed cities. Otherwise a sparse surface opens as a city map.
abstract final class CountryBoundaryViewportResolver {
  static Future<SurfaceBounds?> boundsFor(String countryCode) async {
    final normalized = countryCode.trim().toUpperCase();
    CountryPolygon? polygon;
    for (final item in await GeoJsonLoader.load()) {
      if (item.iso2 == normalized) {
        polygon = item;
        break;
      }
    }
    if (polygon == null) return null;
    // A country selection map should frame the populated mainland, not become
    // a distant territorial atlas because of a remote island or exclave. The
    // largest projected outer ring is deterministic and keeps Spain's
    // mainland and Turkey's primary landmass readable on first entry.
    final primaryRing = polygon.polygons.reduce((largest, candidate) {
      return _projectedArea(candidate) > _projectedArea(largest)
          ? candidate
          : largest;
    });
    final points = primaryRing;
    if (points.isEmpty) return null;
    return SurfaceBounds(
      minLat: points.map((point) => point.latitude).reduce(math.min),
      minLon: points.map((point) => point.longitude).reduce(math.min),
      maxLat: points.map((point) => point.latitude).reduce(math.max),
      maxLon: points.map((point) => point.longitude).reduce(math.max),
    );
  }

  static CountryMapViewportPlan entryPlan({required SurfaceBounds bounds}) {
    final latSpan = (bounds.maxLat - bounds.minLat).abs();
    final lonSpan = (bounds.maxLon - bounds.minLon).abs();
    final widestSpan = math.max(latSpan, lonSpan);
    final padding = math.max(0.12, widestSpan * 0.05);
    final padded = SurfaceBounds(
      minLat: (bounds.minLat - padding).clamp(-85.0, 85.0).toDouble(),
      minLon: (bounds.minLon - padding).clamp(-180.0, 180.0).toDouble(),
      maxLat: (bounds.maxLat + padding).clamp(-85.0, 85.0).toDouble(),
      maxLon: (bounds.maxLon + padding).clamp(-180.0, 180.0).toDouble(),
    );
    final initialZoom = switch (widestSpan) {
      // Bounds fitting remains authoritative. These higher caps merely stop
      // micro-countries such as Andorra, San Marino and Bahrain from being
      // clamped back to a regional/neighbor-country overview after MapLibre
      // has calculated an appropriately close territorial fit.
      <= 0.25 => 10.5,
      <= 0.75 => 9.5,
      <= 1.5 => 8.4,
      <= 3 => 7.2,
      <= 6 => 6.2,
      <= 12 => 5.55,
      // A 6–25° mainland (Turkey, Spain, etc.) should read as a country map,
      // not a distant regional atlas. The map screen still applies the
      // territorial bounds, so this cannot jump to a city-only camera.
      <= 25 => 5.45,
      <= 55 => 4.2,
      <= 110 => 3.45,
      // Continental-scale countries still need enough scale for their
      // destination dots to read as a discovery surface. The boundary fit
      // remains authoritative; this only relaxes its final zoom clamp.
      _ => 2.65,
    };
    return CountryMapViewportPlan(
      bounds: padded,
      minZoom: initialZoom - (widestSpan <= 1.5 ? 0.65 : 0.35),
      maxZoom: initialZoom,
    );
  }

  static double _projectedArea(List<LatLng> points) {
    if (points.length < 3) return 0;
    final meanLatitude =
        points
            .map((point) => point.latitude)
            .reduce((sum, latitude) => sum + latitude) /
        points.length;
    final longitudeScale = math.cos(meanLatitude * math.pi / 180);
    // Unwrap consecutive longitudes before the shoelace calculation. Without
    // this, a small ring crossing +/-180 is measured as a near-global shape
    // and can incorrectly win primary-mainland selection.
    final unwrappedLongitudes = <double>[points.first.longitude];
    for (var index = 1; index < points.length; index++) {
      var longitude = points[index].longitude;
      final previous = unwrappedLongitudes.last;
      while (longitude - previous > 180) {
        longitude -= 360;
      }
      while (longitude - previous < -180) {
        longitude += 360;
      }
      unwrappedLongitudes.add(longitude);
    }
    var twiceArea = 0.0;
    for (var index = 0; index < points.length; index++) {
      final current = points[index];
      final next = points[(index + 1) % points.length];
      final currentLongitude = unwrappedLongitudes[index];
      var nextLongitude = index + 1 < points.length
          ? unwrappedLongitudes[index + 1]
          : unwrappedLongitudes.first;
      while (nextLongitude - currentLongitude > 180) {
        nextLongitude -= 360;
      }
      while (nextLongitude - currentLongitude < -180) {
        nextLongitude += 360;
      }
      twiceArea +=
          currentLongitude * longitudeScale * next.latitude -
          nextLongitude * longitudeScale * current.latitude;
    }
    return twiceArea.abs() / 2;
  }
}
