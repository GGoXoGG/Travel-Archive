import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../widgets/app_map_widget.dart';
import '../../performance/performance_diagnostics.dart';
import '../camera/map_camera_command_arbiter.dart';
import '../native_annotations/native_annotation_layer_service.dart';
import '../runtime/map_runtime.dart';

/// One process-local owner for an Atlas country/city map session.
///
/// The country route keeps the platform view mounted while city routes are
/// layered above it.  This object is deliberately small: it owns native
/// identity and dispatch, while each scene still owns its domain data and UI.
/// A direct city deep link simply does not attach to this host and may create
/// its one allowed cold-start platform map.
enum PersistentMapHostScene { country, city }

class PersistentStyleReadiness {
  Object? _controllerIdentity;
  bool _ready = false;

  bool isReadyFor(Object? controllerIdentity) =>
      controllerIdentity != null &&
      identical(controllerIdentity, _controllerIdentity) &&
      _ready;

  void bind(Object controllerIdentity) {
    if (identical(controllerIdentity, _controllerIdentity)) return;
    _controllerIdentity = controllerIdentity;
    _ready = false;
  }

  void markLoading(Object controllerIdentity) {
    if (identical(controllerIdentity, _controllerIdentity)) _ready = false;
  }

  void markLoaded(Object controllerIdentity) {
    if (identical(controllerIdentity, _controllerIdentity)) _ready = true;
  }

  void release([Object? expectedIdentity]) {
    if (expectedIdentity != null &&
        !identical(expectedIdentity, _controllerIdentity)) {
      return;
    }
    _controllerIdentity = null;
    _ready = false;
  }
}

typedef PersistentMapClickHandler = void Function(AppMapClickDetails details);
typedef PersistentMapLongClickHandler =
    void Function(AppMapClickDetails details);

@immutable
class PersistentMapHostState {
  final String hostId;
  final String? countryId;
  final PersistentMapHostScene scene;
  final bool transitionInFlight;
  final bool cityThreeDimensional;
  final int ownerGeneration;
  final int styleGeneration;
  final int mapCreatedCount;
  final int styleLoadedCount;
  final bool currentStyleReady;
  final int cameraTransactionId;
  final int sceneGeneration;

  const PersistentMapHostState({
    required this.hostId,
    required this.countryId,
    required this.scene,
    required this.transitionInFlight,
    required this.cityThreeDimensional,
    required this.ownerGeneration,
    required this.styleGeneration,
    required this.mapCreatedCount,
    required this.styleLoadedCount,
    required this.currentStyleReady,
    required this.cameraTransactionId,
    required this.sceneGeneration,
  });

  const PersistentMapHostState.initial()
    : hostId = 'map-host-unbound',
      countryId = null,
      scene = PersistentMapHostScene.country,
      transitionInFlight = false,
      cityThreeDimensional = false,
      ownerGeneration = 0,
      styleGeneration = 0,
      mapCreatedCount = 0,
      styleLoadedCount = 0,
      currentStyleReady = false,
      cameraTransactionId = 0,
      sceneGeneration = 0;

  PersistentMapHostState copyWith({
    String? hostId,
    String? countryId,
    bool clearCountryId = false,
    PersistentMapHostScene? scene,
    bool? transitionInFlight,
    bool? cityThreeDimensional,
    int? ownerGeneration,
    int? styleGeneration,
    int? mapCreatedCount,
    int? styleLoadedCount,
    bool? currentStyleReady,
    int? cameraTransactionId,
    int? sceneGeneration,
  }) => PersistentMapHostState(
    hostId: hostId ?? this.hostId,
    countryId: clearCountryId ? null : countryId ?? this.countryId,
    scene: scene ?? this.scene,
    transitionInFlight: transitionInFlight ?? this.transitionInFlight,
    cityThreeDimensional: cityThreeDimensional ?? this.cityThreeDimensional,
    ownerGeneration: ownerGeneration ?? this.ownerGeneration,
    styleGeneration: styleGeneration ?? this.styleGeneration,
    mapCreatedCount: mapCreatedCount ?? this.mapCreatedCount,
    styleLoadedCount: styleLoadedCount ?? this.styleLoadedCount,
    currentStyleReady: currentStyleReady ?? this.currentStyleReady,
    cameraTransactionId: cameraTransactionId ?? this.cameraTransactionId,
    sceneGeneration: sceneGeneration ?? this.sceneGeneration,
  );
}

