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

final _countriesProvider = StreamProvider.autoDispose
    .family<List<CountryExplorerItem>, String>((ref, mode) {
      ref.watch(userGeoRevisionProvider);
      return ref.watch(statDrilldownServiceProvider).watchCountries(mode: mode);
    });

class CountriesScreen extends ConsumerWidget {
  final String mode;

  const CountriesScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countriesAsync = ref.watch(_countriesProvider(mode));

    return StatsPageShell(
      child: AppContentFrame(
        role: AppContentRole.explorer,
        child: SafeArea(
          child: MotionFadeSwitcher(
            child: countriesAsync.when(
              data: (countries) {
                if (countries.isEmpty) {
                  return _DrilldownStateShell(
                    key: const ValueKey('countries-empty'),
                    header: _buildHeader(context),
                    child: StatsStateCard(
                      icon: Icons.public_off_rounded,
                      title: context.l10n.drilldownEmptyTitle,
                      subtitle: _emptySubtitleForMode(context.l10n),
                      fillHeight: true,
                    ),
                  );
                }

                return StatsExplorerList<CountryExplorerItem>(
                  key: const ValueKey('countries-data'),
                  onRefresh: () {
                    ref.invalidate(_countriesProvider(mode));
                    return ref.read(_countriesProvider(mode).future);
                  },
                  title: _titleForMode(context.l10n),
                  countLabel:
                      '${countries.length} · ${context.l10n.statsCountriesCount}',
                  searchHint: context.l10n.globeSearchCountryHint,
                  clearSearchTooltip: context.l10n.searchClear,
                  leading: const AppRouteLeadingButton(
                    fallbackLocation: '/stats',
                  ),
                  items: countries,
                  searchText: (item) => item.name,
                  noResultsLabel: context.l10n.searchNoResultsFor,
                  itemBuilder: (context, item, rank, isFirst, isLast) =>
                      StaggeredRevealItem(
                        index: rank - 1,
                        maxAnimatedItems: 8,
                        child: _CountryCard(
                          item: item,
                          rank: rank,
                          isFirst: isFirst,
                          isLast: isLast,
                        ),
                      ),
                );
              },
              loading: () => _DrilldownStateShell(
                key: ValueKey('countries-loading'),
                header: _buildHeader(context),
                child: StatsStateCard(
                  icon: Icons.public_rounded,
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
                key: const ValueKey('countries-error'),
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
                    onPressed: () => ref.invalidate(_countriesProvider(mode)),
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
      subtitle: context.l10n.statsCountriesCount,
      leading: const AppRouteLeadingButton(fallbackLocation: '/stats'),
    );
  }

  String _titleForMode(AppLocalizations l10n) {
    switch (mode) {
      case StatDestinationResolver.countriesModeVisited:
        return l10n.drilldownVisitedCountriesTitle;
      case StatDestinationResolver.countriesModePlanned:
        return l10n.drilldownPlannedCountriesTitle;
      case StatDestinationResolver.countriesModeWishlist:
        return l10n.drilldownWishlistCountriesTitle;
      case StatDestinationResolver.countriesModeMemory:
      default:
        return l10n.drilldownMemoryCountriesTitle;
    }
  }

  String _emptySubtitleForMode(AppLocalizations l10n) {
    switch (mode) {
      case StatDestinationResolver.countriesModeVisited:
        return l10n.drilldownEmptyVisitedSubtitle;
      case StatDestinationResolver.countriesModePlanned:
        return l10n.drilldownEmptyPlannedSubtitle;
      case StatDestinationResolver.countriesModeWishlist:
        return l10n.drilldownEmptyWishlistSubtitle;
      case StatDestinationResolver.countriesModeMemory:
      default:
        return l10n.drilldownEmptyMemorySubtitle;
    }
  }
}

class _CountryCard extends ConsumerWidget {
  final CountryExplorerItem item;
  final int rank;
  final bool isFirst;
  final bool isLast;

  const _CountryCard({
    required this.item,
    required this.rank,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = AppTheme.statusColor(
      item.status,
      AppColorTokens.of(context),
    );
    final localizedContent = ref.read(localizedContentServiceProvider);
    final title = localizedContent.countryDisplayNameByCode(
      item.countryId,
      Localizations.localeOf(context),
      fallbackName: item.name,
    );

    return StatsExplorerRow(
      rank: rank,
      isFirst: isFirst,
      isLast: isLast,
      leading: StatsCountryFlag(
        countryCode: item.countryId,
        semanticLabel: title,
      ),
      title: title,
      subtitle: _statusLabel(context.l10n, item.status),
      onTap: () =>
          context.push('/country/${Uri.encodeComponent(item.countryId)}'),
      metrics: [
        StatsInlineMetric(
          icon: Icons.travel_explore_rounded,
          color: AppColorTokens.of(context).planned,
          label: context.l10n.statsDestinationCountLabel(item.destinationCount),
        ),
        StatsInlineMetric(
          icon: Icons.place_rounded,
          color: AppColorTokens.of(context).wishlist,
          label: context.l10n.statsPlaceCountLabel(item.placeCount),
        ),
        StatsInlineMetric(
          icon: Icons.auto_stories_rounded,
          color: statusColor,
          label: context.l10n.statsMemoryCountLabel(item.memoryCount),
        ),
      ],
    );
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    switch (status) {
      case 'visited':
        return l10n.statsVisited;
      case 'planned':
        return l10n.statsPlanned;
      case 'wishlist':
        return l10n.statsWishlist;
      default:
        return l10n.countryUnknown;
    }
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
