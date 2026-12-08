import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/widgets/app_search_field.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';
import 'package:travel_archive/core/widgets/geo_entity_top_bar.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/place_map/domain/poi_display.dart';
import 'package:travel_archive/features/poi/presentation/poi_ui.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_basics.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_chrome.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_poi_sheet.dart';
import 'package:travel_archive/features/travel_place/presentation/travel_place_ui.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  testWidgets('compact semantic metrics match the density acceptance band', (
    tester,
  ) async {
    late AppLayoutMetrics metrics;
    await tester.pumpWidget(
      _app(
        child: Builder(
          builder: (context) {
            metrics = AppLayoutMetrics.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(metrics.childHeaderTop, lessThanOrEqualTo(12));
    expect(metrics.searchFieldMinHeight, inInclusiveRange(52, 56));
    expect(metrics.chipVisualHeight, inInclusiveRange(36, 40));
    expect(metrics.compactActionVisualHeight, inInclusiveRange(40, 44));
  });

  testWidgets('POI empty state fills the same content width as detail cards', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        child: const SizedBox(
          width: 360,
          child: PoiStateCard(
            icon: Icons.camera_alt_outlined,
            title: 'No memories yet',
            subtitle: 'Add the first memory for this place.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(EditorialCard)).width, 320);
  });

  testWidgets('search has one 54dp surface and grows without clipping', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _app(
        child: AppSearchField(
          controller: controller,
          hintText: 'Country, city or place',
          onChanged: (_) {},
        ),
      ),
    );
    expect(tester.getSize(find.byType(AppSearchField)).height, 54);

    await tester.pumpWidget(
      _app(
        textScaler: const TextScaler.linear(1.6),
        child: AppSearchField(
          controller: controller,
          hintText: 'A deliberately long localized search hint',
          onChanged: (_) {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(AppSearchField)).height,
      greaterThanOrEqualTo(54),
    );
  });

  testWidgets('compact visuals preserve 48dp interactive geometry', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EditorialIconButton(icon: Icons.close, size: 40, onPressed: () {}),
            TravelMapActionChip(
              icon: Icons.place,
              label: 'Places',
              color: Colors.teal,
              onTap: () {},
            ),
          ],
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(EditorialIconButton)),
      const Size(48, 48),
    );
    expect(tester.getSize(find.byType(TravelMapActionChip)).height, 48);
  });

  testWidgets('entity top bar leaves a small gap between round actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        child: GeoEntityTopBar(
          title: 'Ankara',
          collapsed: false,
          onBack: () {},
          actions: [
            GeoEntityTopBarAction(
              icon: Icons.map_outlined,
              label: 'Map',
              onPressed: () {},
            ),
            GeoEntityTopBarAction(
              icon: Icons.info_outline_rounded,
              label: 'Guide',
              onPressed: () {},
            ),
            GeoEntityTopBarAction(
              icon: Icons.add_location_alt_rounded,
              label: 'Add place',
              onPressed: () {},
            ),
          ],
        ),
      ),
    );

    final mapRect = tester.getRect(find.byIcon(Icons.map_outlined));
    final guideRect = tester.getRect(find.byIcon(Icons.info_outline_rounded));
    expect(guideRect.center.dx - mapRect.center.dx, 48 + AppSpacing.xxs);
  });

  testWidgets('POI peek stays compact and large text stacks without clipping', (
    tester,
  ) async {
    const poi = Poi(
      id: 'density-poi',
      travelPlaceId: 'city',
      name: 'A long localized museum name',
      source: 'test',
      hydrationState: 'complete',
      type: 'museum',
      status: 'visited',
      lat: 41,
      lon: 29,
      isPredefined: true,
      isUserCreated: false,
    );
    final display = PoiDisplay.fromPoi(
      poi: poi,
      displayName: poi.name,
      nameSource: PoiDisplayNameSource.canonical,
    );

    Widget peek() => TravelMapPoiPopupCard(
      poi: display,
      onClose: () {},
      onTap: () {},
      onAddMemory: () {},
      onDirections: () {},
      onShare: () {},
    );

    await tester.pumpWidget(_app(child: peek()));
    expect(
      tester.getSize(find.byType(TravelMapPoiPopupCard)).height,
      lessThanOrEqualTo(travelPlacePoiSheetPeekContentHeight),
    );

    await tester.pumpWidget(
      _app(textScaler: const TextScaler.linear(1.6), child: peek()),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(TravelMapPoiPopupCard)).height,
      lessThanOrEqualTo(travelPlacePoiSheetPeekContentHeightForTextScale(1.6)),
    );
  });

  testWidgets('browse to selected POI keeps one sheet controller attachment', (
    tester,
  ) async {
    const poi = Poi(
      id: 'selected-poi',
      travelPlaceId: 'city',
      name: 'Museum',
      source: 'test',
      hydrationState: 'complete',
      type: 'museum',
      status: 'default',
      lat: 41,
      lon: 29,
      isPredefined: true,
      isUserCreated: false,
    );
    final display = PoiDisplay.fromPoi(
      poi: poi,
      displayName: poi.name,
      nameSource: PoiDisplayNameSource.canonical,
    );
    final sheetController = DraggableScrollableController();
    final searchController = TextEditingController();
    final searchFocusNode = FocusNode();
    final sheetKey = GlobalKey();
    addTearDown(sheetController.dispose);
    addTearDown(searchController.dispose);
    addTearDown(searchFocusNode.dispose);
    PoiDisplay? selected;
    late StateSetter rebuild;

    await tester.pumpWidget(
      _app(
        child: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return TravelMapPoiSheet(
              sheetKey: sheetKey,
              controller: sheetController,
              searchController: searchController,
              searchFocusNode: searchFocusNode,
              pois: [display],
              totalPoiCount: 1,
              visiblePoiCount: 1,
              hasViewError: false,
              poiCountSummary: (total, visible) => '$visible places',
              onSearchChanged: (_) {},
              onDrag: (_) {},
              onDragEnd: (_) async {},
              onPoiSelected: (_) {},
              onMarkPoiVisited: (_) {},
              selectedPoi: selected,
              onCloseSelectedPoi: () => rebuild(() => selected = null),
              onOpenSelectedPoi: () {},
              onAddMemoryForSelectedPoi: () {},
              onDirectionsForSelectedPoi: () {},
              onShareSelectedPoi: () {},
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(sheetController.isAttached, isTrue);

    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    expect(searchFocusNode.hasFocus, isTrue);

    rebuild(() => selected = display);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(sheetController.isAttached, isTrue);
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);

    final selectedSurface = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(DraggableScrollableSheet),
            matching: find.byType(Container),
          ),
        )
        .firstWhere((container) {
          final decoration = container.decoration;
          return decoration is BoxDecoration &&
              decoration.borderRadius ==
                  const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.xl),
                  );
        });
    final selectedDecoration = selectedSurface.decoration! as BoxDecoration;
    expect(selectedSurface.clipBehavior, Clip.antiAlias);
    expect(selectedDecoration.border, isNull);
    expect(selectedDecoration.boxShadow, isEmpty);
    expect(
      tester.getSize(find.byType(TravelMapSheetHandle)),
      const Size(40, 5),
    );

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('selected-poi-selected-poi')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('poi-browser')), findsOne);
    expect(find.byType(FadeTransition), findsWidgets);
    final scrollController = tester
        .widget<ListView>(
          find.descendant(
            of: find.byKey(const ValueKey('poi-browser')),
            matching: find.byType(ListView),
          ),
        )
        .controller!;
    expect(scrollController.positions, hasLength(1));
    // Exercise interruptions before the swap animation can finish.
    for (var i = 0; i < 6; i++) {
      rebuild(() => selected = i.isEven ? display : null);
      await tester.pump(const Duration(milliseconds: 16));
      expect(scrollController.positions, hasLength(1));
      expect(scrollController.position, isNotNull);
      expect(tester.takeException(), isNull);
    }

    await tester.pump(AppMotion.contentSwap);
    expect(
      find.byKey(const ValueKey('selected-poi-selected-poi')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('poi-browser')), findsOne);
  });
}

Widget _app({
  required Widget child,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    home: MediaQuery(
      data: MediaQueryData(size: const Size(360, 780), textScaler: textScaler),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}