/// Persistent owner shared by CountryMapScreen and TravelPlaceMapScreen.
///
/// It intentionally has no BuildContext and never owns a route.  That makes
/// it impossible for a route replacement to manufacture a second camera
/// arbiter or native controller during an in-app country → city handoff.
class PersistentMapHost extends ChangeNotifier {
  PersistentMapHost._();

  static final PersistentMapHost instance = PersistentMapHost._();
  static const double cityEntryPitch = 52;
  static const double cityMinimumZoom = 6;
  static const double cityMaximumZoom = 18;

  final MapCameraCommandArbiter cameraArbiter = MapCameraCommandArbiter();
  final MapRuntime runtime = MapRuntime();
  final PersistentStyleReadiness _styleReadiness = PersistentStyleReadiness();
  PersistentMapHostState _state = const PersistentMapHostState.initial();
  mgl.MapLibreMapController? _controller;
  mgl.CameraPosition? _lastCamera;
  PersistentMapClickHandler? _cityClickHandler;
  PersistentMapLongClickHandler? _cityLongClickHandler;
  void Function(mgl.CameraPosition)? _cityCameraHandler;
  VoidCallback? _cityCameraIdleHandler;
  VoidCallback? _cityMapIdleHandler;
  Object? _cityHandlerOwner;
  NativeAnnotationLayerService? _annotationLayerService;

  PersistentMapHostState get state => _state;
  mgl.MapLibreMapController? get controller {
    final value = _controller;
    return value == null || value.isDisposed ? null : value;
  }

  mgl.CameraPosition? get lastCamera => _lastCamera;
  bool get isStyleReady =>
      controller != null &&
      _styleReadiness.isReadyFor(controller) &&
      runtime.readiness.styleReady;
  NativeAnnotationLayerService? get annotationLayerService =>
      _annotationLayerService;

  bool ownsCountry(String countryId) =>
      controller != null && _state.countryId == countryId;

  /// Establishes Country ownership before Flutter creates the next native
  /// platform view. A previous route may have left this process-local host in
  /// City mode; waiting for `onMapCreated` would then construct the new map
  /// with City pitch/zoom constraints and an obsolete camera.
  void beginCountryRoute(String countryId) {
    final normalized = countryId.trim().toUpperCase();
    if (normalized.isEmpty) return;
    if (_state.scene == PersistentMapHostScene.country &&
        _state.countryId == normalized &&
        !_state.transitionInFlight) {
      return;
    }
    final runtimeLease = runtime.beginScene();
    _clearCityHandlers();
    _lastCamera = null;
    _state = _state.copyWith(
      countryId: normalized,
      scene: PersistentMapHostScene.country,
      transitionInFlight: false,
      cityThreeDimensional: false,
      ownerGeneration: runtimeLease.ownerGeneration,
      styleGeneration: runtimeLease.styleGeneration,
      sceneGeneration: runtimeLease.sceneGeneration,
    );
    cameraArbiter.cancelForLifecycle();
    PerformanceDiagnostics.instant('map_scene', 'country_route_begin');
    notifyListeners();
  }

  /// Called only by the single AppMapWidget mounted by CountryMapScreen.
  void bindCountryController({
    required String countryId,
    required mgl.MapLibreMapController controller,
  }) {
    final previous = _controller;
    final controllerChanged =
        previous == null || !identical(previous, controller);
    _controller = controller;
    _styleReadiness.bind(controller);
    final runtimeLease = runtime.bindController(controller);
    if (controllerChanged) {
      _annotationLayerService = null;
      final nextCreated = _state.mapCreatedCount + 1;
      _state = PersistentMapHostState(
        hostId: 'map-host-${identityHashCode(controller)}',
        countryId: countryId,
        scene: PersistentMapHostScene.country,
        transitionInFlight: false,
        cityThreeDimensional: false,
        ownerGeneration: runtimeLease.ownerGeneration,
        styleGeneration: runtimeLease.styleGeneration,
        mapCreatedCount: nextCreated,
        styleLoadedCount: _state.styleLoadedCount,
        currentStyleReady: false,
        cameraTransactionId: _state.cameraTransactionId,
        sceneGeneration: runtimeLease.sceneGeneration,
      );
    } else if (_state.countryId != countryId) {
      final runtimeLease = runtime.beginScene();
      _state = _state.copyWith(
        countryId: countryId,
        scene: PersistentMapHostScene.country,
        ownerGeneration: runtimeLease.ownerGeneration,
        styleGeneration: runtimeLease.styleGeneration,
        sceneGeneration: runtimeLease.sceneGeneration,
      );
    }
    notifyListeners();
  }

