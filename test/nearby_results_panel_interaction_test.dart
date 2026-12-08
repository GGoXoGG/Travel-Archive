import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/nearby/application/nearby_discovery_provider.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_list_sheet.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('landscape rail remains bounded at fractional heights', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _setViewport(tester, const Size(808, 384));
    await tester.pumpWidget(
      await _panelHarness(db: db, poiCount: 4, sheetBottomInset: 104),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final height in [360.0, 390.0, 430.0, 540.0, 620.0]) {
      tester.view.physicalSize = Size(808, height);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'landscape height $height',
      );
    }
    await tester.tap(find.byKey(const ValueKey('nearby-sheet-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nearby-expanded-list')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Nearby panel captures padded touches while map stays live outside',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      var mapDowns = 0;
      var mapMoves = 0;

      await _setViewport(tester, const Size(430, 932));
      await tester.pumpWidget(
        await _panelHarness(
          db: db,
          onMapDown: () => mapDowns++,
          onMapMove: () => mapMoves++,
        ),
      );
      await tester.pumpAndSettle();

      final panel = find.byKey(const ValueKey('nearby-results-dock-surface'));
      final rect = tester.getRect(panel);

      // This is a rounded-corner/padded panel pixel, not a card or button.
      await tester.tapAt(rect.topLeft + const Offset(2, 2));
      expect(mapDowns, 0);

      final drag = await tester.startGesture(rect.center);
      await drag.moveBy(const Offset(0, -180));
      await drag.up();
      await tester.pumpAndSettle();
      expect(mapDowns, 0);
      expect(mapMoves, 0);

      await tester.tapAt(const Offset(24, 120));
      expect(mapDowns, 1);
    },
  );

  testWidgets('Nearby results use deterministic two-state sheet gestures', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(await _panelHarness(db: db));
    await tester.pumpAndSettle();

    final panel = find.byKey(const ValueKey('nearby-results-dock-surface'));
    final collapsedHeight = tester.getSize(panel).height;

    // A small partial drag returns to the compact snap state.
    await tester.timedDrag(
      panel,
      const Offset(0, -56),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nearby-expanded-list')), findsNothing);
    expect(tester.getSize(panel).height, closeTo(collapsedHeight, 1));

    // A regular upward swipe lands on the expanded snap and changes from the
    // three-card page to the vertical list.
    await tester.drag(panel, const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nearby-expanded-list')), findsOneWidget);

    await tester.drag(panel, const Offset(0, 180));
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).height, closeTo(collapsedHeight, 1));

    await tester.drag(panel, const Offset(0, -360));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nearby-expanded-list')), findsOneWidget);

    await tester.drag(panel, const Offset(0, 360));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nearby-expanded-list')), findsNothing);
    expect(tester.getSize(panel).height, closeTo(collapsedHeight, 1));
  });

  testWidgets(
    'horizontal paging remains compact and rapid toggles reverse cleanly',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _setViewport(tester, const Size(430, 932));
      await tester.pumpWidget(await _panelHarness(db: db));
      await tester.pumpAndSettle();

      final panel = find.byKey(const ValueKey('nearby-results-dock-surface'));
      final collapsedHeight = tester.getSize(panel).height;
      await tester.drag(
        find.byKey(const ValueKey('nearby-compact-explorer')),
        const Offset(-180, 0),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('nearby-expanded-list')), findsNothing);
      expect(tester.getSize(panel).height, closeTo(collapsedHeight, 1));

      // The second toggle reverses the in-flight request instead of leaving an
      // intermediate panel extent or a competing animation behind.
      await tester.tap(find.byKey(const ValueKey('nearby-sheet-toggle')));
      await tester.pump(const Duration(milliseconds: 70));
      await tester.tap(find.byKey(const ValueKey('nearby-sheet-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('nearby-expanded-list')), findsNothing);
      expect(tester.getSize(panel).height, closeTo(collapsedHeight, 1));
    },
  );

  testWidgets('an upward swipe on a colored compact card opens the list', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(await _panelHarness(db: db, poiCount: 3));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const ValueKey('nearby-compact-poi-otm:nearby-0')),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nearby-expanded-list')), findsOneWidget);
  });

  testWidgets(
    'a short expanded result list still collapses on a downward drag',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _setViewport(tester, const Size(430, 932));
      await tester.pumpWidget(await _panelHarness(db: db, poiCount: 1));
      await tester.pumpAndSettle();

      final panel = find.byKey(const ValueKey('nearby-results-dock-surface'));
      final collapsedHeight = tester.getSize(panel).height;

      await tester.drag(panel, const Offset(0, -160));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('nearby-expanded-list')),
        findsOneWidget,
      );

      // A one-item list has no natural scroll range. This must still hand its
      // top-edge downward gesture to the sheet rather than becoming a dead
      // zone above the map.
      // The expanded state must not require dragging halfway through the
      // sheet. A small top-edge pull is an explicit collapse gesture.
      await tester.drag(panel, const Offset(0, 48));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('nearby-expanded-list')), findsNothing);
      expect(tester.getSize(panel).height, closeTo(collapsedHeight, 1));
    },
  );

  testWidgets('one, two, and three compact cards share one rail height', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _setViewport(tester, const Size(430, 932));
    final heights = <double>[];

    for (final poiCount in <int>[1, 2, 3]) {
      await tester.pumpWidget(await _panelHarness(db: db, poiCount: poiCount));
      await tester.pumpAndSettle();
      heights.add(
        tester
            .getSize(
              find.byKey(const ValueKey('nearby-compact-poi-otm:nearby-0')),
            )
            .height,
      );
    }

    expect(heights[1], closeTo(heights[0], 1));
    expect(heights[2], closeTo(heights[0], 1));
  });

  testWidgets(
    'expanded list scrolls, then hands a top-edge downward drag back to the sheet',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _setViewport(tester, const Size(430, 932));
      await tester.pumpWidget(await _panelHarness(db: db, poiCount: 9));
      await tester.pumpAndSettle();

      final panel = find.byKey(const ValueKey('nearby-results-dock-surface'));
      await tester.drag(panel, const Offset(0, -360));
      await tester.pumpAndSettle();
      final expanded = find.byKey(const ValueKey('nearby-expanded-list'));
      expect(expanded, findsOneWidget);
      final scrollView = find.byType(CustomScrollView);

      await tester.drag(scrollView, const Offset(0, -160));
      await tester.pumpAndSettle();
      expect(expanded, findsOneWidget);

      await tester.drag(scrollView, const Offset(0, 700));
      await tester.pumpAndSettle();

      // Once the list has returned to offset zero, the next downward gesture
      // is owned by the sheet rather than leaking into the map or sticking.
      await tester.drag(panel, const Offset(0, 360));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('nearby-expanded-list')), findsNothing);
    },
  );

  testWidgets('Nearby panel remains bounded at 200 percent text scaling', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      await _panelHarness(db: db, textScaler: const TextScaler.linear(2)),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('nearby-results-dock-surface')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long selected place name fits the compact focus dock', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      await _panelHarness(
        db: db,
        poiCount: 1,
        selectedPoiXid: 'otm:nearby-0',
        firstPoiName: 'Şht. Orgeneral Hulusi Sayın Parkı',
        sheetBottomInset: 104,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('nearby-poi-focus-stage')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.add_a_photo_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'visited focus refreshes independent wishlist without changing primary status',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _setViewport(tester, const Size(430, 932));
      for (final wishlisted in [false, true, false]) {
        await tester.pumpWidget(
          await _panelHarness(
            db: db,
            poiCount: 1,
            selectedPoiXid: 'otm:nearby-0',
            status: 'visited',
            isWishlisted: wishlisted,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byIcon(
            wishlisted ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
          ),
          findsOneWidget,
        );
        expect(
          find.byIcon(
            wishlisted ? Icons.bookmark_add_outlined : Icons.bookmark_rounded,
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'landscape focus keeps every action scroll reachable scale=$scale',
      (tester) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        await _setViewport(tester, const Size(832, 384));
        await tester.pumpWidget(
          await _panelHarness(
            db: db,
            poiCount: 1,
            selectedPoiXid: 'otm:nearby-0',
            sheetBottomInset: 88,
            textScaler: TextScaler.linear(scale),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('nearby-landscape-panel')),
          findsOneWidget,
        );
        for (final icon in [
          Icons.add_a_photo_rounded,
          Icons.directions_walk_rounded,
          Icons.bookmark_add_outlined,
        ]) {
          final action = find.byIcon(icon);
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          expect(action.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        tester.view.physicalSize = const Size(384, 832);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('nearby-poi-focus-stage')),
          findsOneWidget,
        );
        tester.view.physicalSize = const Size(832, 384);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('nearby-landscape-panel')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('selected place focus remains bounded at 200 percent text', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      await _panelHarness(
        db: db,
        poiCount: 1,
        selectedPoiXid: 'otm:nearby-0',
        firstPoiName: 'Şht. Orgeneral Hulusi Sayın Parkı',
        sheetBottomInset: 104,
        textScaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('nearby-poi-focus-stage')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}

Future<Widget> _panelHarness({
  required AppDatabase db,
  VoidCallback? onMapDown,
  VoidCallback? onMapMove,
  int poiCount = 4,
  TextScaler textScaler = TextScaler.noScaling,
  String? selectedPoiXid,
  String? firstPoiName,
  double sheetBottomInset = 0,
  String status = 'default',
  bool isWishlisted = false,
}) async {
  final preferences = await SharedPreferences.getInstance();
  final pois = List<NearbyPoiItem>.generate(
    poiCount,
    (index) => NearbyPoiItem(
      key: 'otm:nearby-$index',
      localPoiId: null,
      name: index == 0 && firstPoiName != null
          ? firstPoiName
          : 'Nearby place ${index + 1}',
      type: index.isEven ? 'museum' : 'park',
      kinds: index.isEven ? 'museums' : 'parks',
      rate: 3,
      lat: 41 + index / 1000,
      lng: 29 + index / 1000,
      status: status,
      isWishlisted: isWishlisted,
      memoryCount: 0,
      destinationStableId: 'test-dest',
      source: NearbyPoiItemSource.reference,
    ),
  );
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      sharedPreferencesProvider.overrideWithValue(preferences),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => onMapDown?.call(),
                onPointerMove: (_) => onMapMove?.call(),
                child: const ColoredBox(color: Color(0xFFE9EFEA)),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              right: 0,
              bottom: sheetBottomInset,
              child: NearbyListSheet(
                userLat: 41,
                userLon: 29,
                refreshTick: 1,
                selectedPoiXid: selectedPoiXid,
                poisAsync: AsyncData<List<NearbyPoiItem>>(pois),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
