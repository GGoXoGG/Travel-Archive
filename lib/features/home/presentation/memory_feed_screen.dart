import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../core/services/gallery_service.dart';
import '../../../core/services/memory_feed_service.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/memory_hero.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../gallery/application/gallery_providers.dart';
import '../../memory/presentation/memory_detail_screen.dart';

class MemoryFeedScreen extends ConsumerStatefulWidget {
  final DateTime? startDate;
  final DateTime? endDateExclusive;
  final String? periodLabel;
  final String? categoryKey;

  const MemoryFeedScreen({
    super.key,
    this.startDate,
    this.endDateExclusive,
    this.periodLabel,
    this.categoryKey,
  });

  @override
  ConsumerState<MemoryFeedScreen> createState() => _MemoryFeedScreenState();
}

class _MemoryFeedScreenState extends ConsumerState<MemoryFeedScreen> {
  final ScrollController _scrollController = ScrollController();

  List<FeedMemory> _memories = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _hasLoadedOnce = false;
  bool _animateLoadedItems = false;
  bool _loadFailed = false;
  MemoryFeedCursor? _nextCursor;
  int _loadGeneration = 0;
  Timer? _projectionRefreshDebounce;
  StreamSubscription<void>? _databaseSubscription;
  ProviderSubscription<AsyncValue<int>>? _geoRevisionSubscription;

  static const int _pageSize = 20;

