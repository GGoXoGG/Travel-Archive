import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/poi/poi_category_catalog.dart';
import '../../../../core/widgets/localized_name_text.dart';
import '../../../../core/widgets/map_place_creation_controls.dart';
import '../../../../core/widgets/map_place_picker_pin.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../place_map/domain/poi_display.dart';
import '../travel_place_ui.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_chrome.dart';

/// Immutable category metadata for the City Map chrome.
class TravelMapChromeCategory {
  const TravelMapChromeCategory({required this.key, required this.icon});

  final String? key;
  final IconData icon;
}

/// Categories exposed beside "Search new places" on a city map.
///
/// They deliberately come from the complete surface set rather than the
/// currently filtered markers: selecting a category must not make the other
/// available category controls disappear.  This mirrors the city list's
/// category behavior while keeping the map controls truthful for each city.
List<TravelMapChromeCategory> travelMapAvailableCategories(
  Iterable<String> poiTypes, {
  String Function(String type)? labelFor,
}) {
  final types = PoiCategoryCatalog.presentKeysByCount(
    poiTypes,
    labelFor: labelFor,
  );

  return <TravelMapChromeCategory>[
    const TravelMapChromeCategory(key: null, icon: Icons.apps_rounded),
    ...types.map(
      (type) =>
          TravelMapChromeCategory(key: type, icon: travelPlaceTypeIcon(type)),
    ),
  ];
}

/// Stateless City Map chrome layered over the native map surface.
///
/// The route host supplies state snapshots and narrow user-intent callbacks.
/// This widget never changes map, provider, navigation, or selection state.
class TravelMapCityChrome extends StatelessWidget {
  const TravelMapCityChrome({
    super.key,
    required this.mapSurface,
    required this.poiSheet,
    required this.place,
    required this.poiSummary,
    required this.poiLoadingLabel,
    required this.categories,
    required this.selectedCategory,
    required this.isViewLoading,
    required this.outsideDownloadedCoverage,
    required this.offlineCoverageMessage,
    required this.offlineCoverageActionLabel,
    required this.canReturnToOfflineCoverage,
    required this.isThreeDimensional,
    required this.currentBearing,
    required this.selectedPoi,
    required this.memoryPreview,
    required this.overlayPlaneKey,
    required this.mapRectKey,
    required this.headerKey,
    required this.controlsKey,
    required this.popupKey,
    required this.sheetKey,
    required this.isAddingPlace,
    required this.onBack,
    required this.onBrowseList,
    required this.onCategoryTap,
    required this.categoryLabel,
    required this.onReturnToOfflineCoverage,
    required this.onToggleDimension,
    required this.onResetOrientation,
    required this.onFocusCurrentLocation,
    required this.onStartAdd,
    required this.onCancelAdd,
    required this.onConfirmAdd,
  });

