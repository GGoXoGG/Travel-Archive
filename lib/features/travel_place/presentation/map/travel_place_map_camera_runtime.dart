import 'dart:async';

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/map_engine/native_annotations/native_annotation_layer_service.dart';
import '../../../../core/map_engine/camera/map_camera_command_arbiter.dart';
import '../../../../core/map_engine/camera/map_camera_intent.dart';
import '../../../../core/map_engine/runtime/map_runtime.dart';
import '../../../../core/map_engine/scene/map_scene.dart';
import '../../../../core/map_engine/style/city_disclosure_scale.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/widgets/app_map_widget.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../place_map/application/place_map_view_state_provider.dart';
import '../../../place_map/domain/place_map_view_state.dart';
import '../../../place_map/domain/poi_display.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_host.dart';
import 'travel_place_map_lifecycle_runtime.dart';
import 'travel_place_map_native_annotation_plan.dart';
import 'travel_place_map_native_runtime.dart';
import 'travel_place_map_runtime_models.dart';
import '../../../../core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';
import 'travel_place_map_viewport.dart';

double travelMapDisclosureZoom({
  required double currentZoom,
  required double? handoffTargetZoom,
  required bool usesPersistentHost,
  required bool sceneCommitted,
}) {
  if (usesPersistentHost && !sceneCommitted && handoffTargetZoom != null) {
    return handoffTargetZoom
        .clamp(mapTravelMapMinZoom, mapTravelMapMaxZoom)
        .toDouble();
  }
  return currentZoom;
}

/// Camera observation, density, and initial viewport behavior.
extension TravelMapCameraRuntime on TravelPlaceMapScreenState {
  String mapPoiLoadingLabel(AppLocalizations l10n, int totalCount) {
    if (totalCount <= 0) return l10n.travelMapLoadingPois;
    return '${l10n.travelMapPlacesCount(totalCount)} · ${l10n.travelMapLoadingPois}';
  }

  String mapPoiCountSummary(
    AppLocalizations l10n, {
    required int totalCount,
    required int visibleCount,
  }) {
    return l10n.travelMapPlacesCount(totalCount);
  }

  int mapZoomTier(double zoom, {bool restoration = false}) =>
      CityDisclosureHysteresis.resolveTierIndex(
        zoom,
        currentTierIndex: mapCurrentZoomTier,
        restoration: restoration,
      );

  /// Semantic disclosure must target the destination City camera, never an
  /// intermediate Country camera frame emitted by the persistent platform
  /// view during the descent transaction.
  double get mapDisclosureZoom {
    return travelMapDisclosureZoom(
      currentZoom: mapCurrentZoom,
      handoffTargetZoom: widget.handoff?.zoom,
      usesPersistentHost: mapUsesPersistentMapHost,
      sceneCommitted: mapHostSceneCommitted,
    );
  }

  void mapBeginMapGesture() {
    mapDensityCommitTimer?.cancel();
    if (mapMapGestureActive && mapMapGestureInProgress) return;
    mapUpdate(() {
      mapMapGestureActive = true;
      mapMapGestureInProgress = true;
    });
  }

  void mapHandleMapGestureStarted() {
    mapMemoryPreviewController.onCameraGestureStarted();
    mapCameraArbiter.cancelForGesture();
    mapProgrammaticCameraMove = false;
    mapUserMovedCamera = true;
    mapCameraActivityGate.onCameraMoveStarted();
    mapBeginMapGesture();
  }

  void mapEndMapGesture() {
    if (!mapMapGestureInProgress) return;
    mapMapGestureInProgress = false;
    mapScheduleDensityCommit(mapCurrentZoom, delay: AppMotion.emotional);
  }

  void mapScheduleDensityCommit(
    double zoom, {
    Duration delay = AppMotion.emotional,
  }) {
    mapDensityCommitTimer?.cancel();
    mapDensityCommitTimer = Timer(delay, () {
      if (!mounted) return;
      final committedTier = mapZoomTier(mapCurrentZoom);
      if (committedTier == mapCurrentZoomTier && !mapMapGestureActive) return;
      mapUpdate(() {
        mapCurrentZoomTier = committedTier;
        mapLastObservedZoomTier = committedTier;
        mapMapGestureActive = false;
      });
    });
  }