  /// The annotations are part of the one map runtime, not of the route that
  /// happens to be drawing chrome.  Reusing this instance prevents a City
  /// handoff from racing the Country instance to re-add identical layers.
  void bindAnnotationLayerService({
    required mgl.MapLibreMapController controller,
    required NativeAnnotationLayerService service,
  }) {
    if (!identical(_controller, controller)) return;
    _annotationLayerService = service;
  }

  void markStyleLoaded() {
    if (controller == null) return;
    final runtimeLease = runtime.markStyleReady();
    _styleReadiness.markLoaded(controller!);
    _state = _state.copyWith(
      styleGeneration: runtimeLease.styleGeneration,
      sceneGeneration: runtimeLease.sceneGeneration,
      styleLoadedCount: _state.styleLoadedCount + 1,
      currentStyleReady: true,
    );
    notifyListeners();
  }

  void markStyleLoading() {
    if (controller == null || !_state.currentStyleReady) return;
    _styleReadiness.markLoading(controller!);
    _state = _state.copyWith(currentStyleReady: false);
    notifyListeners();
  }

  void recordCamera(mgl.CameraPosition position) {
    _lastCamera = position;
    _cityCameraHandler?.call(position);
  }

  void attachCityHandlers({
    required Object owner,
    required PersistentMapClickHandler onClick,
    required PersistentMapLongClickHandler onLongClick,
    required void Function(mgl.CameraPosition) onCameraMove,
    required VoidCallback onCameraIdle,
    required VoidCallback onMapIdle,
  }) {
    if (!identical(owner, _cityHandlerOwner)) {
      final runtimeLease = runtime.transferOwner();
      _state = _state.copyWith(
        ownerGeneration: runtimeLease.ownerGeneration,
        styleGeneration: runtimeLease.styleGeneration,
        sceneGeneration: runtimeLease.sceneGeneration,
      );
    }
    _cityHandlerOwner = owner;
    _cityClickHandler = onClick;
    _cityLongClickHandler = onLongClick;
    _cityCameraHandler = onCameraMove;
    _cityCameraIdleHandler = onCameraIdle;
    _cityMapIdleHandler = onMapIdle;
    final camera = _lastCamera;
    if (camera != null) onCameraMove(camera);
  }

  void detachCityHandlers([Object? owner]) {
    if (owner != null && !identical(owner, _cityHandlerOwner)) return;
    if (_cityHandlerOwner != null) {
      final runtimeLease = runtime.transferOwner();
      _state = _state.copyWith(
        ownerGeneration: runtimeLease.ownerGeneration,
        styleGeneration: runtimeLease.styleGeneration,
        sceneGeneration: runtimeLease.sceneGeneration,
      );
    }
    _clearCityHandlers();
  }

  void _clearCityHandlers() {
    _cityHandlerOwner = null;
    _cityClickHandler = null;
    _cityLongClickHandler = null;
    _cityCameraHandler = null;
    _cityCameraIdleHandler = null;
    _cityMapIdleHandler = null;
  }

  bool dispatchClick(AppMapClickDetails details) {
    final handler = _state.scene == PersistentMapHostScene.city
        ? _cityClickHandler
        : null;
    if (handler == null) return false;
    handler(details);
    return true;
  }

  bool dispatchLongClick(AppMapClickDetails details) {
    final handler = _state.scene == PersistentMapHostScene.city
        ? _cityLongClickHandler
        : null;
    if (handler == null) return false;
    handler(details);
    return true;
  }

  void dispatchCameraIdle() {
    if (_state.scene != PersistentMapHostScene.city) return;
    _cityCameraIdleHandler?.call();
  }

  /// MapLibre idle is retained for observability only. City interaction is
  /// gated by the runtime's graph + camera + first-useful-frame contract.
  void dispatchMapIdle() {
    if (_state.scene != PersistentMapHostScene.city) return;
    _cityMapIdleHandler?.call();
  }

  int beginCityTransaction({bool threeDimensional = true}) {
    final runtimeLease = runtime.beginScene();
    final id = _state.cameraTransactionId + 1;
    _state = _state.copyWith(
      scene: PersistentMapHostScene.city,
      transitionInFlight: true,
      cityThreeDimensional: threeDimensional,
      cameraTransactionId: id,
      sceneGeneration: runtimeLease.sceneGeneration,
    );
    PerformanceDiagnostics.instant(
      'map_scene',
      'city_transaction_begin',
      fields: <String, Object?>{'threeDimensional': threeDimensional},
    );
    notifyListeners();
    return id;
  }

