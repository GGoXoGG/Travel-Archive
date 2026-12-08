import 'dart:ui';
import 'dart:math' as math;

import '../scene/map_scene.dart';

class MapGeoPoint {
  final double latitude;
  final double longitude;

  const MapGeoPoint(this.latitude, this.longitude);

  bool get isValid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  @override
  bool operator ==(Object other) =>
      other is MapGeoPoint && MapCameraEquivalence.points(this, other);

  @override
  int get hashCode => 0;
}

class MapGeoBounds {
  final MapGeoPoint southwest;
  final MapGeoPoint northeast;

  const MapGeoBounds({required this.southwest, required this.northeast});

  bool get isValid =>
      southwest.isValid &&
      northeast.isValid &&
      southwest.latitude <= northeast.latitude &&
      southwest.longitude <= northeast.longitude;

  MapGeoPoint get center => MapGeoPoint(
    (southwest.latitude + northeast.latitude) / 2,
    (southwest.longitude + northeast.longitude) / 2,
  );
}

class MapViewportInsets {
  final double left;
  final double top;
  final double right;
  final double bottom;

  const MapViewportInsets({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });

  static const zero = MapViewportInsets();

  MapViewportInsets sanitized() => MapViewportInsets(
    left: _positiveFinite(left),
    top: _positiveFinite(top),
    right: _positiveFinite(right),
    bottom: _positiveFinite(bottom),
  );

  static double _positiveFinite(double value) {
    if (!value.isFinite || value < 0) return 0;
    return value;
  }

  @override
  bool operator ==(Object other) =>
      other is MapViewportInsets && MapCameraEquivalence.insets(this, other);

  @override
  int get hashCode => 0;
}

class MapCameraSnapshot {
  final MapGeoPoint center;
  final double zoom;
  final double pitch;
  final double bearing;
  final MapViewportInsets insets;

  const MapCameraSnapshot({
    required this.center,
    required this.zoom,
    this.pitch = 0,
    this.bearing = 0,
    this.insets = MapViewportInsets.zero,
  });

  MapCameraSnapshot sanitized(MapScenePolicy policy) => MapCameraSnapshot(
    center: center.isValid ? center : const MapGeoPoint(0, 0),
    zoom: zoom.isFinite
        ? zoom.clamp(policy.minZoom, policy.maxZoom).toDouble()
        : policy.initialZoom,
    pitch: pitch.isFinite ? pitch.clamp(0, policy.maximumPitch).toDouble() : 0,
    bearing: bearing.isFinite ? _normalizeBearing(bearing) : 0,
    insets: insets.sanitized(),
  );

  static double _normalizeBearing(double bearing) {
    final normalized = bearing % 360;
    return normalized < 0 ? normalized + 360 : normalized;
  }

  @override
  bool operator ==(Object other) =>
      other is MapCameraSnapshot && MapCameraEquivalence.snapshots(this, other);

  @override
  int get hashCode => 0;
}

/// Renderer-scale camera equivalence. Sub-pixel/plugin round-trip noise is
/// deduplicated while user-visible movement remains distinct.
abstract final class MapCameraEquivalence {
  static const double coordinateEpsilon = 0.0000025; // ~0.28 m latitude.
  static const double zoomEpsilon = 0.0005;
  static const double pitchEpsilon = 0.02;
  static const double bearingEpsilon = 0.05;
  static const double insetEpsilon = 0.25;

  static bool points(MapGeoPoint left, MapGeoPoint right) =>
      (left.latitude - right.latitude).abs() <= coordinateEpsilon &&
      (left.longitude - right.longitude).abs() <= coordinateEpsilon;

  static bool insets(MapViewportInsets left, MapViewportInsets right) =>
      (left.left - right.left).abs() <= insetEpsilon &&
      (left.top - right.top).abs() <= insetEpsilon &&
      (left.right - right.right).abs() <= insetEpsilon &&
      (left.bottom - right.bottom).abs() <= insetEpsilon;

