import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/poi/poi_category_presentation.dart';
import '../../../core/services/stat_destination_resolver.dart';
import '../../../core/services/stats_service.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import 'stats_ui.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen>
    with WidgetsBindingObserver {
  ProviderSubscription<String>? _tabSubscription;
  bool _isStatsTabActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isStatsTabActive = ref.read(currentTabProvider) == 'stats';
    _tabSubscription = ref.listenManual<String>(currentTabProvider, (
      previous,
      next,
    ) {
      final isActive = next == 'stats';
      if (_isStatsTabActive == isActive) return;
      _isStatsTabActive = isActive;
      if (isActive) {
        unawaited(_refreshStats());
      }
    });
  }

  @override
  void dispose() {
    _tabSubscription?.close();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isStatsTabActive) {
      unawaited(_refreshStats());
    }
  }

  Future<void> _refreshStats() async {
    ref.invalidate(travelStatsProvider);
    await ref.read(travelStatsProvider.future);
  }

  Widget _buildRefreshShell({required Key key, required Widget child}) {
    return RefreshIndicator(
      key: key,
      onRefresh: _refreshStats,
      color: AppColorTokens.of(context).visited,
      child: AppContentFrame(
        role: AppContentRole.wide,
        child: ListView(
          physics: appAdaptiveScrollPhysics(
            context,
            parent: const AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 32),
          children: [
            _buildPageHeader(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: child,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(travelStatsProvider);
    final l10n = context.l10n;

    return StatsPageShell(
      child: SafeArea(
        child: MotionFadeSwitcher(
          duration: MotionDurations.skeletonSwap,
          beginOffsetY: 0.01,
          child: statsAsync.when(
            data: (stats) {
              if (stats.isEmpty) {
                return _buildRefreshShell(
                  key: const ValueKey('stats-empty'),
                  child: StatsStateCard(
                    icon: Icons.insights_rounded,
                    title: l10n.statsNoMemoriesTitle,
                    subtitle: l10n.statsNoMemoriesSubtitle,
                  ),
                );
              }
              final now = DateTime.now();
              final monthStart = DateTime(now.year, now.month);
              final yearStart = DateTime(now.year);

              return RefreshIndicator(
                key: const ValueKey('stats-data'),
                onRefresh: _refreshStats,
                color: AppColorTokens.of(context).visited,
                child: SingleChildScrollView(
                  physics: appAdaptiveScrollPhysics(
                    context,
                    parent: const AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPageHeader(parentProvidesHorizontalPadding: true),
                      const SizedBox(height: AppSpacing.sm),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay0,
                        child: _CoverageCard(stats: stats),
                      ),
                      const SizedBox(height: 14),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay1,
                        child: _ShareMapCta(),
                      ),
                      const SizedBox(height: 24),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay2,
                        child: _SectionHeader(title: l10n.statsOverviewTitle),
                      ),
                      const SizedBox(height: 12),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay3,
                        child: _MetricGrid(
                          items: [
                            _MetricTileData(
                              icon: Icons.auto_stories_rounded,
                              label: l10n.statsMemoriesCount,
                              value: '${stats.totalMemories}',
                              color: AppColorTokens.of(context).visited,
                              animateValue: true,
                              statType: StatType.statsMemories,
                            ),
                            _MetricTileData(
                              icon: Icons.luggage_rounded,
                              label: l10n.tripsLabel,
                              value: '${stats.totalTrips}',
                              color: AppColorTokens.of(context).accentWarm,
                              animateValue: true,
                              statType: StatType.statsTrips,
                            ),
                            _MetricTileData(
                              icon: Icons.photo_library_rounded,
                              label: l10n.statsPhotosCount,
                              value: '${stats.totalPhotos}',
                              color: AppColorTokens.of(context).planned,
                              animateValue: true,
                              statType: StatType.statsPhotos,
                            ),
                            _MetricTileData(
                              icon: Icons.place_rounded,
                              label: l10n.statsPlacesCount,
                              value: '${stats.totalPlaces}',
                              color: AppColorTokens.of(context).wishlist,
                              animateValue: true,
                              statType: StatType.statsPlaces,
                            ),
                            _MetricTileData(
                              icon: Icons.travel_explore_rounded,
                              label: l10n.statsDestinationsCount,
                              value: '${stats.totalDestinations}',
                              color: AppColorTokens.of(context).planned,
                              animateValue: true,
                              statType: StatType.statsDestinations,
                            ),
                            _MetricTileData(
                              icon: Icons.public_rounded,
                              label: l10n.statsCountriesCount,
                              value: '${stats.totalCountries}',
                              color: AppColorTokens.of(context).visited,
                              animateValue: true,
                              statType: StatType.statsCountries,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay4,
                        child: _SectionHeader(title: l10n.statsActivityTitle),
                      ),
                      const SizedBox(height: 12),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _MetricGrid(
                              items: [
                                _MetricTileData(
                                  cardKey: const ValueKey('stats-this-month'),
                                  icon: Icons.calendar_view_month_rounded,
                                  label: l10n.statsThisMonth,
                                  value: '${stats.memoriesThisMonth}',
                                  color: AppColorTokens.of(context).visited,
                                  onTap: () => _openMemoryPeriod(
                                    start: monthStart,
                                    endExclusive: DateTime(
                                      now.year,
                                      now.month + 1,
                                    ),
                                    label: l10n.statsThisMonth,
                                  ),
                                ),
                                _MetricTileData(
                                  cardKey: const ValueKey('stats-this-year'),
                                  icon: Icons.calendar_today_rounded,
                                  label: l10n.statsThisYear,
                                  value: '${stats.memoriesThisYear}',
                                  color: AppColorTokens.of(context).planned,
                                  onTap: () => _openMemoryPeriod(
                                    start: yearStart,
                                    endExclusive: DateTime(now.year + 1),
                                    label: l10n.statsThisYear,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _MetricCard(
                              key: const ValueKey('stats-most-active-month'),
                              item: _MetricTileData(
                                icon: Icons.local_fire_department_rounded,
                                label: l10n.statsMostActiveMonth,
                                value: stats.mostActiveMonth == null
                                    ? '-'
                                    : _formatMonthLabel(
                                        context,
                                        stats.mostActiveMonth!.month,
                                      ),
                                footer: stats.mostActiveMonth == null
                                    ? null
                                    : l10n.statsMemoryCountLabel(
                                        stats.mostActiveMonth!.count,
                                      ),
                                color: AppColorTokens.of(context).warning,
                                onTap: stats.mostActiveMonth == null
                                    ? null
                                    : () {
                                        final month =
                                            stats.mostActiveMonth!.month;
                                        _openMemoryPeriod(
                                          start: month,
                                          endExclusive: DateTime(
                                            month.year,
                                            month.month + 1,
                                          ),
                                          label: _formatMonthLabel(
                                            context,
                                            month,
                                          ),
                                        );
                                      },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay4,
                        child: _SectionHeader(title: l10n.statsStreaksTitle),
                      ),
                      const SizedBox(height: 12),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay4,
                        child: _MetricGrid(
                          items: [
                            _MetricTileData(
                              cardKey: const ValueKey('stats-current-streak'),
                              icon: Icons.bolt_rounded,
                              label: l10n.statsCurrentStreak,
                              value: '${stats.currentStreak}',
                              footer: l10n.statsDayCountLabel(
                                stats.currentStreak,
                              ),
                              color: AppColorTokens.of(context).visited,
                              onTap:
                                  stats.currentStreakStart == null ||
                                      stats.currentStreakEndExclusive == null
                                  ? null
                                  : () => _openMemoryPeriod(
                                      start: stats.currentStreakStart!,
                                      endExclusive:
                                          stats.currentStreakEndExclusive!,
                                      label: l10n.statsCurrentStreak,
                                    ),
                            ),
                            _MetricTileData(
                              cardKey: const ValueKey('stats-longest-streak'),
                              icon: Icons.emoji_events_rounded,
                              label: l10n.statsLongestStreak,
                              value: '${stats.longestStreak}',
                              footer: l10n.statsDayCountLabel(
                                stats.longestStreak,
                              ),
                              color: AppColorTokens.of(context).wishlist,
                              onTap:
                                  stats.longestStreakStart == null ||
                                      stats.longestStreakEndExclusive == null
                                  ? null
                                  : () => _openMemoryPeriod(
                                      start: stats.longestStreakStart!,
                                      endExclusive:
                                          stats.longestStreakEndExclusive!,
                                      label: l10n.statsLongestStreak,
                                    ),
                            ),
                          ],
                        ),
                      ),
                      if (stats.topCategories.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        AnimatedSectionReveal(
                          delay: AppMotion.revealDelay4,
                          child: _SectionHeader(
                            title: l10n.statsTopCategoriesTitle,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AnimatedSectionReveal(
                          delay: AppMotion.revealDelay4,
                          child: _CategoryCard(
                            categories: stats.topCategories,
                            onCategoryTap: _openMemoryCategory,
                          ),
                        ),
                      ],
                      if (stats.topTrips.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        AnimatedSectionReveal(
                          delay: AppMotion.revealDelay4,
                          child: _SectionHeader(title: l10n.statsTopTripsTitle),
                        ),
                        const SizedBox(height: 12),
                        AnimatedSectionReveal(
                          delay: AppMotion.revealDelay4,
                          child: _RankedListCard(
                            items: stats.topTrips,
                            emptyLabel: l10n.statsTopListEmpty,
                            countLabelBuilder: l10n.tripMemoryCountLabel,
                            icon: Icons.luggage_rounded,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay4,
                        child: _SectionHeader(
                          title: l10n.statsMonthlyTimelineTitle,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay4,
                        child: _TimelineCard(
                          key: const ValueKey('stats-monthly-timeline'),
                          months: stats.monthlyTimeline,
                          onMonthTap: (month) => _openMemoryPeriod(
                            start: month.month,
                            endExclusive: DateTime(
                              month.month.year,
                              month.month.month + 1,
                            ),
                            label: _formatMonthLabel(context, month.month),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            loading: () => Column(
              key: ValueKey('stats-loading'),
              children: [
                _buildPageHeader(),
                Expanded(
                  child: StatsStateCard(
                    icon: Icons.query_stats_rounded,
                    title: l10n.statsTitle,
                    subtitle: l10n.commonLoading,
                    fillHeight: true,
                    action: SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColorTokens.of(context).accentWarm,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            error: (e, _) => _buildRefreshShell(
              key: const ValueKey('stats-error'),
              child: StatsStateCard(
                icon: Icons.error_outline_rounded,
                title: l10n.commonSomethingWentWrong,
                subtitle: l10n.commonTryAgainLater,
                accentColor: AppColorTokens.of(context).error,
                action: EditorialSecondaryButton(
                  label: l10n.commonRetry,
                  icon: Icons.refresh_rounded,
                  onPressed: _refreshStats,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageHeader({bool parentProvidesHorizontalPadding = false}) {
    final l10n = context.l10n;

    return AppScreenHeader(
      contentRole: AppContentRole.wide,
      family: AppScreenHeaderFamily.child,
      title: l10n.statsTitle,
      leading: const AppRouteLeadingButton(),
      padding: EdgeInsets.fromLTRB(
        parentProvidesHorizontalPadding ? 0 : AppSpacing.pageHorizontal,
        AppSpacing.md,
        parentProvidesHorizontalPadding ? 0 : AppSpacing.pageHorizontal,
        AppSpacing.md,
      ),
    );
  }

  String _formatMonthLabel(BuildContext context, DateTime? month) {
    if (month == null) {
      return '\u2014';
    }

    final locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.MMMM(locale).format(month);
  }

  void _openMemoryPeriod({
    required DateTime start,
    required DateTime endExclusive,
    required String label,
  }) {
    String dateKey(DateTime value) =>
        '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
    context.push(
      Uri(
        path: '/feed',
        queryParameters: {
          'from': dateKey(start),
          'to': dateKey(endExclusive),
          'label': label,
        },
      ).toString(),
    );
  }

  void _openMemoryCategory(StatsCategoryItem category) {
    context.push(
      Uri(
        path: '/feed',
        queryParameters: {
          'category': category.type,
          'label': context.l10n.poiTypeLabel(category.type),
        },
      ).toString(),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: AppColorTokens.of(context).textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricTileData {
  final Key? cardKey;
  final IconData icon;
  final String label;
  final String value;
  final String? footer;
  final Color color;
  final bool animateValue;
  final StatType? statType;
  final VoidCallback? onTap;

  const _MetricTileData({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.cardKey,
    this.footer,
    this.animateValue = false,
    this.statType,
    this.onTap,
  });
}

class _MetricGrid extends StatelessWidget {
  final List<_MetricTileData> items;

  const _MetricGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 440
            ? 2
            : ((constraints.maxWidth + 12) / 292).ceil();
        final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: _MetricCard(key: item.cardKey, item: item),
              ),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final _MetricTileData item;

  const _MetricCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final numericValue = double.tryParse(item.value);
    final destination = item.statType == null
        ? null
        : StatDestinationResolver.resolve(item.statType!);
    final onTap =
        item.onTap ??
        (destination == null ? null : () => context.push(destination.location));
    return PressableScale.builder(
      enabled: onTap != null,
      builder: (context, pressed) => AnimatedContainer(
        duration: MotionDurations.tap,
        curve: MotionCurves.tap,
        decoration: BoxDecoration(
          color: AppColorTokens.of(context).surfaceRaised,
          borderRadius: AppRadius.borderLg,
          border: Border.all(color: AppColorTokens.of(context).outlineSoft),
          boxShadow: [
            BoxShadow(
              color: item.color.withValues(alpha: pressed ? 0.12 : 0.05),
              blurRadius: pressed ? 16 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.borderLg,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: MotionDurations.tap,
                    curve: MotionCurves.tap,
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: pressed ? 0.2 : 0.14),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: item.color.withValues(
                            alpha: pressed ? 0.12 : 0.04,
                          ),
                          blurRadius: pressed ? 10 : 4,
                        ),
                      ],
                    ),
                    child: Icon(item.icon, color: item.color, size: 20),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (numericValue != null && item.animateValue)
                          AnimatedCountText(
                            value: numericValue,
                            style: TextStyle(
                              color: item.color,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          )
                        else
                          Text(
                            item.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: item.color,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption(
                            AppColorTokens.of(context).textSecondary,
                          ),
                        ),
                        if ((item.footer ?? '').isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.footer!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption(
                              AppColorTokens.of(context).textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: AppSpacing.xxs),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: AppColorTokens.of(context).textMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoverageCard extends StatelessWidget {
  final StatsDashboardData stats;

  const _CoverageCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: AppRadius.borderXl,
        border: Border.all(color: colors.outlineSoft),
        boxShadow: AppShadows.raisedPanel,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 92,
                height: 92,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: stats.worldCoverage),
                  duration: MotionDurations.progress,
                  curve: MotionCurves.progress,
                  builder: (context, animatedValue, _) {
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 92,
                          height: 92,
                          child: CircularProgressIndicator(
                            value: animatedValue,
                            strokeWidth: 8,
                            backgroundColor: colors.outlineSoft,
                            color: colors.visited,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        AnimatedCountText(
                          value: animatedValue * 100,
                          fractionDigits: 1,
                          suffix: '%',
                          delay: MotionDurations.progressSync,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.statsWorldCoverage,
                      style: AppTypography.cardTitle(colors.textPrimary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.statsCoverageSummary(
                        stats.visitedCountries,
                        stats.worldCountryCount,
                      ),
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _StatusPill(
                color: AppColorTokens.of(context).visited,
                label: l10n.statsVisited,
                value: stats.visitedCountries,
                statType: StatType.coverageVisitedCountries,
              ),
              _StatusPill(
                color: AppColorTokens.of(context).planned,
                label: l10n.statsPlanned,
                value: stats.plannedCountries,
                statType: StatType.coveragePlannedCountries,
              ),
              _StatusPill(
                color: AppColorTokens.of(context).wishlist,
                label: l10n.statsWishlist,
                value: stats.wishlistCountries,
                statType: StatType.coverageWishlistCountries,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShareMapCta extends StatelessWidget {
  const _ShareMapCta();

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/share-map'),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColorTokens.of(context).visited.withValues(alpha: 0.18),
                  AppColorTokens.of(context).planned.withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColorTokens.of(
                  context,
                ).visited.withValues(alpha: 0.25),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColorTokens.of(
                    context,
                  ).visited.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColorTokens.of(
                      context,
                    ).visited.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.map_rounded,
                    color: AppColorTokens.of(context).visited,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.shareMapCtaTitle,
                        style: TextStyle(
                          color: AppColorTokens.of(context).textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.shareMapCtaSubtitle,
                        style: TextStyle(
                          color: AppColorTokens.of(context).textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColorTokens.of(
                    context,
                  ).visited.withValues(alpha: 0.6),
                  size: 14,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final Color color;
  final String label;
  final int value;
  final StatType? statType;

  const _StatusPill({
    required this.color,
    required this.label,
    required this.value,
    this.statType,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final destination = statType == null
        ? null
        : StatDestinationResolver.resolve(statType!);
    return PressableScale(
      pressedScale: 0.98,
      enabled: destination != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: destination == null
              ? null
              : () => context.push(destination.location),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.outlineSoft),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$value',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.caption(
                    colors.textSecondary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RankedListCard extends StatelessWidget {
  final List<StatsRankedItem> items;
  final String emptyLabel;
  final String Function(int count) countLabelBuilder;
  final IconData icon;

  const _RankedListCard({
    required this.items,
    required this.emptyLabel,
    required this.countLabelBuilder,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                emptyLabel,
                style: TextStyle(color: AppColorTokens.of(context).textMuted),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  Material(
                    color: Colors.transparent,
                    child: _RankedListTile(
                      rank: i + 1,
                      item: items[i],
                      icon: icon,
                      countLabel: countLabelBuilder(items[i].count),
                    ),
                  ),
                  if (i != items.length - 1)
                    Divider(
                      height: 1,
                      color: AppColorTokens.of(context).outlineStrong,
                    ),
                ],
              ],
            ),
    );
  }
}

class _RankedListTile extends StatelessWidget {
  final int rank;
  final StatsRankedItem item;
  final IconData icon;
  final String countLabel;

  const _RankedListTile({
    required this.rank,
    required this.item,
    required this.icon,
    required this.countLabel,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      enabled: item.destinationRoute != null,
      child: ListTile(
        onTap: item.destinationRoute == null
            ? null
            : () => context.push(item.destinationRoute!),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$rank',
              style: TextStyle(
                color: AppColorTokens.of(context).textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColorTokens.of(
                  context,
                ).visited.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: AppColorTokens.of(context).visited,
                size: 18,
              ),
            ),
          ],
        ),
        title: Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColorTokens.of(context).textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: (item.subtitle ?? '').isEmpty
            ? null
            : Text(
                item.subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColorTokens.of(context).textSecondary,
                  fontSize: 12,
                ),
              ),
        trailing: Text(
          countLabel,
          style: TextStyle(
            color: AppColorTokens.of(context).textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final List<StatsCategoryItem> categories;
  final ValueChanged<StatsCategoryItem> onCategoryTap;

  const _CategoryCard({required this.categories, required this.onCategoryTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineStrong),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final category in categories)
            Builder(
              builder: (context) {
                final tone = poiCategoryColor(context, category.type);
                final isDark = Theme.of(context).brightness == Brightness.dark;
                return PressableScale(
                  key: ValueKey('stats-category-${category.type}'),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onCategoryTap(category),
                      borderRadius: BorderRadius.circular(14),
                      child: Ink(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          8,
                          7,
                          11,
                          7,
                        ),
                        decoration: BoxDecoration(
                          color: tone.withValues(alpha: isDark ? 0.17 : 0.09),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: tone.withValues(alpha: isDark ? 0.32 : 0.20),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: tone.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                _categoryIcon(category.type),
                                size: 16,
                                color: tone,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                l10n.poiTypeLabel(category.type),
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${category.count}',
                              style: TextStyle(
                                color: tone,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

IconData _categoryIcon(String type) => poiCategoryIcon(type, outlined: true);

class _TimelineCard extends StatelessWidget {
  final List<StatsMonthActivity> months;
  final ValueChanged<StatsMonthActivity> onMonthTap;

  const _TimelineCard({
    super.key,
    required this.months,
    required this.onMonthTap,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final maxCount = months.fold<int>(0, (max, item) {
      return item.count > max ? item.count : max;
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final visibleMonths = months.length <= 12
              ? months
              : months.sublist(months.length - 12);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var index = 0; index < visibleMonths.length; index++)
                Expanded(
                  child: _MonthBar(
                    key: ValueKey(
                      'stats-month-bar-'
                      '${visibleMonths[index].month.year}-'
                      '${visibleMonths[index].month.month}',
                    ),
                    label: DateFormat.MMM(
                      locale,
                    ).format(visibleMonths[index].month),
                    count: visibleMonths[index].count,
                    maxCount: maxCount == 0 ? 1 : maxCount,
                    onTap: () => onMonthTap(visibleMonths[index]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MonthBar extends StatelessWidget {
  final String label;
  final int count;
  final int maxCount;
  final VoidCallback onTap;

  const _MonthBar({
    super.key,
    required this.label,
    required this.count,
    required this.maxCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedHeight = count == 0 ? 12.0 : (count / maxCount) * 92 + 12;

    return Semantics(
      button: true,
      label: '$label, $count',
      child: PressableScale.builder(
        builder: (context, pressed) => Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '$count',
                    style: TextStyle(
                      color: AppColorTokens.of(context).textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 12, end: normalizedHeight),
                    duration: MotionDurations.progress,
                    curve: MotionCurves.progress,
                    builder: (context, animatedHeight, _) {
                      return Container(
                        width: 18,
                        height: animatedHeight,
                        decoration: BoxDecoration(
                          color: count == 0
                              ? AppColorTokens.of(context).outlineStrong
                              : AppColorTokens.of(
                                  context,
                                ).visited.withValues(alpha: pressed ? 1 : 0.9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: TextStyle(
                      color: AppColorTokens.of(context).textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
