import 'dart:async';
import 'dart:collection';

/// Recoverability belongs to the domain result. Raw exceptions and stacks are
/// recorded separately by the diagnostic pipeline.
enum OperationFailureKind { recoverable, fatal }

enum OperationFailureCode {
  invalidArgument,
  notFound,
  resourceBusy,
  resourceChanged,
  nestedLease,
  unavailable,
  ownerDegraded,
  cancelled,
  recoveryRequired,
  persistenceFailed,
  nativeFailure,
  operationRejected,
  operationFailed,
  invalidEntityId,
  entityNotFound,
  entityBusy,
  relationshipMissing,
  relationshipChanged,
  structuralEntity,
  mutationFailed,
  restoreFailed,
  deleteFailed,
  mediaRecoveryRequired,
  relationshipUpdateFailed,
  validationFailed,
}

class OperationFailure {
  final OperationFailureCode code;
  final Map<String, Object?> safeArgs;
  final OperationFailureKind recoverability;
  final String? suggestedAction;

  /// Transitional compatibility only. Presentation should localize [code]
  /// instead of displaying this field directly.
  final String? legacyMessage;

  const OperationFailure({
    required this.code,
    this.safeArgs = const <String, Object?>{},
    this.recoverability = OperationFailureKind.recoverable,
    this.suggestedAction,
    this.legacyMessage,
  });
}

class OperationProgress {
  final String phase;
  final double fraction;
  final String? message;

  const OperationProgress({
    required this.phase,
    required this.fraction,
    this.message,
  }) : assert(fraction >= 0 && fraction <= 1);
}

sealed class OperationResult<T> {
  const OperationResult();

  bool get isSuccess => this is OperationSuccess<T>;
  bool get isCancelled => this is OperationCancelled<T>;
}

class OperationSuccess<T> extends OperationResult<T> {
  final T value;
  final String operationId;
  final String? undoLabel;

  const OperationSuccess({
    required this.value,
    required this.operationId,
    this.undoLabel,
  });
}

class OperationCancelled<T> extends OperationResult<T> {
  final String operationId;
  final OperationFailure failure;

  const OperationCancelled({
    required this.operationId,
    this.failure = const OperationFailure(code: OperationFailureCode.cancelled),
  });
}

class OperationRejected<T> extends OperationResult<T> {
  final String operationId;
  final OperationFailure failure;

  OperationRejected({
    required this.operationId,
    OperationFailure? failure,
    String? reason,
  }) : assert(failure != null || reason != null),
       failure =
           failure ??
           OperationFailure(
             code: OperationFailureCode.operationRejected,
             legacyMessage: reason,
           );

  @Deprecated('Localize failure.code instead of displaying prose from domain.')
  String get reason => failure.legacyMessage ?? failure.code.name;
}

class OperationFailed<T> extends OperationResult<T> {
  final String operationId;
  final OperationFailure failure;
  final bool recoveryRequired;

  OperationFailed({
    required this.operationId,
    OperationFailure? failure,
    String? safeMessage,
    this.recoveryRequired = false,
    OperationFailureKind failureKind = OperationFailureKind.recoverable,
  }) : assert(failure != null || safeMessage != null),
       failure =
           failure ??
           OperationFailure(
             code: recoveryRequired
                 ? OperationFailureCode.recoveryRequired
                 : OperationFailureCode.operationFailed,
             recoverability: failureKind,
             legacyMessage: safeMessage,
           );

  OperationFailureKind get failureKind => failure.recoverability;

  @Deprecated('Localize failure.code instead of displaying prose from domain.')
  String get safeMessage => failure.legacyMessage ?? failure.code.name;
}

class OperationCancellationToken {
  bool _cancelled = false;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  bool get isCancelled => _cancelled;
  Stream<void> get onCancelled => _changes.stream;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _changes.add(null);
  }

  Future<void> dispose() async {
    if (!_changes.isClosed) await _changes.close();
  }

  void throwIfCancelled() {
    if (_cancelled) throw const OperationCancelledException();
  }
}

class OperationCancelledException implements Exception {
  const OperationCancelledException();
}

enum OperationConflictPolicy { rejectIfBusy, waitForTurn }

/// Typed resource builder. Existing legacy string callers remain supported,
/// while new code can centralize canonical path construction here.
class OperationResource {
  final String canonical;

  const OperationResource._(this.canonical);

  factory OperationResource.legacy(String value) =>
      OperationResource._(_canonicalize(value));

