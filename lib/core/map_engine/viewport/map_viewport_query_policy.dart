import 'dart:math' as math;

import '../camera/map_camera_intent.dart';
import '../scene/map_scene.dart';

class MapViewportSample {
  final MapGeoPoint center;
  final double zoom;
  final DateTime timestamp;

  const MapViewportSample({
    required this.center,
    required this.zoom,
    required this.timestamp,
  });
}

enum MapViewportQueryDecision {
  disabled,
  unchanged,
  waitForIdle,
  showSearchThisArea,
  autoRefresh,
}

class MapViewportQueryPolicy {
  final MapSceneKind scene;
  final Duration debounce;
  final double minimumDistanceMeters;
  final double minimumZoomDelta;
  final bool automaticRefresh;

  const MapViewportQueryPolicy({
    required this.scene,
    required this.debounce,
    required this.minimumDistanceMeters,
    required this.minimumZoomDelta,
    required this.automaticRefresh,
  });

  const MapViewportQueryPolicy.country()
    : this(
        scene: MapSceneKind.country,
        debounce: Duration.zero,
        minimumDistanceMeters: double.infinity,
        minimumZoomDelta: double.infinity,
        automaticRefresh: false,
      );

  const MapViewportQueryPolicy.city()
    : this(
        scene: MapSceneKind.city,
        debounce: const Duration(milliseconds: 600),
        minimumDistanceMeters: 650,
        minimumZoomDelta: 0.65,
        automaticRefresh: false,
      );

  const MapViewportQueryPolicy.nearby()
    : this(
        scene: MapSceneKind.nearby,
        debounce: Duration.zero,
        minimumDistanceMeters: double.infinity,
        minimumZoomDelta: double.infinity,
        automaticRefresh: false,
      );

  factory MapViewportQueryPolicy.forScene(MapSceneKind scene) =>
      switch (scene) {
        MapSceneKind.country => const MapViewportQueryPolicy.country(),
        MapSceneKind.city => const MapViewportQueryPolicy.city(),
        MapSceneKind.nearby => const MapViewportQueryPolicy.nearby(),
      };

  MapViewportQueryDecision evaluate({
    required MapViewportSample? committed,
    required MapViewportSample current,
    required bool cameraIdle,
    required bool userGesture,
  }) {
    if (scene == MapSceneKind.country || scene == MapSceneKind.nearby) {
      return MapViewportQueryDecision.disabled;
    }
    if (!cameraIdle) return MapViewportQueryDecision.waitForIdle;
    if (committed == null) return MapViewportQueryDecision.autoRefresh;

    final age = current.timestamp.difference(committed.timestamp).abs();
    final distance = _distanceMeters(committed.center, current.center);
    final zoomDelta = (committed.zoom - current.zoom).abs();
    final meaningful =
        distance >= minimumDistanceMeters || zoomDelta >= minimumZoomDelta;
    if (!meaningful) return MapViewportQueryDecision.unchanged;
    if (age < debounce) return MapViewportQueryDecision.waitForIdle;
    if (automaticRefresh && !userGesture) {
      return MapViewportQueryDecision.autoRefresh;
    }
    return MapViewportQueryDecision.showSearchThisArea;
  }

  static double _distanceMeters(MapGeoPoint a, MapGeoPoint b) {
    const earthRadius = 6371000.0;
    final lat1 = _radians(a.latitude);
    final lat2 = _radians(b.latitude);
    final deltaLat = _radians(b.latitude - a.latitude);
    final deltaLon = _radians(b.longitude - a.longitude);
    final sinLat = math.sin(deltaLat / 2);
    final sinLon = math.sin(deltaLon / 2);
    final h =
        sinLat * sinLat + math.cos(lat1) * math.cos(lat2) * sinLon * sinLon;
    return 2 * earthRadius * math.asin(math.sqrt(h.clamp(0, 1)));
  }

  static double _radians(double degrees) => degrees * math.pi / 180;
}
