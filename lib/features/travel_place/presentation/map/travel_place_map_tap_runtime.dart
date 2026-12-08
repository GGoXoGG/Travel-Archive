import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../../core/map_engine/native_annotations/app_map_feature_geojson_builder.dart';
import '../../../../core/map_engine/native_annotations/native_annotation_layer_service.dart';
import '../../../../core/widgets/app_map_widget.dart';
import '../../../place_map/domain/poi_display.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_camera_runtime.dart';
import 'travel_place_map_host.dart';
import 'travel_place_map_lifecycle_runtime.dart';
import 'travel_place_map_native_runtime.dart';
import 'travel_place_map_native_tap.dart';
import 'travel_place_map_runtime_models.dart';
import 'travel_place_map_tile_identity.dart';

/// Native feature hit-testing and diagnostic fallbacks for City Map taps.
extension TravelMapNativeTapRuntime on TravelPlaceMapScreenState {
  Future<void> mapLogNativeVisibleRegion() async {
    final controller = mapMapController;
    if (controller == null || !mapIsMapControllerActive(controller)) return;
    try {
      final lease = mapNativeRuntime.lease;
      final bounds = await mapNativeRuntime.run<mgl.LatLngBounds>(
        lease,
        (adapter) => adapter.getVisibleRegion(),
      );
      if (bounds == null ||
          !mapNativeRuntime.isCurrent(lease) ||
          !mapIsMapControllerActive(controller)) {
        return;
      }
      mapLogHotThrottled(
        'travel-place-native-visible-region-success',
        (suppressed) =>
            'PASS WITH NOTES: Travel Place native annotation visible region '
            'sw=${bounds.southwest.latitude.toStringAsFixed(5)},'
            '${bounds.southwest.longitude.toStringAsFixed(5)} '
            'ne=${bounds.northeast.latitude.toStringAsFixed(5)},'
            '${bounds.northeast.longitude.toStringAsFixed(5)}'
            '${mapTravelMapSuppressedSuffix(suppressed)}.',
        stateKey: 'style=$mapMapStyleGeneration|tier=$mapCurrentZoomTier',
      );
    } catch (error) {
      if (nativeAnnotationIsMapLifecycleError(error)) return;
      mapEmitPassWithNotes(
        'native-annotation-visible-region',
        'PASS WITH NOTES: Travel Place native annotation visible region '
            'read failed: $error',
      );
    }
  }

