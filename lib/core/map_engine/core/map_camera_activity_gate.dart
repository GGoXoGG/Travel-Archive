import 'dart:async';

class MapCameraActivityGate {
  final Duration idleTrailingDelay;
  final DateTime Function() _now;

  bool _isCameraMoving = false;
  bool _pendingExpensiveUpdate = false;
  bool _idleFlushNeeded = false;
  bool _disposed = false;
  int _cameraMoveBurstCount = 0;
  DateTime? _lastMoveAt;
  Timer? _idleTimer;

  MapCameraActivityGate({
    this.idleTrailingDelay = const Duration(milliseconds: 120),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  bool get isCameraMoving => _isCameraMoving;
  int get cameraMoveBurstCount => _cameraMoveBurstCount;
  DateTime? get lastMoveAt => _lastMoveAt;

  void onCameraMoveStarted() {
    if (_disposed) return;
    _idleTimer?.cancel();
    _isCameraMoving = true;
    _cameraMoveBurstCount++;
    _lastMoveAt = _now();
  }

  void onCameraMove() {
    if (_disposed) return;
    _idleTimer?.cancel();
    final now = _now();
    if (!_isCameraMoving ||
        _lastMoveAt == null ||
        now.difference(_lastMoveAt!) > const Duration(milliseconds: 250)) {
      _cameraMoveBurstCount++;
    }
    _isCameraMoving = true;
    _lastMoveAt = now;
  }

  void onCameraIdle({void Function()? onTrailingIdle}) {
    if (_disposed) return;
    _isCameraMoving = false;
    _idleTimer?.cancel();
    _idleTimer = Timer(idleTrailingDelay, () {
      if (_disposed || _isCameraMoving) return;
      if (_pendingExpensiveUpdate) {
        _idleFlushNeeded = true;
        _pendingExpensiveUpdate = false;
      }
      onTrailingIdle?.call();
    });
  }

  bool shouldDeferExpensiveUpdate() {
    if (_disposed) return false;
    if (!_isCameraMoving) return false;
    _pendingExpensiveUpdate = true;
    return true;
  }

  bool consumeIdleFlushNeeded() {
    if (_disposed || !_idleFlushNeeded) return false;
    _idleFlushNeeded = false;
    return true;
  }

  void clearPendingUpdate() {
    _idleTimer?.cancel();
    _pendingExpensiveUpdate = false;
    _idleFlushNeeded = false;
  }

  void dispose() {
    _idleTimer?.cancel();
    _disposed = true;
    _isCameraMoving = false;
    _pendingExpensiveUpdate = false;
    _idleFlushNeeded = false;
  }
}