  List<PoiDisplay> mapLocalDensityPois(PlaceMapViewState viewState) {
    final policy = ref.read(poiSurfacePolicyProvider);
    final densityPolicy = policy.densityPolicy(
      densityTier: mapCurrentZoomTier,
      filter: viewState.filter,
    );
    final densityPois = policy.applyDensity(
      viewState.filteredPois,
      densityPolicy,
    );
    // Selection is rendered by its own 0/1 native source. Do not force the
    // selected row into the density/reference list: doing so makes A -> B
    // selection alter the stable City base plan and defeats channel isolation.
    return densityPois;
  }

  void mapHandleMapCreated(mgl.MapLibreMapController controller) {
    mapMapController = controller;
    mapLocalRuntime.bindController(controller);
    mapStyleLoadStopwatch = Stopwatch()..start();
    mapNativeAnnotationLayerService = NativeAnnotationLayerService(
      mapController: controller,
      onNote: mapHandleNativeAnnotationNote,
      isMapActive: () => mapIsMapControllerActive(controller),
      isGenerationCurrent: (owner, style, scene) {
        final runtime = mapNativeRuntime;
        final lease = runtime.lease;
        return lease.ownerGeneration == owner &&
            lease.styleGeneration == style &&
            lease.sceneGeneration == scene;
      },
      logThrottle: mapHotLogThrottle,
      onLogSuppressed: mapMapPerformanceMonitor.recordHotLogSuppressed,
    );
  }

  void mapHandleStyleLoaded() {
    if (!mounted) return;
    final styleLoadStopwatch = mapStyleLoadStopwatch;
    if (styleLoadStopwatch != null) {
      styleLoadStopwatch.stop();
      mapMapPerformanceMonitor.recordStyleLoaded(styleLoadStopwatch.elapsed);
      mapStyleLoadStopwatch = null;
    }
    final runtimeLease = mapLocalRuntime.markStyleReady();
    mapMapStyleGeneration = runtimeLease.styleGeneration;
    mapMapEngineUpdateGate.resetForStyleGeneration(mapMapStyleGeneration);
    mapNativeAnnotationLayerService?.resetForStyleGeneration(
      mapMapStyleGeneration,
    );
    mapPendingNativeAnnotationUpdate = null;
    mapAppliedNativePoiByAppId = const <String, PoiDisplay>{};
    mapAppliedNativePoiByDomainId = const <String, PoiDisplay>{};
    mapAppliedNativeClusterByAppId = const <String, TravelMapCluster>{};
    mapNativeAnnotationUpdateSequence++;
    mapCameraActivityGate.clearPendingUpdate();
    mapMapEngineDiagnosticKeys.clear();
    mapHotLogStateKeys.clear();
    mapNativeAnnotationUpdateHealthy = false;
    mapInvalidateNativePlanCache(runtimeReset: true);
    mapLogTravelPlaceMap(
      '[TravelPlaceRenderer] R0.1 highlight=false baseFeatureTap=false tileIdentityOnLongPress=false',
    );
    mapUpdate(() {
      mapStyleReady = true;
    });
    final selectedPoi = mapSelectedPoi;
    if (selectedPoi != null) {
      mapSelectMemoryPreviewForPoi(selectedPoi, cameraStable: false);
    }
    unawaited(mapReconcileLocalStyleState(runtimeLease));
  }

  Future<void> mapReconcileLocalStyleState(MapRuntimeLease runtimeLease) async {
    // A direct/deep-link City owns a separate native map instance. On a style
    // reconstruction, replay the last desired graph and camera for the same
    // semantic scene before normal provider/build reconciliation catches up.
    // The runtime lane plus the service request sequence ensure a newer City
    // update supersedes this replay rather than racing it.
    await mapLocalRuntime.run<void>(runtimeLease, registerCityPoiIcons);
    if (!mapLocalRuntime.isCurrent(runtimeLease)) return;
    final service = mapNativeAnnotationLayerService;
    if (service != null) {
      final result = await mapLocalRuntime.run<NativeAnnotationUpdateResult>(
        runtimeLease,
        (_) => service.reconcileDesiredState(
          ownerGeneration: runtimeLease.ownerGeneration,
          styleGeneration: runtimeLease.styleGeneration,
          sceneGeneration: runtimeLease.sceneGeneration,
        ),
      );
      if (result != null &&
          result.isHealthy &&
          !result.isStale &&
          mapLocalRuntime.isCurrent(runtimeLease)) {
        mapNativeAnnotationUpdateHealthy = true;
        mapLocalRuntime.markRequiredGraphReady(runtimeLease);
      }
    }
    if (!mapLocalRuntime.isCurrent(runtimeLease)) return;
    await mapLocalRuntime.reconcileDesiredCamera(runtimeLease);
    if (!mapLocalRuntime.isCurrent(runtimeLease) ||
        !mapLocalRuntime.readiness.requiredGraphReady ||
        !mapLocalRuntime.readiness.cameraCommitted) {
      return;
    }
    await WidgetsBinding.instance.endOfFrame;
    if (mapLocalRuntime.isCurrent(runtimeLease)) {
      mapLocalRuntime.markFirstAppCommittedFrame(runtimeLease);
    }
  }

