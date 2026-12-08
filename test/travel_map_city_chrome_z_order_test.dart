import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/widgets/map_place_creation_controls.dart';
import 'package:travel_archive/app/design/app_spacing.dart';
import 'package:travel_archive/features/place_map/domain/poi_display.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_city_chrome.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  testWidgets('selected memory plane is above popup and below modal sheet', (
    tester,
  ) async {
    const overlayKey = ValueKey('overlay-plane');
    const mapKey = ValueKey('map-plane');
    const headerKey = ValueKey('header-plane');
    const controlsKey = ValueKey('controls-plane');
    const popupKey = ValueKey('popup-plane');
    const previewKey = ValueKey('memory-preview-plane');
    const sheetKey = ValueKey('modal-sheet-plane');
    const place = TravelDestination(
      id: 'ankara',
      countryId: 'TR',
      name: 'Ankara',
      source: 'geo_vnext',
      hydrationState: 'complete',
      status: 'default',
      lat: 39.9334,
      lon: 32.8597,
      featureCode: 'PPLC',
      adminLevel: 1,
      population: 5800000,
      importanceScore: 1,
      isLoaded: true,
      poiHydrationState: 'complete',
      isCapital: true,
      userPromoted: false,
    );
    const poi = Poi(
      id: 'augustus',
      travelPlaceId: 'ankara',
      name: 'Augustus Tapinagi',
      source: 'geo_vnext',
      hydrationState: 'complete',
      type: 'historic',
      status: 'visited',
      lat: 39.9412,
      lon: 32.8542,
      isPredefined: true,
      isUserCreated: false,
    );
    final selected = PoiDisplay.fromPoi(
      poi: poi,
      displayName: 'Augustus Tapinagi',
      nameSource: PoiDisplayNameSource.canonical,
    );
    void noop() {}

    Future<void> pumpChrome({
      bool adding = false,
      double safeBottom = 0,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivityStatusProvider.overrideWith(
              (ref) => Stream<bool>.value(false),
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQueryData(
                size: const Size(800, 600),
                padding: EdgeInsets.only(bottom: safeBottom),
                viewPadding: EdgeInsets.only(bottom: safeBottom),
              ),
              child: child!,
            ),
            theme: AppTheme.lightTheme,
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            home: Scaffold(
              body: TravelMapCityChrome(
                mapSurface: const SizedBox.expand(),
                poiSheet: const SizedBox(height: 100),
                place: place,
                poiSummary: '1 place',
                poiLoadingLabel: 'Loading',
                categories: const <TravelMapChromeCategory>[
                  TravelMapChromeCategory(key: null, icon: Icons.apps),
                ],
                selectedCategory: null,
                isViewLoading: false,
                outsideDownloadedCoverage: false,
                offlineCoverageMessage: '',
                offlineCoverageActionLabel: '',
                canReturnToOfflineCoverage: false,
                isThreeDimensional: true,
                currentBearing: 0,
                selectedPoi: selected,
                memoryPreview: const SizedBox(
                  key: previewKey,
                  width: 128,
                  height: 84,
                ),
                overlayPlaneKey: overlayKey,
                mapRectKey: mapKey,
                headerKey: headerKey,
                controlsKey: controlsKey,
                popupKey: popupKey,
                sheetKey: sheetKey,
                isAddingPlace: adding,
                onBack: noop,
                onBrowseList: noop,
                onCategoryTap: (_) {},
                categoryLabel: (_, _) => 'All',
                onReturnToOfflineCoverage: noop,
                onToggleDimension: noop,
                onResetOrientation: noop,
                onFocusCurrentLocation: noop,
                onStartAdd: noop,
                onCancelAdd: noop,
                onConfirmAdd: noop,
              ),
            ),
          ),
        ),
      );
    }

    await pumpChrome();
    await tester.pump();

    final stack = tester.widget<Stack>(find.byKey(overlayKey));
    final popupIndex = stack.children.indexWhere(
      (child) => child.key == popupKey,
    );
    final previewIndex = stack.children.indexWhere(
      (child) => child.key == previewKey,
    );
    final modalSheetIndex = stack.children.indexWhere(
      (child) => child.key == sheetKey,
    );
    expect(popupIndex, greaterThanOrEqualTo(0));
    expect(previewIndex, greaterThan(popupIndex));
    expect(modalSheetIndex, greaterThan(previewIndex));

    // The placement toolbar should reserve the OS inset once, on both phones.
    for (final inset in [24.0, 34.0]) {
      await pumpChrome(adding: true, safeBottom: inset);
      await tester.pump();
      final viewport = tester.getRect(find.byKey(overlayKey));
      final toolbar = tester.getRect(find.byType(MapPinPlacementToolbar));
      expect(viewport.bottom - toolbar.bottom, inset + AppSpacing.lg);
    }
  });
}
