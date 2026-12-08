import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/navigation/app_route_contract.dart';
import 'package:travel_archive/app/navigation/navigation_transaction_coordinator.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/memory/application/create_memory_action.dart';
import 'package:travel_archive/features/memory/application/create_memory_entry_flow.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NavigationTransactionCoordinator', () {
    test(
      'suppresses overlapping mutations and releases after completion',
      () async {
        final coordinator = NavigationTransactionCoordinator();
        addTearDown(coordinator.dispose);
        final blocker = Completer<void>();
        var starts = 0;

        final first = coordinator.runExclusive<void>(
          key: 'first',
          operation: () async {
            starts++;
            await blocker.future;
          },
        );
        await Future<void>.delayed(Duration.zero);

        final second = await coordinator.runExclusive<void>(
          key: 'second',
          operation: () async {
            starts++;
          },
        );

        expect(second.executed, isFalse);
        expect(starts, 1);
        expect(coordinator.activeKey, 'first');

        blocker.complete();
        final firstResult = await first;
        expect(firstResult.executed, isTrue);
        expect(coordinator.isBusy, isFalse);
      },
    );

    test('releases ownership when an operation throws', () async {
      final coordinator = NavigationTransactionCoordinator();
      addTearDown(coordinator.dispose);

      await expectLater(
        coordinator.runExclusive<void>(
          key: 'failing',
          operation: () async => throw StateError('boom'),
        ),
        throwsStateError,
      );

      expect(coordinator.isBusy, isFalse);
      final recovery = await coordinator.runExclusive<void>(
        key: 'recovery',
        operation: () async {},
      );
      expect(recovery.executed, isTrue);
    });
  });

  testWidgets('create-memory chooser consumes rapid entry only once', (
    tester,
  ) async {
    late BuildContext routeContext;
    final transactions = NavigationTransactionCoordinator();
    addTearDown(transactions.dispose);
    const flow = CreateMemoryEntryFlow();
    final chooserResult = Completer<CreateMemoryAction?>();
    var chooserCalls = 0;
    final openedLocations = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            routeContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    Future<CreateMemoryAction?> chooser(BuildContext context) {
      chooserCalls++;
      return chooserResult.future;
    }

    final first = flow.launch(
      context: routeContext,
      transactions: transactions,
      showChooser: chooser,
      startRoute: (_, location) => openedLocations.add(location),
    );
    await tester.pump();

    final duplicate = await flow.launch(
      context: routeContext,
      transactions: transactions,
      showChooser: chooser,
      startRoute: (_, location) => openedLocations.add(location),
    );

    expect(duplicate, isFalse);
    expect(chooserCalls, 1);

    chooserResult.complete(CreateMemoryAction.manual);
    await tester.pump();
    await tester.pump();

    expect(await first, isTrue);
    expect(openedLocations, ['/create-memory']);
    expect(transactions.isBusy, isFalse);
  });

  testWidgets('visible back control submits one pop under rapid taps', (
    tester,
  ) async {
    final transactions = NavigationTransactionCoordinator();
    addTearDown(transactions.dispose);
    final navigatorKey = GlobalKey<NavigatorState>();
    var popCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.of(context)
                    .push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => AppNavigationTransactionScope(
                          coordinator: transactions,
                          child: const AppRouteContractScope(
                            contract: AppRouteContract.pushed(),
                            child: Scaffold(
                              body: Align(
                                alignment: Alignment.topLeft,
                                child: AppRouteLeadingButton(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                    .then((_) => popCount++);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final back = find.byType(AppRouteLeadingButton);
    expect(back, findsOneWidget);

    await tester.tap(back);
    await tester.tap(back, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(popCount, 1);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('visible back respects a PopScope veto', (tester) async {
    final transactions = NavigationTransactionCoordinator();
    addTearDown(transactions.dispose);
    var popAttempts = 0;
    bool? lastDidPop;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => AppNavigationTransactionScope(
                      coordinator: transactions,
                      child: AppRouteContractScope(
                        contract: const AppRouteContract.pushed(),
                        child: PopScope<void>(
                          canPop: false,
                          onPopInvokedWithResult: (didPop, _) {
                            popAttempts++;
                            lastDidPop = didPop;
                          },
                          child: const Scaffold(
                            body: Align(
                              alignment: Alignment.topLeft,
                              child: AppRouteLeadingButton(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('open-vetoed'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-vetoed'));
    await tester.pumpAndSettle();
    final back = find.byType(AppRouteLeadingButton);
    expect(back, findsOneWidget);

    await tester.tap(back);
    await tester.pumpAndSettle();

    expect(popAttempts, 1);
    expect(lastDidPop, isFalse);
    expect(find.byType(AppRouteLeadingButton), findsOneWidget);
    expect(find.text('open-vetoed'), findsNothing);
  });
}
