import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/country_surface_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/map_engine/performance/map_engine_prewarmer.dart';
import '../../../core/services/status_propagation_service.dart';
import '../../../core/utils/search_normalizer.dart';
import '../../../core/utils/status_propagation_l10n.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/geo_entity_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../application/country_surface_models.dart';
import '../application/country_surface_policy_registry.dart';
import 'country_ui.dart';

class CountryScreen extends ConsumerStatefulWidget {
  final String countryId;
  final bool openedFromMap;

  const CountryScreen({
    super.key,
    required this.countryId,
    this.openedFromMap = false,
  });

  @override
  ConsumerState<CountryScreen> createState() => _CountryScreenState();
}

class _CountryScreenState extends ConsumerState<CountryScreen> {
  final Set<String> _busyNodeIds = <String>{};
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _countryStatusBusy = false;
  final _scrollController = ScrollController();
  final _collapseController = GeoEntityTitleCollapseController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _collapseController.addListener(_handleCollapse);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(
          ref.read(sessionServiceProvider).updateLastCountry(widget.countryId),
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _collapseController
      ..removeListener(_handleCollapse)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() =>
      _collapseController.update(_scrollController.position.pixels);

  void _handleCollapse() {
    if (mounted) setState(() {});
  }

  ({
    String countryId,
    CountrySurfaceType surfaceType,
    String? selectedAdmin1Code,
    String? languageCode,
  })
  _surfaceArgsFor(CountrySurfaceType surfaceType) => (
    countryId: widget.countryId,
    surfaceType: surfaceType,
    selectedAdmin1Code: null,
    languageCode: Localizations.localeOf(context).languageCode,
  );

  Future<void> _refreshSurface() async {
    final policy = ref
        .read(countrySurfacePolicyRegistryProvider)
        .policyFor(widget.countryId);
    final surfaceType = policy.resolveSurfaceType(
      ref.read(selectedCountrySurfaceTypeProvider(widget.countryId)),
    );
    final args = _surfaceArgsFor(surfaceType);
    ref.invalidate(countryVisibleSurfaceProvider(args));
    ref.invalidate(countrySurfaceProvider(args));
    if (surfaceType == CountrySurfaceType.regions) {
      ref.invalidate(
        countryAdmin1SurfaceProvider((
          countryId: widget.countryId,
          languageCode: Localizations.localeOf(context).languageCode,
        )),
      );
    } else {
      ref.invalidate(
        countryDestinationSurfaceProvider((
          countryId: widget.countryId,
          selectedAdmin1Code: null,
          languageCode: Localizations.localeOf(context).languageCode,
        )),
      );
    }
    await ref.read(countryVisibleSurfaceProvider(args).future);
  }

  TravelDestination? _projectedDestinationForNode(
    SurfaceNode node, {
    required Map<String, TravelDestination> destinationsById,
    required Map<String, TravelDestination> destinationsByGeonameId,
  }) {
    if (node.kind == SurfaceNodeKind.admin1Region) {
      return destinationsById[node.id];
    }
    return destinationsByGeonameId[node.geonameId?.toString() ?? ''] ??
        destinationsById[node.id];
  }

  Widget _buildSurfaceTypeToggle(CountrySurfacePolicy policy) {
    if (!policy.showSurfaceToggle) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final selected = ref.watch(
      selectedCountrySurfaceTypeProvider(widget.countryId),
    );
    final resolvedSelected = policy.resolveSurfaceType(selected);
    final items = <CountrySegmentItem>[
      if (policy.supportsRegions)
        CountrySegmentItem(
          icon: Icons.map_rounded,
          label: l10n.countrySurfaceRegions,
          selected: resolvedSelected == CountrySurfaceType.regions,
          onTap: () {
            ref
                .read(
                  selectedCountrySurfaceTypeProvider(widget.countryId).notifier,
                )
                .select(CountrySurfaceType.regions);
          },
        ),
      if (policy.supportsDestinations)
        CountrySegmentItem(
          icon: Icons.travel_explore_rounded,
          label: l10n.homeAtlasMetricDestinations,
          selected: resolvedSelected == CountrySurfaceType.destinations,
          onTap: () {
            ref
                .read(
                  selectedCountrySurfaceTypeProvider(widget.countryId).notifier,
                )
                .select(CountrySurfaceType.destinations);
          },
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: CountrySegmentedToggle(items: items),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final countryAsync = ref.watch(countryProvider(widget.countryId));
    final surfacePolicy = ref
        .read(countrySurfacePolicyRegistryProvider)
        .policyFor(widget.countryId);
    final selectedSurfaceType = surfacePolicy.resolveSurfaceType(
      ref.watch(selectedCountrySurfaceTypeProvider(widget.countryId)),
    );
    final surfaceArgs = _surfaceArgsFor(selectedSurfaceType);
    final localizedContent = ref.read(localizedContentServiceProvider);
    final locale = Localizations.localeOf(context);

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppContentFrame(
        role: AppContentRole.explorer,
        child: CountryDetailBackground(
          child: SafeArea(
            child: countryAsync.when(
              skipLoadingOnReload: true,
              skipLoadingOnRefresh: true,
              data: (country) {
                if (country == null) {
                  return CountryStateCard(
                    icon: Icons.public_off_rounded,
                    title: l10n.countryUnknown,
                    subtitle: l10n.commonTryAgainLater,
                  );
                }

                final countryTitle = localizedContent.countryDisplayName(
                  country,
                  locale,
                );
                final placesAsync = ref.watch(
                  destinationsByCountryProvider(widget.countryId),
                );
                final manualVisitIdsAsync = ref.watch(
                  manualVisitIdsProvider(Patch5VisitSubject.place),
                );
                final manualVisitIds =
                    manualVisitIdsAsync.value ?? const <String>{};
                // Country POIs are only rendered by the mixed search results.
                // Avoid materializing the (currently capped at 500) country-wide
                // set on every ordinary country-list visit.
                final poisAsync = _searchQuery.trim().isEmpty
                    ? const AsyncData<List<Poi>>(<Poi>[])
                    : ref.watch(poisByCountryProvider(widget.countryId));
                final surfaceAsync = ref.watch(
                  countryVisibleSurfaceProvider(surfaceArgs),
                );
                return Column(
                  children: [
                    GeoEntityTopBar(
                      title: countryTitle,
                      collapsed: _collapseController.collapsed,
                      onBack: () => context.pop(),
                      actions: [
                        GeoEntityTopBarAction(
                          icon: Icons.map_outlined,
                          label: l10n.a11yShowOnMap,
                          onPressed: _openCountryMap,
                        ),
                        GeoEntityTopBarAction(
                          icon: Icons.info_outline_rounded,
                          label: l10n.geographicInfoCta,
                          onPressed: _openCountryInfo,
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
                              child: CountryHeroCard(
                                title: countryTitle,
                                subtitle: _statusLabel(l10n, country.status),
                                selectedStatus: country.status,
                                statusBusy: _countryStatusBusy,
                                onStatusChanged: (status) =>
                                    _setCountryStatus(country, status),
                                searchController: _searchController,
                                onSearchChanged: (value) =>
                                    setState(() => _searchQuery = value),
                                onSearchClear: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              ),
                            ),
                          ),
                          if (surfacePolicy.showSurfaceToggle)
                            SliverToBoxAdapter(
                              child: _buildSurfaceTypeToggle(surfacePolicy),
                            ),
                        ],
                        body: MotionFadeSwitcher(
                          child: KeyedSubtree(
                            key: ValueKey(
                              'country-body-${selectedSurfaceType.name}-$_searchQuery',
                            ),
                            child: placesAsync.when(
                              skipLoadingOnReload: true,
                              skipLoadingOnRefresh: true,
                              data: (projectedDestinations) {
                                final destinationsById = {
                                  for (final destination
                                      in projectedDestinations)
                                    destination.id: destination,
                                };
                                final destinationsByGeonameId = {
                                  for (final destination
                                      in projectedDestinations)
                                    if (destination.geonameId != null &&
                                        destination.geonameId!
                                            .trim()
                                            .isNotEmpty)
                                      destination.geonameId!.trim():
                                          destination,
                                };

                                return surfaceAsync.when(
                                  skipLoadingOnReload: true,
                                  skipLoadingOnRefresh: true,
                                  data: (surface) {
                                    final visibleNodes = _orderedNodes(
                                      surface.visibleNodes,
                                      destinationsById: destinationsById,
                                      destinationsByGeonameId:
                                          destinationsByGeonameId,
                                    );
                                    final normalizedQuery =
                                        SearchNormalizer.normalize(
                                          _searchQuery,
                                        );
                                    final searching =
                                        normalizedQuery.isNotEmpty;
                                    final matchingNodes = searching
                                        ? visibleNodes
                                              .where(
                                                (node) => _matchesSearch(
                                                  node.label,
                                                  normalizedQuery,
                                                ),
                                              )
                                              .toList(growable: false)
                                        : visibleNodes;
                                    final countryPois = poisAsync.when(
                                      skipLoadingOnReload: true,
                                      skipLoadingOnRefresh: true,
                                      data: (pois) => pois,
                                      loading: () => const <Poi>[],
                                      error: (_, _) => const <Poi>[],
                                    );
                                    final matchingPois = searching
                                        ? countryPois
                                              .where(
                                                (poi) => _matchesSearch(
                                                  poi.name,
                                                  normalizedQuery,
                                                ),
                                              )
                                              .toList(growable: false)
                                        : const <Poi>[];
                                    if (searching) {
                                      return _CountrySearchResults(
                                        query: _searchQuery.trim(),
                                        destinations: matchingNodes,
                                        pois: matchingPois,
                                        destinationsById: destinationsById,
                                        destinationsByGeonameId:
                                            destinationsByGeonameId,
                                        manualVisitIds: manualVisitIds,
                                        manualVisitReady:
                                            manualVisitIdsAsync.hasValue,
                                        busyNodeIds: _busyNodeIds,
                                        onDestinationTap: _openNode,
                                        onDestinationStatusTap:
                                            _toggleNodeStatus,
                                        onPoiTap: _openPoi,
                                      );
                                    }

                                    if (visibleNodes.isEmpty) {
                                      return CountryStateCard(
                                        icon: Icons.travel_explore_rounded,
                                        title: l10n
                                            .countryNoDestinationsLoadedTitle,
                                        subtitle: l10n
                                            .countryNoDestinationsLoadedSubtitle,
                                        actionLabel: l10n.commonRetry,
                                        onAction: _refreshSurface,
                                      );
                                    }

                                    return RefreshIndicator(
                                      onRefresh: _refreshSurface,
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
                                        itemCount: visibleNodes.length + 1,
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
                                                      title:
                                                          selectedSurfaceType ==
                                                              CountrySurfaceType
                                                                  .regions
                                                          ? '${visibleNodes.length} ${l10n.countrySurfaceRegions}'
                                                          : l10n.homeStatDestinationsSubtitle(
                                                              visibleNodes
                                                                  .length,
                                                            ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          }

                                          final node = visibleNodes[index - 1];
                                          final busy = _busyNodeIds.contains(
                                            node.id,
                                          );
                                          final destination =
                                              _projectedDestinationForNode(
                                                node,
                                                destinationsById:
                                                    destinationsById,
                                                destinationsByGeonameId:
                                                    destinationsByGeonameId,
                                              );
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: AppSpacing.sm,
                                            ),
                                            child: StaggeredRevealItem(
                                              index: index - 1,
                                              maxAnimatedItems: 6,
                                              child: _SurfaceDestinationCard(
                                                node: node,
                                                destination: destination,
                                                manualVisitActive:
                                                    destination != null &&
                                                    manualVisitIds.contains(
                                                      destination.id,
                                                    ),
                                                manualVisitReady:
                                                    manualVisitIdsAsync
                                                        .hasValue,
                                                busy: busy,
                                                onTap: () => _openNode(node),
                                                onStatusTap: () =>
                                                    _toggleNodeStatus(node),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  },
                                  loading: () => CountryStateCard(
                                    icon: Icons.travel_explore_rounded,
                                    title: l10n.commonLoading,
                                    subtitle:
                                        l10n.countryDestinationsLoadingSubtitle,
                                    loading: true,
                                  ),
                                  error: (_, _) => CountryStateCard(
                                    icon: Icons.error_outline_rounded,
                                    title: l10n.commonSomethingWentWrong,
                                    subtitle: l10n.commonTryAgainLater,
                                    actionLabel: l10n.commonRetry,
                                    onAction: _refreshSurface,
                                  ),
                                );
                              },
                              loading: () => CountryStateCard(
                                icon: Icons.travel_explore_rounded,
                                title: l10n.commonLoading,
                                subtitle:
                                    l10n.countryDestinationsLoadingSubtitle,
                                loading: true,
                              ),
                              error: (_, _) => CountryStateCard(
                                icon: Icons.error_outline_rounded,
                                title: l10n.commonSomethingWentWrong,
                                subtitle: l10n.commonTryAgainLater,
                                actionLabel: l10n.commonRetry,
                                onAction: _refreshSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => CountryStateCard(
                icon: Icons.public_rounded,
                title: l10n.commonLoading,
                subtitle: l10n.countryDestinationsLoadingSubtitle,
                loading: true,
              ),
              error: (_, _) => CountryStateCard(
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

  void _openCountryMap() {
    if (widget.openedFromMap) {
      context.pop();
      return;
    }
    unawaited(MapEnginePrewarmer.request(reason: 'country_list_map_selected'));
    context.push('/country/${widget.countryId}/map?from=list');
  }

  Future<void> _openCountryInfo() async {
    final explore = await context.push<bool>(
      '/country/${widget.countryId}/info',
    );
    if (explore == true && mounted) _openCountryMap();
  }

  Future<TravelDestination> _resolveDestination(SurfaceNode node) async {
    final repository = await ref.read(geoEntityRepositoryProvider.future);
    final destination = await repository.destination(node.id);
    if (destination == null) {
      throw StateError('Unknown destination stable id: ${node.id}');
    }
    return destination;
  }

  Future<void> _openNode(SurfaceNode node) async {
    if (!node.isNavigable || _busyNodeIds.contains(node.id)) return;
    setState(() => _busyNodeIds.add(node.id));
    try {
      final destination = await _resolveDestination(node);
      if (!mounted) return;
      context.push(
        '/country/${widget.countryId}/destination/${Uri.encodeComponent(destination.id)}',
      );
    } catch (_) {
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonTryAgainLater,
      );
    } finally {
      if (mounted) {
        setState(() => _busyNodeIds.remove(node.id));
      }
    }
  }

  Future<void> _toggleNodeStatus(SurfaceNode node) async {
    if (!node.isNavigable || _busyNodeIds.contains(node.id)) return;
    setState(() => _busyNodeIds.add(node.id));
    try {
      final destination = await _resolveDestination(node);
      final propagation = ref.read(statusPropagationProvider);
      final hasManualVisit = await propagation.hasManualPlaceVisit(
        destination.id,
      );
      final result = await propagation.setManualPlaceVisited(
        placeId: destination.id,
        visited: !hasManualVisit,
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
    } catch (_) {
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonTryAgainLater,
      );
    } finally {
      if (mounted) {
        setState(() => _busyNodeIds.remove(node.id));
      }
    }
  }

  Future<void> _setCountryStatus(Country country, String status) async {
    if (_countryStatusBusy) return;
    setState(() => _countryStatusBusy = true);
    final l10n = context.l10n;
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final geoCountry = await repository.immutableCountry(country.id);
      if (geoCountry == null) return;
      final propagation = ref.read(statusPropagationProvider);
      final result = await propagation.onCountryStatusChanged(
        countryStableId: geoCountry.stableId,
        countryIso2: geoCountry.iso2,
        newStatus: country.status == status ? 'default' : status,
      );
      if (!mounted) return;
      final message = result.localizedMessage(l10n);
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
      if (mounted) setState(() => _countryStatusBusy = false);
    }
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    return switch (status) {
      'visited' => l10n.statsVisited,
      'planned' => l10n.statsPlanned,
      'wishlist' => l10n.statsWishlist,
      _ => l10n.countryNotVisitedState,
    };
  }

  List<SurfaceNode> _orderedNodes(
    List<SurfaceNode> nodes, {
    required Map<String, TravelDestination> destinationsById,
    required Map<String, TravelDestination> destinationsByGeonameId,
  }) {
    final indexed = nodes.indexed.toList();
    indexed.sort((left, right) {
      final leftDestination = _projectedDestinationForNode(
        left.$2,
        destinationsById: destinationsById,
        destinationsByGeonameId: destinationsByGeonameId,
      );
      final rightDestination = _projectedDestinationForNode(
        right.$2,
        destinationsById: destinationsById,
        destinationsByGeonameId: destinationsByGeonameId,
      );
      final rankComparison = _statusRank(
        leftDestination?.status ?? 'default',
      ).compareTo(_statusRank(rightDestination?.status ?? 'default'));
      return rankComparison == 0 ? left.$1.compareTo(right.$1) : rankComparison;
    });
    return indexed.map((entry) => entry.$2).toList(growable: false);
  }

  int _statusRank(String status) => switch (status) {
    'visited' => 0,
    'wishlist' => 1,
    'planned' => 2,
    _ => 3,
  };

  bool _matchesSearch(String value, String normalizedQuery) {
    return SearchNormalizer.normalize(value).contains(normalizedQuery);
  }

  void _openPoi(Poi poi) {
    context.push('/poi/${Uri.encodeComponent(poi.id)}');
  }
}

class _CountrySearchResults extends StatelessWidget {
  final String query;
  final List<SurfaceNode> destinations;
  final List<Poi> pois;
  final Map<String, TravelDestination> destinationsById;
  final Map<String, TravelDestination> destinationsByGeonameId;
  final Set<String> manualVisitIds;
  final bool manualVisitReady;
  final Set<String> busyNodeIds;
  final ValueChanged<SurfaceNode> onDestinationTap;
  final ValueChanged<SurfaceNode> onDestinationStatusTap;
  final ValueChanged<Poi> onPoiTap;

  const _CountrySearchResults({
    required this.query,
    required this.destinations,
    required this.pois,
    required this.destinationsById,
    required this.destinationsByGeonameId,
    required this.manualVisitIds,
    required this.manualVisitReady,
    required this.busyNodeIds,
    required this.onDestinationTap,
    required this.onDestinationStatusTap,
    required this.onPoiTap,
  });

  TravelDestination? _destinationForNode(SurfaceNode node) =>
      node.kind == SurfaceNodeKind.admin1Region
      ? destinationsById[node.id]
      : destinationsByGeonameId[node.geonameId?.toString() ?? ''] ??
            destinationsById[node.id];

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final hasResults = destinations.isNotEmpty || pois.isNotEmpty;
    if (!hasResults) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            context.l10n.searchNoResultsFor(query),
            textAlign: TextAlign.center,
            style: AppTypography.body(colors.textSecondary),
          ),
        ),
      );
    }

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        if (destinations.isNotEmpty) ...[
          EditorialSectionHeader(
            title:
                '${destinations.length} ${context.l10n.searchDestinationsLabel}',
          ),
          const SizedBox(height: AppSpacing.md),
          for (final node in destinations) ...[
            _SurfaceDestinationCard(
              node: node,
              destination: _destinationForNode(node),
              manualVisitActive: manualVisitIds.contains(
                _destinationForNode(node)?.id ?? '',
              ),
              manualVisitReady: manualVisitReady,
              busy: busyNodeIds.contains(node.id),
              onTap: () => onDestinationTap(node),
              onStatusTap: () => onDestinationStatusTap(node),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
        if (pois.isNotEmpty) ...[
          EditorialSectionHeader(
            title: '${pois.length} ${context.l10n.searchPoisLabel}',
          ),
          const SizedBox(height: AppSpacing.md),
          for (final poi in pois) ...[
            CountrySurfaceCard(
              icon: Icons.place_rounded,
              title: poi.name,
              subtitle:
                  destinationsById[poi.travelPlaceId]?.name ??
                  context.l10n.searchDestinationsLabel,
              statusColor: colors.planned,
              showStatusAction: false,
              onTap: () => onPoiTap(poi),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }
}

class _SurfaceDestinationCard extends StatelessWidget {
  final SurfaceNode node;
  final TravelDestination? destination;
  final bool manualVisitActive;
  final bool manualVisitReady;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onStatusTap;

  const _SurfaceDestinationCard({
    required this.node,
    required this.destination,
    required this.manualVisitActive,
    required this.manualVisitReady,
    required this.busy,
    required this.onTap,
    required this.onStatusTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStatus = destination?.status ?? 'default';
    final hasStatus = effectiveStatus != 'default';
    final isVisited = effectiveStatus == 'visited' || manualVisitActive;
    final statusActionLabel = isVisited
        ? context.l10n.countryMapUnmarked
        : context.l10n.globeMarkVisited;
    final colors = AppColorTokens.of(context);
    final statusColor = switch (effectiveStatus) {
      'visited' => colors.visited,
      'planned' => colors.planned,
      'wishlist' => colors.wishlist,
      _ => colors.textMuted,
    };
    final subtitle = switch (effectiveStatus) {
      'visited' => context.l10n.statsVisited,
      'planned' => context.l10n.statsPlanned,
      'wishlist' => context.l10n.statsWishlist,
      _ => node.admin1Name ?? context.l10n.countryNotVisitedState,
    };
    final showStatus = effectiveStatus != 'default';

    return CountrySurfaceCard(
      icon: Icons.travel_explore_rounded,
      title: node.label,
      subtitle: showStatus ? subtitle : null,
      statusColor: statusColor,
      selected: hasStatus,
      // A destination can be visited through its own relationship or through
      // its
      // descendants. Both must render as an actual checked state.
      statusActionSelected: isVisited,
      statusActionLabel: statusActionLabel,
      statusActionColor: isVisited ? colors.visited : colors.iconMuted,
      busy: busy,
      onTap: onTap,
      onStatusTap: manualVisitReady ? onStatusTap : null,
    );
  }
}
