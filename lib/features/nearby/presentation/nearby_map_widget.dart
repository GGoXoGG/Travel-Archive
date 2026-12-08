import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../app/design/app_design.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/travel_book_providers.dart';
import '../../../core/map_engine/camera/map_camera_command_arbiter.dart';
import '../../../core/map_engine/camera/map_camera_intent.dart';
import '../../../core/map_engine/camera/maplibre_camera_driver.dart';
import '../../../core/database/app_database.dart';
import '../../../core/map_engine/device/map_device_capability.dart';
import '../../../core/map_engine/location/current_location_layer_service.dart';
import '../../../core/map_engine/native_annotations/native_cluster_layer_service.dart';
import '../../../core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';
import '../../../core/map_engine/poi_visuals/semantic_poi_visual_scale.dart';
import '../../../core/map_engine/runtime/map_runtime.dart';
import '../../../core/map_engine/runtime/map_renderer_visibility_policy.dart';
import '../../../core/map_engine/runtime/map_runtime_state.dart';
import '../../../core/map_engine/selection/memory_preview/selected_poi_memory_preview_controller.dart';
import '../../../core/map_engine/selection/memory_preview/selected_poi_memory_preview_models.dart';
import '../../../core/map_engine/selection/memory_preview/selected_poi_memory_preview_repository.dart';
import '../../../core/map_engine/selection/memory_preview/selected_poi_memory_preview_widget.dart';
import '../../../core/map_engine/scene/map_scene.dart';
import '../../../core/map_engine/scene/map_scene_restoration.dart';
import '../../../core/map_engine/scene/map_scene_transition_coordinator.dart';
import '../../../core/map_engine/selection/map_selection.dart';
import '../../../core/map_engine/style/map_visual_tokens.dart';
import '../../../core/performance/performance_diagnostics.dart';
import '../../../core/services/app_settings_service.dart';
import '../../../core/services/map_style_config.dart';
import '../../../core/services/session_service.dart';
import '../../../core/widgets/app_map_widget.dart';
import '../../../core/widgets/map_place_picker_pin.dart';
import '../../../l10n/app_localizations.dart';
import '../../travel_place/presentation/map/travel_place_map_basics.dart';
import '../../travel_place/application/travel_map_poi_discovery.dart';
import '../application/nearby_discovery_provider.dart';
import 'nearby_poi_map_presentation.dart';

/// The coordinate and map-backed suggestions chosen from Nearby.
///
/// This is intentionally the same vector-tile suggestion model City uses;
/// Nearby only owns the map lifecycle, while the screen owns the confirmation
/// and shared POI editor flow.
class NearbyMapPoiAddTarget {
  final mgl.LatLng coordinates;
  final List<TravelMapPoiSuggestion> suggestions;

  const NearbyMapPoiAddTarget({
    required this.coordinates,
    required this.suggestions,
  });
}

/// MapLibre-backed Nearby scene.
///
/// POI retrieval remains owned by [nearbyDiscoveryProvider]. This widget owns
/// only the native map lifecycle, camera, clustering, selection rendering and
/// the persisted 2D/3D presentation preference.
class NearbyMapWidget extends ConsumerStatefulWidget {
  final double? userLat;
  final double? userLon;
  final double? userAccuracyMeters;
  final bool followUser;
  final bool headingMode;
  final int refreshTick;
  final VoidCallback? onStopFollowing;
  final AsyncValue<List<NearbyPoiItem>> poisAsync;
  final ValueChanged<NearbyPoiItem>? onPoiSelected;
  final VoidCallback? onMapBackgroundTapped;
  final String? selectedPoiXid;
  final MapSheetDetent sheetDetent;
  final MapViewportInsets viewportInsets;
  final double? mapControlTop;
  final bool showDimensionControl;
  final ValueChanged<bool>? onInteractiveChanged;
  final ValueChanged<bool>? onEffectiveDimensionChanged;
  final ValueChanged<NearbyMapPoiAddTarget>? onPoiAddLongPressed;
  final bool showingAddPin;

  const NearbyMapWidget({
    super.key,
    this.userLat,
    this.userLon,
    this.userAccuracyMeters,
    required this.followUser,
    this.headingMode = false,
    required this.refreshTick,
    this.onStopFollowing,
    required this.poisAsync,
    this.onPoiSelected,
    this.onMapBackgroundTapped,
    this.selectedPoiXid,
    this.sheetDetent = MapSheetDetent.collapsed,
    this.viewportInsets = MapViewportInsets.zero,
    this.mapControlTop,
    this.showDimensionControl = true,
    this.onInteractiveChanged,
    this.onEffectiveDimensionChanged,
    this.onPoiAddLongPressed,
    this.showingAddPin = false,
  });

  @override
  ConsumerState<NearbyMapWidget> createState() => NearbyMapWidgetState();
}

