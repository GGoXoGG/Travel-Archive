import '../../../core/widgets/app_action_cluster.dart';
import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/utils/country_flag.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/geo_status_control.dart';
import '../../../l10n/app_localizations.dart';

class CountryDetailBackground extends StatelessWidget {
  final Widget child;

  const CountryDetailBackground({super.key, required this.child});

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

class CountryHeroCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String selectedStatus;
  final bool statusBusy;
  final VoidCallback? onBack;
  final VoidCallback? onMap;
  final VoidCallback? onInfo;
  final ValueChanged<String>? onStatusChanged;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onSearchClear;

  const CountryHeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selectedStatus,
    this.statusBusy = false,
    this.onBack,
    this.onMap,
    this.onInfo,
    this.onStatusChanged,
    this.searchController,
    this.onSearchChanged,
    this.onSearchClear,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return AnimatedSectionReveal(
      child: EditorialCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        backgroundColor: colors.surfaceRaised,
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
                  child: _CountryHeroSearchField(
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
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.editorialPageTitle(colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body(colors.textSecondary),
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
                        horizontal: AppSpacing.sm,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            CountryStatusActions(
              selectedStatus: selectedStatus,
              busy: statusBusy,
              onChanged: onStatusChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _CountryHeroSearchField extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  const _CountryHeroSearchField({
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
              hintText: context.l10n.countryDestinationAndPlaceSearchHint,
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

/// The same three relationships used by POIs, exposed for countries and
/// destinations that do not yet have a POI. Selecting the active state clears
/// the
/// explicit relationship again.
class CountryStatusActions extends StatelessWidget {
  final String selectedStatus;
  final bool busy;
  final ValueChanged<String>? onChanged;

  const CountryStatusActions({
    super.key,
    required this.selectedStatus,
    this.busy = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GeoStatusControl(
      selectedStatus: selectedStatus,
      busy: busy,
      onChanged: onChanged,
    );
  }
}

class CountryMetricPill extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color? color;

  const CountryMetricPill({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = color ?? colors.accentWarm;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: AppSpacing.xs),
              Text(value, style: AppTypography.buttonLabel(colors.textPrimary)),
              const SizedBox(width: AppSpacing.xxs),
              Text(label, style: AppTypography.caption(colors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

class CountrySegmentedToggle extends StatelessWidget {
  final List<CountrySegmentItem> items;

  const CountrySegmentedToggle({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final colors = AppColorTokens.of(context);
    return EditorialCard(
      padding: const EdgeInsets.all(AppSpacing.xs),
      elevated: false,
      surfaceRole: AppSurfaceRole.groupedList,
      backgroundColor: colors.surfaceSoft.withValues(alpha: 0.58),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: PressableScale(
                enabled: item.onTap != null,
                pressedScale: 0.98,
                child: GestureDetector(
                  onTap: item.onTap,
                  child: AnimatedContainer(
                    duration: MotionDurations.card,
                    curve: MotionCurves.entrance,
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: item.selected
                          ? colors.surfaceRaised
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      boxShadow: item.selected ? AppShadows.softCard : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.icon,
                          size: 16,
                          color: item.selected
                              ? colors.primaryActionDark
                              : colors.iconMuted,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.buttonLabel(
                              item.selected
                                  ? colors.textPrimary
                                  : colors.textSecondary,
                            ).copyWith(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CountrySegmentItem {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  const CountrySegmentItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
}

class CountrySurfaceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? statusActionLabel;
  final Color statusColor;
  final Color? statusActionColor;
  final bool selected;
  final bool statusActionSelected;
  final bool busy;
  final bool showStatusAction;
  final VoidCallback? onTap;
  final VoidCallback? onStatusTap;

  const CountrySurfaceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.statusColor,
    this.subtitle,
    this.statusActionLabel,
    this.statusActionColor,
    this.selected = false,
    bool? statusActionSelected,
    this.busy = false,
    this.showStatusAction = true,
    this.onTap,
    this.onStatusTap,
  }) : statusActionSelected = statusActionSelected ?? selected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return EditorialCard(
      onTap: busy ? null : onTap,
      surfaceRole: AppSurfaceRole.utilityCard,
      backgroundColor: selected
          ? statusColor.withValues(alpha: 0.10)
          : colors.surfaceRaised,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _CountryIconBadge(icon: icon, color: statusColor),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle(colors.textPrimary),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall(
                      statusColor,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
          if (showStatusAction) const SizedBox(width: AppSpacing.sm),
          if (showStatusAction && busy)
            SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: statusColor,
              ),
            )
          else if (showStatusAction)
            PressableScale(
              pressedScale: 0.92,
              child: IconButton(
                tooltip: statusActionLabel,
                onPressed: onStatusTap,
                icon: Icon(
                  statusActionSelected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  color: statusActionColor ?? statusColor,
                ),
              ),
            ),
          Icon(Icons.chevron_right_rounded, color: colors.iconMuted),
        ],
      ),
    );
  }
}

class CountryStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final Future<void> Function()? onAction;
  final bool loading;

  const CountryStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.loading = false,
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
                _CountryIconBadge(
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
                    onPressed: () => onAction!(),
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

class CountrySmallPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;
  final bool filled;

  const CountrySmallPill({
    super.key,
    this.icon,
    required this.label,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return AnimatedContainer(
      duration: MotionDurations.card,
      curve: MotionCurves.entrance,
      constraints: const BoxConstraints(minHeight: 30),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: filled ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: color.withValues(alpha: filled ? 0.34 : 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(
                filled ? color : colors.textSecondary,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class CountryMapChromeButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final Color? color;

  const CountryMapChromeButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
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
            color: colors.surfaceGlassLike,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox.square(
                dimension: 48,
                child: Icon(icon, color: color ?? colors.iconPrimary, size: 21),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CountryMapTitleCard extends StatelessWidget {
  final String title;
  final String? countryCode;
  final String countLabel;
  final bool visited;

  const CountryMapTitleCard({
    super.key,
    required this.title,
    this.countryCode,
    required this.countLabel,
    required this.visited,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = visited ? colors.visited : colors.accentWarm;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceGlassLike,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.outlineSoft),
        boxShadow: AppShadows.softCard,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 34,
              child: Center(
                child: Text(
                  CountryFlag.emoji(countryCode) ?? '🌐',
                  style: const TextStyle(fontSize: 25),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.cardTitle(colors.textPrimary),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            CountrySmallPill(
              label: countLabel,
              icon: Icons.place_rounded,
              color: accent,
              filled: true,
            ),
          ],
        ),
      ),
    );
  }
}

class CountryMapStatusBanner extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool loading;

  const CountryMapStatusBanner({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceGlassLike,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: color.withValues(alpha: 0.22)),
          boxShadow: AppShadows.softCard,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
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
                Icon(icon, color: color, size: 17),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(
                    colors.textSecondary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CountryMapSelectedCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? statusLabel;
  final IconData icon;
  final String openLabel;
  final String infoLabel;
  final String addMemoryLabel;
  final Color statusColor;
  final bool busy;
  final VoidCallback onClose;
  final VoidCallback? onOpen;
  final VoidCallback? onInfo;
  final VoidCallback? onAddMemory;

  const CountryMapSelectedCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.statusLabel,
    this.icon = Icons.travel_explore_rounded,
    required this.openLabel,
    this.infoLabel = 'Info',
    required this.addMemoryLabel,
    required this.statusColor,
    required this.busy,
    required this.onClose,
    this.onOpen,
    this.onInfo,
    this.onAddMemory,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Align(
      alignment: AlignmentDirectional.bottomStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: EditorialCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          backgroundColor: colors.surfaceGlassLike,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _CountryIconBadge(icon: icon, color: statusColor, size: 38),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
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
                      ],
                    ),
                  ),
                  if (onInfo != null)
                    IconButton(
                      tooltip: infoLabel,
                      onPressed: busy ? null : onInfo,
                      icon: const Icon(Icons.info_outline_rounded, size: 20),
                    ),
                  EditorialIconButton(
                    icon: Icons.close_rounded,
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: onClose,
                    size: 40,
                  ),
                ],
              ),
              if ((statusLabel ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                CountrySmallPill(
                  icon: Icons.circle_rounded,
                  label: statusLabel!,
                  color: statusColor,
                  filled: true,
                ),
              ],
              SizedBox(
                height: (statusLabel ?? '').trim().isEmpty
                    ? AppSpacing.xs
                    : AppSpacing.sm,
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 260;
                  final openButton = EditorialSecondaryButton(
                    label: openLabel,
                    icon: Icons.open_in_new_rounded,
                    onPressed: busy ? null : onOpen,
                    expand: true,
                    sizeRole: AppButtonSizeRole.compactVisual,
                  );
                  final memoryButton = EditorialPrimaryButton(
                    label: addMemoryLabel,
                    icon: Icons.edit_note_rounded,
                    onPressed: busy ? null : onAddMemory,
                    isLoading: busy,
                    expand: true,
                    sizeRole: AppButtonSizeRole.compactVisual,
                  );
                  return AppActionCluster(
                    stack: compact,
                    children: [openButton, memoryButton],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountryIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool loading;

  const _CountryIconBadge({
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
