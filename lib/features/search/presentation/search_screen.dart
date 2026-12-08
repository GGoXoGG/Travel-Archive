import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/search_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/utils/city_map_navigation.dart';
import '../../../app/theme.dart';
import '../../../core/database/app_database.dart';
import '../../../core/poi/poi_category_presentation.dart';
import '../../../core/services/canonical_search_merger.dart';
import '../../../core/services/memory_creation_service.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../memory/presentation/create_flow_ui.dart';
import '../../memory/presentation/add_memory_screen.dart';
import '../domain/search_suggestion_engine.dart';

/// Safely cast a dynamic list from the provider map to a typed list.
/// Returns empty list if null or not a List.
List<T> _castList<T>(dynamic value) {
  if (value == null) return <T>[];
  if (value is List<T>) return value;
  if (value is List) return value.cast<T>();
  return <T>[];
}

class SearchScreen extends ConsumerStatefulWidget {
  final bool selectPoi;
  final bool createMemory;

  const SearchScreen({
    super.key,
    this.selectPoi = false,
    this.createMemory = false,
  });
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  static const _kSectionPreviewLimit = 5;
  final int _suggestionRotation = SearchSuggestionRotation.next();

  bool _hasQuery = false;
  final Set<String> _openingLocalPlaceIds = <String>{};
  final Set<String> _openingLocalPoiIds = <String>{};
  Map<String, List<dynamic>>? _retainedLocalResults;
  String? _retainedLocalResultsQuery;
  final Set<String> _expandedSections = <String>{};
  Timer? _localSearchDebounce;
  List<String> _recentSearches = const <String>[];

  @override
  void initState() {
    super.initState();
    _recentSearches = ref.read(searchHistoryServiceProvider).load();
  }

