import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../../core/map_engine/native_annotations/app_map_feature_geojson_builder.dart';
import '../../../../core/services/location_service.dart';
import '../../../place_map/domain/poi_display.dart';
import 'travel_place_map_basics.dart';

/// Boundary geometries are not available for every materialized city. This
/// documented 35 km fallback radius preserves city context until a boundary
/// resolver can provide a tighter answer; it never silently teleports to an
/// unrelated live or stale location.
const travelPlaceCityContextFallbackRadiusMeters = 35000.0;

bool travelMapLocationIsWithinCityContext({
  required double placeLatitude,
  required double placeLongitude,
  required double locationLatitude,
  required double locationLongitude,
  double radiusMeters = travelPlaceCityContextFallbackRadiusMeters,
}) {
  if (!placeLatitude.isFinite ||
      !placeLongitude.isFinite ||
      !locationLatitude.isFinite ||
      !locationLongitude.isFinite ||
      !radiusMeters.isFinite ||
      radiusMeters <= 0) {
    return false;
  }
  return LocationService.distanceBetween(
        placeLatitude,
        placeLongitude,
        locationLatitude,
        locationLongitude,
      ) <=
      radiusMeters;
}

mgl.LatLng travelMapLatLngFromCoordinates({
  required double lat,
  required double lon,
}) {
  return mgl.LatLng(lat, lon);
}

mgl.LatLngBounds travelMapBoundsFromCoordinates({
  required double minLat,
  required double minLon,
  required double maxLat,
  required double maxLon,
}) {
  return mgl.LatLngBounds(
    southwest: travelMapLatLngFromCoordinates(lat: minLat, lon: minLon),
    northeast: travelMapLatLngFromCoordinates(lat: maxLat, lon: maxLon),
  );
}

mgl.LatLng travelMapCenterForBounds(mgl.LatLngBounds bounds) {
  return travelMapLatLngFromCoordinates(
    lat: (bounds.southwest.latitude + bounds.northeast.latitude) / 2,
    lon: (bounds.southwest.longitude + bounds.northeast.longitude) / 2,
  );
}

mgl.CameraPosition travelMapCameraPositionWithCityPitch({
  required mgl.LatLng target,
  required double zoom,
}) {
  return mgl.CameraPosition(
    target: target,
    zoom: zoom,
    tilt: travelPlaceMapCityPitch,
  );
}

class TravelMapNativeScreenHitCandidate {
  final String appId;
  final math.Point<double> screenPoint;

  const TravelMapNativeScreenHitCandidate({
    required this.appId,
    required this.screenPoint,
  });
}

class TravelMapNativeTapCoordinateVariant {
  final String coordinateSpace;
  final math.Point<double> point;
  final double rectRadius;
  final double coordinateScale;

  const TravelMapNativeTapCoordinateVariant({
    required this.coordinateSpace,
    required this.point,
    required this.rectRadius,
    required this.coordinateScale,
  });
}

