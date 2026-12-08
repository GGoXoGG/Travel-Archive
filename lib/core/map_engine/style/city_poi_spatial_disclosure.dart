import 'dart:math' as math;
import '../poi_visuals/semantic_poi_visual_scale.dart';
import 'city_disclosure_scale.dart';

/// Immutable geography only: camera motion and personal state must not move
/// label thresholds. Native collision still decides whether a label fits.
class CityPoiSpatialCandidate {
  final String id;
  final double lat;
  final double lon;
  final int rank;

  const CityPoiSpatialCandidate({
    required this.id,
    required this.lat,
    required this.lon,
    required this.rank,
  });
}

abstract final class CityPoiSpatialDisclosure {
  static const double earliestLabelZoom = 9.5;
  static const double labelSeparationPixels = 120;
  // Upper bound; lower zooms use the actual smaller sprite footprint.
  static const double iconSeparationPixels = 40;

  static double iconSpacingAtZoom(double zoom) {
    double interpolate(List<(double, double)> stops) {
      if (zoom <= stops.first.$1) return stops.first.$2;
      for (var i = 1; i < stops.length; i++) {
        if (zoom <= stops[i].$1) {
          final a = stops[i - 1];
          final b = stops[i];
          return a.$2 + (b.$2 - a.$2) * (zoom - a.$1) / (b.$1 - a.$1);
        }
      }
      return stops.last.$2;
    }

    final scale = interpolate([
      (
        CityDisclosureScale.overviewSignalMinZoom,
        SemanticPoiVisualScale.cityDiscoveryOverviewGlyph,
      ),
      (
        CityDisclosureScale.neighborhoodMinZoom,
        SemanticPoiVisualScale.cityDiscoveryNeighborhoodGlyph,
      ),
      (
        CityDisclosureScale.detailMinZoom,
        SemanticPoiVisualScale.cityDiscoveryDetailGlyph,
      ),
      (18, SemanticPoiVisualScale.cityDiscoveryHighZoomGlyph),
    ]);
    final gutter = interpolate([(8.8, 3), (12, 2), (15.5, 2), (18, 1)]);
    // 52px sprite canvas * 0.6 City raster normalization, including alpha margin.
    return math.sqrt2 * (31.2 * scale + 2 * gutter) + 0.25;
  }

  static Map<String, double> iconMinZooms(
    Iterable<CityPoiSpatialCandidate> candidates,
  ) {
    final rows =
        candidates
            .where(
              (p) =>
                  p.id.trim().isNotEmpty &&
                  p.lat.isFinite &&
                  p.lon.isFinite &&
                  p.lat.abs() <= 90 &&
                  p.lon.abs() <= 180,
            )
            .toList()
          ..sort((a, b) {
            final rank = a.rank.compareTo(b.rank);
            return rank != 0 ? rank : a.id.compareTo(b.id);
          });
    final points = [for (final row in rows) _project(row)];
    final nearest = List<double>.filled(rows.length, double.infinity);
    final thresholds = <String, double>{};
    // A nested spatial hierarchy: previously admitted icons keep their place.
    // Only admitted neighbors reserve space, never invisible higher ranks.
    // Updating nearest distances on admission makes this O(n² + zoomSteps*n).
    for (final zoom in [8.8, for (double z = 9; z <= 24; z += 0.25) z]) {
      final separation = iconSpacingAtZoom(zoom) / (512 * math.pow(2, zoom));
      for (var i = 0; i < rows.length; i++) {
        if (thresholds.containsKey(rows[i].id) || nearest[i] < separation) {
          continue;
        }
        thresholds[rows[i].id] = zoom;
        for (var j = 0; j < rows.length; j++) {
          if (thresholds.containsKey(rows[j].id)) continue;
          nearest[j] = math.min(nearest[j], _distance(points[i], points[j]));
        }
      }
    }
    for (final row in rows) {
      thresholds.putIfAbsent(row.id, () => 24);
    }
    return Map.unmodifiable(thresholds);
  }

  static math.Point<double> _project(CityPoiSpatialCandidate row) {
    final lat = row.lat.clamp(-85.05112878, 85.05112878) * math.pi / 180;
    return math.Point(
      (row.lon + 180) / 360,
      (1 - math.log(math.tan(math.pi / 4 + lat / 2)) / math.pi) / 2,
    );
  }

  static double _distance(math.Point<double> a, math.Point<double> b) {
    final rawDx = (a.x - b.x).abs();
    final dx = math.min(rawDx, 1 - rawDx);
    final dy = a.y - b.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// O(n²), at most 170 catalog rows, once per changed City payload. Each
  /// local leader may label early even when its city-wide rank is low.
  /// Longitude wraps at the antimeridian; latitude uses Web Mercator limits.
  static Map<String, double> labelMinZooms(
    Iterable<CityPoiSpatialCandidate> candidates,
  ) => _minZooms(
    candidates,
    separation: labelSeparationPixels,
    earliest: earliestLabelZoom,
    latest: 18,
  );

  static Map<String, double> _minZooms(
    Iterable<CityPoiSpatialCandidate> candidates, {
    required double separation,
    required double earliest,
    required double latest,
  }) {
    final rows =
        candidates
            .where(
              (p) =>
                  p.id.trim().isNotEmpty &&
                  p.lat.isFinite &&
                  p.lon.isFinite &&
                  p.lat.abs() <= 90 &&
                  p.lon.abs() <= 180,
            )
            .toList()
          ..sort((a, b) {
            final rank = a.rank.compareTo(b.rank);
            return rank != 0 ? rank : a.id.compareTo(b.id);
          });
    final admitted = <math.Point<double>>[];
    final thresholds = <String, double>{};
    for (final row in rows) {
      final lat = row.lat.clamp(-85.05112878, 85.05112878) * math.pi / 180;
      final point = math.Point<double>(
        (row.lon + 180) / 360,
        (1 - math.log(math.tan(math.pi / 4 + lat / 2)) / math.pi) / 2,
      );
      var distance = double.infinity;
      for (final previous in admitted) {
        final rawDx = (point.x - previous.x).abs();
        final dx = math.min(rawDx, 1 - rawDx);
        final dy = point.y - previous.y;
        distance = math.min(distance, math.sqrt(dx * dx + dy * dy));
      }
      // Co-located rows are not made early-label leaders. They remain in the
      // full list and can always own the dedicated selected channel.
      final threshold = distance == double.infinity
          ? earliest
          : distance <= 0
          ? latest
          : (math.log(separation / (512 * distance)) / math.ln2).clamp(
              earliest,
              latest,
            );
      thresholds[row.id] = threshold;
      admitted.add(point);
    }
    return Map<String, double>.unmodifiable(thresholds);
  }
}