  static bool snapshots(MapCameraSnapshot left, MapCameraSnapshot right) =>
      points(left.center, right.center) &&
      (left.zoom - right.zoom).abs() <= zoomEpsilon &&
      (left.pitch - right.pitch).abs() <= pitchEpsilon &&
      _bearingDistance(left.bearing, right.bearing) <= bearingEpsilon &&
      insets(left.insets, right.insets);

  static double _bearingDistance(double left, double right) {
    final direct = (left - right).abs() % 360;
    return direct > 180 ? 360 - direct : direct;
  }
}

enum MapCameraIntentKind {
  fitCountry,
  selectCity,
  previewCity,
  descendToCity,
  returnToCountry,
  fitCity,
  focusPoi,
  focusCluster,
  showSearchResults,
  searchThisArea,
  followUser,
  followHeading,
  recenterUser,
  restoreScene,
  restoreSelection,
  flattenForSheet,
  enter3d,
  enter2d,
  resetOrientation,
  sheetChangedViewport,
  memoryPhotoPreviewReveal,
}

enum MapCameraPriority { background, automatic, explicit, critical }

enum MapCameraOrigin {
  userGesture,
  poiSelection,
  clusterExpansion,
  sceneTransition,
  locationFollow,
  restore,
  sheetLayout,
  orientationReset,
  programmaticNavigation,
  memoryPhotoPreviewReveal,
}

class MapCameraIntent {
  final MapCameraIntentKind kind;
  final MapSceneKind scene;
  final MapGeoPoint? target;
  final MapGeoBounds? bounds;
  final double? zoom;
  final double? pitch;
  final double? bearing;
  final MapViewportInsets insets;
  final Offset? screenScrollDelta;
  final String? entityId;
  final Duration? durationOverride;
  final MapCameraOrigin origin;

  const MapCameraIntent({
    required this.kind,
    required this.scene,
    this.target,
    this.bounds,
    this.zoom,
    this.pitch,
    this.bearing,
    this.insets = MapViewportInsets.zero,
    this.screenScrollDelta,
    this.entityId,
    this.durationOverride,
    required this.origin,
  });
}

class MapCameraCommandPlan {
  final MapCameraIntent intent;
  final MapCameraSnapshot target;
  final Duration duration;
  final MapCameraPriority priority;
  final bool animated;
  final bool cancelsOnGesture;
  final bool changesCamera;

  const MapCameraCommandPlan({
    required this.intent,
    required this.target,
    required this.duration,
    required this.priority,
    required this.animated,
    required this.cancelsOnGesture,
    this.changesCamera = true,
  });

  /// Commands are deliberately compared by their rendered result rather than
  /// by request time.  A rebuild can legitimately request the same selected
  /// POI camera several times; sending each request over the platform channel
  /// would restart the visible animation and make the camera fight the user.
  bool isEquivalentTo(MapCameraCommandPlan other) {
    return MapCameraEquivalence.snapshots(target, other.target) &&
        duration == other.duration &&
        priority == other.priority &&
        animated == other.animated &&
        cancelsOnGesture == other.cancelsOnGesture &&
        changesCamera == other.changesCamera &&
        intent.kind == other.intent.kind &&
        intent.origin == other.intent.origin &&
        intent.scene == other.intent.scene &&
        intent.entityId == other.intent.entityId &&
        intent.screenScrollDelta == other.intent.screenScrollDelta;
  }
}

