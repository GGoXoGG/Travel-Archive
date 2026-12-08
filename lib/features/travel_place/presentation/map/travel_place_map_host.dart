import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../../app/providers/content_providers.dart';
import '../../../../app/providers/database_providers.dart';
import '../../../../app/providers/settings_providers.dart';
import '../../../../app/providers/travel_book_providers.dart';
import '../../../../core/map_engine/core/map_camera_activity_gate.dart';
import '../../../../core/map_engine/core/map_engine_diff.dart';
import '../../../../core/map_engine/core/map_engine_policy.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/map_engine/camera/map_camera_command_arbiter.dart';
import '../../../../core/map_engine/camera/maplibre_camera_driver.dart';
import '../../../../core/map_engine/camera/map_camera_intent.dart';
import '../../../../core/map_engine/scene/map_scene.dart';
import '../../../../core/map_engine/scene/persistent_map_host.dart';
import '../../../../core/map_engine/runtime/map_runtime.dart';
import '../../../../core/map_engine/native_annotations/native_annotation_layer_service.dart';
import '../../../../core/map_engine/performance/map_log_throttle.dart';
import '../../../../core/map_engine/performance/map_performance_monitor.dart';
import '../../../../core/services/map_style_config.dart';
import '../../../../core/services/session_service.dart';
import '../../../../core/utils/city_surface_v2_debug.dart';
import '../../../../core/utils/city_map_handoff.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../place_map/application/place_map_view_state_provider.dart';
import '../../../place_map/domain/place_map_view_state.dart';
import '../../../place_map/domain/poi_display.dart';
import '../../../place_map/domain/poi_surface_policy.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_camera_runtime.dart';
import 'travel_place_map_interactions.dart';
import 'travel_place_map_lifecycle_runtime.dart';
import 'travel_place_map_native_annotation_plan.dart';
import 'travel_place_map_native_runtime.dart';
import 'travel_place_map_runtime_models.dart';
import 'travel_place_map_surface_runtime.dart';
import '../../../../core/map_engine/selection/memory_preview/selected_poi_memory_preview_controller.dart';
import '../../../../core/map_engine/selection/memory_preview/selected_poi_memory_preview_repository.dart';

/// Stateful composition owner for the interactive City Map route.
///
/// This is deliberately the only owner of route lifecycle, MapLibre handles
/// and mutable selection state. Focused modules contain pure planning,
/// presentation leaf widgets, and short-lived sheet-local state; they do not
/// reach back into this host or create a second controller layer.
void mapLogTravelPlaceMap(String message) {
  if (kDebugMode) {
    debugPrint(message);
  }
}

bool travelMapEmitThrottledHotLog({
  required MapLogThrottle throttle,
  required String key,
  required TravelMapHotLogBuilder buildMessage,
  void Function(String message)? emit,
  void Function()? onSuppressed,
  Duration? interval,
}) {
  final decision = throttle.check(key, interval: interval);
  if (!decision.shouldLog) {
    onSuppressed?.call();
    return false;
  }
  (emit ?? mapLogTravelPlaceMap)(buildMessage(decision.suppressedSinceLastLog));
  return true;
}

String mapTravelMapSuppressedSuffix(int suppressed) {
  return suppressed > 0 ? ' suppressedSinceLastLog=$suppressed' : '';
}

class TravelMapCameraSnapshot {
  final mgl.LatLng center;
  final double zoom;
  final double pitch;
  final double bearing;

  const TravelMapCameraSnapshot({
    required this.center,
    required this.zoom,
    required this.pitch,
    required this.bearing,
  });
}

final Map<String, TravelMapCameraSnapshot> mapTravelMapCameraSnapshots = {};

class TravelPlaceMapScreen extends ConsumerStatefulWidget {
  final String countryId;
  final String placeId;
  final String? initialPoiId;
  final bool openedFromList;
  final CityMapHandoff? handoff;
  final VoidCallback? onExit;

  const TravelPlaceMapScreen({
    super.key,
    required this.countryId,
    required this.placeId,
    this.initialPoiId,
    this.openedFromList = false,
    this.handoff,
    this.onExit,
  });

