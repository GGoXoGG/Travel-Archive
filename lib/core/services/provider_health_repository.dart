import 'dart:async';

class ProviderHealthSnapshot {
  final String provider;
  final DateTime? lastSuccessAt;
  final DateTime? lastFailureAt;
  final int consecutiveFailures;
  final bool requestReachable;
  final String? failureCode;

  const ProviderHealthSnapshot({
    required this.provider,
    required this.lastSuccessAt,
    required this.lastFailureAt,
    required this.consecutiveFailures,
    required this.requestReachable,
    required this.failureCode,
  });

  bool get isHealthy => requestReachable && consecutiveFailures < 3;
}

/// Separates device/network capability from the observed health of individual
/// providers. A failed DNS probe must not erase local data or prove that every
/// configured API is unreachable.
class ProviderHealthRepository {
  final DateTime Function() _clock;
  final Map<String, ProviderHealthSnapshot> _states =
      <String, ProviderHealthSnapshot>{};
  final StreamController<ProviderHealthSnapshot> _changes =
      StreamController<ProviderHealthSnapshot>.broadcast();

  ProviderHealthRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  Stream<ProviderHealthSnapshot> watch() => _changes.stream;

  Iterable<ProviderHealthSnapshot> get snapshots =>
      List<ProviderHealthSnapshot>.unmodifiable(_states.values);

  bool hasRecentSuccess({
    Duration maxAge = const Duration(minutes: 2),
    Set<String> excludedProviders = const <String>{'network-capability'},
  }) {
    final cutoff = _clock().subtract(maxAge);
    return _states.values.any(
      (state) =>
          !excludedProviders.contains(state.provider) &&
          state.lastSuccessAt != null &&
          !state.lastSuccessAt!.isBefore(cutoff),
    );
  }

  ProviderHealthSnapshot snapshot(String provider) =>
      _states[provider] ??
      ProviderHealthSnapshot(
        provider: provider,
        lastSuccessAt: null,
        lastFailureAt: null,
        consecutiveFailures: 0,
        requestReachable: true,
        failureCode: null,
      );

  void recordSuccess(String provider) {
    final previous = snapshot(provider);
    _publish(
      ProviderHealthSnapshot(
        provider: provider,
        lastSuccessAt: _clock(),
        lastFailureAt: previous.lastFailureAt,
        consecutiveFailures: 0,
        requestReachable: true,
        failureCode: null,
      ),
    );
  }

  void recordFailure(String provider, {required String code}) {
    final previous = snapshot(provider);
    _publish(
      ProviderHealthSnapshot(
        provider: provider,
        lastSuccessAt: previous.lastSuccessAt,
        lastFailureAt: _clock(),
        consecutiveFailures: previous.consecutiveFailures + 1,
        requestReachable: false,
        failureCode: code,
      ),
    );
  }

  void reset(String provider) {
    _states.remove(provider);
  }

  Future<void> dispose() => _changes.close();

  void _publish(ProviderHealthSnapshot snapshot) {
    _states[snapshot.provider] = snapshot;
    if (!_changes.isClosed) _changes.add(snapshot);
  }
}
