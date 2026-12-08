import 'dart:async';
import 'package:drift/native.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/entity_providers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/bottom_nav_shell.dart';
import 'package:travel_archive/app/navigation/app_route_contract.dart';
import 'package:travel_archive/app/navigation/navigation_transaction_coordinator.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/widgets/app_state_widgets.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';
import 'package:travel_archive/features/memory/presentation/create_memory_sheet.dart';
import 'package:travel_archive/features/memory/presentation/quick_memory_hub_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'leaving the place-first hub preserves shell navigator keys on branch switches',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final router = _quickMemoryRouter();
      final transactions = NavigationTransactionCoordinator();
      addTearDown(router.dispose);
      addTearDown(transactions.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            allCountriesProvider.overrideWith((ref) async => []),
          ],
          child: _localizedRouterApp(
            router: router,
            transactions: transactions,
          ),
        ),
      );
      unawaited(router.push<void>('/quick-memory'));
      await tester.pumpAndSettle();
      expect(find.byType(QuickMemoryHubScreen), findsOneWidget);

      final nearbyHubContext = tester.element(
        find.byType(QuickMemoryHubScreen),
      );
      final firstSwitch = transactions.goOnce(nearbyHubContext, '/nearby');
      final duplicateSwitch = transactions.goOnce(nearbyHubContext, '/nearby');
      await tester.pumpAndSettle();
      await Future.wait([firstSwitch, duplicateSwitch]);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/nearby');
      expect(find.text('nearby-branch'), findsOneWidget);
      expect(tester.takeException(), isNull);

      router.go('/home');
      await tester.pumpAndSettle();
      unawaited(router.push<void>('/quick-memory'));
      await tester.pumpAndSettle();

      final globeHubContext = tester.element(find.byType(QuickMemoryHubScreen));
      final firstGlobeSwitch = transactions.goOnce(globeHubContext, '/globe');
      final duplicateGlobeSwitch = transactions.goOnce(
        globeHubContext,
        '/globe',
      );
      await tester.pumpAndSettle();
      await Future.wait([firstGlobeSwitch, duplicateGlobeSwitch]);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/globe');
      expect(find.text('globe-branch'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('pushed page pops before non-home shell branch returns to Home', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final router = _backOwnershipRouter();
    final transactions = NavigationTransactionCoordinator();
    addTearDown(router.dispose);
    addTearDown(transactions.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: _localizedRouterApp(router: router, transactions: transactions),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/memories');

    unawaited(router.push<void>('/detail'));
    await tester.pumpAndSettle();
    expect(find.text('pushed-detail'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/memories');
    expect(find.text('memories-branch'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/home');
    expect(find.text('home-branch'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'directly opened nested route falls back only after the pop bubbles',
    (tester) async {
      final transactions = NavigationTransactionCoordinator();
      final router = GoRouter(
        initialLocation: '/detail',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('home-fallback')),
          ),
          GoRoute(
            path: '/detail',
            builder: (_, _) => const AppRouteContractScope(
              contract: AppRouteContract.pushed(fallbackLocation: '/home'),
              child: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: AppRouteLeadingButton(),
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      addTearDown(transactions.dispose);

      await tester.pumpWidget(
        _localizedRouterApp(router: router, transactions: transactions),
      );
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/detail');

      await tester.tap(find.byType(AppRouteLeadingButton));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.text('home-fallback'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('vetoed deep-link pop never triggers the fallback location', (
    tester,
  ) async {
    final transactions = NavigationTransactionCoordinator();
    var vetoObserved = false;
    final router = GoRouter(
      initialLocation: '/edit',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('home-fallback')),
        ),
        GoRoute(
          path: '/edit',
          builder: (_, _) => AppRouteContractScope(
            contract: const AppRouteContract.pushed(fallbackLocation: '/home'),
            child: PopScope<Object?>(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                vetoObserved = !didPop;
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
      ],
    );
    addTearDown(router.dispose);
    addTearDown(transactions.dispose);

    await tester.pumpWidget(
      _localizedRouterApp(router: router, transactions: transactions),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppRouteLeadingButton));
    await tester.pumpAndSettle();

    expect(vetoObserved, isTrue);
    expect(router.routeInformationProvider.value.uri.path, '/edit');
    expect(find.text('home-fallback'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'late leading-button callback after route deactivation is ignored safely',
    (tester) async {
      final transactions = NavigationTransactionCoordinator();
      final router = GoRouter(
        initialLocation: '/detail',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('safe-home')),
          ),
          GoRoute(
            path: '/detail',
            builder: (_, _) => const AppRouteContractScope(
              contract: AppRouteContract.pushed(fallbackLocation: '/home'),
              child: Scaffold(body: AppRouteLeadingButton()),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      addTearDown(transactions.dispose);

      await tester.pumpWidget(
        _localizedRouterApp(router: router, transactions: transactions),
      );
      await tester.pumpAndSettle();
      final resolvedButton = tester.widget<EditorialIconButton>(
        find.byType(EditorialIconButton),
      );
      final lateCallback = resolvedButton.onPressed;

      router.go('/home');
      await tester.pumpAndSettle();
      expect(find.text('safe-home'), findsOneWidget);

      lateCallback?.call();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.text('safe-home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'feedback invoked with a removed route context never looks up deactivated ancestors',
    (tester) async {
      late BuildContext detailContext;
      final transactions = NavigationTransactionCoordinator();
      final router = GoRouter(
        initialLocation: '/detail',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('feedback-home')),
          ),
          GoRoute(
            path: '/detail',
            builder: (_, _) => Builder(
              builder: (context) {
                detailContext = context;
                return const Scaffold(body: Text('feedback-detail'));
              },
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      addTearDown(transactions.dispose);

      await tester.pumpWidget(
        _localizedRouterApp(router: router, transactions: transactions),
      );
      await tester.pumpAndSettle();
      router.go('/home');
      await tester.pump();

      AppFeedback.showStatus(
        detailContext,
        kind: AppFeedbackKind.error,
        title: 'late feedback',
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.text('feedback-home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'leading and system back in the same frame perform at most one route pop',
    (tester) async {
      final transactions = NavigationTransactionCoordinator();
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('race-home')),
          ),
          GoRoute(
            path: '/detail',
            builder: (_, _) => const AppRouteContractScope(
              contract: AppRouteContract.pushed(fallbackLocation: '/home'),
              child: Scaffold(body: AppRouteLeadingButton()),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      addTearDown(transactions.dispose);

      await tester.pumpWidget(
        _localizedRouterApp(router: router, transactions: transactions),
      );
      unawaited(router.push<void>('/detail'));
      await tester.pumpAndSettle();

      final button = tester.widget<EditorialIconButton>(
        find.byType(EditorialIconButton),
      );
      button.onPressed?.call();
      unawaited(tester.binding.handlePopRoute());
      await tester.pump();
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.text('race-home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('create chooser commits only the first rapid selection', (
    tester,
  ) async {
    CreateMemoryAction? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
        supportedLocales: MemoryMapLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  selected = await showCreateMemorySheet(context);
                },
                child: const Text('open-chooser'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-chooser'));
    await tester.pumpAndSettle();

    final placeAction = find.text('Add memory');
    expect(placeAction, findsOneWidget);
    await tester.tap(placeAction);
    await tester.tap(placeAction, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(selected, CreateMemoryAction.manual);
    expect(tester.takeException(), isNull);
  });
}

Widget _localizedRouterApp({
  required GoRouter router,
  required NavigationTransactionCoordinator transactions,
}) {
  return MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    locale: const Locale('en'),
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    builder: (context, child) => AppNavigationTransactionScope(
      coordinator: transactions,
      child: child ?? const SizedBox.shrink(),
    ),
    routerConfig: router,
  );
}

GoRouter _quickMemoryRouter() {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            Scaffold(body: navigationShell),
        branches: [
          _branch('/home', 'home-branch'),
          _branch('/globe', 'globe-branch'),
          _branch('/memories', 'memories-branch'),
          _branch('/nearby', 'nearby-branch'),
        ],
      ),
      GoRoute(
        path: '/quick-memory',
        builder: (_, _) => const QuickMemoryHubScreen(),
      ),
      GoRoute(
        path: '/import',
        builder: (_, _) => const Scaffold(body: Text('import-page')),
      ),
      GoRoute(
        path: '/search',
        builder: (_, _) => const Scaffold(body: Text('search-page')),
      ),
    ],
  );
}

GoRouter _backOwnershipRouter() {
  return GoRouter(
    initialLocation: '/memories',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            BottomNavShell(navigationShell: navigationShell),
        branches: [
          _branch('/home', 'home-branch'),
          _branch('/globe', 'globe-branch'),
          _branch('/memories', 'memories-branch'),
          _branch('/nearby', 'nearby-branch'),
        ],
      ),
      GoRoute(
        path: '/detail',
        builder: (_, _) => const Scaffold(body: Text('pushed-detail')),
      ),
      GoRoute(
        path: '/import',
        builder: (_, _) => const Scaffold(body: Text('import-page')),
      ),
      GoRoute(
        path: '/quick-memory',
        builder: (_, _) => const QuickMemoryHubScreen(),
      ),
    ],
  );
}

StatefulShellBranch _branch(String path, String label) {
  return StatefulShellBranch(
    routes: [
      GoRoute(
        path: path,
        builder: (_, _) => Scaffold(body: Center(child: Text(label))),
      ),
    ],
  );
}