List<TravelMapNativeTapCoordinateVariant> travelMapNativeTapCoordinateVariants({
  required math.Point<double> tapPoint,
  required double devicePixelRatio,
  Size? mapSize,
  Offset? mapGlobalOrigin,
  math.Point<double>? projectedLatLngPoint,
  double rectRadius = travelPlaceMapNativeTapQueryRadius,
}) {
  final dpr = devicePixelRatio.isFinite && devicePixelRatio > 0
      ? devicePixelRatio
      : 1.0;
  final variants = <TravelMapNativeTapCoordinateVariant>[];

  void addVariant({
    required String coordinateSpace,
    required math.Point<double> point,
    required double radius,
    required double coordinateScale,
  }) {
    if (!point.x.isFinite || !point.y.isFinite) return;
    if (!radius.isFinite || radius <= 0) return;
    if (!coordinateScale.isFinite || coordinateScale <= 0) return;
    final alreadyCovered = variants.any(
      (variant) =>
          variant.coordinateSpace == coordinateSpace ||
          (travelMapScreenDistance(variant.point, point) < 0.5 &&
              (variant.coordinateScale - coordinateScale).abs() < 0.001),
    );
    if (alreadyCovered) return;
    variants.add(
      TravelMapNativeTapCoordinateVariant(
        coordinateSpace: coordinateSpace,
        point: point,
        rectRadius: radius,
        coordinateScale: coordinateScale,
      ),
    );
  }

  void addScaledFamily(String prefix, math.Point<double> point) {
    addVariant(
      coordinateSpace: prefix,
      point: point,
      radius: rectRadius,
      coordinateScale: 1,
    );
    if (dpr == 1.0) return;
    addVariant(
      coordinateSpace: '$prefix*dpr',
      point: math.Point<double>(point.x * dpr, point.y * dpr),
      radius: rectRadius * dpr,
      coordinateScale: dpr,
    );
    addVariant(
      coordinateSpace: '$prefix/dpr',
      point: math.Point<double>(point.x / dpr, point.y / dpr),
      radius: rectRadius,
      coordinateScale: 1,
    );
  }

  addScaledFamily('raw-logical', tapPoint);

  final origin = mapGlobalOrigin;
  if (origin != null && (origin.dx.abs() > 0.5 || origin.dy.abs() > 0.5)) {
    final corrected = math.Point<double>(
      tapPoint.x - origin.dx,
      tapPoint.y - origin.dy,
    );
    if (_travelMapPointWithinLooseMapBounds(corrected, mapSize)) {
      addScaledFamily('map-local-corrected', corrected);
    }
  }

  if (projectedLatLngPoint != null) {
    addScaledFamily('projected-latlng', projectedLatLngPoint);
  }

  return List<TravelMapNativeTapCoordinateVariant>.unmodifiable(variants);
}

bool _travelMapPointWithinLooseMapBounds(math.Point<double> point, Size? size) {
  if (size == null) return true;
  const padding = 128.0;
  return point.x >= -padding &&
      point.y >= -padding &&
      point.x <= size.width + padding &&
      point.y <= size.height + padding;
}

bool travelMapScreenPointInsideMapViewport(
  math.Point<double> point,
  Size? size,
) {
  if (size == null) return true;
  return point.x >= 0 &&
      point.y >= 0 &&
      point.x <= size.width &&
      point.y <= size.height;
}

class TravelMapNativeScreenHitResult {
  final String appId;
  final double distance;
  final String coordinateSpace;

  const TravelMapNativeScreenHitResult({
    required this.appId,
    required this.distance,
    required this.coordinateSpace,
  });
}

class TravelMapNativeScreenHitSearchResult {
  final TravelMapNativeScreenHitResult? hit;
  final TravelMapNativeScreenHitResult? closest;
  final TravelMapNativeScreenHitResult? secondClosest;
  final double radius;
  final double hardCap;
  final double ambiguousGap;
  final double ambiguousRatio;
  final String reason;

  const TravelMapNativeScreenHitSearchResult({
    required this.hit,
    required this.closest,
    required this.secondClosest,
    required this.radius,
    required this.hardCap,
    required this.ambiguousGap,
    required this.ambiguousRatio,
    required this.reason,
  });

  bool get selected => hit != null;
}

