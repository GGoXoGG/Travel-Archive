import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/design/app_design.dart';
import '../../../../app/providers/location_providers.dart';
import '../../../../core/map_engine/core/map_engine_diff.dart';
import '../../../../core/map_engine/camera/map_camera_intent.dart';
import '../../../../core/map_engine/native_annotations/native_annotation_layer_service.dart';
import '../../../../core/map_engine/scene/map_scene.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/utils/share_sheet_origin.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/widgets/app_map_widget.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../place_map/domain/poi_display.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_camera_runtime.dart';
import 'travel_place_map_host.dart';
import 'travel_place_map_lifecycle_runtime.dart';
import 'travel_place_map_native_annotation_plan.dart';
import 'travel_place_map_native_runtime.dart';
import 'travel_place_map_native_tap.dart';
import 'travel_place_map_runtime_models.dart';
import 'travel_place_map_tap_runtime.dart';

/// User-initiated map actions. The State remains the direct lifecycle owner;
/// these methods are an independent behavior module, not a controller layer.
extension TravelMapActionRuntime on TravelPlaceMapScreenState {
  double mapTargetPoiFocusZoom({double? preferredZoom}) =>
      travelPlaceMapPoiFocusZoom(
        currentZoom: mapCurrentZoom,
        preferredZoom: preferredZoom,
      );

  void mapDragPoiSheetBy(double delta) {
    if (!mapSheetController.isAttached || delta == 0) return;
    final height = MediaQuery.sizeOf(context).height;
    if (height <= 0) return;
    final collapsedPoiSheetSize =
        travelPlacePoiSheetCollapsedSizeForViewportHeight(height);
    final nextSize = (mapSheetController.size - (delta / height)).clamp(
      collapsedPoiSheetSize,
      travelPlacePoiSheetExpandedSize,
    );
    mapSheetController.jumpTo(nextSize);
  }

  Future<void> mapSettlePoiSheet(double velocity) async {
    if (!mapSheetController.isAttached) return;
    final collapsedPoiSheetSize =
        travelPlacePoiSheetCollapsedSizeForViewportHeight(
          MediaQuery.sizeOf(context).height,
        );
    final target = velocity < -180 || mapSheetController.size > 0.30
        ? travelPlacePoiSheetExpandedSize
        : collapsedPoiSheetSize;
    final distance = (mapSheetController.size - target).abs();
    final normalDuration = Duration(
      milliseconds: (180 + (distance * 150)).round().clamp(180, 280).toInt(),
    );
    if (distance <= 0.01) return;
    try {
      await mapSheetController.animateTo(
        target,
        duration: AppMotion.durationOf(context, normalDuration),
        curve: AppMotion.standardEnterCurve,
      );
      if (mounted) mapUpdate(() {});
      if (mounted) unawaited(AppHaptics.sheetDetent());
    } on TickerCanceled {
      // A new drag owns the sheet and should not receive stale feedback.
    }
  }

