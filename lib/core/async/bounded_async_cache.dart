import 'dart:async';
import 'dart:collection';

class BoundedAsyncCacheEntry<V> {
  final V value;
  final DateTime expiresAt;
  final int estimatedBytes;

  const BoundedAsyncCacheEntry({
    required this.value,
    required this.expiresAt,
    required this.estimatedBytes,
  });

  bool isFresh(DateTime now) => expiresAt.isAfter(now);
}

class BoundedCacheLookup<V> {
  final bool found;
  final V? value;

  const BoundedCacheLookup._({required this.found, required this.value});

  const BoundedCacheLookup.miss() : this._(found: false, value: null);

  const BoundedCacheLookup.hit(V value) : this._(found: true, value: value);
}

class BoundedAsyncCacheMetrics {
  final int hits;
  final int misses;
  final int evictions;
  final int joins;
  final int entries;
  final int estimatedBytes;
  final int inFlight;

  const BoundedAsyncCacheMetrics({
    required this.hits,
    required this.misses,
    required this.evictions,
    required this.joins,
    required this.entries,
    required this.estimatedBytes,
    required this.inFlight,
  });
}

class _BoundedAsyncLoad<V> {
  final Future<V> future;

  const _BoundedAsyncLoad(this.future);
}

/// Small LRU cache with single-flight loading, deterministic byte/entry caps,
/// and generation-fenced invalidation. Failed loads are never cached.
///
/// [invalidate] and [clear] do not pretend to cancel an arbitrary loader. They
/// detach it from single-flight admission and advance a generation instead, so
/// a late completion can still resolve its original caller but can never
/// repopulate invalidated cache state.
class BoundedAsyncCache<K, V> {
  final int maxEntries;
  final int maxEstimatedBytes;
  final DateTime Function() _clock;
  final LinkedHashMap<K, BoundedAsyncCacheEntry<V>> _entries =
      LinkedHashMap<K, BoundedAsyncCacheEntry<V>>();
  final Map<K, _BoundedAsyncLoad<V>> _inFlight = <K, _BoundedAsyncLoad<V>>{};
  final Map<K, int> _keyEpochs = <K, int>{};
  final Map<K, int> _pendingLoads = <K, int>{};

  int _cacheEpoch = 0;
  int _estimatedBytes = 0;
  int _hits = 0;
  int _misses = 0;
  int _evictions = 0;
  int _joins = 0;

  BoundedAsyncCache({
    this.maxEntries = 128,
    this.maxEstimatedBytes = 4 * 1024 * 1024,
    DateTime Function()? clock,
  }) : assert(maxEntries > 0),
       assert(maxEstimatedBytes > 0),
       _clock = clock ?? DateTime.now;

  BoundedAsyncCacheMetrics get metrics => BoundedAsyncCacheMetrics(
    hits: _hits,
    misses: _misses,
    evictions: _evictions,
    joins: _joins,
    entries: _entries.length,
    estimatedBytes: _estimatedBytes,
    inFlight: _inFlight.length,
  );

  Iterable<K> get keys => List<K>.unmodifiable(_entries.keys);
  Iterable<K> get inFlightKeys => List<K>.unmodifiable(_inFlight.keys);

  BoundedCacheLookup<V> lookupFresh(K key) {
    final entry = _entries.remove(key);
    if (entry == null) {
      _misses++;
      return BoundedCacheLookup<V>.miss();
    }
    if (!entry.isFresh(_clock())) {
      _estimatedBytes -= entry.estimatedBytes;
      _misses++;
      return BoundedCacheLookup<V>.miss();
    }
    _entries[key] = entry;
    _hits++;
    return BoundedCacheLookup<V>.hit(entry.value);
  }

  V? getFresh(K key) => lookupFresh(key).value;

  Future<V> getOrLoad(
    K key, {
    required Future<V> Function() loader,
    required Duration ttl,
    int Function(V value)? estimateBytes,
    bool Function(V value)? shouldCache,
  }) {
    final cached = lookupFresh(key);
    if (cached.found) return Future<V>.value(cached.value as V);

    final running = _inFlight[key];
    if (running != null) {
      _joins++;
      return running.future;
    }

    final cacheEpoch = _cacheEpoch;
    final keyEpoch = _keyEpochs[key] ?? 0;
    _pendingLoads[key] = (_pendingLoads[key] ?? 0) + 1;

    late final _BoundedAsyncLoad<V> load;
    final future = Future<V>.sync(loader)
        .then((value) {
          final isCurrent =
              cacheEpoch == _cacheEpoch && keyEpoch == (_keyEpochs[key] ?? 0);
          if (isCurrent && (shouldCache?.call(value) ?? true)) {
            put(
              key,
              value,
              ttl: ttl,
              estimatedBytes: estimateBytes?.call(value) ?? 1,
            );
          }
          return value;
        })
        .whenComplete(() {
          if (identical(_inFlight[key], load)) {
            _inFlight.remove(key);
          }
          final pending = (_pendingLoads[key] ?? 1) - 1;
          if (pending <= 0) {
            _pendingLoads.remove(key);
            _keyEpochs.remove(key);
          } else {
            _pendingLoads[key] = pending;
          }
        });
    load = _BoundedAsyncLoad<V>(future);
    _inFlight[key] = load;
    return future;
  }

  void put(K key, V value, {required Duration ttl, int estimatedBytes = 1}) {
    final boundedBytes = estimatedBytes < 1 ? 1 : estimatedBytes;
    final previous = _entries.remove(key);
    if (previous != null) _estimatedBytes -= previous.estimatedBytes;
    _entries[key] = BoundedAsyncCacheEntry<V>(
      value: value,
      expiresAt: _clock().add(ttl),
      estimatedBytes: boundedBytes,
    );
    _estimatedBytes += boundedBytes;
    _trim();
  }

  void invalidate(K key) {
    final removed = _entries.remove(key);
    if (removed != null) _estimatedBytes -= removed.estimatedBytes;
    if ((_pendingLoads[key] ?? 0) > 0) {
      _keyEpochs[key] = (_keyEpochs[key] ?? 0) + 1;
      _inFlight.remove(key);
    }
  }

  void invalidateWhere(bool Function(K key) predicate) {
    final candidates = <K>{..._entries.keys, ..._inFlight.keys};
    for (final key in candidates.where(predicate).toList(growable: false)) {
      invalidate(key);
    }
  }

  void trimToFraction(double fraction) {
    final normalized = fraction.clamp(0.0, 1.0);
    final targetEntries = (maxEntries * normalized).floor();
    final targetBytes = (maxEstimatedBytes * normalized).floor();
    while (_entries.isNotEmpty &&
        (_entries.length > targetEntries || _estimatedBytes > targetBytes)) {
      _removeOldest();
    }
  }

  void clear() {
    _cacheEpoch++;
    _entries.clear();
    _estimatedBytes = 0;
    _inFlight.clear();
    _keyEpochs.clear();
  }

  void _trim() {
    while (_entries.length > maxEntries ||
        _estimatedBytes > maxEstimatedBytes) {
      _removeOldest();
    }
  }

  void _removeOldest() {
    if (_entries.isEmpty) return;
    final key = _entries.keys.first;
    final removed = _entries.remove(key);
    if (removed != null) {
      _estimatedBytes -= removed.estimatedBytes;
      _evictions++;
    }
  }
}