  void mapHandleMapSetupNote(AppMapSetupNote note) {
    mapEmitPassWithNotes('setup:${note.code}:${note.message}', note.message);
  }

  void mapHandleNativeAnnotationNote(NativeAnnotationNote note) {
    if (note.code == NativeAnnotationNoteCode.sourceAddFailed ||
        note.code == NativeAnnotationNoteCode.sourceUpdateFailed ||
        note.code == NativeAnnotationNoteCode.layerAddFailed ||
        note.code == NativeAnnotationNoteCode.layerFilterUpdateFailed ||
        note.code == NativeAnnotationNoteCode.layerIdsUnavailable ||
        note.code == NativeAnnotationNoteCode.sourceIdsUnavailable) {
      mapNativeAnnotationUpdateHealthy = false;
      mapInvalidateNativePlanCache(runtimeReset: true);
    }
    mapEmitPassWithNotes(
      'native-annotation:${note.code}:${note.message}',
      note.message,
    );
  }

  void mapHandleCameraMove(mgl.CameraPosition cameraPosition) {
    if (!mounted || !mapIsCurrentPlaceMapLocation()) return;
    // Country owns the one entry move. Updating City state for every
    // intermediate frame triggers unnecessary widget rebuilds before the City
    // chrome can even be shown, which is visible as entry-transition jank.
    if (mapUsesPersistentMapHost && !mapHostSceneCommitted) {
      mapCurrentZoom = cameraPosition.zoom;
      mapCurrentCenter = cameraPosition.target;
      mapCurrentPitch = cameraPosition.tilt;
      mapCurrentBearing = cameraPosition.bearing;
      return;
    }
    mapCameraActivityGate.onCameraMove();
    mapMapPerformanceMonitor.recordCameraMove();
    final nextZoom = cameraPosition.zoom;
    final nextCenter = cameraPosition.target;
    final nextPitch = cameraPosition.tilt;
    final nextBearing = cameraPosition.bearing;
    final nextTier = mapZoomTier(nextZoom);

    if (!mapProgrammaticCameraMove) {
      mapUserMovedCamera = true;
      mapBeginMapGesture();
    }

    final now = DateTime.now();
    final tierChanged = nextTier != mapLastObservedZoomTier;
    mapLastObservedZoomTier = nextTier;
    final shouldCommitUi =
        tierChanged ||
        mapLastCameraUiCommitAt == null ||
        now.difference(mapLastCameraUiCommitAt!) >=
            TravelPlaceMapScreenState.mapCameraUiCommitInterval;

    if (shouldCommitUi) {
      mapLastCameraUiCommitAt = now;
      mapUpdate(() {
        mapCurrentZoom = nextZoom;
        mapCurrentCenter = nextCenter;
        mapCurrentPitch = nextPitch;
        mapCurrentBearing = nextBearing;
      });
    } else {
      mapCurrentZoom = nextZoom;
      mapCurrentCenter = nextCenter;
      mapCurrentPitch = nextPitch;
      mapCurrentBearing = nextBearing;
    }
  }

  void mapHandleCameraIdle() {
    if (!mapIsCurrentPlaceMapLocation()) return;
    if (mapUsesPersistentMapHost && !mapHostSceneCommitted) {
      widget.handoff?.readinessTicket.markCameraSettled();
    }
    mapCameraActivityGate.onCameraIdle(
      onTrailingIdle: () {
        if (mounted && mapIsCurrentPlaceMapLocation()) {
          unawaited(mapHandleCameraIdleAfterRefresh());
        }
      },
    );
    mapProgrammaticCameraMove = false;
  }