  Future<void> mapHandleMapClick(AppMapClickDetails click) async {
    final selectionEpoch = mapSelectionEpoch;
    final selectionCountryId = widget.countryId;
    final selectionPlaceId = widget.placeId;
    final nativeHit = await mapNativeAnnotationHitForMapClick(click);
    if (!mapIsSelectionRequestCurrent(
      epoch: selectionEpoch,
      countryId: selectionCountryId,
      placeId: selectionPlaceId,
    )) {
      return;
    }
    if (nativeHit != null) {
      final nativeCluster = nativeHit.nativeCluster;
      if (nativeCluster != null) {
        AppHaptics.clusterExpansion();
        await mapFocusNativeCluster(nativeCluster, click.latLng);
        return;
      }
      final cluster = nativeHit.cluster;
      if (cluster != null) {
        AppHaptics.clusterExpansion();
        await mapFocusCluster(cluster);
        return;
      }
      final poi = nativeHit.poi;
      if (poi == null) return;
      if (!mapShouldApplySelectedPoi(poi.id)) return;
      final selectedUpdateStopwatch = Stopwatch()..start();
      mapSuspendSearchFocus();
      mapUpdate(() {
        mapSelectedPoi = poi;
      });
      AppHaptics.markerSelection();
      selectedUpdateStopwatch.stop();
      mapMarkSelectedPoiApplied(poi.id, selectedUpdateStopwatch.elapsed);
      mapSelectMemoryPreviewForPoi(poi, cameraStable: true);
      mapLogTravelPlaceMap(
        'PASS WITH NOTES: Travel Place R1.2 native tap selection '
        'selected=${poi.id} title=${poi.displayName}.',
      );
      return;
    }

    if (!mounted || mapSelectedPoi == null) {
      mapLogTravelPlaceMap(
        'PASS WITH NOTES: Travel Place R1.2 native empty tap '
        'clearedSelection=false.',
      );
      return;
    }
    if (!mapShouldApplySelectedPoi(null)) return;
    final selectedUpdateStopwatch = Stopwatch()..start();
    mapUpdate(() {
      mapSelectedPoi = null;
    });
    mapRestoreSearchFocusEligibility();
    selectedUpdateStopwatch.stop();
    mapMarkSelectedPoiApplied(null, selectedUpdateStopwatch.elapsed);
    mapClearMemoryPreview();
    mapLogTravelPlaceMap(
      'PASS WITH NOTES: Travel Place R1.2 native empty tap '
      'clearedSelection=true.',
    );
  }

  bool mapShouldApplySelectedPoi(String? selectedPoiId) {
    mapMapPerformanceMonitor.recordSelectedPoiUpdateRequested();
    final selectedHash = MapEngineStableHash.hashSelectedPoiId(selectedPoiId);
    final selectedDiff = mapMapEngineUpdateGate.evaluateSelected(
      styleGeneration: mapMapStyleGeneration,
      selectedHash: selectedHash,
    );
    if (selectedDiff.changed) return true;
    mapMapPerformanceMonitor.recordSelectedPoiUpdateSkipped();
    mapLogMapEngineDiagnosticOnce(
      'skip:${selectedDiff.reason}:${selectedDiff.newHash}',
      'MapEngineDiffSkip screen=TravelPlace reason=${selectedDiff.reason} '
          'id=${selectedPoiId ?? 'none'}',
    );
    return false;
  }

  void mapMarkSelectedPoiApplied(String? selectedPoiId, Duration duration) {
    final selectedHash = MapEngineStableHash.hashSelectedPoiId(selectedPoiId);
    mapMapEngineUpdateGate.markSelectedApplied(
      styleGeneration: mapMapStyleGeneration,
      selectedHash: selectedHash,
    );
    mapMapPerformanceMonitor.recordSelectedPoiUpdateApplied(duration);
  }

  Future<void> mapToggleMapDimension() async {
    if (mapDimensionTransitionInFlight) return;
    mapDimensionTransitionInFlight = true;
    final nextThreeDimensional = !mapIsThreeDimensional;
    AppHaptics.selection();
    try {
      final moved = await mapExecuteCameraIntentFailSoft(
        MapCameraIntent(
          kind: nextThreeDimensional
              ? MapCameraIntentKind.enter3d
              : MapCameraIntentKind.enter2d,
          scene: MapSceneKind.city,
          origin: MapCameraOrigin.programmaticNavigation,
          target: mapCurrentCenter == null
              ? null
              : MapGeoPoint(
                  mapCurrentCenter!.latitude,
                  mapCurrentCenter!.longitude,
                ),
          zoom: mapCurrentZoom,
          pitch: nextThreeDimensional && !AppMotion.reduceMotionOf(context)
              ? travelPlaceMapCityPitch
              : 0,
          bearing: nextThreeDimensional ? mapCurrentBearing : 0,
        ),
        noteKey: 'city-dimension',
        noteContext: 'City dimension change',
      );
      if (!moved) return;
      if (mounted) {
        mapUpdate(() {
          mapIsThreeDimensional = nextThreeDimensional;
          mapCurrentPitch = nextThreeDimensional ? travelPlaceMapCityPitch : 0;
          if (!nextThreeDimensional) mapCurrentBearing = 0;
        });
        if (mapUsesPersistentMapHost) {
          mapMapHost.updateCityDimension(nextThreeDimensional);
        }
        mapPersistScene(force: true);
      }
    } catch (_) {
      // Keep the existing UI state when the native camera rejected the change.
    } finally {
      mapDimensionTransitionInFlight = false;
    }
  }

