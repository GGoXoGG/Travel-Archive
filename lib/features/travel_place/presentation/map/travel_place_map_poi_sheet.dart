import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../place_map/domain/poi_display.dart';
import '../travel_place_ui.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_chrome.dart';

int travelMapPoiStatusRank(String status) => switch (status.trim()) {
  'visited' => 0,
  'wishlist' => 1,
  'planned' => 2,
  _ => 3,
};

/// The route-stable POI sheet visual surface.
///
/// It owns no selection, camera, or provider state. Its parent keeps the one
/// [DraggableScrollableController] alive for the route and receives each user
/// intent through the narrow callbacks below.
class TravelMapPoiSheet extends StatelessWidget {
  const TravelMapPoiSheet({
    super.key,
    required this.sheetKey,
    required this.controller,
    required this.searchController,
    required this.searchFocusNode,
    required this.pois,
    required this.totalPoiCount,
    required this.visiblePoiCount,
    required this.hasViewError,
    required this.poiCountSummary,
    required this.onSearchChanged,
    required this.onDrag,
    required this.onDragEnd,
    required this.onPoiSelected,
    required this.onMarkPoiVisited,
    required this.selectedPoi,
    required this.onCloseSelectedPoi,
    required this.onOpenSelectedPoi,
    required this.onAddMemoryForSelectedPoi,
    required this.onDirectionsForSelectedPoi,
    required this.onShareSelectedPoi,
  });

