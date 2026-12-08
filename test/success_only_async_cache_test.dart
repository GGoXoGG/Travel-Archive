import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/utils/success_only_async_cache.dart';

void main() {
  test('shares one in-flight load and retains a successful result', () async {
    final cache = SuccessOnlyAsyncCache<int>();
    final completer = Completer<int>();
    var loads = 0;

    Future<int> loader() {
      loads++;
      return completer.future;
    }

    final first = cache.load(loader);
    final second = cache.load(loader);
    expect(identical(first, second), isTrue);
    expect(loads, 1);

    completer.complete(7);
    expect(await first, 7);
    expect(await cache.load(loader), 7);
    expect(loads, 1);
  });

  test(
    'a failed load is not retained and the next call really retries',
    () async {
      final cache = SuccessOnlyAsyncCache<int>();
      var loads = 0;

      Future<int> loader() async {
        loads++;
        if (loads == 1) throw StateError('transient');
        return 9;
      }

      await expectLater(cache.load(loader), throwsStateError);
      expect(await cache.load(loader), 9);
      expect(loads, 2);
    },
  );

  test('clear forces a fresh successful load', () async {
    final cache = SuccessOnlyAsyncCache<int>();
    var value = 1;

    expect(await cache.load(() => value), 1);
    value = 2;
    expect(await cache.load(() => value), 1);

    cache.clear();
    expect(await cache.load(() => value), 2);
  });
}
