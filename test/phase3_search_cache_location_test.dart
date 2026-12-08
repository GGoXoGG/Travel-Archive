import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:travel_archive/core/async/bounded_async_cache.dart';
import 'package:travel_archive/core/services/connectivity_service.dart';
import 'package:travel_archive/core/services/location_service.dart';
import 'package:travel_archive/core/services/location_subscription_owner.dart';

void main() {
  test(
    'bounded cache supports null values, single-flight and LRU eviction',
    () async {
      final cache = BoundedAsyncCache<String, String?>(
        maxEntries: 2,
        maxEstimatedBytes: 20,
      );
      cache.put('null', null, ttl: const Duration(minutes: 1));
      expect(cache.lookupFresh('null').found, isTrue);

      var loads = 0;
      final gate = Completer<String?>();
      Future<String?> loader() {
        loads += 1;
        return gate.future;
      }

      final first = cache.getOrLoad(
        'joined',
        loader: loader,
        ttl: const Duration(minutes: 1),
      );
      final second = cache.getOrLoad(
        'joined',
        loader: loader,
        ttl: const Duration(minutes: 1),
      );
      gate.complete('value');
      expect(await first, 'value');
      expect(await second, 'value');
      expect(loads, 1);
      expect(cache.metrics.joins, 1);

      cache.put('third', '3', ttl: const Duration(minutes: 1));
      expect(cache.metrics.entries, 2);
      expect(cache.metrics.evictions, greaterThanOrEqualTo(1));
    },
  );

  test('cache invalidation fences stale in-flight completion', () async {
    final cache = BoundedAsyncCache<String, String>();
    final staleGate = Completer<String>();
    final freshGate = Completer<String>();

    final stale = cache.getOrLoad(
      'key',
      loader: () => staleGate.future,
      ttl: const Duration(minutes: 1),
    );
    cache.invalidate('key');
    final fresh = cache.getOrLoad(
      'key',
      loader: () => freshGate.future,
      ttl: const Duration(minutes: 1),
    );

    staleGate.complete('stale');
    expect(await stale, 'stale');
    expect(cache.lookupFresh('key').found, isFalse);

    freshGate.complete('fresh');
    expect(await fresh, 'fresh');
    expect(cache.getFresh('key'), 'fresh');
  });

  test(
    'cache clear fences every loader that started in the old epoch',
    () async {
      final cache = BoundedAsyncCache<String, String>();
      final gate = Completer<String>();
      final load = cache.getOrLoad(
        'key',
        loader: () => gate.future,
        ttl: const Duration(minutes: 1),
      );

      cache.clear();
      gate.complete('old');
      expect(await load, 'old');
      expect(cache.lookupFresh('key').found, isFalse);
    },
  );

  test(
    'connectivity stream replays current state before async probes finish',
    () async {
      final probeGate = Completer<bool>();
      final service = ConnectivityService(
        refreshInterval: const Duration(days: 1),
        hostProbe: (_, _) => probeGate.future,
      );
      addTearDown(service.dispose);

      final eventsFuture = service.watchOfflineStatus().take(2).toList();
      await Future<void>.delayed(Duration.zero);
      probeGate.complete(false);

      expect(await eventsFuture, <bool>[false, true]);
    },
  );

  test(
    'location owner shares one native stream and awaits final cancellation',
    () async {
      final service = _FakeLocationService();
      final owner = LocationSubscriptionOwner(
        service,
        stopGracePeriod: Duration.zero,
      );
      addTearDown(owner.dispose);

      final first = owner.attach('first');
      final second = owner.attach('second');
      await _pumpAsync();
      expect(service.starts, 1);
      expect(owner.subscriberCount, 2);

      await first.close();
      await _pumpAsync();
      expect(service.cancels, 0);

      await second.close();
      await _pumpAsync();
      expect(service.cancels, 1);
      expect(owner.state, LocationSubscriptionOwnerState.stopped);
    },
  );

  test(
    'events-less native stream cannot leave owner running forever',
    () async {
      final owner = LocationSubscriptionOwner(
        _CompletingLocationService(),
        stopGracePeriod: Duration.zero,
      );
      addTearDown(owner.dispose);

      owner.attach('nearby');
      await _pumpAsync();

      expect(owner.state, LocationSubscriptionOwnerState.error);
    },
  );

  test(
    'old duplicate-id handle cannot remove replacement subscriber',
    () async {
      final service = _FakeLocationService();
      final owner = LocationSubscriptionOwner(
        service,
        stopGracePeriod: Duration.zero,
      );
      addTearDown(owner.dispose);

      final oldHandle = owner.attach('same');
      final replacement = owner.attach('same');
      await _pumpAsync();
      expect(owner.subscriberCount, 1);

      await oldHandle.close();
      expect(owner.subscriberCount, 1);

      await replacement.close();
      await _pumpAsync();
      expect(owner.subscriberCount, 0);
    },
  );
}

Future<void> _pumpAsync() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}

class _FakeLocationService extends LocationService {
  int starts = 0;
  int cancels = 0;

  @override
  Stream<Position> watchPosition({
    int distanceFilter = 30,
    Duration? interval,
  }) {
    starts += 1;
    late StreamController<Position> controller;
    controller = StreamController<Position>(
      onCancel: () async {
        cancels += 1;
        await Future<void>.delayed(const Duration(milliseconds: 1));
      },
    );
    return controller.stream;
  }
}

class _CompletingLocationService extends LocationService {
  @override
  Stream<Position> watchPosition({
    int distanceFilter = 30,
    Duration? interval,
  }) => const Stream<Position>.empty();
}
