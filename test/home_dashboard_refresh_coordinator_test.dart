import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/session_service.dart';
import 'package:travel_archive/features/home/application/home_dashboard_refresh_coordinator.dart';

void main() {
  group('HomeDashboardRefreshCoordinator', () {
    test('coalesces passive triggers while a load is in flight', () async {
      final coordinator = HomeDashboardRefreshCoordinator();
      final completer = Completer<void>();
      var loadCount = 0;

      final first = coordinator.run(
        trigger: HomeDashboardRefreshTrigger.passive,
        load: () {
          loadCount++;
          return completer.future;
        },
      );
      final second = coordinator.run(
        trigger: HomeDashboardRefreshTrigger.passive,
        load: () {
          loadCount++;
          return Future<void>.value();
        },
      );

      expect(identical(first, second), isTrue);
      expect(loadCount, 1);

      completer.complete();
      await first;
      await second;
    });

    test(
      'debounces passive triggers shortly after a successful load',
      () async {
        var now = DateTime.utc(2026, 7, 3, 12);
        final coordinator = HomeDashboardRefreshCoordinator(
          now: () => now,
          passiveDebounceWindow: const Duration(seconds: 2),
        );
        var loadCount = 0;

        await coordinator.run(
          trigger: HomeDashboardRefreshTrigger.initial,
          load: () async => loadCount++,
        );
        await coordinator.run(
          trigger: HomeDashboardRefreshTrigger.passive,
          load: () async => loadCount++,
        );

        expect(loadCount, 1);

        now = now.add(const Duration(seconds: 3));
        await coordinator.run(
          trigger: HomeDashboardRefreshTrigger.passive,
          load: () async => loadCount++,
        );

        expect(loadCount, 2);
      },
    );

    test('never time-debounces source-of-truth data changes', () async {
      final coordinator = HomeDashboardRefreshCoordinator(
        dataChangedDebounceWindow: const Duration(seconds: 6),
      );
      var loadCount = 0;

      await coordinator.run(
        trigger: HomeDashboardRefreshTrigger.initial,
        load: () async => loadCount++,
      );
      await coordinator.run(
        trigger: HomeDashboardRefreshTrigger.dataChanged,
        load: () async => loadCount++,
      );

      expect(loadCount, 2);
    });

    test(
      'queues one trailing load for a mutation during an older load',
      () async {
        final coordinator = HomeDashboardRefreshCoordinator();
        final firstLoad = Completer<void>();
        var loadCount = 0;

        final initial = coordinator.run(
          trigger: HomeDashboardRefreshTrigger.initial,
          load: () {
            loadCount++;
            return firstLoad.future;
          },
        );
        final changed = coordinator.run(
          trigger: HomeDashboardRefreshTrigger.dataChanged,
          load: () async => loadCount++,
        );

        expect(identical(initial, changed), isTrue);
        expect(loadCount, 1);

        firstLoad.complete();
        await initial;

        expect(loadCount, 2);
      },
    );

    test('manual refresh bypasses recent passive debounce', () async {
      var now = DateTime.utc(2026, 7, 3, 12);
      final coordinator = HomeDashboardRefreshCoordinator(
        now: () => now,
        passiveDebounceWindow: const Duration(seconds: 2),
      );
      var loadCount = 0;

      await coordinator.run(
        trigger: HomeDashboardRefreshTrigger.initial,
        load: () async => loadCount++,
      );
      now = now.add(const Duration(milliseconds: 100));
      await coordinator.run(
        trigger: HomeDashboardRefreshTrigger.manual,
        load: () async => loadCount++,
      );

      expect(loadCount, 2);
    });

    test(
      'manual refresh joins in-flight work and queues one latest load',
      () async {
        final coordinator = HomeDashboardRefreshCoordinator();
        final completer = Completer<void>();
        var loadCount = 0;

        final passive = coordinator.run(
          trigger: HomeDashboardRefreshTrigger.passive,
          load: () {
            loadCount++;
            return completer.future;
          },
        );
        final manual = coordinator.run(
          trigger: HomeDashboardRefreshTrigger.manual,
          load: () async => loadCount++,
        );

        expect(identical(passive, manual), isTrue);
        expect(loadCount, 1);

        completer.complete();
        await passive;
        await manual;
        expect(loadCount, 2);
      },
    );
  });

  group('HomeContinueCardHydrationGate', () {
    test('skips unchanged session signature after first hydration', () {
      final gate = HomeContinueCardHydrationGate();
      final session = _session(lastPlaceId: 'ankara');

      expect(gate.shouldHydrate(session), isTrue);

      gate.markHydrated(session);

      expect(gate.shouldHydrate(session), isFalse);
      expect(gate.shouldHydrate(session, force: true), isTrue);
    });

    test('ignores tab and timestamp-only continue-card session changes', () {
      final gate = HomeContinueCardHydrationGate();

      gate.markHydrated(_session(lastPlaceId: 'ankara'));

      expect(
        gate.shouldHydrate(
          _session(
            lastActiveTab: 'globe',
            lastPlaceId: 'ankara',
            updatedAt: 43,
          ),
        ),
        isFalse,
      );
    });

    test('hydrates again when continue-card target signature changes', () {
      final gate = HomeContinueCardHydrationGate();

      gate.markHydrated(_session(lastPlaceId: 'ankara'));

      expect(gate.shouldHydrate(_session(lastPlaceId: 'istanbul')), isTrue);
      expect(
        gate.shouldHydrate(_session(lastOpenedMemoryId: 'memory-2')),
        isTrue,
      );
      expect(gate.shouldHydrate(_session(hasDraftMemory: true)), isTrue);
    });
  });
}

AppSession _session({
  String lastActiveTab = 'home',
  String? lastCountryId = 'TR',
  String? lastPlaceId,
  String? lastOpenedMemoryId,
  bool hasDraftMemory = false,
  int updatedAt = 42,
}) {
  return AppSession(
    lastActiveTab: lastActiveTab,
    lastCountryId: lastCountryId,
    lastPlaceId: lastPlaceId,
    lastOpenedMemoryId: lastOpenedMemoryId,
    hasDraftMemory: hasDraftMemory,
    updatedAt: updatedAt,
  );
}