abstract final class MapCameraPlanner {
  static MapCameraCommandPlan plan({
    required MapCameraIntent intent,
    required MapCameraSnapshot current,
    required MapScenePolicy policy,
    required bool reduceMotion,
    required bool lowCapability,
    required bool twoDimensional,
  }) {
    final effectivePolicy = lowCapability
        ? policy.constrainedForLowCapability()
        : policy;
    final targetPoint =
        intent.target ?? intent.bounds?.center ?? current.center;
    final targetZoom = _zoomFor(intent, current);
    final targetPitch = _pitchFor(
      intent,
      current,
      effectivePolicy,
      reduceMotion: reduceMotion,
      lowCapability: lowCapability,
      twoDimensional: twoDimensional,
    );
    final targetBearing = _bearingFor(intent, current);
    final duration = reduceMotion
        ? Duration.zero
        : intent.durationOverride ??
              _distanceAwareDuration(
                _durationFor(intent.kind, lowCapability: lowCapability),
                current: current,
                targetPoint: targetPoint,
                targetZoom: targetZoom,
                targetPitch: targetPitch,
              );

    return MapCameraCommandPlan(
      intent: intent,
      target: MapCameraSnapshot(
        center: targetPoint,
        zoom: targetZoom,
        pitch: targetPitch,
        bearing: targetBearing,
        insets: intent.insets,
      ).sanitized(effectivePolicy),
      duration: duration,
      priority: _priorityFor(intent.kind),
      animated: duration > Duration.zero,
      cancelsOnGesture: _cancelsOnGesture(intent.kind),
      changesCamera: intent.kind != MapCameraIntentKind.searchThisArea,
    );
  }

  static double _zoomFor(MapCameraIntent intent, MapCameraSnapshot current) {
    if (intent.zoom != null) return intent.zoom!;
    return switch (intent.kind) {
      MapCameraIntentKind.fitCountry ||
      MapCameraIntentKind.fitCity ||
      MapCameraIntentKind.showSearchResults => current.zoom,
      MapCameraIntentKind.selectCity => 7.4,
      MapCameraIntentKind.previewCity => 9.5,
      MapCameraIntentKind.descendToCity => 12.6,
      MapCameraIntentKind.focusPoi => current.zoom < 15.5 ? 15.5 : current.zoom,
      MapCameraIntentKind.focusCluster => current.zoom + 1.4,
      MapCameraIntentKind.followUser => 15,
      MapCameraIntentKind.followHeading => 16,
      MapCameraIntentKind.recenterUser => current.zoom < 15 ? 15 : current.zoom,
      _ => current.zoom,
    };
  }

  static double _pitchFor(
    MapCameraIntent intent,
    MapCameraSnapshot current,
    MapScenePolicy policy, {
    required bool reduceMotion,
    required bool lowCapability,
    required bool twoDimensional,
  }) {
    if (intent.pitch != null) return intent.pitch!;
    if (reduceMotion ||
        twoDimensional ||
        policy.scene == MapSceneKind.country) {
      return 0;
    }
    return switch (intent.kind) {
      MapCameraIntentKind.enter2d || MapCameraIntentKind.returnToCountry => 0,
      MapCameraIntentKind.flattenForSheet => lowCapability ? 0 : 12,
      MapCameraIntentKind.previewCity => lowCapability ? 0 : 18,
      MapCameraIntentKind.descendToCity => lowCapability ? 24 : 42,
      MapCameraIntentKind.focusPoi => lowCapability ? 28 : 48,
      MapCameraIntentKind.focusCluster => lowCapability ? 16 : 24,
      MapCameraIntentKind.followUser => lowCapability ? 24 : 36,
      MapCameraIntentKind.followHeading => lowCapability ? 30 : 52,
      MapCameraIntentKind.enter3d => policy.pitchForZoom(
        intent.zoom ?? current.zoom,
        twoDimensional: false,
        reduceMotion: false,
        allowThreeDimensional: true,
      ),
      _ => current.pitch.clamp(0, policy.maximumPitch).toDouble(),
    };
  }

  static double _bearingFor(MapCameraIntent intent, MapCameraSnapshot current) {
    if (intent.bearing != null) return intent.bearing!;
    return switch (intent.kind) {
      MapCameraIntentKind.fitCountry ||
      MapCameraIntentKind.selectCity ||
      MapCameraIntentKind.previewCity ||
      MapCameraIntentKind.descendToCity ||
      MapCameraIntentKind.returnToCountry ||
      MapCameraIntentKind.enter2d ||
      MapCameraIntentKind.resetOrientation ||
      MapCameraIntentKind.recenterUser => 0,
      _ => current.bearing,
    };
  }

