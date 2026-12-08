import 'dart:async';

abstract final class MapRendererVisibilityPolicy {
  static bool shouldPause({
    required bool appForeground,
    required bool surfaceVisible,
  }) => !appForeground || !surfaceVisible;
}

/// Serializes renderer pause/resume truth independently from semantic scene
/// and style generations.
///
/// A request that has not crossed the native boundary is coalesced away. If a
/// transition is already in flight, its actual result is recorded before the
/// newest desired state is applied, so a late pause can never win over resume
/// (or vice versa).
class MapRendererVisibilityCoordinator {
  Future<void> _tail = Future<void>.value();
  int _requestGeneration = 0;
  bool _appliedPaused = false;
  bool _disposed = false;

  bool get appliedPaused => _appliedPaused;
  bool get isDisposed => _disposed;

  Future<void> reconcile({
    required bool shouldPause,
    required Future<bool> Function(bool shouldPause) apply,
  }) {
    if (_disposed) return Future<void>.value();
    final requestGeneration = ++_requestGeneration;
    final scheduled = _tail.then<void>((_) async {
      if (_disposed || requestGeneration != _requestGeneration) return;
      if (shouldPause == _appliedPaused) return;
      final applied = await apply(shouldPause);
      // The lane is serialized, so a completed platform call describes the
      // actual renderer even when a newer desired request arrived meanwhile.
      if (applied) _appliedPaused = shouldPause;
    });
    _tail = scheduled.then<void>((_) {}, onError: (_, _) {});
    return scheduled;
  }

  void dispose() {
    _disposed = true;
    _requestGeneration++;
  }
}
