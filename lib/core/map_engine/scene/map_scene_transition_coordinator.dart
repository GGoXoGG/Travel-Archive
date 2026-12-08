import 'dart:async';

import 'package:flutter/foundation.dart';

/// Visual readiness of a MapLibre scene.
///
/// `styleReady` deliberately is not terminal. MapLibre can report a loaded
/// style while the requested tiles, camera transition and symbol fades are
/// still in flight. A scene becomes interactive after its required source,
/// camera and annotation commit have produced the next Flutter frame. MapLibre
/// `onMapIdle` is tracked separately because tile/network idleness is useful
/// observability but must never gate user interaction.
enum MapSceneReadinessPhase {
  dormant,
  containerMounted,
  controllerAttached,
  styleReady,
  requiredSourcesReady,
  cameraTargetKnown,
  cameraSettled,
  annotationsCommitted,
  firstStableFrame,
  interactive,
  cancelled,
  failed,
}

@immutable
class MapSceneReadinessState {
  final int ticketId;
  final int generation;
  final MapSceneReadinessPhase phase;
  final Object? failure;

  const MapSceneReadinessState({
    required this.ticketId,
    required this.generation,
    required this.phase,
    this.failure,
  });

  const MapSceneReadinessState.dormant()
    : ticketId = 0,
      generation = 0,
      phase = MapSceneReadinessPhase.dormant,
      failure = null;

  bool get isTerminal =>
      phase == MapSceneReadinessPhase.interactive ||
      phase == MapSceneReadinessPhase.cancelled ||
      phase == MapSceneReadinessPhase.failed;

  bool get isInteractive => phase == MapSceneReadinessPhase.interactive;
}

/// A cancellable generation-bound handle for one scene transition.
///
/// The handle is carried through Country -> City navigation. It means a late
/// callback from an old controller/style cannot make a newer scene visible.
class MapSceneTransitionTicket {
  final MapSceneTransitionCoordinator _owner;
  final int id;
  final int generation;
  final Completer<void> _cameraSettled = Completer<void>();
  final Completer<void> _firstStableFrame = Completer<void>();
  final Completer<void> _mapIdle = Completer<void>();
  final Completer<void> _interactive = Completer<void>();

  MapSceneTransitionTicket._({
    required MapSceneTransitionCoordinator owner,
    required this.id,
    required this.generation,
  }) : _owner = owner {
    // A transition can be cancelled before a consumer starts awaiting it
    // (for example while Country materializes a place). Keep that normal
    // lifecycle path from becoming an unhandled asynchronous exception while
    // preserving the original futures' error for actual awaiters.
    unawaited(_cameraSettled.future.catchError((_) {}));
    unawaited(_firstStableFrame.future.catchError((_) {}));
    unawaited(_mapIdle.future.catchError((_) {}));
    unawaited(_interactive.future.catchError((_) {}));
  }

  MapSceneReadinessState get state => _owner.state;
  bool get isCurrent => _owner._isCurrent(this);
  Future<void> get cameraSettled => _cameraSettled.future;
  Future<void> get firstStableFrame => _firstStableFrame.future;
  Future<void> get mapIdle => _mapIdle.future;
  Future<void> get interactive => _interactive.future;

  bool markContainerMounted() =>
      _owner._advance(this, MapSceneReadinessPhase.containerMounted);

  bool markControllerAttached() =>
      _owner._advance(this, MapSceneReadinessPhase.controllerAttached);

  bool markStyleReady() =>
      _owner._advance(this, MapSceneReadinessPhase.styleReady);

  bool markRequiredSourcesReady() =>
      _owner._advance(this, MapSceneReadinessPhase.requiredSourcesReady);

  bool markCameraTargetKnown() =>
      _owner._advance(this, MapSceneReadinessPhase.cameraTargetKnown);

  bool markCameraSettled() {
    final advanced = _owner._advance(
      this,
      MapSceneReadinessPhase.cameraSettled,
    );
    if (advanced && !_cameraSettled.isCompleted) _cameraSettled.complete();
    return advanced;
  }

  bool markAnnotationsCommitted() =>
      _owner._advance(this, MapSceneReadinessPhase.annotationsCommitted);

  /// Marks the first app-owned frame after source/camera/annotation commit.
  /// This deliberately does not mean MapLibre network/tile idle.
  bool markFirstVisualFrame() {
    final advanced = _owner._advance(
      this,
      MapSceneReadinessPhase.firstStableFrame,
    );
    if (advanced && !_firstStableFrame.isCompleted) {
      _firstStableFrame.complete();
    }
    return advanced;
  }

