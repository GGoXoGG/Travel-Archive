import '../../../../core/widgets/app_action_cluster.dart';
import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/widgets/editorial_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../place_map/domain/poi_display.dart';
import '../../../poi/presentation/poi_ui.dart';
import '../travel_place_ui.dart';

class TravelMapOfflineCoveragePrompt extends StatelessWidget {
  const TravelMapOfflineCoveragePrompt({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onReturn,
  });

  final String message;
  final String actionLabel;
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.98),
            borderRadius: AppRadius.borderMd,
            border: Border.all(color: colors.outlineStrong),
            boxShadow: AppShadows.softCard,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  Icons.download_for_offline_outlined,
                  color: colors.accentWarm,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    message,
                    style: AppTypography.bodySmall(colors.textPrimary),
                  ),
                ),
                if (onReturn != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  TextButton(
                    onPressed: onReturn,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                    ),
                    child: Text(actionLabel, textAlign: TextAlign.center),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TravelMapCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const TravelMapCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return TravelMapChromeButton(
      icon: icon,
      tooltip: tooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
      onTap: onTap,
    );
  }
}

class TravelMapPoiPopupCard extends StatelessWidget {
  final PoiDisplay poi;
  final VoidCallback onClose;
  final VoidCallback onTap;
  final VoidCallback onAddMemory;
  final VoidCallback onDirections;
  final VoidCallback onShare;

  const TravelMapPoiPopupCard({
    super.key,
    required this.poi,
    required this.onClose,
    required this.onTap,
    required this.onAddMemory,
    required this.onDirections,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final color = travelPlaceTypeColor(context, poi.type);
    final status = poi.isUserCreated
        ? context.l10n.addPoiTitle
        : poi.isVisited
        ? context.l10n.statsVisited
        : poi.isPlanned
        ? context.l10n.statsPlanned
        : poi.isWishlist
        ? context.l10n.statsWishlist
        : context.l10n.poiTypeLabel(poi.type);
    final statusIcon = poi.isUserCreated
        ? Icons.person_pin_circle_rounded
        : poi.isVisited
        ? Icons.check_circle_rounded
        : poi.isPlanned
        ? Icons.event_available_rounded
        : poi.isWishlist
        ? Icons.bookmark_rounded
        : travelPlaceTypeIcon(poi.type);
    return Semantics(
      container: true,
      label: '${poi.displayName}, $status',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xxs,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Hero(
                  tag: 'poi-motion-${poi.id}',
                  child: PoiMotionVisual(
                    imageUrl: poi.poi.imageUrl,
                    icon: travelPlaceTypeIcon(poi.type),
                    color: color,
                    size: 52,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poi.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle(colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Icon(statusIcon, size: 14, color: color),
                          const SizedBox(width: AppSpacing.xxs),
                          Expanded(
                            child: Text(
                              status,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption(
                                colors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<_TravelMapPoiMenuAction>(
                  tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                  onSelected: (action) {
                    switch (action) {
                      case _TravelMapPoiMenuAction.directions:
                        onDirections();
                      case _TravelMapPoiMenuAction.share:
                        onShare();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _TravelMapPoiMenuAction.directions,
                      child: ListTile(
                        leading: const Icon(Icons.directions_rounded),
                        title: Text(context.l10n.nearbySheetDirections),
                      ),
                    ),
                    PopupMenuItem(
                      value: _TravelMapPoiMenuAction.share,
                      child: ListTile(
                        leading: const Icon(Icons.ios_share_rounded),
                        title: Text(
                          MaterialLocalizations.of(context).shareButtonLabel,
                        ),
                      ),
                    ),
                  ],
                  icon: const Icon(Icons.more_horiz_rounded),
                ),
                EditorialIconButton(
                  icon: Icons.close_rounded,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: onClose,
                  size: 40,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Builder(
              builder: (context) {
                final addButton = EditorialPrimaryButton(
                  label: context.l10n.poiAddMemory,
                  icon: Icons.add_a_photo_rounded,
                  onPressed: onAddMemory,
                  sizeRole: AppButtonSizeRole.compactVisual,
                  expand: true,
                );
                final detailButton = EditorialSecondaryButton(
                  label: context.l10n.travelMapDetails,
                  icon: Icons.arrow_outward_rounded,
                  onPressed: onTap,
                  sizeRole: AppButtonSizeRole.compactVisual,
                  expand: true,
                );
                return AppActionCluster(children: [addButton, detailButton]);
              },
            ),
          ],
        ),
      ),
    );
  }
}

enum _TravelMapPoiMenuAction { directions, share }

class TravelMapPoiListTile extends StatelessWidget {
  final PoiDisplay poi;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback onMarkVisited;

  const TravelMapPoiListTile({
    super.key,
    required this.poi,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.onMarkVisited,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final statusColor = poi.isVisited
        ? colors.visited
        : poi.isWishlist
        ? colors.wishlist
        : poi.isPlanned
        ? colors.planned
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: TravelPlacePoiCard(
        icon: icon,
        color: color,
        title: poi.displayName,
        typeLabel: context.l10n.poiTypeLabel(poi.type),
        subtitle: null,
        statusColor: statusColor,
        // Wishlist and planned POIs still need an actionable, empty check.
        // Tapping it is the quick path to marking the POI as visited.
        showVisitToggle: true,
        isVisited: poi.isVisited,
        onVisitToggle: poi.isVisited ? null : onMarkVisited,
        onTap: onTap,
      ),
    );
  }
}
