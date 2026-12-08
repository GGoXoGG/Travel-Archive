import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/country_surface_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/poi/poi_category_presentation.dart';
import '../../../core/services/memory_creation_service.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../features/country/application/country_surface_models.dart';
import '../../../l10n/app_localizations.dart';

/// Quick memory bottom sheet — can be opened from any map screen.
/// Shows POI list for selection, or allows adding memory without POI.
class QuickMemorySheet extends ConsumerStatefulWidget {
  final String? countryId;
  final String? placeId;
  final ScrollController? scrollController;
  final bool selectionMode;
  final bool routeMode;
  final void Function(Poi? poi, MemoryGeoContext? context)? onPlaceSelected;

  const QuickMemorySheet({
    super.key,
    this.countryId,
    this.placeId,
    this.scrollController,
    this.selectionMode = false,
    this.routeMode = false,
    this.onPlaceSelected,
  });

  static Future<MemoryPoiPickerResult?> showPoiPicker(
    BuildContext context, {
    String? countryId,
    String? placeId,
  }) {
    return showAppModalBottomSheet<MemoryPoiPickerResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: .72,
        minChildSize: .45,
        maxChildSize: .92,
        expand: false,
        builder: (_, scrollController) {
          final colors = AppColorTokens.of(ctx);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.xl),
              ),
              border: Border(top: BorderSide(color: colors.outlineSoft)),
              boxShadow: AppShadows.raisedPanel,
            ),
            child: SafeArea(
              top: false,
              child: QuickMemorySheet(
                countryId: countryId,
                placeId: placeId,
                scrollController: scrollController,
                selectionMode: true,
              ),
            ),
          );
        },
      ),
    );
  }

  /// Show the quick memory sheet as a modal bottom sheet
  static Future<void> show(
    BuildContext context, {
    String? countryId,
    String? placeId,
  }) {
    return showAppModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // The visible surface is the fractional draggable child; drawing the
      // route handle would leave a second handle in transparent space.
      showDragHandle: false,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollController) {
          final colors = AppColorTokens.of(ctx);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.xl),
              ),
              border: Border(top: BorderSide(color: colors.outlineSoft)),
              boxShadow: AppShadows.raisedPanel,
            ),
            child: SafeArea(
              top: false,
              child: QuickMemorySheet(
                countryId: countryId,
                placeId: placeId,
                scrollController: scrollController,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  ConsumerState<QuickMemorySheet> createState() => _QuickMemorySheetState();
}

class _QuickMemorySheetState extends ConsumerState<QuickMemorySheet> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _activeCountryId;
  String? _activeCountryName;
  String? _activePlaceId;
  String? _activePlaceName;
  bool _openingQuickFlow = false;

  @override
  void initState() {
    super.initState();
    _activeCountryId = widget.countryId;
    _activePlaceId = widget.placeId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String? get _effectiveCountryId => _activeCountryId;
  String? get _effectivePlaceId => _activePlaceId;

  void _resetSearchAndScroll() {
    _searchController.clear();
    _searchQuery = '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = widget.scrollController;
      if (mounted && controller?.hasClients == true) controller!.jumpTo(0);
    });
  }

  Future<void> _openQuickAdd({
    required String poiId,
    String? poiName,
    String? placeName,
    Poi? selectedPoi,
  }) async {
    if (!mounted) return;
    if (widget.onPlaceSelected != null && selectedPoi != null) {
      widget.onPlaceSelected!(selectedPoi, null);
      return;
    }
    if (widget.selectionMode && selectedPoi != null) {
      Navigator.of(context).pop(MemoryPoiPickerResult.poi(selectedPoi));
      return;
    }
    final router = GoRouter.of(context);
    if (!widget.routeMode) {
      Navigator.of(context).pop();
      await settleAppModalBottomSheetExit();
    }
    await router.push(
      '/poi/${Uri.encodeComponent(poiId)}/memory/quick',
      extra: {'poiName': poiName, 'placeName': placeName},
    );
  }

  Future<void> _openDestinationQuickAdd(String placeId) async {
    final repository = await ref.read(geoEntityRepositoryProvider.future);
    final place = await repository.destination(placeId);
    if (place == null) {
      throw StateError('Unknown destination stable id: $placeId');
    }
    final geoContext = MemoryGeoContext(
      destinationStableId: place.id,
      countryIso2: place.countryId,
      snapshotName: place.name,
      snapshotLat: place.lat,
      snapshotLon: place.lon,
      snapshotCategoryKey: 'destination',
    );
    if (!mounted) return;
    if (widget.onPlaceSelected != null) {
      widget.onPlaceSelected!(null, geoContext);
      return;
    }
    final router = GoRouter.of(context);
    if (!widget.routeMode) {
      Navigator.of(context).pop();
      await settleAppModalBottomSheetExit();
    }
    await router.push(
      '/destination/${Uri.encodeComponent(place.id)}/memory/quick',
      extra: geoContext,
    );
  }

  Future<void> _openWithoutSpecificPoi() async {
    if (_openingQuickFlow) return;
    final placeId = _effectivePlaceId;
    if (placeId == null) {
      // memory_geo_links intentionally requires a destination identity. A
      // country-only memory must select a destination instead of synthesizing
      // a mutable anchor POI.
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.blocked,
        title: context.l10n.quickMemorySheetSelectLocationFirst,
      );
      return;
    }

    setState(() => _openingQuickFlow = true);
    try {
      await _openDestinationQuickAdd(placeId);
    } catch (_) {
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
    } finally {
      if (mounted) setState(() => _openingQuickFlow = false);
    }
  }

  Future<void> _selectSurfacePlace(SurfaceNode node) async {
    if (_openingQuickFlow || !node.isNavigable) return;
    setState(() {
      _activePlaceId = node.id;
      _activePlaceName = node.label;
      _resetSearchAndScroll();
    });
  }

  void _selectCountry(Country country, String displayName) {
    if (_openingQuickFlow) return;
    setState(() {
      _activeCountryId = country.id;
      _activeCountryName = displayName;
      _activePlaceId = null;
      _activePlaceName = null;
      _resetSearchAndScroll();
    });
  }

  Future<void> _goUpOneGeographyLevel() async {
    final placeId = _effectivePlaceId;
    if (placeId != null) {
      var countryId = _effectiveCountryId;
      if (countryId == null) {
        final place = await ref.read(destinationProvider(placeId).future);
        countryId = place?.countryId;
      }
      if (!mounted) return;
      setState(() {
        _activeCountryId = countryId;
        _activePlaceId = null;
        _activePlaceName = null;
        _resetSearchAndScroll();
      });
      return;
    }
    if (_effectiveCountryId != null) {
      setState(() {
        _activeCountryId = null;
        _activeCountryName = null;
        _resetSearchAndScroll();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final activePlace = _effectivePlaceId == null
        ? null
        : ref
              .watch(destinationProvider(_effectivePlaceId!))
              .maybeWhen(data: (value) => value, orElse: () => null);
    final resolvedCurrentPlaceName = activePlace == null
        ? null
        : ref
              .watch(
                localizedPlaceNameProvider((
                  place: activePlace,
                  languageCode: locale.languageCode,
                )),
              )
              .maybeWhen(
                data: (value) => value,
                orElse: () => activePlace.name,
              );
    final currentPlaceName = _effectivePlaceId == null
        ? _activePlaceName
        : _activePlaceName ?? resolvedCurrentPlaceName;
    final activeCountry = _effectiveCountryId == null
        ? null
        : ref
              .watch(countryProvider(_effectiveCountryId!))
              .maybeWhen(data: (value) => value, orElse: () => null);
    final currentCountryName = _activeCountryName ?? activeCountry?.name;
    final atPlaceLevel = _effectivePlaceId != null;
    final atCountryLevel = !atPlaceLevel && _effectiveCountryId != null;
    final pickerTitle = atPlaceLevel
        ? l10n.memoryPlacePickerPlaceTitle
        : atCountryLevel
        ? l10n.memoryPlacePickerDestinationTitle
        : l10n.memoryPlacePickerCountryTitle;
    final pickerSubtitle = atPlaceLevel
        ? currentPlaceName
        : atCountryLevel
        ? currentCountryName
        : l10n.memoryPlacePickerWorldSubtitle;
    final colors = AppColorTokens.of(context);
    return Column(
      children: [
        if (!widget.routeMode)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: AnimatedContainer(
              duration: AppMotion.medium,
              curve: AppMotion.componentCurve,
              width: _openingQuickFlow ? 52 : 42,
              height: 5,
              decoration: BoxDecoration(
                color: _openingQuickFlow
                    ? colors.accentWarm.withValues(alpha: 0.64)
                    : colors.textMuted.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final search = _QuickMemorySearchField(
                controller: _searchController,
                hintText: atPlaceLevel
                    ? l10n.quickMemorySheetSearchHint
                    : atCountryLevel
                    ? l10n.countryDestinationAndPlaceSearchHint
                    : l10n.globeSearchCountryHint,
                onChanged: (value) => setState(() => _searchQuery = value),
              );
              final title = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pickerTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle(colors.textPrimary),
                  ),
                  if ((pickerSubtitle ?? '').isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      pickerSubtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(colors.textMuted),
                    ),
                  ],
                ],
              );
              final backButton =
                  _effectiveCountryId != null || _effectivePlaceId != null
                  ? EditorialIconButton(
                      icon: Icons.arrow_back_rounded,
                      onPressed: () => unawaited(_goUpOneGeographyLevel()),
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      size: 42,
                    )
                  : null;

              if (constraints.maxWidth < 430 && backButton != null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        backButton,
                        const SizedBox(width: AppSpacing.xs),
                        _QuickMemoryIconBadge(
                          icon: Icons.add_a_photo_rounded,
                          color: colors.accentWarm,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: title),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    search,
                  ],
                );
              }

              return Row(
                children: [
                  if (backButton != null) ...[
                    backButton,
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  _QuickMemoryIconBadge(
                    icon: Icons.add_a_photo_rounded,
                    color: colors.accentWarm,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(flex: 2, child: title),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(flex: 3, child: search),
                ],
              );
            },
          ),
        ),
        if ((!widget.selectionMode || widget.onPlaceSelected != null) &&
            _effectivePlaceId != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: EditorialPrimaryButton(
              label: _openingQuickFlow
                  ? l10n.quickAddSaving
                  : l10n.quickMemorySheetWithoutPoi,
              icon: Icons.edit_note_rounded,
              onPressed: _openingQuickFlow ? null : _openWithoutSpecificPoi,
              isLoading: _openingQuickFlow,
              expand: true,
            ),
          ),
        Divider(color: colors.dividerSoft, height: 1),
        Expanded(
          child: MotionFadeSwitcher(
            child: _effectivePlaceId != null
                ? _buildPoiList()
                : _effectiveCountryId != null
                ? _buildPlaceList()
                : _buildCountryList(),
          ),
        ),
      ],
    );
  }

  Widget _buildPoiList() {
    final placeId = _effectivePlaceId;
    if (placeId == null) {
      return const SizedBox.shrink();
    }
    final locale = Localizations.localeOf(context);
    final availabilityArgs = (
      placeId: placeId,
      languageCode: locale.languageCode,
    );
    final poisAsync = ref.watch(poisByDestinationProvider(placeId));
    final availabilityAsync = ref.watch(
      quickMemoryPoiAvailabilityProvider(availabilityArgs),
    );
    final placeAsync = ref.watch(destinationProvider(placeId));
    final localizedContent = ref.read(localizedContentServiceProvider);
    return poisAsync.when(
      data: (pois) {
        if (pois.isEmpty && availabilityAsync.isLoading) {
          return _QuickMemoryStateCard(
            key: const ValueKey('quick-memory-pois-loading'),
            icon: Icons.travel_explore_rounded,
            title: context.l10n.commonLoading,
            subtitle: context.l10n.quickMemorySheetSearchHint,
            loading: true,
          );
        }
        if (pois.isEmpty && availabilityAsync.hasError) {
          return _QuickMemoryStateCard(
            key: const ValueKey('quick-memory-pois-load-error'),
            icon: Icons.cloud_off_rounded,
            title: context.l10n.commonSomethingWentWrong,
            subtitle: context.l10n.quickMemorySheetWithoutPoiHint,
            loading: false,
            actionLabel: context.l10n.commonRetry,
            onAction: () => ref.invalidate(
              quickMemoryPoiAvailabilityProvider(availabilityArgs),
            ),
          );
        }
        final availablePoiCount = availabilityAsync.value ?? 0;
        if (pois.isEmpty && availablePoiCount > 0) {
          return _QuickMemoryStateCard(
            key: const ValueKey('quick-memory-pois-refreshing'),
            icon: Icons.travel_explore_rounded,
            title: context.l10n.commonLoading,
            subtitle: context.l10n.quickMemorySheetSearchHint,
            loading: true,
          );
        }
        final localizedPoiNames = {
          for (final poi in pois)
            poi.id: ref
                .watch(
                  localizedPoiNameProvider((
                    poi: poi,
                    languageCode: locale.languageCode,
                  )),
                )
                .maybeWhen(data: (value) => value, orElse: () => poi.name),
        };
        final place = placeAsync.maybeWhen(
          data: (value) => value,
          orElse: () => null,
        );
        final placeName =
            _activePlaceName ??
            (place == null
                ? null
                : ref
                      .watch(
                        localizedPlaceNameProvider((
                          place: place,
                          languageCode: locale.languageCode,
                        )),
                      )
                      .maybeWhen(
                        data: (value) => value,
                        orElse: () => place.name,
                      ));
        var filtered = pois;
        if (_searchQuery.isNotEmpty) {
          filtered = pois
              .where(
                (p) => localizedContent.matchesQuery(
                  _searchQuery,
                  primary: p.name,
                  alternates: [localizedPoiNames[p.id]],
                ),
              )
              .toList();
        }
        // Keep the same status hierarchy used in destination and country
        // views.
        // The status itself stays implicit here: color and ordering are enough
        // while choosing where to attach a memory.
        final orderedPois = filtered.indexed.toList()
          ..sort((left, right) {
            final statusComparison =
                _destinationStatusRank(
                  left.$2.status.trim().toLowerCase(),
                ).compareTo(
                  _destinationStatusRank(right.$2.status.trim().toLowerCase()),
                );
            return statusComparison == 0
                ? left.$1.compareTo(right.$1)
                : statusComparison;
          });
        if (orderedPois.isEmpty) {
          return _QuickMemoryStateCard(
            key: const ValueKey('quick-memory-empty-pois'),
            icon: Icons.place_outlined,
            title: context.l10n.quickMemorySheetNoPois,
            subtitle: context.l10n.quickMemorySheetWithoutPoiHint,
            loading: false,
          );
        }
        return ListView.builder(
          controller: widget.scrollController,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            MediaQuery.of(context).padding.bottom + AppSpacing.lg,
          ),
          itemCount: orderedPois.length,
          itemBuilder: (_, i) {
            final poi = orderedPois[i].$2;
            final localizedPoiName = localizedPoiNames[poi.id] ?? poi.name;
            final statusColor = _poiStatusColor(context, poi.status);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _QuickMemoryRow(
                icon: _poiIcon(poi.type),
                color: statusColor ?? _poiColor(context, poi.type),
                title: localizedPoiName,
                subtitle: context.l10n.poiTypeLabel(poi.type),
                trailingIcon: Icons.add_circle_outline_rounded,
                enabled: !_openingQuickFlow,
                tintBackground: statusColor != null,
                onTap: () => _openQuickAdd(
                  poiId: poi.id,
                  poiName: localizedPoiName,
                  placeName: placeName,
                  selectedPoi: poi,
                ),
              ),
            );
          },
        );
      },
      loading: () => _QuickMemoryStateCard(
        key: const ValueKey('quick-memory-pois-loading'),
        icon: Icons.hourglass_top_rounded,
        title: context.l10n.quickAddSaving,
        subtitle: context.l10n.quickMemorySheetSearchHint,
        loading: true,
      ),
      error: (e, _) => _QuickMemoryStateCard(
        key: const ValueKey('quick-memory-pois-error'),
        icon: Icons.error_outline_rounded,
        title: context.l10n.commonSomethingWentWrong,
        subtitle: context.l10n.quickMemorySheetSearchHint,
        loading: false,
      ),
    );
  }

  Widget _buildPlaceList() {
    final countryId = _effectiveCountryId;
    if (countryId == null) return const SizedBox.shrink();
    final surfacePolicy = ref
        .watch(countrySurfacePolicyRegistryProvider)
        .policyFor(countryId);
    final surfaceType = surfacePolicy.supportsDestinations
        ? CountrySurfaceType.destinations
        : surfacePolicy.resolveSurfaceType(
            ref.watch(selectedCountrySurfaceTypeProvider(countryId)),
          );
    final surfaceAsync = ref.watch(
      countryVisibleSurfaceProvider((
        countryId: countryId,
        surfaceType: surfaceType,
        selectedAdmin1Code: null,
        languageCode: Localizations.localeOf(context).languageCode,
      )),
    );
    final localizedContent = ref.read(localizedContentServiceProvider);
    final projectedPlaces = ref
        .watch(destinationsByCountryProvider(countryId))
        .maybeWhen(
          data: (value) => value,
          orElse: () => const <TravelDestination>[],
        );
    final statusByPlaceId = <String, String>{
      for (final place in projectedPlaces)
        place.id: place.status.trim().toLowerCase(),
    };
    return surfaceAsync.when(
      data: (surface) {
        var filteredDestinations = surface.visibleNodes
            .where((node) => node.kind == SurfaceNodeKind.destination)
            .toList(growable: false);
        var matchingPois = const <Poi>[];
        if (_searchQuery.isNotEmpty) {
          filteredDestinations = filteredDestinations
              .where(
                (node) => localizedContent.matchesQuery(
                  _searchQuery,
                  primary: node.label,
                  alternates: [node.admin1Name],
                ),
              )
              .toList();
          matchingPois = ref
              .watch(poisByCountryProvider(countryId))
              .maybeWhen(data: (value) => value, orElse: () => const <Poi>[])
              .where(
                (poi) => localizedContent.matchesQuery(
                  _searchQuery,
                  primary: poi.name,
                ),
              )
              .toList(growable: false);
        }
        final indexedDestinations = filteredDestinations.indexed.toList()
          ..sort((left, right) {
            final statusComparison =
                _destinationStatusRank(
                  statusByPlaceId[left.$2.id] ?? 'default',
                ).compareTo(
                  _destinationStatusRank(
                    statusByPlaceId[right.$2.id] ?? 'default',
                  ),
                );
            return statusComparison == 0
                ? left.$1.compareTo(right.$1)
                : statusComparison;
          });
        if (indexedDestinations.isEmpty && matchingPois.isEmpty) {
          return _QuickMemoryStateCard(
            key: const ValueKey('quick-memory-empty-places'),
            icon: Icons.travel_explore_outlined,
            title: context.l10n.quickMemorySheetNoDestinations,
            subtitle: context.l10n.quickMemorySheetSearchHint,
            loading: false,
          );
        }
        final placeNameById = <String, String>{
          for (final place in projectedPlaces) place.id: place.name,
        };
        return ListView(
          controller: widget.scrollController,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            MediaQuery.of(context).padding.bottom + AppSpacing.lg,
          ),
          children: [
            for (final entry in indexedDestinations)
              _QuickMemoryDestinationRow(
                node: entry.$2,
                status: statusByPlaceId[entry.$2.id] ?? 'default',
                enabled: !_openingQuickFlow,
                onTap: () => _selectSurfacePlace(entry.$2),
              ),
            for (final poi in matchingPois)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: _QuickMemoryRow(
                  icon: _poiIcon(poi.type),
                  color: _poiColor(context, poi.type),
                  title: poi.name,
                  subtitle:
                      placeNameById[poi.travelPlaceId] ??
                      context.l10n.poiTypeLabel(poi.type),
                  trailingIcon: Icons.add_circle_outline_rounded,
                  enabled: !_openingQuickFlow,
                  onTap: () => _openQuickAdd(
                    poiId: poi.id,
                    poiName: poi.name,
                    placeName: placeNameById[poi.travelPlaceId],
                    selectedPoi: poi,
                  ),
                ),
              ),
          ],
        );
      },
      loading: () => _QuickMemoryStateCard(
        key: const ValueKey('quick-memory-places-loading'),
        icon: Icons.hourglass_top_rounded,
        title: context.l10n.quickAddSaving,
        subtitle: context.l10n.quickMemorySheetSearchHint,
        loading: true,
      ),
      error: (e, _) => _QuickMemoryStateCard(
        key: const ValueKey('quick-memory-places-error'),
        icon: Icons.error_outline_rounded,
        title: context.l10n.commonSomethingWentWrong,
        subtitle: context.l10n.quickMemorySheetSearchHint,
        loading: false,
      ),
    );
  }

  Widget _buildCountryList() {
    final countriesAsync = ref.watch(allCountriesProvider);
    final localizedContent = ref.read(localizedContentServiceProvider);
    final locale = Localizations.localeOf(context);
    return countriesAsync.when(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      data: (countries) {
        final filtered =
            countries
                .where((country) {
                  if (_searchQuery.isEmpty) return true;
                  return localizedContent.matchesQuery(
                    _searchQuery,
                    primary: country.name,
                  );
                })
                .map(
                  (country) => (
                    country: country,
                    displayName: localizedContent.countryDisplayName(
                      country,
                      locale,
                    ),
                  ),
                )
                .toList(growable: false)
              ..sort((left, right) {
                final statusComparison =
                    _destinationStatusRank(
                      left.country.status.trim().toLowerCase(),
                    ).compareTo(
                      _destinationStatusRank(
                        right.country.status.trim().toLowerCase(),
                      ),
                    );
                return statusComparison != 0
                    ? statusComparison
                    : left.displayName.compareTo(right.displayName);
              });
        if (filtered.isEmpty) {
          return _QuickMemoryStateCard(
            key: const ValueKey('quick-memory-empty-countries'),
            icon: Icons.public_off_rounded,
            title: context.l10n.countryUnknown,
            subtitle: context.l10n.globeSearchCountryHint,
            loading: false,
          );
        }
        return ListView.builder(
          controller: widget.scrollController,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            MediaQuery.of(context).padding.bottom + AppSpacing.lg,
          ),
          itemCount: filtered.length,
          itemBuilder: (_, index) {
            final item = filtered[index];
            final statusColor = _poiStatusColor(context, item.country.status);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _QuickMemoryRow(
                icon: Icons.public_rounded,
                color: statusColor ?? AppColorTokens.of(context).accentWarm,
                title: item.displayName,
                subtitle: null,
                trailingIcon: Icons.chevron_right_rounded,
                enabled: !_openingQuickFlow,
                tintBackground: statusColor != null,
                onTap: () => _selectCountry(item.country, item.displayName),
              ),
            );
          },
        );
      },
      loading: () => _QuickMemoryStateCard(
        key: const ValueKey('quick-memory-countries-loading'),
        icon: Icons.hourglass_top_rounded,
        title: context.l10n.commonLoading,
        subtitle: context.l10n.globeSearchCountryHint,
        loading: true,
      ),
      error: (_, _) => _QuickMemoryStateCard(
        key: const ValueKey('quick-memory-countries-error'),
        icon: Icons.error_outline_rounded,
        title: context.l10n.commonSomethingWentWrong,
        subtitle: context.l10n.commonTryAgainLater,
        loading: false,
      ),
    );
  }

  IconData _poiIcon(String type) {
    switch (type) {
      case 'monument':
        return Icons.account_balance_rounded;
      case 'museum':
        return Icons.museum_rounded;
      case 'religious':
        return Icons.mosque_rounded;
      case 'park':
        return Icons.park_rounded;
      default:
        return Icons.place_rounded;
    }
  }

  Color _poiColor(BuildContext context, String type) {
    return poiCategoryColor(context, type);
  }

  Color? _poiStatusColor(BuildContext context, String status) {
    final colors = AppColorTokens.of(context);
    return switch (status.trim().toLowerCase()) {
      'visited' => colors.visited,
      'wishlist' => colors.wishlist,
      'planned' => colors.planned,
      _ => null,
    };
  }

  int _destinationStatusRank(String status) => switch (status) {
    'visited' => 0,
    'wishlist' => 1,
    'planned' => 2,
    _ => 3,
  };
}

