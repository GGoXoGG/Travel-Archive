import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/shell_bottom_chrome_metrics.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/location_service.dart';
import 'package:travel_archive/core/widgets/app_map_widget.dart';
import 'package:travel_archive/core/widgets/map_place_creation_controls.dart';
import 'package:travel_archive/features/nearby/application/nearby_discovery_provider.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_list_sheet.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_screen.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_ui.dart';
import 'package:travel_archive/features/poi/presentation/add_poi_screen.dart';
import 'package:travel_archive/features/share_map/presentation/share_map_screen.dart';
import 'package:travel_archive/features/stats/presentation/destinations_screen.dart';
import 'package:travel_archive/features/stats/presentation/countries_screen.dart';
import 'package:travel_archive/features/stats/presentation/places_screen.dart';
import 'package:travel_archive/features/stats/presentation/stats_screen.dart';
import 'package:travel_archive/features/stats/presentation/stats_ui.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/vnext_geo_package_fixture.dart';
import 'support/vnext_user_geo_fixture.dart';

late SharedPreferences _sharedPreferences;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    _sharedPreferences = await SharedPreferences.getInstance();
    AppMapWidget.debugSurfaceBuilder = (context, configuration) {
      return const ColoredBox(color: Color(0xFFE9EFEA));
    };
  });

  tearDown(() {
    AppMapWidget.debugSurfaceBuilder = null;
  });

  testWidgets('nearby screen builds premium loading shell without GPS', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final router = _router(home: const NearbyScreen());
    addTearDown(router.dispose);

    await tester.pumpWidget(_routerApp(db: db, router: router));
    await tester.pump();

    expect(find.text('Nearby'), findsWidgets);
    expect(find.byType(NearbyTopChrome), findsWidgets);
    expect(find.byType(NearbyLocationState), findsWidgets);
    expect(find.byKey(const ValueKey('nearby-map-canvas')), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    // Add-place is stable chrome and must not pop in late with the first GPS
    // fix. Tapping it before a fix is handled by the existing loading notice.
    expect(find.byIcon(Icons.add_location_alt_rounded), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  test('nearby accepts only recent, usable last-known positions', () {
    final now = DateTime.utc(2026, 8, 27, 10);
    Position position({required DateTime timestamp, double accuracy = 25}) =>
        Position(
          longitude: 32.85,
          latitude: 39.93,
          timestamp: timestamp,
          accuracy: accuracy,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );

    expect(
      nearbyPositionCanBootstrap(
        position(timestamp: now.subtract(const Duration(minutes: 20))),
        now: now,
      ),
      isTrue,
    );
    expect(
      nearbyPositionCanBootstrap(
        position(timestamp: now.subtract(const Duration(hours: 3))),
        now: now,
      ),
      isFalse,
    );
    expect(
      nearbyPositionCanBootstrap(
        position(timestamp: now, accuracy: 6000),
        now: now,
      ),
      isFalse,
    );
  });

  testWidgets('nearby top chrome omits duplicate title and names add place', (
    tester,
  ) async {
    await _setViewport(tester, const Size(360, 800));
    Future<void> pump(ThemeData theme) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: NearbyTopChrome(
              title: 'Yakınımda',
              subtitle: '8 mekan bulundu',
              onAddPoi: () {},
              addPoiLabel: 'Mekan ekle',
              addPoiTooltip: 'Mekan ekle',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Yakınımda'), findsNothing);
      expect(find.text('8 mekan bulundu'), findsNothing);
      expect(find.text('Mekan ekle'), findsOneWidget);
      expect(find.byIcon(Icons.add_location_alt_rounded), findsOneWidget);
      final action = tester.widget<Material>(
        find.byKey(const ValueKey('map-add-place-action')),
      );
      expect(action.shape, isA<StadiumBorder>());
      expect(action.clipBehavior, Clip.antiAlias);
    }

    await pump(AppTheme.lightTheme);
    await pump(AppTheme.darkTheme);
  });

  testWidgets('nearby list sheet renders premium empty and data cards', (
    tester,
  ) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    NearbyPoiItem? selectedPoi;
    var showAllRequested = false;

    await tester.pumpWidget(
      _testApp(
        db: db,
        home: const Scaffold(
          body: NearbyListSheet(
            userLat: 41.0,
            userLon: 29.0,
            refreshTick: 0,
            poisAsync: AsyncData(<NearbyPoiItem>[]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nearby-results-dock')), findsOneWidget);
    expect(find.byKey(const ValueKey('nearby-sheet-empty')), findsOneWidget);

    await tester.pumpWidget(
      _testApp(
        db: db,
        home: Scaffold(
          body: NearbyListSheet(
            userLat: 41.0,
            userLon: 29.0,
            refreshTick: 1,
            selectedPoiXid: 'otm:blue',
            onPoiSelected: (poi) => selectedPoi = poi,
            onShowAllRequested: () => showAllRequested = true,
            poisAsync: AsyncData(<NearbyPoiItem>[
              const NearbyPoiItem(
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
            ]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Blue Museum'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('nearby-poi-focus-stage')),
      findsOneWidget,
    );
    final focus = find.byKey(const ValueKey('nearby-poi-focus-stage'));
    for (final icon in [
      Icons.add_a_photo_rounded,
      Icons.article_outlined,
      Icons.directions_walk_rounded,
    ]) {
      expect(
        find.descendant(of: focus, matching: find.byIcon(icon)),
        findsOneWidget,
      );
    }

    expect(showAllRequested, isFalse);
    expect(selectedPoi, isNull);

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'nearby compact selector gives one and two POIs dedicated widths',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _setViewport(tester, const Size(430, 932));

      const museum = NearbyPoiItem(
        key: 'otm:museum',
        localPoiId: null,
        name: 'Museum',
        type: 'museum',
        kinds: 'museums',
        rate: 3,
        lat: 41.01,
        lng: 29.01,
        status: 'default',
        memoryCount: 0,
        destinationStableId: 'test-dest',
        source: NearbyPoiItemSource.reference,
      );
      const park = NearbyPoiItem(
        key: 'otm:park',
        localPoiId: null,
        name: 'Park',
        type: 'park',
        kinds: 'parks',
        rate: 2,
        lat: 41.02,
        lng: 29.02,
        status: 'default',
        memoryCount: 0,
        destinationStableId: 'test-dest',
        source: NearbyPoiItemSource.reference,
      );

      await tester.pumpWidget(
        _testApp(
          db: db,
          home: const Scaffold(
            body: NearbyListSheet(
              key: ValueKey('one-poi'),
              userLat: 41,
              userLon: 29,
              refreshTick: 1,
              poisAsync: AsyncData(<NearbyPoiItem>[museum]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final singleCard = find.byKey(
        const ValueKey('nearby-compact-poi-otm:museum'),
      );
      expect(singleCard, findsOneWidget);
      expect(tester.getSize(singleCard).width, greaterThan(250));

      await tester.pumpWidget(
        _testApp(
          db: db,
          home: const Scaffold(
            body: NearbyListSheet(
              key: ValueKey('two-poi'),
              userLat: 41,
              userLon: 29,
              refreshTick: 2,
              poisAsync: AsyncData(<NearbyPoiItem>[museum, park]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final firstCard = find.byKey(
        const ValueKey('nearby-compact-poi-otm:museum'),
      );
      final secondCard = find.byKey(
        const ValueKey('nearby-compact-poi-otm:park'),
      );
      expect(firstCard, findsOneWidget);
      expect(secondCard, findsOneWidget);
      expect(
        tester.getSize(firstCard).width,
        closeTo(tester.getSize(secondCard).width, 1),
      );
      expect(tester.getSize(firstCard).width, lessThan(230));

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('nearby dock grows upward into the complete place list', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _setViewport(tester, const Size(430, 932));
    final places = List<NearbyPoiItem>.generate(
      4,
      (index) => NearbyPoiItem(
        key: 'otm:place-$index',
        localPoiId: null,
        name: 'Museum ${index + 1}',
        type: 'museum',
        kinds: 'museums',
        rate: 3,
        lat: 41 + index / 100,
        lng: 29 + index / 100,
        status: 'default',
        memoryCount: 0,
        destinationStableId: 'test-dest',
        source: NearbyPoiItemSource.reference,
      ),
    );

    await tester.pumpWidget(
      _testApp(
        db: db,
        home: Scaffold(
          body: NearbyListSheet(
            userLat: 41,
            userLon: 29,
            refreshTick: 1,
            poisAsync: AsyncData<List<NearbyPoiItem>>(places),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nearby-expanded-list')), findsNothing);

    await tester.drag(
      find.byKey(const ValueKey('nearby-results-dock-surface')),
      // Browse has two deterministic snap states. A deliberate upward drag
      // settles at the expanded results list rather than a middle extent.
      const Offset(0, -360),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nearby-expanded-list')), findsOneWidget);
    expect(find.text('Museum 4'), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'nearby map keeps full viewport, clears bottom nav and syncs list selection',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedDiscoveryData(db);
      await _setViewport(tester, const Size(430, 932));
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final preferences = await SharedPreferences.getInstance();

      final router = _router(home: const NearbyScreen());
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _routerApp(
          db: db,
          router: router,
          locationService: _FakeLocationService(position: _testPosition),
          sharedPreferences: preferences,
          mediaPadding: const EdgeInsets.only(bottom: 104),
        ),
      );
      await tester.pump();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(NearbyScreen)),
      );
      container.read(currentTabProvider.notifier).update('nearby');

      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('nearby-map-canvas')),
      );
      await _pumpUntilFound(tester, find.text('Blue Museum'));

      final viewport = tester.getSize(
        find.byKey(const ValueKey('nearby-screen-viewport')),
      );
      final map = tester.getSize(
        find.byKey(const ValueKey('nearby-map-canvas')),
      );
      final collapsedPanel = tester.getSize(
        find.byKey(const ValueKey('nearby-results-dock-surface')),
      );
      final collapsedBottom = tester.getBottomLeft(
        find.byKey(const ValueKey('nearby-results-dock-surface')),
      );

      expect(viewport, const Size(430, 932));
      expect(map.height, greaterThan(800));
      // Nearby begins low above the real nav bar, then grows only when the
      // user drags its handle. The DraggableScrollableSheet itself fills the
      // available stack, so measure its visible surface instead.
      // The compact 2/3-place rail parks immediately above Nearby's create
      // control; it must not consume the lower middle of the map.
      expect(collapsedPanel.height, greaterThan(160));
      expect(collapsedPanel.height, lessThan(180));
      final chrome = ShellBottomChromeMetrics.fromMediaQuery(
        MediaQuery.of(tester.element(find.byType(NearbyScreen))),
      );
      expect(
        collapsedBottom.dy,
        closeTo(viewport.height - chrome.navigationSurfaceBottomInset - 24, 1),
      );

      await tester.tap(
        find.byKey(const ValueKey('nearby-compact-poi-blue-museum')),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey('nearby-poi-focus-stage')),
        findsOneWidget,
      );

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('nearby add place uses the City pin and suggestion flow', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedDiscoveryData(db);
    await _setViewport(tester, const Size(430, 932));
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final router = _router(home: const NearbyScreen());
    addTearDown(router.dispose);

    await tester.pumpWidget(
      _routerApp(
        db: db,
        router: router,
        locationService: _FakeLocationService(position: _testPosition),
        sharedPreferences: preferences,
      ),
    );
    await tester.pump();
    ProviderScope.containerOf(
      tester.element(find.byType(NearbyScreen)),
    ).read(currentTabProvider.notifier).update('nearby');
    await _pumpUntilFound(tester, find.text('Blue Museum'));

    await tester.tap(find.byIcon(Icons.add_location_alt_rounded));
    await tester.pumpAndSettle();

    // Pin placement is intentionally map-first: it must not cover the map
    // with an instruction card.
    expect(find.text('Move the map to place the pin.'), findsNothing);
    expect(find.text('Create'), findsNothing);
    final placementToolbar = find.byType(MapPinPlacementToolbar);
    expect(placementToolbar, findsOneWidget);
    expect(tester.getSize(placementToolbar).width, lessThanOrEqualTo(312));

    final placementContext = tester.element(placementToolbar);
    final viewport = MediaQuery.sizeOf(placementContext);
    final chrome = ShellBottomChromeMetrics.fromMediaQuery(
      MediaQuery.of(placementContext),
    );
    expect(
      tester.getRect(placementToolbar).bottom,
      lessThanOrEqualTo(
        viewport.height - chrome.protectedBottomInset - AppSpacing.xs,
      ),
    );

    await tester.tap(find.text('Continue'));
    // Reserving the editor flow removes the pin confirmation without
    // remounting the results dock in an empty/error state for one frame.
    await tester.pump();
    expect(find.byKey(const ValueKey('nearby-results-sheet')), findsNothing);
    expect(find.byKey(const ValueKey('nearby-sheet-empty')), findsNothing);
    await _pumpUntilFound(tester, find.text('Add new place'));

    expect(find.text('Add new place'), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets('add POI form preserves Nearby coordinate prefill', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedDiscoveryData(db);

    await tester.pumpWidget(
      _testApp(
        db: db,
        home: const AddPoiScreen(
          destinationId: 'istanbul',
          initialLat: 41,
          initialLon: 29,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('41.000000'), findsOneWidget);
    expect(find.text('29.000000'), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets('nearby permission state and large text keep bounded layout', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _setViewport(tester, const Size(430, 932));
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();

    final router = _router(home: const NearbyScreen());
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _routerApp(
        db: db,
        router: router,
        locationService: _FakeLocationService(
          errorKind: LocationServiceErrorKind.permissionDeniedForever,
        ),
        sharedPreferences: preferences,
        textScaler: const TextScaler.linear(2),
        mediaPadding: const EdgeInsets.only(bottom: 104),
      ),
    );
    await tester.pump();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NearbyScreen)),
    );
    container.read(currentTabProvider.notifier).update('nearby');

    await _pumpUntilFound(tester, find.byKey(const ValueKey('nearby-error')));

    expect(find.byType(NearbyLocationState), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('nearby-screen-viewport'))),
      const Size(430, 932),
    );
    expect(tester.takeException(), isNull);

    await _disposeWidgetTree(tester);
  });

  testWidgets('stats dashboard builds modern empty and data states', (
    tester,
  ) async {
    final emptyDb = AppDatabase.forTesting(NativeDatabase.memory());

    var router = _router(home: const StatsScreen());
    await tester.pumpWidget(_routerApp(db: emptyDb, router: router));
    await _pumpUntilFound(tester, find.text('Your insights will show up here'));

    expect(find.text('Statistics'), findsWidgets);
    expect(find.text('Your insights will show up here'), findsOneWidget);
    expect(find.byType(StatsStateCard), findsWidgets);

    await _disposeWidgetTree(tester);
    router.dispose();
    await emptyDb.close();

    final dataDb = AppDatabase.forTesting(NativeDatabase.memory());
    await _seedDiscoveryData(dataDb);

    router = _router(home: const StatsScreen());
    await tester.pumpWidget(_routerApp(db: dataDb, router: router));
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('stats-category-museum')),
    );

    expect(find.text('Statistics'), findsWidgets);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Memories'), findsWidgets);
    expect(find.byIcon(Icons.settings_outlined), findsNothing);
    expect(find.text('Most Photographed'), findsNothing);
    expect(find.text('Top Spots'), findsNothing);
    expect(find.byKey(const ValueKey('stats-category-museum')), findsOneWidget);
    expect(find.byIcon(Icons.museum_outlined), findsOneWidget);

    await _disposeWidgetTree(tester);
    router.dispose();
    await dataDb.close();
  });

  testWidgets(
    'stats keeps the Turkish best-month label and all 12 timeline months visible',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedDiscoveryData(db);
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'memory-july-1',
              poiId: const Value('blue-museum'),
              title: const Value('July memory 1'),
              entryDateTime: DateTime(2024, 7, 3).millisecondsSinceEpoch,
            ),
          );
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'memory-july-2',
              poiId: const Value('blue-museum'),
              title: const Value('July memory 2'),
              entryDateTime: DateTime(2024, 7, 4).millisecondsSinceEpoch,
            ),
          );
      await _setViewport(tester, const Size(430, 932));

      final router = _router(home: const StatsScreen());
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _routerApp(db: db, router: router, locale: const Locale('tr')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('stats-most-active-month')),
      );

      final mostActiveMonth = find.byKey(
        const ValueKey('stats-most-active-month'),
      );
      expect(mostActiveMonth, findsOneWidget);
      expect(find.text('Temmuz'), findsOneWidget);
      expect(tester.getSize(mostActiveMonth).width, closeTo(390, 1));
      expect(
        find.byKey(const ValueKey('stats-monthly-timeline')),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith(
                'stats-month-bar-',
              ),
        ),
        findsNWidgets(12),
      );
      expect(tester.takeException(), isNull);

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('stats activity cards and month bars open filtered memories', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedDiscoveryData(db);
    final now = DateTime.now();
    for (var index = 0; index < 2; index++) {
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'current-streak-$index',
              title: Value('Current streak $index'),
              entryDateTime: DateTime(
                now.year,
                now.month,
                now.day - index,
                12,
              ).millisecondsSinceEpoch,
            ),
          );
    }
    await _setViewport(tester, const Size(360, 800));

    final router = _router(home: const StatsScreen());
    addTearDown(router.dispose);
    await tester.pumpWidget(_routerApp(db: db, router: router));
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('stats-this-month')),
    );

    for (final key in const [
      'stats-this-month',
      'stats-this-year',
      'stats-current-streak',
      'stats-longest-streak',
    ]) {
      final card = find.byKey(ValueKey(key));
      await tester.ensureVisible(card);
      expect(
        tester
            .widget<InkWell>(
              find.descendant(of: card, matching: find.byType(InkWell)),
            )
            .onTap,
        isNotNull,
      );
    }

    final thisMonth = find.byKey(const ValueKey('stats-this-month'));
    await tester.ensureVisible(thisMonth);
    await tester.tap(thisMonth);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('feed-period-route')), findsOneWidget);
    expect(
      find.textContaining(
        'from=${now.year}-${now.month.toString().padLeft(2, '0')}-01',
      ),
      findsOneWidget,
    );
    router.pop();
    await tester.pumpAndSettle();

    final timeline = find.byKey(const ValueKey('stats-monthly-timeline'));
    await tester.ensureVisible(timeline);
    expect(
      find.descendant(
        of: timeline,
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
    );
    final currentMonth = find.byKey(
      ValueKey('stats-month-bar-${now.year}-${now.month}'),
    );
    await tester.tap(currentMonth);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('feed-period-route')), findsOneWidget);
    expect(
      find.textContaining(
        'to=${DateTime(now.year, now.month + 1).toIso8601String().substring(0, 10)}',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'countries destinations and places drilldowns render seeded cards',
    (tester) async {
      await _setViewport(tester, const Size(430, 932));
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedDiscoveryData(db);

      var router = _router(home: const CountriesScreen(mode: 'memory'));
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(db: db, router: router));
      await _pumpUntilFound(tester, find.text('Turkey'));

      expect(find.text('Countries with Memories'), findsWidgets);
      expect(find.text('Turkey'), findsOneWidget);
      expect(find.byType(StatsExplorerRow), findsWidgets);
      expect(
        find.byKey(const ValueKey('stats-country-flag-TR')),
        findsOneWidget,
      );
      await tester.runAsync(() async {
        await precacheImage(
          const AssetImage('assets/travel_book/flags/tr.png'),
          tester.element(find.byKey(const ValueKey('stats-country-flag-TR'))),
        );
      });
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/stats_memory_countries_430x932.png'),
      );
      await tester.enterText(
        find.byKey(const ValueKey('stats-explorer-search-field')),
        'Turkey',
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(StatsExplorerRow),
          matching: find.text('Turkey'),
        ),
        findsOneWidget,
      );

      await _disposeWidgetTree(tester);

      router = _router(home: const DestinationsScreen(mode: 'memory'));
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(db: db, router: router));
      await _pumpUntilFound(tester, find.text('Istanbul'));

      expect(find.text('Destinations with Memories'), findsWidgets);
      expect(find.text('Istanbul'), findsOneWidget);
      expect(find.byType(StatsExplorerRow), findsWidgets);
      expect(find.byIcon(Icons.arrow_back_rounded), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.text('Istanbul').hitTestable(), findsOneWidget);
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/stats_memory_cities_430x932.png'),
      );

      await _disposeWidgetTree(tester);

      router = _router(home: const PlacesScreen(mode: 'visited'));
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(db: db, router: router));
      await _pumpUntilFound(tester, find.text('Blue Museum'));

      expect(find.text('Visited Places'), findsWidgets);
      expect(find.text('Blue Museum'), findsOneWidget);
      expect(find.byType(StatsExplorerRow), findsWidgets);
      expect(find.byIcon(Icons.arrow_back_rounded), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.text('Blue Museum').hitTestable(), findsOneWidget);
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/stats_visited_places_430x932.png'),
      );

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('stats explorer collection remains usable at 200 percent text', (
    tester,
  ) async {
    await _setViewport(tester, const Size(360, 800));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: StatsPageShell(
            child: SafeArea(
              child: StatsExplorerList<String>(
                title: 'Countries with memories and a long heading',
                countLabel: '2 · Countries',
                searchHint: 'Search countries in your memories',
                clearSearchTooltip: 'Clear search',
                leading: const SizedBox.square(dimension: 48),
                items: const ['Türkiye', 'United States of America'],
                searchText: (item) => item,
                noResultsLabel: (query) => 'No results for $query',
                onRefresh: () async {},
                itemBuilder: (context, item, rank, isFirst, isLast) =>
                    StatsExplorerRow(
                      rank: rank,
                      isFirst: isFirst,
                      isLast: isLast,
                      leading: StatsCountryFlag(
                        countryCode: rank == 1 ? 'TR' : 'US',
                        semanticLabel: item,
                      ),
                      title: item,
                      subtitle: 'A deliberately long localized subtitle',
                      metrics: [
                        StatsInlineMetric(
                          icon: Icons.auto_stories_rounded,
                          label: '128 memories with a long localized label',
                          color: AppTheme.statusColor(
                            'visited',
                            AppColorTokens.light,
                          ),
                        ),
                      ],
                      onTap: () {},
                    ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StatsExplorerRow), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('share map builds modern composer shell and actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedDiscoveryData(db);

    await tester.pumpWidget(_testApp(db: db, home: const ShareMapScreen()));
    final copy = MemoryMapLocalizations.of(
      tester.element(find.byType(ShareMapScreen)),
    );
    for (
      var i = 0;
      i < 30 && find.text(copy.shareMapSave).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text(copy.shareMapTitle), findsWidgets);
    expect(find.text('Customize'), findsNothing);
    expect(find.text(copy.shareMapSave), findsOneWidget);
    expect(find.text(copy.shareMapShare), findsOneWidget);
    expect(find.byType(StatsPageHeader), findsNothing);
    expect(find.byKey(const Key('share-map-main-preview')), findsOneWidget);
    expect(find.byKey(const Key('share-map-inline-controls')), findsOneWidget);
    expect(find.text('Preset'), findsNothing);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(find.byType(TextField), findsNothing);
    final postFormat = find.byKey(const ValueKey('share-map-format-post'));
    final darkTheme = find.byKey(const ValueKey('share-map-theme-dark'));
    expect(
      tester.getTopLeft(postFormat).dy,
      closeTo(tester.getTopLeft(darkTheme).dy, 1),
    );
    expect(
      find.descendant(of: postFormat, matching: find.byType(Icon)),
      findsNothing,
    );

    final postSize = tester.getSize(
      find.byKey(const Key('share-map-main-preview')),
    );
    expect(postSize.aspectRatio, closeTo(1, 0.01));

    final storyFormat = find.byKey(const ValueKey('share-map-format-story'));
    await tester.ensureVisible(storyFormat);
    await tester.tap(storyFormat);
    await tester.pumpAndSettle();
    final storySize = tester.getSize(
      find.byKey(const Key('share-map-main-preview')),
    );
    expect(storySize.aspectRatio, closeTo(9 / 16, 0.01));
    expect(storySize.height, greaterThan(storySize.width));
    tester.view.physicalSize = const Size(832, 384);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('share-map-landscape')), findsOneWidget);
    final landscapePreview = tester.getSize(
      find.byKey(const Key('share-map-main-preview')),
    );
    expect(landscapePreview.height, greaterThan(100));
    expect(landscapePreview.aspectRatio, closeTo(9 / 16, 0.01));
    expect(find.text(copy.shareMapSave).hitTestable(), findsOneWidget);
    expect(find.text(copy.shareMapShare).hitTestable(), findsOneWidget);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(find.text(copy.shareMapSave).hitTestable(), findsOneWidget);
    expect(find.text(copy.shareMapShare).hitTestable(), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('share-map-main-preview'))).height,
      greaterThan(100),
    );
    expect(tester.takeException(), isNull);
    tester.platformDispatcher.clearTextScaleFactorTestValue();

    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(TextField), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'My travel map');
    await tester.pump();
    expect(find.text('Save'), findsNothing);
    expect(find.text('Share'), findsNothing);
    expect(tester.takeException(), isNull);

    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);

    final plannedLayer = find.byKey(const ValueKey('share-map-layer-planned'));
    await tester.ensureVisible(plannedLayer);
    await tester.tap(plannedLayer);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    await _disposeWidgetTree(tester);
  });

  test('batch 3 helper files stay presentation-only', () {
    final nearbySource = File(
      'lib/features/nearby/presentation/nearby_ui.dart',
    ).readAsStringSync();
    final statsSource = File(
      'lib/features/stats/presentation/stats_ui.dart',
    ).readAsStringSync();

    expect(
      nearbySource,
      isNot(contains(RegExp('providers|database|go_router|map_engine'))),
    );
    expect(
      statsSource,
      isNot(contains(RegExp('providers|database|go_router|map_engine'))),
    );
  });
}

GoRouter _router({required Widget home}) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const Scaffold(body: Text('settings')),
      ),
      GoRoute(
        path: '/feed',
        builder: (_, state) => Scaffold(
          key: const ValueKey('feed-period-route'),
          body: Text(state.uri.toString()),
        ),
      ),
      GoRoute(
        path: '/country/:id',
        builder: (_, _) => const Scaffold(body: Text('country')),
      ),
      GoRoute(
        path: '/country/:id/destination/:destinationId',
        builder: (_, _) => const Scaffold(body: Text('city')),
      ),
      GoRoute(
        path: '/poi/:id',
        builder: (_, _) => const Scaffold(body: Text('poi')),
      ),
      GoRoute(
        path: '/destination/:destinationId/poi/new',
        builder: (_, state) => Scaffold(
          body: Text(
            'new poi ${state.uri.queryParameters['lat']}/'
            '${state.uri.queryParameters['lon']}',
          ),
        ),
      ),
    ],
  );
}

