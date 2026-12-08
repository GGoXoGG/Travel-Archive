import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/core/map_camera_activity_gate.dart';

void main() {
  test('moving camera defers expensive update until trailing idle', () {
    fakeAsync((async) {
      final gate = MapCameraActivityGate(
        idleTrailingDelay: const Duration(milliseconds: 120),
      );

      gate.onCameraMove();

      expect(gate.isCameraMoving, isTrue);
      expect(gate.shouldDeferExpensiveUpdate(), isTrue);

      gate.onCameraIdle();
      expect(gate.consumeIdleFlushNeeded(), isFalse);
      async.elapse(const Duration(milliseconds: 119));
      expect(gate.consumeIdleFlushNeeded(), isFalse);
      async.elapse(const Duration(milliseconds: 1));

      expect(gate.isCameraMoving, isFalse);
      expect(gate.consumeIdleFlushNeeded(), isTrue);
      expect(gate.consumeIdleFlushNeeded(), isFalse);
    });
  });

  test('movement before trailing idle cancels the old flush', () {
    fakeAsync((async) {
      var callbacks = 0;
      final gate = MapCameraActivityGate(
        idleTrailingDelay: const Duration(milliseconds: 100),
      );
      gate.onCameraMove();
      gate.shouldDeferExpensiveUpdate();
      gate.onCameraIdle(onTrailingIdle: () => callbacks++);
      async.elapse(const Duration(milliseconds: 70));
      gate.onCameraMove();
      async.elapse(const Duration(milliseconds: 100));
      expect(callbacks, 0);
      expect(gate.consumeIdleFlushNeeded(), isFalse);

      gate.onCameraIdle(onTrailingIdle: () => callbacks++);
      async.elapse(const Duration(milliseconds: 100));
      expect(callbacks, 1);
      expect(gate.consumeIdleFlushNeeded(), isTrue);
    });
  });

  test('repeated move events count a burst without executing updates', () {
    final gate = MapCameraActivityGate();

    gate.onCameraMove();
    gate.onCameraMove();
    gate.onCameraMove();

    expect(gate.cameraMoveBurstCount, 1);
    expect(gate.shouldDeferExpensiveUpdate(), isTrue);
  });

  test('dispose clears pending work and timer', () {
    fakeAsync((async) {
      var callbacks = 0;
      final gate = MapCameraActivityGate();

      gate.onCameraMove();
      expect(gate.shouldDeferExpensiveUpdate(), isTrue);
      gate.onCameraIdle(onTrailingIdle: () => callbacks++);
      gate.dispose();
      async.elapse(const Duration(seconds: 1));

      expect(callbacks, 0);
      expect(gate.isCameraMoving, isFalse);
      expect(gate.consumeIdleFlushNeeded(), isFalse);
    });
  });
}