  @override
  ConsumerState<TravelPlaceMapScreen> createState() =>
      TravelPlaceMapScreenState();
}

class TravelPlaceMapScreenState extends ConsumerState<TravelPlaceMapScreen>
    with WidgetsBindingObserver {
  static int mapNextRouteInstanceId = 0;
  // City Map is a geographic surface, not an app-chrome surface. It remains
  // light in every entry path (including Home's "Last Place" deep link) so
  // Country, Nearby and City maps retain the same cartographic language.
  static const MapTheme mapCityMapTheme = MapTheme.light;

  bool mapSeeding = false;
  String? mapLanguageCode;
  String? mapLastPlaceHydrationKey;
  String? mapLastSeedKey;
  String? mapCameraFitPlaceId;
  bool mapCameraFitUsedPois = false;
  bool mapUserMovedCamera = false;
  double mapCurrentZoom = 12;
  mgl.LatLng? mapCurrentCenter;
  int mapCurrentZoomTier = 1;
  int mapLastObservedZoomTier = 1;
  Timer? mapDensityCommitTimer;
  bool mapMapGestureActive = false;
  bool mapMapGestureInProgress = false;
  bool mapStyleReady = false;
  bool mapProgrammaticCameraMove = false;
  DateTime? mapLastCameraUiCommitAt;
  static const Duration mapCameraUiCommitInterval = Duration(milliseconds: 48);
  List<PoiDisplay> mapStableVisiblePois = const <PoiDisplay>[];
  double mapCurrentPitch = travelPlaceMapCityPitch;
  double mapCurrentBearing = 0;
  bool mapIsThreeDimensional = true;
  bool mapDimensionTransitionInFlight = false;
  bool mapIsAddingPlace = false;
  bool mapIsAddPoiSheetOpen = false;
  ModalRoute<dynamic>? mapOwningRoute;
  bool mapTickerModeEnabled = true;
  bool mapRouteInformationListenerAttached = false;
  final PersistentMapHost mapMapHost = PersistentMapHost.instance;
  final MapRuntime mapLocalRuntime = MapRuntime();
  final MapCameraCommandArbiter mapLocalCameraArbiter =
      MapCameraCommandArbiter();
  MapCameraCommandArbiter get mapCameraArbiter => mapUsesPersistentMapHost
      ? mapMapHost.cameraArbiter
      : mapLocalCameraArbiter;
  MapLibreCameraDriver get mapCameraDriver =>
      MapLibreCameraDriver(arbiter: mapCameraArbiter);
  MapRuntime get mapNativeRuntime =>
      mapUsesPersistentMapHost ? mapMapHost.runtime : mapLocalRuntime;
  final Object mapMapHostHandlerOwner = Object();
  bool mapUsesPersistentMapHost = false;
  bool mapHostSceneCommitted = false;
  bool mapCitySceneLeaving = false;
  Future<void>? mapHostSceneCommitFuture;

  final mapMapWidgetKey = GlobalKey(debugLabel: 'travel-place-maplibre-map');
  final mapPreviewOverlayKey = GlobalKey(
    debugLabel: 'travel-place-preview-overlay-plane',
  );
  final mapPreviewMapRectKey = GlobalKey(
    debugLabel: 'travel-place-preview-map-rect',
  );
  final mapPreviewHeaderKey = GlobalKey(
    debugLabel: 'travel-place-preview-top-chrome',
  );
  final mapPreviewControlsKey = GlobalKey(
    debugLabel: 'travel-place-preview-controls',
  );
  final mapPreviewPopupKey = GlobalKey(
    debugLabel: 'travel-place-preview-popup',
  );
  final mapPreviewSheetKey = GlobalKey(
    debugLabel: 'travel-place-preview-sheet',
  );
  mgl.MapLibreMapController? mapMapController;
  NativeAnnotationLayerService? mapNativeAnnotationLayerService;
  final MapLogThrottle mapHotLogThrottle = MapLogThrottle();
  final Map<String, String?> mapHotLogStateKeys = <String, String?>{};
  late final MapPerformanceMonitor mapMapPerformanceMonitor;
  late final SessionService mapSessionService;
  late final MapEnginePolicy mapMapEnginePolicy;
  late final MapCameraActivityGate mapCameraActivityGate;
  late final SelectedPoiMemoryPreviewController mapMemoryPreviewController;
  StreamSubscription<int>? mapMemoryMediaRevisionSubscription;
  int mapMemoryMediaRevision = 0;
  bool mapMemoryPreviewActive = false;
  final MapEngineUpdateGate mapMapEngineUpdateGate = MapEngineUpdateGate();
  Stopwatch? mapStyleLoadStopwatch;
  final mapSheetController = DraggableScrollableController();
  // The controller must have one stable sheet element for its entire route
  // lifetime. This key reinforces that identity while selection overlays are
  // added and removed above the map.
  final mapPoiSheetKey = GlobalKey(debugLabel: 'travel-place-poi-sheet');
  final mapSearchCtrl = TextEditingController();
  final mapSearchFocusNode = FocusNode();
  final Set<String> mapReportedPassWithNotes = <String>{};
  Map<String, PoiDisplay> mapNativePoiByAppId = const <String, PoiDisplay>{};
  Map<String, PoiDisplay> mapNativePoiByDomainId = const <String, PoiDisplay>{};
  Map<String, TravelMapCluster> mapNativeClusterByAppId =
      const <String, TravelMapCluster>{};
  // Map taps resolve only against a source payload confirmed by MapLibre.
  // A planned-but-not-applied payload can otherwise select an invisible POI.
  Map<String, PoiDisplay> mapAppliedNativePoiByAppId =
      const <String, PoiDisplay>{};
  Map<String, PoiDisplay> mapAppliedNativePoiByDomainId =
      const <String, PoiDisplay>{};
  Map<String, TravelMapCluster> mapAppliedNativeClusterByAppId =
      const <String, TravelMapCluster>{};

  String? mapSelectedCategory;
  String? mapRestoredSelectedPoiId;
  bool mapFocusRestoredPoiOnSelection = false;
  // Invalidates every asynchronous selection result when this State starts
  // representing another City (or is disposed). A native tap that began in
  // the previous scene must never select a POI in the next one.
  int mapSelectionEpoch = 0;
  String mapSearchQuery = '';
  PoiDisplay? mapSelectedPoi;

  void mapSuspendSearchFocus() {
    mapSearchFocusNode.unfocus(disposition: UnfocusDisposition.scope);
    mapSearchFocusNode.canRequestFocus = false;
  }

  void mapRestoreSearchFocusEligibility() {
    mapSearchFocusNode.canRequestFocus = true;
  }

  PlaceMapViewState? mapLastCanonicalViewState;
  PlaceMapViewState? mapLastViewState;
  String? mapLastNativeSelectedPoiLogKey;
  var mapNativeAnnotationUpdateHealthy = false;
  int mapMapStyleGeneration = 0;
  int mapNativeAnnotationRuntimeGeneration = 0;
  int mapNativeAnnotationUpdateSequence = 0;
  int mapPoiSuggestionQueryGeneration = 0;
  TravelMapNativePlanInputSignature? mapLastNativePlanSignature;
  TravelMapNativeAnnotationPlan? mapLastNativePlan;
  int? mapLastNativePlanRuntimeGeneration;
  TravelMapPendingNativeAnnotationUpdate? mapPendingNativeAnnotationUpdate;
  final Set<String> mapMapEngineDiagnosticKeys = <String>{};
  String? mapLastActivePlaceSyncKey;
  ProviderContainer? mapProviderContainer;
  late final String mapRouteInstanceId;

  String? get mapAdmin1Code {
    final parts = widget.placeId.split(':');
    if (parts.length == 3 && parts[0] == 'ADM1') {
      final code = parts[2].trim();
      return code.isEmpty ? null : code;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    mapSessionService = ref.read(sessionServiceProvider);
    mapRouteInstanceId = 'place-map-${++mapNextRouteInstanceId}';
    mapMapEnginePolicy = const MapEnginePolicy.travelPlace();
    mapCameraActivityGate = MapCameraActivityGate(
      idleTrailingDelay: mapMapEnginePolicy.cameraIdleTrailingDelay,
    );
    mapMapPerformanceMonitor = MapPerformanceMonitor(
      screen: 'TravelPlace',
      mode: mapMapEnginePolicy.mode.debugName,
    );
    mapMemoryPreviewController = SelectedPoiMemoryPreviewController(
      repository: DatabaseSelectedPoiMemoryPreviewRepository(
        database: ref.read(databaseProvider),
        metrics: ref.read(travelBookPhotoMetricsServiceProvider),
      ),
      project: (latitude, longitude, lease, devicePixelRatio) async {
        return mapNativeRuntime.run(
          lease,
          (adapter) => adapter.projectToFlutterLogicalOffset(
            mgl.LatLng(latitude, longitude),
            devicePixelRatio: devicePixelRatio,
          ),
        );
      },
      prepareImage: (data, targetPixels) async {
        try {
          final provider = ResizeImage.resizeIfNeeded(
            data.cardSize.width > data.cardSize.height ? targetPixels : null,
            data.cardSize.width > data.cardSize.height ? null : targetPixels,
            FileImage(File(data.thumbnailPath)),
          );
          await precacheImage(provider, context);
          return mounted;
        } catch (_) {
          return false;
        }
      },
      requestTopCorrection: mapRequestMemoryPreviewTopCorrection,
    );
    mapMemoryPreviewController.addListener(mapHandleMemoryPreviewStateChanged);
    mapMemoryMediaRevisionSubscription = ref
        .read(databaseProvider)
        .watchUserGeographyRevision(scopes: UserGeographyChangeScope.poi)
        .listen((revision) {
          if (revision == mapMemoryMediaRevision) return;
          mapMemoryMediaRevision = revision;
          if (mapSelectedPoi != null) {
            mapMemoryPreviewController.refreshSelected(mediaRevision: revision);
          }
        });
    mapRestoreCachedCamera();
    mapConfigureExplicitInitialPoiSelection(widget.initialPoiId);
    mapRestoreHandoffCamera();
    mapAttachPersistentMapHostIfAvailable();
    mapCurrentZoomTier = mapZoomTier(mapCurrentZoom, restoration: true);
    mapLastObservedZoomTier = mapCurrentZoomTier;
    mapAttachRouteInformationListener();
    final countryId = widget.countryId;
    final placeId = widget.placeId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          widget.countryId != countryId ||
          widget.placeId != placeId) {
        return;
      }
      mapLaunchSessionWrite(
        mapSessionService.updateLocation(
          countryId: countryId,
          placeId: placeId,
        ),
        operationName: 'initial-location',
      );
    });
  }

  /// Narrow state mutation port for independent feature modules.
  void mapUpdate(VoidCallback mutation) => setState(mutation);

  void mapSelectMemoryPreviewForPoi(
    PoiDisplay poi, {
    required bool cameraStable,
  }) {
    mapMemoryPreviewController.select(
      poiStableId: poi.id,
      poiName: poi.displayName,
      latitude: poi.lat,
      longitude: poi.lon,
      lease: mapNativeRuntime.lease,
      cameraStable: cameraStable,
      mediaRevision: mapMemoryMediaRevision,
    );
  }

  void mapClearMemoryPreview() => mapMemoryPreviewController.clear();

  void mapHandleMemoryPreviewStateChanged() {
    if (!mounted) return;
    final active = mapMemoryPreviewController.state.visible;
    if (active == mapMemoryPreviewActive) return;
    setState(() => mapMemoryPreviewActive = active);
  }

  Future<bool> mapRequestMemoryPreviewTopCorrection(
    Offset logicalScrollDelta,
  ) async {
    if (!logicalScrollDelta.dx.isFinite ||
        !logicalScrollDelta.dy.isFinite ||
        logicalScrollDelta.distance <= 0) {
      return false;
    }
    return mapExecuteCameraIntentFailSoft(
      MapCameraIntent(
        kind: MapCameraIntentKind.memoryPhotoPreviewReveal,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.memoryPhotoPreviewReveal,
        entityId: mapSelectedPoi?.id,
        // MapLibre's screen-space scroll primitive is projection-aware under
        // pitch and bearing and preserves zoom/tilt/bearing atomically.
        screenScrollDelta: logicalScrollDelta,
        durationOverride: const Duration(milliseconds: 160),
      ),
      noteKey: 'memory-photo-preview-correction',
      noteContext: 'memory photo preview reveal correction',
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        mapMemoryPreviewController.onResume();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted ||
              mapSelectedPoi == null ||
              !mapNativeRuntime.readiness.sceneReady ||
              mapMapGestureInProgress) {
            return;
          }
          unawaited(mapMemoryPreviewController.onCameraSettled());
        });
      case AppLifecycleState.inactive ||
          AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        mapMemoryPreviewController.onBackground();
    }
  }

  /// City selection is transient UI state. The only valid initial selection
  /// is an explicit POI deep link carried by the current route.
  void mapConfigureExplicitInitialPoiSelection(String? rawPoiId) {
    mapRestoredSelectedPoiId = null;
    mapFocusRestoredPoiOnSelection = false;
    final initialPoiId = rawPoiId?.trim();
    if (initialPoiId == null || initialPoiId.isEmpty) return;
    mapRestoredSelectedPoiId = initialPoiId;
    mapFocusRestoredPoiOnSelection = true;
  }

  bool mapIsSelectionRequestCurrent({
    required int epoch,
    required String countryId,
    required String placeId,
  }) =>
      mounted &&
      epoch == mapSelectionEpoch &&
      widget.countryId == countryId &&
      widget.placeId == placeId;

  void mapLaunchSessionWrite(
    Future<void> operation, {
    required String operationName,
  }) {
    unawaited(_guardMapSessionWrite(operation, operationName));
  }

  Future<void> _guardMapSessionWrite(
    Future<void> operation,
    String operationName,
  ) async {
    try {
      await operation;
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'memory_map.travel_place_map',
          context: ErrorDescription(
            'while completing map session write: $operationName',
          ),
        ),
      );
    }
  }

  void mapRunDisposeStep(String step, VoidCallback action) {
    try {
      action();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'memory_map.travel_place_map',
          context: ErrorDescription('while disposing map resource: $step'),
        ),
      );
    }
  }

  @override
  void didUpdateWidget(covariant TravelPlaceMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placeId == widget.placeId &&
        oldWidget.countryId == widget.countryId) {
      return;
    }
    mapSelectionEpoch++;
    mapSelectedPoi = null;
    mapRestoreSearchFocusEligibility();
    mapClearMemoryPreview();
    mapConfigureExplicitInitialPoiSelection(widget.initialPoiId);
    mapLastCanonicalViewState = null;
    mapLastViewState = null;
    mapLastPlaceHydrationKey = null;
    mapLastSeedKey = null;
    mapCameraFitPlaceId = null;
    mapCameraFitUsedPois = false;
    mapUserMovedCamera = false;
    mapCurrentCenter = null;
    mapCurrentZoom = 12;
    mapCurrentPitch = travelPlaceMapCityPitch;
    mapCurrentBearing = 0;
    mapSelectedCategory = null;
    mapIsAddingPlace = false;
    mapRestoreCachedCamera();
    mapRestoreHandoffCamera();
    mapCurrentZoomTier = mapZoomTier(mapCurrentZoom, restoration: true);
    mapLastObservedZoomTier = mapCurrentZoomTier;
    mapMapGestureActive = false;
    mapMapGestureInProgress = false;
    mapStableVisiblePois = const <PoiDisplay>[];
    mapNativePoiByAppId = const <String, PoiDisplay>{};
    mapNativePoiByDomainId = const <String, PoiDisplay>{};
    mapNativeClusterByAppId = const <String, TravelMapCluster>{};
    mapAppliedNativePoiByAppId = const <String, PoiDisplay>{};
    mapAppliedNativePoiByDomainId = const <String, PoiDisplay>{};
    mapAppliedNativeClusterByAppId = const <String, TravelMapCluster>{};
    mapPendingNativeAnnotationUpdate = null;
    mapNativeAnnotationUpdateSequence++;
    mapMapEngineUpdateGate.resetAll();
    mapMapEngineUpdateGate.resetForStyleGeneration(mapMapStyleGeneration);
    mapCameraActivityGate.clearPendingUpdate();
    mapMapEngineDiagnosticKeys.clear();
    mapHotLogStateKeys.clear();
    mapLastNativeSelectedPoiLogKey = null;
    mapNativeAnnotationUpdateHealthy = false;
    mapInvalidateNativePlanCache(runtimeReset: true);
    mapDensityCommitTimer?.cancel();
    mapSearchQuery = '';
    mapSearchCtrl.clear();
    mapLastActivePlaceSyncKey = null;
    final countryId = widget.countryId;
    final placeId = widget.placeId;
    mapLaunchSessionWrite(
      mapSessionService.updateLocation(countryId: countryId, placeId: placeId),
      operationName: 'updated-location',
    );
    mapScheduleActiveRouteSync(mapIsScreenActive());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Route and TickerMode are inherited values. Keep their latest values
    // while this element is active, rather than looking them up from router
    // callbacks that can arrive after the element has started deactivating.
    mapOwningRoute = ModalRoute.of(context);
    mapTickerModeEnabled = TickerMode.valuesOf(context).enabled;
    mapProviderContainer ??= ProviderScope.containerOf(context, listen: false);
    final nextLanguageCode = Localizations.localeOf(context).languageCode;
    if (mapLanguageCode == nextLanguageCode) return;
    mapLanguageCode = nextLanguageCode;
    mapScheduleActiveRouteSync(mapIsScreenActive());
  }

  @override
  void activate() {
    super.activate();
    mapAttachRouteInformationListener();
  }

  @override
  void deactivate() {
    // A GoRouter notification can be delivered as a predictive-back pop
    // deactivates this screen. Detach before the element loses its ancestors;
    // activate() reattaches if Flutter reinserts the state.
    mapDetachRouteInformationListener();
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    mapSelectionEpoch++;
    mapSelectedPoi = null;
    mapRestoredSelectedPoiId = null;
    citySurfaceV2Log(
      'map screen disposed place=${widget.placeId} '
      'instance=$mapRouteInstanceId',
    );
    try {
      // Every cleanup step is isolated. A provider/native/session failure must
      // never prevent frame callbacks, timers, controllers or super.dispose
      // from being released.
      mapRunDisposeStep('view-state tombstone', () {
        disposedPlaceMapRoutes.markDisposed(mapRouteInstanceId);
      });
      mapRunDisposeStep('view-state provider', mapInvalidateViewStateProvider);
      mapRunDisposeStep(
        'route information listener',
        mapDetachRouteInformationListener,
      );
      mapRunDisposeStep('density timer', () => mapDensityCommitTimer?.cancel());
      mapRunDisposeStep(
        'memory media revision',
        () => unawaited(
          mapMemoryMediaRevisionSubscription?.cancel() ?? Future<void>.value(),
        ),
      );
      mapRunDisposeStep('memory preview', mapMemoryPreviewController.dispose);
      if (mapUsesPersistentMapHost) {
        mapRunDisposeStep(
          'persistent host handlers',
          () => mapMapHost.detachCityHandlers(mapMapHostHandlerOwner),
        );
      }
      mapStyleReady = false;
      mapPendingNativeAnnotationUpdate = null;
      mapNativeAnnotationUpdateSequence++;
      mapRunDisposeStep('camera activity gate', mapCameraActivityGate.dispose);
      if (!mapUsesPersistentMapHost) {
        mapRunDisposeStep('camera arbiter', mapLocalCameraArbiter.dispose);
      }
      mapRunDisposeStep('camera snapshot', mapRememberCamera);
      mapRunDisposeStep('scene persistence enqueue', () {
        mapPersistScene(force: true);
      });
      mapNativeAnnotationLayerService = null;
      if (!mapUsesPersistentMapHost) {
        mapLocalRuntime.detach(expectedController: mapMapController);
      }
      mapMapController = null;
      mapRunDisposeStep(
        'performance monitor',
        mapMapPerformanceMonitor.dispose,
      );
      mapRunDisposeStep('active route clear', () {
        mapScheduleActiveRouteClearAfterDispose(mapActiveRouteToken);
      });
      mapRunDisposeStep('search controller', mapSearchCtrl.dispose);
      mapRunDisposeStep('search focus node', mapSearchFocusNode.dispose);
      mapRunDisposeStep('sheet controller', mapSheetController.dispose);
    } finally {
      super.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    // Keep the already-rendered map in the tree while a detail route is on top.
    // The DB-backed provider is detached below, but the cached view state keeps
    // the native map/controller and exact camera available to predictive back.
    final isScreenActive = mapIsScreenActive();
    if (!isScreenActive) {
      mapScheduleActiveRouteSync(false);
      return mapBuildCityMapPopScope(
        child: mapBuildPreservedMap(context, l10n),
      );
    }

    final activeRoute = ref.watch(activePlaceMapRouteProvider);
    mapScheduleActiveRouteSync(true, force: activeRoute != mapActiveRouteToken);
    if (activeRoute != mapActiveRouteToken) {
      return mapBuildCityMapPopScope(
        child: mapBuildPreservedMap(context, l10n, showProgress: true),
      );
    }

    final admin1Code = mapAdmin1Code;
    final viewStateArgs = PlaceMapViewStateArgs(
      countryId: widget.countryId,
      placeId: widget.placeId,
      admin1Code: admin1Code,
      routeInstanceId: mapRouteInstanceId,
      languageCode: locale.languageCode,
    );
    final viewStateAsync = ref.watch(placeMapViewStateProvider(viewStateArgs));
    final mapFilter = PlaceMapFilterState(
      category: mapSelectedCategory,
      searchQuery: mapSearchQuery,
    );
    final surfacePolicy = ref.watch(poiSurfacePolicyProvider);
    final localizedContent = ref.watch(localizedContentServiceProvider);

    return mapBuildCityMapPopScope(
      child: viewStateAsync.when(
        data: (canonicalViewState) {
          final viewState = derivePlaceMapViewState(
            canonical: canonicalViewState,
            filter: mapFilter,
            policy: surfacePolicy,
            localizedContent: localizedContent,
          );
          if (viewState.place != null && !viewState.isNotFound) {
            mapLastCanonicalViewState = canonicalViewState;
            mapLastViewState = viewState;
            mapScheduleRestoredSelection(viewState);
          }
          return mapBuildMapScaffold(
            context,
            body: mapBuildMapSurface(
              context,
              child: mapBuildMapBody(
                context,
                l10n,
                viewState,
                isViewLoading: false,
                hasViewError: false,
              ),
            ),
          );
        },
        loading: () {
          final cachedCanonical = mapLastCanonicalViewState;
          final cached = cachedCanonical == null
              ? null
              : derivePlaceMapViewState(
                  canonical: cachedCanonical,
                  filter: mapFilter,
                  policy: surfacePolicy,
                  localizedContent: localizedContent,
                );
          if (cached != null) {
            return mapBuildMapScaffold(
              context,
              body: mapBuildMapSurface(
                context,
                child: mapBuildMapBody(
                  context,
                  l10n,
                  cached,
                  isViewLoading: true,
                  hasViewError: false,
                ),
              ),
            );
          }
          return mapBuildPreparingCitySurface(context, l10n);
        },
        error: (e, _) {
          final cachedCanonical = mapLastCanonicalViewState;
          final cached = cachedCanonical == null
              ? null
              : derivePlaceMapViewState(
                  canonical: cachedCanonical,
                  filter: mapFilter,
                  policy: surfacePolicy,
                  localizedContent: localizedContent,
                );
          if (cached != null) {
            return mapBuildMapScaffold(
              context,
              body: mapBuildMapSurface(
                context,
                child: mapBuildMapBody(
                  context,
                  l10n,
                  cached,
                  isViewLoading: false,
                  hasViewError: true,
                ),
              ),
            );
          }
          if (mapUsesPersistentMapHost && !mapHostSceneCommitted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) mapAbortPersistentCityPreparation(e);
            });
          }
          return mapBuildPreparingCitySurface(
            context,
            l10n,
            error: true,
            onRetry: () =>
                ref.invalidate(placeMapViewStateProvider(viewStateArgs)),
          );
        },
      ),
    );
  }
}
