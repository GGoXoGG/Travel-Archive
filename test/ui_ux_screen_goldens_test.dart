import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/app/providers/search_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/gallery/presentation/gallery_screen.dart';
import 'package:travel_archive/features/home/presentation/home_screen.dart';
import 'package:travel_archive/features/home/presentation/memory_feed_screen.dart';
import 'package:travel_archive/features/home/presentation/on_this_day_screen.dart';
import 'package:travel_archive/features/memories/presentation/memories_screen.dart';
import 'package:travel_archive/features/memory/presentation/add_memory_screen.dart';
import 'package:travel_archive/features/memory/presentation/memory_detail_screen.dart';
import 'package:travel_archive/features/memory/presentation/photo_viewer_screen.dart';
import 'package:travel_archive/features/nearby/application/nearby_discovery_provider.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_list_sheet.dart';
import 'package:travel_archive/features/search/domain/search_suggestion_engine.dart';
import 'package:travel_archive/features/search/presentation/search_screen.dart';
import 'package:travel_archive/features/settings/presentation/about_screen.dart';
import 'package:travel_archive/features/settings/presentation/settings_screen.dart';
import 'package:travel_archive/features/stats/presentation/stats_screen.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_books_library_screen.dart';
import 'package:travel_archive/features/trips/presentation/trips_screen.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_editor_screen.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_page_preview_card.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/vnext_geo_package_fixture.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final scale in [1.0, 2.0]) {
    testWidgets('Adaptive seeded screen resize matrix scale $scale', (
      tester,
    ) async {
      final originalHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        FlutterError.dumpErrorToConsole(details, forceReport: true);
        originalHandler?.call(details);
      };
      addTearDown(() => FlutterError.onError = originalHandler);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final prefs = await SharedPreferences.getInstance();
      await _seedMemory(db);
      await _seedTravelBookProject(db);
      final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
      addTearDown(geo.close);
      for (final screen in const <Widget>[
        HomeScreen(),
        MemoriesScreen(),
        StatsScreen(),
        TripsScreen(),
        TravelBooksLibraryScreen(),
        MemoryDetailScreen(memoryId: 'memory-1'),
        TravelBookEditorScreen(projectId: 'book-1'),
      ]) {
        await _setViewport(tester, const Size(430, 932));
        await tester.pumpWidget(
          _app(
            db: db,
            prefs: prefs,
            home: screen,
            textScaler: TextScaler.linear(scale),
            geo: geo,
          ),
        );
        await _pumpAdaptiveFrames(tester);
        final retained = tester.element(find.byWidget(screen));
        for (final size in const [
          Size(392, 850),
          Size(850, 392),
          Size(600, 900),
          Size(820, 1180),
          Size(1024, 640),
          Size(1280, 800),
          Size(1374, 866),
          Size(1600, 900),
          Size(839, 900),
          Size(840, 900),
          Size(839, 900),
          Size(1199, 900),
          Size(1200, 900),
          Size(1199, 900),
          Size(430, 932),
        ]) {
          tester.view.physicalSize = size;
          await _pumpAdaptiveFrames(tester);
          expect(tester.element(find.byWidget(screen)), same(retained));
          expect(
            tester.takeException(),
            isNull,
            reason: '${screen.runtimeType} $size scale $scale',
          );
          if (screen is TripsScreen || screen is TravelBooksLibraryScreen) {
            expect(find.text('Istanbul Weekend'), findsWidgets);
          }
        }
        await _disposeWidgetTree(tester);
      }
    });
  }

  testWidgets('About privacy story golden on compact Android size', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(360, 800));
    await tester.pumpWidget(
      _app(db: db, prefs: prefs, home: const AboutScreen()),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/brand/memory_map_final_logo.png'),
        tester.element(find.byType(AboutScreen)),
      ),
    );
    await tester.pump();

    expect(
      find.text(
        MemoryMapLocalizations.of(
          tester.element(find.byType(AboutScreen)),
        ).aboutHeroTitle,
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/about_privacy_360x800.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('About privacy story golden in dark mode', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        home: const AboutScreen(),
        theme: AppTheme.darkTheme,
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/brand/memory_map_final_logo.png'),
        tester.element(find.byType(AboutScreen)),
      ),
    );
    await tester.pump();

    expect(
      find.text(
        MemoryMapLocalizations.of(
          tester.element(find.byType(AboutScreen)),
        ).aboutHeroTitle,
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/about_privacy_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('About privacy story uses the tablet trust grid', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(800, 1280));
    await tester.pumpWidget(
      _app(db: db, prefs: prefs, home: const AboutScreen()),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/brand/memory_map_final_logo.png'),
        tester.element(find.byType(AboutScreen)),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('about-trust-group')), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/about_privacy_tablet_800x1280.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Home first-use screen golden on compact Android size', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(360, 800));
    await tester.pumpWidget(
      _app(db: db, prefs: prefs, home: const HomeScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hello'), findsOneWidget);
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/home/cards/empty_hero.png'),
        tester.element(find.byType(HomeScreen)),
      );
    });
    await tester.pump();
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/home_empty_360x800.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Archive root screen golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        theme: AppTheme.darkTheme,
        home: const MemoriesScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/archive_root_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Statistics root empty screen golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        theme: AppTheme.darkTheme,
        home: const StatsScreen(),
      ),
    );
    await _pumpUntilFound(tester, find.text('Statistics'));

    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/stats_root_empty_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Travel Books library empty screen golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        theme: AppTheme.darkTheme,
        home: const TravelBooksLibraryScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/travel_books_empty_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Trips library empty screen golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        theme: AppTheme.darkTheme,
        home: const TripsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/trips_empty_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Memories list empty screen golden on large Android size', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(db: db, prefs: prefs, home: const MemoryFeedScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('No memories yet'), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/memories_empty_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Memory create screen golden with progressive details closed', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
    addTearDown(geo.close);

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        home: const AddMemoryScreen(poiId: 'poi-1'),
        geo: geo,
      ),
    );
    await _pumpUntilFound(tester, find.text('Hagia Sophia'));

    expect(find.text('Hagia Sophia'), findsOneWidget);
    expect(find.text('Details'), findsOneWidget);
    expect(
      tester.getSize(find.byType(FilledButton).last).height,
      lessThan(100),
    );
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/memory_create_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Gallery empty screen golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(db: db, prefs: prefs, home: const GalleryScreen()),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/gallery_empty_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Memory detail content hierarchy golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    await _seedMemory(db);
    final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
    addTearDown(geo.close);

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        home: const MemoryDetailScreen(memoryId: 'memory-1'),
        geo: geo,
      ),
    );
    await _pumpUntilFound(tester, find.text('Anitkabir'));

    expect(find.text('Anitkabir'), findsOneWidget);
    expect(
      find.text(
        'Warm light, an empty street, and the first coffee of the trip.',
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/memory_detail_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Search purpose and initial suggestions golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const RepaintBoundary(
            key: ValueKey('screen-golden'),
            child: SearchScreen(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await _setViewport(tester, const Size(360, 800));
    await tester.pumpWidget(_routerApp(db: db, prefs: prefs, router: router));
    await tester.pumpAndSettle();

    final copy = MemoryMapLocalizations.of(
      tester.element(find.byType(SearchScreen)),
    );
    expect(find.text(copy.searchQuickSearch), findsWidgets);
    expect(find.text('Istanbul'), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/search_initial_360x800.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Travel Book preview-first editor golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    await _seedTravelBookProject(db);
    final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
    addTearDown(geo.close);

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        home: const TravelBookEditorScreen(projectId: 'book-1'),
        geo: geo,
      ),
    );
    await _pumpUntilFound(tester, find.text('Istanbul Weekend'));

    expect(find.text('Istanbul Weekend'), findsWidgets);
    expect(find.textContaining('#FFFFFF'), findsNothing);
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/travel_book_editor_430x932.png'),
    );
    expect(find.byType(TravelBookPagePreviewCard), findsWidgets);
    expect(find.byTooltip('Undo'), findsOneWidget);
    expect(find.byTooltip('Redo'), findsOneWidget);
    expect(find.text('Story'), findsNothing);
    expect(find.text('Book'), findsNothing);
    await _disposeWidgetTree(tester);
  });

  testWidgets('Travel Book editor stays coherent at 200 percent text', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    await _seedTravelBookProject(db);
    final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
    addTearDown(geo.close);

    await _setViewport(tester, const Size(360, 800));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        textScaler: const TextScaler.linear(2),
        home: const TravelBookEditorScreen(projectId: 'book-1'),
        geo: geo,
      ),
    );
    await _pumpUntilFound(tester, find.text('Istanbul Weekend'));

    expect(find.byType(TravelBookPagePreviewCard), findsWidgets);
    expect(tester.takeException(), isNull);
    await _disposeWidgetTree(tester);
  });

  testWidgets('Travel Book editor tablet workspace golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    await _seedTravelBookProject(db);
    final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
    addTearDown(geo.close);

    await _setViewport(tester, const Size(1000, 800));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        home: const TravelBookEditorScreen(projectId: 'book-1'),
        geo: geo,
      ),
    );
    await _pumpUntilFound(tester, find.byType(TravelBookPagePreviewCard));

    expect(find.byType(TravelBookPagePreviewCard), findsWidgets);
    expect(find.byIcon(Icons.palette_outlined), findsWidgets);
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/travel_book/closing_editorial_decoration.png'),
        tester.element(find.byType(TravelBookEditorScreen)),
      );
    });
    await tester.pump();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/travel_book_editor_tablet_1000x800.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Nearby selected POI list alternative golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        home: const Scaffold(
          body: NearbyListSheet(
            userLat: 41,
            userLon: 29,
            refreshTick: 1,
            selectedPoiXid: 'otm:blue',
            poisAsync: AsyncData([
              NearbyPoiItem(
                key: 'otm:blue',
                localPoiId: null,
                name: 'Blue Museum',
                type: 'museum',
                kinds: 'museums',
                rate: 3,
                lat: 41.01,
                lng: 29.01,
                status: 'default',
                memoryCount: 0,
                destinationStableId: 'test-dest',
                source: NearbyPoiItemSource.reference,
              ),
              NearbyPoiItem(
                key: 'otm:park',
                localPoiId: null,
                name: 'Long Localized Riverside Park Name',
                type: 'park',
                kinds: 'urban_environment,parks',
                rate: 2,
                lat: 41.02,
                lng: 29.02,
                status: 'wishlist',
                memoryCount: 1,
                destinationStableId: 'test-dest',
                source: NearbyPoiItemSource.reference,
              ),
            ]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Blue Museum'), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/nearby_selected_list_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Settings remains usable at 200 percent text scale golden', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        textScaler: const TextScaler.linear(2),
        home: const SettingsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/settings_200pct_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'Settings keeps offline maps and reminders legible in dark theme',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final prefs = await SharedPreferences.getInstance();

      await _setViewport(tester, const Size(430, 932));
      await tester.pumpWidget(
        _app(
          db: db,
          prefs: prefs,
          theme: AppTheme.darkTheme,
          home: const SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const ValueKey('screen-golden')),
        matchesGoldenFile('goldens/settings_dark_430x932.png'),
      );
      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('On This Day notification destination renders in dark theme', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    await _seedMemory(db);

    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        theme: AppTheme.darkTheme,
        home: OnThisDayScreen(referenceDate: DateTime(2026, 5, 18)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('A quiet morning'), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/on_this_day_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Photo detail unavailable state golden', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();

    await _setViewport(tester, const Size(360, 800));
    await tester.pumpWidget(
      _app(
        db: db,
        prefs: prefs,
        home: const PhotoViewerScreen(photos: [], initialIndex: 0),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('screen-golden')),
      matchesGoldenFile('goldens/photo_unavailable_360x800.png'),
    );
    await _disposeWidgetTree(tester);
  });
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

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int attempts = 100,
}) async {
  for (var attempt = 0; attempt < attempts; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  expect(finder, findsWidgets);
}

Widget _app({
  required AppDatabase db,
  required SharedPreferences prefs,
  required Widget home,
  TextScaler textScaler = TextScaler.noScaling,
  ThemeData? theme,
  VNextTestGeoHarness? geo,
}) {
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
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme ?? AppTheme.lightTheme,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: RepaintBoundary(key: const ValueKey('screen-golden'), child: home),
    ),
  );
}

Widget _routerApp({
  required AppDatabase db,
  required SharedPreferences prefs,
  required GoRouter router,
}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      searchQuickSuggestionsProvider.overrideWith(
        (_, _) => const [
          SearchSuggestion(
            query: 'Istanbul',
            source: SearchSuggestionSource.popular,
          ),
          SearchSuggestion(
            query: 'Paris',
            source: SearchSuggestionSource.popular,
          ),
          SearchSuggestion(
            query: 'Tokyo',
            source: SearchSuggestionSource.popular,
          ),
        ],
      ),
      geoActivationProvider.overrideWith((ref) async {
        final activation = await openVNextTestGeoActivation();
        ref.onDispose(() => activation.worker.close());
        return activation;
      }),
      sharedPreferencesProvider.overrideWithValue(prefs),
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
    ],
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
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