  factory OperationResource.memory(String id) =>
      OperationResource._('data-plane/memory:${_id(id)}');
  factory OperationResource.photo(String id) =>
      OperationResource._('data-plane/photo:${_id(id)}');
  factory OperationResource.memoryPhoto(String memoryId, String photoId) =>
      OperationResource._(
        'data-plane/memory:${_id(memoryId)}/photo:${_id(photoId)}',
      );
  factory OperationResource.poi(String id) =>
      OperationResource._('data-plane/poi:${_id(id)}');
  factory OperationResource.trip(String id) =>
      OperationResource._('data-plane/trip:${_id(id)}');
  factory OperationResource.travelBook(String id) =>
      OperationResource._('data-plane/travel-book:${_id(id)}');
  factory OperationResource.travelBookPage(String projectId, String pageId) =>
      OperationResource._(
        'data-plane/travel-book:${_id(projectId)}/page:${_id(pageId)}',
      );
  factory OperationResource.mediaFingerprint(String fingerprint) =>
      OperationResource._('data-plane/media:${_id(fingerprint)}');
  factory OperationResource.offlineDestination(String destinationId) =>
      OperationResource._('data-plane/offline-map:${_id(destinationId)}');

  static String _id(String value) {
    final normalized = value.trim().replaceAll('/', '_');
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        value,
        'value',
        'Resource id must not be empty.',
      );
    }
    return normalized;
  }

  static String _canonicalize(String value) => value
      .trim()
      .replaceAll(RegExp(r'/+'), '/')
      .replaceAll(RegExp(r'^/+|/+$'), '');

  @override
  String toString() => canonical;
}

class OperationLeaseSnapshot {
  final String operationId;
  final String key;
  final Set<String> resources;
  final DateTime startedAt;

  const OperationLeaseSnapshot({
    required this.operationId,
    required this.key,
    required this.resources,
    required this.startedAt,
  });

  Duration age(DateTime now) => now.difference(startedAt);
}

/// Application-scoped lease coordinator for cross-service operations.
class OperationCoordinator {
  static final Object _zoneOperationIdKey = Object();

  final Map<String, _OperationLease> _leasesByOperation =
      <String, _OperationLease>{};
  final Map<String, Set<String>> _exclusiveBarriers = <String, Set<String>>{};
  final Map<String, Set<String>> _waitReservations = <String, Set<String>>{};
  final DateTime Function() _clock;

  OperationCoordinator({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  bool isInFlight(String key) {
    final canonical = OperationResource.legacy(key).canonical;
    return _leasesByOperation.values.any(
      (lease) =>
          lease.key == canonical ||
          lease.resources.any(
            (resource) => _resourcesConflict(resource, canonical),
          ),
    );
  }

  int get activeOperationCount => _leasesByOperation.length;
  bool get isIdle => _leasesByOperation.isEmpty;

  Set<String> get activeResources => Set<String>.unmodifiable({
    for (final lease in _leasesByOperation.values) ...lease.resources,
  });

  List<OperationLeaseSnapshot> get activeLeases => List.unmodifiable(
    _leasesByOperation.values.map(
      (lease) => OperationLeaseSnapshot(
        operationId: lease.operationId,
        key: lease.key,
        resources: Set<String>.unmodifiable(lease.resources),
        startedAt: lease.startedAt,
      ),
    ),
  );

  List<OperationLeaseSnapshot> stalledOperations(Duration threshold) {
    final now = _clock();
    return activeLeases
        .where((lease) => lease.age(now) >= threshold)
        .toList(growable: false);
  }

  Future<OperationResult<T>> run<T>({
    required String key,
    required String operationId,
    Iterable<String>? resources,
    OperationConflictPolicy conflictPolicy =
        OperationConflictPolicy.rejectIfBusy,
    Duration? waitTimeout,
    required Future<OperationResult<T>> Function() action,
  }) {
    final nested = Zone.current[_zoneOperationIdKey];
    if (nested != null) {
      return Future<OperationResult<T>>.value(
        OperationFailed<T>(
          operationId: operationId,
          failure: OperationFailure(
            code: OperationFailureCode.nestedLease,
            safeArgs: <String, Object?>{'parentOperationId': nested.toString()},
          ),
        ),
      );
    }
    if (_leasesByOperation.containsKey(operationId) ||
        _exclusiveBarriers.containsKey(operationId) ||
        _waitReservations.containsKey(operationId)) {
      return Future<OperationResult<T>>.value(
        OperationRejected<T>(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.resourceBusy,
          ),
        ),
      );
    }

    final requested = _normalizeResources(resources ?? <String>[key]);
    if (requested.isEmpty) {
      return Future<OperationResult<T>>.value(
        OperationRejected<T>(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.invalidArgument,
          ),
        ),
      );
    }
    if (conflictPolicy == OperationConflictPolicy.waitForTurn) {
      return _runAfterReservation<T>(
        key: key,
        operationId: operationId,
        resources: requested,
        waitTimeout: waitTimeout,
        action: action,
      );
    }

    final conflict = _findConflict(requested);
    final blockedByExclusive = _findBarrierConflict(requested);
    final reservedByWaiter = _findReservationConflict(requested);
    if (conflict != null ||
        blockedByExclusive != null ||
        reservedByWaiter != null) {
      return Future<OperationResult<T>>.value(
        OperationRejected<T>(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.resourceBusy,
            suggestedAction: 'retry',
          ),
        ),
      );
    }

