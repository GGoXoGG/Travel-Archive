import 'dart:math' as math;

import '../../services/city_bbox_service.dart';
import '../camera/map_camera_intent.dart';
import '../style/city_disclosure_scale.dart';

enum CityInitialFrameReason { localCorePois, populationFallback }

enum CityInitialFramePaddingPolicy { cityChrome }

/// One entry-path-independent semantic target for a City scene.
class CityInitialFrame {
  final MapGeoBounds? geographicBounds;
  final MapGeoPoint targetCenter;
  final double targetZoom;
  final double minZoom;
  final double maxZoom;
  final CityInitialFramePaddingPolicy paddingPolicy;
  final CityInitialFrameReason framingReason;
  final int representativePointCount;

  const CityInitialFrame({
    required this.geographicBounds,
    required this.targetCenter,
    required this.targetZoom,
    required this.minZoom,
    required this.maxZoom,
    required this.paddingPolicy,
    required this.framingReason,
    required this.representativePointCount,
  });
}

abstract final class CityInitialFramingPolicy {
  /// The immutable catalog is relevance ordered. Every entry path uses the
  /// same bounded, local prefix after applying the catalog's population-aware
  /// City radius. Outlying destination POIs remain source/search members but
  /// cannot redefine City identity or force an excessively wide entry zoom.
  static const int representativePointLimit = 32;

  static CityInitialFrame resolve({
    required MapGeoPoint cityCenter,
    required Iterable<MapGeoPoint> contentPoints,
    required int population,
    required bool administrativeRegion,
  }) {
    final authoritativeCenter = cityCenter.isValid
        ? cityCenter
        : const MapGeoPoint(0, 0);
    final coreRadiusKm = CityBboxService.maxRadiusKm(population);
    final representative = contentPoints
        .where((point) => point.isValid)
        .where(
          (point) => _distanceKm(authoritativeCenter, point) <= coreRadiusKm,
        )
        .take(representativePointLimit)
        .toList(growable: false);
    final targetZoom = _targetZoom(
      cityCenter: authoritativeCenter,
      contentPoints: representative,
      population: population,
      administrativeRegion: administrativeRegion,
    );
    if (representative.length < 2) {
      return CityInitialFrame(
        geographicBounds: null,
        targetCenter: authoritativeCenter,
        targetZoom: targetZoom,
        minZoom: math.max(10.8, targetZoom - 0.4),
        maxZoom: math.min(13.9, targetZoom + 0.5),
        paddingPolicy: CityInitialFramePaddingPolicy.cityChrome,
        framingReason: CityInitialFrameReason.populationFallback,
        representativePointCount: representative.length,
      );
    }

    // Bounds describe the local framing spread for diagnostics/future camera
    // fitting. Include the authoritative center so the semantic bounds can
    // never describe an unrelated POI-only district.
    final framingPoints = <MapGeoPoint>[authoritativeCenter, ...representative];
    var minLat = framingPoints.first.latitude;
    var maxLat = minLat;
    var minLon = framingPoints.first.longitude;
    var maxLon = minLon;
    for (final point in framingPoints.skip(1)) {
      minLat = math.min(minLat, point.latitude);
      maxLat = math.max(maxLat, point.latitude);
      minLon = math.min(minLon, point.longitude);
      maxLon = math.max(maxLon, point.longitude);
    }
    final latSpan = math.max(0.01, maxLat - minLat);
    final lonSpan = math.max(0.01, maxLon - minLon);
    final latPadding = (latSpan * 0.24).clamp(0.008, 0.08).toDouble();
    final lonPadding = (lonSpan * 0.24).clamp(0.008, 0.10).toDouble();
    final bounds = MapGeoBounds(
      southwest: MapGeoPoint(
        (minLat - latPadding).clamp(-85.0, 85.0).toDouble(),
        (minLon - lonPadding).clamp(-180.0, 180.0).toDouble(),
      ),
      northeast: MapGeoPoint(
        (maxLat + latPadding).clamp(-85.0, 85.0).toDouble(),
        (maxLon + lonPadding).clamp(-180.0, 180.0).toDouble(),
      ),
    );
    return CityInitialFrame(
      geographicBounds: bounds,
      targetCenter: authoritativeCenter,
      targetZoom: targetZoom,
      minZoom: math.max(11.0, targetZoom - 0.45),
      maxZoom: math.min(14.05, targetZoom + 0.45),
      paddingPolicy: CityInitialFramePaddingPolicy.cityChrome,
      framingReason: CityInitialFrameReason.localCorePois,
      representativePointCount: representative.length,
    );
  }

  static double targetZoom({
    required MapGeoPoint cityCenter,
    required Iterable<MapGeoPoint> contentPoints,
    required int population,
    required bool administrativeRegion,
  }) => resolve(
    cityCenter: cityCenter,
    contentPoints: contentPoints,
    population: population,
    administrativeRegion: administrativeRegion,
  ).targetZoom;

  static double _targetZoom({
    required MapGeoPoint cityCenter,
    required List<MapGeoPoint> contentPoints,
    required int population,
    required bool administrativeRegion,
  }) {
    if (contentPoints.length >= 2) {
      var minLat = contentPoints.first.latitude;
      var maxLat = minLat;
      var minLon = contentPoints.first.longitude;
      var maxLon = minLon;
      for (final point in contentPoints.skip(1)) {
        minLat = math.min(minLat, point.latitude);
        maxLat = math.max(maxLat, point.latitude);
        minLon = math.min(minLon, point.longitude);
        maxLon = math.max(maxLon, point.longitude);
      }
      final latitudeMeters = (maxLat - minLat) * 111320;
      final longitudeMeters =
          (maxLon - minLon) *
          111320 *
          math.max(0.1, math.cos(cityCenter.latitude * math.pi / 180).abs());
      final spanMeters = math.max(
        1200.0,
        math.max(latitudeMeters, longitudeMeters),
      );
      final zoom =
          math.log(40075016.686 * 330 * 0.65 / (256 * spanMeters)) / math.ln2;
      return math.max(
        CityDisclosureScale.initialCityMinZoom,
        zoom
            .clamp(
              administrativeRegion ? 11.6 : 11.9,
              administrativeRegion ? 13.1 : 13.6,
            )
            .toDouble(),
      );
    }
    if (administrativeRegion) {
      if (population >= 5000000) {
        return CityDisclosureScale.initialCityMinZoom;
      }
      if (population >= 1000000) return 12.3;
      if (population >= 200000) return 12.5;
      return 12.7;
    }
    if (population >= 10000000) return 12.4;
    if (population >= 5000000) return 12.6;
    if (population >= 1000000) return 12.8;
    if (population >= 500000) return 13.0;
    if (population >= 100000) return 13.2;
    return 13.4;
  }

  static double _distanceKm(MapGeoPoint left, MapGeoPoint right) {
    const earthRadiusKm = 6371.0088;
    final lat1 = left.latitude * math.pi / 180;
    final lat2 = right.latitude * math.pi / 180;
    final deltaLat = lat2 - lat1;
    final deltaLon = (right.longitude - left.longitude) * math.pi / 180;
    final sinLat = math.sin(deltaLat / 2);
    final sinLon = math.sin(deltaLon / 2);
    final a =
        sinLat * sinLat + math.cos(lat1) * math.cos(lat2) * sinLon * sinLon;
    return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}
