import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/memories/presentation/memories_screen.dart';
import 'package:travel_archive/features/memories/application/archive_overview_provider.dart';
import 'package:travel_archive/features/memory/presentation/create_memory_sheet.dart';
import 'package:travel_archive/features/onboarding/presentation/onboarding_screen.dart';
import 'package:travel_archive/features/settings/presentation/about_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Archive exposes durable surfaces and excludes On This Day', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          archiveOverviewProvider.overrideWith(
            (ref) => Stream.value(
              const ArchiveOverview(memories: 0, photos: 0, trips: 0, books: 0),
            ),
          ),
        ],
        child: _localizedApp(
          home: const MemoriesScreen(),
          textScaler: const TextScaler.linear(2),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final copy = MemoryMapLocalizations.of(
      tester.element(find.byType(MemoriesScreen)),
    );
    expect(find.text(copy.memoriesTitle), findsOneWidget);
    expect(find.text(copy.memoriesFeedActionTitle), findsOneWidget);
    expect(find.text(copy.memoriesGalleryActionTitle), findsOneWidget);
    expect(find.text(copy.tripsLabel), findsOneWidget);
    expect(find.text(copy.homeTravelBooksTitle), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text(copy.statsTitle), findsOneWidget);
    expect(find.text(copy.onThisDayTitle), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('create flow exposes exactly photos and place tasks', (
    tester,
  ) async {
    CreateMemoryAction? result;
    await tester.pumpWidget(
      _localizedApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async {
                  result = await showCreateMemorySheet(context);
                },
                child: const Text('OPEN_CREATE'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OPEN_CREATE'));
    await tester.pumpAndSettle();
    expect(find.text('Create a memory'), findsOneWidget);
    expect(find.text('Create from photos'), findsOneWidget);
    expect(find.text('Search'), findsNothing);
    expect(find.text('Nearby'), findsNothing);
    expect(find.text('Explore'), findsNothing);

    await tester.tap(find.text('Add memory'));
    await tester.pumpAndSettle();
    expect(result, CreateMemoryAction.manual);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Onboarding explore is a primary action leading to Home', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final prefs = await SharedPreferences.getInstance();
    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (_, _) => const OnboardingScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('HOME_TARGET')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          locale: const Locale('en'),
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PageView), findsNothing);
    expect(find.text('Start with my photos'), findsNothing);
    expect(find.byKey(const ValueKey('tour-title-0')), findsOneWidget);
    await tester.ensureVisible(find.text('Explore for now'));
    await tester.tap(find.text('Explore for now'));
    await tester.pumpAndSettle();

    expect(find.text('HOME_TARGET'), findsOneWidget);
    expect(prefs.getBool('has_seen_onboarding'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('About explains offline ownership, storage and backups', (
    tester,
  ) async {
    await tester.pumpWidget(_localizedApp(home: const AboutScreen()));
    await tester.pumpAndSettle();

    final copy = MemoryMapLocalizations.of(
      tester.element(find.byType(AboutScreen)),
    );
    expect(find.text(copy.aboutTitle), findsOneWidget);
    expect(find.text(copy.aboutHeroTitle), findsOneWidget);
    expect(find.text(copy.aboutNoAccountTitle), findsOneWidget);
    expect(find.text(copy.aboutNoTrackingTitle), findsOneWidget);
    expect(find.text(copy.aboutOfflineFirstTitle), findsOneWidget);
    expect(find.text(copy.aboutDataStorageTitle), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(copy.aboutPrivacyPolicy),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(copy.aboutPrivacyPolicy), findsOneWidget);
    expect(find.text(copy.aboutWebsite), findsOneWidget);
    expect(find.text(copy.aboutPrivacyRequests), findsOneWidget);
    expect(find.text(copy.aboutOpenSourceLicenses), findsOneWidget);
    expect(find.text(copy.aboutSupport), findsOneWidget);
    final privacyAction = tester.widget<ListTile>(
      find.ancestor(
        of: find.text(copy.aboutPrivacyPolicy),
        matching: find.byType(ListTile),
      ),
    );
    expect(privacyAction.onTap, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('About remains usable across target viewports and text scales', (
    tester,
  ) async {
    final cases = <({Size size, ThemeMode mode, TextScaler scaler, bool rtl})>[
      (
        size: const Size(360, 800),
        mode: ThemeMode.light,
        scaler: TextScaler.noScaling,
        rtl: false,
      ),
      (
        size: const Size(430, 932),
        mode: ThemeMode.dark,
        scaler: const TextScaler.linear(2),
        rtl: true,
      ),
      (
        size: const Size(800, 1280),
        mode: ThemeMode.light,
        scaler: TextScaler.noScaling,
        rtl: false,
      ),
    ];

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    tester.view.devicePixelRatio = 1;

    for (final testCase in cases) {
      tester.view.physicalSize = testCase.size;
      await tester.pumpWidget(
        _localizedApp(
          home: const AboutScreen(),
          textScaler: testCase.scaler,
          themeMode: testCase.mode,
          textDirection: testCase.rtl ? TextDirection.rtl : TextDirection.ltr,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          MemoryMapLocalizations.of(
            tester.element(find.byType(AboutScreen)),
          ).aboutHeroTitle,
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text(
          MemoryMapLocalizations.of(
            tester.element(find.byType(AboutScreen)),
          ).aboutSupport,
        ),
        600,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
          MemoryMapLocalizations.of(
            tester.element(find.byType(AboutScreen)),
          ).aboutSupport,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });
}

Widget _localizedApp({
  required Widget home,
  TextScaler textScaler = TextScaler.noScaling,
  ThemeMode themeMode = ThemeMode.light,
  TextDirection? textDirection,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: themeMode,
    locale: const Locale('en'),
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    builder: (context, child) => Directionality(
      textDirection: textDirection ?? Directionality.of(context),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
    ),
    home: home,
  );
}
