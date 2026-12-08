import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/services/stat_destination_resolver.dart';
import '../../../core/services/stat_drilldown_service.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import 'stats_ui.dart';

final _destinationsProvider = StreamProvider.autoDispose
    .family<List<DestinationExplorerItem>, String>((ref, mode) {
      ref.watch(userGeoRevisionProvider);
      return ref
          .watch(statDrilldownServiceProvider)
          .watchDestinations(mode: mode);
    });

class DestinationsScreen extends ConsumerWidget {
  final String mode;

  const DestinationsScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destinationsAsync = ref.watch(_destinationsProvider(mode));

    return StatsPageShell(
      child: AppContentFrame(
        role: AppContentRole.explorer,
        child: SafeArea(
          child: MotionFadeSwitcher(
            child: destinationsAsync.when(
              data: (destinations) {
                if (destinations.isEmpty) {
                  return _DrilldownStateShell(
                    key: const ValueKey('destinations-empty'),
                    header: _buildHeader(context),
                    child: StatsStateCard(
                      icon: Icons.travel_explore_outlined,
                      title: context.l10n.drilldownEmptyTitle,
                      subtitle: _emptySubtitleForMode(context.l10n),
                      fillHeight: true,
                    ),
                  );
                }

                return StatsExplorerList<DestinationExplorerItem>(
                  key: const ValueKey('destinations-data'),
                  onRefresh: () {
                    ref.invalidate(_destinationsProvider(mode));
                    return ref.read(_destinationsProvider(mode).future);
                  },
                  title: _titleForMode(context.l10n),
                  countLabel:
                      '${destinations.length} · ${context.l10n.statsDestinationsCount}',
                  searchHint: context.l10n.offlineMapSearchDestinationHint,
                  clearSearchTooltip: context.l10n.searchClear,
                  leading: const AppRouteLeadingButton(
                    fallbackLocation: '/stats',
                  ),
                  items: destinations,
                  searchText: (item) =>
                      '${item.name} ${item.countryName ?? ''}',
                  noResultsLabel: context.l10n.searchNoResultsFor,
                  itemBuilder: (context, item, rank, isFirst, isLast) =>
                      StaggeredRevealItem(
                        index: rank - 1,
                        maxAnimatedItems: 8,
                        child: _DestinationCard(
                          item: item,
                          rank: rank,
                          isFirst: isFirst,
                          isLast: isLast,
                        ),
                      ),
                );
              },
              loading: () => _DrilldownStateShell(
                key: ValueKey('destinations-loading'),
                header: _buildHeader(context),
                child: StatsStateCard(
                  icon: Icons.travel_explore_rounded,
                  title: _titleForMode(context.l10n),
                  subtitle: context.l10n.commonLoading,
                  fillHeight: true,
                  action: SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColorTokens.of(context).accentWarm,
                    ),
                  ),
                ),
              ),
              error: (error, _) => _DrilldownStateShell(
                key: const ValueKey('destinations-error'),
                header: _buildHeader(context),
                child: StatsStateCard(
                  icon: Icons.error_outline_rounded,
                  title: context.l10n.commonSomethingWentWrong,
                  subtitle: context.l10n.commonTryAgainLater,
                  accentColor: AppColorTokens.of(context).error,
                  fillHeight: true,
                  action: EditorialSecondaryButton(
                    label: context.l10n.commonRetry,
                    icon: Icons.refresh_rounded,
                    onPressed: () =>
                        ref.invalidate(_destinationsProvider(mode)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return StatsExplorerStateHeader(
      title: _titleForMode(context.l10n),
      subtitle: context.l10n.statsDestinationsCount,
      leading: const AppRouteLeadingButton(fallbackLocation: '/stats'),
    );
  }

  String _titleForMode(AppLocalizations l10n) {
    switch (mode) {
      case StatDestinationResolver.destinationsModeVisited:
        return l10n.drilldownVisitedDestinationsTitle;
      case StatDestinationResolver.destinationsModeMemory:
      default:
        return l10n.drilldownMemoryDestinationsTitle;
    }
  }

  String _emptySubtitleForMode(AppLocalizations l10n) {
    switch (mode) {
      case StatDestinationResolver.destinationsModeVisited:
        return l10n.drilldownEmptyVisitedSubtitle;
      case StatDestinationResolver.destinationsModeMemory:
      default:
        return l10n.drilldownEmptyMemorySubtitle;
    }
  }
}

class _DestinationCard extends ConsumerWidget {
  final DestinationExplorerItem item;
  final int rank;
  final bool isFirst;
  final bool isLast;

  const _DestinationCard({
    required this.item,
    required this.rank,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canOpen = item.countryId != null && item.countryId!.isNotEmpty;
    final statusColor = AppTheme.statusColor(
      item.status,
      AppColorTokens.of(context),
    );
    final localizedContent = ref.read(localizedContentServiceProvider);
    final locale = Localizations.localeOf(context);
    final localizedPlaceName = ref
        .watch(
          localizedPlaceNameByIdProvider((
            placeId: item.placeId,
            fallbackName: item.name,
            languageCode: locale.languageCode,
          )),
        )
        .maybeWhen(data: (value) => value, orElse: () => item.name);
    final countryLabel = localizedContent.locationLabel(
      countryId: item.countryId,
      countryName: item.countryName,
      locale: locale,
    );

    return StatsExplorerRow(
      rank: rank,
      isFirst: isFirst,
      isLast: isLast,
      leading: StatsIdentityMark(
        icon: Icons.travel_explore_rounded,
        color: statusColor,
      ),
      title: localizedPlaceName,
      subtitle: countryLabel.isEmpty ? null : countryLabel,
      onTap: canOpen
          ? () => context.push(
              '/country/${Uri.encodeComponent(item.countryId!)}/destination/${Uri.encodeComponent(item.placeId)}',
            )
          : null,
      metrics: [
        StatsInlineMetric(
          icon: Icons.auto_stories_rounded,
          color: AppColorTokens.of(context).visited,
          label: context.l10n.statsMemoryCountLabel(item.memoryCount),
        ),
        StatsInlineMetric(
          icon: Icons.place_rounded,
          color: AppColorTokens.of(context).planned,
          label: context.l10n.statsPlaceCountLabel(item.placeCount),
        ),
      ],
    );
  }
}

class _DrilldownStateShell extends StatelessWidget {
  final Widget header;
  final Widget child;

  const _DrilldownStateShell({
    super.key,
    required this.header,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        header,
        Expanded(child: child),
      ],
    );
  }
}