/// Exposes the sole 2D/3D action to a measured parent chrome slot.
/// The map still owns the camera intent so the setting change cannot create a
/// second camera driver in NearbyScreen.
class NearbyMapWidgetState extends ConsumerState<NearbyMapWidget>
    with WidgetsBindingObserver {
  static const _scenePolicy = MapScenePolicy.nearby();
  static const _mapKey = 'nearby';
  static const _clusterIds = NativeClusterLayerIds('memorymap-nearby');

  final MapCameraCommandArbiter _cameraArbiter = MapCameraCommandArbiter();
  final MapSceneTransitionCoordinator _sceneReadiness =
      MapSceneTransitionCoordinator();
  final MapRuntime _mapRuntime = MapRuntime();
  late final MapLibreCameraDriver _cameraDriver = MapLibreCameraDriver(
    arbiter: _cameraArbiter,
  );

  mgl.MapLibreMapController? _controller;
  NativeClusterLayerService? _clusterService;
  final CurrentLocationLayerService _locationLayerService =
      CurrentLocationLayerService();
  List<NearbyPoiItem> _pois = const <NearbyPoiItem>[];
  late final SessionService _sessionService;
  NearbyMapDimensionPreference _dimension =
      NearbyMapDimensionPreference.adaptive3d;
  late MapCameraSnapshot _camera;
  bool _styleReady = false;
  MapRuntimeState _runtimeState = const MapRuntimeState.initial();
  bool _disposed = false;
  bool _appForeground = true;
  bool _surfaceVisible = true;
  final MapRendererVisibilityCoordinator _rendererVisibility =
      MapRendererVisibilityCoordinator();
  final GlobalKey _previewOverlayKey = GlobalKey(
    debugLabel: 'nearby-preview-overlay',
  );
  final GlobalKey _previewMapKey = GlobalKey(debugLabel: 'nearby-preview-map');
  final GlobalKey _previewControlsKey = GlobalKey(
    debugLabel: 'nearby-preview-controls',
  );
  late final SelectedPoiMemoryPreviewController _memoryPreviewController;
  StreamSubscription<int>? _memoryMediaRevisionSubscription;
  int _memoryMediaRevision = 0;
  bool _reduceMotion = false;
  int _styleGeneration = 0;
  int _poiSuggestionGeneration = 0;
  Timer? _persistTimer;
  Timer? _memoryPressureRecoveryTimer;
  bool _memoryPressureFallback = false;
  MapSceneTransitionTicket? _entryTicket;
  bool _entryInteractive = false;
  bool _dimensionTransitionInFlight = false;
  bool? _lastReportedTwoDimensional;
  Future<void> _locationLayerQueue = Future<void>.value();
  int _locationUpdateGeneration = 0;
  int _selectionGeneration = 0;
  bool _followUserAfterBootstrap = false;

  MapGeoPoint? get _userPoint {
    final latitude = widget.userLat;
    final longitude = widget.userLon;
    if (latitude == null || longitude == null) return null;
    final point = MapGeoPoint(latitude, longitude);
    return point.isValid ? point : null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sessionService = ref.read(sessionServiceProvider);
    _memoryPreviewController = SelectedPoiMemoryPreviewController(
      repository: DatabaseSelectedPoiMemoryPreviewRepository(
        database: ref.read(databaseProvider),
        metrics: ref.read(travelBookPhotoMetricsServiceProvider),
      ),
      project: (latitude, longitude, lease, devicePixelRatio) =>
          _mapRuntime.run(
            lease,
            (adapter) => adapter.projectToFlutterLogicalOffset(
              mgl.LatLng(latitude, longitude),
              devicePixelRatio: devicePixelRatio,
            ),
          ),
      prepareImage: (data, targetPixels) async {
        try {
          final landscape = data.cardSize.width > data.cardSize.height;
          final provider = ResizeImage.resizeIfNeeded(
            landscape ? targetPixels : null,
            landscape ? null : targetPixels,
            FileImage(File(data.thumbnailPath)),
          );
          await precacheImage(provider, context);
          return mounted;
        } catch (_) {
          return false;
        }
      },
      // Nearby never moves the camera merely to reveal an enhancement card.
      requestTopCorrection: (_) async => false,
      surface: 'nearby',
    );
    _memoryMediaRevisionSubscription = ref
        .read(databaseProvider)
        .watchUserGeographyRevision(scopes: UserGeographyChangeScope.poi)
        .listen((revision) {
          if (revision == _memoryMediaRevision) return;
          _memoryMediaRevision = revision;
          _memoryPreviewController.refreshSelected(mediaRevision: revision);
        });
    _dimension = ref.read(nearbyMapDimensionProvider);
    final restored = _sessionService.restoreMapSceneFor(
      _mapKey,
      fallbackScene: MapSceneKind.nearby,
    );
    final userPoint = _userPoint;
    _camera =
        restored?.camera ??
        MapCameraSnapshot(
          // A fresh install may have neither a persisted Nearby camera nor a
          // location fix yet. Mount a neutral world map so native engine/style
          // startup overlaps GPS instead of beginning after it.
          center: userPoint ?? const MapGeoPoint(0, 0),
          zoom: userPoint == null
              ? _scenePolicy.minZoom
              : _scenePolicy.initialZoom,
          pitch: userPoint == null ? 0 : _scenePolicy.initialPitch,
          insets: widget.viewportInsets,
        );
    _beginEntryReadiness(generation: _styleGeneration);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncMemoryPreviewSelection(cameraStable: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = AppMotion.reduceMotionOf(context);
    final visible = TickerMode.valuesOf(context).enabled;
    if (_surfaceVisible == visible) return;
    _surfaceVisible = visible;
    unawaited(_reconcileRendererVisibility());
  }

  @override
  void didUpdateWidget(covariant NearbyMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hadUserPosition =
        oldWidget.userLat != null && oldWidget.userLon != null;
    final hasUserPosition = _userPoint != null;
    if (widget.viewportInsets != oldWidget.viewportInsets) {
      _camera = MapCameraSnapshot(
        center: _camera.center,
        zoom: _camera.zoom,
        pitch: _camera.pitch,
        bearing: _camera.bearing,
        insets: widget.viewportInsets,
      );
      if (_activeController != null) {
        unawaited(_updateRuntimeInsets());
      }
    }

    if (_entryInteractive &&
        hasUserPosition &&
        widget.followUser &&
        (widget.followUser != oldWidget.followUser ||
            widget.userLat != oldWidget.userLat ||
            widget.userLon != oldWidget.userLon ||
            widget.refreshTick != oldWidget.refreshTick ||
            widget.headingMode != oldWidget.headingMode)) {
      unawaited(
        _runIntent(
          widget.headingMode
              ? MapCameraIntentKind.followHeading
              : MapCameraIntentKind.followUser,
        ),
      );
    }

    if (_styleReady &&
        (widget.userLat != oldWidget.userLat ||
            widget.userLon != oldWidget.userLon ||
            widget.userAccuracyMeters != oldWidget.userAccuracyMeters)) {
      _requestLocationLayerRefresh();
    }

    if (!hadUserPosition && hasUserPosition && !_entryInteractive) {
      // `_prepareInitialScene` reads the latest widget coordinate. If it is
      // already executing, schedule one explicit follow after readiness so a
      // late GPS fix cannot leave the neutral bootstrap camera on screen.
      _followUserAfterBootstrap = true;
      if (_activeController == null && widget.followUser) {
        final userPoint = _userPoint!;
        _camera = MapCameraSnapshot(
          center: userPoint,
          zoom: _scenePolicy.initialZoom,
          pitch: _scenePolicy.initialPitch,
          insets: widget.viewportInsets,
        );
      }
    }

    if (widget.selectedPoiXid != oldWidget.selectedPoiXid) {
      _selectionGeneration++;
      unawaited(_refreshNativeContent());
      if (_entryInteractive && widget.selectedPoiXid != null) {
        unawaited(_focusSelectedPoi());
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncMemoryPreviewSelection(cameraStable: false);
      });
    }

    if (widget.sheetDetent != oldWidget.sheetDetent ||
        widget.followUser != oldWidget.followUser ||
        widget.headingMode != oldWidget.headingMode ||
        widget.selectedPoiXid != oldWidget.selectedPoiXid) {
      _persistCamera(force: true);
    }

    final latest = widget.poisAsync.asData?.value;
    if (latest != null && !listEquals(_pois, latest)) {
      _pois = List<NearbyPoiItem>.unmodifiable(latest);
      unawaited(_refreshNativeContent());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _cameraArbiter.cancelForLifecycle();
      _appForeground = false;
      _memoryPreviewController.onBackground();
      unawaited(_reconcileRendererVisibility());
      // Invalidate in-flight native work without destroying the platform view.
      // Resume starts a fresh semantic scene and reconstructs its graph/camera
      // from the retained Nearby POI and camera state on this same instance.
      _mapRuntime.beginScene();
      _persistCamera(force: true);
      return;
    }
    if (state == AppLifecycleState.resumed) {
      // Foreground truth is independent of style readiness. If resume lands
      // while the style is still loading, the renderer resumes now and
      // style-loaded preparation completes the scene later.
      _appForeground = true;
      _memoryPreviewController.onResume();
      unawaited(_reconcileRendererVisibility());
      final lease = _mapRuntime.beginScene();
      _beginEntryReadiness(
        generation: lease.sceneGeneration,
        controllerAttached: _activeController != null,
      );
      if (_styleReady) unawaited(_prepareInitialScene());
    }
  }

  Future<void> _reconcileRendererVisibility() async {
    if (_disposed) return;
    final shouldPause = MapRendererVisibilityPolicy.shouldPause(
      appForeground: _appForeground,
      surfaceVisible: _surfaceVisible,
    );
    final lease = _mapRuntime.lease;
    await _rendererVisibility.reconcile(
      shouldPause: shouldPause,
      apply: (pause) async {
        final applied = await _mapRuntime.runForOwner<bool>(lease, (
          adapter,
        ) async {
          if (pause) {
            await adapter.pauseMap();
          } else {
            await adapter.resumeMap();
          }
          return true;
        });
        return applied == true && _mapRuntime.isCurrentOwner(lease);
      },
    );
  }

  @override
  void didHaveMemoryPressure() {
    if (!mounted) return;
    if (!_memoryPressureFallback) {
      setState(() => _memoryPressureFallback = true);
      unawaited(_runIntent(MapCameraIntentKind.enter2d));
    }
    // Android can report a transient pressure event while MapLibre replaces
    // tiles. Treat it as a temporary safety mode, not a permanent user-facing
    // 2D lock. A real subsequent pressure event restarts this cooldown.
    _memoryPressureRecoveryTimer?.cancel();
    _memoryPressureRecoveryTimer = Timer(const Duration(seconds: 20), () {
      if (!mounted) return;
      setState(() => _memoryPressureFallback = false);
      if (ref.read(nearbyMapDimensionProvider) ==
          NearbyMapDimensionPreference.adaptive3d) {
        unawaited(_runIntent(MapCameraIntentKind.enter3d));
      }
    });
  }

  @override
  void dispose() {
    _persistTimer?.cancel();
    _memoryPressureRecoveryTimer?.cancel();
    _persistCameraNow();
    _disposed = true;
    _rendererVisibility.dispose();
    unawaited(_memoryMediaRevisionSubscription?.cancel());
    _memoryPreviewController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _cameraArbiter.dispose();
    unawaited(_clusterService?.dispose() ?? Future<void>.value());
    _clusterService = null;
    _mapRuntime.detach(expectedController: _controller);
    _controller = null;
    super.dispose();
  }

  mgl.MapLibreMapController? get _activeController {
    final controller = _controller;
    if (_disposed ||
        controller == null ||
        controller.isDisposed ||
        !_runtimeState.acceptsControllerCalls) {
      return null;
    }
    return controller;
  }

  @override
  Widget build(BuildContext context) {
    final latest = widget.poisAsync.asData?.value;
    if (latest != null && !listEquals(_pois, latest)) {
      _pois = List<NearbyPoiItem>.unmodifiable(latest);
    }

    final dimension = ref.watch(nearbyMapDimensionProvider);
    _dimension = dimension;
    final capability = MapDeviceCapabilityProfile.fromEnvironment(
      reduceMotion: _reduceMotion,
      lowMemory: _memoryPressureFallback,
      lowPower: false,
      refreshRateHz: null,
    );
    final twoDimensional =
        dimension == NearbyMapDimensionPreference.twoDimensional ||
        !capability.allowThreeDimensional;
    if (_lastReportedTwoDimensional != twoDimensional) {
      _lastReportedTwoDimensional = twoDimensional;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _lastReportedTwoDimensional == twoDimensional) {
          widget.onEffectiveDimensionChanged?.call(twoDimensional);
        }
      });
    }
    final effectivePitch = twoDimensional
        ? 0.0
        : _scenePolicy.pitchForZoom(
            _camera.zoom,
            twoDimensional: false,
            reduceMotion: _reduceMotion,
            allowThreeDimensional: capability.allowThreeDimensional,
          );
    // Nearby's map remains light so its outdoor details stay legible against
    // the dark app chrome as well.
    const mapTheme = MapTheme.light;

    _scheduleMemoryPreviewEnvironment();
    return Stack(
      key: _previewOverlayKey,
      children: [
        Positioned.fill(
          child: KeyedSubtree(
            key: _previewMapKey,
            child: AppMapWidget(
              initialCenter: mgl.LatLng(
                _camera.center.latitude,
                _camera.center.longitude,
              ),
              initialZoom: _camera.zoom,
              initialPitch: effectivePitch,
              initialBearing: twoDimensional ? 0 : _camera.bearing,
              minZoom: _scenePolicy.minZoom,
              maxZoom: _scenePolicy.maxZoom,
              theme: mapTheme,
              enable3DBuildings: !twoDimensional,
              basePoiLabelMode: AppMapBasePoiLabelMode.hidden,
              basePoiLabelLocale: Localizations.localeOf(context).languageCode,
              mapLanguage: Localizations.localeOf(context).languageCode,
              maximumFps: capability.maximumFps,
              // Location is rendered by one app-owned native style layer.
              // Keep MapLibre's platform location engine and stock puck off.
              myLocationEnabled: false,
              featureTapsTriggersMapClick: true,
              onMapCreated: _handleMapCreated,
              onStyleLoaded: _handleStyleLoaded,
              onRuntimeStateChanged: _handleRuntimeState,
              onCameraMove: _handleCameraMove,
              onGestureStarted: _handleGestureStarted,
              onCameraIdle: _handleCameraIdle,
              onMapIdle: _handleMapIdle,
              onCameraTrackingDismissed: _handleTrackingDismissed,
              onMapClickDetailed: (details) =>
                  unawaited(_handleMapClick(details)),
              onMapLongClickDetailed: (details) =>
                  unawaited(_handleMapLongPress(details)),
            ),
          ),
        ),
        if (widget.showingAddPin)
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: Offset(0, -24),
                child: MapPlacePickerPin(
                  semanticsLabel: context.l10n.travelMapPlacePinHint,
                ),
              ),
            ),
          ),
        if (widget.showDimensionControl && widget.mapControlTop != null)
          Positioned(
            key: _previewControlsKey,
            // Supplied by the measured Nearby header; this control never
            // guesses a safe-top offset or draws behind title text.
            top: widget.mapControlTop!,
            right: AppSpacing.md,
            child: NearbyMapDimensionControl(
              twoDimensional: twoDimensional,
              onPressed: capability.allowThreeDimensional
                  ? () => unawaited(_toggleDimension(dimension))
                  : null,
            ),
          ),
        SelectedPoiMemoryPreviewOverlay(
          controller: _memoryPreviewController,
          semanticsLabel: (data) => context.l10n.mapMemoryPreviewSemantics(
            data.poiName,
            data.photoCount,
          ),
          semanticsHint: context.l10n.mapMemoryPreviewOpenMemories,
          onTap: () {
            final data = _memoryPreviewController.state.data;
            if (data == null) return;
            context.push(
              Uri(
                path: '/gallery/view',
                queryParameters: <String, String>{
                  'photoId': data.coverPhotoId,
                  'photoIds': data.scopedPhotoIds.join(','),
                },
              ).toString(),
            );
          },
        ),
        if (widget.poisAsync.isLoading && _pois.isEmpty)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 144,
            left: 0,
            right: 0,
            child: Center(
              child: _LoadingPill(label: context.l10n.commonLoading),
            ),
          ),
      ],
    );
  }

  void _scheduleMemoryPreviewEnvironment() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final overlay = _previewOverlayKey.currentContext?.findRenderObject();
      final map = _previewMapKey.currentContext?.findRenderObject();
      if (overlay is! RenderBox ||
          map is! RenderBox ||
          !overlay.hasSize ||
          !map.hasSize) {
        return;
      }
      Rect globalRect(RenderBox box) =>
          box.localToGlobal(Offset.zero) & box.size;
      final overlayGlobal = globalRect(overlay);
      final viewport = Offset.zero & overlay.size;
      final insets = widget.viewportInsets.sanitized();
      final occlusions = <MapOverlayOcclusion>[
        if (insets.top > 0)
          MapOverlayOcclusion(
            MapOverlayOcclusionKind.topChrome,
            Rect.fromLTWH(0, 0, viewport.width, insets.top),
          ),
        if (insets.bottom > 0)
          MapOverlayOcclusion(
            MapOverlayOcclusionKind.bottomSheet,
            Rect.fromLTWH(
              0,
              math.max(0, viewport.height - insets.bottom),
              viewport.width,
              math.min(viewport.height, insets.bottom),
            ),
          ),
      ];
      final controls = _previewControlsKey.currentContext?.findRenderObject();
      if (controls is RenderBox && controls.hasSize) {
        occlusions.add(
          MapOverlayOcclusion(
            MapOverlayOcclusionKind.mapControl,
            globalRect(controls).shift(-overlayGlobal.topLeft),
          ),
        );
      }
      _memoryPreviewController.updateEnvironment(
        coordinateSpace: MapPreviewCoordinateSpace(
          mapRectInGlobal: globalRect(map),
          overlayRectInGlobal: overlayGlobal,
        ),
        occlusionModel: MapOverlayOcclusionModel(
          overlayViewport: viewport,
          occlusions: List<MapOverlayOcclusion>.unmodifiable(occlusions),
        ),
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
    });
  }

  void _syncMemoryPreviewSelection({required bool cameraStable}) {
    final selected = _selectedPoi;
    if (selected == null) {
      _memoryPreviewController.clear();
      return;
    }
    _memoryPreviewController.select(
      poiStableId: selected.key,
      poiName: selected.resolvedName,
      latitude: selected.lat,
      longitude: selected.lng,
      lease: _mapRuntime.lease,
      cameraStable: cameraStable,
      mediaRevision: _memoryMediaRevision,
    );
  }

  void _handleMapCreated(mgl.MapLibreMapController controller) {
    final previousController = _controller;
    if (previousController != null &&
        !identical(previousController, controller)) {
      unawaited(_clusterService?.dispose() ?? Future<void>.value());
      _clusterService = null;
      _styleReady = false;
    }
    _controller = controller;
    _mapRuntime.bindController(controller);
    unawaited(_updateRuntimeInsets());
  }

  Future<void> _updateRuntimeInsets() async {
    final lease = _mapRuntime.lease;
    await _mapRuntime.run<bool>(lease, (adapter) async {
      await _cameraDriver.updateInsets(
        adapter: adapter,
        insets: widget.viewportInsets,
      );
      return true;
    });
  }

  void _handleRuntimeState(MapRuntimeState state) {
    _runtimeState = state;
    if (state.phase == MapRuntimePhase.styleLoading) {
      _styleReady = false;
    }
  }

  void _handleStyleLoaded() {
    final controller = _activeController;
    if (controller == null) return;
    final lease = _mapRuntime.markStyleReady();
    _styleGeneration = lease.styleGeneration;
    _styleReady = true;
    _beginEntryReadiness(
      generation: lease.sceneGeneration,
      controllerAttached: true,
    );
    final spriteDensity = kIsWeb ? 1.0 : View.of(context).devicePixelRatio;
    _clusterService ??= NativeClusterLayerService(
      controller: MapLibreNativeClusterLayerController(controller),
      ids: _clusterIds,
      clusterMaxZoom: NearbyMapVisualScale.clusterMaxZoom,
      clusterRadius: NearbyMapVisualScale.clusterRadius,
      pointRadiusLow: SemanticPoiVisualScale.nearbyPointRadiusLow,
      pointRadiusHigh: SemanticPoiVisualScale.nearbyPointRadiusHigh,
      pointGlyphLow: SemanticPoiVisualScale.nearbyGlyphLow * spriteDensity,
      pointGlyphHigh: SemanticPoiVisualScale.nearbyGlyphHigh * spriteDensity,
      selectedGlyphScale: SemanticPoiVisualScale.nearbySelectedGlyphScale,
      // Nearby owns its labels because base-style POI labels are hidden. Show
      // useful place names before street-level zoom instead of leaving the
      // discovery map visually empty until zoom 13.5.
      pointLabelMinZoom: 10.5,
    );
    _clusterService!.resetForStyleGeneration(_styleGeneration);
    _locationLayerService.resetForStyleGeneration(_styleGeneration);
    unawaited(_prepareStyleAssetsAndScene(lease));
  }

  Future<void> _prepareStyleAssetsAndScene(MapRuntimeLease lease) async {
    final registered = await _mapRuntime.run<bool>(lease, (adapter) async {
      await registerSemanticPoiIcons(adapter);
      return true;
    });
    if (registered != true || !_mapRuntime.isCurrent(lease)) return;
    await _refreshLocationLayer(++_locationUpdateGeneration);
    await _prepareInitialScene();
  }

  void _requestLocationLayerRefresh() {
    final generation = ++_locationUpdateGeneration;
    _locationLayerQueue = _locationLayerQueue
        .then((_) => _refreshLocationLayer(generation))
        .catchError((Object error, StackTrace stackTrace) {
          if (kDebugMode) {
            debugPrint('Nearby location-layer update failed: $error');
            debugPrintStack(stackTrace: stackTrace);
          }
        });
  }

  Future<void> _refreshLocationLayer(int generation) async {
    if (_activeController == null || !_styleReady) return;
    if (generation != _locationUpdateGeneration) return;
    final lease = _mapRuntime.lease;
    final sourceChanged = await _mapRuntime.run<bool>(lease, (adapter) async {
      if (generation != _locationUpdateGeneration) return false;
      return _locationLayerService.update(
        adapter: adapter,
        latitude: widget.userLat,
        longitude: widget.userLon,
      );
    });
    if (kDebugMode) {
      final accuracy = widget.userAccuracyMeters;
      final accuracyValid =
          accuracy != null && accuracy.isFinite && accuracy > 0;
      debugPrint(
        '[NearbyLocation] generation=$generation '
        'accuracyValid=$accuracyValid '
        'rendererPath=stableStyleSymbol sourceChanged=${sourceChanged == true} '
        'foreground=$_appForeground mapVisible=$_surfaceVisible '
        'styleReady=$_styleReady',
      );
    }
  }

  void _handleCameraMove(mgl.CameraPosition position) {
    _camera = MapCameraSnapshot(
      center: MapGeoPoint(position.target.latitude, position.target.longitude),
      zoom: position.zoom,
      pitch: position.tilt,
      bearing: position.bearing,
      insets: widget.viewportInsets,
    ).sanitized(_scenePolicy);
  }

  void _handleGestureStarted() {
    _cameraArbiter.cancelForGesture();
    _memoryPreviewController.onCameraGestureStarted();
    if (_entryInteractive && widget.followUser) {
      _handleTrackingDismissed();
    }
  }

  void _handleCameraIdle() {
    final lease = _mapRuntime.lease;
    if (_entryInteractive && _mapRuntime.isCurrent(lease)) {
      _mapRuntime.rememberDesiredCamera(lease, _camera);
    }
    _persistCamera();
    unawaited(_memoryPreviewController.onCameraSettled());
  }

  void _handleMapIdle() {
    // Native idle is telemetry only. A network/tile idle signal is not the
    // Travel Archive scene-readiness contract; source graph + committed camera +
    // the first app-owned frame are authoritative below.
    _entryTicket?.markMapIdle(promoteFirstStableFrame: false);
  }

  void _beginEntryReadiness({
    required int generation,
    bool controllerAttached = false,
  }) {
    final ticket = _sceneReadiness.begin(generation: generation);
    _entryTicket = ticket;
    final wasInteractive = _entryInteractive;
    _entryInteractive = false;
    if (wasInteractive) widget.onInteractiveChanged?.call(false);
    ticket.markContainerMounted();
    if (controllerAttached || _activeController != null) {
      ticket.markControllerAttached();
    }
    if (controllerAttached) ticket.markStyleReady();
  }

  Future<void> _prepareInitialScene() async {
    final ticket = _entryTicket;
    final lease = _mapRuntime.lease;
    if (ticket == null ||
        ticket.state.phase != MapSceneReadinessPhase.styleReady ||
        !_mapRuntime.isCurrent(lease)) {
      return;
    }
    final sourcesReady = await _refreshNativeContent(expectedLease: lease);
    if (!mounted ||
        !sourcesReady ||
        !_mapRuntime.isCurrent(lease) ||
        !ticket.markRequiredSourcesReady()) {
      return;
    }
    if (!ticket.markCameraTargetKnown()) return;
    final userPoint = _userPoint;
    final outcome = await _executeIntent(
      userPoint == null
          ? MapCameraIntentKind.restoreScene
          : widget.headingMode
          ? MapCameraIntentKind.followHeading
          : MapCameraIntentKind.followUser,
      target: userPoint,
      expectedLease: lease,
    );
    if (!mounted ||
        outcome != MapCameraCommandOutcome.completed ||
        !_mapRuntime.isCurrent(lease) ||
        !ticket.markCameraSettled()) {
      return;
    }
    if (!ticket.markAnnotationsCommitted()) return;

    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_mapRuntime.isCurrent(lease) || !ticket.isCurrent) return;
    _mapRuntime.markFirstAppCommittedFrame(lease);
    if (!_mapRuntime.readiness.sceneReady || !ticket.markFirstVisualFrame()) {
      return;
    }
    if (!ticket.markInteractive()) return;
    setState(() => _entryInteractive = true);
    widget.onInteractiveChanged?.call(true);
    _syncMemoryPreviewSelection(cameraStable: true);
    if (_followUserAfterBootstrap && _userPoint != null && widget.followUser) {
      _followUserAfterBootstrap = false;
      unawaited(
        _runIntent(
          widget.headingMode
              ? MapCameraIntentKind.followHeading
              : MapCameraIntentKind.followUser,
        ),
      );
    }
  }

  void _handleTrackingDismissed() {
    _cameraArbiter.cancelForGesture();
    widget.onStopFollowing?.call();
  }

  Future<void> _toggleDimension(NearbyMapDimensionPreference current) async {
    if (_dimensionTransitionInFlight) return;
    final next = current == NearbyMapDimensionPreference.twoDimensional
        ? NearbyMapDimensionPreference.adaptive3d
        : NearbyMapDimensionPreference.twoDimensional;
    _dimensionTransitionInFlight = true;
    try {
      final outcome = await _executeIntent(
        next == NearbyMapDimensionPreference.twoDimensional
            ? MapCameraIntentKind.enter2d
            : MapCameraIntentKind.enter3d,
        dimensionOverride: next,
      );
      if (!mounted || outcome != MapCameraCommandOutcome.completed) return;
      _dimension = next;
      await ref.read(nearbyMapDimensionProvider.notifier).update(next);
      if (mounted) _persistCamera(force: true);
    } finally {
      _dimensionTransitionInFlight = false;
    }
  }

  Future<void> toggleDimension() => _toggleDimension(_dimension);

  Future<void> _runIntent(
    MapCameraIntentKind kind, {
    MapGeoPoint? target,
    double? zoom,
  }) async {
    await _executeIntent(kind, target: target, zoom: zoom);
  }

  Future<MapCameraCommandOutcome> _executeIntent(
    MapCameraIntentKind kind, {
    MapGeoPoint? target,
    double? zoom,
    MapRuntimeLease? expectedLease,
    NearbyMapDimensionPreference? dimensionOverride,
  }) async {
    if (_activeController == null) {
      return MapCameraCommandOutcome.cancelledByLifecycle;
    }
    final lease = expectedLease ?? _mapRuntime.lease;
    if (!_mapRuntime.isCurrent(lease)) return MapCameraCommandOutcome.stale;
    final dimension = dimensionOverride ?? ref.read(nearbyMapDimensionProvider);
    final userPoint = _userPoint;
    final plan = MapCameraPlanner.plan(
      intent: MapCameraIntent(
        kind: kind,
        scene: MapSceneKind.nearby,
        origin: _originForIntent(kind),
        target:
            target ??
            (kind == MapCameraIntentKind.followUser ||
                    kind == MapCameraIntentKind.followHeading ||
                    kind == MapCameraIntentKind.recenterUser
                ? userPoint
                : null),
        zoom: zoom,
        insets: widget.viewportInsets,
      ),
      current: _camera,
      policy: _scenePolicy,
      reduceMotion: _reduceMotion,
      lowCapability: _memoryPressureFallback,
      twoDimensional:
          dimension == NearbyMapDimensionPreference.twoDimensional ||
          _memoryPressureFallback,
    );
    _mapRuntime.rememberDesiredCamera(lease, plan.target);
    final outcome = await _mapRuntime.run<MapCameraCommandOutcome>(
      lease,
      (adapter) => _cameraDriver.execute(adapter: adapter, plan: plan),
    );
    if (outcome == MapCameraCommandOutcome.completed &&
        _mapRuntime.isCurrent(lease)) {
      _mapRuntime.markCameraCommitted(lease);
      return outcome!;
    }
    return outcome ?? MapCameraCommandOutcome.stale;
  }

  MapCameraOrigin _originForIntent(MapCameraIntentKind kind) => switch (kind) {
    MapCameraIntentKind.focusPoi => MapCameraOrigin.poiSelection,
    MapCameraIntentKind.focusCluster => MapCameraOrigin.clusterExpansion,
    MapCameraIntentKind.followUser ||
    MapCameraIntentKind.followHeading ||
    MapCameraIntentKind.recenterUser => MapCameraOrigin.locationFollow,
    MapCameraIntentKind.restoreScene ||
    MapCameraIntentKind.restoreSelection => MapCameraOrigin.restore,
    MapCameraIntentKind.flattenForSheet ||
    MapCameraIntentKind.sheetChangedViewport => MapCameraOrigin.sheetLayout,
    MapCameraIntentKind.resetOrientation => MapCameraOrigin.orientationReset,
    _ => MapCameraOrigin.programmaticNavigation,
  };

  Future<void> _focusSelectedPoi() async {
    final selected = _selectedPoi;
    if (selected == null) return;
    await _runIntent(
      MapCameraIntentKind.focusPoi,
      target: MapGeoPoint(selected.lat, selected.lng),
      zoom: math.max(_camera.zoom, 15.5),
    );
  }

  NearbyPoiItem? get _selectedPoi {
    final selectedId = widget.selectedPoiXid;
    if (selectedId == null) return null;
    for (final poi in _pois) {
      if (poi.key == selectedId) return poi;
    }
    return null;
  }

  Future<bool> _refreshNativeContent({MapRuntimeLease? expectedLease}) async {
    if (!_styleReady || _disposed || !_runtimeState.acceptsStyleCalls) {
      return false;
    }
    final service = _clusterService;
    if (service == null) return false;
    final lease = expectedLease ?? _mapRuntime.lease;
    if (!_mapRuntime.isCurrent(lease)) return false;
    final featureLimit = _memoryPressureFallback
        ? _scenePolicy.constrainedForLowCapability().maximumFeatures
        : _scenePolicy.maximumFeatures;
    final selected = _selectedPoi;
    // Selection is a sparse overlay. The service removes only the selected
    // feature from this complete base collection to avoid double rendering.
    final visiblePois = NearbyPoiMapPresentation.visibleItems(
      items: _pois,
      selected: selected,
    );
    final features = NativeClusterFeatureBudget.select(
      visiblePois.map(_featureForPoi),
      maximumFeatures: featureLimit,
    );
    if (kDebugMode) {
      final baseFeatureCount = selected == null
          ? features.length
          : features.where((feature) => feature.appId != selected.key).length;
      debugPrint(
        '[NearbySelection] nearbyResultCount=${_pois.length} '
        'baseFeatureCount=$baseFeatureCount '
        'selectedFeatureCount=${selected == null ? 0 : 1} '
        'clusterSourceRevision=$_styleGeneration:${features.length} '
        'selectionId=${selected?.key} '
        'selectionGeneration=$_selectionGeneration',
      );
    }
    try {
      final updated = await _mapRuntime.run<bool>(lease, (_) async {
        // NativeClusterLayerService is the existing source/layer adapter. Its
        // mutations execute inside this runtime lane so Nearby has the same
        // per-native-instance command ownership as persistent Country/City.
        await service.update(
          features: features,
          selected: selected == null ? null : _featureForPoi(selected),
          isGenerationCurrent: () => _mapRuntime.isCurrent(lease),
        );
        return true;
      });
      if (updated != true || !_mapRuntime.isCurrent(lease)) return false;
      _mapRuntime.markRequiredGraphReady(lease);
      return !_disposed && _activeController != null;
    } catch (error) {
      if (_activeController == null) return false;
      if (kDebugMode) {
        debugPrint('[NearbyMap] native content update failed: $error');
      }
      // Do not delay a second mutation into an unknown style generation. The
      // serialized native service receives the next current data, selection
      // or style event and retries with the owning controller only.
      return false;
    }
  }

  NativeClusterFeature _featureForPoi(NearbyPoiItem poi) {
    return NativeClusterFeature(
      appId: poi.key,
      domainId: poi.localPoiId ?? poi.key,
      title: poi.resolvedName,
      category: poi.type,
      status: poi.status,
      latitude: poi.lat,
      longitude: poi.lng,
      priority: 100 + poi.rate * 10 + (poi.hasMemory ? 80 : 0),
      memoryLinked: poi.hasMemory,
      userCreated: poi.isUserCreated,
      categoryColor: MapVisualTokens.categoryColorFor(poi.type),
      semanticIconImage: semanticPoiIconImageId(
        poi.type,
        status: poi.status,
        userCreated: poi.isUserCreated,
      ),
    );
  }

  Future<void> _handleMapClick(AppMapClickDetails details) async {
    if (_activeController == null || !_styleReady) return;
    final lease = _mapRuntime.lease;
    try {
      final features = await _mapRuntime.run<List<dynamic>>(
        lease,
        (adapter) => adapter.queryRenderedFeatures(
          details.point,
          _clusterIds.tapLayers,
          null,
        ),
      );
      if (features == null || !_mapRuntime.isCurrent(lease)) return;
      if (features.isEmpty) {
        widget.onMapBackgroundTapped?.call();
        return;
      }
      final payload = _renderedFeaturePayload(features.first);
      final properties = payload['properties'];
      if (properties is! Map) {
        widget.onMapBackgroundTapped?.call();
        return;
      }

      final clusterIdValue = properties['cluster_id'];
      final clusterId = clusterIdValue is num
          ? clusterIdValue.toInt()
          : int.tryParse('${clusterIdValue ?? ''}');
      if (clusterId != null) {
        final expansionZoom = await _mapRuntime.run<double>(
          lease,
          (adapter) => adapter.getClusterExpansionZoom(
            _clusterIds.clusterSource,
            clusterId,
          ),
        );
        if (expansionZoom == null || !_mapRuntime.isCurrent(lease)) return;
        final geometry = payload['geometry'];
        final coordinates = geometry is Map ? geometry['coordinates'] : null;
        final target = coordinates is List && coordinates.length >= 2
            ? MapGeoPoint(
                (coordinates[1] as num).toDouble(),
                (coordinates[0] as num).toDouble(),
              )
            : MapGeoPoint(
                details.coordinates.latitude,
                details.coordinates.longitude,
              );
        await _executeIntent(
          MapCameraIntentKind.focusCluster,
          target: target,
          zoom: expansionZoom,
          expectedLease: lease,
        );
        return;
      }

      final appId = '${properties['appId'] ?? ''}'.trim();
      if (appId.isEmpty) {
        widget.onMapBackgroundTapped?.call();
        return;
      }
      final poi = _pois.cast<NearbyPoiItem?>().firstWhere(
        (candidate) => candidate?.key == appId,
        orElse: () => null,
      );
      if (poi != null) {
        widget.onPoiSelected?.call(poi);
      } else {
        widget.onMapBackgroundTapped?.call();
      }
    } catch (_) {
      // A style swap or platform-view disposal can invalidate a tap query.
    }
  }

  /// Lets the centred pin use the exact same tile-POI suggestion source as a
  /// City long press. `toScreenLocation` avoids guessing the platform view's
  /// pixel coordinate when the user has panned the map underneath the pin.
  Future<List<TravelMapPoiSuggestion>> poiSuggestionsAt(
    mgl.LatLng coordinates,
  ) async {
    final controller = _activeController;
    if (controller == null || !_styleReady) {
      return const <TravelMapPoiSuggestion>[];
    }
    final languageCode = Localizations.localeOf(context).languageCode;
    final generation = ++_poiSuggestionGeneration;
    final performanceSpan = PerformanceDiagnostics.begin(
      'map',
      'poi_suggestions',
    );
    final sw = Stopwatch()..start();
    try {
      final discovery = await discoverTravelMapPoiFeatures(
        runtime: _mapRuntime,
        coordinates: coordinates,
        queryGeneration: generation,
        isCurrent: (candidate) =>
            identical(controller, _activeController) &&
            candidate == _poiSuggestionGeneration,
      );
      if (!identical(controller, _activeController) ||
          generation != _poiSuggestionGeneration) {
        performanceSpan.finish(
          fields: const <String, Object?>{'outcome': 'stale'},
        );
        return const <TravelMapPoiSuggestion>[];
      }
      final ranked = travelMapPoiSuggestionsFromFeatures(
        discovery.features,
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
        languageCode: languageCode,
        limit: 24,
      );
      final eligible = travelMapExcludeExistingPoiSuggestions(
        ranked,
        _pois.map(
          (poi) => TravelMapExistingPoi(
            names: <String>[poi.name, poi.resolvedName],
            latitude: poi.lat,
            longitude: poi.lng,
          ),
        ),
        limit: 24,
      );
      if (kDebugMode || kProfileMode) {
        debugPrint(
          '[NearbyMap] POI suggestion strategy=${discovery.strategy} '
          'nativeCandidates=${discovery.features.length} ranked=${ranked.length} '
          'dbExistingExcluded=${ranked.length - eligible.length} '
          'suggestions=${eligible.take(3).length} '
          'totalMs=${sw.elapsedMilliseconds}',
        );
      }
      final result = List<TravelMapPoiSuggestion>.unmodifiable(
        eligible.take(3),
      );
      performanceSpan.finish(
        fields: <String, Object?>{
          'outcome': 'ready',
          'strategy': discovery.strategy,
          'nativeCandidateCount': discovery.features.length,
          'rankedCount': ranked.length,
          'resultCount': result.length,
        },
      );
      return result;
    } catch (error) {
      performanceSpan.finish(error: error);
      return const <TravelMapPoiSuggestion>[];
    }
  }

  Future<void> _handleMapLongPress(AppMapClickDetails details) async {
    final callback = widget.onPoiAddLongPressed;
    if (callback == null) return;
    final suggestions = await poiSuggestionsAt(details.coordinates);
    if (!mounted) return;
    callback(
      NearbyMapPoiAddTarget(
        coordinates: details.coordinates,
        suggestions: suggestions,
      ),
    );
  }

  mgl.LatLng get cameraCenter =>
      mgl.LatLng(_camera.center.latitude, _camera.center.longitude);

  Map<String, dynamic> _renderedFeaturePayload(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const <String, dynamic>{};
  }

  void _persistCameraNow() {
    unawaited(
      _sessionService.updateMapScene(
        _mapKey,
        MapSceneRestorationSnapshot(
          scene: MapSceneKind.nearby,
          camera: _camera,
          selectedEntity: widget.selectedPoiXid == null
              ? null
              : MapSelectedEntity.poi(widget.selectedPoiXid!),
          sheetDetent: widget.sheetDetent,
          followMode: widget.followUser
              ? widget.headingMode
                    ? MapLocationFollowMode.heading
                    : MapLocationFollowMode.follow
              : MapLocationFollowMode.none,
          twoDimensional:
              _dimension == NearbyMapDimensionPreference.twoDimensional,
          timestamp: DateTime.now().toUtc(),
        ),
        force: true,
      ),
    );
  }

  void _persistCamera({bool force = false}) {
    _persistTimer?.cancel();
    _persistTimer = Timer(
      force ? Duration.zero : const Duration(milliseconds: 550),
      () {
        if (_disposed) return;
        unawaited(
          _sessionService.updateMapScene(
            _mapKey,
            MapSceneRestorationSnapshot(
              scene: MapSceneKind.nearby,
              camera: _camera,
              selectedEntity: widget.selectedPoiXid == null
                  ? null
                  : MapSelectedEntity.poi(widget.selectedPoiXid!),
              sheetDetent: widget.sheetDetent,
              followMode: widget.followUser
                  ? widget.headingMode
                        ? MapLocationFollowMode.heading
                        : MapLocationFollowMode.follow
                  : MapLocationFollowMode.none,
              twoDimensional:
                  _dimension == NearbyMapDimensionPreference.twoDimensional,
              timestamp: DateTime.now().toUtc(),
            ),
            force: force,
          ),
        );
      },
    );
  }
}

class NearbyMapDimensionControl extends StatelessWidget {
  final bool twoDimensional;
  final VoidCallback? onPressed;

  const NearbyMapDimensionControl({
    super.key,
    required this.twoDimensional,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final nextMode = twoDimensional ? '3D' : '2D';
    final label = twoDimensional
        ? context.l10n.travelMapSwitchTo3d
        : context.l10n.travelMapSwitchTo2d;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Material(
          color: colors.surfaceGlassLike,
          shape: const StadiumBorder(),
          elevation: 2,
          child: InkWell(
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    twoDimensional
                        ? Icons.view_in_ar_rounded
                        : Icons.map_rounded,
                    size: 16,
                    color: colors.primaryActionDark,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    nextMode,
                    style: AppTypography.caption(
                      colors.textPrimary,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingPill extends StatelessWidget {
  final String label;

  const _LoadingPill({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceGlassLike,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: colors.outlineSoft),
        boxShadow: AppShadows.softCard,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.accentWarm,
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: AppTypography.caption(colors.textPrimary)),
        ],
      ),
    );
  }
}
