class MapLogThrottle {
  final Duration defaultInterval;
  final DateTime Function() _now;
  final Map<String, _MapLogThrottleEntry> _entries =
      <String, _MapLogThrottleEntry>{};

  MapLogThrottle({
    this.defaultInterval = const Duration(seconds: 10),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  MapLogThrottleDecision check(String key, {Duration? interval}) {
    final current = _now();
    final effectiveInterval = interval ?? defaultInterval;
    final entry = _entries.putIfAbsent(key, _MapLogThrottleEntry.new);
    final lastLoggedAt = entry.lastLoggedAt;
    if (lastLoggedAt == null ||
        !current.difference(lastLoggedAt).isNegative &&
            current.difference(lastLoggedAt) >= effectiveInterval) {
      final suppressed = entry.suppressedSinceLastLog;
      entry
        ..lastLoggedAt = current
        ..suppressedSinceLastLog = 0;
      return MapLogThrottleDecision(
        shouldLog: true,
        suppressedSinceLastLog: suppressed,
        totalSuppressed: entry.totalSuppressed,
        now: current,
      );
    }

    entry.suppressedSinceLastLog++;
    entry.totalSuppressed++;
    return MapLogThrottleDecision(
      shouldLog: false,
      suppressedSinceLastLog: entry.suppressedSinceLastLog,
      totalSuppressed: entry.totalSuppressed,
      now: current,
    );
  }

  bool shouldLog(String key, {Duration? interval}) {
    return check(key, interval: interval).shouldLog;
  }

  void reset([String? key]) {
    if (key == null) {
      _entries.clear();
      return;
    }
    _entries.remove(key);
  }
}

class MapLogThrottleDecision {
  final bool shouldLog;
  final int suppressedSinceLastLog;
  final int totalSuppressed;
  final DateTime now;

  const MapLogThrottleDecision({
    required this.shouldLog,
    required this.suppressedSinceLastLog,
    required this.totalSuppressed,
    required this.now,
  });
}

class _MapLogThrottleEntry {
  DateTime? lastLoggedAt;
  int suppressedSinceLastLog = 0;
  int totalSuppressed = 0;
}