    return _executeWithLease<T>(
      key: key,
      operationId: operationId,
      resources: requested,
      action: action,
    );
  }

  Future<OperationResult<T>> runTyped<T>({
    required String key,
    required String operationId,
    required Iterable<OperationResource> resources,
    OperationConflictPolicy conflictPolicy =
        OperationConflictPolicy.rejectIfBusy,
    Duration? waitTimeout,
    required Future<OperationResult<T>> Function() action,
  }) => run<T>(
    key: key,
    operationId: operationId,
    resources: resources.map((resource) => resource.canonical),
    conflictPolicy: conflictPolicy,
    waitTimeout: waitTimeout,
    action: action,
  );

  /// Resolves a dynamic root, acquires the canonical set, then revalidates the
  /// relationship while protected. No side effect runs when validation fails.
  Future<OperationResult<T>> runWithRevalidatedResources<T>({
    required String key,
    required String operationId,
    required Future<Iterable<OperationResource>> Function() resolveResources,
    required Future<bool> Function(Set<String> acquiredResources)
    validateResources,
    required Future<OperationResult<T>> Function() action,
    int maxAttempts = 3,
  }) async {
    if (maxAttempts < 1) {
      throw ArgumentError.value(
        maxAttempts,
        'maxAttempts',
        'Must be positive.',
      );
    }
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      final resolved = await resolveResources();
      final canonical = _normalizeResources(
        resolved.map((resource) => resource.canonical),
      );
      try {
        return await run<T>(
          key: key,
          operationId: operationId,
          resources: canonical,
          action: () async {
            if (!await validateResources(canonical)) {
              throw const _ResourceRelationChanged();
            }
            return action();
          },
        );
      } on _ResourceRelationChanged {
        if (attempt == maxAttempts) break;
      }
    }
    return OperationRejected<T>(
      operationId: operationId,
      failure: const OperationFailure(
        code: OperationFailureCode.resourceChanged,
        suggestedAction: 'retry',
      ),
    );
  }

  Future<OperationResult<T>> runExclusive<T>({
    required String key,
    required String operationId,
    required Iterable<String> resources,
    Future<void> Function()? quiesce,
    Duration? drainTimeout,
    OperationCancellationToken? cancellationToken,
    required Future<OperationResult<T>> Function() action,
  }) async {
    final nested = Zone.current[_zoneOperationIdKey];
    if (nested != null) {
      return OperationFailed<T>(
        operationId: operationId,
        failure: OperationFailure(
          code: OperationFailureCode.nestedLease,
          safeArgs: <String, Object?>{'parentOperationId': nested.toString()},
        ),
      );
    }
    final requested = _normalizeResources(resources);
    if (requested.isEmpty) {
      throw ArgumentError.value(resources, 'resources', 'Must not be empty.');
    }
    if (_findBarrierConflict(requested) != null ||
        _findReservationConflict(requested) != null) {
      return OperationRejected<T>(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.resourceBusy,
        ),
      );
    }

    _exclusiveBarriers[operationId] = requested;
    try {
      cancellationToken?.throwIfCancelled();
      await Future<void>.sync(() async => quiesce?.call());
      await _drainConflicting(
        requested,
        timeout: drainTimeout,
        cancellationToken: cancellationToken,
      );
      cancellationToken?.throwIfCancelled();
      return await _executeWithLease<T>(
        key: key,
        operationId: operationId,
        resources: requested,
        action: action,
      );
    } finally {
      _exclusiveBarriers.remove(operationId);
    }
  }

  Future<OperationResult<T>> _runAfterReservation<T>({
    required String key,
    required String operationId,
    required Set<String> resources,
    required Duration? waitTimeout,
    required Future<OperationResult<T>> Function() action,
  }) async {
    if (_findBarrierConflict(resources) != null ||
        _findReservationConflict(resources) != null) {
      return OperationRejected<T>(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.resourceBusy,
        ),
      );
    }
    _waitReservations[operationId] = resources;
    try {
      final drain = _drainConflicting(resources);
      if (waitTimeout == null) {
        await drain;
      } else {
        await drain.timeout(waitTimeout);
      }
    } on TimeoutException {
      return OperationRejected<T>(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.resourceBusy,
          suggestedAction: 'retry',
        ),
      );
    } finally {
      _waitReservations.remove(operationId);
    }
    // Only reservation waiting belongs to the timeout handler above.
    // An action's own TimeoutException must retain its original semantics.
    return _executeWithLease<T>(
      key: key,
      operationId: operationId,
      resources: resources,
      action: action,
    );
  }

  Future<OperationResult<T>> _executeWithLease<T>({
    required String key,
    required String operationId,
    required Set<String> resources,
    required Future<OperationResult<T>> Function() action,
  }) {
    final lease = _OperationLease(
      operationId: operationId,
      key: key,
      resources: resources,
      startedAt: _clock(),
    );
    _leasesByOperation[operationId] = lease;

    late final Future<OperationResult<T>> future;
    future =
        runZoned<Future<OperationResult<T>>>(
          () => Future<OperationResult<T>>.sync(action),
          zoneValues: <Object, Object?>{_zoneOperationIdKey: operationId},
        ).whenComplete(() {
          _leasesByOperation.remove(operationId);
        });
    lease.future = future;
    return future;
  }

  Future<void> drain() => _drainConflicting(const <String>{''});

  Future<void> _drainConflicting(
    Set<String> resources, {
    Duration? timeout,
    OperationCancellationToken? cancellationToken,
  }) async {
    while (true) {
      cancellationToken?.throwIfCancelled();
      final snapshot = _leasesByOperation.values
          .where(
            (lease) =>
                resources.contains('') ||
                _setsConflict(lease.resources, resources),
          )
          .map((lease) => lease.future)
          .whereType<Future<Object?>>()
          .toList(growable: false);
      if (snapshot.isEmpty) return;
      final waiting = Future.wait(
        snapshot.map((future) => future.then<void>((_) {}, onError: (_, _) {})),
      );
      final cancellable = cancellationToken == null
          ? waiting
          : Future.any<void>([
              waiting,
              cancellationToken.onCancelled.first.then<void>(
                (_) => throw const OperationCancelledException(),
              ),
            ]);
      if (timeout == null) {
        await cancellable;
      } else {
        await cancellable.timeout(
          timeout,
          onTimeout: () => throw TimeoutException(
            'Timed out waiting for conflicting operations to finish.',
          ),
        );
      }
    }
  }

  _OperationLease? _findConflict(Set<String> requested) {
    for (final lease in _leasesByOperation.values) {
      if (_setsConflict(lease.resources, requested)) return lease;
    }
    return null;
  }

  String? _findBarrierConflict(Set<String> requested) {
    for (final entry in _exclusiveBarriers.entries) {
      if (_setsConflict(entry.value, requested)) return entry.key;
    }
    return null;
  }

  String? _findReservationConflict(Set<String> requested) {
    for (final entry in _waitReservations.entries) {
      if (_setsConflict(entry.value, requested)) return entry.key;
    }
    return null;
  }

  static bool _setsConflict(Set<String> first, Set<String> second) {
    for (final existing in first) {
      for (final candidate in second) {
        if (_resourcesConflict(existing, candidate)) return true;
      }
    }
    return false;
  }

  static Set<String> _normalizeResources(Iterable<String> resources) {
    final sorted = SplayTreeSet<String>();
    for (final resource in resources) {
      final canonical = OperationResource.legacy(resource).canonical;
      if (canonical.isNotEmpty) sorted.add(canonical);
    }
    return Set<String>.unmodifiable(sorted);
  }

  static bool _resourcesConflict(String first, String second) {
    if (first == second) return true;
    return first.startsWith('$second/') || second.startsWith('$first/');
  }
}

class _OperationLease {
  final String operationId;
  final String key;
  final Set<String> resources;
  final DateTime startedAt;
  Future<Object?>? future;

  _OperationLease({
    required this.operationId,
    required this.key,
    required this.resources,
    required this.startedAt,
  });
}

class _ResourceRelationChanged implements Exception {
  const _ResourceRelationChanged();
}
