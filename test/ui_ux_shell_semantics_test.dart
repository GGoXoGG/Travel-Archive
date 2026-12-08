import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/bottom_nav_shell.dart';
import 'package:travel_archive/app/navigation/navigation_transaction_coordinator.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('wide German rail keyboard and hinge scale $scale', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final router = _router();
      final transactions = NavigationTransactionCoordinator();
      addTearDown(router.dispose);
      addTearDown(transactions.dispose);
      tester.view.physicalSize = const Size(841, 701);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            locale: const Locale('de'),
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            builder: (context, child) => AppNavigationTransactionScope(
              coordinator: transactions,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  displayFeatures: const [
                    ui.DisplayFeature(
                      bounds: Rect.fromLTWH(410, 0, 21, 701),
                      type: ui.DisplayFeatureType.hinge,
                      state: ui.DisplayFeatureState.postureFlat,
                    ),
                  ],
                ),
                child: child!,
              ),
            ),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rail = find.byKey(const ValueKey('side-navigation-rail'));
      expect(rail, findsOneWidget);
      expect(tester.getRect(rail).right, lessThanOrEqualTo(410));
      final buttons = find.descendant(
        of: rail,
        matching: find.byType(TextButton),
      );
      expect(buttons, findsNWidgets(4));
      for (var i = 0; i < 4; i++) {
        await tester.ensureVisible(buttons.at(i));
        expect(tester.getSize(buttons.at(i)).height, greaterThanOrEqualTo(48));
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      expect(FocusManager.instance.primaryFocus, isNotNull);
      await tester.tap(buttons.at(2));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/memories');
      expect(tester.takeException(), isNull);
    });
  }

  for (final scale in [1.0, 1.3, 1.5, 1.6, 2.0]) {
    testWidgets('bottom navigation remains usable at ${scale}x text', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final router = _router();
      final navigationTransactions = NavigationTransactionCoordinator();
      addTearDown(router.dispose);
      addTearDown(navigationTransactions.dispose);

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            locale: const Locale('en'),
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            builder: (context, child) => AppNavigationTransactionScope(
              coordinator: navigationTransactions,
              child: MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
            ),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Home'), findsOneWidget);
      expect(find.bySemanticsLabel('Atlas'), findsOneWidget);
      expect(find.bySemanticsLabel('Archive'), findsOneWidget);
      expect(find.bySemanticsLabel('Nearby'), findsOneWidget);
      expect(find.bySemanticsLabel('Create a memory'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('short landscape shell stays compact at ${scale}x text', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final router = _router();
      final navigationTransactions = NavigationTransactionCoordinator();
      addTearDown(router.dispose);
      addTearDown(navigationTransactions.dispose);

      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            locale: const Locale('en'),
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            builder: (context, child) => AppNavigationTransactionScope(
              coordinator: navigationTransactions,
              child: MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
            ),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final navigation = find.byKey(
        const ValueKey('bottom-navigation-surface'),
      );
      final expectedHeight = scale >= 2
          ? 96.0
          : scale >= 1.5
          ? 88.0
          : 56.0;
      expect(tester.getSize(navigation).height, expectedHeight);
      expect(find.byKey(const ValueKey('bottom-nav-label-0')), findsOneWidget);
      expect(find.bySemanticsLabel('Home'), findsOneWidget);
      expect(find.bySemanticsLabel('Atlas'), findsOneWidget);
      expect(find.bySemanticsLabel('Archive'), findsOneWidget);
      expect(find.bySemanticsLabel('Nearby'), findsOneWidget);
      expect(find.bySemanticsLabel('Create a memory'), findsOneWidget);

      final navigationRect = tester.getRect(navigation);
      final createRect = tester.getRect(
        find.bySemanticsLabel('Create a memory'),
      );
      expect(createRect.top, greaterThanOrEqualTo(navigationRect.top));
      expect(createRect.bottom, lessThanOrEqualTo(navigationRect.bottom));
      expect(tester.takeException(), isNull);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'Nearby embeds create while Home retains its projected action at ${scale}x',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final router = _router(initialLocation: '/nearby');
        final navigationTransactions = NavigationTransactionCoordinator();
        addTearDown(router.dispose);
        addTearDown(navigationTransactions.dispose);

        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              locale: const Locale('en'),
              localizationsDelegates:
                  MemoryMapLocalizations.localizationsDelegates,
              supportedLocales: MemoryMapLocalizations.supportedLocales,
              builder: (context, child) => AppNavigationTransactionScope(
                coordinator: navigationTransactions,
                child: MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
              ),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final navigationRect = tester.getRect(
          find.byKey(const ValueKey('bottom-navigation-surface')),
        );
        final nearbyLabel = find.byKey(const ValueKey('bottom-nav-label-3'));
        expect(nearbyLabel, findsOneWidget);
        final nearbyLabelRect = tester.getRect(nearbyLabel);
        expect(nearbyLabelRect.top, greaterThanOrEqualTo(navigationRect.top));
        expect(
          nearbyLabelRect.bottom,
          lessThanOrEqualTo(navigationRect.bottom),
        );
        final nearbyCreateRect = tester.getRect(
          find.bySemanticsLabel('Create a memory'),
        );
        expect(
          nearbyCreateRect.center.dx,
          moreOrLessEquals(navigationRect.center.dx),
        );
        expect(
          nearbyCreateRect.bottom,
          lessThanOrEqualTo(navigationRect.bottom),
        );

        router.go('/home');
        await tester.pumpAndSettle();
        final homeCreateRect = tester.getRect(
          find.bySemanticsLabel('Create a memory'),
        );
        expect(homeCreateRect.size, nearbyCreateRect.size);
        expect(homeCreateRect.center.dx, nearbyCreateRect.center.dx);
        expect(homeCreateRect.top, lessThan(nearbyCreateRect.top));
      },
    );
  }

  testWidgets(
    'four destinations and center create action have distinct semantics',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final router = _router();
      final navigationTransactions = NavigationTransactionCoordinator();
      addTearDown(router.dispose);
      addTearDown(navigationTransactions.dispose);

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            locale: const Locale('en'),
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            builder: (context, child) => AppNavigationTransactionScope(
              coordinator: navigationTransactions,
              child: MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
            ),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Home'), findsOneWidget);
      expect(find.bySemanticsLabel('Atlas'), findsOneWidget);
      expect(find.bySemanticsLabel('Archive'), findsOneWidget);
      expect(find.bySemanticsLabel('Nearby'), findsOneWidget);
      expect(find.bySemanticsLabel('Create a memory'), findsOneWidget);
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);

      final createNode = tester.getSemantics(
        find.bySemanticsLabel('Create a memory'),
      );
      expect(createNode.flagsCollection.isButton, isTrue);
      expect(createNode.flagsCollection.isSelected, isNot(ui.Tristate.isTrue));
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel('Create a memory'));
      await tester.pumpAndSettle();

      expect(find.text('Create from photos'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/home');

      // At 200% text the sheet can occupy the full viewport, leaving no stable
      // barrier coordinate. Exercise the same dismissible route contract via
      // the platform back action before testing shell navigation.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Atlas'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/atlas');
      expect(find.byIcon(Icons.public_rounded), findsOneWidget);

      semantics.dispose();
    },
  );
  testWidgets(
    'adaptive shell retains branch element through window transitions',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final router = _router(initialLocation: '/memories');
      final transactions = NavigationTransactionCoordinator();
      addTearDown(router.dispose);
      addTearDown(transactions.dispose);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(599, 900);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            builder: (context, child) => AppNavigationTransactionScope(
              coordinator: transactions,
              child: child!,
            ),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final retained = tester.element(find.text('memories-screen'));
      for (final size in const [
        Size(599, 900),
        Size(600, 900),
        Size(599, 900),
        Size(850, 392),
        Size(1374, 866),
        Size(430, 932),
        Size(932, 430),
        Size(430, 932),
        Size(820, 1180),
        Size(1180, 820),
        Size(820, 1180),
        Size(839, 900),
        Size(840, 900),
        Size(839, 900),
        Size(1199, 900),
        Size(1200, 900),
        Size(1199, 900),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final rail = size.width >= 600 && size.height >= 480;
        expect(
          find.byKey(const ValueKey('side-navigation-rail')),
          rail ? findsOneWidget : findsNothing,
        );
        expect(
          find.byKey(const ValueKey('bottom-navigation-surface')),
          rail ? findsNothing : findsOneWidget,
        );
        expect(tester.element(find.text('memories-screen')), same(retained));
        expect(router.routeInformationProvider.value.uri.path, '/memories');
        expect(tester.takeException(), isNull);
      }
    },
  );
}

GoRouter _router({String initialLocation = '/home'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return BottomNavShell(navigationShell: navigationShell);
        },
        branches: [
          _branch('/home', 'home-screen'),
          _branch('/atlas', 'atlas-screen'),
          _branch('/memories', 'memories-screen'),
          _branch('/nearby', 'nearby-screen'),
        ],
      ),
      GoRoute(
        path: '/import',
        builder: (_, _) => const Scaffold(body: Text('import-screen')),
      ),
      GoRoute(
        path: '/search',
        builder: (_, _) => const Scaffold(body: Text('search-screen')),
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