Widget _routerApp({
  required AppDatabase db,
  required GoRouter router,
  LocationService? locationService,
  SharedPreferences? sharedPreferences,
  TextScaler textScaler = TextScaler.noScaling,
  EdgeInsets mediaPadding = EdgeInsets.zero,
  Locale? locale,
}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      geoActivationProvider.overrideWith((ref) async {
        final activation = await openVNextTestGeoActivation();
        ref.onDispose(() => activation.worker.close());
        return activation;
      }),
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
      if (locationService != null)
        locationServiceProvider.overrideWithValue(locationService),
      sharedPreferencesProvider.overrideWithValue(
        sharedPreferences ?? _sharedPreferences,
      ),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      locale: locale ?? const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: textScaler, padding: mediaPadding),
        child: child!,
      ),
    ),
  );
}

Widget _testApp({required AppDatabase db, required Widget home}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      geoActivationProvider.overrideWith((ref) async {
        final activation = await openVNextTestGeoActivation();
        ref.onDispose(() => activation.worker.close());
        return activation;
      }),
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
      sharedPreferencesProvider.overrideWithValue(_sharedPreferences),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      home: home,
    ),
  );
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

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int attempts = 30,
}) async {
  for (
    var attempt = 0;
    attempt < attempts && finder.evaluate().isEmpty;
    attempt++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsWidgets);
}

final _testPosition = Position(
  longitude: 29,
  latitude: 41,
  timestamp: DateTime.fromMillisecondsSinceEpoch(0),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

class _FakeLocationService extends LocationService {
  final Position? position;
  final LocationServiceErrorKind errorKind;

  _FakeLocationService({
    this.position,
    this.errorKind = LocationServiceErrorKind.none,
  });

  @override
  LocationServiceErrorKind get lastErrorKind => errorKind;

  @override
  bool get lastErrorWasPermissionIssue =>
      errorKind == LocationServiceErrorKind.permissionDenied ||
      errorKind == LocationServiceErrorKind.permissionDeniedForever;

  @override
  Future<Position?> getCurrentPosition() async => position;

  @override
  Stream<Position> watchPosition({
    int distanceFilter = 30,
    Duration? interval,
  }) => Stream<Position>.multi((_) {});
}

Future<void> _seedDiscoveryData(AppDatabase db) async {
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-1',
          poiId: const Value('blue-museum'),
          travelPlaceId: const Value('istanbul'),
          title: const Value('Museum day'),
          note: const Value('A calm visit'),
          entryDateTime: DateTime(2024, 5, 3).millisecondsSinceEpoch,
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
