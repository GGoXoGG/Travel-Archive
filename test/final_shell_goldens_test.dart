import 'dart:ui' as ui;
import 'package:travel_archive/app/design/app_display_regions.dart';
import 'package:travel_archive/features/trips/presentation/trip_detail_screen.dart';
import 'package:travel_archive/features/home/presentation/backup_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/bottom_nav_shell.dart';
import 'package:travel_archive/app/navigation/navigation_transaction_coordinator.dart';
import 'package:travel_archive/features/stats/presentation/stats_screen.dart';
import 'package:travel_archive/features/settings/presentation/settings_screen.dart';
import 'package:travel_archive/features/search/presentation/search_screen.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/home/presentation/home_screen.dart';
import 'package:travel_archive/features/memories/presentation/memories_screen.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/vnext_geo_package_fixture.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUp(() {
    final original = MapLibrePlatform.createInstance;
    MapLibrePlatform.createInstance = () => _GoldenMapPlatform();
    addTearDown(() => MapLibrePlatform.createInstance = original);
  });
  testWidgets('Final production shell wide goldens', (tester) async {
    await tester.runAsync(() async {
      for (final font in {
        'Roboto': 'assets/fonts/inter-regular.ttf',
        'Ahem': 'assets/fonts/inter-regular.ttf',
        'Inter': 'assets/fonts/inter-regular.ttf',
        'NotoSerifDisplay': 'assets/fonts/noto-serif-display-regular.ttf',
      }.entries) {
        final loader = FontLoader(font.key)
          ..addFont(rootBundle.load(font.value));
        await loader.load();
      }
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    await _seedMemory(db);
    await _seedTravelBookProject(db);
    final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
    addTearDown(geo.close);
    await _setViewport(tester, const Size(1374, 866));
    for (final entry in <String, Widget>{
      'home': const HomeScreen(initialSmartCardRotationSeed: 0),
      'archive': const MemoriesScreen(),
      'stats': const StatsScreen(),
      'settings': const SettingsScreen(),
      'search': const SearchScreen(),
      'nearby': const NearbyScreen(),
    }.entries) {
      await tester.pumpWidget(
        _app(db: db, prefs: prefs, home: entry.value, geo: geo),
      );
      await _pumpAdaptiveFrames(tester);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const ValueKey('screen-golden')),
        matchesGoldenFile('goldens/final_shell_${entry.key}_1374x866.png'),
      );
      await _disposeWidgetTree(tester);
    }
  });
  testWidgets(
    'Archive Trip and Backup retain real route and scroll state through posture',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final prefs = await SharedPreferences.getInstance();
      await db
          .into(db.trips)
          .insert(
            TripsCompanion.insert(
              id: 'trip-1',
              title: 'Retained journey',
              createdAt: 1,
            ),
          );
      await _seedMemory(db);
      final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
      addTearDown(geo.close);
      await _setViewport(tester, const Size(1374, 866));
      addTearDown(tester.view.resetDisplayFeatures);
      await tester.pumpWidget(
        _app(db: db, prefs: prefs, home: const HomeScreen(), geo: geo),
      );
      await _pumpAdaptiveFrames(tester);
      addTearDown(() => _disposeWidgetTree(tester));
      final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
      router.go('/memories');
      await _pumpAdaptiveFrames(tester);
      final archiveScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(MemoriesScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      router.push('/trip/trip-1');
      await _pumpAdaptiveFrames(tester);
      final tripState = tester.state(find.byType(TripDetailScreen));
      for (final size in [
        const Size(393, 852),
        const Size(841, 701),
        const Size(701, 841),
        const Size(1374, 866),
      ]) {
        tester.view.physicalSize = size;
        tester.view.displayFeatures = size.width == 841
            ? const [
                ui.DisplayFeature(
                  bounds: Rect.fromLTWH(410, 0, 21, 701),
                  type: ui.DisplayFeatureType.hinge,
                  state: ui.DisplayFeatureState.postureHalfOpened,
                ),
              ]
            : [];
        await _pumpAdaptiveFrames(tester);
        expect(
          GoRouterState.of(
            tester.element(find.byType(TripDetailScreen)),
          ).uri.path,
          '/trip/trip-1',
        );
        expect(tester.state(find.byType(TripDetailScreen)), same(tripState));
        expect(
          tester
              .widget<StatefulNavigationShell>(
                find.byType(StatefulNavigationShell, skipOffstage: false),
              )
              .currentIndex,
          2,
        );
        expect(tester.takeException(), isNull);
      }
      router.pop();
      await _pumpAdaptiveFrames(tester);
      expect(router.routeInformationProvider.value.uri.path, '/memories');
      expect(
        tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(MemoriesScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        ),
        same(archiveScroll),
      );
      router.push('/backup');
      await _pumpAdaptiveFrames(tester);
      final backupState = tester.state(find.byType(BackupScreen));
      tester.view.physicalSize = const Size(393, 852);
      await _pumpAdaptiveFrames(tester);
      final backupScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(BackupScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      backupScroll.position.jumpTo(backupScroll.position.maxScrollExtent * .5);
      await tester.pump();
      tester.view.physicalSize = const Size(841, 701);
      tester.view.displayFeatures = const [
        ui.DisplayFeature(
          bounds: Rect.fromLTWH(410, 0, 21, 701),
          type: ui.DisplayFeatureType.hinge,
          state: ui.DisplayFeatureState.postureHalfOpened,
        ),
      ];
      await _pumpAdaptiveFrames(tester);
      expect(tester.state(find.byType(BackupScreen)), same(backupState));
      expect(backupScroll.position.pixels, greaterThan(0));
      expect(
        GoRouterState.of(tester.element(find.byType(BackupScreen))).uri.path,
        '/backup',
      );
      router.pop();
      await _pumpAdaptiveFrames(tester);
      expect(router.routeInformationProvider.value.uri.path, '/memories');
      expect(tester.takeException(), isNull);
      await _disposeWidgetTree(tester);
    },
  );
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _disposeWidgetTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

Widget _app({
  required AppDatabase db,
  required SharedPreferences prefs,
  required Widget home,
  TextScaler textScaler = TextScaler.noScaling,
  ThemeData? theme,
  VNextTestGeoHarness? geo,
}) {
  final transactions = NavigationTransactionCoordinator();
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => RepaintBoundary(
          key: const ValueKey('screen-golden'),
          child: BottomNavShell(navigationShell: shell),
        ),
        branches: [
          for (final path in ['/home', '/globe', '/memories', '/nearby'])
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: path,
                  builder: (_, _) => path == '/home'
                      ? home
                      : path == '/memories'
                      ? const MemoriesScreen()
                      : const SizedBox.shrink(),
                ),
              ],
            ),
        ],
      ),
      GoRoute(
        path: '/trip/:tripId',
        builder: (_, state) => AppContinuousRegion(
          child: TripDetailScreen(tripId: state.pathParameters['tripId']!),
        ),
      ),
      GoRoute(
        path: '/backup',
        builder: (_, _) => const AppContinuousRegion(child: BackupScreen()),
      ),
    ],
  );
  addTearDown(router.dispose);
  addTearDown(transactions.dispose);
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      if (geo == null)
        geoActivationProvider.overrideWith((ref) async {
          final activation = await openVNextTestGeoActivation();
          ref.onDispose(() => activation.worker.close());
          return activation;
        })
      else ...[
        geoActivationProvider.overrideWith((ref) async => geo.activation),
        geoEntityRepositoryProvider.overrideWith((ref) async => geo.repository),
      ],
      sharedPreferencesProvider.overrideWithValue(prefs),
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
    ],
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: theme ?? AppTheme.lightTheme,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: AppNavigationTransactionScope(
          coordinator: transactions,
          child: child!,
        ),
      ),
      routerConfig: router,
    ),
  );
}

