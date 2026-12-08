import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/country_surface_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../core/utils/city_map_navigation.dart';
import '../../../core/utils/city_map_handoff.dart';
import '../../../core/utils/city_surface_v2_debug.dart';
import '../../../core/database/app_database.dart';
import '../../../core/map_engine/adapter/maplibre_adapter.dart';
import '../../../core/map_engine/camera/map_camera_command_arbiter.dart';
import '../../../core/map_engine/camera/map_camera_intent.dart';
import '../../../core/map_engine/camera/maplibre_camera_driver.dart';
import '../../../core/map_engine/native_annotations/app_map_feature.dart';
import '../../../core/map_engine/native_annotations/app_map_feature_geojson_builder.dart';
import '../../../core/map_engine/native_annotations/native_annotation_layer_service.dart';
import '../../../core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';
import '../../../core/map_engine/poi_visuals/semantic_poi_visual_scale.dart';
import '../../../core/map_engine/scene/map_scene.dart';
import '../../../core/map_engine/scene/map_scene_restoration.dart';
import '../../../core/map_engine/scene/map_scene_transition_coordinator.dart';
import '../../../core/map_engine/scene/persistent_map_host.dart';
import '../../../core/map_engine/runtime/map_runtime.dart';
import '../../../core/map_engine/runtime/map_runtime_state.dart';
import '../../../core/map_engine/viewport/city_initial_framing_policy.dart';
import '../../../core/performance/performance_diagnostics.dart';
import '../../../core/services/app_haptics.dart';
import '../../../core/services/localized_content_service.dart';
import '../../../core/services/map_style_config.dart';
import '../../../core/services/provider_log_sanitizer.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/status_propagation_service.dart';
import '../../../core/utils/country_flag.dart';
import '../../../core/utils/status_propagation_l10n.dart';
import '../../../core/widgets/app_map_widget.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../memory/presentation/quick_memory_sheet.dart';
import '../../travel_place/presentation/travel_place_map_screen.dart';
import '../application/country_map_disclosure_engine.dart';
import '../application/country_boundary_viewport_resolver.dart';
import '../application/contextual_country_catalog.dart';
import '../application/country_map_viewport_resolver.dart';
import '../application/country_surface_models.dart';
import '../application/country_surface_policy_registry.dart';
import 'country_ui.dart';

class CountryMapScreen extends ConsumerStatefulWidget {
  final String countryId;
  final bool openedFromList;
  final String? returnCountryId;

  const CountryMapScreen({
    super.key,
    required this.countryId,
    this.openedFromList = false,
    this.returnCountryId,
  });

  @override
  ConsumerState<CountryMapScreen> createState() => _CountryMapScreenState();
}