  void mapHandleMapIdle() {
    if (!mapUsesPersistentMapHost || mapHostSceneCommitted) return;
    // This is invoked by CountryMapScreen through PersistentMapHost, because
    // that screen owns the only mounted MapLibre platform view.
    widget.handoff?.readinessTicket.markMapIdle(promoteFirstStableFrame: false);
  }

  Future<void> mapHandleCameraIdleAfterRefresh() async {
    await mapRefreshMapCameraPositionFromController(reason: 'camera-idle');
    if (!mounted) return;
    mapEndMapGesture();
    mapRememberCamera();
    mapPersistScene(force: true);
    mapScheduleDensityCommit(mapCurrentZoom, delay: AppMotion.progressSync);
    mapFlushPendingNativeAnnotationsAfterIdle();
    await mapMemoryPreviewController.onCameraSettled();
  }

  Future<mgl.CameraPosition?> mapRefreshMapCameraPositionFromController({
    required String reason,
    bool commitState = true,
  }) async {
    final controller = mapMapController;
    if (controller == null || !mapIsMapControllerActive(controller)) {
      return null;
    }
    try {
      final lease = mapNativeRuntime.lease;
      final cameraPosition = await mapNativeRuntime.run<mgl.CameraPosition?>(
        lease,
        (adapter) => adapter.queryCameraPosition(),
      );
      if (!mounted ||
          cameraPosition == null ||
          !mapIsMapControllerActive(controller)) {
        return cameraPosition;
      }
      final nextZoom = cameraPosition.zoom;
      final nextCenter = cameraPosition.target;
      final nextPitch = cameraPosition.tilt;
      final nextBearing = cameraPosition.bearing;
      final nextTier = mapZoomTier(nextZoom);
      if (mapNativeRuntime.isCurrent(lease)) {
        mapNativeRuntime.rememberDesiredCamera(
          lease,
          MapCameraSnapshot(
            center: MapGeoPoint(nextCenter.latitude, nextCenter.longitude),
            zoom: nextZoom,
            pitch: nextPitch,
            bearing: nextBearing,
          ),
        );
      }
      final changed =
          mapCurrentZoom != nextZoom ||
          mapCurrentCenter != nextCenter ||
          mapCurrentPitch != nextPitch ||
          mapCurrentBearing != nextBearing ||
          mapCurrentZoomTier != nextTier;
      if (commitState && changed) {
        mapUpdate(() {
          mapCurrentZoom = nextZoom;
          mapCurrentCenter = nextCenter;
          mapCurrentPitch = nextPitch;
          mapCurrentBearing = nextBearing;
          mapCurrentZoomTier = nextTier;
          mapLastObservedZoomTier = nextTier;
        });
      }
      if (changed) {
        mapLogTravelPlaceMap(
          '[TravelMap] camera refreshed reason=$reason '
          'zoom=${nextZoom.toStringAsFixed(2)} '
          'pitch=${nextPitch.toStringAsFixed(1)} '
          'center=${nextCenter.latitude.toStringAsFixed(5)},'
          '${nextCenter.longitude.toStringAsFixed(5)}',
        );
      }
      return cameraPosition;
    } catch (error) {
      if (nativeAnnotationIsMapLifecycleError(error)) return null;
      mapLogTravelPlaceMap(
        '[TravelMap] camera refresh failed reason=$reason error=$error',
      );
      return null;
    }
  }

