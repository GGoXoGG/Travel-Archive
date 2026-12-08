import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../geography/models/discovery_poi.dart';
import 'location_service.dart';
import 'poi_kind_classifier.dart';

enum DiscoveryVisibility { surface, searchOnly, hidden }

@immutable
class DiscoveryVisibilityDecision {
  final DiscoveryVisibility visibility;
  final double score;
  final String type;

  const DiscoveryVisibilityDecision({
    required this.visibility,
    required this.score,
    required this.type,
  });

  bool get isSurface => visibility == DiscoveryVisibility.surface;
}

/// Shared visibility policy for discovery-style surfaces.
///
/// It mirrors the Country Surface contract at a POI level: high quality items
/// are surfaced, weaker but still useful candidates remain search-only, and
/// noisy utility/commercial records are hidden from editorial discovery.
class DiscoveryVisibilityService {
  static const double _surfaceThreshold = 66.0;
  static const double _searchOnlyThreshold = 42.0;

  const DiscoveryVisibilityService();

  DiscoveryVisibilityDecision evaluateNearbyPoi(
    TripPoi poi, {
    required double userLat,
    required double userLon,
    int radiusMeters = NearbyDiscoveryDefaults.radiusMeters,
  }) {
    final type = PoiKindClassifier.classify(poi.kinds);
    final name = poi.name.trim();
    if (name.isEmpty ||
        poi.xid.trim().isEmpty ||
        !_hasValidCoordinate(poi) ||
        _isNoisyKind(poi.kinds, type) ||
        _isGenericName(name)) {
      return DiscoveryVisibilityDecision(
        visibility: DiscoveryVisibility.hidden,
        score: -999,
        type: type,
      );
    }

    final distanceMeters = LocationService.distanceBetween(
      userLat,
      userLon,
      poi.lat,
      poi.lng,
    );
    if (distanceMeters > radiusMeters + 80) {
      return DiscoveryVisibilityDecision(
        visibility: DiscoveryVisibility.hidden,
        score: -999,
        type: type,
      );
    }

    final score =
        (math.max(poi.rate, 0) * 24.0) +
        _typeWeight(type) +
        _nameWeight(name) -
        ((distanceMeters / 1000.0) * 5.0);

    final visibility = score >= _surfaceThreshold
        ? DiscoveryVisibility.surface
        : score >= _searchOnlyThreshold
        ? DiscoveryVisibility.searchOnly
        : DiscoveryVisibility.hidden;

    return DiscoveryVisibilityDecision(
      visibility: visibility,
      score: score,
      type: type,
    );
  }

  List<TripPoi> filterNearbySurfacePois(
    Iterable<TripPoi> pois, {
    required double userLat,
    required double userLon,
    int radiusMeters = NearbyDiscoveryDefaults.radiusMeters,
  }) {
    final scored = <({TripPoi poi, DiscoveryVisibilityDecision decision})>[
      for (final poi in pois)
        (
          poi: poi,
          decision: evaluateNearbyPoi(
            poi,
            userLat: userLat,
            userLon: userLon,
            radiusMeters: radiusMeters,
          ),
        ),
    ];

    scored.removeWhere((item) => !item.decision.isSurface);
    scored.sort((left, right) {
      final scoreCompare = right.decision.score.compareTo(left.decision.score);
      if (scoreCompare != 0) return scoreCompare;
      if (left.poi.rate != right.poi.rate) {
        return right.poi.rate.compareTo(left.poi.rate);
      }
      final leftDistance = LocationService.distanceBetween(
        userLat,
        userLon,
        left.poi.lat,
        left.poi.lng,
      );
      final rightDistance = LocationService.distanceBetween(
        userLat,
        userLon,
        right.poi.lat,
        right.poi.lng,
      );
      return leftDistance.compareTo(rightDistance);
    });

    return scored.map((item) => item.poi).toList(growable: false);
  }

  static bool _hasValidCoordinate(TripPoi poi) {
    return poi.lat >= -90 &&
        poi.lat <= 90 &&
        poi.lng >= -180 &&
        poi.lng <= 180 &&
        (poi.lat.abs() > 0.000001 || poi.lng.abs() > 0.000001);
  }

  static bool _isNoisyKind(String kinds, String type) {
    if (type != 'other') return false;
    final normalized = kinds.toLowerCase();
    return normalized.contains('accomodations') ||
        normalized.contains('adult') ||
        normalized.contains('banks') ||
        normalized.contains('foods') ||
        normalized.contains('shops') ||
        normalized.contains('transport') ||
        normalized.contains('industrial') ||
        normalized.contains('parking') ||
        normalized.contains('toilets') ||
        normalized.contains('fuel') ||
        normalized.contains('pharmacy') ||
        normalized.contains('sport');
  }

  static bool _isGenericName(String name) {
    final normalized = name.trim().toLowerCase();
    if (normalized.length < 3) return true;
    if (RegExp(r'^\d+$').hasMatch(normalized)) return true;

    const blocked = <String>{
      'hotel',
      'restaurant',
      'cafe',
      'bar',
      'shop',
      'market',
      'parking',
      'toilet',
      'atm',
      'bank',
      'pharmacy',
      'gas station',
      'fuel',
    };
    return blocked.contains(normalized);
  }

  static double _typeWeight(String type) {
    return switch (type) {
      'heritage_site' => 34.0,
      'museum' => 26.0,
      'castle' => 24.0,
      'viewpoint' => 22.0,
      'arts_culture' => 20.0,
      'archaeological_site' => 19.0,
      'monument' => 17.0,
      'theatre' => 16.0,
      'religious' => 14.0,
      'public_square' => 12.0,
      'park' => 9.0,
      'activity' => 4.0,
      _ => -16.0,
    };
  }

  static double _nameWeight(String name) {
    final length = name.trim().length;
    if (length >= 8) return 4.0;
    if (length >= 4) return 1.5;
    return -8.0;
  }
}

class NearbyDiscoveryDefaults {
  static const int radiusMeters = 2200;
  static const int limit = 18;

  const NearbyDiscoveryDefaults._();
}
