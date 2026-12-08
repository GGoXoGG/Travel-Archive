enum MapRuntimePhase {
  detached,
  initializing,
  controllerReady,
  styleLoading,
  styleReady,
  sceneLoading,
  ready,
  offlineWithData,
  offlineWithoutData,
  retrying,
  suspended,
  inactive,
  failed,
  disposed,
}

class MapRuntimeState {
  final MapRuntimePhase phase;
  final int generation;
  final String? failureCode;

  const MapRuntimeState({
    required this.phase,
    required this.generation,
    this.failureCode,
  });

  const MapRuntimeState.initial()
    : phase = MapRuntimePhase.detached,
      generation = 0,
      failureCode = null;

  bool get acceptsControllerCalls =>
      phase != MapRuntimePhase.detached &&
      phase != MapRuntimePhase.initializing &&
      phase != MapRuntimePhase.disposed;

  bool get acceptsStyleCalls =>
      phase == MapRuntimePhase.styleReady ||
      phase == MapRuntimePhase.sceneLoading ||
      phase == MapRuntimePhase.ready ||
      phase == MapRuntimePhase.offlineWithData ||
      phase == MapRuntimePhase.retrying;

  bool get hasUsableMap =>
      phase == MapRuntimePhase.controllerReady ||
      phase == MapRuntimePhase.styleLoading ||
      acceptsStyleCalls;

  bool get canRetry =>
      phase == MapRuntimePhase.offlineWithData ||
      phase == MapRuntimePhase.offlineWithoutData ||
      phase == MapRuntimePhase.failed;

  MapRuntimeState transition(MapRuntimePhase next, {String? failureCode}) {
    if (phase == MapRuntimePhase.disposed) return this;
    final nextGeneration = next == MapRuntimePhase.styleLoading
        ? generation + 1
        : generation;
    return MapRuntimeState(
      phase: next,
      generation: nextGeneration,
      failureCode: failureCode,
    );
  }
}

/// Shared, platform-independent state owner for a mounted map surface.
///
/// Map screens still own their route and domain data, but each platform view
/// follows the same lifecycle vocabulary. In particular, retry is idempotent:
/// repeated taps while an earlier retry is in flight cannot manufacture a
/// second style load or a duplicate source/layer installation.
class MapRuntimeCoordinator {
  MapRuntimeState _state = const MapRuntimeState.initial();
  MapRuntimePhase? _suspendedFrom;
  bool _retryInFlight = false;

  MapRuntimeState get state => _state;
  bool get retryInFlight => _retryInFlight;

  MapRuntimeState beginInitialization() =>
      _transition(MapRuntimePhase.initializing);

  MapRuntimeState controllerReady() =>
      _transition(MapRuntimePhase.controllerReady);

  MapRuntimeState beginStyleLoad() => _transition(MapRuntimePhase.styleLoading);

  MapRuntimeState styleReady() => _transition(MapRuntimePhase.styleReady);

  MapRuntimeState beginSceneLoad() => _transition(MapRuntimePhase.sceneLoading);

  MapRuntimeState sceneReady() {
    _retryInFlight = false;
    return _transition(MapRuntimePhase.ready);
  }

  MapRuntimeState offline({required bool hasUsableData}) {
    _retryInFlight = false;
    return _transition(
      hasUsableData
          ? MapRuntimePhase.offlineWithData
          : MapRuntimePhase.offlineWithoutData,
    );
  }

  MapRuntimeState fail(String code) {
    _retryInFlight = false;
    return _transition(MapRuntimePhase.failed, failureCode: code);
  }

  /// Returns false when the current state is not retryable or another retry
  /// owns the surface already.
  bool beginRetry() {
    if (_retryInFlight ||
        !_state.canRetry ||
        _state.phase == MapRuntimePhase.disposed) {
      return false;
    }
    _retryInFlight = true;
    _transition(MapRuntimePhase.retrying);
    return true;
  }

  void suspend() {
    if (_state.phase == MapRuntimePhase.disposed ||
        _state.phase == MapRuntimePhase.suspended) {
      return;
    }
    _suspendedFrom = _state.phase;
    _transition(MapRuntimePhase.suspended);
  }

  MapRuntimeState resume() {
    if (_state.phase != MapRuntimePhase.suspended) return _state;
    final restored = _suspendedFrom ?? MapRuntimePhase.styleReady;
    _suspendedFrom = null;
    return _transition(restored);
  }

  MapRuntimeState markInactive() => _transition(MapRuntimePhase.inactive);

  MapRuntimeState dispose() {
    _retryInFlight = false;
    _suspendedFrom = null;
    return _transition(MapRuntimePhase.disposed);
  }

  MapRuntimeState _transition(MapRuntimePhase next, {String? failureCode}) {
    _state = _state.transition(next, failureCode: failureCode);
    return _state;
  }
}
