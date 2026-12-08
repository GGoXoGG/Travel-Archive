import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'location_service.dart';

enum LocationSubscriptionOwnerState {
  stopped,
  starting,
  running,
  stopping,
  error,
  disposed,
}

class LocationSubscriberIntent {
  final int distanceFilter;
  final Duration interval;
  final bool active;

  const LocationSubscriberIntent({
    this.distanceFilter = 30,
    this.interval = const Duration(seconds: 15),
    this.active = true,
  });

  LocationSubscriberIntent copyWith({
    int? distanceFilter,
    Duration? interval,
    bool? active,
  }) => LocationSubscriberIntent(
    distanceFilter: distanceFilter ?? this.distanceFilter,
    interval: interval ?? this.interval,
    active: active ?? this.active,
  );
}

class _LocationSubscriberRecord {
  final int token;
  final LocationSubscriberIntent intent;

  const _LocationSubscriberRecord({required this.token, required this.intent});
}

class LocationSubscriptionHandle {
  final String id;
  final int _token;
  final LocationSubscriptionOwner _owner;
  bool _closed = false;

  LocationSubscriptionHandle._(this.id, this._token, this._owner);

  Stream<Position> get positions => _owner.positions;

  Future<void> update(LocationSubscriberIntent intent) {
    if (_closed) return Future<void>.value();
    return _owner._update(id, _token, intent);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _owner._remove(id, _token);
  }
}

/// App-scoped authoritative owner for the foreground geolocation stream.
/// Screens express intent; they never create or cancel native subscriptions.
class LocationSubscriptionOwner {
  final LocationService _service;
  final Duration stopGracePeriod;
  final Map<String, _LocationSubscriberRecord> _subscribers =
      <String, _LocationSubscriberRecord>{};
  final StreamController<Position> _positions =
      StreamController<Position>.broadcast();
  final StreamController<LocationSubscriptionOwnerState> _states =
      StreamController<LocationSubscriptionOwnerState>.broadcast();

  StreamSubscription<Position>? _nativeSubscription;
  Future<void> _lifecycleTail = Future<void>.value();
  Timer? _stopTimer;
  LocationSubscriptionOwnerState _state =
      LocationSubscriptionOwnerState.stopped;
  LocationSubscriberIntent? _effectiveIntent;
  int _generation = 0;
  int _nextSubscriberToken = 0;
  bool _disposed = false;

  LocationSubscriptionOwner(
    this._service, {
    this.stopGracePeriod = const Duration(seconds: 2),
  });

  Stream<Position> get positions => _positions.stream;

  Stream<LocationSubscriptionOwnerState> watchStates() async* {
    yield _state;
    yield* _states.stream;
  }

  Stream<LocationSubscriptionOwnerState> get states => watchStates();
  LocationSubscriptionOwnerState get state => _state;
  int get subscriberCount => _subscribers.length;
  int get generation => _generation;

  LocationSubscriptionHandle attach(
    String id, {
    LocationSubscriberIntent intent = const LocationSubscriberIntent(),
  }) {
    if (_disposed) throw StateError('Location owner is disposed.');
    final normalized = id.trim();
    if (normalized.isEmpty) throw ArgumentError.value(id, 'id');
    final token = ++_nextSubscriberToken;
    _subscribers[normalized] = _LocationSubscriberRecord(
      token: token,
      intent: intent,
    );
    _scheduleReconcile();
    return LocationSubscriptionHandle._(normalized, token, this);
  }

  Future<void> _update(String id, int token, LocationSubscriberIntent intent) {
    final current = _subscribers[id];
    if (_disposed || current == null || current.token != token) {
      return Future<void>.value();
    }
    _subscribers[id] = _LocationSubscriberRecord(token: token, intent: intent);
    return _reconcile();
  }

  Future<void> _remove(String id, int token) {
    final current = _subscribers[id];
    if (current == null || current.token != token) {
      return Future<void>.value();
    }
    _subscribers.remove(id);
    return _reconcile();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _stopTimer?.cancel();
    _subscribers.clear();
    await _enqueue(_stopNative);
    _setState(LocationSubscriptionOwnerState.disposed);
    await _positions.close();
    await _states.close();
  }

  void _scheduleReconcile() {
    unawaited(
      _reconcile().catchError((Object error, StackTrace stackTrace) {
        if (_disposed) return;
        _setState(LocationSubscriptionOwnerState.error);
        if (!_positions.isClosed) {
          _positions.addError(error, stackTrace);
        }
      }),
    );
  }