TravelMapNativeScreenHitSearchResult
travelMapNearestNativePoiHitCandidateSearch({
  required Iterable<TravelMapNativeTapCoordinateVariant> tapVariants,
  required Iterable<TravelMapNativeScreenHitCandidate> candidates,
  double radius = travelPlaceMapNativeNearestTapRadius,
  double hardCap = travelPlaceMapNativeNearestHardCap,
  double ambiguousGap = travelPlaceMapNativeNearestAmbiguousGap,
  double ambiguousRatio = travelPlaceMapNativeNearestAmbiguousRatio,
  double devicePixelRatio = 1,
}) {
  final bestByAppId = <String, TravelMapNativeScreenHitResult>{};
  final effectiveRadius = math.min(
    radius.isFinite ? radius : 0,
    hardCap.isFinite ? hardCap : 0,
  );
  final effectiveAmbiguousGap = ambiguousGap.isFinite && ambiguousGap > 0
      ? ambiguousGap
      : 0.0;
  final effectiveAmbiguousRatio = ambiguousRatio.isFinite && ambiguousRatio > 1
      ? ambiguousRatio
      : 1.0;
  void consider({
    required String appId,
    required double distance,
    required String coordinateSpace,
  }) {
    if (!distance.isFinite) return;
    final result = TravelMapNativeScreenHitResult(
      appId: appId,
      distance: distance,
      coordinateSpace: coordinateSpace,
    );
    final currentBest = bestByAppId[appId];
    if (currentBest == null || distance < currentBest.distance) {
      bestByAppId[appId] = result;
    }
  }

  final dpr = devicePixelRatio.isFinite && devicePixelRatio > 0
      ? devicePixelRatio
      : 1.0;
  final taps = tapVariants.toList(growable: false);
  for (final candidate in candidates) {
    for (final tap in taps) {
      for (final projected in _travelMapProjectedCandidateVariants(
        candidate,
        dpr,
      )) {
        if ((tap.coordinateScale - projected.coordinateScale).abs() > 0.001) {
          continue;
        }
        consider(
          appId: candidate.appId,
          distance:
              travelMapScreenDistance(tap.point, projected.point) /
              tap.coordinateScale,
          coordinateSpace:
              '${tap.coordinateSpace}->${projected.coordinateSpace}',
        );
      }
    }
  }

  final ranked = bestByAppId.values.toList(growable: false)
    ..sort((left, right) => left.distance.compareTo(right.distance));
  final closest = ranked.isEmpty ? null : ranked.first;
  final secondClosest = ranked.length > 1 ? ranked[1] : null;
  TravelMapNativeScreenHitResult? hit;
  String reason;
  if (closest == null) {
    reason = 'no-candidates';
  } else if (effectiveRadius <= 0 || closest.distance > effectiveRadius) {
    reason = 'outside-radius';
  } else if (_travelMapNearestNativePoiHitIsAmbiguous(
    closest: closest,
    secondClosest: secondClosest,
    ambiguousGap: effectiveAmbiguousGap,
    ambiguousRatio: effectiveAmbiguousRatio,
  )) {
    reason = 'ambiguous';
  } else {
    hit = closest;
    reason = 'within-radius';
  }

  return TravelMapNativeScreenHitSearchResult(
    hit: hit,
    closest: closest,
    secondClosest: secondClosest,
    radius: radius,
    hardCap: hardCap,
    ambiguousGap: ambiguousGap,
    ambiguousRatio: ambiguousRatio,
    reason: reason,
  );
}

bool _travelMapNearestNativePoiHitIsAmbiguous({
  required TravelMapNativeScreenHitResult closest,
  required TravelMapNativeScreenHitResult? secondClosest,
  required double ambiguousGap,
  required double ambiguousRatio,
}) {
  if (secondClosest == null) return false;
  if (secondClosest.distance <= 0) return true;
  final distanceGap = secondClosest.distance - closest.distance;
  if (distanceGap >= ambiguousGap) return false;
  if (closest.distance <= 0) return true;
  return secondClosest.distance / closest.distance < ambiguousRatio;
}

TravelMapNativeScreenHitResult? travelMapNearestNativePoiHitCandidate({
  required math.Point<double> tapPoint,
  required Iterable<TravelMapNativeScreenHitCandidate> candidates,
  double radius = travelPlaceMapNativeNearestTapRadius,
  double hardCap = travelPlaceMapNativeNearestHardCap,
  double ambiguousGap = travelPlaceMapNativeNearestAmbiguousGap,
  double ambiguousRatio = travelPlaceMapNativeNearestAmbiguousRatio,
  double devicePixelRatio = 1,
  math.Point<double>? projectedTapPoint,
}) {
  final dpr = devicePixelRatio.isFinite && devicePixelRatio > 0
      ? devicePixelRatio
      : 1.0;
  return travelMapNearestNativePoiHitCandidateSearch(
    tapVariants: travelMapNativeTapCoordinateVariants(
      tapPoint: tapPoint,
      devicePixelRatio: dpr,
      projectedLatLngPoint: projectedTapPoint,
    ),
    candidates: candidates,
    radius: radius,
    hardCap: hardCap,
    ambiguousGap: ambiguousGap,
    ambiguousRatio: ambiguousRatio,
    devicePixelRatio: dpr,
  ).hit;
}