  void commitCityTransaction({
    required int transactionId,
    required bool threeDimensional,
  }) {
    if (_state.cameraTransactionId != transactionId) return;
    _state = _state.copyWith(
      scene: PersistentMapHostScene.city,
      transitionInFlight: false,
      cityThreeDimensional: threeDimensional,
    );
    PerformanceDiagnostics.instant(
      'map_scene',
      'city_transaction_commit',
      fields: <String, Object?>{'threeDimensional': threeDimensional},
    );
    notifyListeners();
  }

  void cancelCityTransaction(int transactionId) {
    if (_state.cameraTransactionId != transactionId) return;
    final runtimeLease = runtime.beginScene();
    _state = _state.copyWith(
      scene: PersistentMapHostScene.country,
      transitionInFlight: false,
      cityThreeDimensional: false,
      sceneGeneration: runtimeLease.sceneGeneration,
    );
    PerformanceDiagnostics.instant('map_scene', 'city_transaction_cancel');
    detachCityHandlers();
    notifyListeners();
  }

  void returnToCountry() {
    final runtimeLease = runtime.beginScene();
    _state = _state.copyWith(
      scene: PersistentMapHostScene.country,
      transitionInFlight: false,
      cityThreeDimensional: false,
      sceneGeneration: runtimeLease.sceneGeneration,
    );
    PerformanceDiagnostics.instant('map_scene', 'return_to_country');
    detachCityHandlers();
    notifyListeners();
  }

  void updateCityDimension(bool threeDimensional) {
    if (_state.scene != PersistentMapHostScene.city) return;
    _state = _state.copyWith(cityThreeDimensional: threeDimensional);
    notifyListeners();
  }

  bool isGenerationCurrent({
    required int ownerGeneration,
    required int styleGeneration,
    required int sceneGeneration,
  }) =>
      controller != null &&
      _state.ownerGeneration == ownerGeneration &&
      _state.styleGeneration == styleGeneration &&
      _state.sceneGeneration == sceneGeneration;

  /// Releases the native surface at the map-flow boundary or under memory
  /// pressure. Route state remains reconstructable from session snapshots.
  void releaseController({mgl.MapLibreMapController? expectedController}) {
    if (expectedController != null &&
        !identical(expectedController, _controller)) {
      return;
    }
    runtime.detach(expectedController: expectedController);
    _styleReadiness.release(expectedController ?? _controller);
    _controller = null;
    _annotationLayerService = null;
    _lastCamera = null;
    _clearCityHandlers();
    _state = const PersistentMapHostState.initial().copyWith(
      ownerGeneration: runtime.ownerGeneration,
      mapCreatedCount: _state.mapCreatedCount,
      styleLoadedCount: _state.styleLoadedCount,
      currentStyleReady: false,
      cameraTransactionId: _state.cameraTransactionId,
      sceneGeneration: runtime.sceneGeneration,
    );
    cameraArbiter.cancelForLifecycle();
    notifyListeners();
  }

  /// Test-only reset. Production sessions intentionally keep the controller
  /// alive until the country route itself leaves the navigator.
  @visibleForTesting
  void resetForTest() {
    runtime.resetForTest();
    _styleReadiness.release();
    _controller = null;
    _annotationLayerService = null;
    _lastCamera = null;
    _clearCityHandlers();
    _state = const PersistentMapHostState.initial();
    cameraArbiter.cancelForLifecycle();
    notifyListeners();
  }
}

/// Completer carried through GoRouter extra. It contains no raster frame and
/// therefore cannot become a snapshot overlay. The country CTA awaits it so
/// busy state ends at the atomic city scene commit, not at route push time.
class CitySceneCommit {
  final int transactionId;
  final Stopwatch stopwatch = Stopwatch()..start();
  final Completer<void> _completer = Completer<void>();
  final PerformanceSpan _performanceSpan = PerformanceDiagnostics.begin(
    'map_scene',
    'country_to_city_commit',
  );

  CitySceneCommit({required this.transactionId});

  Future<void> get completed => _completer.future;
  bool get isCompleted => _completer.isCompleted;

  void succeed() {
    if (_completer.isCompleted) return;
    stopwatch.stop();
    _performanceSpan.finish(
      fields: const <String, Object?>{'outcome': 'completed'},
    );
    _completer.complete();
  }

  void fail(Object error, [StackTrace? stackTrace]) {
    if (_completer.isCompleted) return;
    stopwatch.stop();
    _performanceSpan.finish(error: error);
    _completer.completeError(error, stackTrace);
  }
}
