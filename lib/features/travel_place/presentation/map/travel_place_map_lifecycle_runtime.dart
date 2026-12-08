import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../../app/design/app_design.dart';
import '../../../../app/providers/settings_providers.dart';
import '../../../../app/router.dart';
import '../../../../core/map_engine/camera/map_camera_command_arbiter.dart';
import '../../../../core/map_engine/camera/map_camera_intent.dart';
import '../../../../core/map_engine/camera/maplibre_camera_driver.dart';
import '../../../../core/map_engine/adapter/maplibre_adapter.dart';
import '../../../../core/map_engine/native_annotations/native_annotation_layer_service.dart';
import '../../../../core/map_engine/scene/map_scene.dart';
import '../../../../core/map_engine/scene/map_scene_restoration.dart';
import '../../../../core/map_engine/scene/persistent_map_host.dart';
import '../../../../core/services/map_style_config.dart';
import '../../../../core/utils/city_surface_v2_debug.dart';
import '../../../../core/utils/city_map_handoff.dart';
import '../../../place_map/application/place_map_view_state_provider.dart';
import 'travel_place_map_actions.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_camera_runtime.dart';
import 'travel_place_map_host.dart';
import 'travel_place_map_interactions.dart';
import '../../../../core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';

/// Persistent-host scene handoff, session restoration, and route ownership.
extension TravelMapLifecycleRuntime on TravelPlaceMapScreenState {
  Future<void> mapSetClusterVisibility(
    MapLibreAdapter adapter,
    bool visible,
  ) async {
    for (final layer in [
      NativeAnnotationLayerIds.cityReferenceClusterCircleLayerId,
      NativeAnnotationLayerIds.cityReferenceClusterCountLayerId,
    ]) {
      await adapter.setLayerVisibility(layer, visible && !mapCitySceneLeaving);
    }
  }

  void mapRestoreHandoffCamera() {
    final handoff = widget.handoff;
    if (handoff == null || mapCurrentCenter != null) return;
    if (!handoff.latitude.isFinite ||
        !handoff.longitude.isFinite ||
        handoff.latitude.abs() > 90 ||
        handoff.longitude.abs() > 180) {
      return;
    }
    mapCurrentCenter = mgl.LatLng(handoff.latitude, handoff.longitude);
    mapCurrentZoom = handoff.zoom
        .clamp(mapTravelMapMinZoom, mapTravelMapMaxZoom)
        .toDouble();
    mapCurrentPitch = handoff.pitch
        .clamp(0, travelPlaceMapCityPitch)
        .toDouble();
    mapIsThreeDimensional = mapCurrentPitch > 1;
    mapCurrentBearing = handoff.bearing;
  }