List<TravelMapNativeTapCoordinateVariant> _travelMapProjectedCandidateVariants(
  TravelMapNativeScreenHitCandidate candidate,
  double dpr,
) {
  final variants = <TravelMapNativeTapCoordinateVariant>[
    TravelMapNativeTapCoordinateVariant(
      coordinateSpace: 'screen',
      point: candidate.screenPoint,
      rectRadius: travelPlaceMapNativeTapQueryRadius,
      coordinateScale: 1,
    ),
  ];
  if (dpr != 1.0) {
    variants.addAll(<TravelMapNativeTapCoordinateVariant>[
      TravelMapNativeTapCoordinateVariant(
        coordinateSpace: 'screen*dpr',
        point: math.Point<double>(
          candidate.screenPoint.x * dpr,
          candidate.screenPoint.y * dpr,
        ),
        rectRadius: travelPlaceMapNativeTapQueryRadius * dpr,
        coordinateScale: dpr,
      ),
      TravelMapNativeTapCoordinateVariant(
        coordinateSpace: 'screen/dpr',
        point: math.Point<double>(
          candidate.screenPoint.x / dpr,
          candidate.screenPoint.y / dpr,
        ),
        rectRadius: travelPlaceMapNativeTapQueryRadius,
        coordinateScale: 1,
      ),
    ]);
  }
  return variants;
}

double travelMapScreenDistance(
  math.Point<double> left,
  math.Point<double> right,
) {
  final dx = left.x - right.x;
  final dy = left.y - right.y;
  return math.sqrt(dx * dx + dy * dy);
}

PoiDisplay? travelMapNativePoiForRenderedFeatures({
  required Iterable<Object?> features,
  required Map<String, PoiDisplay> poiByAppId,
  required Map<String, PoiDisplay> poiByDomainId,
}) {
  return travelMapNativePoiForRenderedIdentity(
    identity:
        AppMapFeatureGeoJsonBuilder.renderedPoiFeatureIdentityFromFeatures(
          features,
        ),
    poiByAppId: poiByAppId,
    poiByDomainId: poiByDomainId,
  );
}

PoiDisplay? travelMapNativePoiForRenderedIdentity({
  required AppMapRenderedFeatureIdentity? identity,
  required Map<String, PoiDisplay> poiByAppId,
  required Map<String, PoiDisplay> poiByDomainId,
}) {
  if (identity == null) return null;
  final domainId = identity.domainId;
  if (domainId != null) {
    final poi = poiByDomainId[domainId];
    if (poi != null) return poi;
  }
  return poiByAppId[identity.appId];
}

PoiDisplay? travelMapNativePoiForNearestScreenHit({
  required TravelMapNativeScreenHitResult? hit,
  required Map<String, PoiDisplay> poiByAppId,
}) {
  if (hit == null) return null;
  return poiByAppId[hit.appId];
}

bool travelMapShouldClearSelectionAfterNativeTapMiss({
  required TravelMapNativeScreenHitSearchResult nearestSearch,
  required bool hasSelection,
}) {
  return hasSelection && !nearestSearch.selected;
}

List<PoiDisplay> travelMapPoisIncludingSelected({
  required Iterable<PoiDisplay> pois,
  required PoiDisplay? selectedPoi,
}) {
  final selectedId = selectedPoi?.id.trim();
  final result = <PoiDisplay>[];
  var containsSelected = selectedId == null || selectedId.isEmpty;
  for (final poi in pois) {
    result.add(poi);
    if (poi.id.trim() == selectedId) containsSelected = true;
  }
  if (!containsSelected && selectedPoi != null) {
    result.add(selectedPoi);
  }
  return List<PoiDisplay>.unmodifiable(result);
}

List<PoiDisplay> travelMapSelectableNativePois({
  required Iterable<PoiDisplay> pois,
  required PoiDisplay? selectedPoi,
}) {
  return travelMapPoisIncludingSelected(pois: pois, selectedPoi: selectedPoi);
}
