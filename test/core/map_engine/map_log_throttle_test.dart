import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/performance/map_log_throttle.dart';

void main() {
  group('MapLogThrottle', () {
    late DateTime now;
    late MapLogThrottle throttle;

    setUp(() {
      now = DateTime(2026, 1, 1, 12);
      throttle = MapLogThrottle(now: () => now);
    });

    test('first event is allowed immediately', () {
      final decision = throttle.check('hot');

      expect(decision.shouldLog, isTrue);
      expect(decision.suppressedSinceLastLog, 0);
      expect(decision.totalSuppressed, 0);
      expect(decision.now, now);
    });

    test('repeated event is suppressed before interval expires', () {
      throttle.check('hot');

      final decision = throttle.check('hot');

      expect(decision.shouldLog, isFalse);
      expect(decision.suppressedSinceLastLog, 1);
      expect(decision.totalSuppressed, 1);
    });

    test('interval expiry allows logging with suppressed count', () {
      throttle.check('hot');
      throttle.check('hot');
      throttle.check('hot');

      now = now.add(const Duration(seconds: 10));
      final decision = throttle.check('hot');

      expect(decision.shouldLog, isTrue);
      expect(decision.suppressedSinceLastLog, 2);
      expect(decision.totalSuppressed, 2);
    });

    test('suppressed and total counts aggregate independently per key', () {
      throttle.check('hot');
      throttle.check('hot');
      throttle.check('other');
      throttle.check('other');
      throttle.check('hot');

      now = now.add(const Duration(seconds: 10));
      final hot = throttle.check('hot');
      final other = throttle.check('other');

      expect(hot.suppressedSinceLastLog, 2);
      expect(hot.totalSuppressed, 2);
      expect(other.suppressedSinceLastLog, 1);
      expect(other.totalSuppressed, 1);
    });

    test('reset one key leaves other keys intact', () {
      throttle.check('hot');
      throttle.check('hot');
      throttle.check('other');
      throttle.check('other');

      throttle.reset('hot');
      final hot = throttle.check('hot');
      now = now.add(const Duration(seconds: 10));
      final other = throttle.check('other');

      expect(hot.shouldLog, isTrue);
      expect(hot.totalSuppressed, 0);
      expect(other.suppressedSinceLastLog, 1);
      expect(other.totalSuppressed, 1);
    });

    test('reset all keys clears every count', () {
      throttle.check('hot');
      throttle.check('hot');
      throttle.check('other');
      throttle.check('other');

      throttle.reset();

      expect(throttle.check('hot').totalSuppressed, 0);
      expect(throttle.check('other').totalSuppressed, 0);
    });

    test('custom interval overrides default interval', () {
      throttle.check('hot', interval: const Duration(seconds: 2));
      now = now.add(const Duration(seconds: 3));

      final decision = throttle.check(
        'hot',
        interval: const Duration(seconds: 2),
      );

      expect(decision.shouldLog, isTrue);
    });

    test('shouldLog delegates to check and updates suppression state', () {
      expect(throttle.shouldLog('hot'), isTrue);
      expect(throttle.shouldLog('hot'), isFalse);

      now = now.add(const Duration(seconds: 10));
      final decision = throttle.check('hot');

      expect(decision.shouldLog, isTrue);
      expect(decision.suppressedSinceLastLog, 1);
    });
  });
}