  @override
  void dispose() {
    _localSearchDebounce?.cancel();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final resultsAsync = ref.watch(searchResultsProvider);
    final colors = AppColorTokens.of(context);
    final metrics = AppLayoutMetrics.of(context);
    final searchField = AppSearchField(
      controller: _controller,
      focusNode: _focusNode,
      autofocus: true,
      hintText: l10n.searchHint,
      clearTooltip: l10n.searchClear,
      onClear: _hasQuery ? _clearSearch : null,
      onChanged: _onSearchChanged,
      onSubmitted: _submitSearch,
    );
    final topContent = Padding(
      key: const ValueKey<String>('search-compact-header'),
      padding: EdgeInsets.fromLTRB(
        metrics.pageHorizontalUtility,
        metrics.childHeaderTop,
        metrics.pageHorizontalUtility,
        AppSpacing.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const AppRouteLeadingButton(),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: searchField),
        ],
      ),
    );
    final results = MotionFadeSwitcher(
      child: _hasQuery ? _buildResults(resultsAsync) : _buildEmptyState(),
    );

    return Scaffold(
      backgroundColor: colors.appBackground,
      resizeToAvoidBottomInset: true,
      body: AppContentFrame(
        role: AppContentRole.explorer,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final largeText =
                  MediaQuery.textScalerOf(context).scale(1) >= 1.6;
              return Column(
                children: [
                  if (largeText)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight * 0.58,
                      ),
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: topContent,
                      ),
                    )
                  else
                    topContent,
                  Expanded(child: results),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _clearSearch() {
    _controller.clear();
    ref.read(searchQueryProvider.notifier).update('');
    setState(() {
      _hasQuery = false;
      _retainedLocalResults = null;
      _retainedLocalResultsQuery = null;
    });
  }

  void _onSearchChanged(String value) {
    _localSearchDebounce?.cancel();
    setState(() {
      _hasQuery = value.isNotEmpty;
      _expandedSections.clear();
    });
    // Debounce the actual search provider update to avoid flooding the
    // database while the user is still typing.
    _localSearchDebounce = Timer(const Duration(milliseconds: 160), () {
      if (!mounted) return;
      ref.read(searchQueryProvider.notifier).update(value);
    });
  }

  void _submitSearch(String value) {
    final query = value.trim();
    if (query.length < 2) return;
    _rememberQuery(query);
    _focusNode.unfocus();
  }

  void _rememberQuery(String query) {
    final normalized = query.trim();
    if (normalized.length < 2) return;
    final history = ref.read(searchHistoryServiceProvider);
    unawaited(
      history.remember(normalized).then((updated) {
        if (mounted) setState(() => _recentSearches = updated);
      }),
    );
  }

  void _removeRecentQuery(String query) {
    final history = ref.read(searchHistoryServiceProvider);
    unawaited(
      history.remove(query).then((updated) {
        if (mounted) setState(() => _recentSearches = updated);
      }),
    );
  }

  Widget _buildEmptyState() {
    final l10n = context.l10n;
    final quickSuggestions = ref.watch(
      searchQuickSuggestionsProvider((
        rotation: _suggestionRotation,
        locale: Localizations.localeOf(context),
      )),
    );

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (_recentSearches.isNotEmpty) ...[
          _SectionHeader(
            icon: Icons.history_rounded,
            title: l10n.searchRecentSearches,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final query in List<String>.of(_recentSearches))
            _RecentSearchTile(
              query: query,
              removeLabel: l10n.searchRemoveRecent,
              onTap: () => _quickSearch(query),
              onRemove: () => _removeRecentQuery(query),
            ),
          const SizedBox(height: AppSpacing.md),
        ],
        _SectionHeader(icon: Icons.explore, title: l10n.searchQuickSearch),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final suggestion in quickSuggestions)
              _QuickChip(
                label: suggestion.query,
                onTap: () => _quickSearch(suggestion.query),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildResults(AsyncValue<Map<String, List<dynamic>>> resultsAsync) {
    final currentResults = resultsAsync.asData?.value;
    final currentQuery = ref.read(searchQueryProvider).trim();

    if (currentResults != null) {
      _retainedLocalResults = currentResults;
      _retainedLocalResultsQuery = currentQuery;
    }

    final visibleResults = currentResults ?? _retainedLocalResults;
    final reduceMotion = AppMotion.reduceMotionOf(context);
    final isRefreshing = resultsAsync.isLoading;
    final contentKey = visibleResults == null
        ? ValueKey<String>(
            resultsAsync.hasError
                ? 'search-results-error-$currentQuery'
                : 'search-results-loading',
          )
        : ValueKey<String>(
            'search-results-${_retainedLocalResultsQuery ?? currentQuery}',
          );

    return Column(
      children: [
        SizedBox(
          height: 2,
          child: isRefreshing
              ? const LinearProgressIndicator(minHeight: 2)
              : null,
        ),
        if (visibleResults != null && resultsAsync.hasError)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Material(
              color: AppColorTokens.of(context).error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 18,
                      color: AppColorTokens.of(context).error,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        context.l10n.commonSomethingWentWrong,
                        style: AppTypography.bodySmall(
                          AppColorTokens.of(context).textSecondary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(searchResultsProvider),
                      child: Text(context.l10n.commonRetry),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: reduceMotion ? Duration.zero : AppMotion.contentSwap,
            reverseDuration: reduceMotion ? Duration.zero : AppMotion.fast,
            switchInCurve: AppMotion.standardEnterCurve,
            switchOutCurve: AppMotion.standardExitCurve,
            transitionBuilder: (child, animation) {
              if (reduceMotion) return child;
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.008),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: contentKey,
              child: visibleResults != null
                  ? _buildResultsState(AsyncData(visibleResults))
                  : _buildResultsState(resultsAsync),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsState(
    AsyncValue<Map<String, List<dynamic>>> resultsAsync,
  ) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return resultsAsync.when(
      data: (results) {
        final countries = _castList<Country>(results['countries']);
        final places = _castList<UnifiedSearchResult>(results['merged_places']);
        final pois = _castList<UnifiedSearchResult>(results['merged_pois']);
        final memories = _castList<MemoryEntry>(results['memories']);
        final trips = _castList<Trip>(results['trips']);
        final total =
            countries.length +
            places.length +
            pois.length +
            memories.length +
            trips.length;
        if (total == 0) return _buildEmptyResults();

        Iterable<T> shown<T>(String key, List<T> values) =>
            _expandedSections.contains(key)
            ? values
            : values.take(_kSectionPreviewLimit);

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            if (countries.isNotEmpty) ...[
              _SectionHeader(
                icon: Icons.public,
                title: l10n.searchCountries(countries.length),
                showAll:
                    countries.length > _kSectionPreviewLimit &&
                    !_expandedSections.contains('countries'),
                onShowAll: () =>
                    setState(() => _expandedSections.add('countries')),
              ),
              const SizedBox(height: AppSpacing.xs),
              ...shown('countries', countries).map(
                (country) => _SearchResultTile(
                  icon: Icons.flag_rounded,
                  iconColor: AppTheme.statusColor(country.status, colors),
                  title: country.name,
                  subtitle: null,
                  onTap: () => context.push('/country/${country.id}/map'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (memories.isNotEmpty) ...[
              _SectionHeader(
                icon: Icons.auto_stories_rounded,
                title: l10n.searchMemoriesLabel,
                showAll:
                    memories.length > _kSectionPreviewLimit &&
                    !_expandedSections.contains('memories'),
                onShowAll: () =>
                    setState(() => _expandedSections.add('memories')),
              ),
              const SizedBox(height: AppSpacing.xs),
              ...shown('memories', memories).map((memory) {
                final title = memory.title?.trim().isNotEmpty == true
                    ? memory.title!.trim()
                    : l10n.quickAddDefaultTitle;
                return _SearchResultTile(
                  icon: Icons.auto_stories_rounded,
                  iconColor: colors.accentWarm,
                  title: title,
                  subtitle: MaterialLocalizations.of(context).formatMediumDate(
                    DateTime.fromMillisecondsSinceEpoch(memory.entryDateTime),
                  ),
                  onTap: () {
                    _rememberQuery(_controller.text);
                    context.push(
                      '/memory/${Uri.encodeComponent(memory.id)}?origin=search',
                    );
                  },
                );
              }),
              const SizedBox(height: AppSpacing.md),
            ],
            if (trips.isNotEmpty) ...[
              _SectionHeader(
                icon: Icons.luggage_rounded,
                title: l10n.tripsLabel,
                showAll:
                    trips.length > _kSectionPreviewLimit &&
                    !_expandedSections.contains('trips'),
                onShowAll: () => setState(() => _expandedSections.add('trips')),
              ),
              const SizedBox(height: AppSpacing.xs),
              ...shown('trips', trips).map(
                (trip) => _SearchResultTile(
                  icon: Icons.luggage_rounded,
                  iconColor: colors.planned,
                  title: trip.title,
                  subtitle: l10n.tripLabel,
                  onTap: () {
                    _rememberQuery(_controller.text);
                    context.push('/trip/${Uri.encodeComponent(trip.id)}');
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (places.isNotEmpty) ...[
              _SectionHeader(
                icon: Icons.travel_explore_rounded,
                title: l10n.searchDestinations(places.length),
                showAll:
                    places.length > _kSectionPreviewLimit &&
                    !_expandedSections.contains('places'),
                onShowAll: () =>
                    setState(() => _expandedSections.add('places')),
              ),
              const SizedBox(height: AppSpacing.xs),
              ...shown('places', places).map((unified) {
                final place = unified.evidence.first.item as TravelDestination;
                return _SearchResultTile(
                  icon: Icons.travel_explore_rounded,
                  iconColor: AppTheme.statusColor(place.status, colors),
                  title: unified.displayName,
                  subtitle: unified.subtitle,
                  opening: _openingLocalPlaceIds.contains(place.id),
                  onTap: () => _openLocalPlace(place),
                );
              }),
              const SizedBox(height: AppSpacing.md),
            ],
            if (pois.isNotEmpty) ...[
              _SectionHeader(
                icon: Icons.place,
                title: l10n.searchPois(pois.length),
                showAll:
                    pois.length > _kSectionPreviewLimit &&
                    !_expandedSections.contains('pois'),
                onShowAll: () => setState(() => _expandedSections.add('pois')),
              ),
              const SizedBox(height: AppSpacing.xs),
              ...shown('pois', pois).map((unified) {
                final poi = unified.evidence.first.item as Poi;
                return _SearchResultTile(
                  icon: _poiIcon(poi.type),
                  iconColor: _poiColor(poi.type),
                  title: unified.displayName,
                  subtitle: unified.subtitle,
                  opening: _openingLocalPoiIds.contains(poi.id),
                  onTap: () => _openLocalPoi(poi),
                );
              }),
            ],
          ],
        );
      },
      loading: () => AppStateView(
        kind: AppStateKind.loading,
        title: l10n.commonLoading,
        message: l10n.searchDiscoveryTip,
      ),
      error: (_, _) => AppStateView(
        kind: AppStateKind.error,
        title: l10n.commonSomethingWentWrong,
        message: l10n.commonTryAgainLater,
        primaryActionLabel: l10n.commonRetry,
        onPrimaryAction: () => ref.invalidate(searchResultsProvider),
      ),
    );
  }

  Widget _buildEmptyResults() {
    return CreateFlowStateCard(
      icon: Icons.search_off_rounded,
      title: context.l10n.searchNoResultsFor(_controller.text),
      fillHeight: true,
    );
  }

  // Debounced local VNext search

  Future<void> _openLocalPlace(TravelDestination place) async {
    if (_openingLocalPlaceIds.contains(place.id)) return;

    setState(() => _openingLocalPlaceIds.add(place.id));
    try {
      if (!mounted) return;
      ref.read(searchQueryProvider.notifier).update(_controller.text);
      if (widget.createMemory) {
        final geoContext = MemoryGeoContext(
          destinationStableId: place.id,
          countryIso2: place.countryId,
          snapshotName: place.name,
          snapshotLat: place.lat,
          snapshotLon: place.lon,
          snapshotCategoryKey: 'destination',
        );
        await context.push(
          '/destination/${Uri.encodeComponent(place.id)}/memory/new',
          extra: AddMemoryScreenArgs(
            prefillPlaceName: place.name,
            geoContext: geoContext,
          ),
        );
        return;
      }
      CityMapNavigation.open(
        context,
        countryId: place.countryId,
        destinationId: place.id,
      );
    } finally {
      if (mounted) {
        setState(() => _openingLocalPlaceIds.remove(place.id));
      }
    }
  }

  Future<void> _openLocalPoi(Poi poi) async {
    if (_openingLocalPoiIds.contains(poi.id)) return;

    setState(() => _openingLocalPoiIds.add(poi.id));
    try {
      if (!mounted) return;
      ref.read(searchQueryProvider.notifier).update(_controller.text);
      if (widget.selectPoi) {
        if (widget.createMemory) {
          await context.push('/poi/${Uri.encodeComponent(poi.id)}/memory/new');
          return;
        }
        context.pop(poi);
        return;
      }
      await context.push('/poi/${Uri.encodeComponent(poi.id)}');
    } finally {
      if (mounted) {
        setState(() => _openingLocalPoiIds.remove(poi.id));
      }
    }
  }

  void _quickSearch(String query) {
    _controller.text = query;
    _rememberQuery(query);
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    ref.read(searchQueryProvider.notifier).update(query);
    setState(() {
      _hasQuery = true;
    });
  }

  IconData _poiIcon(String type) {
    switch (type) {
      case 'monument':
        return Icons.account_balance;
      case 'museum':
        return Icons.museum;
      case 'religious':
        return Icons.mosque;
      case 'park':
        return Icons.park;
      default:
        return Icons.place;
    }
  }

  Color _poiColor(String type) {
    return poiCategoryColor(context, type);
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool showAll;
  final VoidCallback? onShowAll;
  const _SectionHeader({
    required this.icon,
    required this.title,
    this.showAll = false,
    this.onShowAll,
  });
  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: colors.accentWarm),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body(
              colors.textSecondary,
            ).copyWith(fontWeight: FontWeight.w700, fontSize: 18),
          ),
        ),
        if (showAll && onShowAll != null)
          GestureDetector(
            onTap: onShowAll,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.commonViewAll,
                  style: AppTypography.caption(
                    colors.accentWarm,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 12,
                  color: colors.accentWarm,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final bool opening;
  final VoidCallback onTap;
  const _SearchResultTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.opening = false,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: EditorialCard(
        onTap: opening ? null : onTap,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            CreateFlowIconBadge(icon: icon, color: iconColor),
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
                  if (subtitle?.trim().isNotEmpty == true) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(colors.textMuted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (opening)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.accentWarm,
                ),
              )
            else ...[
              Icon(
                Icons.arrow_forward_rounded,
                color: colors.iconMuted,
                size: 18,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _QuickChip({required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return CreateFlowPill(
      label: label,
      icon: Icons.search_rounded,
      onTap: onTap,
    );
  }
}

class _RecentSearchTile extends StatelessWidget {
  final String query;
  final String removeLabel;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _RecentSearchTile({
    required this.query,
    required this.removeLabel,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: EditorialCard(
        onTap: onTap,
        elevated: false,
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.md,
          top: AppSpacing.xxs,
          bottom: AppSpacing.xxs,
          end: AppSpacing.xxs,
        ),
        child: Row(
          children: [
            Icon(Icons.history_rounded, color: colors.iconMuted, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                query,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body(colors.textPrimary),
              ),
            ),
            _RecentSearchRemoveButton(
              tooltip: removeLabel,
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentSearchRemoveButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback onPressed;

  const _RecentSearchRemoveButton({
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: SizedBox.square(
          dimension: 48,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Center(
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.surfaceSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    color: colors.textSecondary,
                    size: 18,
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