  static Duration _durationFor(
    MapCameraIntentKind kind, {
    required bool lowCapability,
  }) {
    final milliseconds = switch (kind) {
      MapCameraIntentKind.searchThisArea => 0,
      MapCameraIntentKind.restoreScene ||
      MapCameraIntentKind.restoreSelection => 140,
      MapCameraIntentKind.memoryPhotoPreviewReveal => 160,
      MapCameraIntentKind.descendToCity => 360,
      MapCameraIntentKind.returnToCountry => 300,
      MapCameraIntentKind.fitCountry ||
      MapCameraIntentKind.fitCity ||
      MapCameraIntentKind.showSearchResults => 280,
      MapCameraIntentKind.focusPoi || MapCameraIntentKind.focusCluster => 220,
      MapCameraIntentKind.followUser ||
      MapCameraIntentKind.followHeading ||
      MapCameraIntentKind.recenterUser => 180,
      MapCameraIntentKind.flattenForSheet ||
      MapCameraIntentKind.enter2d ||
      MapCameraIntentKind.enter3d => 180,
      MapCameraIntentKind.resetOrientation ||
      MapCameraIntentKind.sheetChangedViewport => 180,
      _ => 240,
    };
    return Duration(
      milliseconds: lowCapability
          ? (milliseconds * 0.72).round()
          : milliseconds,
    );
  }

  /// Native MapLibre camera APIs accept a duration rather than a Flutter
  /// spring. Scale that duration by the actual visual distance so a tiny POI
  /// correction does not feel as heavy as a country-to-city descent.
  static Duration _distanceAwareDuration(
    Duration base, {
    required MapCameraSnapshot current,
    required MapGeoPoint targetPoint,
    required double targetZoom,
    required double targetPitch,
  }) {
    if (base == Duration.zero) return base;
    final latitudeTravel = targetPoint.latitude - current.center.latitude;
    final longitudeScale = math.cos(current.center.latitude * math.pi / 180);
    final longitudeTravel =
        (targetPoint.longitude - current.center.longitude) * longitudeScale;
    final geographicTravel = math.sqrt(
      latitudeTravel * latitudeTravel + longitudeTravel * longitudeTravel,
    );
    final zoomTravel = (targetZoom - current.zoom).abs();
    final pitchTravel = (targetPitch - current.pitch).abs();
    final travelScore =
        (zoomTravel / 5 + pitchTravel / 90 + geographicTravel.clamp(0, 20) / 20)
            .clamp(0.0, 1.0);
    final scale = 0.82 + 0.38 * travelScore;
    return Duration(microseconds: (base.inMicroseconds * scale).round());
  }

  static MapCameraPriority _priorityFor(MapCameraIntentKind kind) {
    return switch (kind) {
      MapCameraIntentKind.restoreScene ||
      MapCameraIntentKind.showSearchResults ||
      MapCameraIntentKind.fitCountry ||
      MapCameraIntentKind.fitCity => MapCameraPriority.automatic,
      MapCameraIntentKind.memoryPhotoPreviewReveal =>
        MapCameraPriority.automatic,
      MapCameraIntentKind.searchThisArea => MapCameraPriority.background,
      MapCameraIntentKind.focusPoi ||
      MapCameraIntentKind.followHeading ||
      MapCameraIntentKind.restoreSelection ||
      MapCameraIntentKind.flattenForSheet => MapCameraPriority.critical,
      _ => MapCameraPriority.explicit,
    };
  }

  static bool _cancelsOnGesture(MapCameraIntentKind kind) {
    return switch (kind) {
      MapCameraIntentKind.flattenForSheet => false,
      _ => true,
    };
  }
}