class _CountryMapScreenState extends ConsumerState<CountryMapScreen>
    with SingleTickerProviderStateMixin {
  static const _scenePolicy = MapScenePolicy.country();
  final PersistentMapHost _mapHost = PersistentMapHost.instance;
  final MapSceneTransitionCoordinator _cityTransitionCoordinator =
      MapSceneTransitionCoordinator();
  late final MapLibreCameraDriver _cameraDriver = MapLibreCameraDriver(
    arbiter: _mapHost.cameraArbiter,
  );
  mgl.MapLibreMapController? _mapController;
  NativeAnnotationLayerService? _annotationService;
  final Set<String> _busyNodeIds = <String>{};
  final Set<String> _busyContextualCountryIds = <String>{};
  final Set<String> _registeredCountryCapsuleImageIds = <String>{};
  bool _countryStatusBusy = false;
  double _currentZoom = 5.5;
  final CountryDisclosureHysteresis _disclosureHysteresis =
      CountryDisclosureHysteresis();
  CountryMapDisclosureBand _currentDisclosureBand =
      CountryMapDisclosureBand.overview;
  mgl.LatLng? _currentCenter;
  int _markerCameraBucket = _markerBucketForCamera(const mgl.LatLng(0, 0), 5.5);
  SurfaceNode? _selectedNode;
  late final AnimationController _selectedDismissController;
  bool _isClosingSelectedNode = false;
  String? _selectedContextualCountryId;
  bool _fitPending = true;
  bool _fitInFlight = false;
  bool _countryCameraCommitted = false;
  Timer? _cameraPersistTimer;
  late final SessionService _sessionService;
  final Map<String, Future<TravelDestination>> _projectedPlaceRequests =
      <String, Future<TravelDestination>>{};
  // Preparing the selected City's persisted POI source while its Country card
  // is on screen prevents a zero-feature City scene from starting its camera
  // descent.  The request is single-flight with the City screen's ordinary
  // package activation, so opening immediately simply awaits the same work.
  final Map<String, Future<TravelDestination>> _cityScenePreparationRequests =
      <String, Future<TravelDestination>>{};
  final Map<String, CityInitialFrame> _preparedCityFrames =
      <String, CityInitialFrame>{};
  int _styleGeneration = 0;
  bool _styleReady = false;
  bool _countryAnnotationsReady = false;
  bool _countryInteractive = false;
  bool _countryFrameProbeScheduled = false;
  bool _countrySceneReady = false;
  bool _firstMapIdleLogged = false;
  final Stopwatch _entryStopwatch = Stopwatch();
  bool _wasShowingCityScene = false;
  String? _lastFeatureSignature;
  Map<String, CountryMapDisclosureMarker> _markerByAppId =
      const <String, CountryMapDisclosureMarker>{};
  Map<String, _ContextualCountryMarker> _contextualCountryByAppId =
      const <String, _ContextualCountryMarker>{};

  @override
  void initState() {
    super.initState();
    _selectedDismissController =
        AnimationController(
          vsync: this,
          duration: AppComponentMotionSpecs.mapSelectionDismiss,
        )..addListener(() {
          if (mounted && _isClosingSelectedNode) setState(() {});
        });
    _entryStopwatch.start();
    _currentDisclosureBand = _disclosureHysteresis.resolve(
      _currentZoom,
      restoration: true,
    );
    _sessionService = ref.read(sessionServiceProvider);
    // This must precede the first build. Otherwise a City scene left by the
    // previous route can create this country's native map with City camera
    // constraints before onMapCreated has a chance to change ownership.
    _mapHost.beginCountryRoute(widget.countryId);
    _mapHost.addListener(_handlePersistentHostChanged);
    final countryId = widget.countryId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.countryId == countryId) {
        unawaited(
          ref.read(sessionServiceProvider).updateLastCountry(countryId),
        );
      }
    });
  }

  /// Restoring Country is a scene change on the existing native map, not a
  /// new route-owned map.  The country camera values intentionally stop being
  /// updated while City owns the shared camera, so they remain the exact
  /// return point for this country scene.
  void _handlePersistentHostChanged() {
    final hostState = _mapHost.state;
    if (hostState.scene == PersistentMapHostScene.city) {
      _wasShowingCityScene = true;
      return;
    }
    if (!_wasShowingCityScene || !mounted) return;
    _wasShowingCityScene = false;
    _lastFeatureSignature = null;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _mapHost.state.scene != PersistentMapHostScene.country) {
        return;
      }
      final center = _currentCenter;
      if (center == null) return;
      unawaited(
        _runCameraIntent(
          MapCameraIntentKind.returnToCountry,
          origin: MapCameraOrigin.sceneTransition,
          target: MapGeoPoint(center.latitude, center.longitude),
          zoom: _currentZoom,
        ),
      );
    });
  }

  String get _cameraSessionKey => 'country:${widget.countryId}';

  bool get _canPersistCountryCamera =>
      _mapHost.state.scene == PersistentMapHostScene.country &&
      !_fitPending &&
      _countryCameraCommitted;

  MapSceneRestorationSnapshot? _currentRestorationSnapshot() {
    if (!_canPersistCountryCamera) return null;
    final center = _currentCenter;
    if (center == null) return null;
    return MapSceneRestorationSnapshot(
      scene: MapSceneKind.country,
      camera: MapCameraSnapshot(
        center: MapGeoPoint(center.latitude, center.longitude),
        zoom: _currentZoom,
      ),
      // Country marker selection belongs only to the current user gesture.
      // Persisting it can manufacture an unsolicited selection on re-entry.
      selectedEntity: null,
      timestamp: DateTime.now().toUtc(),
    );
  }

  void _scheduleCameraPersist() {
    final snapshot = _currentRestorationSnapshot();
    if (snapshot == null) return;
    _cameraPersistTimer?.cancel();
    _cameraPersistTimer = Timer(AppMotion.globeFocus, () {
      if (!mounted) return;
      unawaited(
        _sessionService.updateMapScene(
          _cameraSessionKey,
          snapshot,
          force: true,
        ),
      );
    });
  }

  void _persistCameraNow() {
    final snapshot = _currentRestorationSnapshot();
    if (snapshot == null) return;
    unawaited(
      _sessionService.updateMapScene(_cameraSessionKey, snapshot, force: true),
    );
  }

  mgl.MapLibreMapController? get _activeController {
    final controller = _mapController;
    if (controller == null || controller.isDisposed) return null;
    return controller;
  }

  Future<void> _runCameraIntent(
    MapCameraIntentKind kind, {
    required MapCameraOrigin origin,
    MapGeoPoint? target,
    double? zoom,
  }) async {
    final controller = _activeController;
    if (controller == null) return;
    final currentCenter = _currentCenter;
    final current = MapCameraSnapshot(
      center: currentCenter == null
          ? const MapGeoPoint(0, 0)
          : MapGeoPoint(currentCenter.latitude, currentCenter.longitude),
      zoom: _currentZoom,
    );
    final plan = MapCameraPlanner.plan(
      intent: MapCameraIntent(
        kind: kind,
        scene: MapSceneKind.country,
        origin: origin,
        target: target,
        zoom: zoom,
        insets: const MapViewportInsets(
          left: 36,
          top: 112,
          right: 36,
          bottom: 156,
        ),
      ),
      current: current,
      policy: _scenePolicy,
      reduceMotion: AppMotion.reduceMotionOf(context),
      lowCapability: false,
      twoDimensional: true,
    );
    final lease = _mapHost.runtime.lease;
    _mapHost.runtime.rememberDesiredCamera(lease, plan.target);
    final outcome = await _mapHost.runtime.run<MapCameraCommandOutcome>(
      lease,
      (adapter) => _cameraDriver.execute(adapter: adapter, plan: plan),
    );
    if (outcome == MapCameraCommandOutcome.completed &&
        _mapHost.runtime.isCurrent(lease)) {
      _mapHost.runtime.markCameraCommitted(lease);
      _countryCameraCommitted = true;
    }
  }

  Future<bool> _fitMapBounds(
    SurfaceBounds bounds, {
    double minZoom = 0,
    double maxZoom = 10,
    double left = 56,
    double top = 132,
    double right = 56,
    double bottom = 156,
    bool animate = true,
  }) async {
    final lease = _mapHost.runtime.lease;
    if (!_mapHost.runtime.isCurrent(lease)) return false;
    final expectedCenter = mgl.LatLng(
      (bounds.minLat + bounds.maxLat) / 2,
      (bounds.minLon + bounds.maxLon) / 2,
    );
    debugPrint(
      '[CountryMapCamera] iso=${widget.countryId} action=fit-request '
      'center=${expectedCenter.latitude.toStringAsFixed(4)},'
      '${expectedCenter.longitude.toStringAsFixed(4)} '
      'zoom=$minZoom..$maxZoom '
      'bounds=${bounds.minLat.toStringAsFixed(3)},'
      '${bounds.minLon.toStringAsFixed(3)},'
      '${bounds.maxLat.toStringAsFixed(3)},'
      '${bounds.maxLon.toStringAsFixed(3)}',
    );
    final current = MapCameraSnapshot(
      center: _currentCenter == null
          ? MapGeoPoint(expectedCenter.latitude, expectedCenter.longitude)
          : MapGeoPoint(_currentCenter!.latitude, _currentCenter!.longitude),
      zoom: _currentZoom,
    );
    final fitPlan = MapCameraPlanner.plan(
      intent: MapCameraIntent(
        kind: MapCameraIntentKind.fitCountry,
        scene: MapSceneKind.country,
        bounds: MapGeoBounds(
          southwest: MapGeoPoint(bounds.minLat, bounds.minLon),
          northeast: MapGeoPoint(bounds.maxLat, bounds.maxLon),
        ),
        insets: MapViewportInsets(
          left: left,
          top: top,
          right: right,
          bottom: bottom,
        ),
        durationOverride: animate ? null : Duration.zero,
        origin: MapCameraOrigin.sceneTransition,
      ),
      current: current,
      policy: _scenePolicy,
      reduceMotion: AppMotion.reduceMotionOf(context),
      lowCapability: false,
      twoDimensional: true,
    );
    try {
      final resolved = await _mapHost.runtime.run<mgl.CameraPosition?>(lease, (
        adapter,
      ) async {
        final outcome = await _cameraDriver.execute(
          adapter: adapter,
          plan: fitPlan,
        );
        if (outcome != MapCameraCommandOutcome.completed) return null;
        var position = await adapter.queryCameraPosition();
        if (position == null) return null;
        final clampedZoom = position.zoom.clamp(minZoom, maxZoom).toDouble();
        final latTolerance = math.max(
          1.0,
          (bounds.maxLat - bounds.minLat).abs() * 0.25,
        );
        final lonTolerance = math.max(
          1.0,
          (bounds.maxLon - bounds.minLon).abs() * 0.25,
        );
        final targetOutsideCountry =
            position.target.latitude < bounds.minLat - latTolerance ||
            position.target.latitude > bounds.maxLat + latTolerance ||
            position.target.longitude < bounds.minLon - lonTolerance ||
            position.target.longitude > bounds.maxLon + lonTolerance;
        if (targetOutsideCountry) {
          debugPrint(
            '[CountryMapCamera] iso=${widget.countryId} action=repair '
            'resolved=${position.target.latitude.toStringAsFixed(4)},'
            '${position.target.longitude.toStringAsFixed(4)}',
          );
          final repairPlan = MapCameraPlanner.plan(
            intent: MapCameraIntent(
              kind: MapCameraIntentKind.fitCountry,
              scene: MapSceneKind.country,
              target: MapGeoPoint(
                expectedCenter.latitude,
                expectedCenter.longitude,
              ),
              zoom: clampedZoom,
              durationOverride: Duration.zero,
              origin: MapCameraOrigin.sceneTransition,
            ),
            current: MapCameraSnapshot(
              center: MapGeoPoint(
                position.target.latitude,
                position.target.longitude,
              ),
              zoom: position.zoom,
            ),
            policy: _scenePolicy,
            reduceMotion: true,
            lowCapability: false,
            twoDimensional: true,
          );
          await _cameraDriver.execute(adapter: adapter, plan: repairPlan);
          position =
              await adapter.queryCameraPosition() ??
              mgl.CameraPosition(
                target: expectedCenter,
                zoom: clampedZoom,
                tilt: 0,
                bearing: 0,
              );
        } else if (!MapCameraEquivalence.snapshots(
          MapCameraSnapshot(
            center: MapGeoPoint(
              position.target.latitude,
              position.target.longitude,
            ),
            zoom: position.zoom,
          ),
          MapCameraSnapshot(
            center: MapGeoPoint(
              position.target.latitude,
              position.target.longitude,
            ),
            zoom: clampedZoom,
          ),
        )) {
          final clampPlan = MapCameraPlanner.plan(
            intent: MapCameraIntent(
              kind: MapCameraIntentKind.fitCountry,
              scene: MapSceneKind.country,
              target: MapGeoPoint(
                position.target.latitude,
                position.target.longitude,
              ),
              zoom: clampedZoom,
              durationOverride: Duration.zero,
              origin: MapCameraOrigin.sceneTransition,
            ),
            current: MapCameraSnapshot(
              center: MapGeoPoint(
                position.target.latitude,
                position.target.longitude,
              ),
              zoom: position.zoom,
            ),
            policy: _scenePolicy,
            reduceMotion: true,
            lowCapability: false,
            twoDimensional: true,
          );
          await _cameraDriver.execute(adapter: adapter, plan: clampPlan);
          position =
              await adapter.queryCameraPosition() ??
              mgl.CameraPosition(
                target: position.target,
                zoom: clampedZoom,
                tilt: 0,
                bearing: 0,
              );
        }
        return position;
      });
      if (!mounted || resolved == null || !_mapHost.runtime.isCurrent(lease)) {
        return false;
      }
      final committed = mgl.CameraPosition(
        target: resolved.target,
        zoom: resolved.zoom.clamp(minZoom, maxZoom).toDouble(),
        tilt: 0,
        bearing: 0,
      );
      _handleCameraMove(committed);
      _mapHost.runtime.rememberDesiredCamera(
        lease,
        MapCameraSnapshot(
          center: MapGeoPoint(
            committed.target.latitude,
            committed.target.longitude,
          ),
          zoom: committed.zoom,
          pitch: committed.tilt,
          bearing: committed.bearing,
          insets: MapViewportInsets(
            left: left,
            top: top,
            right: right,
            bottom: bottom,
          ),
        ),
      );
      _mapHost.runtime.markCameraCommitted(lease);
      debugPrint(
        '[CountryMapCamera] iso=${widget.countryId} action=fit-committed '
        'center=${committed.target.latitude.toStringAsFixed(4)},'
        '${committed.target.longitude.toStringAsFixed(4)} '
        'zoom=${committed.zoom.toStringAsFixed(2)}',
      );
      return true;
    } catch (_) {
      // A style/owner/scene replacement invalidates this lease. The next
      // current scene pass reconciles the desired Country viewport instead
      // of allowing the stale camera completion to become visible.
      return false;
    }
  }

  void _handleMapCreated(mgl.MapLibreMapController controller) {
    final previousController = _mapController;
    if (previousController != null &&
        !identical(previousController, controller)) {
      _annotationService = null;
      _styleReady = false;
      _lastFeatureSignature = null;
      _registeredCountryCapsuleImageIds.clear();
    }
    _mapController = controller;
    _mapHost.bindCountryController(
      countryId: widget.countryId,
      controller: controller,
    );
  }

  void _handleStyleLoaded() {
    final controller = _activeController;
    if (controller == null) return;
    _mapHost.markStyleLoaded();
    _styleGeneration = _mapHost.state.styleGeneration;
    _styleReady = true;
    _registeredCountryCapsuleImageIds.clear();
    _logCountryEntryTiming('style-loaded');
    _countryAnnotationsReady = false;
    _countryInteractive = false;
    _countryCameraCommitted = false;
    final annotationService =
        _annotationService ??
        NativeAnnotationLayerService(
          mapController: controller,
          isMapActive: () => _activeController != null,
          isGenerationCurrent: (owner, style, scene) {
            final lease = _mapHost.runtime.lease;
            return lease.ownerGeneration == owner &&
                lease.styleGeneration == style &&
                lease.sceneGeneration == scene;
          },
        );
    annotationService.resetForStyleGeneration(_styleGeneration);
    _annotationService = annotationService;
    _mapHost.bindAnnotationLayerService(
      controller: controller,
      service: annotationService,
    );
    final lease = _mapHost.runtime.lease;
    final styleGeneration = _styleGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_styleReady ||
          _styleGeneration != styleGeneration ||
          _countryInteractive) {
        return;
      }
      setState(() => _countryInteractive = true);
      _logCountryEntryTiming('first-style-frame');
    });
    final hasDesiredCamera = _mapHost.runtime.desiredCamera != null;
    if (_mapHost.state.scene == PersistentMapHostScene.country) {
      // First entry has no semantic camera yet and therefore resolves bounds.
      // Retry/style reconstruction replays the already-authoritative target
      // instead of exposing another fit/query/clamp sequence.
      _fitPending = !hasDesiredCamera;
    }
    unawaited(
      _prepareCountryStyleAndReconcile(
        annotationService: annotationService,
        lease: lease,
      ),
    );
    _lastFeatureSignature = null;
    if (_fitPending) setState(() {});
  }

  Future<void> _prepareCountryStyleAndReconcile({
    required NativeAnnotationLayerService annotationService,
    required MapRuntimeLease lease,
  }) async {
    final registered = await _mapHost.runtime.run<bool>(lease, (adapter) async {
      await registerCountryDestinationDot(adapter);
      return true;
    });
    if (registered != true || !_mapHost.runtime.isCurrent(lease)) return;
    await _reconcileCurrentSceneAfterStyle(
      annotationService: annotationService,
      lease: lease,
    );
    if (!mounted || !_mapHost.runtime.isCurrent(lease)) return;
    // Country readiness does not wait for City-only sprites. Entry joins this
    // same installation if the user chooses a city before warm-up finishes.
    final controller = _activeController;
    if (controller != null) {
      unawaited(
        registerCityPoiIcons(MapLibreAdapter(controller)).catchError((
          Object error,
        ) {
          if (kDebugMode) {
            debugPrint('[CitySprites] warm-up failed: ${error.runtimeType}');
          }
        }),
      );
    }
  }

  Future<void> _reconcileCurrentSceneAfterStyle({
    required NativeAnnotationLayerService annotationService,
    required MapRuntimeLease lease,
  }) async {
    final graphResult = await _mapHost.runtime
        .run<NativeAnnotationUpdateResult>(
          lease,
          (_) => annotationService.reconcileDesiredState(
            ownerGeneration: lease.ownerGeneration,
            styleGeneration: lease.styleGeneration,
            sceneGeneration: lease.sceneGeneration,
          ),
        );
    if (!mounted || !_mapHost.runtime.isCurrent(lease)) return;
    if (graphResult?.isHealthy == true && graphResult?.isStale != true) {
      _mapHost.runtime.markRequiredGraphReady(lease);
      if (_mapHost.state.scene == PersistentMapHostScene.country) {
        _countryAnnotationsReady = true;
      }
    }

    final cameraReconciled = await _mapHost.runtime.reconcileDesiredCamera(
      lease,
    );
    if (!mounted || !_mapHost.runtime.isCurrent(lease)) return;
    if (cameraReconciled &&
        _mapHost.state.scene == PersistentMapHostScene.country) {
      _countryCameraCommitted = true;
    }

    if (_mapHost.runtime.readiness.requiredGraphReady &&
        _mapHost.runtime.readiness.cameraCommitted) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_mapHost.runtime.isCurrent(lease)) return;
      _mapHost.runtime.markFirstAppCommittedFrame(lease);
    }
    if (_mapHost.state.scene == PersistentMapHostScene.country) {
      _scheduleCountryReadinessProbe();
    }
  }

  void _handleCameraMove(mgl.CameraPosition position) {
    _mapHost.recordCamera(position);
    if (_mapHost.state.scene == PersistentMapHostScene.city) return;
    _currentCenter = position.target;
    _currentZoom = position.zoom;
    final nextDisclosureBand = _disclosureHysteresis.resolve(position.zoom);
    final nextBucket = _markerBucketForCamera(position.target, position.zoom);
    if ((nextBucket != _markerCameraBucket ||
            nextDisclosureBand != _currentDisclosureBand) &&
        mounted) {
      setState(() {
        _markerCameraBucket = nextBucket;
        _currentDisclosureBand = nextDisclosureBand;
      });
    }
  }

  void _handleCameraIdle() {
    if (_mapHost.state.scene == PersistentMapHostScene.city) {
      _mapHost.dispatchCameraIdle();
      return;
    }
    // The native map emits an idle for its provisional/previous camera before
    // the async country boundary fit commits. Never promote that camera to
    // semantic desired state: style reconciliation would replay it after the
    // correct fit (Russia could consequently reopen over northern Canada).
    if (_countryInteractive && _canPersistCountryCamera) {
      final center = _currentCenter;
      if (center != null) {
        final lease = _mapHost.runtime.lease;
        _mapHost.runtime.rememberDesiredCamera(
          lease,
          MapCameraSnapshot(
            center: MapGeoPoint(center.latitude, center.longitude),
            zoom: _currentZoom,
            insets: const MapViewportInsets(
              left: 36,
              top: 112,
              right: 36,
              bottom: 96,
            ),
          ),
        );
      }
    }
    if (_canPersistCountryCamera) _scheduleCameraPersist();
  }

  void _handleMapIdle() {
    if (_mapHost.state.scene == PersistentMapHostScene.city) {
      _mapHost.dispatchMapIdle();
      return;
    }
    if (_styleReady && _activeController != null && !_firstMapIdleLogged) {
      _firstMapIdleLogged = true;
      _logCountryEntryTiming('first-map-idle');
    }
    // Idle is telemetry/fallback only. Scene readiness is driven by the
    // current graph + final camera commit + the next useful Flutter frame.
    _scheduleCountryReadinessProbe();
  }

  void _scheduleCountryReadinessProbe() {
    if (_countryFrameProbeScheduled ||
        _countrySceneReady ||
        !_countryAnnotationsReady ||
        !_countryCameraCommitted ||
        !_mapHost.runtime.readiness.requiredGraphReady ||
        !_mapHost.runtime.readiness.cameraCommitted ||
        !mounted ||
        _mapHost.state.scene != PersistentMapHostScene.country) {
      return;
    }
    _countryFrameProbeScheduled = true;
    final lease = _mapHost.runtime.lease;
    unawaited(_completeCountryReadinessAfterFrame(lease));
  }

  Future<void> _completeCountryReadinessAfterFrame(
    MapRuntimeLease lease,
  ) async {
    await WidgetsBinding.instance.endOfFrame;
    _countryFrameProbeScheduled = false;
    if (!mounted ||
        !_countryAnnotationsReady ||
        !_countryCameraCommitted ||
        _mapHost.state.scene != PersistentMapHostScene.country ||
        !_mapHost.runtime.isCurrent(lease)) {
      return;
    }
    _mapHost.runtime.markFirstAppCommittedFrame(lease);
    if (!_mapHost.runtime.readiness.sceneReady) return;
    _completeCountryVisualHandoff();
  }

  void _completeCountryVisualHandoff() {
    if (!mounted) return;
    _countrySceneReady = true;
    if (_countryInteractive) return;
    setState(() => _countryInteractive = true);
    _logCountryEntryTiming('scene-ready');
  }

  void _logCountryEntryTiming(String milestone) {
    if (!kDebugMode && !kProfileMode) return;
    final elapsedMs = _entryStopwatch.elapsedMilliseconds;
    PerformanceDiagnostics.instant(
      'screen_ready',
      'country_map_entry',
      fields: <String, Object?>{
        'milestone': milestone,
        'elapsedMs': elapsedMs,
        'budgetMs': 300,
        'outcome': elapsedMs <= 300 ? 'pass' : 'miss',
      },
    );
    debugPrint(
      '[CountryMapEntry] iso=${widget.countryId} milestone=$milestone '
      'elapsedMs=$elapsedMs budgetMs=300 '
      'status=${elapsedMs <= 300 ? 'pass' : 'miss'}',
    );
  }

  Future<void> _handleMapClick(AppMapClickDetails details) async {
    if (_mapHost.dispatchClick(details)) return;
    final controller = _activeController;
    if (controller == null || !_styleReady) return;
    final selectionSceneGeneration = _mapHost.state.sceneGeneration;
    final selectionCountryId = widget.countryId;
    try {
      final lease = _mapHost.runtime.lease;
      var features =
          await _mapHost.runtime.run<List<dynamic>>(
            lease,
            (adapter) => adapter.queryRenderedFeatures(
              details.point,
              NativeAnnotationLayerIds.countryTapLayerIds,
              null,
            ),
          ) ??
          const <dynamic>[];
      if (features.isEmpty && _mapHost.runtime.isCurrent(lease)) {
        const radius = 10.0;
        features =
            await _mapHost.runtime.run<List<dynamic>>(
              lease,
              (adapter) => adapter.queryRenderedFeaturesInRect(
                Rect.fromLTRB(
                  details.point.x - radius,
                  details.point.y - radius,
                  details.point.x + radius,
                  details.point.y + radius,
                ),
                NativeAnnotationLayerIds.countryTapLayerIds,
                null,
              ),
            ) ??
            const <dynamic>[];
      }
      if (!mounted ||
          widget.countryId != selectionCountryId ||
          _mapHost.state.scene != PersistentMapHostScene.country ||
          _mapHost.state.sceneGeneration != selectionSceneGeneration ||
          !identical(controller, _activeController)) {
        return;
      }
      if (features.isEmpty) {
        if (_selectedNode != null) {
          unawaited(_dismissSelectedNodeAnimated());
        } else if (_selectedContextualCountryId != null) {
          setState(() {
            _selectedContextualCountryId = null;
          });
        }
        return;
      }
      final identity =
          AppMapFeatureGeoJsonBuilder.renderedFeatureIdentityFromFeatures(
            features,
          );
      if (identity == null) return;
      final contextualMarker = _contextualCountryByAppId[identity.appId];
      if (contextualMarker != null) {
        if (_selectedContextualCountryId != contextualMarker.country.id) {
          AppHaptics.markerSelection();
        }
        _selectedDismissController.stop();
        setState(() {
          _isClosingSelectedNode = false;
          _selectedNode = null;
          _selectedContextualCountryId = contextualMarker.country.id;
        });
        return;
      }
      final marker = _markerByAppId[identity.appId];
      if (marker == null) return;
      final node = marker.primaryNode;
      if (_selectedNode?.id != node.id) AppHaptics.markerSelection();
      _selectedDismissController.stop();
      setState(() {
        _isClosingSelectedNode = false;
        _selectedContextualCountryId = null;
        _selectedNode = node;
      });
      unawaited(
        _prepareCitySceneForNode(
          node,
        ).then<void>((_) {}, onError: (error, stackTrace) {}),
      );
      // Selection only reveals the compact city card. The country → city
      // camera transaction starts after `Şehri Aç`, once City data is ready
      // on this same native host.
    } catch (_) {
      // Style reload or route disposal can invalidate a rendered-feature query.
    }
  }

  double get _selectedMarkerScale {
    if (!_isClosingSelectedNode) {
      return SemanticPoiVisualScale.selectedGlyphScale;
    }
    final eased = Curves.easeInOutCubic.transform(
      _selectedDismissController.value,
    );
    return SemanticPoiVisualScale.selectedGlyphScale +
        (1 - SemanticPoiVisualScale.selectedGlyphScale) * eased;
  }

  Future<void> _dismissSelectedNodeAnimated() async {
    if (_selectedNode == null || _isClosingSelectedNode) return;
    setState(() => _isClosingSelectedNode = true);
    try {
      await _selectedDismissController.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted || !_isClosingSelectedNode) return;
    setState(() {
      _selectedNode = null;
      _isClosingSelectedNode = false;
    });
  }

  void _scheduleNativeAnnotations({
    required CountryMapDisclosureResult disclosure,
    required List<_ContextualCountryMarker> contextualCountries,
    required Map<String, TravelDestination> placesById,
    required Map<String, TravelDestination> placesByGeonameId,
  }) {
    if (_mapHost.state.scene != PersistentMapHostScene.country ||
        !_styleReady ||
        _annotationService == null) {
      return;
    }
    final referenceSignature = jsonEncode(<Object?>[
      _styleGeneration,
      Localizations.localeOf(context).toLanguageTag(),
      for (final marker in disclosure.markers)
        <Object?>[
          marker.nodes.map((node) => node.id).toList(growable: false),
          // A locale/catalog refresh can change names and geometry without
          // changing IDs or visit status. Re-upload the corresponding capsule
          // and source rather than keeping the first (possibly empty) label.
          marker.primaryNode.label,
          marker.primaryNode.lat,
          marker.primaryNode.lon,
          marker.primaryNode.kind.name,
          CountryMapDisclosureEngine.priorityFor(marker.primaryNode).round(),
          marker.showLabel,
          marker.prominence.name,
          marker.overviewLabelEligible,
          _projectedPlaceForNode(
            marker.primaryNode,
            placesById: placesById,
            placesByGeonameId: placesByGeonameId,
          )?.status,
        ],
      for (final marker in contextualCountries)
        <Object?>[
          marker.country.id,
          marker.country.name,
          marker.country.status,
          marker.country.lat,
          marker.country.lon,
          marker.link.relationship.name,
        ],
    ]);
    final selectedSignature = jsonEncode(<Object?>[
      _styleGeneration,
      _selectedNode?.id,
      _selectedContextualCountryId,
      _selectedMarkerScale,
    ]);
    final referenceSelectionSignature = jsonEncode(<Object?>[
      _styleGeneration,
      _selectedNode?.id,
      _selectedContextualCountryId,
      _isClosingSelectedNode,
    ]);
    final signature =
        '$referenceSignature|$selectedSignature|$referenceSelectionSignature';
    if (_lastFeatureSignature == signature) return;
    _lastFeatureSignature = signature;

    final plannedLabels = disclosure.markers
        .where((marker) => marker.showLabel)
        .map((marker) => marker.primaryNode.label)
        .join(', ');
    debugPrint(
      '[CountryMap] disclosure band=${disclosure.band.name} '
      'countryId=${widget.countryId} zoom=$_currentZoom '
      'destinationCount=${disclosure.totalNodeCount} '
      'referenceSourceCount=${disclosure.shownMarkerCount} '
      'primary=${disclosure.primaryCount} secondary=${disclosure.secondaryCount} '
      'markerCandidateCount=${disclosure.markerCandidateCount} '
      'labelCandidateCount=${disclosure.labelEligibleCount} '
      'discovery=${disclosure.discoveryCount} selected=${_selectedNode == null ? 0 : 1} '
      'sourceFingerprintChanged=true cameraContextUsed=false '
      'styleGeneration=$_styleGeneration '
      'sceneGeneration=${_mapHost.runtime.sceneGeneration} '
      'labels=$plannedLabels',
    );

    final markerByAppId = <String, CountryMapDisclosureMarker>{};
    final contextualCountryByAppId = <String, _ContextualCountryMarker>{};
    final capsuleSpecsById = <String, CountryDestinationCapsuleSpec>{};
    final referenceFeatures = <AppMapFeature>[];
    final selectedFeatures = <AppMapFeature>[];
    for (final marker in disclosure.markers) {
      final node = marker.primaryNode;
      final appId = 'country-node:${node.id}';
      markerByAppId[appId] = marker;
      final place = _projectedPlaceForNode(
        node,
        placesById: placesById,
        placesByGeonameId: placesByGeonameId,
      );
      final selected = node.id == _selectedNode?.id;
      final status = place?.status ?? 'default';
      final capsuleSpec = CountryDestinationCapsuleSpec.forDestination(
        domainId: node.id,
        title: node.label,
        status: status,
      );
      capsuleSpecsById[capsuleSpec.imageId] = capsuleSpec;
      referenceFeatures.add(
        AppMapFeature(
          appId: appId,
          domainId: node.id,
          title: node.label,
          kind: AppMapFeatureKind.poi,
          status: status,
          selected: false,
          category: node.kind.name,
          markerStyle: countryMapMarkerStyleFor(
            node: node,
            showLabel: marker.showLabel,
            selected: false,
            prominence: marker.prominence,
          ),
          semanticIconImage: countryDestinationIconImageId(status),
          semanticLabelImage: capsuleSpec.imageId,
          disclosureClass: marker.prominence.name,
          overviewLabelEligible: marker.overviewLabelEligible,
          editorialRank: referenceFeatures.length + 1,
          priority: CountryMapDisclosureEngine.priorityFor(node).round(),
          labelMode: AppMapFeatureLabelMode.important,
          lat: node.lat,
          lon: node.lon,
        ),
      );
      if (selected) {
        selectedFeatures.add(
          AppMapFeature(
            appId: appId,
            domainId: node.id,
            title: node.label,
            kind: AppMapFeatureKind.poi,
            status: status,
            selected: true,
            category: node.kind.name,
            markerStyle: countryMapMarkerStyleFor(
              node: node,
              showLabel: true,
              selected: true,
            ),
            semanticIconImage: countryDestinationIconImageId(status),
            semanticLabelImage: capsuleSpec.imageId,
            visualScale: _selectedMarkerScale,
            priority: CountryMapDisclosureEngine.priorityFor(node).round(),
            labelMode: AppMapFeatureLabelMode.selected,
            lat: node.lat,
            lon: node.lon,
          ),
        );
      }
    }
    for (final marker in contextualCountries) {
      final country = marker.country;
      final appId = 'context-country:${country.id}';
      contextualCountryByAppId[appId] = marker;
      final selected = country.id == _selectedContextualCountryId;
      final flag = CountryFlag.emoji(country.id);
      final capsuleSpec = CountryDestinationCapsuleSpec.forCountry(
        domainId: country.id,
        title: country.name,
        status: country.status,
      );
      capsuleSpecsById[capsuleSpec.imageId] = capsuleSpec;
      referenceFeatures.add(
        AppMapFeature(
          appId: appId,
          domainId: country.id,
          title: [?flag, country.name].join(' '),
          kind: AppMapFeatureKind.poi,
          status: country.status,
          selected: false,
          category:
              marker.link.relationship == ContextualCountryRelationship.enclosed
              ? AppMapFeatureCategory.contextualEnclaveCountry
              : AppMapFeatureCategory.contextualNeighborCountry,
          markerStyle: 'country-destination',
          semanticIconImage: contextualCountryIconImageId(country.status),
          semanticLabelImage: capsuleSpec.imageId,
          disclosureClass: 'discovery',
          overviewLabelEligible: false,
          priority: 1000000,
          labelMode: AppMapFeatureLabelMode.none,
          lat: country.lat,
          lon: country.lon,
        ),
      );
      if (selected) {
        selectedFeatures.add(
          AppMapFeature(
            appId: appId,
            domainId: country.id,
            title: [?flag, country.name].join(' '),
            kind: AppMapFeatureKind.poi,
            status: country.status,
            selected: true,
            category:
                marker.link.relationship ==
                    ContextualCountryRelationship.enclosed
                ? AppMapFeatureCategory.contextualEnclaveCountry
                : AppMapFeatureCategory.contextualNeighborCountry,
            markerStyle: 'country-selected',
            semanticIconImage: contextualCountryIconImageId(country.status),
            semanticLabelImage: capsuleSpec.imageId,
            disclosureClass: 'discovery',
            overviewLabelEligible: false,
            visualScale: SemanticPoiVisualScale.selectedGlyphScale,
            priority: 1000000,
            labelMode: AppMapFeatureLabelMode.none,
            lat: country.lat,
            lon: country.lon,
          ),
        );
      }
    }
    _markerByAppId = Map<String, CountryMapDisclosureMarker>.unmodifiable(
      markerByAppId,
    );
    _contextualCountryByAppId =
        Map<String, _ContextualCountryMarker>.unmodifiable(
          contextualCountryByAppId,
        );
    final selectedAppIds = _isClosingSelectedNode
        ? const <String>{}
        : selectedFeatures.map((feature) => feature.appId).toSet();
    final visibleReferenceFeatures = referenceFeatures
        .where((feature) => !selectedAppIds.contains(feature.appId))
        .toList(growable: false);
    final referenceCollection =
        AppMapFeatureGeoJsonBuilder.buildFeatureCollection(
          visibleReferenceFeatures,
          limit: _scenePolicy.maximumFeatures,
        );
    final selectedCollection =
        AppMapFeatureGeoJsonBuilder.buildFeatureCollection(
          selectedFeatures,
          limit: 1,
        );
    final selectedPayloadSignature = jsonEncode(<Object?>[
      selectedSignature,
      for (final feature in selectedFeatures)
        <Object?>[
          feature.appId,
          feature.title,
          feature.status,
          feature.semanticIconImage,
          feature.semanticLabelImage,
        ],
    ]);
    final service = _annotationService;
    if (service == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || service != _annotationService || !_styleReady) return;
      unawaited(
        _updateNativeAnnotations(
          service: service,
          signature: signature,
          referenceCollection: referenceCollection,
          selectedCollection: selectedCollection,
          // Country selection moves one feature from the stable reference
          // channel into the sparse selected channel. Include selection in
          // the reference hash so switching/clearing selection cannot reuse
          // the previous filtered payload.
          referencePayloadHash:
              '$referenceSignature|$referenceSelectionSignature',
          // Selection status changes the city medallion sprite even while the
          // selected identity stays the same.
          selectedPayloadHash: selectedPayloadSignature,
          capsuleSpecs: capsuleSpecsById.values.toList(growable: false),
        ),
      );
    });
  }

  Future<void> _updateNativeAnnotations({
    required NativeAnnotationLayerService service,
    required String signature,
    required Map<String, dynamic> referenceCollection,
    required Map<String, dynamic> selectedCollection,
    required String referencePayloadHash,
    required String selectedPayloadHash,
    required List<CountryDestinationCapsuleSpec> capsuleSpecs,
  }) async {
    final lease = _mapHost.runtime.lease;
    final pendingCapsules = capsuleSpecs
        .where(
          (spec) => !_registeredCountryCapsuleImageIds.contains(spec.imageId),
        )
        .toList(growable: false);
    try {
      final result = await _mapHost.runtime.run<NativeAnnotationUpdateResult>(
        lease,
        (adapter) async {
          await registerCountryDestinationCapsules(adapter, pendingCapsules);
          return service.updateCountryChannels(
            referenceFeatureCollection: referenceCollection,
            selectedFeatureCollection: selectedCollection,
            ownerGeneration: lease.ownerGeneration,
            styleGeneration: lease.styleGeneration,
            sceneGeneration: lease.sceneGeneration,
            referencePayloadHash: referencePayloadHash,
            selectedPayloadHash: selectedPayloadHash,
          );
        },
      );
      if (result == null) return;
      if (_mapHost.runtime.isCurrent(lease)) {
        _registeredCountryCapsuleImageIds.addAll(
          pendingCapsules.map((spec) => spec.imageId),
        );
      }
      if (!result.isHealthy && _lastFeatureSignature == signature) {
        _lastFeatureSignature = null;
      }
      if (result.isHealthy &&
          !result.isStale &&
          _mapHost.runtime.isCurrent(lease)) {
        _mapHost.runtime.markRequiredGraphReady(lease);
        _countryAnnotationsReady = true;
        _scheduleCountryReadinessProbe();
      }
    } catch (error, stack) {
      if (_mapHost.runtime.isCurrent(lease)) {
        PrivacyDiagnostics.error(
          'country_map_annotations_failed',
          error,
          stack,
        );
      }
      if (_lastFeatureSignature == signature) {
        _lastFeatureSignature = null;
      }
    }
  }

  @override
  void dispose() {
    CityMapOverlayController.instance.dismissForHost(widget.countryId);
    _mapHost.removeListener(_handlePersistentHostChanged);
    _cameraPersistTimer?.cancel();
    _selectedDismissController.dispose();
    _persistCameraNow();
    _annotationService = null;
    _mapHost.releaseController(expectedController: _mapController);
    _mapController = null;
    super.dispose();
  }

  ({
    String countryId,
    CountrySurfaceType surfaceType,
    String? selectedAdmin1Code,
    String? languageCode,
  })
  _surfaceArgsFor(CountrySurfaceType surfaceType) => (
    countryId: widget.countryId,
    surfaceType: surfaceType,
    selectedAdmin1Code: null,
    languageCode: Localizations.localeOf(context).languageCode,
  );

  static int _markerBucketForCamera(mgl.LatLng center, double zoom) {
    final zoomBucket = (zoom * 2).floor();
    final cellDegrees = switch (zoom) {
      < 5.8 => 1.6,
      < 6.8 => 0.8,
      < 8.2 => 0.35,
      _ => 0.16,
    };
    return Object.hash(
      zoomBucket,
      (center.latitude / cellDegrees).floor(),
      (center.longitude / cellDegrees).floor(),
    );
  }

  @override
  void didUpdateWidget(covariant CountryMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.countryId == widget.countryId) return;
    _mapHost.beginCountryRoute(widget.countryId);
    _cameraPersistTimer?.cancel();
    _mapHost.cameraArbiter.cancelForLifecycle();
    _busyNodeIds.clear();
    _selectedDismissController.stop();
    _selectedNode = null;
    _isClosingSelectedNode = false;
    _selectedContextualCountryId = null;
    _busyContextualCountryIds.clear();
    _currentCenter = null;
    _currentZoom = 5.5;
    _markerCameraBucket = _markerBucketForCamera(const mgl.LatLng(0, 0), 5.5);
    _fitPending = true;
    _fitInFlight = false;
    _countryCameraCommitted = false;
    _styleReady = false;
    _styleGeneration = 0;
    _countryAnnotationsReady = false;
    _countryInteractive = false;
    _countryFrameProbeScheduled = false;
    _countrySceneReady = false;
    _firstMapIdleLogged = false;
    _wasShowingCityScene = false;
    _entryStopwatch
      ..reset()
      ..start();
    _annotationService = null;
    _mapController = null;
    _lastFeatureSignature = null;
    _markerByAppId = const <String, CountryMapDisclosureMarker>{};
    _contextualCountryByAppId = const <String, _ContextualCountryMarker>{};
    final countryId = widget.countryId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.countryId == countryId) {
        unawaited(
          ref.read(sessionServiceProvider).updateLastCountry(countryId),
        );
      }
    });
  }

  TravelDestination? _projectedPlaceForNode(
    SurfaceNode node, {
    required Map<String, TravelDestination> placesById,
    required Map<String, TravelDestination> placesByGeonameId,
  }) {
    if (node.kind == SurfaceNodeKind.admin1Region) {
      return placesById[node.id];
    }
    return placesByGeonameId[node.geonameId?.toString() ?? ''] ??
        placesById[node.id];
  }

  Future<TravelDestination> _resolvePlace(SurfaceNode node) async {
    final repository = await ref.read(geoEntityRepositoryProvider.future);
    final place = await repository.destination(node.id);
    if (place == null) {
      throw StateError('Unknown destination stable id: ${node.id}');
    }
    return place;
  }

  /// Resolve a selected city before its CTA is pressed.  The resulting
  /// Future is shared by the CTA so projection never runs twice.
  Future<TravelDestination> _prewarmProjectedPlace(SurfaceNode node) {
    final existing = _projectedPlaceRequests[node.id];
    if (existing != null) return existing;

    late final Future<TravelDestination> request;
    request = () async {
      try {
        return await _resolvePlace(node);
      } catch (_) {
        if (identical(_projectedPlaceRequests[node.id], request)) {
          _projectedPlaceRequests.remove(node.id);
        }
        rethrow;
      }
    }();
    _projectedPlaceRequests[node.id] = request;
    return request;
  }

  /// Resolves the target place and its first persisted POI payload before the
  /// shared MapLibre host leaves the Country scene.  Starting the camera with
  /// an empty source used to make markers and labels pop in mid-flight.
  Future<TravelDestination> _prepareCitySceneForNode(SurfaceNode node) {
    final existing = _cityScenePreparationRequests[node.id];
    if (existing != null) return existing;

    late final Future<TravelDestination> request;
    request = () async {
      final sw = Stopwatch()..start();
      citySurfaceV2Log('country-city prefetch started place=${node.id}');
      try {
        final place = await _prewarmProjectedPlace(node);
        citySurfaceV2Log(
          'country-city projected-place ready place=${node.id} '
          'elapsedMs=${sw.elapsedMilliseconds}',
        );
        final repository = await ref.read(geoEntityRepositoryProvider.future);
        // Prepare only the compact City map projection selected by the user.
        // The City provider shares this activation-scoped in-flight/cache key,
        // so navigation consumes the same request instead of querying twice.
        final immutable = await repository.immutableDestinationMapSet(
          place.id,
          limit: 500,
        );
        citySurfaceV2Log(
          'country-city immutable ready place=${node.id} '
          'count=${immutable.length} elapsedMs=${sw.elapsedMilliseconds}',
        );
        _preparedCityFrames[node.id] = CityInitialFramingPolicy.resolve(
          cityCenter: MapGeoPoint(place.lat, place.lon),
          contentPoints: immutable.map((poi) => MapGeoPoint(poi.lat, poi.lon)),
          population: place.population,
          administrativeRegion: place.featureCode == 'ADM1',
        );
        return place;
      } catch (_) {
        if (identical(_cityScenePreparationRequests[node.id], request)) {
          _cityScenePreparationRequests.remove(node.id);
        }
        rethrow;
      }
    }();
    _cityScenePreparationRequests[node.id] = request;
    return request;
  }

  Future<void> _openSelectedNode() async {
    final node = _selectedNode;
    if (node == null || !node.isNavigable || _busyNodeIds.contains(node.id)) {
      return;
    }

    setState(() => _busyNodeIds.add(node.id));
    MapSceneTransitionTicket? readinessTicket;
    int? transactionId;
    try {
      citySurfaceV2Log('country-city selected place=${node.id}');
      // Source preparation is data work, not a visual transition.  The
      // persistent host must keep rendering Country until City has a real,
      // populated payload; otherwise labels arrive late and markers pop into
      // the middle of the zoom animation.
      final place = await _prepareCitySceneForNode(node);
      if (!mounted || _selectedNode?.id != node.id) return;

      // Selection authorized opening this City, but it does not belong to the
      // next scene. Clear it before transferring native scene ownership so a
      // return to Country also starts with no selected marker/card.
      setState(() => _selectedNode = null);

      // The persistent canvas already exists. Record its generation only when
      // there is a concrete target scene ready to commit.
      transactionId = _mapHost.beginCityTransaction();
      final sceneCommit = CitySceneCommit(transactionId: transactionId);
      readinessTicket = _cityTransitionCoordinator.begin(
        generation: _mapHost.state.styleGeneration,
      );
      readinessTicket.markContainerMounted();
      if (_activeController == null) {
        throw StateError('Country map controller is unavailable.');
      }
      readinessTicket.markControllerAttached();
      if (!_styleReady) {
        throw StateError('Country map style is not ready.');
      }
      readinessTicket.markStyleReady();

      // Do not begin the visual descent yet. City first makes its required
      // native source healthy on this same controller; only then does it set
      // the target camera and asks Country to animate.
      final frame =
          _preparedCityFrames[node.id] ??
          CityInitialFramingPolicy.resolve(
            cityCenter: MapGeoPoint(place.lat, place.lon),
            contentPoints: const <MapGeoPoint>[],
            population: place.population,
            administrativeRegion: place.featureCode == 'ADM1',
          );
      final handoff = CityMapHandoff(
        latitude: frame.targetCenter.latitude,
        longitude: frame.targetCenter.longitude,
        zoom: frame.targetZoom,
        pitch: AppMotion.reduceMotionOf(context)
            ? 0
            : PersistentMapHost.cityEntryPitch,
        bearing: 0,
        readinessTicket: readinessTicket,
        sceneCommit: sceneCommit,
      );
      if (!mounted) return;
      await CityMapNavigation.open(
        context,
        countryId: widget.countryId,
        destinationId: place.id,
        handoff: handoff,
      );
    } catch (_) {
      readinessTicket?.cancel();
      if (transactionId != null) {
        _mapHost.cancelCityTransaction(transactionId);
      }
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.commonSomethingWentWrong,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busyNodeIds.remove(node.id));
      }
    }
  }

  Future<void> _addMemoryToSelectedNode() async {
    final node = _selectedNode;
    if (node == null || !node.isNavigable || _busyNodeIds.contains(node.id)) {
      return;
    }

    setState(() => _busyNodeIds.add(node.id));
    try {
      final place = await _prewarmProjectedPlace(node);
      if (!mounted || _selectedNode?.id != node.id) return;
      await QuickMemorySheet.show(context, placeId: place.id);
    } finally {
      if (mounted) {
        setState(() => _busyNodeIds.remove(node.id));
      }
    }
  }

  Future<void> _openContextualCountry(_ContextualCountryMarker marker) async {
    final countryId = marker.country.id;
    if (_busyContextualCountryIds.contains(countryId)) return;
    setState(() => _busyContextualCountryIds.add(countryId));
    try {
      final destinations = await ref.read(
        destinationsByCountryProvider(countryId).future,
      );
      if (!mounted || _selectedContextualCountryId != countryId) return;
      final target = ContextualCountryNavigation.resolve(
        countryIso2: countryId,
        destinationIds: destinations.map((destination) => destination.id),
      );
      if (target.kind == ContextualCountryOpenKind.cityMap) {
        final place = destinations.singleWhere(
          (destination) => destination.id == target.destinationId,
        );
        final repository = await ref.read(geoEntityRepositoryProvider.future);
        final immutable = await repository.immutableDestinationMapSet(
          place.id,
          limit: 500,
        );
        final frame = CityInitialFramingPolicy.resolve(
          cityCenter: MapGeoPoint(place.lat, place.lon),
          contentPoints: immutable.map((poi) => MapGeoPoint(poi.lat, poi.lon)),
          population: place.population,
          administrativeRegion: place.featureCode == 'ADM1',
        );
        if (!mounted || _selectedContextualCountryId != countryId) return;
        if (_activeController == null) {
          throw StateError('Country map controller is unavailable.');
        }
        if (!_styleReady) {
          throw StateError('Country map style is not ready.');
        }

        setState(() => _selectedContextualCountryId = null);
        final transactionId = _mapHost.beginCityTransaction();
        final sceneCommit = CitySceneCommit(transactionId: transactionId);
        final readinessTicket = _cityTransitionCoordinator.begin(
          generation: _mapHost.state.styleGeneration,
        );
        readinessTicket.markContainerMounted();
        readinessTicket.markControllerAttached();
        readinessTicket.markStyleReady();

        try {
          await CityMapNavigation.open(
            context,
            countryId: target.countryIso2,
            destinationId: place.id,
            handoff: CityMapHandoff(
              hostCountryId: widget.countryId,
              latitude: frame.targetCenter.latitude,
              longitude: frame.targetCenter.longitude,
              zoom: frame.targetZoom,
              pitch: AppMotion.reduceMotionOf(context)
                  ? 0
                  : PersistentMapHost.cityEntryPitch,
              bearing: 0,
              readinessTicket: readinessTicket,
              sceneCommit: sceneCommit,
            ),
          );
        } catch (_) {
          readinessTicket.cancel();
          _mapHost.cancelCityTransaction(transactionId);
          rethrow;
        }
      } else {
        debugPrint(
          '[ContextualCountry] open country-map '
          'from=${widget.countryId} to=${target.countryIso2} '
          'destinations=${destinations.length}',
        );
        context.replace(
          '/country/${target.countryIso2}/map?'
          '${Uri(queryParameters: {'returnTo': widget.countryId}).query}',
        );
      }
    } catch (_) {
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.commonSomethingWentWrong,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busyContextualCountryIds.remove(countryId));
      }
    }
  }

  void _leaveCountryMap() {
    CityMapOverlayController.instance.dismissForHost(widget.countryId);
    final returnCountryId = widget.returnCountryId?.trim().toUpperCase();
    if (returnCountryId != null && returnCountryId.isNotEmpty) {
      context.replace('/country/$returnCountryId/map');
      return;
    }
    context.pop();
  }

  /// The Country-map side tick belongs to the selected city only.  A city
  /// visit is persisted as direct evidence; [StatusPropagationService] then
  /// derives the containing country's effective visited state.
  Future<void> _toggleSelectedNodeVisited() async {
    final node = _selectedNode;
    if (node == null || !node.isNavigable || _countryStatusBusy) return;

    setState(() {
      _countryStatusBusy = true;
      _busyNodeIds.add(node.id);
    });
    try {
      final place = await _prewarmProjectedPlace(node);
      final service = ref.read(statusPropagationProvider);
      final wasManual = await service.hasManualPlaceVisit(place.id);
      final result = await service.setManualPlaceVisited(
        placeId: place.id,
        visited: !wasManual,
      );
      if (!mounted) return;

      AppFeedback.showStatus(
        context,
        kind: result.blocked
            ? AppFeedbackKind.blocked
            : AppFeedbackKind.visited,
        title:
            result.localizedMessage(context.l10n) ??
            (!wasManual
                ? context.l10n.countryMapMarkedVisited
                : context.l10n.countryMapUnmarked),
      );
    } catch (_) {
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.commonTryAgainLater,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _countryStatusBusy = false;
          _busyNodeIds.remove(node.id);
        });
      }
    }
  }

  Future<bool> _fitToViewportPlan(
    CountryMapViewportPlan plan, {
    required bool animate,
  }) {
    return _fitMapBounds(
      plan.bounds,
      minZoom: plan.minZoom,
      maxZoom: plan.maxZoom,
      left: 36,
      top: 112,
      right: 36,
      bottom: 96,
      animate: animate,
    );
  }

  Widget _buildSurfaceTypeToggle(CountrySurfacePolicy policy) {
    if (!policy.showSurfaceToggle) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final selected = ref.watch(
      selectedCountrySurfaceTypeProvider(widget.countryId),
    );
    final resolvedSelected = policy.resolveSurfaceType(selected);
    return Wrap(
      spacing: 8,
      children: [
        if (policy.supportsRegions)
          ChoiceChip(
            label: Text(l10n.countrySurfaceRegions),
            selected: resolvedSelected == CountrySurfaceType.regions,
            onSelected: (_) {
              ref
                  .read(
                    selectedCountrySurfaceTypeProvider(
                      widget.countryId,
                    ).notifier,
                  )
                  .select(CountrySurfaceType.regions);
              setState(() {
                _selectedNode = null;
                _selectedContextualCountryId = null;
                _fitPending = true;
              });
            },
          ),
        if (policy.supportsDestinations)
          ChoiceChip(
            label: Text(l10n.homeAtlasMetricDestinations),
            selected: resolvedSelected == CountrySurfaceType.destinations,
            onSelected: (_) {
              ref
                  .read(
                    selectedCountrySurfaceTypeProvider(
                      widget.countryId,
                    ).notifier,
                  )
                  .select(CountrySurfaceType.destinations);
              setState(() {
                _selectedNode = null;
                _selectedContextualCountryId = null;
                _fitPending = true;
              });
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final countryAsync = ref.watch(countryProvider(widget.countryId));
    final surfacePolicy = ref
        .watch(countrySurfacePolicyRegistryProvider)
        .policyFor(widget.countryId);
    final selectedSurfaceType = surfacePolicy.resolveSurfaceType(
      ref.watch(selectedCountrySurfaceTypeProvider(widget.countryId)),
    );
    final surfaceArgs = _surfaceArgsFor(selectedSurfaceType);
    final localizedContent = ref.read(localizedContentServiceProvider);
    final locale = Localizations.localeOf(context);
    final colors = AppColorTokens.of(context);

    return PopScope<void>(
      canPop: widget.returnCountryId == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.returnCountryId != null) {
          _leaveCountryMap();
        }
      },
      child: Scaffold(
        backgroundColor: colors.appBackground,
        body: countryAsync.when(
          // A POI visit changes the derived Country status and refreshes this
          // provider. Keep the current persistent map subtree mounted during
          // that refresh; replacing it with the loading state disposes the
          // in-place City overlay and makes Back land on Country. Wishlist and
          // planned do not affect the hierarchy, which is why only visited
          // exposed the bug.
          skipLoadingOnReload: true,
          skipLoadingOnRefresh: true,
          data: (country) {
            if (country == null) {
              return AppStateView(
                kind: AppStateKind.unavailable,
                title: l10n.countryMapCountryNotFound,
                message: l10n.commonTryAgainLater,
                primaryActionLabel: l10n.commonRetry,
                onPrimaryAction: () =>
                    ref.invalidate(countryProvider(widget.countryId)),
              );
            }

            final placesAsync = ref.watch(
              destinationsByCountryProvider(widget.countryId),
            );
            final places = placesAsync.maybeWhen(
              data: (value) => value,
              orElse: () => const <TravelDestination>[],
            );
            final placesById = {for (final place in places) place.id: place};
            final placesByGeonameId = {
              for (final place in places)
                if (place.geonameId != null && place.geonameId!.isNotEmpty)
                  place.geonameId!: place,
            };
            final contextualCountries = <_ContextualCountryMarker>[];
            for (final link in ContextualCountryCatalog.forHost(
              widget.countryId,
            )) {
              final contextualCountry = ref
                  .watch(countryProvider(link.countryIso2))
                  .value;
              if (contextualCountry != null) {
                contextualCountries.add(
                  _ContextualCountryMarker(
                    link: link,
                    country: contextualCountry,
                  ),
                );
              }
            }
            final selectedNode = _selectedNode;
            final selectedPlace = selectedNode == null
                ? null
                : _projectedPlaceForNode(
                    selectedNode,
                    placesById: placesById,
                    placesByGeonameId: placesByGeonameId,
                  );
            final selectedPlaceManualVisitAsync = selectedPlace == null
                ? const AsyncData<bool>(false)
                : ref.watch(
                    manualVisitActiveProvider((
                      subject: Patch5VisitSubject.place,
                      subjectId: selectedPlace.id,
                    )),
                  );
            final surfaceAsync = ref.watch(
              countryVisibleSurfaceProvider(surfaceArgs),
            );
            final surface = surfaceAsync.maybeWhen(
              data: (value) => value,
              orElse: () => null,
            );
            final surfaceNodes = surface?.visibleNodes ?? const <SurfaceNode>[];
            final boundaryAsync = ref.watch(
              countryBoundaryViewportProvider(widget.countryId),
            );
            final boundary = boundaryAsync.maybeWhen(
              data: (value) => value,
              orElse: () => null,
            );
            final initialViewport = boundary == null
                ? CountryMapViewportResolver.resolveInitialCamera(
                    nodes: surfaceNodes,
                    fallbackLat: country.lat,
                    fallbackLon: country.lon,
                    policy: surfacePolicy,
                  )
                : CountryBoundaryViewportResolver.entryPlan(bounds: boundary);
            // The territorial outline is the authoritative entry camera. Do
            // not permanently commit a provisional city/POI extent while its
            // async asset parse is still in flight; that was able to strand a
            // new country on the preceding country's camera.
            final boundaryResolved =
                boundaryAsync.hasValue || boundaryAsync.hasError;
            if (_fitPending &&
                boundaryResolved &&
                !_fitInFlight &&
                _styleReady &&
                _activeController != null) {
              final countryId = widget.countryId;
              final lease = _mapHost.runtime.lease;
              _fitInFlight = true;
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (!mounted ||
                    widget.countryId != countryId ||
                    !_fitPending ||
                    _activeController == null ||
                    !_mapHost.runtime.isCurrent(lease)) {
                  _fitInFlight = false;
                  return;
                }

                final committed = await _fitToViewportPlan(
                  initialViewport,
                  animate: _countrySceneReady,
                );
                if (!mounted ||
                    widget.countryId != countryId ||
                    !_mapHost.runtime.isCurrent(lease)) {
                  _fitInFlight = false;
                  return;
                }

                setState(() {
                  _fitInFlight = false;
                  if (committed) {
                    _fitPending = false;
                    _countryCameraCommitted = true;
                  }
                });
                if (committed) {
                  _scheduleCameraPersist();
                  _scheduleCountryReadinessProbe();
                }
              });
            }
            return _buildMapScaffold(
              context: context,
              country: country,
              selectedNodeVisited:
                  selectedPlace?.status == 'visited' ||
                  (selectedPlaceManualVisitAsync.value ?? false),
              selectedNodeManualVisitReady:
                  selectedPlace == null ||
                  selectedPlaceManualVisitAsync.hasValue,
              localizedContent: localizedContent,
              locale: locale,
              policy: surfacePolicy,
              nodes: surfaceNodes,
              contextualCountries: contextualCountries,
              placesById: placesById,
              placesByGeonameId: placesByGeonameId,
              loadingNodes: surfaceAsync.isLoading || placesAsync.isLoading,
              surfaceError: surfaceAsync.hasError || placesAsync.hasError,
              entryViewport: initialViewport,
            );
          },
          loading: () => AppStateView(
            kind: AppStateKind.loading,
            title: l10n.countryLoadingPlacesTitle,
            message: l10n.countryLoadingDestinationsSubtitle,
          ),
          error: (_, _) => AppStateView(
            kind: AppStateKind.error,
            title: l10n.commonSomethingWentWrong,
            message: l10n.commonTryAgainLater,
            primaryActionLabel: l10n.commonRetry,
            onPrimaryAction: () =>
                ref.invalidate(countryProvider(widget.countryId)),
          ),
        ),
      ),
    );
  }

  Widget _buildMapScaffold({
    required BuildContext context,
    required Country country,
    required bool selectedNodeVisited,
    required bool selectedNodeManualVisitReady,
    required LocalizedContentService localizedContent,
    required Locale locale,
    required CountrySurfacePolicy policy,
    required List<SurfaceNode> nodes,
    required List<_ContextualCountryMarker> contextualCountries,
    required Map<String, TravelDestination> placesById,
    required Map<String, TravelDestination> placesByGeonameId,
    required bool loadingNodes,
    required bool surfaceError,
    required CountryMapViewportPlan entryViewport,
  }) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final mediaQuery = MediaQuery.of(context);
        final viewportWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : mediaQuery.size.width;
        final viewportHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : mediaQuery.size.height;
        // Match the existing Android gap unless the system gesture area needs
        // more room. All bottom controls and cards share this one anchor.
        final bottomChromeInset = math.max(
          24.0,
          mediaQuery.viewPadding.bottom + 8,
        );
        final entryCenter = mgl.LatLng(
          (entryViewport.bounds.minLat + entryViewport.bounds.maxLat) / 2,
          (entryViewport.bounds.minLon + entryViewport.bounds.maxLon) / 2,
        );
        final center = _currentCenter ?? entryCenter;
        final initialZoom = _currentCenter == null
            ? entryViewport.maxZoom
            : _currentZoom;
        final disclosure = CountryMapDisclosureEngine.resolve(
          nodes: nodes,
          zoom: _currentZoom,
          disclosureBand: _currentDisclosureBand,
          policy: policy,
          selectedNodeId: _selectedNode?.id,
          cameraCenter: CountryMapDisclosureCenter(
            lat: center.latitude,
            lon: center.longitude,
          ),
          viewport: CountryMapDisclosureViewport(
            center: CountryMapDisclosureCenter(
              lat: center.latitude,
              lon: center.longitude,
            ),
            width: viewportWidth,
            height: viewportHeight,
            safeTop: mediaQuery.padding.top + 94,
            safeRight: 12,
            safeBottom: 150,
            safeLeft: 12,
          ),
        );
        final countryTitle = localizedContent.countryDisplayName(
          country,
          locale,
        );
        _ContextualCountryMarker? selectedContextualCountry;
        for (final candidate in contextualCountries) {
          if (candidate.country.id == _selectedContextualCountryId) {
            selectedContextualCountry = candidate;
            break;
          }
        }
        _scheduleNativeAnnotations(
          disclosure: disclosure,
          contextualCountries: contextualCountries,
          placesById: placesById,
          placesByGeonameId: placesByGeonameId,
        );

        return AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            _mapHost,
            CityMapOverlayController.instance,
          ]),
          builder: (context, _) {
            final cityOverlay = CityMapOverlayController.instance.value;
            if (_mapHost.state.scene == PersistentMapHostScene.city) {
              return Stack(
                children: [
                  _buildPersistentMapCanvas(
                    center: center,
                    initialZoom: initialZoom,
                    locale: locale,
                    semanticsValue: _countryMapDisclosureSummary(
                      l10n,
                      disclosure,
                    ),
                  ),
                  if (cityOverlay != null &&
                      cityOverlay.hostCountryId == widget.countryId)
                    TravelPlaceMapScreen(
                      key: ValueKey(
                        'in-place-city-map:${cityOverlay.placeId}:'
                        '${cityOverlay.handoff.sceneCommit.transactionId}',
                      ),
                      countryId: cityOverlay.countryId,
                      placeId: cityOverlay.placeId,
                      handoff: cityOverlay.handoff,
                      onExit: () => CityMapOverlayController.instance.dismiss(
                        cityOverlay,
                      ),
                    ),
                ],
              );
            }
            return Stack(
              children: [
                _buildPersistentMapCanvas(
                  center: center,
                  initialZoom: initialZoom,
                  locale: locale,
                  semanticsValue: loadingNodes
                      ? l10n.commonLoading
                      : _countryMapDisclosureSummary(l10n, disclosure),
                ),
                if (_countryInteractive) ...[
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Row(
                        children: [
                          _TopBarButton(
                            icon: Icons.public,
                            tooltip: l10n.a11yMapView,
                            onTap: _leaveCountryMap,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _TitlePill(
                              title: countryTitle,
                              countryCode: country.id,
                              count: nodes.length,
                              visited: country.status == 'visited',
                            ),
                          ),
                          const SizedBox(width: 12),
                          _TopBarButton(
                            icon: Icons.list_rounded,
                            tooltip: l10n.a11yBrowseList,
                            onTap: () {
                              if (widget.openedFromList) {
                                context.pop();
                                return;
                              }
                              context.push(
                                '/country/${widget.countryId}?from=map',
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (policy.showSurfaceToggle)
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 68,
                      left: 12,
                      child: Material(
                        color: Colors.transparent,
                        child: _buildSurfaceTypeToggle(policy),
                      ),
                    ),
                  if (surfaceError)
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 116,
                      left: 16,
                      right: 16,
                      child: _MapStatusBanner(
                        icon: Icons.error_outline_rounded,
                        label: l10n.commonTryAgainLater,
                        color: AppColorTokens.of(context).error,
                      ),
                    )
                  else if (loadingNodes)
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 116,
                      left: 16,
                      right: 16,
                      child: _MapStatusBanner(
                        icon: Icons.travel_explore_rounded,
                        label: l10n.commonLoading,
                        color: AppColorTokens.of(context).visited,
                        loading: true,
                      ),
                    ),
                  if (_selectedNode != null && !_isClosingSelectedNode)
                    Positioned(
                      left: 16,
                      right: 88,
                      bottom: bottomChromeInset,
                      child: MotionFadeSwitcher(
                        child: _SelectedNodeCard(
                          key: ValueKey(_selectedNode!.id),
                          node: _selectedNode!,
                          place: _projectedPlaceForNode(
                            _selectedNode!,
                            placesById: placesById,
                            placesByGeonameId: placesByGeonameId,
                          ),
                          busy: _busyNodeIds.contains(_selectedNode!.id),
                          onClose: () =>
                              unawaited(_dismissSelectedNodeAnimated()),
                          onOpen: _openSelectedNode,
                          onInfo: () async {
                            final selected = _selectedNode;
                            if (selected == null) return;
                            final projected = _projectedPlaceForNode(
                              selected,
                              placesById: placesById,
                              placesByGeonameId: placesByGeonameId,
                            );
                            final placeId = projected?.id ?? selected.id;
                            final explore = await context.push<bool>(
                              '/country/${widget.countryId}/destination/${Uri.encodeComponent(placeId)}/info',
                            );
                            if (explore == true && mounted) {
                              await _openSelectedNode();
                            }
                          },
                          onAddMemory: _addMemoryToSelectedNode,
                        ),
                      ),
                    ),
                  if (selectedContextualCountry case final contextualCountry?)
                    Positioned(
                      left: 16,
                      right: 88,
                      bottom: bottomChromeInset,
                      child: MotionFadeSwitcher(
                        child: _ContextualCountryCard(
                          key: ValueKey(
                            'context-country-card:${contextualCountry.country.id}',
                          ),
                          marker: contextualCountry,
                          busy: _busyContextualCountryIds.contains(
                            contextualCountry.country.id,
                          ),
                          onClose: () => setState(
                            () => _selectedContextualCountryId = null,
                          ),
                          onOpen: () =>
                              _openContextualCountry(contextualCountry),
                          onInfo: () => context.push(
                            '/country/${contextualCountry.country.id}/info',
                          ),
                          onAddMemory: () => QuickMemorySheet.show(
                            context,
                            countryId: contextualCountry.country.id,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: bottomChromeInset,
                    right: 16,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_selectedNode != null &&
                            !_isClosingSelectedNode) ...[
                          CountryMapChromeButton(
                            icon: selectedNodeVisited
                                ? Icons.check_circle_rounded
                                : Icons.check_circle_outline_rounded,
                            tooltip: selectedNodeVisited
                                ? l10n.countryMapUnmarked
                                : l10n.globeMarkVisited,
                            color: selectedNodeVisited
                                ? colors.visited
                                : colors.iconMuted,
                            onTap:
                                _countryStatusBusy ||
                                    !selectedNodeManualVisitReady
                                ? null
                                : _toggleSelectedNodeVisited,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        CountryMapChromeButton(
                          icon: Icons.edit_note_rounded,
                          tooltip: l10n.poiAddMemory,
                          color: colors.planned,
                          onTap: () => QuickMemorySheet.show(
                            context,
                            countryId: widget.countryId,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildPersistentMapCanvas({
    required mgl.LatLng center,
    required double initialZoom,
    required Locale locale,
    String? semanticsValue,
  }) {
    final cityScene = _mapHost.state.scene == PersistentMapHostScene.city;
    // `scene == city` means a handoff has been reserved; it does not yet mean
    // that a City frame is visually ready.  Keep country geometry, gesture
    // policy and building layers stable until City commits its first frame.
    final cityVisualsCommitted =
        cityScene && !_mapHost.state.transitionInFlight;
    final mapGesturesEnabled = !_mapHost.state.transitionInFlight;
    final l10n = context.l10n;
    // The shared Country/City canvas intentionally stays light in dark app
    // mode too, including while the persistent host hands off to City.
    const mapTheme = MapTheme.light;
    final mapCountryId = widget.countryId;
    bool isCurrentCountry() => mounted && widget.countryId == mapCountryId;
    final map = AppMapWidget(
      // GoRouter can reuse this State when only the `:id` path parameter
      // changes (for example FR -> AD). Force MapLibre to create a platform
      // view whose lifecycle callbacks belong to the new Country owner.
      key: ValueKey<String>('persistent-country-city-map:${widget.countryId}'),
      initialCenter: center,
      initialZoom: initialZoom,
      initialPitch: cityVisualsCommitted && _mapHost.state.cityThreeDimensional
          ? PersistentMapHost.cityEntryPitch
          : 0,
      initialBearing: 0,
      minZoom: cityVisualsCommitted
          ? PersistentMapHost.cityMinimumZoom
          : _scenePolicy.minZoom,
      maxZoom: cityVisualsCommitted
          ? PersistentMapHost.cityMaximumZoom
          : _scenePolicy.maxZoom,
      theme: mapTheme,
      enable3DBuildings:
          cityVisualsCommitted && _mapHost.state.cityThreeDimensional,
      // Provider POI text/icons disappear as soon as City reserves the shared
      // canvas, before source preparation or the visual scene commit.
      basePoiLabelMode: cityScene
          ? AppMapBasePoiLabelMode.hidden
          : AppMapBasePoiLabelMode.collisionCompanion,
      // The Country source owns city names. Keeping provider settlement names
      // here creates the Madrid/Ankara double-labels seen behind the card.
      suppressBaseSettlementLabels: true,
      basePoiLabelLocale: locale.languageCode,
      mapLanguage: locale.languageCode,
      rotateGesturesEnabled: cityVisualsCommitted,
      scrollGesturesEnabled: mapGesturesEnabled,
      zoomGesturesEnabled: mapGesturesEnabled,
      tiltGesturesEnabled: cityVisualsCommitted,
      featureTapsTriggersMapClick: true,
      onMapCreated: (controller) {
        if (isCurrentCountry()) _handleMapCreated(controller);
      },
      onStyleLoaded: () {
        if (isCurrentCountry()) _handleStyleLoaded();
      },
      onRuntimeStateChanged: (state) {
        if (isCurrentCountry() && state.phase == MapRuntimePhase.styleLoading) {
          _mapHost.markStyleLoading();
        }
      },
      onCameraMove: (position) {
        if (isCurrentCountry()) _handleCameraMove(position);
      },
      onGestureStarted: () {
        if (isCurrentCountry() && mapGesturesEnabled) {
          _mapHost.cameraArbiter.cancelForGesture();
        }
      },
      onCameraIdle: () {
        if (isCurrentCountry()) _handleCameraIdle();
      },
      onMapIdle: () {
        if (isCurrentCountry()) _handleMapIdle();
      },
      onMapClickDetailed: (details) {
        if (isCurrentCountry() && mapGesturesEnabled) {
          unawaited(_handleMapClick(details));
        }
      },
      onMapLongClickDetailed: (details) {
        if (isCurrentCountry() && mapGesturesEnabled) {
          _mapHost.dispatchLongClick(details);
        }
      },
    );
    return Semantics(
      container: true,
      label: l10n.a11yMapView,
      value: semanticsValue,
      hint: l10n.a11yMapViewHint,
      child: AbsorbPointer(
        absorbing: !mapGesturesEnabled,
        child: MediaQuery.of(context).accessibleNavigation
            ? ExcludeSemantics(child: map)
            : map,
      ),
    );
  }
}

String _countryMapDisclosureSummary(
  AppLocalizations l10n,
  CountryMapDisclosureResult disclosure,
) {
  final total = disclosure.totalNodeCount;
  return l10n.countryMapDestinationsVisible(disclosure.shownMarkerCount, total);
}

class _TopBarButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const _TopBarButton({required this.icon, required this.onTap, this.tooltip});

  @override
  Widget build(BuildContext context) {
    return CountryMapChromeButton(
      icon: icon,
      tooltip: tooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
      onTap: onTap,
    );
  }
}

class _TitlePill extends StatelessWidget {
  final String title;
  final String? countryCode;
  final int count;
  final bool visited;

  const _TitlePill({
    required this.title,
    this.countryCode,
    required this.count,
    required this.visited,
  });

  @override
  Widget build(BuildContext context) {
    return CountryMapTitleCard(
      title: title,
      countryCode: countryCode,
      countLabel: '$count',
      visited: visited,
    );
  }
}

class _MapStatusBanner extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool loading;

  const _MapStatusBanner({
    required this.icon,
    required this.label,
    required this.color,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return CountryMapStatusBanner(
      icon: icon,
      label: label,
      color: color,
      loading: loading,
    );
  }
}

class _SelectedNodeCard extends StatelessWidget {
  final SurfaceNode node;
  final TravelDestination? place;
  final bool busy;
  final VoidCallback onClose;
  final VoidCallback onOpen;
  final VoidCallback onInfo;
  final VoidCallback onAddMemory;

  const _SelectedNodeCard({
    super.key,
    required this.node,
    required this.place,
    required this.busy,
    required this.onClose,
    required this.onOpen,
    required this.onInfo,
    required this.onAddMemory,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStatus = place?.status ?? 'default';
    final colors = AppColorTokens.of(context);
    final statusColor = switch (effectiveStatus) {
      'visited' => colors.visited,
      'planned' => colors.planned,
      'wishlist' => colors.wishlist,
      _ => colors.textMuted,
    };

    final admin1Name = node.admin1Name?.trim();
    final isDuplicateName =
        admin1Name != null &&
        admin1Name.toLowerCase() == node.label.trim().toLowerCase();

    return CountryMapSelectedCard(
      title: node.label,
      subtitle: isDuplicateName ? null : admin1Name,
      openLabel: context.l10n.commonOpen,
      infoLabel: context.l10n.geographicInfoCta,
      addMemoryLabel: context.l10n.poiAddMemory,
      statusColor: statusColor,
      busy: busy,
      onClose: onClose,
      onOpen: onOpen,
      onInfo: onInfo,
      onAddMemory: onAddMemory,
    );
  }
}

class _ContextualCountryCard extends StatelessWidget {
  final _ContextualCountryMarker marker;
  final bool busy;
  final VoidCallback onClose;
  final VoidCallback onOpen;
  final VoidCallback onInfo;
  final VoidCallback onAddMemory;

  const _ContextualCountryCard({
    super.key,
    required this.marker,
    required this.busy,
    required this.onClose,
    required this.onOpen,
    required this.onInfo,
    required this.onAddMemory,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final country = marker.country;
    final statusColor = switch (country.status) {
      'visited' => colors.visited,
      'planned' => colors.planned,
      'wishlist' => colors.wishlist,
      _ => colors.textMuted,
    };
    final flag = CountryFlag.emoji(country.id);

    return CountryMapSelectedCard(
      title: [?flag, country.name].join(' '),
      subtitle: context.l10n.geographicInfoCountryLabel,
      icon: Icons.public_rounded,
      openLabel: context.l10n.commonOpen,
      infoLabel: context.l10n.geographicInfoCta,
      addMemoryLabel: context.l10n.poiAddMemory,
      statusColor: statusColor,
      busy: busy,
      onClose: onClose,
      onOpen: onOpen,
      onInfo: onInfo,
      onAddMemory: onAddMemory,
    );
  }
}

class _ContextualCountryMarker {
  final ContextualCountryLink link;
  final Country country;

  const _ContextualCountryMarker({required this.link, required this.country});
}