  String? _selectedCountryId;
  String? _selectedPlaceId;
  String? _selectedPoiId;
  String? _selectedTripId;
  String? _selectedFilterLabel;
  FeedSortOrder _sortOrder = FeedSortOrder.dateDesc;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    final db = ref.read(databaseProvider);
    _databaseSubscription = db
        .tableUpdates(
          TableUpdateQuery.onAllTables([db.memoryEntries, db.photos, db.trips]),
        )
        .listen((_) => _scheduleProjectionRefresh());
    _geoRevisionSubscription = ref.listenManual<AsyncValue<int>>(
      userGeoRevisionProvider,
      (previous, next) {
        if (!next.hasValue || previous?.hasValue != true) return;
        if (previous!.requireValue == next.requireValue) return;
        _scheduleProjectionRefresh();
      },
    );
    _loadInitial();
  }

  void _scheduleProjectionRefresh() {
    if (!mounted) return;
    _projectionRefreshDebounce?.cancel();
    _projectionRefreshDebounce = Timer(const Duration(milliseconds: 80), () {
      if (mounted) unawaited(_loadInitial());
    });
  }

  @override
  void dispose() {
    _projectionRefreshDebounce?.cancel();
    _databaseSubscription?.cancel();
    _geoRevisionSubscription?.close();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _nextCursor = null;
      _hasMore = true;
      _loadFailed = false;
    });

    final feedService = ref.read(memoryFeedServiceProvider);
    late final MemoryFeedPage page;
    try {
      page = await feedService.getMemoryFeedPage(
        countryId: _selectedCountryId,
        travelPlaceId: _selectedPlaceId,
        poiId: _selectedPoiId,
        categoryKey: widget.categoryKey,
        tripId: _selectedTripId,
        sortOrder: _sortOrder,
        limit: _pageSize,
        startDate: widget.startDate,
        endDateExclusive: widget.endDateExclusive,
      );
    } catch (error, stack) {
      debugPrint('MemoryFeedScreen load error: $error\n$stack');
      if (mounted && generation == _loadGeneration) {
        setState(() {
          _loading = false;
          _loadingMore = false;
          _loadFailed = true;
        });
      }
      return;
    }

    if (!mounted || generation != _loadGeneration) return;
    final memories = page.memories;
    setState(() {
      _memories = memories;
      _loading = false;
      _loadFailed = false;
      _animateLoadedItems = !_hasLoadedOnce;
      _hasLoadedOnce = true;
      _hasMore = page.hasMore;
      _nextCursor = page.nextCursor;
    });
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    final generation = _loadGeneration;
    final cursor = _nextCursor;
    setState(() => _loadingMore = true);

    final feedService = ref.read(memoryFeedServiceProvider);
    late final MemoryFeedPage page;
    try {
      page = await feedService.getMemoryFeedPage(
        countryId: _selectedCountryId,
        travelPlaceId: _selectedPlaceId,
        poiId: _selectedPoiId,
        categoryKey: widget.categoryKey,
        tripId: _selectedTripId,
        sortOrder: _sortOrder,
        limit: _pageSize,
        cursor: cursor,
        startDate: widget.startDate,
        endDateExclusive: widget.endDateExclusive,
      );
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _loadingMore = false);
      }
      return;
    }

    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      final existingIds = _memories.map((memory) => memory.id).toSet();
      _memories.addAll(
        page.memories.where((memory) => existingIds.add(memory.id)),
      );
      _loadingMore = false;
      _hasMore = page.hasMore;
      _nextCursor = page.nextCursor;
    });
  }

  Future<void> _openMemory(FeedMemory memory) async {
    final coverPath = memory.firstPhotoPath ?? memory.firstThumbnailPath;
    // Warm the exact destination provider opportunistically, but never put
    // image decoding on the tap-to-navigation critical path. The currently
    // decoded feed cover remains the Hero shuttle until the route lands.
    unawaited(
      precacheMemoryDetailCover(
        context,
        path: coverPath,
        aspectRatio: memory.firstPhotoAspectRatio,
      ),
    );
    await context.push(
      '/memory/${Uri.encodeComponent(memory.id)}?origin=feed',
      extra: MemoryDetailRouteArgs(
        coverPath: coverPath,
        coverAspectRatio: memory.firstPhotoAspectRatio,
      ),
    );
  }

  Future<void> _showSortSheet() async {
    final colors = AppColorTokens.of(context);
    final filter = await showAppModalBottomSheet<_MemoryFeedFilter>(
      context: context,
      backgroundColor: colors.surfaceGlassLike,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => _FilterSheet(sortOrder: _sortOrder),
    );
    if (!mounted || filter == null) return;
    setState(() {
      _sortOrder = filter.sort;
    });
    _loadInitial();
  }

  GalleryFilterType? get _activeFilterType {
    if (_selectedTripId != null) return GalleryFilterType.trip;
    if (_selectedPoiId != null) return GalleryFilterType.poi;
    if (_selectedPlaceId != null) return GalleryFilterType.place;
    if (_selectedCountryId != null) return GalleryFilterType.country;
    return null;
  }

  Future<void> _openLocationFilterSheet(GalleryFilterType type) async {
    final colors = AppColorTokens.of(context);
    final selectedId = switch (type) {
      GalleryFilterType.country => _selectedCountryId,
      GalleryFilterType.place => _selectedPlaceId,
      GalleryFilterType.poi => _selectedPoiId,
      GalleryFilterType.trip => _selectedTripId,
    };
    final selection = await showAppModalBottomSheet<_MemoryFeedFilterOption>(
      context: context,
      backgroundColor: colors.surfaceGlassLike,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) =>
          _MemoryFeedFilterOptionSheet(type: type, selectedId: selectedId),
    );
    if (!mounted || selection == null) return;
    if (selection.id.isEmpty) {
      _clearLocationFilter();
      return;
    }
    setState(() {
      _selectedCountryId = null;
      _selectedPlaceId = null;
      _selectedPoiId = null;
      _selectedTripId = null;
      _selectedFilterLabel = selection.title;
      switch (type) {
        case GalleryFilterType.country:
          _selectedCountryId = selection.id;
        case GalleryFilterType.place:
          _selectedPlaceId = selection.id;
        case GalleryFilterType.poi:
          _selectedPoiId = selection.id;
        case GalleryFilterType.trip:
          _selectedTripId = selection.id;
      }
    });
    _loadInitial();
  }

  void _clearLocationFilter() {
    setState(() {
      _selectedCountryId = null;
      _selectedPlaceId = null;
      _selectedPoiId = null;
      _selectedTripId = null;
      _selectedFilterLabel = null;
    });
    _loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final hasSort = _sortOrder != FeedSortOrder.dateDesc;

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppContentFrame(
        role: AppContentRole.explorer,
        child: SafeArea(
          child: Column(
            children: [
              AppScreenHeader(
                family: AppScreenHeaderFamily.child,
                contentRole: AppContentRole.explorer,
                title: l10n.memoriesFeedActionTitle,
                subtitle: widget.periodLabel?.trim().isNotEmpty == true
                    ? widget.periodLabel!.trim()
                    : l10n.memoriesFeedActionSubtitle,
                leading: const AppRouteLeadingButton(
                  fallbackLocation: '/memories',
                ),
                trailing: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    EditorialIconButton(
                      icon: Icons.tune_rounded,
                      tooltip: l10n.memoryFeedFilterByTag,
                      onPressed: _showSortSheet,
                      variant: hasSort
                          ? EditorialIconButtonVariant.strong
                          : EditorialIconButtonVariant.subtle,
                    ),
                    if (hasSort)
                      Positioned(
                        right: 3,
                        top: 3,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.accentWarm,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colors.appBackground,
                              width: 2,
                            ),
                          ),
                          child: const SizedBox.square(dimension: 10),
                        ),
                      ),
                  ],
                ),
              ),
              _MemoryFeedFilterBar(
                activeType: _activeFilterType,
                selectedLabel: _selectedFilterLabel,
                onClear: _clearLocationFilter,
                onTapType: _openLocationFilterSheet,
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: MotionFadeSwitcher(child: _buildBody()),
                    ),
                    if (_loading && _memories.isNotEmpty)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        child: LinearProgressIndicator(
                          minHeight: 2,
                          color: colors.primaryActionDark,
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                    if (_loadFailed && _memories.isNotEmpty)
                      Positioned(
                        left: AppSpacing.lg,
                        right: AppSpacing.lg,
                        top: AppSpacing.sm,
                        child: Material(
                          color: colors.surfaceRaised,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: ListTile(
                            dense: true,
                            leading: Icon(
                              Icons.sync_problem_rounded,
                              color: colors.error,
                            ),
                            title: Text(l10n.commonTryAgainLater),
                            trailing: IconButton(
                              tooltip: l10n.commonRetry,
                              onPressed: _loadInitial,
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final colors = AppColorTokens.of(context);

    if (_loading && _memories.isEmpty) {
      return AppStateView(
        kind: AppStateKind.loading,
        title: context.l10n.commonLoading,
        message: context.l10n.memoriesFeedActionSubtitle,
      );
    }

    if (_loadFailed && _memories.isEmpty) {
      return AppStateView(
        kind: AppStateKind.error,
        title: context.l10n.commonSomethingWentWrong,
        message: context.l10n.commonTryAgainLater,
        primaryActionLabel: context.l10n.commonRetry,
        onPrimaryAction: _loadInitial,
      );
    }

    if (_memories.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadInitial,
      color: colors.primaryActionDark,
      child: ListView.builder(
        controller: _scrollController,
        physics: appAdaptiveScrollPhysics(
          context,
          parent: const AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        itemCount: _memories.length + (_loadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _memories.length) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: CircularProgressIndicator(
                  color: colors.primaryActionDark,
                ),
              ),
            );
          }
          return StaggeredRevealItem(
            index: index,
            enabled: _animateLoadedItems,
            child: _FeedMemoryCard(
              memory: _memories[index],
              onTap: () => _openMemory(_memories[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final l10n = context.l10n;
    final hasLocationFilter = _activeFilterType != null;

    return AppStateView(
      kind: hasLocationFilter ? AppStateKind.filteredEmpty : AppStateKind.empty,
      icon: Icons.photo_album_outlined,
      title: hasLocationFilter ? l10n.tripFilterEmpty : l10n.memoryFeedEmpty,
      message: widget.periodLabel?.trim().isNotEmpty == true
          ? widget.periodLabel!.trim()
          : l10n.memoryFeedEmptySubtitle,
      primaryActionLabel: hasLocationFilter ? l10n.tripFilterClear : null,
      onPrimaryAction: hasLocationFilter ? _clearLocationFilter : null,
    );
  }
}

class _FeedMemoryCard extends ConsumerWidget {
  final FeedMemory memory;
  final VoidCallback onTap;

  const _FeedMemoryCard({required this.memory, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColorTokens.of(context);
    final localizedContent = ref.read(localizedContentServiceProvider);
    final locale = Localizations.localeOf(context);
    final localizedPoiName = memory.poiId == null
        ? null
        : ref
              .watch(
                localizedPoiNameByIdProvider((
                  poiId: memory.poiId!,
                  fallbackName: memory.poiName ?? '',
                  languageCode: locale.languageCode,
                )),
              )
              .maybeWhen(data: (value) => value, orElse: () => memory.poiName);
    final localizedPlaceName = memory.travelPlaceId == null
        ? memory.placeName
        : ref
              .watch(
                localizedPlaceNameByIdProvider((
                  placeId: memory.travelPlaceId!,
                  fallbackName: memory.placeName ?? '',
                  languageCode: locale.languageCode,
                )),
              )
              .maybeWhen(
                data: (value) => value,
                orElse: () => memory.placeName,
              );
    final localizedCountryName = memory.countryId == null
        ? memory.countryName
        : ref
              .watch(countryProvider(memory.countryId!))
              .maybeWhen(
                data: (country) => country?.name ?? memory.countryName,
                orElse: () => memory.countryName,
              );
    final displayTitle = memory.title?.trim().isNotEmpty == true
        ? memory.title!.trim()
        : (localizedPoiName?.trim().isNotEmpty == true
              ? localizedPoiName!.trim()
              : context.l10n.quickAddDefaultTitle);
    final locationLabel = localizedContent.locationLabel(
      placeName: localizedPlaceName,
      countryName: localizedCountryName,
      locale: locale,
    );

    return Padding(
      key: ValueKey('memory-feed-source-${memory.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: EditorialCard(
        onTap: onTap,
        padding: EdgeInsets.zero,
        elevated: false,
        child: Row(
          children: [
            Hero(
              tag: memoryCoverHeroTag(memory.id, origin: 'feed'),
              createRectTween: memoryCoverRectTween,
              flightShuttleBuilder: memoryCoverFlightShuttleBuilder,
              transitionOnUserGestures: true,
              child: _FeedMemoryPhoto(memory: memory),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      style: AppTypography.cardTitle(colors.textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (locationLabel.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        locationLabel,
                        style: AppTypography.bodySmall(colors.textSecondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (memory.tripId != null &&
                        memory.tripTitle?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: AppSpacing.xs),
                      _FeedMemoryPill(
                        label: memory.tripTitle!.trim(),
                        icon: Icons.luggage_rounded,
                        foreground: colors.planned,
                        background: colors.planned.withValues(alpha: 0.12),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        _FeedMemoryMeta(
                          icon: Icons.calendar_today_rounded,
                          label: memory.formattedDate(
                            LocaleFormatters.localeName(context),
                          ),
                        ),
                        if (memory.rating != null && memory.rating! > 0)
                          _FeedMemoryMeta(
                            icon: Icons.star_rounded,
                            label: '${memory.rating}',
                            semanticLabel:
                                '${context.l10n.addMemoryRating} ${memory.rating}',
                            color: colors.wishlist,
                          ),
                        if (memory.photoCount > 1)
                          _FeedMemoryMeta(
                            icon: Icons.photo_rounded,
                            label: '${memory.photoCount}',
                            semanticLabel: context.l10n.poiPhotosCount(
                              memory.photoCount,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: Icon(
                Icons.chevron_right_rounded,
                color: colors.iconMuted,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedMemoryPhoto extends StatelessWidget {
  final FeedMemory memory;

  const _FeedMemoryPhoto({required this.memory});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final path = memory.firstThumbnailPath ?? memory.firstPhotoPath;

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(AppRadius.lg),
      ),
      child: SizedBox(
        width: 104,
        height: 116,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (path != null && path.isNotEmpty)
              Image.file(
                File(path),
                fit: BoxFit.cover,
                cacheWidth: 320,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) =>
                    _FeedMemoryPhotoPlaceholder(colors: colors),
              )
            else
              _FeedMemoryPhotoPlaceholder(colors: colors),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.22),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedMemoryPhotoPlaceholder extends StatelessWidget {
  final AppColorTokens colors;

  const _FeedMemoryPhotoPlaceholder({required this.colors});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.surfaceSoft, colors.cardGradientEnd],
        ),
      ),
      child: Icon(Icons.photo_outlined, color: colors.iconMuted, size: 28),
    );
  }
}

class _FeedMemoryPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color foreground;
  final Color background;

  const _FeedMemoryPill({
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: foreground.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: foreground),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(
              label,
              style: AppTypography.caption(
                foreground,
              ).copyWith(fontWeight: FontWeight.w800),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedMemoryMeta extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? semanticLabel;
  final Color? color;

  const _FeedMemoryMeta({
    required this.icon,
    required this.label,
    this.semanticLabel,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final foreground = color ?? colors.textMuted;

    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            label,
            style: AppTypography.caption(
              foreground,
            ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _MemoryFeedFilterBar extends StatelessWidget {
  final GalleryFilterType? activeType;
  final String? selectedLabel;
  final VoidCallback onClear;
  final ValueChanged<GalleryFilterType> onTapType;

  const _MemoryFeedFilterBar({
    required this.activeType,
    required this.selectedLabel,
    required this.onClear,
    required this.onTapType,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: EditorialCard(
        elevated: false,
        padding: const EdgeInsets.all(AppSpacing.sm),
        backgroundColor: colors.surfaceGlassLike,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _MemoryFeedFilterChip(
                    label: l10n.galleryAll,
                    icon: Icons.grid_view_rounded,
                    selected: activeType == null,
                    onTap: onClear,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _MemoryFeedFilterChip(
                    label: l10n.galleryFilterCountry,
                    icon: Icons.flag_circle_rounded,
                    selected: activeType == GalleryFilterType.country,
                    onTap: () => onTapType(GalleryFilterType.country),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _MemoryFeedFilterChip(
                    label: l10n.galleryFilterDestination,
                    icon: Icons.travel_explore_rounded,
                    selected: activeType == GalleryFilterType.place,
                    onTap: () => onTapType(GalleryFilterType.place),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _MemoryFeedFilterChip(
                    label: l10n.galleryFilterPlace,
                    icon: Icons.place_rounded,
                    selected: activeType == GalleryFilterType.poi,
                    onTap: () => onTapType(GalleryFilterType.poi),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _MemoryFeedFilterChip(
                    label: l10n.galleryFilterTrip,
                    icon: Icons.luggage_rounded,
                    selected: activeType == GalleryFilterType.trip,
                    onTap: () => onTapType(GalleryFilterType.trip),
                  ),
                ],
              ),
            ),
            if (activeType != null && selectedLabel != null) ...[
              const SizedBox(height: AppSpacing.sm),
              PressableScale(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onClear,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryActionDark.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: colors.primaryActionDark.withValues(
                            alpha: .18,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _iconFor(activeType!),
                            size: 14,
                            color: colors.primaryActionDark,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              selectedLabel!,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption(
                                colors.textPrimary,
                              ).copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: colors.iconMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _iconFor(GalleryFilterType type) => switch (type) {
    GalleryFilterType.country => Icons.flag_circle_rounded,
    GalleryFilterType.place => Icons.travel_explore_rounded,
    GalleryFilterType.poi => Icons.place_rounded,
    GalleryFilterType.trip => Icons.luggage_rounded,
  };
}

class _MemoryFeedFilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _MemoryFeedFilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return PressableScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Ink(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: selected ? colors.primaryActionDark : colors.surfaceRaised,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? colors.primaryActionDark : colors.outlineSoft,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected
                      ? colors.primaryActionForeground
                      : colors.iconMuted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  label,
                  style: AppTypography.buttonLabel(
                    selected
                        ? colors.primaryActionForeground
                        : colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MemoryFeedFilterOption {
  final String id;
  final String title;

  const _MemoryFeedFilterOption({required this.id, required this.title});
}

class _MemoryFeedFilterOptionSheet extends ConsumerStatefulWidget {
  final GalleryFilterType type;
  final String? selectedId;

  const _MemoryFeedFilterOptionSheet({
    required this.type,
    required this.selectedId,
  });

  @override
  ConsumerState<_MemoryFeedFilterOptionSheet> createState() =>
      _MemoryFeedFilterOptionSheetState();
}

class _MemoryFeedFilterOptionSheetState
    extends ConsumerState<_MemoryFeedFilterOptionSheet> {
  late final TextEditingController _searchController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController()
      ..addListener(
        () => setState(
          () => _query = _searchController.text.trim().toLowerCase(),
        ),
      );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final optionsAsync = ref.watch(
      galleryLocalizedFilterOptionsProvider(
        GalleryLocalizedFilterOptionsRequest(
          type: widget.type,
          locale: Localizations.localeOf(context),
        ),
      ),
    );
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _title(l10n),
                    style: AppTypography.sectionTitle(colors.textPrimary),
                  ),
                ),
                EditorialIconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icons.close_rounded,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  size: 40,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.galleryFilterSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: optionsAsync.when(
                data: (options) {
                  final visible = options
                      .where((option) {
                        if (_query.isEmpty) return true;
                        return option.title.toLowerCase().contains(_query) ||
                            (option.subtitle?.toLowerCase().contains(_query) ??
                                false);
                      })
                      .toList(growable: false);
                  if (visible.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        l10n.galleryFilterNoResults,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    );
                  }
                  return ListView(
                    shrinkWrap: true,
                    children: [
                      if (widget.selectedId != null)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: () => Navigator.of(context).pop(
                            const _MemoryFeedFilterOption(id: '', title: ''),
                          ),
                          leading: Icon(
                            Icons.clear_rounded,
                            color: colors.iconMuted,
                          ),
                          title: Text(l10n.galleryClearFilter),
                        ),
                      for (final option in visible)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: () => Navigator.of(context).pop(
                            _MemoryFeedFilterOption(
                              id: option.id,
                              title: option.title,
                            ),
                          ),
                          title: Text(
                            option.title,
                            style: AppTypography.bodySmall(
                              colors.textPrimary,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          subtitle: option.subtitle == null
                              ? null
                              : Text(
                                  option.subtitle!,
                                  style: AppTypography.caption(
                                    colors.textSecondary,
                                  ),
                                ),
                          trailing: Text(
                            '${option.count}',
                            style: AppTypography.buttonLabel(
                              colors.primaryActionDark,
                            ),
                          ),
                        ),
                    ],
                  );
                },
                loading: () => Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: colors.primaryActionDark,
                    ),
                  ),
                ),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Text(l10n.commonSomethingWentWrong),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _title(AppLocalizations l10n) => switch (widget.type) {
    GalleryFilterType.country => l10n.galleryFilterCountry,
    GalleryFilterType.place => l10n.galleryFilterDestination,
    GalleryFilterType.poi => l10n.galleryFilterPlace,
    GalleryFilterType.trip => l10n.galleryFilterTrip,
  };
}

class _FilterSheet extends StatefulWidget {
  final FeedSortOrder sortOrder;

  const _FilterSheet({required this.sortOrder});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late FeedSortOrder _sort;

  @override
  void initState() {
    super.initState();
    _sort = widget.sortOrder;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        MediaQuery.of(context).padding.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.memoryFeedSortBy,
            style: AppTypography.sectionTitle(colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _SortChip(
                label: l10n.memoryFeedNewestFirst,
                selected: _sort == FeedSortOrder.dateDesc,
                onTap: () => setState(() => _sort = FeedSortOrder.dateDesc),
              ),
              _SortChip(
                label: l10n.memoryFeedOldestFirst,
                selected: _sort == FeedSortOrder.dateAsc,
                onTap: () => setState(() => _sort = FeedSortOrder.dateAsc),
              ),
              _SortChip(
                label: l10n.memoryFeedHighestRated,
                selected: _sort == FeedSortOrder.ratingDesc,
                onTap: () => setState(() => _sort = FeedSortOrder.ratingDesc),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          EditorialPrimaryButton(
            label: l10n.memoryFeedApply,
            icon: Icons.check_rounded,
            expand: true,
            onPressed: () {
              Navigator.pop(context, _MemoryFeedFilter(_sort));
            },
          ),
        ],
      ),
    );
  }
}

class _MemoryFeedFilter {
  final FeedSortOrder sort;

  const _MemoryFeedFilter(this.sort);
}

class _SortChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return PressableScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Ink(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: selected ? colors.primaryActionDark : colors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? colors.primaryActionDark : colors.outlineSoft,
              ),
            ),
            child: Text(
              label,
              style: AppTypography.buttonLabel(
                selected
                    ? colors.primaryActionForeground
                    : colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
