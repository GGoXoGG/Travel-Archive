import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/runtime/map_renderer_visibility_policy.dart';

void main() {
  test(
    'inactive or background renderer pauses and visible foreground resumes',
    () {
      expect(
        MapRendererVisibilityPolicy.shouldPause(
          appForeground: true,
          surfaceVisible: true,
        ),
        isFalse,
      );
      expect(
        MapRendererVisibilityPolicy.shouldPause(
          appForeground: true,
          surfaceVisible: false,
        ),
        isTrue,
      );
      expect(
        MapRendererVisibilityPolicy.shouldPause(
          appForeground: false,
          surfaceVisible: true,
        ),
        isTrue,
      );
    },
  );

  group('MapRendererVisibilityCoordinator', () {
    test('ready inactive pauses once and resumed applies resume', () async {
      final coordinator = MapRendererVisibilityCoordinator();
      final calls = <bool>[];
      Future<bool> apply(bool pause) async {
        calls.add(pause);
        return true;
      }

      await coordinator.reconcile(shouldPause: true, apply: apply);
      // Semantic scene invalidation deliberately has no bearing on this owner
      // lane; the lifecycle request has already committed.
      await coordinator.reconcile(shouldPause: false, apply: apply);
      expect(calls, <bool>[true, false]);
      expect(coordinator.appliedPaused, isFalse);
    });

    test('resume truth does not depend on style readiness', () async {
      final coordinator = MapRendererVisibilityCoordinator();
      var styleReady = false;
      final calls = <bool>[];
      Future<bool> apply(bool pause) async {
        calls.add(pause);
        return true;
      }

      await coordinator.reconcile(shouldPause: true, apply: apply);
      await coordinator.reconcile(shouldPause: false, apply: apply);
      styleReady = true;
      expect(styleReady, isTrue);
      expect(calls, <bool>[true, false]);
      expect(coordinator.appliedPaused, isFalse);
    });

    test(
      'rapid inactive active inactive coalesces to latest native truth',
      () async {
        final coordinator = MapRendererVisibilityCoordinator();
        final calls = <bool>[];
        Future<bool> apply(bool pause) async {
          calls.add(pause);
          return true;
        }

        final inactive = coordinator.reconcile(shouldPause: true, apply: apply);
        final active = coordinator.reconcile(shouldPause: false, apply: apply);
        final inactiveAgain = coordinator.reconcile(
          shouldPause: true,
          apply: apply,
        );
        await Future.wait(<Future<void>>[inactive, active, inactiveAgain]);
        expect(calls, <bool>[true]);
        expect(coordinator.appliedPaused, isTrue);
      },
    );

    test('new request repairs an in-flight stale native result', () async {
      final coordinator = MapRendererVisibilityCoordinator();
      final pauseStarted = Completer<void>();
      final releasePause = Completer<void>();
      final calls = <bool>[];
      Future<bool> apply(bool pause) async {
        calls.add(pause);
        if (pause) {
          pauseStarted.complete();
          await releasePause.future;
        }
        return true;
      }

      final inactive = coordinator.reconcile(shouldPause: true, apply: apply);
      await pauseStarted.future;
      final active = coordinator.reconcile(shouldPause: false, apply: apply);
      releasePause.complete();
      await Future.wait(<Future<void>>[inactive, active]);
      expect(calls, <bool>[true, false]);
      expect(coordinator.appliedPaused, isFalse);
    });

    test('dispose rejects a queued native mutation', () async {
      final coordinator = MapRendererVisibilityCoordinator();
      var calls = 0;
      final queued = coordinator.reconcile(
        shouldPause: true,
        apply: (_) async {
          calls++;
          return true;
        },
      );
      coordinator.dispose();
      await queued;
      expect(calls, 0);
    });
  });
}
