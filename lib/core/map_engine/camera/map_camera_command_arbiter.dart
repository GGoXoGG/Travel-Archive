import 'map_camera_intent.dart';

enum MapCameraCommandOutcome {
  accepted,
  replaced,
  deduplicated,
  rejectedLowerPriority,
  cancelledByGesture,
  cancelledByLifecycle,
  completed,
  stale,
}

class MapCameraCommandToken {
  final int generation;
  final MapCameraCommandPlan plan;

  const MapCameraCommandToken({required this.generation, required this.plan});

  int get transactionId => generation;
  MapCameraOrigin get origin => plan.intent.origin;
}

class MapCameraCommandDecision {
  final MapCameraCommandOutcome outcome;
  final MapCameraCommandToken? token;
  final MapCameraCommandToken? replaced;

  const MapCameraCommandDecision({
    required this.outcome,
    this.token,
    this.replaced,
  });

  bool get accepted =>
      outcome == MapCameraCommandOutcome.accepted ||
      outcome == MapCameraCommandOutcome.replaced;
}

class MapCameraCommandArbiter {
  int _generation = 0;
  MapCameraCommandToken? _active;
  bool _disposed = false;

  MapCameraCommandToken? get active => _active;
  bool get isDisposed => _disposed;

  MapCameraCommandDecision submit(MapCameraCommandPlan plan) {
    if (_disposed) {
      return const MapCameraCommandDecision(
        outcome: MapCameraCommandOutcome.cancelledByLifecycle,
      );
    }

    final current = _active;
    if (current != null && current.plan.isEquivalentTo(plan)) {
      return MapCameraCommandDecision(
        outcome: MapCameraCommandOutcome.deduplicated,
        token: current,
      );
    }
    if (current != null && plan.priority.index < current.plan.priority.index) {
      return MapCameraCommandDecision(
        outcome: MapCameraCommandOutcome.rejectedLowerPriority,
        token: current,
      );
    }

    final token = MapCameraCommandToken(generation: ++_generation, plan: plan);
    _active = token;
    return MapCameraCommandDecision(
      outcome: current == null
          ? MapCameraCommandOutcome.accepted
          : MapCameraCommandOutcome.replaced,
      token: token,
      replaced: current,
    );
  }

  MapCameraCommandDecision cancelForGesture() {
    final current = _active;
    if (current == null || !current.plan.cancelsOnGesture) {
      return MapCameraCommandDecision(
        outcome: MapCameraCommandOutcome.stale,
        token: current,
      );
    }
    _active = null;
    _generation++;
    return MapCameraCommandDecision(
      outcome: MapCameraCommandOutcome.cancelledByGesture,
      replaced: current,
    );
  }

  MapCameraCommandDecision complete(MapCameraCommandToken token) {
    if (_disposed || _active?.generation != token.generation) {
      return MapCameraCommandDecision(
        outcome: MapCameraCommandOutcome.stale,
        token: _active,
      );
    }
    _active = null;
    return MapCameraCommandDecision(
      outcome: MapCameraCommandOutcome.completed,
      token: token,
    );
  }

  bool isCurrent(MapCameraCommandToken token) =>
      !_disposed && _active?.generation == token.generation;

  void cancelForLifecycle() {
    _active = null;
    _generation++;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    cancelForLifecycle();
  }
}
