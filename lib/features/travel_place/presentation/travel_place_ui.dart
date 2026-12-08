import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/poi/poi_category_presentation.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/geo_status_control.dart';
import '../../../l10n/app_localizations.dart';

class TravelPlaceBackground extends StatelessWidget {
  final Widget child;

  const TravelPlaceBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.appBackgroundAlt, colors.appBackground],
        ),
      ),
      child: child,
    );
  }
}

class TravelPlaceHeroCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? contextLabel;
  final VoidCallback? onBack;
  final VoidCallback? onMap;
  final VoidCallback? onAddPoi;
  final VoidCallback? onInfo;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onSearchClear;
  final String selectedStatus;
  final bool statusBusy;
  final ValueChanged<String>? onStatusChanged;

  const TravelPlaceHeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.contextLabel,
    this.onBack,
    this.onMap,
    this.onAddPoi,
    this.onInfo,
    this.searchController,
    this.onSearchChanged,
    this.onSearchClear,
    required this.selectedStatus,
    this.statusBusy = false,
    this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final compact = MediaQuery.orientationOf(context) == Orientation.landscape;
    return AnimatedSectionReveal(
      child: EditorialCard(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: compact ? AppSpacing.md : AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (onBack != null) ...[
                  EditorialIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: onBack,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: _TravelPlaceHeroSearchField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    onClear: onSearchClear,
                  ),
                ),
                if (onMap != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  EditorialIconButton(
                    icon: Icons.map_outlined,
                    tooltip: context.l10n.a11yShowOnMap,
                    onPressed: onMap,
                  ),
                ],
                if (onAddPoi != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  EditorialIconButton(
                    icon: Icons.add_location_alt_rounded,
                    tooltip: context.l10n.addPoiTitle,
                    variant: EditorialIconButtonVariant.strong,
                    onPressed: onAddPoi,
                  ),
                ],
              ],
            ),
            SizedBox(height: compact ? AppSpacing.xs : AppSpacing.md),
            if ((contextLabel ?? '').trim().isNotEmpty) ...[
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if ((contextLabel ?? '').trim().isNotEmpty)
                    TravelPlacePill(
                      icon: Icons.public_rounded,
                      label: contextLabel!,
                      color: colors.planned,
                    ),
                ],
              ),
              SizedBox(height: compact ? AppSpacing.xxs : AppSpacing.sm),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.editorialPageTitle(colors.textPrimary),
                  ),
                ),
                if (onInfo != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: onInfo,
                    icon: const Icon(Icons.info_outline_rounded, size: 18),
                    label: Text(context.l10n.geographicInfoCta),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.accentWarm,
                      minimumSize: const Size(44, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              maxLines: compact ? 1 : 3,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body(colors.textSecondary),
            ),
            SizedBox(height: compact ? AppSpacing.xs : AppSpacing.md),
            TravelPlaceStatusActions(
              selectedStatus: selectedStatus,
              busy: statusBusy,
              onChanged: onStatusChanged,
              compact: compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _TravelPlaceHeroSearchField extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  const _TravelPlaceHeroSearchField({
    this.controller,
    this.onChanged,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final hasText = controller?.text.trim().isNotEmpty == true;
    final radius = BorderRadius.circular(AppRadius.pill);
    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: radius,
          border: Border.all(color: colors.outlineSoft),
        ),
        child: SizedBox(
          height: 48,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            maxLines: 1,
            textAlignVertical: TextAlignVertical.center,
            style: AppTypography.bodySmall(colors.textPrimary),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              fillColor: Colors.transparent,
              hintText: context.l10n.travelPlaceSearchHint,
              hintMaxLines: 1,
              hintStyle: AppTypography.caption(colors.textMuted),
              prefixIcon: Icon(Icons.search_rounded, color: colors.iconMuted),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 48,
              ),
              suffixIcon: hasText && onClear != null
                  ? IconButton(
                      tooltip: context.l10n.searchClear,
                      onPressed: onClear,
                      icon: Icon(Icons.close_rounded, color: colors.iconMuted),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class TravelPlaceStatusActions extends StatelessWidget {
  final String selectedStatus;
  final bool busy;
  final ValueChanged<String>? onChanged;
  final bool compact;

  const TravelPlaceStatusActions({
    super.key,
    required this.selectedStatus,
    this.busy = false,
    this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return GeoStatusControl(
      selectedStatus: selectedStatus,
      busy: busy,
      compact: compact,
      onChanged: onChanged,
    );
  }
}

class TravelPlaceSearchField extends StatelessWidget {
  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;

  const TravelPlaceSearchField({
    super.key,
    this.controller,
    required this.hintText,
    required this.onChanged,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final hasText = controller?.text.trim().isNotEmpty == true;
    return EditorialCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      elevated: false,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppTypography.body(colors.textPrimary),
        decoration: InputDecoration(
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          hintText: hintText,
          hintStyle: AppTypography.body(colors.textMuted),
          prefixIcon: Icon(Icons.search_rounded, color: colors.iconMuted),
          suffixIcon: hasText && onClear != null
              ? IconButton(
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).deleteButtonTooltip,
                  onPressed: onClear,
                  icon: Icon(Icons.close_rounded, color: colors.iconMuted),
                )
              : null,
        ),
      ),
    );
  }
}

class TravelPlaceFilterChipButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const TravelPlaceFilterChipButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = colors.visited;
    final selectedForeground = AppContentContrastColors.foregroundOn(accent);
    return PressableScale(
      pressedScale: 0.96,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MotionDurations.card,
          curve: MotionCurves.entrance,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: selected ? accent : colors.surfaceRaised,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: selected ? accent : colors.outlineSoft),
            boxShadow: selected ? AppShadows.raisedPanel : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: selected ? selectedForeground : colors.iconMuted,
                size: 16,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.buttonLabel(
                  selected ? selectedForeground : colors.textSecondary,
                ).copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TravelPlacePoiCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String typeLabel;
  final String? subtitle;
  final String? statusLabel;
  final Color? statusColor;
  final bool showVisitToggle;
  final bool isVisited;
  final VoidCallback? onVisitToggle;
  final VoidCallback onTap;

  const TravelPlacePoiCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.typeLabel,
    required this.onTap,
    this.subtitle,
    this.statusLabel,
    this.statusColor,
    this.showVisitToggle = false,
    this.isVisited = false,
    this.onVisitToggle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    // A map card can intentionally communicate status by color and the check
    // indicator alone. Detail/list screens may additionally provide a label.
    final hasStatus =
        statusColor != null || statusLabel?.trim().isNotEmpty == true;
    final activeColor = statusColor ?? color;
    return EditorialCard(
      onTap: onTap,
      surfaceRole: AppSurfaceRole.utilityCard,
      backgroundColor: hasStatus
          ? activeColor.withValues(alpha: 0.10)
          : colors.surfaceRaised,
      child: Row(
        children: [
          TravelPlaceIconBadge(
            icon: icon,
            color: hasStatus ? activeColor : color,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle(colors.textPrimary),
                ),
                if ((subtitle ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(colors.textSecondary),
                  ),
                ],
                if (statusLabel?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    statusLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall(
                      activeColor,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  typeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (showVisitToggle) ...[
            Semantics(
              button: onVisitToggle != null,
              label: context.l10n.poiVisited,
              child: IconButton(
                tooltip: context.l10n.poiVisited,
                onPressed: onVisitToggle,
                icon: Icon(
                  isVisited
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  color: isVisited ? colors.visited : colors.iconMuted,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Icon(Icons.chevron_right_rounded, color: colors.iconMuted),
        ],
      ),
    );
  }
}

class TravelPlaceStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool loading;
  final String? actionLabel;
  final VoidCallback? onAction;

  const TravelPlaceStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.loading = false,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: AnimatedSectionReveal(
          child: EditorialCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TravelPlaceIconBadge(
                  icon: icon,
                  color: loading ? colors.accentWarm : colors.planned,
                  size: 58,
                  loading: loading,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.sectionTitle(colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.body(colors.textSecondary),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  EditorialSecondaryButton(
                    label: actionLabel!,
                    icon: Icons.refresh_rounded,
                    onPressed: onAction,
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

class TravelPlaceInlineSyncBanner extends StatelessWidget {
  final String text;

  const TravelPlaceInlineSyncBanner({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return EditorialCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      elevated: false,
      backgroundColor: colors.accentWarm.withValues(alpha: 0.10),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.accentWarm,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySmall(colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class TravelPlacePill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;
  final bool filled;
  final bool solid;

  const TravelPlacePill({
    super.key,
    this.icon,
    required this.label,
    required this.color,
    this.filled = false,
    this.solid = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final solidForeground = AppContentContrastColors.foregroundOn(color);
    return AnimatedContainer(
      duration: MotionDurations.card,
      curve: MotionCurves.entrance,
      constraints: const BoxConstraints(minHeight: 30),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: solid ? color : color.withValues(alpha: filled ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: solid ? color : color.withValues(alpha: filled ? 0.34 : 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: solid ? solidForeground : color),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(
                solid
                    ? solidForeground
                    : (filled ? color : colors.textSecondary),
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class TravelPlaceIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool loading;

  const TravelPlaceIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: MotionDurations.card,
      curve: MotionCurves.entrance,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(
          size >= 52 ? AppRadius.xl : AppRadius.lg,
        ),
      ),
      child: Center(
        child: loading
            ? SizedBox.square(
                dimension: size * 0.36,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            : Icon(icon, color: color, size: size * 0.46),
      ),
    );
  }
}

class TravelMapChromeButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color? color;

  const TravelMapChromeButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final visualSize = AppLayoutMetrics.of(context).compactActionVisualHeight;
    return PressableScale(
      enabled: onTap != null,
      pressedScale: 0.94,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: tooltip,
        excludeSemantics: true,
        child: Tooltip(
          message: tooltip,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox.square(
                dimension: 48,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surfaceGlassLike,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(
                      dimension: visualSize,
                      child: Icon(
                        icon,
                        color: color ?? colors.iconPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TravelMapTitleCard extends StatelessWidget {
  final Widget title;
  final String subtitle;

  const TravelMapTitleCard({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.softCard,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            TravelPlaceIconBadge(
              icon: Icons.travel_explore_rounded,
              color: colors.accentWarm,
              size: 34,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DefaultTextStyle(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle(colors.textPrimary),
                    child: title,
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(colors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TravelMapActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool selected;
  final bool loading;
  final VoidCallback? onTap;

  const TravelMapActionChip({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.selected = false,
    this.loading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final visualHeight = AppLayoutMetrics.of(context).chipVisualHeight;
    return PressableScale(
      enabled: onTap != null,
      pressedScale: 0.96,
      child: SizedBox(
        height: 48,
        child: Center(
          child: Material(
            color: selected ? color : colors.surfaceGlassLike,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: onTap,
              child: AnimatedContainer(
                duration: MotionDurations.card,
                curve: MotionCurves.entrance,
                height: visualHeight,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: selected ? color : colors.outlineSoft,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (loading)
                      SizedBox.square(
                        dimension: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: color,
                        ),
                      )
                    else
                      Icon(
                        icon,
                        size: 15,
                        color: selected
                            ? AppContentContrastColors.foregroundOn(color)
                            : colors.iconMuted,
                      ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.buttonLabel(
                        selected
                            ? AppContentContrastColors.foregroundOn(color)
                            : colors.textSecondary,
                      ).copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TravelMapSheetHandle extends StatelessWidget {
  final bool expanded;

  const TravelMapSheetHandle({super.key, required this.expanded});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return AnimatedContainer(
      duration: MotionDurations.card,
      curve: MotionCurves.entrance,
      width: expanded ? 50 : 40,
      height: 5,
      decoration: BoxDecoration(
        color: expanded
            ? colors.accentWarm.withValues(alpha: 0.66)
            : colors.textMuted.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }
}

IconData travelPlaceTypeIcon(String type) {
  return poiCategoryIcon(type);
}

Color travelPlaceTypeColor(BuildContext context, String type) {
  return poiCategoryColor(context, type);
}