  Size? mapCurrentMapWidgetSize() {
    final mapContext = mapMapWidgetKey.currentContext;
    if (mapContext == null || !mapContext.mounted) return null;
    final renderObject = mapContext.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      return null;
    }
    return renderObject.size;
  }

  Offset? mapCurrentMapWidgetGlobalOrigin() {
    final mapContext = mapMapWidgetKey.currentContext;
    if (mapContext == null || !mapContext.mounted) return null;
    final renderObject = mapContext.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      return null;
    }
    return renderObject.localToGlobal(Offset.zero);
  }

  Future<TravelMapNativeHit?> mapNativeAnnotationHitForMapClick(
    AppMapClickDetails click,
  ) async {
    final controller = mapMapController;
    // The persistent Country → City host keeps MapLibre alive while Flutter
    // swaps scene owners.  A late City rebuild can therefore clear the
    // mutable lookup just after its feature source has been drawn.  Do not
    // turn that race into a dead POI tap: use the last rendered City plan as
    // the authoritative fallback for this frame.
    final poiByAppId = mapNativePoiLookupForTap();
    final poiByDomainId = mapNativePoiDomainLookupForTap(poiByAppId);
    if (controller == null ||
        !mapIsMapControllerActive(controller) ||
        (poiByAppId.isEmpty && mapNativeClusterByAppId.isEmpty)) {
      mapLogTravelPlaceMap(
        'PASS WITH NOTES: Travel Place R1.2 native tap ignored '
        'controllerActive=${controller != null && mapIsMapControllerActive(controller)} '
        'poiLookup=${poiByAppId.length} clusters=${mapNativeClusterByAppId.length}.',
      );
      return null;
    }

    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final mapSize = mapCurrentMapWidgetSize();
    final mapGlobalOrigin = mapCurrentMapWidgetGlobalOrigin();
    final projectedLatLngPoint = await mapProjectedNativeTapPointForLatLng(
      click.latLng,
    );
    if (!mapIsMapControllerActive(controller)) return null;
    final variants = travelMapNativeTapCoordinateVariants(
      tapPoint: click.point,
      devicePixelRatio: dpr,
      mapSize: mapSize,
      mapGlobalOrigin: mapGlobalOrigin,
      projectedLatLngPoint: projectedLatLngPoint,
    );
    final stageCounts = <String, int>{};

    mapLogTravelPlaceMap(
      'PASS WITH NOTES: Travel Place R1.2 native tap coordinates '
      'point=${mapFormatScreenPoint(click.point)} '
      'latLng=${click.latLng.latitude.toStringAsFixed(6)},'
      '${click.latLng.longitude.toStringAsFixed(6)} '
      'dpr=${dpr.toStringAsFixed(2)} '
      'mapSize=${mapFormatMapSize(mapSize)} '
      'mapOrigin=${mapFormatMapOrigin(mapGlobalOrigin)} '
      'projectedLatLng=${mapFormatOptionalScreenPoint(projectedLatLngPoint)} '
      'zoom=${mapCurrentZoom.toStringAsFixed(2)} '
      'pitch=${mapCurrentPitch.toStringAsFixed(1)} '
      'center=${mapFormatLatLng(mapCurrentCenter)} '
      'variants=${variants.map((variant) => '${variant.coordinateSpace}@${mapFormatScreenPoint(variant.point)}').join('|')}.',
    );

    for (final variant in variants) {
      if (!mapIsMapControllerActive(controller)) return null;
      final stage = 'point:${variant.coordinateSpace}';
      try {
        mapMapPerformanceMonitor.recordQueryRenderedFeaturesTap();
        final lease = mapNativeRuntime.lease;
        final features =
            await mapNativeRuntime.run<List<dynamic>>(
              lease,
              (adapter) => adapter.queryRenderedFeatures(
                variant.point,
                NativeAnnotationLayerIds.tapLayerIds,
                null,
              ),
            ) ??
            const <dynamic>[];
        if (!mapIsMapControllerActive(controller)) return null;
        stageCounts[stage] = features.length;
        mapLogTravelPlaceMap(
          'PASS WITH NOTES: Travel Place native annotation tap query '
          'stage=$stage count=${features.length} '
          'point=${mapFormatScreenPoint(variant.point)} '
          'layers=${NativeAnnotationLayerIds.tapLayerIds.join(',')}.',
        );
        final hit = mapNativeHitFromRenderedFeatures(
          features,
          noteContext: stage,
          poiByAppId: poiByAppId,
          poiByDomainId: poiByDomainId,
        );
        if (hit != null) {
          mapLogNativeTapQuerySummary(stageCounts, result: stage);
          return hit;
        }
      } catch (error) {
        if (nativeAnnotationIsMapLifecycleError(error)) return null;
        mapEmitPassWithNotes(
          'native-annotation-point-query:$stage',
          'PASS WITH NOTES: Travel Place native annotation tap query '
              'stage=$stage failed: $error',
        );
      }
    }

    for (final variant in variants) {
      if (!mapIsMapControllerActive(controller)) return null;
      final stage = 'rect:${variant.coordinateSpace}';
      try {
        mapMapPerformanceMonitor.recordQueryRenderedFeaturesTap();
        final lease = mapNativeRuntime.lease;
        final features =
            await mapNativeRuntime.run<List<dynamic>>(
              lease,
              (adapter) => adapter.queryRenderedFeaturesInRect(
                travelMapFeatureHitRectForPoint(
                  variant.point,
                  radius: variant.rectRadius,
                ),
                NativeAnnotationLayerIds.tapLayerIds,
                null,
              ),
            ) ??
            const <dynamic>[];
        if (!mapIsMapControllerActive(controller)) return null;
        stageCounts[stage] = features.length;
        mapLogTravelPlaceMap(
          'PASS WITH NOTES: Travel Place native annotation tap query '
          'stage=$stage count=${features.length} '
          'point=${mapFormatScreenPoint(variant.point)} '
          'radius=${variant.rectRadius.toStringAsFixed(1)} '
          'layers=${NativeAnnotationLayerIds.tapLayerIds.join(',')}.',
        );
        final hit = mapNativeHitFromRenderedFeatures(
          features,
          noteContext: stage,
          poiByAppId: poiByAppId,
          poiByDomainId: poiByDomainId,
        );
        if (hit != null) {
          mapLogNativeTapQuerySummary(stageCounts, result: stage);
          return hit;
        }
      } catch (error) {
        if (nativeAnnotationIsMapLifecycleError(error)) return null;
        mapEmitPassWithNotes(
          'native-annotation-rect-query:$stage',
          'PASS WITH NOTES: Travel Place native annotation tap query '
              'stage=$stage failed: $error',
        );
      }
    }

    // A source-coordinate fallback cannot know whether MapLibre collision
    // admitted a symbol. Rendered point/rect queries above are therefore the
    // sole POI hit authority; this prevents invisible reference ghost taps.
    const TravelMapNativeHit? nearestHit = null;
    mapLogNativeTapQuerySummary(
      stageCounts,
      result: nearestHit == null ? 'miss' : 'nearest-screen',
    );
    if (nearestHit != null) return nearestHit;

    return null;
  }

  Map<String, PoiDisplay> mapNativePoiLookupForTap() {
    if (mapAppliedNativePoiByAppId.isNotEmpty) {
      return mapAppliedNativePoiByAppId;
    }
    if (mapNativePoiByAppId.isNotEmpty) return mapNativePoiByAppId;

    final lastPlanLookup = mapLastNativePlan?.poiByAppId;
    if (lastPlanLookup != null && lastPlanLookup.isNotEmpty) {
      return lastPlanLookup;
    }

    // This is intentionally a last-resort recovery path.  It uses the same
    // density-selected POIs as the native source, so an immediately visible
    // marker remains selectable even if an asynchronous host rebuild happens
    // between source application and the tap callback.
    final viewState = mapLastViewState;
    if (viewState == null) return const <String, PoiDisplay>{};
    final selectedPois = travelMapSelectableNativePois(
      pois: mapLocalDensityPois(viewState),
      selectedPoi: mapSelectedPoi,
    );
    return Map<String, PoiDisplay>.unmodifiable(<String, PoiDisplay>{
      for (final poi in selectedPois)
        if (poi.id.trim().isNotEmpty) 'poi:${poi.id.trim()}': poi,
    });
  }

  Map<String, PoiDisplay> mapNativePoiDomainLookupForTap(
    Map<String, PoiDisplay> poiByAppId,
  ) {
    if (identical(poiByAppId, mapAppliedNativePoiByAppId) &&
        mapAppliedNativePoiByDomainId.isNotEmpty) {
      return mapAppliedNativePoiByDomainId;
    }
    if (identical(poiByAppId, mapNativePoiByAppId) &&
        mapNativePoiByDomainId.isNotEmpty) {
      return mapNativePoiByDomainId;
    }
    return Map<String, PoiDisplay>.unmodifiable(<String, PoiDisplay>{
      for (final poi in poiByAppId.values)
        if (poi.id.trim().isNotEmpty) poi.id.trim(): poi,
    });
  }

  Future<math.Point<double>?> mapProjectedNativeTapPointForLatLng(
    mgl.LatLng latLng,
  ) async {
    final controller = mapMapController;
    if (controller == null || !mapIsMapControllerActive(controller)) {
      return null;
    }

    try {
      final lease = mapNativeRuntime.lease;
      final screenPoint = await mapNativeRuntime.run<math.Point<double>>(
        lease,
        (adapter) => adapter.toScreenLocation(latLng),
      );
      if (screenPoint == null ||
          !mapNativeRuntime.isCurrent(lease) ||
          !mapIsMapControllerActive(controller)) {
        return null;
      }
      return math.Point<double>(screenPoint.x, screenPoint.y);
    } catch (error) {
      if (nativeAnnotationIsMapLifecycleError(error)) return null;
      mapEmitPassWithNotes(
        'native-annotation-project-click-latlng',
        'PASS WITH NOTES: Travel Place R1.2 native tap LatLng projection '
            'failed: $error',
      );
      return null;
    }
  }

  void mapLogNativeTapQuerySummary(
    Map<String, int> stageCounts, {
    required String result,
  }) {
    final summary = stageCounts.entries
        .map((entry) => '${entry.key}=${entry.value}')
        .join('|');
    mapLogTravelPlaceMap(
      'PASS WITH NOTES: Travel Place R1.2 native tap query summary '
      'stages=${summary.isEmpty ? 'none' : summary} result=$result.',
    );
  }

  String mapFormatScreenPoint(math.Point<double> point) {
    return '${point.x.toStringAsFixed(1)},${point.y.toStringAsFixed(1)}';
  }

  String mapFormatOptionalScreenPoint(math.Point<double>? point) {
    if (point == null) return 'none';
    return mapFormatScreenPoint(point);
  }

  String mapFormatMapSize(Size? size) {
    if (size == null) return 'unknown';
    return '${size.width.toStringAsFixed(1)}x${size.height.toStringAsFixed(1)}';
  }

  String mapFormatMapOrigin(Offset? origin) {
    if (origin == null) return 'unknown';
    return '${origin.dx.toStringAsFixed(1)},${origin.dy.toStringAsFixed(1)}';
  }

  String mapFormatIdList(List<String> ids) {
    return ids.isEmpty ? 'none' : ids.join(',');
  }

  String mapFormatLatLng(mgl.LatLng? latLng) {
    if (latLng == null) return 'unknown';
    return '${latLng.latitude.toStringAsFixed(6)},'
        '${latLng.longitude.toStringAsFixed(6)}';
  }

  Future<TravelMapNativeHit?> mapNearestNativePoiForMapPoint(
    List<TravelMapNativeTapCoordinateVariant> tapVariants,
    double dpr, {
    required Map<String, PoiDisplay> poiByAppId,
  }) async {
    final controller = mapMapController;
    final entries = poiByAppId.entries.toList(growable: false);
    if (controller == null ||
        !mapIsMapControllerActive(controller) ||
        entries.isEmpty) {
      mapLogTravelPlaceMap(
        'PASS WITH NOTES: Travel Place R1.3 native nearest-screen fallback '
        'candidates=${entries.length} projected=0 projectionErrors=0 '
        'closest=none closestTitle=n/a closestDistance=n/a '
        'second=none secondTitle=n/a secondDistance=n/a '
        'radius=$travelPlaceMapNativeNearestTapRadius '
        'hardCap=$travelPlaceMapNativeNearestHardCap selected=false '
        'reason=no-candidates.',
      );
      return null;
    }

    final lease = mapNativeRuntime.lease;
    var projectionErrors = 0;
    final candidates = await mapNativeRuntime
        .run<List<TravelMapNativeScreenHitCandidate>>(lease, (adapter) async {
          final projected = <TravelMapNativeScreenHitCandidate>[];
          for (final entry in entries) {
            if (!mapNativeRuntime.isCurrent(lease)) break;
            final poi = entry.value;
            try {
              final screenPoint = await adapter.toScreenLocation(
                travelMapLatLngFromCoordinates(lat: poi.lat, lon: poi.lon),
              );
              projected.add(
                TravelMapNativeScreenHitCandidate(
                  appId: entry.key,
                  screenPoint: math.Point<double>(screenPoint.x, screenPoint.y),
                ),
              );
            } catch (error) {
              if (nativeAnnotationIsMapLifecycleError(error)) rethrow;
              projectionErrors++;
            }
          }
          return projected;
        });
    if (candidates == null ||
        !mapNativeRuntime.isCurrent(lease) ||
        !mapIsMapControllerActive(controller)) {
      return null;
    }

    final nearest = travelMapNearestNativePoiHitCandidateSearch(
      tapVariants: tapVariants,
      candidates: candidates,
      radius: travelPlaceMapNativeNearestTapRadius,
      hardCap: travelPlaceMapNativeNearestHardCap,
      devicePixelRatio: dpr,
    );
    final hit = nearest.hit;
    final closest = nearest.closest;
    final second = nearest.secondClosest;
    final closestPoi = closest == null ? null : poiByAppId[closest.appId];
    final secondPoi = second == null ? null : poiByAppId[second.appId];
    mapLogTravelPlaceMap(
      'PASS WITH NOTES: Travel Place R1.3 native nearest-screen fallback '
      'candidates=${entries.length} projected=${candidates.length} '
      'projectionErrors=$projectionErrors '
      'hit=${hit?.appId ?? 'none'} '
      'distance=${hit?.distance.toStringAsFixed(1) ?? 'n/a'} '
      'space=${hit?.coordinateSpace ?? 'n/a'} '
      'closest=${closest?.appId ?? 'none'} '
      'closestTitle=${closestPoi?.displayName ?? 'n/a'} '
      'closestDistance=${closest?.distance.toStringAsFixed(1) ?? 'n/a'} '
      'closestSpace=${closest?.coordinateSpace ?? 'n/a'} '
      'second=${second?.appId ?? 'none'} '
      'secondTitle=${secondPoi?.displayName ?? 'n/a'} '
      'secondDistance=${second?.distance.toStringAsFixed(1) ?? 'n/a'} '
      'secondSpace=${second?.coordinateSpace ?? 'n/a'} '
      'radius=$travelPlaceMapNativeNearestTapRadius '
      'hardCap=$travelPlaceMapNativeNearestHardCap '
      'ambiguousGap=$travelPlaceMapNativeNearestAmbiguousGap '
      'ambiguousRatio=$travelPlaceMapNativeNearestAmbiguousRatio '
      'selected=${nearest.selected} '
      'reason=${nearest.reason} '
      'selectedPoi=${hit == null ? 'none' : poiByAppId[hit.appId]?.id ?? 'missing'} '
      'title=${hit == null ? 'n/a' : poiByAppId[hit.appId]?.displayName ?? 'n/a'}.',
    );

    final poi = travelMapNativePoiForNearestScreenHit(
      hit: hit,
      poiByAppId: poiByAppId,
    );
    return poi == null ? null : TravelMapNativeHit.poi(poi);
  }

  TravelMapNativeHit? mapNativeHitFromRenderedFeatures(
    Iterable<Object?> features, {
    required String noteContext,
    required Map<String, PoiDisplay> poiByAppId,
    required Map<String, PoiDisplay> poiByDomainId,
  }) {
    final featureList = features.toList(growable: false);
    if (featureList.isEmpty) return null;

    final nativeCluster = travelMapNativeClusterFromRenderedFeatures(
      featureList,
    );
    if (nativeCluster != null) {
      return TravelMapNativeHit.nativeCluster(nativeCluster);
    }

    final identity =
        AppMapFeatureGeoJsonBuilder.renderedPoiFeatureIdentityFromFeatures(
          featureList,
        );
    final genericIdentity =
        AppMapFeatureGeoJsonBuilder.renderedFeatureIdentityFromFeatures(
          featureList,
        );
    final poi = travelMapNativePoiForRenderedIdentity(
      identity: identity,
      poiByAppId: poiByAppId,
      poiByDomainId: poiByDomainId,
    );
    mapLogNativeTapPayloadResolution(
      stage: noteContext,
      features: featureList,
      identity: identity,
      poi: poi,
      poiByAppId: poiByAppId,
      poiByDomainId: poiByDomainId,
    );
    if (poi != null) return TravelMapNativeHit.poi(poi);

    final clusterByAppId = mapAppliedNativeClusterByAppId.isNotEmpty
        ? mapAppliedNativeClusterByAppId
        : mapNativeClusterByAppId;
    final cluster = genericIdentity == null
        ? null
        : clusterByAppId[genericIdentity.appId];
    if (cluster != null) return TravelMapNativeHit.cluster(cluster);

    return null;
  }

  TravelMapNativeCluster? travelMapNativeClusterFromRenderedFeatures(
    Iterable<Object?> features,
  ) {
    for (final feature in features) {
      if (feature is! Map) continue;
      final properties = feature['properties'];
      if (properties is! Map) continue;
      final rawId = properties['cluster_id'];
      final rawCount = properties['point_count'];
      final clusterId = rawId is int
          ? rawId
          : int.tryParse(rawId?.toString() ?? '');
      final count = rawCount is int
          ? rawCount
          : int.tryParse(rawCount?.toString() ?? '');
      if (clusterId != null && clusterId >= 0 && count != null && count > 1) {
        return TravelMapNativeCluster(clusterId: clusterId, count: count);
      }
    }
    return null;
  }

  void mapLogNativeTapPayloadResolution({
    required String stage,
    required List<Object?> features,
    required AppMapRenderedFeatureIdentity? identity,
    required PoiDisplay? poi,
    required Map<String, PoiDisplay> poiByAppId,
    required Map<String, PoiDisplay> poiByDomainId,
  }) {
    final firstSummary = mapCompactNativeTapFeatureSummary(features.first);
    final candidateSample = poiByDomainId.keys.take(5).join(',');
    final domainId = identity?.domainId;
    final appId = identity?.appId;
    final domainExists =
        domainId != null && poiByDomainId.containsKey(domainId);
    final appIdExists = appId != null && poiByAppId.containsKey(appId);
    if (poi != null) {
      mapLogTravelPlaceMap(
        'PASS WITH NOTES: Travel Place R1.1 native tap payload '
        'stage=$stage count=${features.length} first=[$firstSummary] '
        'appId=${appId ?? 'none'} domainId=${domainId ?? 'none'} '
        'resolve=found selected=${poi.id} title=${poi.displayName}.',
      );
      return;
    }

    mapEmitPassWithNotes(
      'native-annotation-r1-1-unresolved:$stage:${appId ?? 'none'}:${domainId ?? 'none'}',
      'NEEDS FIX: Travel Place R1.1 native tap payload unresolved '
          'stage=$stage count=${features.length} first=[$firstSummary] '
          'appId=${appId ?? 'none'} domainId=${domainId ?? 'none'} '
          'resolve=missing candidateCount=${poiByDomainId.length} '
          'domainExists=$domainExists appIdExists=$appIdExists '
          'sampleIds=[$candidateSample].',
    );
  }

  String mapCompactNativeTapFeatureSummary(Object? feature) {
    if (feature is! Map) return 'type=${feature.runtimeType}';
    final topKeys = feature.keys.map((key) => key.toString()).take(8).join(',');
    final properties = feature['properties'];
    final propertyKeys = properties is Map
        ? properties.keys.map((key) => key.toString()).take(8).join(',')
        : 'none';
    return 'topKeys=$topKeys propertyKeys=$propertyKeys';
  }
}
