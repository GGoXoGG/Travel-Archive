import '../../../core/services/session_service.dart';

enum HomeDashboardRefreshTrigger { initial, passive, dataChanged, manual }

class HomeDashboardRefreshCoordinator {
  HomeDashboardRefreshCoordinator({
    DateTime Function()? now,
    this.passiveDebounceWindow = const Duration(seconds: 6),
    // Retained as a source-compatible constructor argument for callers and
    // tests from the earlier dashboard contract. Database-change triggers are
    // intentionally never time-debounced: they represent newer source-of-truth
    // state and must be observed by the currently open Home screen.
    this.dataChangedDebounceWindow = Duration.zero,
  }) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final Duration passiveDebounceWindow;
  final Duration dataChangedDebounceWindow;

  Future<void>? _inFlight;
  DateTime? _lastCompletedAt;
  _PendingDashboardRefresh? _pending;

  Future<void> run({
    required HomeDashboardRefreshTrigger trigger,
    required Future<void> Function() load,
  }) {
    final existing = _inFlight;
    if (existing != null) {
      // A mutation or an explicit user refresh that arrives while an older
      // snapshot is loading cannot be represented by that older snapshot.
      // Coalesce such requests into one trailing load rather than dropping
      // them or starting concurrent SQL work.
      if (_requiresTrailingLoad(trigger)) {
        _queueTrailing(trigger, load);
      }
      return existing;
    }

    if (_shouldSkipRecentTrigger(trigger)) {
      return Future<void>.value();
    }

    late final Future<void> tracked;
    tracked = _drain(trigger, load).whenComplete(() {
      if (identical(_inFlight, tracked)) {
        _inFlight = null;
      }
    });
    _inFlight = tracked;
    return tracked;
  }

  Future<void> _drain(
    HomeDashboardRefreshTrigger initialTrigger,
    Future<void> Function() initialLoad,
  ) async {
    var trigger = initialTrigger;
    var load = initialLoad;

    while (true) {
      try {
        await load();
      } catch (_) {
        // A failed projection must not leave a stale callback queued for an
        // unrelated later refresh. The next explicit or database trigger will
        // start from a clean transaction boundary.
        _pending = null;
        rethrow;
      }
      _lastCompletedAt = _now();

      final pending = _pending;
      _pending = null;
      if (pending == null) return;

      trigger = pending.trigger;
      load = pending.load;
      // A queued mutation/manual refresh is newer than the snapshot that just
      // completed, so it must bypass recent-load debounce.
      if (trigger == HomeDashboardRefreshTrigger.passive &&
          _shouldSkipRecentTrigger(trigger)) {
        return;
      }
    }
  }

  bool _requiresTrailingLoad(HomeDashboardRefreshTrigger trigger) =>
      trigger == HomeDashboardRefreshTrigger.dataChanged ||
      trigger == HomeDashboardRefreshTrigger.manual;

  void _queueTrailing(
    HomeDashboardRefreshTrigger trigger,
    Future<void> Function() load,
  ) {
    final existing = _pending;
    if (existing == null || _priority(trigger) >= _priority(existing.trigger)) {
      _pending = _PendingDashboardRefresh(trigger: trigger, load: load);
    }
  }

  int _priority(HomeDashboardRefreshTrigger trigger) => switch (trigger) {
    HomeDashboardRefreshTrigger.passive => 0,
    HomeDashboardRefreshTrigger.initial => 1,
    HomeDashboardRefreshTrigger.dataChanged => 2,
    HomeDashboardRefreshTrigger.manual => 3,
  };

  bool _shouldSkipRecentTrigger(HomeDashboardRefreshTrigger trigger) {
    return switch (trigger) {
      HomeDashboardRefreshTrigger.passive => _wasRecentlyLoaded(
        passiveDebounceWindow,
      ),
      HomeDashboardRefreshTrigger.initial ||
      HomeDashboardRefreshTrigger.dataChanged ||
      HomeDashboardRefreshTrigger.manual => false,
    };
  }

  bool _wasRecentlyLoaded(Duration window) {
    final completedAt = _lastCompletedAt;
    if (completedAt == null || window <= Duration.zero) return false;
    return _now().difference(completedAt) < window;
  }
}

class _PendingDashboardRefresh {
  const _PendingDashboardRefresh({required this.trigger, required this.load});

  final HomeDashboardRefreshTrigger trigger;
  final Future<void> Function() load;
}

class HomeContinueCardSignature {
  const HomeContinueCardSignature({
    required this.lastCountryId,
    required this.lastPlaceId,
    required this.lastOpenedMemoryId,
    required this.hasDraftMemory,
  });

  factory HomeContinueCardSignature.fromSession(AppSession? session) {
    return HomeContinueCardSignature(
      lastCountryId: session?.lastCountryId,
      lastPlaceId: session?.lastPlaceId,
      lastOpenedMemoryId: session?.lastOpenedMemoryId,
      hasDraftMemory: session?.hasDraftMemory ?? false,
    );
  }

  final String? lastCountryId;
  final String? lastPlaceId;
  final String? lastOpenedMemoryId;
  final bool hasDraftMemory;

  @override
  bool operator ==(Object other) {
    return other is HomeContinueCardSignature &&
        other.lastCountryId == lastCountryId &&
        other.lastPlaceId == lastPlaceId &&
        other.lastOpenedMemoryId == lastOpenedMemoryId &&
        other.hasDraftMemory == hasDraftMemory;
  }

  @override
  int get hashCode => Object.hash(
    lastCountryId,
    lastPlaceId,
    lastOpenedMemoryId,
    hasDraftMemory,
  );
}

class HomeContinueCardHydrationGate {
  HomeContinueCardSignature? _lastHydratedSignature;

  bool shouldHydrate(AppSession? session, {bool force = false}) {
    final signature = HomeContinueCardSignature.fromSession(session);
    if (!force && _lastHydratedSignature == signature) return false;
    return true;
  }

  void markHydrated(AppSession? session) {
    _lastHydratedSignature = HomeContinueCardSignature.fromSession(session);
  }

  void reset() {
    _lastHydratedSignature = null;
  }
}