  /// Records MapLibre's stronger idle signal for observability. New runtime
  /// scene users pass [promoteFirstStableFrame] as false; the default remains
  /// only for compatibility with older callers/tests while they migrate.
  bool markMapIdle({bool promoteFirstStableFrame = true}) {
    if (!_owner._isLatest(this)) return false;
    if (!_mapIdle.isCompleted) _mapIdle.complete();
    if (promoteFirstStableFrame &&
        state.phase == MapSceneReadinessPhase.annotationsCommitted) {
      return markFirstVisualFrame();
    }
    return true;
  }

  bool markInteractive() {
    final advanced = _owner._advance(this, MapSceneReadinessPhase.interactive);
    if (advanced && !_interactive.isCompleted) _interactive.complete();
    return advanced;
  }

  void cancel() => _owner.cancel(this);

  void fail(Object error, [StackTrace? stackTrace]) =>
      _owner.fail(this, error, stackTrace);

  void _completeError(Object error, StackTrace? stackTrace) {
    if (!_cameraSettled.isCompleted) {
      _cameraSettled.completeError(error, stackTrace);
    }
    if (!_firstStableFrame.isCompleted) {
      _firstStableFrame.completeError(error, stackTrace);
    }
    if (!_mapIdle.isCompleted) {
      _mapIdle.completeError(error, stackTrace);
    }
    if (!_interactive.isCompleted) {
      _interactive.completeError(error, stackTrace);
    }
  }
}

/// Enforces the single visual-readiness contract for Country, City and Nearby.
class MapSceneTransitionCoordinator extends ChangeNotifier {
  MapSceneReadinessState _state = const MapSceneReadinessState.dormant();
  MapSceneTransitionTicket? _current;
  int _nextTicketId = 0;

  MapSceneReadinessState get state => _state;
  MapSceneTransitionTicket? get currentTicket => _current;

  MapSceneTransitionTicket begin({required int generation}) {
    final previous = _current;
    if (previous != null && !previous.state.isTerminal) {
      cancel(previous);
    }
    final ticket = MapSceneTransitionTicket._(
      owner: this,
      id: ++_nextTicketId,
      generation: generation,
    );
    _current = ticket;
    _state = MapSceneReadinessState(
      ticketId: ticket.id,
      generation: generation,
      phase: MapSceneReadinessPhase.dormant,
    );
    notifyListeners();
    return ticket;
  }

  bool _isLatest(MapSceneTransitionTicket ticket) =>
      identical(_current, ticket) &&
      _state.ticketId == ticket.id &&
      _state.generation == ticket.generation;

  bool _isCurrent(MapSceneTransitionTicket ticket) =>
      _isLatest(ticket) && !_state.isTerminal;

  bool _advance(MapSceneTransitionTicket ticket, MapSceneReadinessPhase next) {
    if (!_isCurrent(ticket)) return false;
    final expectedIndex = _state.phase.index + 1;
    if (next.index != expectedIndex) return false;
    _state = MapSceneReadinessState(
      ticketId: ticket.id,
      generation: ticket.generation,
      phase: next,
    );
    notifyListeners();
    return true;
  }

  void cancel(MapSceneTransitionTicket ticket) {
    if (!identical(_current, ticket) || _state.isTerminal) return;
    final error = StateError(
      'Map scene transition ${ticket.id} was cancelled.',
    );
    _state = MapSceneReadinessState(
      ticketId: ticket.id,
      generation: ticket.generation,
      phase: MapSceneReadinessPhase.cancelled,
      failure: error,
    );
    ticket._completeError(error, null);
    notifyListeners();
  }

  void fail(
    MapSceneTransitionTicket ticket,
    Object error, [
    StackTrace? stackTrace,
  ]) {
    if (!identical(_current, ticket) || _state.isTerminal) return;
    _state = MapSceneReadinessState(
      ticketId: ticket.id,
      generation: ticket.generation,
      phase: MapSceneReadinessPhase.failed,
      failure: error,
    );
    ticket._completeError(error, stackTrace);
    notifyListeners();
  }

  @visibleForTesting
  void resetForTest() {
    final ticket = _current;
    if (ticket != null && !_state.isTerminal) cancel(ticket);
    _current = null;
    _state = const MapSceneReadinessState.dormant();
    _nextTicketId = 0;
    notifyListeners();
  }
}