  Future<void> mapResetCityOrientation() async {
    final center = mapCurrentCenter;
    if (center == null) return;
    final moved = await mapExecuteCameraIntentFailSoft(
      MapCameraIntent(
        kind: MapCameraIntentKind.resetOrientation,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.orientationReset,
        target: MapGeoPoint(center.latitude, center.longitude),
        zoom: mapCurrentZoom,
        pitch: mapIsThreeDimensional ? travelPlaceMapCityPitch : 0,
        bearing: 0,
      ),
      noteKey: 'city-reset-orientation',
      noteContext: 'City compass reset',
    );
    if (!mounted || !moved) return;
    mapUpdate(() => mapCurrentBearing = 0);
    mapRememberCamera();
    mapPersistScene(force: true);
  }

  Future<void> mapFocusCurrentLocation() async {
    final locationService = ref.read(locationServiceProvider);
    final position = await locationService.getCurrentPosition();
    if (!mounted) return;
    if (position == null) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
      return;
    }
    // A last-known fallback is useful to Nearby, but it must never masquerade
    // as a current city fix and silently move an Ankara/Madrid map elsewhere.
    if (locationService.lastErrorKind != LocationServiceErrorKind.none) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.nearbyRefreshLocationFailed,
      );
      return;
    }
    final place = mapLastViewState?.place;
    if (place != null &&
        !travelMapLocationIsWithinCityContext(
          placeLatitude: place.lat,
          placeLongitude: place.lon,
          locationLatitude: position.latitude,
          locationLongitude: position.longitude,
        )) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.blocked,
        title: context.l10n.travelMapOutsideDestinationAreaMessage,
      );
      return;
    }
    final target = travelMapLatLngFromCoordinates(
      lat: position.latitude,
      lon: position.longitude,
    );
    final moved = await mapExecuteCameraIntentFailSoft(
      MapCameraIntent(
        kind: MapCameraIntentKind.recenterUser,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.locationFollow,
        target: MapGeoPoint(target.latitude, target.longitude),
        zoom: math.max(mapCurrentZoom, 15),
        pitch: mapIsThreeDimensional ? travelPlaceMapCityPitch : 0,
        bearing: mapCurrentBearing,
      ),
      noteKey: 'city-current-location',
      noteContext: 'City current-location focus',
    );
    if (!mounted || !moved) return;
    mapUpdate(() => mapCurrentCenter = target);
    mapRememberCamera();
    mapPersistScene(force: true);
  }

  Future<void> mapOpenPoiDirections(PoiDisplay poi) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&destination=${poi.lat},${poi.lon}',
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched || !mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.nearbySheetNoMapsApp,
      );
    } catch (_) {
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
    }
  }

  Future<void> mapSharePoi(PoiDisplay poi) async {
    await SharePlus.instance.share(
      ShareParams(
        sharePositionOrigin: shareSheetOrigin(context),
        text:
            '${poi.displayName}\nhttps://www.google.com/maps/search/?api=1&query=${poi.lat},${poi.lon}',
      ),
    );
  }

  Future<void> mapFocusPoi(PoiDisplay poi, {double? preferredZoom}) async {
    final zoom = mapTargetPoiFocusZoom(preferredZoom: preferredZoom);
    final target = travelMapLatLngFromCoordinates(lat: poi.lat, lon: poi.lon);
    final moved = await mapExecuteCameraIntentFailSoft(
      MapCameraIntent(
        kind: MapCameraIntentKind.focusPoi,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.poiSelection,
        entityId: poi.id,
        target: MapGeoPoint(target.latitude, target.longitude),
        zoom: zoom,
        pitch: mapIsThreeDimensional ? travelPlaceMapCityPitch : 0,
      ),
      noteKey: 'poi-focus:${poi.id}',
      noteContext: 'selected POI focus',
    );
    if (!mounted || !moved) return;
    mapUpdate(() {
      mapCurrentZoom = zoom;
      mapCurrentCenter = target;
    });
    mapRememberCamera();
    mapScheduleDensityCommit(mapCurrentZoom, delay: AppMotion.progressSync);
  }

  Future<void> mapFocusCluster(TravelMapCluster cluster) async {
    if (cluster.pois.isEmpty) return;
    var minLat = cluster.pois.first.lat;
    var maxLat = minLat;
    var minLon = cluster.pois.first.lon;
    var maxLon = minLon;
    for (final poi in cluster.pois.skip(1)) {
      minLat = math.min(minLat, poi.lat);
      maxLat = math.max(maxLat, poi.lat);
      minLon = math.min(minLon, poi.lon);
      maxLon = math.max(maxLon, poi.lon);
    }
    const padding = 0.006;
    final moved = await mapExecuteCameraIntentFailSoft(
      MapCameraIntent(
        kind: MapCameraIntentKind.focusCluster,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.clusterExpansion,
        entityId: travelMapNativeClusterDomainId(cluster),
        bounds: MapGeoBounds(
          southwest: MapGeoPoint(minLat - padding, minLon - padding),
          northeast: MapGeoPoint(maxLat + padding, maxLon + padding),
        ),
        pitch: mapIsThreeDimensional ? travelPlaceMapCityPitch : 0,
        insets: const MapViewportInsets(
          left: 32,
          top: 128,
          right: 32,
          bottom: 230,
        ),
      ),
      noteKey: 'cluster-focus:${travelMapNativeClusterDomainId(cluster)}',
      noteContext: 'City Engine V2 cluster expansion',
    );
    if (!mounted || !moved) return;
    mapScheduleDensityCommit(mapCurrentZoom + 1, delay: Duration.zero);
  }

  Future<void> mapFocusNativeCluster(
    TravelMapNativeCluster cluster,
    mgl.LatLng target,
  ) async {
    final lease = mapNativeRuntime.lease;
    try {
      final expansionZoom = await mapNativeRuntime.run<double>(
        lease,
        (adapter) => adapter.getClusterExpansionZoom(
          NativeAnnotationLayerIds.cityReferenceSourceId,
          cluster.clusterId,
        ),
      );
      if (!mounted ||
          expansionZoom == null ||
          !mapNativeRuntime.isCurrent(lease)) {
        return;
      }
      await mapExecuteCameraIntentFailSoft(
        MapCameraIntent(
          kind: MapCameraIntentKind.focusCluster,
          scene: MapSceneKind.city,
          origin: MapCameraOrigin.clusterExpansion,
          entityId: 'native:${cluster.clusterId}',
          target: MapGeoPoint(target.latitude, target.longitude),
          zoom: expansionZoom
              .clamp(mapTravelMapMinZoom, mapTravelMapMaxZoom)
              .toDouble(),
          pitch: mapIsThreeDimensional ? travelPlaceMapCityPitch : 0,
        ),
        noteKey: 'native-cluster-focus:${cluster.clusterId}',
        noteContext: 'MapLibre native City cluster expansion',
      );
    } catch (error) {
      if (!nativeAnnotationIsMapLifecycleError(error)) {
        mapEmitPassWithNotes(
          'native-cluster-expansion:${cluster.clusterId}',
          'PASS WITH NOTES: native City cluster expansion failed: $error',
        );
      }
    }
  }
}
