import 'dart:math' as math;

import 'location_service.dart';

class CityBoundingBox {
  final double latMin;
  final double latMax;
  final double lonMin;
  final double lonMax;
  final double delta;

  const CityBoundingBox({
    required this.latMin,
    required this.latMax,
    required this.lonMin,
    required this.lonMax,
    required this.delta,
  });
}

/// A rectangular cell within the city grid used for multi-fetch.
class GridCell {
  final double latMin;
  final double latMax;
  final double lonMin;
  final double lonMax;

  const GridCell({
    required this.latMin,
    required this.latMax,
    required this.lonMin,
    required this.lonMax,
  });
}

/// Builds a deterministic city exploration bounding box from the
/// catalog destination center and population.
///
/// For megacities (pop >5M), provides a grid of cells to ensure
/// geographic diversity across the entire city area.
class CityBboxService {
  /// Build the overall bounding box for a city.
  static CityBoundingBox build({
    required double lat,
    required double lon,
    required int population,
  }) {
    final delta = _deltaForPopulation(population);
    final latDelta = delta;
    final cosLat = math.cos(lat * math.pi / 180).abs();
    final lonDelta = delta / math.max(cosLat, 0.2);

    return CityBoundingBox(
      latMin: _clampLat(lat - latDelta),
      latMax: _clampLat(lat + latDelta),
      lonMin: _clampLon(lon - lonDelta),
      lonMax: _clampLon(lon + lonDelta),
      delta: delta,
    );
  }

  static CityBoundingBox expand(
    CityBoundingBox bbox, {
    required double factor,
  }) {
    final safeFactor = math.max(1.0, factor);
    final midLat = (bbox.latMin + bbox.latMax) / 2;
    final midLon = (bbox.lonMin + bbox.lonMax) / 2;
    final latHalfSpan = ((bbox.latMax - bbox.latMin) / 2) * safeFactor;
    final lonHalfSpan = ((bbox.lonMax - bbox.lonMin) / 2) * safeFactor;

    return CityBoundingBox(
      latMin: _clampLat(midLat - latHalfSpan),
      latMax: _clampLat(midLat + latHalfSpan),
      lonMin: _clampLon(midLon - lonHalfSpan),
      lonMax: _clampLon(midLon + lonHalfSpan),
      delta: bbox.delta * safeFactor,
    );
  }

  /// Split a city bbox into grid cells for multi-fetch.
  /// Megacities (pop >5M) → 2×2 grid (4 cells).
  /// Everyone else → 1 cell (the whole bbox).
  static List<GridCell> gridCells({
    required CityBoundingBox bbox,
    required int population,
  }) {
    if (population > 5000000) {
      // 2×2 grid for megacities
      final midLat = (bbox.latMin + bbox.latMax) / 2;
      final midLon = (bbox.lonMin + bbox.lonMax) / 2;
      return [
        GridCell(
          latMin: bbox.latMin,
          latMax: midLat,
          lonMin: bbox.lonMin,
          lonMax: midLon,
        ), // SW
        GridCell(
          latMin: bbox.latMin,
          latMax: midLat,
          lonMin: midLon,
          lonMax: bbox.lonMax,
        ), // SE
        GridCell(
          latMin: midLat,
          latMax: bbox.latMax,
          lonMin: bbox.lonMin,
          lonMax: midLon,
        ), // NW
        GridCell(
          latMin: midLat,
          latMax: bbox.latMax,
          lonMin: midLon,
          lonMax: bbox.lonMax,
        ), // NE
      ];
    }
    return [
      GridCell(
        latMin: bbox.latMin,
        latMax: bbox.latMax,
        lonMin: bbox.lonMin,
        lonMax: bbox.lonMax,
      ),
    ];
  }

  /// Maximum city radius in km. POIs outside this are filtered out.
  static double maxRadiusKm(int population) {
    if (population < 100000) return 6;
    if (population < 200000) return 8;
    if (population < 500000) return 12;
    if (population < 1000000) return 15;
    if (population < 3000000) return 20;
    if (population < 10000000) return 30;
    return 40; // megacities like Istanbul, Tokyo
  }

  /// Per-cell OTM fetch limit.
  static int limitPerCell(int population) {
    if (population > 5000000) return 60; // 4 cells × 60 = 240 raw
    if (population > 1000000) return 120;
    return 80;
  }

  /// OTM rate filter per population tier.
  static int rateFilter(int population) {
    if (population > 5000000) return 1; // megacities: include all rated POIs
    return 2;
  }

  /// Filter a list of POIs to only those within maxRadius of city center.
  static List<T> filterByRadius<T>({
    required List<T> pois,
    required double cityLat,
    required double cityLon,
    required int population,
    required double Function(T) latOf,
    required double Function(T) lonOf,
    double radiusMultiplier = 1.0,
  }) {
    final maxKm = maxRadiusKm(population) * math.max(1.0, radiusMultiplier);
    return pois.where((poi) {
      final d =
          LocationService.distanceBetween(
            cityLat,
            cityLon,
            latOf(poi),
            lonOf(poi),
          ) /
          1000.0;
      return d <= maxKm;
    }).toList();
  }

  // ── Private helpers ──

  static double _deltaForPopulation(int population) {
    if (population < 50000) return 0.02; // ~4.4 km
    if (population < 200000) return 0.04; // ~8.9 km
    if (population < 500000) return 0.06; // ~13 km
    if (population < 1000000) return 0.08; // ~18 km
    if (population < 3000000) return 0.12; // ~27 km
    if (population < 10000000) return 0.18; // ~40 km
    return 0.25; // ~55 km – megacities
  }

  static double _clampLat(double value) => value.clamp(-85.0, 85.0).toDouble();
  static double _clampLon(double value) =>
      value.clamp(-180.0, 180.0).toDouble();
}