  final Widget mapSurface;
  final Widget poiSheet;
  final TravelDestination place;
  final String poiSummary;
  final String poiLoadingLabel;
  final List<TravelMapChromeCategory> categories;
  final String? selectedCategory;
  final bool isViewLoading;
  final bool outsideDownloadedCoverage;
  final String offlineCoverageMessage;
  final String offlineCoverageActionLabel;
  final bool canReturnToOfflineCoverage;
  final bool isThreeDimensional;
  final double currentBearing;
  final PoiDisplay? selectedPoi;
  final Widget memoryPreview;
  final Key overlayPlaneKey;
  final Key mapRectKey;
  final Key headerKey;
  final Key controlsKey;
  final Key popupKey;
  final Key sheetKey;
  final bool isAddingPlace;
  final VoidCallback onBack;
  final VoidCallback onBrowseList;
  final ValueChanged<String?> onCategoryTap;
  final String Function(BuildContext context, String? category) categoryLabel;
  final VoidCallback onReturnToOfflineCoverage;
  final VoidCallback onToggleDimension;
  final VoidCallback onResetOrientation;
  final VoidCallback onFocusCurrentLocation;
  final VoidCallback onStartAdd;
  final VoidCallback onCancelAdd;
  final VoidCallback onConfirmAdd;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final mapControlsBottom =
        travelPlacePoiSheetCollapsedContentHeight +
        MediaQuery.viewPaddingOf(context).bottom +
        AppSpacing.md -
        AppSpacing.sm;
    final selected = selectedPoi;
    return Stack(
      key: overlayPlaneKey,
      children: [
        KeyedSubtree(key: mapRectKey, child: mapSurface),
        SafeArea(
          key: headerKey,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    TravelMapCircleButton(
                      icon: Icons.arrow_back,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onTap: onBack,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TravelMapTitleCard(
                        title: LocalizedPlaceNameText(
                          place: place,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: poiSummary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    TravelMapCircleButton(
                      icon: Icons.list_rounded,
                      tooltip: context.l10n.a11yBrowseList,
                      onTap: onBrowseList,
                    ),
                  ],
                ),
                if (selected == null && !isAddingPlace) ...[
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 48,
                    // Keep the screen-anchored native attribution button's
                    // lane free on both Android and iOS.
                    child: Padding(
                      padding: const EdgeInsets.only(right: 40),
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.zero,
                        children: [
                          ...categories.map((category) {
                            final selected = selectedCategory == category.key;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: TravelMapActionChip(
                                icon: category.icon,
                                selected: selected,
                                label: categoryLabel(context, category.key),
                                color: selected
                                    ? colors.visited
                                    : colors.accentWarm,
                                onTap: () => onCategoryTap(category.key),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (isViewLoading)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TravelMapActionChip(
                      icon: Icons.sync_rounded,
                      label: poiLoadingLabel,
                      color: colors.visited,
                      loading: true,
                    ),
                  )
                else if (outsideDownloadedCoverage)
                  TravelMapOfflineCoveragePrompt(
                    message: offlineCoverageMessage,
                    actionLabel: offlineCoverageActionLabel,
                    onReturn: canReturnToOfflineCoverage
                        ? onReturnToOfflineCoverage
                        : null,
                  ),
              ],
            ),
          ),
        ),
        if (selected == null)
          Positioned(
            key: controlsKey,
            bottom: mapControlsBottom,
            right: AppSpacing.md,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surfaceGlassLike,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: colors.outlineSoft),
                    boxShadow: AppShadows.softCard,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxs),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TravelMapChromeButton(
                          icon: isThreeDimensional
                              ? Icons.view_in_ar_rounded
                              : Icons.map_rounded,
                          tooltip: isThreeDimensional
                              ? context.l10n.travelMapSwitchTo2d
                              : context.l10n.travelMapSwitchTo3d,
                          color: colors.planned,
                          onTap: onToggleDimension,
                        ),
                        const SizedBox(height: 6),
                        if (currentBearing.abs() > 1) ...[
                          TravelMapChromeButton(
                            icon: Icons.navigation_rounded,
                            tooltip: context.l10n.travelMapResetNorth,
                            color: colors.accentWarm,
                            onTap: onResetOrientation,
                          ),
                          const SizedBox(height: 6),
                        ],
                        TravelMapChromeButton(
                          icon: Icons.my_location_rounded,
                          tooltip: context.l10n.travelMapFocusMyLocation,
                          color: colors.accentWarm,
                          onTap: onFocusCurrentLocation,
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isAddingPlace) ...[
                  const SizedBox(height: AppSpacing.xs),
                  MapAddPlaceActionButton(
                    label: context.l10n.nearbyAddPlace,
                    tooltip: context.l10n.addPoiTitle,
                    onPressed: onStartAdd,
                  ),
                ],
              ],
            ),
          ),
        // Kept as a zero-size measurement anchor for the memory-preview
        // occlusion contract. Selected POI content now belongs to [poiSheet],
        // so there is never a second independent bottom surface.
        SizedBox.shrink(key: popupKey),
        // Selected content plane: above ordinary map chrome/popup, below the
        // deliberately modal draggable sheet and full-screen route overlays.
        memoryPreview,
        if (isAddingPlace)
          Positioned.fill(
            child: IgnorePointer(
              child: Semantics(
                liveRegion: true,
                label: context.l10n.addPoiTitle,
                child: Stack(
                  children: [
                    Center(
                      child: Transform.translate(
                        offset: const Offset(0, -22),
                        child: MapPlacePickerPin(
                          semanticsLabel: context.l10n.travelMapPlacePinHint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (isAddingPlace)
          Positioned(
            left: AppSpacing.md,
            // Reserve the permanent map-control rail instead of centering the
            // placement toolbar under it on compact phones.
            right: AppSpacing.md + 64 + AppSpacing.sm,
            bottom: MediaQuery.viewPaddingOf(context).bottom + AppSpacing.lg,
            child: SafeArea(
              top: false,
              // The Positioned bottom already includes viewPadding.bottom.
              bottom: false,
              child: Align(
                alignment: Alignment.center,
                child: MapPinPlacementToolbar(
                  semanticsLabel: context.l10n.addPoiTitle,
                  cancelLabel: context.l10n.commonCancel,
                  continueLabel: context.l10n.commonContinue,
                  onCancel: onCancelAdd,
                  onContinue: onConfirmAdd,
                ),
              ),
            ),
          ),
        if (!isAddingPlace)
          KeyedSubtree(key: sheetKey, child: poiSheet)
        else
          SizedBox.shrink(key: sheetKey),
      ],
    );
  }
}
