import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/entity_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';
import 'package:travel_archive/features/country/presentation/country_screen.dart';
import 'package:travel_archive/features/country/presentation/country_ui.dart';
import 'package:travel_archive/features/globe/presentation/atlas_accessible_browser.dart';
import 'package:travel_archive/features/memory/presentation/create_flow_ui.dart';
import 'package:travel_archive/features/memory/presentation/quick_memory_sheet.dart';
import 'package:travel_archive/features/poi/presentation/add_poi_screen.dart';
import 'package:travel_archive/features/poi/presentation/poi_screen.dart';
import 'package:travel_archive/features/poi/presentation/poi_ui.dart';
import 'package:travel_archive/features/travel_place/presentation/travel_place_screen.dart';
import 'package:travel_archive/features/travel_place/presentation/travel_place_ui.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/vnext_geo_package_fixture.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('POI memory cover geometry respects photo orientation', () {
    expect(
      PoiMemoryPhotoGeometry.boundedAspectRatio(width: 1600, height: 1000),
      1.6,
    );
    expect(
      PoiMemoryPhotoGeometry.boundedAspectRatio(width: 900, height: 1600),
      PoiMemoryPhotoGeometry.minAspectRatio,
    );

    final portraitHeight = PoiMemoryPhotoGeometry.frameHeight(
      availableWidth: 360,
      sourceAspectRatio: 0.75,
    );
    final landscapeHeight = PoiMemoryPhotoGeometry.frameHeight(
      availableWidth: 360,
      sourceAspectRatio: 1.6,
    );
    expect(portraitHeight, PoiMemoryPhotoGeometry.maxHeight);
    expect(landscapeHeight, 225);
    expect(portraitHeight, greaterThan(landscapeHeight));
  });

  testWidgets('country detail renders modern hero and missing state', (
    tester,
  ) async {
    await _setViewport(tester, const Size(430, 932));
    final prefs = await _prefs();
    final emptyDb = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      _testRouterApp(
        db: emptyDb,
        prefs: prefs,
        router: _router(home: const CountryScreen(countryId: 'ZZ')),
      ),
    );
    await _pumpUntil(tester, find.byType(CountryStateCard));

    expect(find.byType(CountryStateCard), findsOneWidget);
    expect(find.byType(CountryHeroCard), findsNothing);

    await _disposeWidgetTree(tester);
    await emptyDb.close();

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedAtlasGraph(db);

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        prefs: prefs,
        router: _router(home: const CountryScreen(countryId: 'TR')),
      ),
    );
    await _pumpUntil(tester, find.byType(CountryHeroCard));
    // The country screen owns a continuously ticking map/list affordance, so
    // a bounded animation pump is deterministic while pumpAndSettle is not.
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Turkey'), findsWidgets);
    expect(find.byType(CountryHeroCard), findsOneWidget);
    expect(find.byType(CountryStatusActions), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets('country detail content golden', (tester) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedAtlasGraph(db);
    final router = _router(home: const CountryScreen(countryId: 'TR'));
    addTearDown(router.dispose);

    await tester.pumpWidget(
      _testRouterApp(db: db, prefs: await _prefs(), router: router),
    );
    await _pumpUntil(tester, find.byType(CountryHeroCard));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(CountryHeroCard), findsOneWidget);
    expect(
      tester
          .widgetList<AnimatedOpacity>(
            find.ancestor(
              of: find.byType(CountryHeroCard),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .map((widget) => widget.opacity),
      everyElement(1.0),
    );
    await expectLater(
      find.byType(CountryScreen),
      matchesGoldenFile('goldens/country_detail_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('Atlas countries browser visual and focus baseline', (
    tester,
  ) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        prefs: await _prefs(),
        themeMode: ThemeMode.dark,
        atlasCountries: const [
          Country(
            id: 'TR',
            name: 'Turkey',
            status: 'visited',
            lat: 39,
            lon: 35,
            placeHydrationState: 'ready',
          ),
          Country(
            id: 'US',
            name: 'United States',
            status: 'visited',
            lat: 39,
            lon: -98,
            placeHydrationState: 'ready',
          ),
          Country(
            id: 'DE',
            name: 'Germany',
            status: 'planned',
            lat: 51,
            lon: 10,
            placeHydrationState: 'ready',
          ),
          Country(
            id: 'AD',
            name: 'Andorra',
            status: 'notVisited',
            lat: 42.5,
            lon: 1.6,
            placeHydrationState: 'ready',
          ),
        ],
        router: _router(
          home: AtlasAccessibleBrowser(
            selectedCountryId: 'TR',
            onOpenCountry: (_) {},
            onShowOnMap: (_) {},
            onSelected: (_) {},
          ),
        ),
      ),
    );
    await _pumpUntil(tester, find.byType(TextField));
    for (var frame = 0; frame < 8; frame += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(tester.widget<TextField>(find.byType(TextField)).autofocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    await expectLater(
      find.byType(AtlasAccessibleBrowser),
      matchesGoldenFile('goldens/atlas_countries_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('travel place detail renders modern header and POI cards', (
    tester,
  ) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedAtlasGraph(db);

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        prefs: await _prefs(),
        router: _router(
          home: const DestinationScreen(
            countryId: 'TR',
            destinationId: 'istanbul',
          ),
        ),
      ),
    );
    await _pumpUntil(tester, find.byType(TravelPlaceHeroCard));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Istanbul'), findsWidgets);
    expect(find.text('Blue Museum'), findsWidgets);
    expect(find.byType(TravelPlaceHeroCard), findsOneWidget);
    expect(find.byType(TravelPlacePoiCard), findsWidgets);
    await expectLater(
      find.byKey(const ValueKey('batch4-screen')),
      matchesGoldenFile('goldens/city_detail_430x932.png'),
    );

    await _disposeWidgetTree(tester);
  });

  testWidgets('POI detail renders modern hero, status, memory and add action', (
    tester,
  ) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedAtlasGraph(db);

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        prefs: await _prefs(),
        router: _router(home: const PoiScreen(poiId: 'blue-museum')),
      ),
    );
    await _pumpUntil(tester, find.byType(PoiHeroCard));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Blue Museum'), findsWidgets);
    expect(find.byType(PoiHeroCard), findsOneWidget);
    final visitedChip = tester.widget<PoiStatusChip>(
      find.widgetWithText(PoiStatusChip, 'Visited'),
    );
    expect(visitedChip.selected, isFalse);
    await expectLater(
      find.byKey(const ValueKey('batch4-screen')),
      matchesGoldenFile('goldens/poi_detail_430x932.png'),
    );

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -720),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await _pumpUntil(tester, find.byType(PoiMemoryCard));

    expect(find.byType(PoiMemoryCard), findsWidgets);
    expect(find.text('Add memory'), findsWidgets);

    await _disposeWidgetTree(tester);
  });

  testWidgets('linked memory contributes to the effective POI visit', (
    tester,
  ) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedAtlasGraph(db);

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        prefs: await _prefs(),
        router: _router(home: const PoiScreen(poiId: 'blue-museum')),
      ),
    );
    await _pumpUntil(tester, find.byType(PoiStatusChip));

    final visitedChip = tester.widget<PoiStatusChip>(
      find.widgetWithText(PoiStatusChip, 'Visited'),
    );
    expect(visitedChip.selected, isFalse);
    final visit = (await tester.runAsync(
      () => StatusPropagationService(
        database: db,
      ).onMemoryAdded(poiId: 'blue-museum'),
    ))!;
    expect(visit.poiStatus, 'visited');

    await _disposeWidgetTree(tester);
  });

  testWidgets('POI visited chip reacts when a manual visit is added live', (
    tester,
  ) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        prefs: await _prefs(),
        router: _router(home: const PoiScreen(poiId: 'blue-museum')),
      ),
    );
    await _pumpUntil(tester, find.byType(PoiStatusChip));

    PoiStatusChip visitedChip() => tester.widget<PoiStatusChip>(
      find.widgetWithText(PoiStatusChip, 'Visited'),
    );
    expect(visitedChip().selected, isFalse);

    await tester.runAsync(
      () => StatusPropagationService(
        database: db,
      ).togglePoiStatus(poiId: 'blue-museum', status: 'visited'),
    );

    for (var frame = 0; frame < 20 && !visitedChip().selected; frame += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(visitedChip().selected, isTrue);

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'add POI form renders modern keyboard-safe sections and validation',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedAtlasGraph(db);

      await tester.pumpWidget(
        _testRouterApp(
          db: db,
          prefs: await _prefs(),
          router: _router(home: const AddPoiScreen(destinationId: 'istanbul')),
        ),
      );
      await _pumpUntil(tester, find.byType(CreateFlowHeader));

      expect(find.byType(CreateFlowHeader), findsOneWidget);
      expect(find.byType(PoiSectionCard), findsWidgets);
      expect(find.byType(EditorialPrimaryButton), findsOneWidget);

      await expectLater(
        find.byType(AddPoiScreen),
        matchesGoldenFile('goldens/add_poi_430x932.png'),
      );

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(find.text('Enter a place name first.'), findsOneWidget);

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('add POI category sheet visual baseline', (tester) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedAtlasGraph(db);

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        prefs: await _prefs(),
        router: _router(home: const AddPoiScreen(destinationId: 'istanbul')),
      ),
    );
    await _pumpUntil(tester, find.byType(CreateFlowHeader));
    await tester.tap(find.text('Other'));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Choose category'), findsWidgets);
    expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsWidgets);
    await expectLater(
      find.byType(Overlay).first,
      matchesGoldenFile('goldens/add_poi_category_sheet_430x932.png'),
    );

    await _disposeWidgetTree(tester);
  });

  testWidgets('quick memory sheet renders context, POI rows and save CTA', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedAtlasGraph(db);

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        prefs: await _prefs(),
        router: _router(
          home: const Scaffold(
            body: QuickMemorySheet(countryId: 'TR', placeId: 'istanbul'),
          ),
        ),
      ),
    );
    await _pumpUntil(tester, find.text('Blue Museum'));

    final copy = MemoryMapLocalizations.of(
      tester.element(find.byType(QuickMemorySheet)),
    );
    expect(find.text(copy.memoryPlacePickerPlaceTitle), findsWidgets);
    expect(find.text('Istanbul'), findsWidgets);
    expect(find.text('Blue Museum'), findsOneWidget);
    expect(find.text(copy.quickMemorySheetWithoutPoi), findsOneWidget);
    expect(find.byType(EditorialCard), findsWidgets);

    await _disposeWidgetTree(tester);
  });

  testWidgets('map chrome helper widgets render selected and loading states', (
    tester,
  ) async {
    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _plainApp(
        home: Scaffold(
          body: RepaintBoundary(
            key: const ValueKey('map-chrome-golden'),
            child: ColoredBox(
              color: AppColorTokens.light.appBackground,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    const CountryMapTitleCard(
                      title: 'Turkey',
                      countLabel: '2 places',
                      visited: true,
                    ),
                    CountryMapSelectedCard(
                      title: 'Istanbul',
                      subtitle: '41.0082, 28.9784',
                      statusLabel: 'Visited',
                      openLabel: 'Open',
                      addMemoryLabel: 'Add Memory',
                      statusColor: AppColorTokens.light.visited,
                      busy: false,
                      onClose: () {},
                      onOpen: () {},
                      onAddMemory: () {},
                    ),
                    const TravelMapTitleCard(
                      title: Text('Istanbul map'),
                      subtitle: '1 visible',
                    ),
                    TravelMapActionChip(
                      icon: Icons.sync_rounded,
                      label: 'Loading',
                      color: AppColorTokens.light.accentWarm,
                      loading: true,
                    ),
                    const TravelMapSheetHandle(expanded: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Turkey'), findsOneWidget);
    expect(find.text('Istanbul map'), findsOneWidget);
    expect(find.text('Add Memory'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('map-chrome-golden')),
      matchesGoldenFile('goldens/atlas_map_chrome_430x932.png'),
    );

    await _disposeWidgetTree(tester);
  });

  test('batch 4 helper files stay presentation-only and map guards hold', () {
    final helperPaths = [
      'lib/features/country/presentation/country_ui.dart',
      'lib/features/travel_place/presentation/travel_place_ui.dart',
      'lib/features/poi/presentation/poi_ui.dart',
    ];
    for (final path in helperPaths) {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains(RegExp('providers|database'))));
      expect(source, isNot(contains('map_engine')));
    }

    final travelMap = Directory('lib/features/travel_place/presentation/map')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .map((file) => file.readAsStringSync())
        .join('\n');
    expect(travelMap, contains('nativeSemanticScene'));
    expect(travelMap, contains('queryRenderedFeatures'));
    expect(travelMap, isNot(contains('MapMarkerOverlay')));
    expect(travelMap, isNot(contains('MapWidgetMarker')));
    expect(travelMap, isNot(contains('memorymap-building')));
    expect(travelMap, isNot(contains('SemanticBuilding')));
  });
}

Future<SharedPreferences> _prefs() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}

GoRouter _router({required Widget home}) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            RepaintBoundary(key: const ValueKey('batch4-screen'), child: home),
      ),
      GoRoute(
        path: '/country/:id/map',
        builder: (_, _) => const Scaffold(body: Text('country map')),
      ),
      GoRoute(
        path: '/country/:id/destination/:destinationId',
        builder: (_, state) => DestinationScreen(
          countryId: state.pathParameters['id']!,
          destinationId: state.pathParameters['destinationId']!,
        ),
      ),
      GoRoute(
        path: '/country/:id/destination/:destinationId/map',
        builder: (_, _) => const Scaffold(body: Text('place map')),
      ),
      GoRoute(
        path: '/destination/:destinationId/poi/new',
        builder: (_, state) =>
            AddPoiScreen(destinationId: state.pathParameters['destinationId']!),
      ),
      GoRoute(
        path: '/poi/:id',
        builder: (_, state) => PoiScreen(poiId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/poi/:id/memory/new',
        builder: (_, _) => const Scaffold(body: Text('new memory')),
      ),
      GoRoute(
        path: '/poi/:id/memory/quick',
        builder: (_, _) => const Scaffold(body: Text('quick memory')),
      ),
    ],
  );
}