class MemoryPoiPickerResult {
  final Poi selectedPoi;

  const MemoryPoiPickerResult.poi(Poi poi) : selectedPoi = poi;
}

class _QuickMemorySearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  const _QuickMemorySearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final radius = BorderRadius.circular(AppRadius.pill);
    // Material owns both the rounded paint and the child clip. This avoids
    // the white, square TextField canvas appearing in the four corners.
    return Material(
      color: colors.surfaceRaised,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: colors.outlineSoft),
        ),
        child: SizedBox(
          height: 46,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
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
              hintText: hintText,
              hintMaxLines: 1,
              hintStyle: AppTypography.caption(colors.textMuted),
              prefixIcon: Icon(Icons.search_rounded, color: colors.iconMuted),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 38,
                minHeight: 46,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickMemoryIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _QuickMemoryIconBadge({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: SizedBox.square(
        dimension: 42,
        child: Icon(icon, color: color, size: 21),
      ),
    );
  }
}

class _QuickMemoryDestinationRow extends StatelessWidget {
  final SurfaceNode node;
  final String status;
  final bool enabled;
  final VoidCallback onTap;

  const _QuickMemoryDestinationRow({
    required this.node,
    required this.status,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final normalizedStatus = status.trim().toLowerCase();
    final color = switch (normalizedStatus) {
      'visited' => colors.visited,
      'wishlist' => colors.wishlist,
      'planned' => colors.planned,
      _ => colors.textMuted,
    };
    final label = switch (normalizedStatus) {
      'visited' => context.l10n.statsVisited,
      'wishlist' => context.l10n.statsWishlist,
      'planned' => context.l10n.statsPlanned,
      _ => context.l10n.countryNotVisitedState,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: _QuickMemoryRow(
        icon: Icons.travel_explore_rounded,
        color: color,
        title: node.label,
        subtitle: label,
        trailingIcon: Icons.chevron_right_rounded,
        enabled: enabled,
        tintBackground: normalizedStatus != 'default',
        onTap: onTap,
      ),
    );
  }
}

class _QuickMemoryRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final IconData trailingIcon;
  final bool enabled;
  final bool tintBackground;
  final VoidCallback onTap;

  const _QuickMemoryRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.trailingIcon,
    required this.enabled,
    required this.onTap,
    this.tintBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return EditorialCard(
      onTap: enabled ? onTap : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      elevated: false,
      backgroundColor: tintBackground
          ? color.withValues(alpha: 0.10)
          : colors.surfaceRaised,
      child: Row(
        children: [
          _QuickMemoryIconBadge(icon: icon, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle(
                    colors.textPrimary,
                  ).copyWith(fontSize: 15),
                ),
                if ((subtitle ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(colors.textMuted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            trailingIcon,
            color: enabled ? color : colors.iconMuted,
            size: 21,
          ),
        ],
      ),
    );
  }
}

class _QuickMemoryStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool loading;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _QuickMemoryStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.loading,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: EditorialCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          elevated: false,
          backgroundColor: colors.surfaceSoft.withValues(alpha: 0.58),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                SizedBox.square(
                  dimension: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: colors.accentWarm,
                  ),
                )
              else
                _QuickMemoryIconBadge(icon: icon, color: colors.accentWarm),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.cardTitle(colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall(colors.textSecondary),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.md),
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
    );
  }
}
