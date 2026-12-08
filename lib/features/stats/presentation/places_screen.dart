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

final _placesProvider = StreamProvider.autoDispose
    .family<List<PlaceExplorerItem>, String>((ref, mode) {
      ref.watch(userGeoRevisionProvider);
      return ref.watch(statDrilldownServiceProvider).watchPlaces(mode: mode);
    });

class PlacesScreen extends ConsumerWidget {
  final String mode;

  const PlacesScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placesAsync = ref.watch(_placesProvider(mode));

    return StatsPageShell(
      child: AppContentFrame(
        role: AppContentRole.explorer,
        child: SafeArea(
          child: MotionFadeSwitcher(
            child: placesAsync.when(
              data: (places) {
                if (places.isEmpty) {
                  return _DrilldownStateShell(
                    key: const ValueKey('places-empty'),
                    header: _buildHeader(context),
                    child: StatsStateCard(
                      icon: Icons.place_outlined,
                      title: context.l10n.drilldownEmptyTitle,
                      subtitle: _emptySubtitleForMode(context.l10n),
                      fillHeight: true,
                    ),
                  );
                }

                return StatsExplorerList<PlaceExplorerItem>(
                  key: const ValueKey('places-data'),
                  onRefresh: () {
                    ref.invalidate(_placesProvider(mode));
                    return ref.read(_placesProvider(mode).future);
                  },
                  title: _titleForMode(context.l10n),
                  countLabel:
                      '${places.length} · ${context.l10n.statsPlacesCount}',
                  searchHint: context.l10n.travelPlaceSearchHint,
                  clearSearchTooltip: context.l10n.searchClear,
                  leading: const AppRouteLeadingButton(
                    fallbackLocation: '/stats',
                  ),
                  items: places,
                  searchText: (item) =>
                      '${item.name} ${item.placeName ?? ''} ${item.countryName ?? ''} ${item.type}',
                  noResultsLabel: context.l10n.searchNoResultsFor,
                  itemBuilder: (context, item, rank, isFirst, isLast) =>
                      StaggeredRevealItem(
                        index: rank - 1,
                        maxAnimatedItems: 8,
                        child: _PlaceCard(
                          item: item,
                          rank: rank,
                          isFirst: isFirst,
                          isLast: isLast,
                        ),
                      ),
                );
              },
              loading: () => _DrilldownStateShell(
                key: ValueKey('places-loading'),
                header: _buildHeader(context),
                child: StatsStateCard(
                  icon: Icons.place_rounded,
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
                key: const ValueKey('places-error'),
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
                    onPressed: () => ref.invalidate(_placesProvider(mode)),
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
      subtitle: context.l10n.statsPlacesCount,
      leading: const AppRouteLeadingButton(fallbackLocation: '/stats'),
    );
  }

  String _titleForMode(AppLocalizations l10n) {
    switch (mode) {
      case StatDestinationResolver.placesModePlanned:
        return l10n.drilldownPlannedPlacesTitle;
      case StatDestinationResolver.placesModeWishlist:
        return l10n.drilldownWishlistPlacesTitle;
      case StatDestinationResolver.placesModeVisited:
      default:
        return l10n.drilldownVisitedPlacesTitle;
    }
  }

  String _emptySubtitleForMode(AppLocalizations l10n) {
    switch (mode) {
      case StatDestinationResolver.placesModePlanned:
        return l10n.drilldownEmptyPlannedSubtitle;
      case StatDestinationResolver.placesModeWishlist:
        return l10n.drilldownEmptyWishlistSubtitle;
      case StatDestinationResolver.placesModeVisited:
      default:
        return l10n.drilldownEmptyVisitedSubtitle;
    }
  }
}

class _PlaceCard extends ConsumerWidget {
  final PlaceExplorerItem item;
  final int rank;
  final bool isFirst;
  final bool isLast;

  const _PlaceCard({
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
    final locale = Localizations.localeOf(context);
    final localizedPoiName = ref
        .watch(
          localizedPoiNameByIdProvider((
            poiId: item.poiId,
            fallbackName: item.name,
            languageCode: locale.languageCode,
          )),
        )
        .maybeWhen(data: (value) => value, orElse: () => item.name);
    final localizedPlaceName = item.placeId == null || item.placeName == null
        ? item.placeName
        : ref
              .watch(
                localizedPlaceNameByIdProvider((
                  placeId: item.placeId!,
                  fallbackName: item.placeName!,
                  languageCode: locale.languageCode,
                )),
              )
              .maybeWhen(data: (value) => value, orElse: () => item.placeName);
    final location = localizedContent.locationLabel(
      placeName: localizedPlaceName,
      countryId: item.countryId,
      countryName: item.countryName,
      locale: locale,
    );

    final typeIcon = _placeTypeIcon(item.type);
    return StatsExplorerRow(
      rank: rank,
      isFirst: isFirst,
      isLast: isLast,
      leading: StatsIdentityMark(icon: typeIcon, color: statusColor),
      title: localizedPoiName,
      subtitle: location.isEmpty ? null : location,
      onTap: () => context.push('/poi/${Uri.encodeComponent(item.poiId)}'),
      metrics: [
        StatsInlineMetric(
          icon: Icons.auto_stories_rounded,
          color: statusColor,
          label: context.l10n.statsMemoryCountLabel(item.memoryCount),
        ),
        StatsInlineMetric(
          icon: typeIcon,
          color: AppColorTokens.of(context).textMuted,
          label: context.l10n.poiTypeLabel(item.type),
        ),
      ],
    );
  }
}

IconData _placeTypeIcon(String type) {
  switch (type.trim().toLowerCase()) {
    case 'museum':
    case 'gallery':
      return Icons.museum_rounded;
    case 'restaurant':
    case 'cafe':
    case 'food':
      return Icons.restaurant_rounded;
    case 'park':
    case 'natural_site':
      return Icons.park_rounded;
    case 'beach':
      return Icons.beach_access_rounded;
    case 'hotel':
    case 'accommodation':
      return Icons.hotel_rounded;
    case 'monument':
    case 'attraction':
    case 'historic':
      return Icons.account_balance_rounded;
    default:
      return Icons.place_rounded;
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