Widget _testRouterApp({
  required AppDatabase db,
  required SharedPreferences prefs,
  required GoRouter router,
  ThemeMode themeMode = ThemeMode.light,
  List<Country>? atlasCountries,
}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      if (atlasCountries != null)
        atlasCountriesProvider.overrideWith((_) async => atlasCountries),
      geoActivationProvider.overrideWith((ref) async {
        final activation = await openVNextTestGeoActivation();
        ref.onDispose(() => activation.worker.close());
        return activation;
      }),
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      routerConfig: router,
    ),
  );
}

Widget _plainApp({required Widget home}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: ThemeMode.light,
    locale: const Locale('en'),
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    home: home,
  );
}

Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  int maxPumps = 24,
}) async {
  for (var i = 0; i < maxPumps; i += 1) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _disposeWidgetTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _seedAtlasGraph(AppDatabase db) async {
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-1',
          poiId: const Value('blue-museum'),
          travelPlaceId: const Value('istanbul'),
          title: const Value('Museum day'),
          note: const Value('A calm visit'),
          entryDateTime: DateTime(2024, 5, 3, 12).millisecondsSinceEpoch,
        ),
      );
  await seedReferenceMemoryGeoLink(
    db,
    memoryId: 'memory-1',
    referencePoiStableId: 'blue-museum',
    destinationStableId: 'istanbul',
    countryIso2: 'TR',
    snapshotName: 'Blue Museum',
    lat: 41.01,
    lon: 29.01,
    categoryKey: 'museum',
  );
}
