import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/utils/country_flag.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/motion_widgets.dart';

class StatsPageShell extends StatelessWidget {
  final Widget child;
  final bool extendBodyBehindAppBar;

  const StatsPageShell({
    super.key,
    required this.child,
    this.extendBodyBehindAppBar = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Scaffold(
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      backgroundColor: colors.appBackground,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.appBackgroundAlt, colors.appBackground],
          ),
        ),
        child: child,
      ),
    );
  }
}

class StatsPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final bool inlineTitle;

  const StatsPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.inlineTitle = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    if (inlineTitle) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            ?leading,
            if (leading != null) const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.editorialPageTitle(
                  colors.textPrimary,
                ).copyWith(fontSize: 32),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leading != null || trailing != null)
            Row(children: [?leading, const Spacer(), ?trailing]),
          if (leading != null || trailing != null)
            const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatsIconBadge(
                icon: icon ?? Icons.query_stats_rounded,
                color: colors.accentWarm,
                size: 44,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.editorialPageTitle(
                        colors.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body(colors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class StatsStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  final Color? accentColor;
  final bool fillHeight;

  const StatsStateCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
    this.accentColor,
    this.fillHeight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = accentColor ?? colors.accentWarm;
    final content = AnimatedSectionReveal(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: EditorialCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatsIconBadge(icon: icon, color: accent, size: 58),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.sectionTitle(colors.textPrimary),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: AppTypography.body(colors.textSecondary),
                ),
              ],
              if (action != null) ...[
                const SizedBox(height: AppSpacing.lg),
                action!,
              ],
            ],
          ),
        ),
      ),
    );

    if (!fillHeight) return content;
    return Center(child: content);
  }
}

class StatsIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final Color? backgroundColor;

  const StatsIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: MotionDurations.card,
      curve: MotionCurves.entrance,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(
          size >= 52 ? AppRadius.xl : AppRadius.lg,
        ),
      ),
      child: Icon(icon, color: color, size: size * 0.46),
    );
  }
}

class StatsBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatsBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption(
              color,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

typedef StatsExplorerSearchText<T> = String Function(T item);
typedef StatsExplorerItemBuilder<T> =
    Widget Function(
      BuildContext context,
      T item,
      int rank,
      bool isFirst,
      bool isLast,
    );

/// Shared collection anatomy for the statistics drill-downs. The navigation
/// stays visually separate while the content reads as one continuous,
/// searchable collection instead of a stack of unrelated dashboard cards.
class StatsExplorerList<T> extends StatefulWidget {
  final String title;
  final String countLabel;
  final String searchHint;
  final String clearSearchTooltip;
  final Widget leading;
  final List<T> items;
  final StatsExplorerSearchText<T> searchText;
  final StatsExplorerItemBuilder<T> itemBuilder;
  final String Function(String query) noResultsLabel;
  final Future<void> Function() onRefresh;

  const StatsExplorerList({
    super.key,
    required this.title,
    required this.countLabel,
    required this.searchHint,
    required this.clearSearchTooltip,
    required this.leading,
    required this.items,
    required this.searchText,
    required this.itemBuilder,
    required this.noResultsLabel,
    required this.onRefresh,
  });

  @override
  State<StatsExplorerList<T>> createState() => _StatsExplorerListState<T>();
}

class _StatsExplorerListState<T> extends State<StatsExplorerList<T>> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = normalizedQuery.isEmpty
        ? widget.items
        : widget.items
              .where(
                (item) => widget
                    .searchText(item)
                    .toLowerCase()
                    .contains(normalizedQuery),
              )
              .toList(growable: false);

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: AppColorTokens.of(context).visited,
      child: CustomScrollView(
        key: const ValueKey('stats-explorer-collection'),
        physics: appAdaptiveScrollPhysics(
          context,
          parent: const AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: _StatsCollectionHeader(
              title: widget.title,
              countLabel: widget.countLabel,
              searchHint: widget.searchHint,
              clearSearchTooltip: widget.clearSearchTooltip,
              leading: widget.leading,
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              onClear: () {
                _searchController.clear();
                setState(() => _query = '');
              },
            ),
          ),
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: StatsStateCard(
                icon: Icons.search_off_rounded,
                title: widget.noResultsLabel(_query.trim()),
                fillHeight: true,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              sliver: SliverList.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) => widget.itemBuilder(
                  context,
                  filtered[index],
                  index + 1,
                  index == 0,
                  index == filtered.length - 1,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatsCollectionHeader extends StatelessWidget {
  final String title;
  final String countLabel;
  final String searchHint;
  final String clearSearchTooltip;
  final Widget leading;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _StatsCollectionHeader({
    required this.title,
    required this.countLabel,
    required this.searchHint,
    required this.clearSearchTooltip,
    required this.leading,
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppScreenHeader(
          family: AppScreenHeaderFamily.child,
          title: title,
          subtitle: countLabel,
          leading: leading,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.xs,
            AppSpacing.pageHorizontal,
            AppSpacing.sm,
          ),
          child: Semantics(
            textField: true,
            child: TextField(
              key: const ValueKey('stats-explorer-search-field'),
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: searchHint,
                prefixIcon: Icon(Icons.search_rounded, color: colors.iconMuted),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: clearSearchTooltip,
                        onPressed: onClear,
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: colors.surfaceRaised.withValues(alpha: 0.92),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: BorderSide(color: colors.outlineSoft),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: BorderSide(color: colors.outlineSoft),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: BorderSide(color: colors.primaryActionDark),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class StatsExplorerStateHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget leading;

  const StatsExplorerStateHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return AppScreenHeader(
      family: AppScreenHeaderFamily.child,
      title: title,
      subtitle: subtitle,
      leading: leading,
    );
  }
}

class StatsExplorerRow extends StatelessWidget {
  final int rank;
  final bool isFirst;
  final bool isLast;
  final Widget leading;
  final String title;
  final String? subtitle;
  final List<Widget> metrics;
  final VoidCallback? onTap;

  const StatsExplorerRow({
    super.key,
    required this.rank,
    required this.isFirst,
    required this.isLast,
    required this.leading,
    required this.title,
    this.subtitle,
    this.metrics = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final radius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(AppRadius.xl) : Radius.zero,
      bottom: isLast ? const Radius.circular(AppRadius.xl) : Radius.zero,
    );

    return Material(
      color: colors.surfaceRaised.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colors.outlineSoft.withValues(alpha: 0.72)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 92),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          decoration: isLast
              ? null
              : BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: colors.outlineSoft.withValues(alpha: 0.72),
                    ),
                  ),
                ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  rank.toString().padLeft(2, '0'),
                  style: AppTypography.caption(
                    colors.textMuted,
                  ).copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              leading,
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
                    if ((subtitle ?? '').isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ],
                    if (metrics.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: metrics,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                onTap == null
                    ? Icons.block_rounded
                    : Icons.chevron_right_rounded,
                color: colors.iconMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatsIdentityMark extends StatelessWidget {
  final IconData icon;
  final Color color;

  const StatsIdentityMark({super.key, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 44,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Icon(icon, color: color, size: 21),
      ),
    );
  }
}

class StatsCountryFlag extends StatelessWidget {
  final String countryCode;
  final String semanticLabel;

  const StatsCountryFlag({
    super.key,
    required this.countryCode,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final normalizedCode = countryCode.trim().toLowerCase();
    final flag = CountryFlag.emoji(countryCode);
    final hasAssetCode = RegExp(r'^[a-z]{2}$').hasMatch(normalizedCode);
    final fallback = Text(flag ?? '—', style: const TextStyle(fontSize: 25));
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: SizedBox.square(
          key: ValueKey('stats-country-flag-${countryCode.toUpperCase()}'),
          dimension: 44,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colors.outlineSoft),
            ),
            child: Center(
              child: hasAssetCode
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.asset(
                        'assets/travel_book/flags/$normalizedCode.png',
                        width: 30,
                        height: 20,
                        fit: BoxFit.cover,
                        frameBuilder: (context, child, frame, _) =>
                            frame == null ? fallback : child,
                        errorBuilder: (_, _, _) => fallback,
                      ),
                    )
                  : fallback,
            ),
          ),
        ),
      ),
    );
  }
}

class StatsInlineMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const StatsInlineMetric({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final availableWidth = MediaQuery.sizeOf(context).width - 172;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: math.max(132, availableWidth)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(
                AppColorTokens.of(context).textSecondary,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
