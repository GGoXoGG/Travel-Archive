import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/map_engine/performance/map_engine_prewarmer.dart';
import '../../../core/poi/poi_category_catalog.dart';
import '../../../core/utils/status_propagation_l10n.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/geo_entity_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import 'travel_place_ui.dart';

@visibleForTesting
List<String> travelPlaceAvailableFilterTypes(
  Iterable<String> poiTypes, {
  String Function(String type)? labelFor,
}) {
  return [
    'all',
    ...PoiCategoryCatalog.presentKeysByCount(poiTypes, labelFor: labelFor),
  ];
}

class DestinationScreen extends ConsumerStatefulWidget {
  final String countryId;
  final String destinationId;
  final bool openedFromMap;
  const DestinationScreen({
    super.key,
    required this.countryId,
    required this.destinationId,
    this.openedFromMap = false,
  });

  @override
  ConsumerState<DestinationScreen> createState() => _DestinationScreenState();
}

class _DestinationScreenState extends ConsumerState<DestinationScreen> {
  String _selectedType = 'all';
  String _searchQuery = '';
  bool _placeStatusBusy = false;
  final _searchCtrl = TextEditingController();
  final _scrollController = ScrollController();
  final _collapseController = GeoEntityTitleCollapseController();

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _collapseController
      ..removeListener(_handleCollapse)
      ..dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _collapseController.addListener(_handleCollapse);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final session = ref.read(sessionServiceProvider);
      unawaited(
        session.updateLocation(
          countryId: widget.countryId,
          placeId: widget.destinationId,
        ),
      );
    });
  }

  void _handleScroll() =>
      _collapseController.update(_scrollController.position.pixels);

  void _handleCollapse() {
    if (mounted) setState(() {});
  }

  String _placeStatusLabel(AppLocalizations l10n, String status) {
    return switch (status) {
      'visited' => l10n.statsVisited,
      'planned' => l10n.statsPlanned,
      'wishlist' => l10n.statsWishlist,
      _ => l10n.countryNotVisitedState,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final locale = Localizations.localeOf(context);
    final localizedContent = ref.read(localizedContentServiceProvider);
    final placeAsync = ref.watch(destinationProvider(widget.destinationId));
    final countryAsync = ref.watch(countryProvider(widget.countryId));
    final poisAsync = ref.watch(
      poisByDestinationProvider(widget.destinationId),
    );
    final localizedPoiNamesAsync = ref.watch(
      localizedPoiNamesForPlaceProvider((
        placeId: widget.destinationId,
        languageCode: locale.languageCode,
      )),
    );

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppContentFrame(
        role: AppContentRole.wideDetail,
        child: TravelPlaceBackground(
          child: SafeArea(
            child: placeAsync.when(
              skipLoadingOnReload: true,
              skipLoadingOnRefresh: true,
              data: (place) {
                if (place == null) {
                  return TravelPlaceStateCard(
                    icon: Icons.location_off_rounded,
                    title: l10n.destinationTitleFallback,
                    subtitle: l10n.commonTryAgainLater,
                  );
                }
                final availableTypes = poisAsync.maybeWhen(
                  skipLoadingOnReload: true,
                  skipLoadingOnRefresh: true,
                  data: (pois) => travelPlaceAvailableFilterTypes(
                    pois.map((poi) => poi.type),
                    labelFor: l10n.poiTypeLabel,
                  ),
                  orElse: () => const ['all'],
                );
                final selectedType = availableTypes.contains(_selectedType)
                    ? _selectedType
                    : 'all';
                final placeName = ref
                    .watch(
                      localizedPlaceNameProvider((
                        place: place,
                        languageCode: locale.languageCode,
                      )),
                    )
                    .maybeWhen(
                      data: (value) => value,
                      orElse: () => place.name,
                    );
                final countryName = countryAsync.maybeWhen(
                  data: (country) => country == null
                      ? widget.countryId
                      : localizedContent.countryDisplayName(country, locale),
                  orElse: () => widget.countryId,
                );
                return Column(
                  children: [
                    GeoEntityTopBar(
                      title: placeName,
                      collapsed: _collapseController.collapsed,
                      onBack: () => context.pop(),
                      actions: [
                        GeoEntityTopBarAction(
                          icon: Icons.map_outlined,
                          label: l10n.a11yShowOnMap,
                          onPressed: _openPlaceMap,
                        ),
                        GeoEntityTopBarAction(
                          icon: Icons.info_outline_rounded,
                          label: l10n.geographicInfoCta,
                          onPressed: _openPlaceInfo,
                        ),
                        GeoEntityTopBarAction(
                          icon: Icons.add_location_alt_rounded,
                          label: l10n.addPoiTitle,
                          onPressed: () => context.push(
                            '/destination/${Uri.encodeComponent(widget.destinationId)}/poi/new',
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: NestedScrollView(
                        controller: _scrollController,
                        headerSliverBuilder: (context, innerBoxIsScrolled) => [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.sm,
                              AppSpacing.lg,
                              AppSpacing.sm,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: TravelPlaceHeroCard(
                                title: placeName,
                                subtitle: _placeStatusLabel(l10n, place.status),
                                contextLabel: countryName,
                                searchController: _searchCtrl,
                                onSearchChanged: (value) => setState(() {
                                  _searchQuery = value;
                                }),
                                onSearchClear: () => setState(() {
                                  _searchCtrl.clear();
                                  _searchQuery = '';
                                }),
                                selectedStatus: place.status,
                                statusBusy: _placeStatusBusy,
                                onStatusChanged: (status) =>
                                    _setPlaceStatus(place, status),
                              ),
                            ),
                          ),
                          if (availableTypes.length > 1)
                            SliverToBoxAdapter(
                              child: SizedBox(
                                height: 52,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.lg,
                                    vertical: AppSpacing.xs,
                                  ),
                                  itemCount: availableTypes.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: AppSpacing.xs),
                                  itemBuilder: (context, index) {
                                    final type = availableTypes[index];
                                    final selected = type == selectedType;
                                    return TravelPlaceFilterChipButton(
                                      icon: type == 'all'
                                          ? Icons.apps_rounded
                                          : travelPlaceTypeIcon(type),
                                      label: type == 'all'
                                          ? l10n.travelPlaceFilterAll
                                          : l10n.poiTypeLabel(type),
                                      selected: selected,
                                      onTap: () =>
                                          setState(() => _selectedType = type),
                                    );
                                  },
                                ),
                              ),
                            ),
                        ],
                        body: MotionFadeSwitcher(
                          child: KeyedSubtree(
                            key: ValueKey(
                              'travel-place-$selectedType-$_searchQuery',
                            ),
                            child: poisAsync.when(
                              skipLoadingOnReload: true,
                              skipLoadingOnRefresh: true,
                              data: (pois) {
                                final localizedPoiNames = localizedPoiNamesAsync
                                    .maybeWhen(
                                      skipLoadingOnReload: true,
                                      skipLoadingOnRefresh: true,
                                      data: (value) => value,
                                      orElse: () => const <String, String>{},
                                    );
                                var filtered = pois;
                                if (selectedType != 'all') {
                                  filtered = filtered
                                      .where(
                                        (p) => PoiCategoryCatalog.matches(
                                          p.type,
                                          selectedType,
                                        ),
                                      )
                                      .toList();
                                }
                                if (_searchQuery.isNotEmpty) {
                                  filtered = filtered
                                      .where(
                                        (p) => localizedContent.matchesQuery(
                                          _searchQuery,
                                          primary: p.name,
                                          alternates: [localizedPoiNames[p.id]],
                                        ),
                                      )
                                      .toList();
                                }
                                final indexedPois = filtered.indexed.toList();
                                indexedPois.sort((left, right) {
                                  final rankComparison = _poiStatusRank(
                                    left.$2.status,
                                  ).compareTo(_poiStatusRank(right.$2.status));
                                  return rankComparison == 0
                                      ? left.$1.compareTo(right.$1)
                                      : rankComparison;
                                });
                                filtered = indexedPois
                                    .map((entry) => entry.$2)
                                    .toList(growable: false);
                                if (filtered.isEmpty) {
                                  return TravelPlaceStateCard(
                                    icon: Icons.place_rounded,
                                    title: l10n.travelPlaceNoPlacesFoundTitle,
                                    subtitle: l10n.travelPlaceNoPoisSubtitle,
                                  );
                                }
                                return RefreshIndicator(
                                  onRefresh: _refreshPois,
                                  color: colors.accentWarm,
                                  child: ListView.builder(
                                    keyboardDismissBehavior:
                                        ScrollViewKeyboardDismissBehavior
                                            .onDrag,
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      AppSpacing.lg,
                                      AppSpacing.sm,
                                      AppSpacing.lg,
                                      AppSpacing.xxl,
                                    ),
                                    itemCount: filtered.length + 1,
                                    itemBuilder: (context, index) {
                                      if (index == 0) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: AppSpacing.md,
                                          ),
                                          child: AnimatedSectionReveal(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                EditorialSectionHeader(
                                                  title: l10n
                                                      .travelMapPlacesCount(
                                                        filtered.length,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }

                                      final adjustedIndex = index - 1;
                                      final poi = filtered[adjustedIndex];
                                      final displayName =
                                          localizedPoiNames[poi.id] ?? poi.name;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: AppSpacing.sm,
                                        ),
                                        child: StaggeredRevealItem(
                                          index: adjustedIndex,
                                          maxAnimatedItems: 6,
                                          child: _PoiCard(
                                            poi: poi,
                                            displayName: displayName,
                                            onMarkVisited: () => unawaited(
                                              _markPoiVisited(poi.id),
                                            ),
                                            onTap: () => context.push(
                                              '/poi/${Uri.encodeComponent(poi.id)}',
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                              loading: () => TravelPlaceStateCard(
                                icon: Icons.travel_explore_rounded,
                                title: l10n.commonLoading,
                                subtitle: l10n.destinationLoadingPlacesSubtitle,
                                loading: true,
                              ),
                              error: (err, _) => TravelPlaceStateCard(
                                icon: Icons.error_outline_rounded,
                                title: l10n.commonSomethingWentWrong,
                                subtitle: l10n.commonTryAgainLater,
                                actionLabel: l10n.commonRetry,
                                onAction: _refreshPois,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => TravelPlaceStateCard(
                icon: Icons.travel_explore_rounded,
                title: l10n.commonLoading,
                subtitle: l10n.destinationLoadingPlacesSubtitle,
                loading: true,
              ),
              error: (_, _) => TravelPlaceStateCard(
                icon: Icons.error_outline_rounded,
                title: l10n.commonSomethingWentWrong,
                subtitle: l10n.commonTryAgainLater,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openPlaceMap() {
    if (widget.openedFromMap) {
      context.pop();
      return;
    }
    unawaited(
      MapEnginePrewarmer.request(reason: 'destination_list_map_selected'),
    );
    context.push(
      '/country/${widget.countryId}/destination/${Uri.encodeComponent(widget.destinationId)}/map?from=list',
    );
  }

  Future<void> _openPlaceInfo() async {
    final explore = await context.push<bool>(
      '/country/${widget.countryId}/destination/${Uri.encodeComponent(widget.destinationId)}/info',
    );
    if (explore == true && mounted) _openPlaceMap();
  }

  Future<void> _refreshPois() async {
    ref.invalidate(poisByDestinationProvider(widget.destinationId));
  }

  Future<void> _setPlaceStatus(TravelDestination place, String status) async {
    if (_placeStatusBusy) return;
    setState(() => _placeStatusBusy = true);
    try {
      final result = await ref
          .read(statusPropagationProvider)
          .onPlaceStatusChanged(
            placeId: place.id,
            newStatus: place.status == status ? 'default' : status,
          );
      if (!mounted) return;
      final message = result.localizedMessage(context.l10n);
      if (message != null) {
        AppFeedback.showStatus(
          context,
          kind: result.blocked
              ? AppFeedbackKind.blocked
              : AppFeedbackKind.visited,
          title: message,
        );
      }
    } finally {
      if (mounted) setState(() => _placeStatusBusy = false);
    }
  }

  Future<void> _markPoiVisited(String poiId) async {
    await ref
        .read(poiRelationshipOperationServiceProvider)
        .toggleStatus(poiId: poiId, status: 'visited');
  }

  int _poiStatusRank(String status) => switch (status) {
    'visited' => 0,
    'wishlist' => 1,
    'planned' => 2,
    _ => 3,
  };
}

class _PoiCard extends StatelessWidget {
  final Poi poi;
  final String displayName;
  final VoidCallback onMarkVisited;
  final VoidCallback onTap;

  const _PoiCard({
    required this.poi,
    required this.displayName,
    required this.onMarkVisited,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = travelPlaceTypeIcon(poi.type);
    final color = travelPlaceTypeColor(context, poi.type);
    final status = poi.status.trim().toLowerCase();
    final statusLabel = switch (status) {
      'visited' => context.l10n.statsVisited,
      'wishlist' => context.l10n.statsWishlist,
      'planned' => context.l10n.statsPlanned,
      _ => null,
    };
    final statusColor = switch (status) {
      'visited' => AppColorTokens.of(context).visited,
      'wishlist' => AppColorTokens.of(context).wishlist,
      'planned' => AppColorTokens.of(context).planned,
      _ => null,
    };
    return TravelPlacePoiCard(
      icon: icon,
      color: color,
      title: displayName,
      typeLabel: context.l10n.poiTypeLabel(poi.type),
      subtitle: null,
      statusLabel: statusLabel,
      statusColor: statusColor,
      // Every POI gets the same affordance: a filled check means visited;
      // an empty one promotes any other state straight to visited.
      showVisitToggle: true,
      isVisited: status == 'visited',
      onVisitToggle: status == 'visited' ? null : onMarkVisited,
      onTap: onTap,
    );
  }
}
