import 'dart:async';

import 'network_host_probe.dart';
import 'provider_health_repository.dart';

/// Best-effort device capability signal. Provider-specific failures are tracked
/// separately by [ProviderHealthRepository]; a failed probe never deletes or
/// invalidates local data.
class ConnectivityService {
  ConnectivityService({
    Duration refreshInterval = const Duration(seconds: 30),
    Duration lookupTimeout = const Duration(seconds: 3),
    List<String> probeHosts = const <String>[
      'cloudflare.com',
      'google.com',
      'openstreetmap.org',
    ],
    ProviderHealthRepository? providerHealth,
    HostReachabilityProbe? hostProbe,
  }) : _refreshInterval = refreshInterval,
       _lookupTimeout = lookupTimeout,
       _probeHosts = List<String>.unmodifiable(probeHosts),
       _providerHealth = providerHealth,
       _hostProbe = hostProbe ?? createHostReachabilityProbe() {
    if (_probeHosts.isEmpty) {
      throw ArgumentError.value(probeHosts, 'probeHosts', 'Must not be empty.');
    }
    unawaited(refresh());
    _timer = Timer.periodic(_refreshInterval, (_) => unawaited(refresh()));
  }

  final Duration _refreshInterval;
  final Duration _lookupTimeout;
  final List<String> _probeHosts;
  final ProviderHealthRepository? _providerHealth;
  final HostReachabilityProbe _hostProbe;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  Timer? _timer;
  bool _isOffline = false;
  bool _refreshInFlight = false;
  bool _disposed = false;

  Stream<bool> watchOfflineStatus() async* {
    yield _isOffline;
    yield* _controller.stream.distinct();
  }

  Future<void> refresh() async {
    if (_disposed || _refreshInFlight) return;
    _refreshInFlight = true;

    try {
      final reachable = await Future.wait(_probeHosts.map(_lookupHost));
      final probeReachable = reachable.any((value) => value);
      final providerReachable = _providerHealth?.hasRecentSuccess() ?? false;
      final online = probeReachable || providerReachable;
      if (probeReachable) {
        _providerHealth?.recordSuccess('network-capability');
      } else {
        _providerHealth?.recordFailure(
          'network-capability',
          code: providerReachable
              ? 'dns_probe_failed_provider_reachable'
              : 'all_dns_probes_failed',
        );
      }
      _setOffline(!online);
    } finally {
      _refreshInFlight = false;
    }
  }

  Future<bool> _lookupHost(String host) => _hostProbe(host, _lookupTimeout);

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    if (!_controller.isClosed) await _controller.close();
  }

  void _setOffline(bool nextValue) {
    if (_disposed || _isOffline == nextValue) return;
    _isOffline = nextValue;
    if (!_controller.isClosed) {
      _controller.add(_isOffline);
    }
  }
}