  void mapScheduleInitialCameraFit(
    TravelDestination place,
    List<PoiDisplay> pois,
  ) {
    // The host transaction owns the one country → city descent. An initial
    // fit or pitch restore here would become the second/third automatic move.
    // A POI detail deep link owns its camera as well. Letting the generic
    // all-POI fit race it produced the distant City overview seen after the
    // detail screen's map action.
    final deepLinkedPoiId = widget.initialPoiId?.trim();
    if (mapUsesPersistentMapHost ||
        mapUserMovedCamera ||
        (deepLinkedPoiId != null && deepLinkedPoiId.isNotEmpty)) {
      return;
    }
    final hasPois = pois.isNotEmpty;
    if (mapCameraFitPlaceId == place.id && (mapCameraFitUsedPois || !hasPois)) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !mapIsCurrentPlaceMapLocation() || mapUserMovedCamera) {
        return;
      }
      final plan = mapViewportPlanFor(place, pois);
      unawaited(
        mapFitInitialCamera(
          place: place,
          plan: plan,
          poiCount: pois.length,
          usedPois: hasPois,
        ),
      );
    });
  }

  Future<void> mapFitInitialCamera({
    required TravelDestination place,
    required TravelMapViewportPlan plan,
    required int poiCount,
    required bool usedPois,
  }) async {
    if (!mounted || !mapIsCurrentPlaceMapLocation() || mapUserMovedCamera) {
      return;
    }
    final fitted = await mapExecuteCameraIntentFailSoft(
      MapCameraIntent(
        kind: MapCameraIntentKind.fitCity,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.sceneTransition,
        target: MapGeoPoint(
          plan.targetCenter.latitude,
          plan.targetCenter.longitude,
        ),
        zoom: plan.targetZoom,
        pitch: mapIsThreeDimensional ? travelPlaceMapCityPitch : 0,
        insets: const MapViewportInsets(
          left: 46,
          top: 132,
          right: 46,
          bottom: 168,
        ),
      ),
      noteKey: 'initial-fit:${place.id}',
      noteContext: 'initial city viewport fit',
    );
    if (!mounted || !fitted) return;

    final center = plan.targetCenter;
    final nextZoom = plan.preferredZoomFor(
      minMapZoom: mapTravelMapMinZoom,
      maxMapZoom: mapTravelMapMaxZoom,
    );
    final nextTier = mapZoomTier(nextZoom);
    final offsetMeters = LocationService.distanceBetween(
      place.lat,
      place.lon,
      center.latitude,
      center.longitude,
    );
    mapLogTravelPlaceMap(
      '[TravelMap] camera fit place=${place.id} feature=${place.featureCode} '
      'center=(${center.latitude.toStringAsFixed(5)},${center.longitude.toStringAsFixed(5)}) '
      'offset=${offsetMeters.toStringAsFixed(0)}m zoom=${nextZoom.toStringAsFixed(2)} '
      'pois=$poiCount usedPois=$usedPois',
    );

    mapCameraFitPlaceId = place.id;
    mapCameraFitUsedPois = usedPois;
    if (mapCurrentZoom != nextZoom || mapCurrentZoomTier != nextTier) {
      mapUpdate(() {
        mapCurrentZoom = nextZoom;
        mapCurrentCenter = center;
        mapCurrentZoomTier = nextTier;
        mapLastObservedZoomTier = nextTier;
        mapMapGestureActive = false;
      });
    } else {
      mapCurrentZoom = nextZoom;
      mapCurrentCenter = center;
      mapCurrentZoomTier = nextTier;
      mapLastObservedZoomTier = nextTier;
    }
    mapRememberCamera();
  }

  Future<bool> mapExecuteCameraIntentFailSoft(
    MapCameraIntent intent, {
    required String noteKey,
    required String noteContext,
  }) async {
    final controller = mapMapController;
    if (controller == null || !mapIsMapControllerActive(controller)) {
      return false;
    }
    final lease = mapNativeRuntime.lease;
    mapProgrammaticCameraMove = true;
    final currentCenter = mapCurrentCenter ?? const mgl.LatLng(0, 0);
    final current = MapCameraSnapshot(
      center: MapGeoPoint(currentCenter.latitude, currentCenter.longitude),
      zoom: mapCurrentZoom,
      pitch: mapCurrentPitch,
      bearing: mapCurrentBearing,
    );
    final plan = MapCameraPlanner.plan(
      intent: intent,
      current: current,
      policy: const MapScenePolicy.city(),
      reduceMotion: AppMotion.reduceMotionOf(context),
      lowCapability: false,
      twoDimensional: !mapIsThreeDimensional,
    );
    mapNativeRuntime.rememberDesiredCamera(lease, plan.target);
    try {
      final outcome = await mapNativeRuntime.run<MapCameraCommandOutcome>(
        lease,
        (adapter) => mapCameraDriver.execute(adapter: adapter, plan: plan),
      );
      final completed =
          outcome == MapCameraCommandOutcome.completed &&
          mapNativeRuntime.isCurrent(lease);
      if (completed) mapNativeRuntime.markCameraCommitted(lease);
      if (!completed) mapProgrammaticCameraMove = false;
      return completed;
    } catch (error) {
      mapProgrammaticCameraMove = false;
      if (!nativeAnnotationIsMapLifecycleError(error)) {
        mapEmitPassWithNotes(
          noteKey,
          'PASS WITH NOTES: Travel Place MapLibre $noteContext failed: $error',
        );
      }
      return false;
    }
  }
}
