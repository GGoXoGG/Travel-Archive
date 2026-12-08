import '../geography/models/discovery_poi.dart';
import '../utils/search_normalizer.dart';
import 'location_service.dart';
import 'poi_kind_classifier.dart';

/// Ranks city exploration POIs into a curated subset.
class CityPoiRanker {
  static const int _defaultVisibleCount = 32;

  /// Dynamic visible count based on population.
  static int visibleCountForPopulation(int population) {
    if (population > 10000000) return 72; // megacities
    if (population > 5000000) return 60;
    if (population > 1000000) return 52;
    if (population > 500000) return 42;
    if (population > 100000) return 36;
    return _defaultVisibleCount;
  }

  static List<TripPoi> dedupe(List<TripPoi> pois) {
    final seenKeys = <String>{};
    final result = <TripPoi>[];

    for (final poi in pois) {
      final key = _dedupeKey(poi);
      if (seenKeys.add(key)) {
        result.add(poi);
      }
    }

    return result;
  }

  static List<TripPoi> rankForCity(
    List<TripPoi> pois, {
    required double cityLat,
    required double cityLon,
    required int population,
  }) {
    final ranked = List<TripPoi>.from(pois);
    final distMultiplier = _distancePenaltyMultiplier(population);
    ranked.sort((left, right) {
      final leftScore = _score(
        left,
        cityLat: cityLat,
        cityLon: cityLon,
        distMultiplier: distMultiplier,
      );
      final rightScore = _score(
        right,
        cityLat: cityLat,
        cityLon: cityLon,
        distMultiplier: distMultiplier,
      );
      if (leftScore != rightScore) {
        return rightScore.compareTo(leftScore);
      }

      if (left.rate != right.rate) {
        return right.rate.compareTo(left.rate);
      }

      final leftDistance = _distanceKm(
        left,
        cityLat: cityLat,
        cityLon: cityLon,
      );
      final rightDistance = _distanceKm(
        right,
        cityLat: cityLat,
        cityLon: cityLon,
      );
      return leftDistance.compareTo(rightDistance);
    });
    return ranked;
  }

  static List<TripPoi> visibleSubset(
    List<TripPoi> rankedPois, {
    int? population,
  }) {
    final count = population != null
        ? visibleCountForPopulation(population)
        : _defaultVisibleCount;
    if (rankedPois.length <= count) {
      return rankedPois;
    }
    return rankedPois.take(count).toList(growable: false);
  }

  // ── Private helpers ──

  /// Larger cities get a smaller distance penalty so distant
  /// landmarks (e.g. Asian side of Istanbul) aren't dropped.
  static double _distancePenaltyMultiplier(int population) {
    if (population > 10000000) return 0.5;
    if (population > 5000000) return 0.8;
    if (population > 1000000) return 1.2;
    return 2.5;
  }

  static double _score(
    TripPoi poi, {
    required double cityLat,
    required double cityLon,
    required double distMultiplier,
  }) {
    final popularityScore = poi.rate * 18.0;
    final categoryBoost = _categoryBoost(poi.kinds);
    final distancePenalty =
        _distanceKm(poi, cityLat: cityLat, cityLon: cityLon) * distMultiplier;
    return popularityScore + categoryBoost - distancePenalty;
  }

  static double _categoryBoost(String kinds) {
    final type = PoiKindClassifier.classify(kinds);
    switch (type) {
      case 'museum':
        return 34;
      case 'monument':
        return 30;
      case 'religious':
        return 22;
      case 'park':
        return 12;
      default:
        return 4;
    }
  }

  static double _distanceKm(
    TripPoi poi, {
    required double cityLat,
    required double cityLon,
  }) {
    return LocationService.distanceBetween(cityLat, cityLon, poi.lat, poi.lng) /
        1000.0;
  }

  static String _dedupeKey(TripPoi poi) {
    if (poi.xid.trim().isNotEmpty) {
      return 'xid:${poi.xid.trim()}';
    }

    final normalizedName = SearchNormalizer.normalize(poi.name);
    final latBucket = poi.lat.toStringAsFixed(4);
    final lonBucket = poi.lng.toStringAsFixed(4);
    return 'fallback:$normalizedName:$latBucket:$lonBucket';
  }
}