Future<void> _seedMemory(AppDatabase db) async {
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-1',
          title: const Value('A quiet morning'),
          note: const Value(
            'Warm light, an empty street, and the first coffee of the trip.',
          ),
          entryDateTime: DateTime(2024, 5, 18, 9).millisecondsSinceEpoch,
          rating: const Value(4),
        ),
      );
  await seedReferenceMemoryGeoLink(
    db,
    memoryId: 'memory-1',
    destinationStableId: 'ankara',
    countryIso2: 'TR',
    referencePoiStableId: 'poi-ankara',
    snapshotName: 'Anitkabir',
    lat: 39.925,
    lon: 32.8369,
    categoryKey: 'landmark',
  );
}

Future<void> _seedTravelBookProject(AppDatabase db) async {
  final now = DateTime(2024, 6, 1).millisecondsSinceEpoch;
  await db
      .into(db.trips)
      .insert(
        TripsCompanion.insert(
          id: 'trip-1',
          title: 'Istanbul Weekend',
          createdAt: now,
        ),
      );
  await db
      .into(db.travelBookProjects)
      .insert(
        TravelBookProjectsCompanion.insert(
          id: 'book-1',
          sourceTripId: const Value('trip-1'),
          title: 'Istanbul Weekend',
          themeId: TravelBookThemeId.minimal.name,
          formatId: Value(TravelBookFormatId.polarstepsLandscape297x210.name),
          localeTag: 'en',
          status: Value(TravelBookStatus.ready.name),
          createdAt: now,
          updatedAt: now,
        ),
      );
  const specs = <TravelBookPageSpec>[
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.cover,
      templateId: TravelBookTemplateId.coverHero,
      blocks: [
        TextBlock(field: 'title', generatedValue: 'Istanbul Weekend'),
        TextBlock(
          field: 'subtitle',
          generatedValue: 'A city between continents',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.quote,
      templateId: TravelBookTemplateId.quoteSimple,
      blocks: [
        TextBlock(
          field: 'quote',
          generatedValue: 'Ferries, rain, and streets remembered.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.back,
      templateId: TravelBookTemplateId.closingReflection,
      blocks: [
        TextBlock(
          field: 'branding',
          generatedValue: 'Made with Travel Archive',
        ),
      ],
    ),
  ];
  await db.batch((batch) {
    batch.insertAll(db.travelBookPages, [
      for (var index = 0; index < specs.length; index++)
        TravelBookPagesCompanion.insert(
          id: 'page-$index',
          projectId: 'book-1',
          pageNumber: index,
          pageKind: specs[index].pageKind.name,
          templateId: specs[index].templateId.name,
          specJson: specs[index].toJsonString(),
          createdAt: now,
          updatedAt: now,
        ),
    ]);
  });
}

Future<void> _pumpAdaptiveFrames(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

// Native map pixels cannot be captured by Flutter widget goldens. Keep its
// exact layout surface while certifying the surrounding production chrome.
class _GoldenMapPlatform extends MapLibrePlatform {
  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    void Function(int) onPlatformViewCreated,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
  ) => const ColoredBox(color: Color(0xffe9e5da));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