  final GlobalKey sheetKey;
  final DraggableScrollableController controller;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final List<PoiDisplay> pois;
  final int totalPoiCount;
  final int visiblePoiCount;
  final bool hasViewError;
  final String Function(int totalCount, int visibleCount) poiCountSummary;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<double> onDrag;
  final Future<void> Function(double velocity) onDragEnd;
  final ValueChanged<PoiDisplay> onPoiSelected;
  final ValueChanged<PoiDisplay> onMarkPoiVisited;
  final PoiDisplay? selectedPoi;
  final VoidCallback onCloseSelectedPoi;
  final VoidCallback onOpenSelectedPoi;
  final VoidCallback onAddMemoryForSelectedPoi;
  final VoidCallback onDirectionsForSelectedPoi;
  final VoidCallback onShareSelectedPoi;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final orderedPois = pois.indexed.toList()
      ..sort((left, right) {
        final rankComparison = travelMapPoiStatusRank(
          left.$2.status,
        ).compareTo(travelMapPoiStatusRank(right.$2.status));
        return rankComparison == 0
            ? left.$1.compareTo(right.$1)
            : rankComparison;
      });
    return LayoutBuilder(
      builder: (context, constraints) {
        // When the keyboard opens, Scaffold may shrink this Stack while
        // MediaQuery.size still reports the physical display. The sheet must
        // use its real layout height or its fixed header overflows.
        final hasSelectedPoi = selectedPoi != null;
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final collapsedPoiSheetSize = hasSelectedPoi
            ? travelPlacePoiSheetPeekSizeForViewportHeight(
                constraints.maxHeight,
                textScale: textScale,
              )
            : travelPlacePoiSheetCollapsedSizeForViewportHeight(
                constraints.maxHeight,
              );
        final maximumSize = hasSelectedPoi
            ? collapsedPoiSheetSize
            : travelPlacePoiSheetExpandedSize;
        return Align(
          alignment: AlignmentDirectional.bottomStart,
          child: SizedBox(
            width: hasSelectedPoi
                ? constraints.maxWidth.clamp(0.0, 580.0)
                : constraints.maxWidth,
            child: KeyedSubtree(
              key: sheetKey,
              child: DraggableScrollableSheet(
                controller: controller,
                initialChildSize: collapsedPoiSheetSize,
                minChildSize: collapsedPoiSheetSize,
                maxChildSize: maximumSize,
                builder: (context, scrollController) {
                  return AnimatedBuilder(
                    animation: controller,
                    builder: (context, _) {
                      final currentSize = controller.isAttached
                          ? controller.size
                          : collapsedPoiSheetSize;
                      final state = travelMapSheetState(
                        hasSelectedPoi: hasSelectedPoi,
                        currentSize: currentSize,
                        minimumSize: collapsedPoiSheetSize,
                      );
                      final expanded =
                          state == TravelMapSheetState.browseExpanded;
                      return Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AppRadius.xl),
                          ),
                          // The selected POI surface is already separated from
                          // the map by its opaque fill. Retaining the browse
                          // sheet's outline/shadow here produced a second grey,
                          // rounded band above the selected card on Android
                          // platform views.
                          border: hasSelectedPoi
                              ? null
                              : Border(
                                  top: BorderSide(color: colors.outlineSoft),
                                ),
                          boxShadow: hasSelectedPoi
                              ? AppShadows.none
                              : AppShadows.raisedPanel,
                        ),
                        child: AnimatedSwitcher(
                          // Outgoing and incoming ListViews cannot share the
                          // DraggableScrollableSheet controller. Keep the incoming
                          // fade/scale, but detach the old scroll view immediately.
                          layoutBuilder: (currentChild, previousChildren) =>
                              currentChild ?? const SizedBox.shrink(),
                          duration: hasSelectedPoi
                              ? AppMotion.durationOf(
                                  context,
                                  AppMotion.contentSwap,
                                )
                              : Duration.zero,
                          reverseDuration: AppMotion.durationOf(
                            context,
                            AppMotion.fast,
                          ),
                          switchInCurve: AppMotion.emphasizedEnterCurve,
                          switchOutCurve: AppMotion.opacityCurve,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: ScaleTransition(
                                  scale: Tween<double>(begin: 0.985, end: 1)
                                      .animate(
                                        CurvedAnimation(
                                          parent: animation,
                                          curve: AppMotion.emphasizedEnterCurve,
                                        ),
                                      ),
                                  alignment: Alignment.bottomCenter,
                                  child: child,
                                ),
                              ),
                          child: selectedPoi != null
                              ? ListView(
                                  key: ValueKey<String>(
                                    'selected-poi-${selectedPoi!.id}',
                                  ),
                                  controller: scrollController,
                                  padding: EdgeInsets.zero,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      // A vertical ListView gives each direct child
                                      // a tight cross-axis constraint. Without this
                                      // centering boundary the nominally 40dp handle
                                      // expands to the full sheet width and renders
                                      // as a grey band above the selected POI card.
                                      child: const Center(
                                        child: TravelMapSheetHandle(
                                          expanded: false,
                                        ),
                                      ),
                                    ),
                                    TravelMapPoiPopupCard(
                                      poi: selectedPoi!,
                                      onClose: onCloseSelectedPoi,
                                      onTap: onOpenSelectedPoi,
                                      onAddMemory: onAddMemoryForSelectedPoi,
                                      onDirections: onDirectionsForSelectedPoi,
                                      onShare: onShareSelectedPoi,
                                    ),
                                  ],
                                )
                              : hasViewError && pois.isEmpty
                              ? Center(
                                  key: const ValueKey<String>('poi-error'),
                                  child: Padding(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    child: TravelPlaceStateCard(
                                      icon: Icons.cloud_off_rounded,
                                      title:
                                          context.l10n.commonSomethingWentWrong,
                                      subtitle:
                                          context.l10n.travelMapSearchHint,
                                    ),
                                  ),
                                )
                              : Column(
                                  key: const ValueKey<String>('poi-browser'),
                                  children: [
                                    GestureDetector(
                                      behavior: HitTestBehavior.translucent,
                                      onVerticalDragUpdate: (details) =>
                                          onDrag(details.primaryDelta ?? 0),
                                      onVerticalDragEnd: (details) => unawaited(
                                        onDragEnd(details.primaryVelocity ?? 0),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 4,
                                            ),
                                            child: TravelMapSheetHandle(
                                              expanded: expanded,
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                              AppSpacing.md,
                                              0,
                                              AppSpacing.sm,
                                              4,
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    poiCountSummary(
                                                      totalPoiCount,
                                                      visiblePoiCount,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style:
                                                        AppTypography.cardTitle(
                                                          colors.textPrimary,
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.xs,
                                                ),
                                                if (expanded)
                                                  Expanded(
                                                    child: TextField(
                                                      controller:
                                                          searchController,
                                                      focusNode:
                                                          searchFocusNode,
                                                      style:
                                                          AppTypography.bodySmall(
                                                            colors.textPrimary,
                                                          ),
                                                      decoration: InputDecoration(
                                                        hintText: context
                                                            .l10n
                                                            .travelMapSearchHint,
                                                        hintStyle:
                                                            AppTypography.bodySmall(
                                                              colors.textMuted,
                                                            ),
                                                        prefixIcon: Icon(
                                                          Icons.search_rounded,
                                                          size: 18,
                                                          color:
                                                              colors.iconMuted,
                                                        ),
                                                        filled: true,
                                                        fillColor:
                                                            colors.surfaceSoft,
                                                        border: OutlineInputBorder(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                AppRadius.lg,
                                                              ),
                                                          borderSide:
                                                              BorderSide.none,
                                                        ),
                                                        contentPadding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 12,
                                                              vertical: 0,
                                                            ),
                                                      ),
                                                      onChanged:
                                                          onSearchChanged,
                                                    ),
                                                  )
                                                else
                                                  IconButton(
                                                    tooltip: context
                                                        .l10n
                                                        .travelMapSearchHint,
                                                    onPressed: () => unawaited(
                                                      () async {
                                                        await controller.animateTo(
                                                          maximumSize,
                                                          duration:
                                                              AppMotion.durationOf(
                                                                context,
                                                                AppMotion
                                                                    .sheetSettle,
                                                              ),
                                                          curve: AppMotion
                                                              .standardEnterCurve,
                                                        );
                                                        if (!context.mounted) {
                                                          return;
                                                        }
                                                        await WidgetsBinding
                                                            .instance
                                                            .endOfFrame;
                                                        if (!context.mounted) {
                                                          return;
                                                        }
                                                        searchFocusNode
                                                            .requestFocus();
                                                        await WidgetsBinding
                                                            .instance
                                                            .endOfFrame;
                                                        if (context.mounted &&
                                                            !searchFocusNode
                                                                .hasFocus) {
                                                          searchFocusNode
                                                              .requestFocus();
                                                        }
                                                      }(),
                                                    ),
                                                    icon: const Icon(
                                                      Icons.search_rounded,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Expanded(
                                      child: ListView.builder(
                                        controller: scrollController,
                                        padding: EdgeInsets.fromLTRB(
                                          AppSpacing.md,
                                          AppSpacing.xs,
                                          AppSpacing.md,
                                          MediaQuery.of(
                                                context,
                                              ).padding.bottom +
                                              AppSpacing.lg,
                                        ),
                                        itemCount: orderedPois.length,
                                        itemBuilder: (context, index) {
                                          final poi = orderedPois[index].$2;
                                          return TravelMapPoiListTile(
                                            poi: poi,
                                            icon: travelPlaceTypeIcon(poi.type),
                                            color: travelPlaceTypeColor(
                                              context,
                                              poi.type,
                                            ),
                                            onTap: () => onPoiSelected(poi),
                                            onMarkVisited: () =>
                                                onMarkPoiVisited(poi),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