  void mapAttachPersistentMapHostIfAvailable() {
    // A host is available only for an in-app country → city handoff. A direct
    // deep link intentionally falls through to the one cold-start City map.
    final handoff = widget.handoff;
    final controller = mapMapHost.controller;
    final hostCountryId = handoff?.hostCountryId ?? widget.countryId;
    final ownsCountry = mapMapHost.ownsCountry(hostCountryId);
    final styleReady = mapMapHost.isStyleReady;
    final annotationsReady = mapMapHost.annotationLayerService != null;
    if (handoff == null ||
        controller == null ||
        !ownsCountry ||
        !styleReady ||
        !annotationsReady) {
      citySurfaceV2Log(
        'persistent-map-host attach rejected '
        'handoff=${handoff != null} controller=${controller != null} '
        'ownsCountry=$ownsCountry styleReady=$styleReady '
        'annotationRuntimeReady=$annotationsReady',
      );
      if (handoff != null) {
        // A handoff-backed overlay must never fall through to the cold-start
        // City map. During a Country route replacement that would mount a
        // second Android platform view beside the incoming Country map and can
        // fail with an uncaught PlatformException. Reserve the persistent path
        // for this short-lived State and remove the stale overlay next frame.
        mapUsesPersistentMapHost = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          mapAbortPersistentCityPreparation(
            StateError('Persistent map host rejected the City handoff.'),
          );
        });
      }
      return;
    }
    mapUsesPersistentMapHost = true;
    mapMapController = controller;
    mapStyleReady = true;
    mapMapStyleGeneration = mapMapHost.state.styleGeneration;
    mapNativeAnnotationLayerService = mapMapHost.annotationLayerService;
    mapMapHost.attachCityHandlers(
      owner: mapMapHostHandlerOwner,
      onClick: (details) => unawaited(mapHandleMapClick(details)),
      onLongClick: (details) {
        final place = mapLastViewState?.place;
        if (place != null) {
          unawaited(
            mapHandleMapLongClick(
              place,
              details.coordinates,
              screenPoint: details.point,
            ),
          );
        }
      },
      onCameraMove: mapHandleCameraMove,
      onCameraIdle: mapHandleCameraIdle,
      onMapIdle: mapHandleMapIdle,
    );
    citySurfaceV2Log(
      'persistent-map-host attached '
      'mapHostId=${mapMapHost.state.hostId} '
      'controllerId=${identityHashCode(controller)} '
      'styleGeneration=${mapMapHost.state.styleGeneration}',
    );
  }

  Future<void> mapCommitPersistentCityScene() {
    final handoff = widget.handoff;
    if (!mapUsesPersistentMapHost ||
        mapHostSceneCommitted ||
        handoff == null ||
        handoff.sceneCommit.isCompleted) {
      return Future<void>.value();
    }
    final inFlight = mapHostSceneCommitFuture;
    if (inFlight != null) return inFlight;
    final commit = mapRunPersistentCitySceneCommit(handoff);
    mapHostSceneCommitFuture = commit;
    return commit;
  }

  Future<void> mapRunPersistentCitySceneCommit(CityMapHandoff handoff) async {
    final controller = mapMapHost.controller;
    if (controller == null || controller.isDisposed) {
      mapAbortPersistentCityPreparation(
        StateError('Persistent map host is unavailable.'),
      );
      return;
    }

    try {
      citySurfaceV2Log(
        'persistent-map-host commit start '
        'cameraTransactionId=${handoff.sceneCommit.transactionId} '
        'controllerId=${identityHashCode(controller)}',
      );
      final reduceMotion = AppMotion.reduceMotionOf(context);
      final readiness = handoff.readinessTicket;
      if (!readiness.markCameraTargetKnown()) {
        throw StateError('City transition camera target is stale.');
      }
      final runtimeLease = mapNativeRuntime.lease;
      final currentPosition = await mapNativeRuntime.run<mgl.CameraPosition?>(
        runtimeLease,
        (adapter) => adapter.queryCameraPosition(),
      );
      if (!mapNativeRuntime.isCurrent(runtimeLease)) {
        throw StateError(
          'City runtime ownership changed before camera commit.',
        );
      }
      final current = MapCameraSnapshot(
        center: MapGeoPoint(
          currentPosition?.target.latitude ?? handoff.latitude,
          currentPosition?.target.longitude ?? handoff.longitude,
        ),
        zoom: currentPosition?.zoom ?? handoff.zoom,
        pitch: currentPosition?.tilt ?? 0,
        bearing: currentPosition?.bearing ?? 0,
      );
      final plan = MapCameraPlanner.plan(
        intent: MapCameraIntent(
          kind: MapCameraIntentKind.descendToCity,
          scene: MapSceneKind.city,
          origin: MapCameraOrigin.sceneTransition,
          target: MapGeoPoint(handoff.latitude, handoff.longitude),
          zoom: handoff.zoom,
          pitch: handoff.pitch,
          bearing: handoff.bearing,
          durationOverride: AppMotion.mapSceneDescent,
        ),
        current: current,
        policy: const MapScenePolicy.city(),
        reduceMotion: reduceMotion,
        lowCapability: false,
        twoDimensional: !mapIsThreeDimensional,
      );
      // Do not introduce a renderer/style mutation at the destination frame.
      // The City source is already healthy at this point, so prepare its
      // visual policy before the one continuous camera command.  MapLibre can
      // then compile symbols/buildings while the Country surface still owns
      // the visual context instead of popping labels and 3D at camera idle.
      mapNativeRuntime.rememberDesiredCamera(runtimeLease, plan.target);
      final outcome = await mapNativeRuntime.run<MapCameraCommandOutcome>(
        runtimeLease,
        (adapter) async {
          await registerCityPoiIcons(adapter);
          await mapSetClusterVisibility(adapter, false);
          await adapter.setLayerVisibility(
            MapStyleConfig.buildingLayerId,
            mapIsThreeDimensional && !reduceMotion,
          );
          await mapHideProviderPoiLabelsForCity(adapter);
          return MapLibreCameraDriver(
            arbiter: mapMapHost.cameraArbiter,
          ).execute(adapter: adapter, plan: plan);
        },
      );
      if (outcome != MapCameraCommandOutcome.completed ||
          !mapNativeRuntime.isCurrent(runtimeLease)) {
        throw StateError('City camera transaction did not complete: $outcome');
      }
      mapNativeRuntime.markCameraCommitted(runtimeLease);
      if (!mapNativeRuntime.isCurrent(runtimeLease)) {
        throw StateError('City runtime ownership changed after camera commit.');
      }
      // Driver completion is the authoritative camera commit. Camera-idle is
      // still observed for density work, but it is not a scene-readiness gate.
      readiness.markCameraSettled();
      if (controller.isDisposed) {
        throw StateError('Persistent map host was disposed during City entry.');
      }
      if (!readiness.markAnnotationsCommitted()) {
        throw StateError('City annotations could not be committed.');
      }
      await mapNativeRuntime.run<void>(
        runtimeLease,
        (adapter) => mapSetClusterVisibility(adapter, true),
      );
      if (!mapNativeRuntime.isCurrent(runtimeLease)) {
        throw StateError(
          'City runtime ownership changed while restoring cluster counts.',
        );
      }
      // MapLibre `onMapIdle` can wait on tile/network work and is therefore a
      // diagnostic signal, not an interaction gate. Once the camera is settled
      // and the healthy City annotation source has committed, wait for the next
      // Flutter frame so City chrome and the existing persistent map switch as
      // one visual transaction. Map tiles may continue filling progressively.
      await WidgetsBinding.instance.endOfFrame;
      mapNativeRuntime.markFirstAppCommittedFrame(runtimeLease);
      if (!mapNativeRuntime.readiness.sceneReady) {
        throw StateError('City composite runtime readiness was not satisfied.');
      }
      if (!readiness.markFirstVisualFrame()) {
        throw StateError('City first visual frame became stale.');
      }
      if (!readiness.markInteractive()) {
        throw StateError('City stable frame became stale before interaction.');
      }
      if (!mounted) return;
      mapMapHost.commitCityTransaction(
        transactionId: handoff.sceneCommit.transactionId,
        threeDimensional: mapIsThreeDimensional,
      );
      mapUpdate(() => mapHostSceneCommitted = true);
      handoff.sceneCommit.succeed();
      citySurfaceV2Log(
        'persistent-map-host mapHostId=${mapMapHost.state.hostId} '
        'controllerId=${identityHashCode(controller)} '
        'styleGeneration=${mapMapHost.state.styleGeneration} '
        'fromScene=country toScene=city dataReady=true annotationReady=true '
        'interactionGatedByMapIdle=false '
        'cameraTransactionId=${handoff.sceneCommit.transactionId} '
        'mapCreatedCount=${mapMapHost.state.mapCreatedCount} '
        'styleLoadedCount=${mapMapHost.state.styleLoadedCount} '
        'transitionElapsedMs=${handoff.sceneCommit.stopwatch.elapsedMilliseconds}',
      );
    } catch (error, stackTrace) {
      mapAbortPersistentCityPreparation(error, stackTrace);
    }
  }

  Future<void> mapHideProviderPoiLabelsForCity(MapLibreAdapter adapter) async {
    final layerIds = <String>{
      ...MapStyleConfig.knownOpenFreeMapBasePoiSymbolLayerIds,
      ...MapStyleConfig.basePoiCompanionLayerIds,
      ...MapStyleConfig.knownOpenFreeMapSettlementLabelLayerIds,
    };
    for (final layerId in layerIds) {
      try {
        await adapter.setLayerVisibility(layerId, false);
      } catch (_) {
        // A provider style may omit a known layer; City annotation rendering
        // remains valid and the native service reports actual setup failures.
      }
    }
  }

  void mapAbortPersistentCityPreparation(
    Object error, [
    StackTrace? stackTrace,
  ]) {
    final handoff = widget.handoff;
    if (!mapUsesPersistentMapHost || handoff == null) return;
    if (!handoff.sceneCommit.isCompleted) {
      handoff.sceneCommit.fail(error, stackTrace);
    }
    handoff.readinessTicket.fail(error, stackTrace);
    if (!mounted) return;
    final onExit = widget.onExit;
    if (onExit != null) {
      // Remove the overlay request before the host notifies its Country scene.
      // Otherwise the City child can be rebuilt once with a released/stale
      // controller during a route transition.
      onExit();
      mapMapHost.cancelCityTransaction(handoff.sceneCommit.transactionId);
    } else {
      mapMapHost.cancelCityTransaction(handoff.sceneCommit.transactionId);
      context.pop();
    }
  }

  void mapLeaveCityScene() {
    if (mapUsesPersistentMapHost) {
      unawaited(mapLeavePersistentCityScene());
      return;
    }
    if (mounted) context.pop();
  }

  Future<void> mapLeavePersistentCityScene() async {
    final handoff = widget.handoff;
    if (!mapHostSceneCommitted && handoff != null) {
      mapAbortPersistentCityPreparation(
        StateError('City scene was cancelled before commit.'),
      );
      return;
    }
    if (!mounted) return;

    // Latch before awaiting so queued source updates cannot restore clusters
    // during the return camera animation.
    if (mapCitySceneLeaving) return;
    mapCitySceneLeaving = true;
    final runtimeLease = mapNativeRuntime.lease;
    try {
      await mapNativeRuntime.run<void>(
        runtimeLease,
        (adapter) => mapSetClusterVisibility(adapter, false),
      );
    } catch (_) {
      // Returning to Country must remain possible if the style was replaced.
    }
    if (!mounted) return;

    final onExit = widget.onExit;
    if (onExit != null) {
      // Dismiss first so a host scene notification cannot remount this overlay
      // while Navigator is replacing or popping the Country route.
      onExit();
      mapMapHost.returnToCountry();
      return;
    }
    mapMapHost.returnToCountry();
    if (mounted) context.pop();
  }

  String get mapCameraCacheKey => '${widget.countryId}:${widget.placeId}';
  String get mapCameraSessionKey => 'place:$mapCameraCacheKey';

  void mapRestoreCachedCamera() {
    final cached = mapTravelMapCameraSnapshots[mapCameraCacheKey];
    final persisted = ref
        .read(sessionServiceProvider)
        .restoreMapSceneFor(
          mapCameraSessionKey,
          fallbackScene: MapSceneKind.city,
        );
    if (persisted != null) {
      mapSelectedCategory = persisted.filters.isEmpty
          ? null
          : persisted.filters.first;
    }
    final center =
        cached?.center ??
        (persisted == null
            ? null
            : mgl.LatLng(
                persisted.camera.center.latitude,
                persisted.camera.center.longitude,
              ));
    if (center == null) return;
    mapCurrentCenter = center;
    mapCurrentZoom = (cached?.zoom ?? persisted!.camera.zoom)
        .clamp(mapTravelMapMinZoom, mapTravelMapMaxZoom)
        .toDouble();
    mapCurrentPitch =
        (cached?.pitch ?? persisted?.camera.pitch ?? travelPlaceMapCityPitch)
            .clamp(0, travelPlaceMapCityPitch)
            .toDouble();
    mapIsThreeDimensional = mapCurrentPitch > 1;
    mapCurrentBearing = cached?.bearing ?? persisted?.camera.bearing ?? 0;
    mapUserMovedCamera = true;
  }

  void mapRememberCamera() {
    final center = mapCurrentCenter;
    if (center == null) return;
    final key = mapCameraCacheKey;
    mapTravelMapCameraSnapshots.remove(key);
    mapTravelMapCameraSnapshots[key] = TravelMapCameraSnapshot(
      center: center,
      zoom: mapCurrentZoom,
      pitch: mapCurrentPitch,
      bearing: mapCurrentBearing,
    );
    if (mapTravelMapCameraSnapshots.length > 24) {
      mapTravelMapCameraSnapshots.remove(
        mapTravelMapCameraSnapshots.keys.first,
      );
    }
  }

  void mapPersistScene({bool force = false}) {
    final center = mapCurrentCenter;
    if (center == null) return;
    mapLaunchSessionWrite(
      mapSessionService.updateMapScene(
        mapCameraSessionKey,
        MapSceneRestorationSnapshot(
          scene: MapSceneKind.city,
          camera: MapCameraSnapshot(
            center: MapGeoPoint(center.latitude, center.longitude),
            zoom: mapCurrentZoom,
            pitch: mapCurrentPitch,
            bearing: mapCurrentBearing,
          ),
          // POI selection is a transient result of an explicit tap/deep link,
          // never restorable session state. Writing null also scrubs legacy
          // snapshots that persisted a selected POI.
          selectedEntity: null,
          filters: mapSelectedCategory == null
              ? const <String>{}
              : <String>{mapSelectedCategory!},
          timestamp: DateTime.now().toUtc(),
        ),
        force: force,
      ),
      operationName: 'persist-scene',
    );
  }

  void mapInvalidateViewStateProvider() {
    final container = mapProviderContainer;
    if (container == null) return;
    try {
      container.invalidate(
        placeMapViewStateProvider(
          PlaceMapViewStateArgs(
            countryId: widget.countryId,
            placeId: widget.placeId,
            admin1Code: mapAdmin1Code,
            routeInstanceId: mapRouteInstanceId,
            languageCode: mapLanguageCode ?? 'en',
          ),
        ),
      );
    } catch (_) {
      // Provider container may already be disposed during app shutdown.
    }
  }

  ActivePlaceMapRoute get mapActiveRouteToken {
    return ActivePlaceMapRoute(
      countryId: widget.countryId,
      placeId: widget.placeId,
      routeInstanceId: mapRouteInstanceId,
    );
  }

  void mapSetActiveRoute(ActivePlaceMapRoute route) {
    final container = mapProviderContainer;
    if (container == null || !mounted) return;
    container.read(activePlaceMapRouteProvider.notifier).setActive(route);
  }

  void mapClearActiveRoute(ActivePlaceMapRoute route) {
    final container = mapProviderContainer;
    if (container == null) return;
    container.read(activePlaceMapRouteProvider.notifier).clearIfActive(route);
  }

  void mapScheduleActiveRouteClearAfterDispose(ActivePlaceMapRoute route) {
    final container = mapProviderContainer;
    if (container == null) return;
    Future<void>(() {
      container.read(activePlaceMapRouteProvider.notifier).clearIfActive(route);
    });
  }

  void mapAttachRouteInformationListener() {
    if (mapRouteInformationListenerAttached) return;
    routerProvider.routerDelegate.addListener(mapHandleRouteInformationChanged);
    mapRouteInformationListenerAttached = true;
  }

  void mapDetachRouteInformationListener() {
    if (!mapRouteInformationListenerAttached) return;
    routerProvider.routerDelegate.removeListener(
      mapHandleRouteInformationChanged,
    );
    mapRouteInformationListenerAttached = false;
  }

  void mapHandleRouteInformationChanged() {
    if (!mounted) return;
    mapLastActivePlaceSyncKey = null;
    mapScheduleActiveRouteSync(mapIsScreenActive());
  }

  void mapScheduleActiveRouteSync(bool isActive, {bool force = false}) {
    final route = mapActiveRouteToken;
    final key =
        '${route.countryId}:${route.placeId}:${route.routeInstanceId}:$isActive';
    if (!force && mapLastActivePlaceSyncKey == key) return;
    mapLastActivePlaceSyncKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Future<void>.microtask(() {
        if (!mounted) return;
        final stillActive = mapIsScreenActive();
        if (isActive && stillActive) {
          mapSetActiveRoute(route);
        } else {
          mapClearActiveRoute(route);
        }
      });
    });
  }

  bool mapIsScreenActive() {
    // The in-place City widget shares Country's route. It is active while that
    // route is current, but must still become inactive when Detail or another
    // route covers it. Native-controller ownership is checked separately in
    // [mapIsMapControllerActive].
    if (!mounted || !mapTickerModeEnabled) return false;
    final route = mapOwningRoute;
    if (mapUsesPersistentMapHost) return route == null || route.isCurrent;
    if (mapIsCurrentPlaceMapLocation()) return true;
    return route == null || route.isCurrent;
  }

  bool mapIsCurrentPlaceMapLocation() {
    // The in-place Country → City handoff deliberately does not push a new
    // GoRouter location: keeping the country route mounted is what preserves
    // the one Android platform map. Treat that owned City scene as current;
    // otherwise every native operation (most visibly POI taps) is rejected
    // solely because the URL still names the country route.
    if (mapUsesPersistentMapHost &&
        mapMapHost.state.scene == PersistentMapHostScene.city &&
        mapMapHost.ownsCountry(
          widget.handoff?.hostCountryId ?? widget.countryId,
        )) {
      return true;
    }
    final lastMatch =
        routerProvider.routerDelegate.currentConfiguration.lastOrNull;
    if (lastMatch == null) return false;
    final uri = Uri.parse(lastMatch.matchedLocation);
    final segments = uri.pathSegments;
    if (segments.length != 5) return false;
    if (segments[0] != 'country' ||
        segments[2] != 'destination' ||
        segments[4] != 'map') {
      return false;
    }
    return mapDecodePathSegment(segments[1]) == widget.countryId &&
        mapDecodePathSegment(segments[3]) == widget.placeId;
  }

  String mapDecodePathSegment(String segment) {
    try {
      return Uri.decodeComponent(segment);
    } catch (_) {
      return segment;
    }
  }

  bool mapIsMapControllerActive(mgl.MapLibreMapController controller) {
    return mounted &&
        mapIsCurrentPlaceMapLocation() &&
        mapStyleReady &&
        !controller.isDisposed &&
        identical(mapMapController, controller);
  }
}