  Future<void> _reconcile() {
    if (_disposed) return Future<void>.value();
    final next = _aggregateIntent();
    if (next == null) {
      _stopTimer?.cancel();
      _stopTimer = Timer(stopGracePeriod, () {
        _stopTimer = null;
        unawaited(
          _enqueue(_stopNative).catchError((
            Object error,
            StackTrace stackTrace,
          ) {
            if (_disposed) return;
            _setState(LocationSubscriptionOwnerState.error);
            if (!_positions.isClosed) {
              _positions.addError(error, stackTrace);
            }
          }),
        );
      });
      return _lifecycleTail;
    }

    _stopTimer?.cancel();
    _stopTimer = null;
    if (_nativeSubscription != null && _sameIntent(_effectiveIntent, next)) {
      return _lifecycleTail;
    }
    return _enqueue(() async {
      final latest = _aggregateIntent();
      if (_disposed || latest == null) {
        await _stopNative();
        return;
      }
      if (_nativeSubscription != null &&
          _sameIntent(_effectiveIntent, latest)) {
        return;
      }
      await _stopNative();
      final afterStop = _aggregateIntent();
      if (_disposed || afterStop == null) return;
      await _startNative(afterStop);
    });
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _lifecycleTail.then((_) => action());
    _lifecycleTail = next.then<void>((_) {}, onError: (_, _) {});
    return next;
  }

  Future<void> _startNative(LocationSubscriberIntent intent) async {
    _setState(LocationSubscriptionOwnerState.starting);
    final generation = ++_generation;
    _effectiveIntent = intent;
    var streamFailed = false;
    var streamTerminated = false;
    try {
      late final StreamSubscription<Position> subscription;
      subscription = _service
          .watchPosition(
            distanceFilter: intent.distanceFilter,
            interval: intent.interval,
          )
          .listen(
            (position) {
              if (_disposed || generation != _generation) return;
              if (!_positions.isClosed) _positions.add(position);
            },
            onError: (Object error, StackTrace stackTrace) {
              if (_disposed || generation != _generation) return;
              streamFailed = true;
              streamTerminated = true;
              _nativeSubscription = null;
              _effectiveIntent = null;
              _setState(LocationSubscriptionOwnerState.error);
              if (!_positions.isClosed) _positions.addError(error, stackTrace);
            },
            onDone: () {
              if (_disposed || generation != _generation) return;
              streamTerminated = true;
              _nativeSubscription = null;
              _effectiveIntent = null;
              final hasDemand = _aggregateIntent() != null;
              if (streamFailed || hasDemand) {
                _setState(LocationSubscriptionOwnerState.error);
                if (!streamFailed && !_positions.isClosed) {
                  _positions.addError(
                    const LocationServiceException(
                      LocationServiceErrorKind.liveFixFailed,
                    ),
                  );
                }
              } else {
                _setState(LocationSubscriptionOwnerState.stopped);
              }
            },
            cancelOnError: true,
          );
      if (streamTerminated || _disposed || generation != _generation) {
        await subscription.cancel();
        return;
      }
      _nativeSubscription = subscription;
      _setState(LocationSubscriptionOwnerState.running);
    } catch (error, stackTrace) {
      _nativeSubscription = null;
      _effectiveIntent = null;
      _setState(LocationSubscriptionOwnerState.error);
      if (!_positions.isClosed) _positions.addError(error, stackTrace);
      rethrow;
    }
  }

  Future<void> _stopNative() async {
    final subscription = _nativeSubscription;
    if (subscription == null) {
      _effectiveIntent = null;
      if (!_disposed) _setState(LocationSubscriptionOwnerState.stopped);
      return;
    }
    _setState(LocationSubscriptionOwnerState.stopping);
    _nativeSubscription = null;
    _effectiveIntent = null;
    ++_generation;
    await subscription.cancel();
    if (!_disposed) _setState(LocationSubscriptionOwnerState.stopped);
  }

  LocationSubscriberIntent? _aggregateIntent() {
    final active = _subscribers.values
        .map((record) => record.intent)
        .where((intent) => intent.active);
    if (active.isEmpty) return null;
    var distanceFilter = 1000000;
    var interval = const Duration(days: 1);
    for (final intent in active) {
      if (intent.distanceFilter < distanceFilter) {
        distanceFilter = intent.distanceFilter;
      }
      if (intent.interval < interval) interval = intent.interval;
    }
    return LocationSubscriberIntent(
      distanceFilter: distanceFilter,
      interval: interval,
    );
  }

  bool _sameIntent(
    LocationSubscriberIntent? left,
    LocationSubscriberIntent right,
  ) =>
      left != null &&
      left.distanceFilter == right.distanceFilter &&
      left.interval == right.interval;

  void _setState(LocationSubscriptionOwnerState state) {
    _state = state;
    if (!_states.isClosed) _states.add(state);
  }
}
