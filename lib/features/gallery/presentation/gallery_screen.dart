import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../core/services/gallery_service.dart';
import '../../../core/media/photo_image_policy.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/gallery_providers.dart';
import 'gallery_justified_layout.dart';

class GalleryScreen extends ConsumerStatefulWidget {
  final String? countryId;
  final String? placeId;
  final String? poiId;
  final String? tripId;

  const GalleryScreen({
    super.key,
    this.countryId,
    this.placeId,
    this.poiId,
    this.tripId,
  });

  GalleryFilterState get initialFilter {
    final query = <String, String>{};
    if (countryId != null) query['countryId'] = countryId!;
    if (placeId != null) query['placeId'] = placeId!;
    if (poiId != null) query['poiId'] = poiId!;
    if (tripId != null) query['tripId'] = tripId!;
    return GalleryFilterState.fromQueryParameters(query);
  }

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  late final ScrollController _scrollController;
  ProviderSubscription<GalleryViewerLinkState>? _viewerLinkSubscription;
  final Map<String, GlobalKey> _photoSourceKeys = <String, GlobalKey>{};
  Timer? _viewerLinkCloseTimer;
  int _sourceRestoreSerial = 0;
  String? _openingPhotoId;

  void _scheduleRouteFilterSync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final initialFilter = widget.initialFilter;
      ref.read(galleryFilterProvider.notifier).syncRouteFilter(initialFilter);

      // The pagination provider intentionally survives route disposal so the
      // viewer can return to the same scroll source. That also means its last
      // projection can predate a memory/photo mutation performed elsewhere.
      // Refresh on every gallery entry; request tokens in the notifier make a
      // concurrent database-signal refresh safe and deterministic.
      unawaited(
        ref
            .read(galleryPaginationProvider.notifier)
            .refresh(filterOverride: initialFilter),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_handleScroll);
    _viewerLinkSubscription = ref.listenManual<GalleryViewerLinkState>(
      galleryViewerLinkProvider,
      (previous, next) {
        final photoId = next.activePhotoId;
        if (!next.isOpen || photoId == null) return;
        if (previous?.activePhotoId == photoId &&
            next.sourceReadyPhotoId == photoId) {
          return;
        }
        unawaited(_restoreViewerSource(photoId));
      },
    );
    _scheduleRouteFilterSync();
  }

  @override
  void didUpdateWidget(covariant GalleryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter) {
      _scheduleRouteFilterSync();
    }
  }

  @override
  void dispose() {
    _viewerLinkCloseTimer?.cancel();
    _viewerLinkSubscription?.close();
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  GlobalKey _sourceKeyFor(String photoId) {
    return _photoSourceKeys.putIfAbsent(
      photoId,
      () => GlobalKey(debugLabel: 'gallery-source-$photoId'),
    );
  }

  Future<void> _openViewer(GalleryPhoto photo) async {
    if (_openingPhotoId != null) return;
    _openingPhotoId = photo.photoId;
    _viewerLinkCloseTimer?.cancel();
    try {
      ref.read(galleryViewerLinkProvider.notifier).open(photo.photoId);
      await _restoreViewerSource(photo.photoId);
      if (!mounted) return;

      final returnedPhotoId = await context.push<String>(
        Uri(
          path: '/gallery/view',
          queryParameters: {
            'photoId': photo.photoId,
            'sourceRestore': 'gallery',
          },
        ).toString(),
      );
      if (!mounted) return;

      final linkedPhotoId = ref.read(galleryViewerLinkProvider).activePhotoId;
      final sourcePhotoId = returnedPhotoId ?? linkedPhotoId ?? photo.photoId;
      await _restoreViewerSource(sourcePhotoId);
      if (!mounted) return;

      _viewerLinkCloseTimer = Timer(AppMotion.sharedElement, () {
        if (mounted) {
          ref.read(galleryViewerLinkProvider.notifier).close();
        }
      });
    } finally {
      if (_openingPhotoId == photo.photoId) _openingPhotoId = null;
    }
  }

  Future<void> _restoreViewerSource(String photoId) async {
    final serial = ++_sourceRestoreSerial;
    final sections = ref.read(gallerySectionsProvider);
    final targetOffset = _estimatedPhotoOffset(photoId, sections);
    if (targetOffset == null) return;

    // Rebuild the lazily materialized rows before looking up the destination
    // key. This used to happen as a side effect of the removed yellow return
    // highlight; source restoration still needs it, but no visual state does.
    if (mounted) setState(() {});

    if (_isSourceVisible(photoId)) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || serial != _sourceRestoreSerial) return;
      if (_isSourceVisible(photoId)) {
        ref.read(galleryViewerLinkProvider.notifier).markSourceReady(photoId);
        return;
      }
    }

    for (var attempt = 0; attempt < 3; attempt++) {
      if (!mounted || serial != _sourceRestoreSerial) return;
      if (_scrollController.hasClients) {
        final position = _scrollController.position;
        final clampedOffset = targetOffset
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble();
        if ((position.pixels - clampedOffset).abs() > 1) {
          _scrollController.jumpTo(clampedOffset);
        }
      }

      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || serial != _sourceRestoreSerial) return;
      final sourceContext = _sourceKeyFor(photoId).currentContext;
      if (sourceContext == null || !sourceContext.mounted) continue;
      await Scrollable.ensureVisible(
        sourceContext,
        alignment: 0.36,
        duration: Duration.zero,
      );
      if (!mounted || serial != _sourceRestoreSerial) return;

      // Acknowledge only after the target has completed a layout frame. The
      // viewer uses this signal to start its hero pop against a real source.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || serial != _sourceRestoreSerial) return;
      final laidOutContext = _sourceKeyFor(photoId).currentContext;
      if (laidOutContext == null || !laidOutContext.mounted) continue;
      final renderObject = laidOutContext.findRenderObject();
      if (renderObject is! RenderBox ||
          !renderObject.attached ||
          !renderObject.hasSize) {
        continue;
      }
      ref.read(galleryViewerLinkProvider.notifier).markSourceReady(photoId);
      return;
    }
  }

  bool _isSourceVisible(String photoId) {
    final sourceContext = _sourceKeyFor(photoId).currentContext;
    if (sourceContext == null || !sourceContext.mounted) return false;
    final renderObject = sourceContext.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      return false;
    }
    final rect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
    final viewport = Offset.zero & MediaQuery.sizeOf(context);
    return rect.overlaps(viewport);
  }

  double? _estimatedPhotoOffset(
    String photoId,
    List<GalleryPhotoSection> sections,
  ) {
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final availableWidth = viewportWidth - AppSpacing.lg * 2;
    var contentOffset = AppSpacing.sm;

    for (final section in sections) {
      contentOffset += _GalleryMonthHeaderDelegate.extent;
      final index = section.photos.indexWhere(
        (photo) => photo.photoId == photoId,
      );
      final rows = buildGalleryJustifiedRows(
        aspectRatios: section.photos
            .map((photo) => photo.aspectRatio)
            .toList(growable: false),
        availableWidth: availableWidth,
      );
      for (final row in rows) {
        if (index >= 0 && row.cells.any((cell) => cell.index == index)) {
          final rowCenter = contentOffset + row.height / 2;
          final viewportExtent = _scrollController.hasClients
              ? _scrollController.position.viewportDimension
              : MediaQuery.sizeOf(context).height;
          return rowCenter - viewportExtent * 0.42;
        }
        contentOffset += row.height + GalleryJustifiedLayoutTokens.spacing;
      }
      if (rows.isNotEmpty) {
        contentOffset -= GalleryJustifiedLayoutTokens.spacing;
      }
      contentOffset += AppSpacing.md;
    }
    return null;
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels < position.maxScrollExtent - 1200) return;
    ref.read(galleryPaginationProvider.notifier).loadMore();
  }

  Future<void> _openFilterSheet(GalleryFilterType type) async {
    final colors = AppColorTokens.of(context);
    await showAppModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.surfaceGlassLike,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => _GalleryFilterSheet(type: type),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(galleryPaginationProvider);
    final sections = ref.watch(gallerySectionsProvider);
    final filter = ref.watch(galleryFilterProvider);
    final selectedFilterOptionAsync = ref.watch(
      galleryLocalizedSelectedFilterOptionProvider(
        Localizations.localeOf(context),
      ),
    );
    final selectedFilterOption = selectedFilterOptionAsync.whenOrNull(
      data: (value) => value,
    );
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final reduceMotion = AppMotion.reduceMotionOf(context);

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenHeader(
              family: AppScreenHeaderFamily.child,
              title: l10n.galleryTitle,
              subtitle: l10n.memoriesGalleryActionSubtitle,
              leading: const AppRouteLeadingButton(
                fallbackLocation: '/memories',
              ),
            ),
            _GalleryFilterBar(
              filter: filter,
              selectedFilterOption: selectedFilterOption,
              onTapAll: () => ref.read(galleryFilterProvider.notifier).clear(),
              onTapType: _openFilterSheet,
            ),
            Expanded(
              child: MotionFadeSwitcher(
                child: _buildBody(
                  context,
                  state: state,
                  sections: sections,
                  filter: filter,
                  selectedFilterOption: selectedFilterOption,
                  reduceMotion: reduceMotion,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required GalleryPaginationState state,
    required List<GalleryPhotoSection> sections,
    required GalleryFilterState filter,
    required GalleryFilterOption? selectedFilterOption,
    required bool reduceMotion,
  }) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    if (state.isInitialLoading && state.photos.isEmpty) {
      return AppStateView(
        key: ValueKey('gallery-loading'),
        kind: AppStateKind.loading,
        title: l10n.commonLoading,
        message: l10n.galleryLoadingSubtitle,
      );
    }

    if (state.hasError && state.photos.isEmpty) {
      return AppStateView(
        key: const ValueKey('gallery-error'),
        kind: AppStateKind.error,
        title: l10n.galleryLoadMoreFailed,
        message: l10n.commonTryAgainLater,
        primaryActionLabel: l10n.commonRetry,
        onPrimaryAction: () =>
            ref.read(galleryPaginationProvider.notifier).refresh(),
      );
    }

    if (state.photos.isEmpty) {
      return AppStateView(
        key: const ValueKey('gallery-empty'),
        kind: filter.isEmpty ? AppStateKind.empty : AppStateKind.filteredEmpty,
        icon: Icons.photo_library_outlined,
        title: filter.isEmpty
            ? l10n.galleryEmptyTitle
            : l10n.galleryFilteredEmptyTitle(
                selectedFilterOption?.title ??
                    _filterTypeLabel(context, filter.activeType),
              ),
        message: filter.isEmpty
            ? l10n.galleryEmptySubtitle
            : l10n.galleryFilteredEmptySubtitle,
        primaryActionLabel: filter.isEmpty ? null : l10n.galleryClearFilter,
        onPrimaryAction: filter.isEmpty
            ? null
            : () => ref.read(galleryFilterProvider.notifier).clear(),
      );
    }

    final gallery = RefreshIndicator(
      key: const ValueKey('gallery-data'),
      color: colors.primaryActionDark,
      onRefresh: () => ref.read(galleryPaginationProvider.notifier).refresh(),
      child: CustomScrollView(
        controller: _scrollController,
        physics: appAdaptiveScrollPhysics(
          context,
          parent: const AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          if (state.hasError)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: _GalleryInlineError(
                  onRetry: () =>
                      ref.read(galleryPaginationProvider.notifier).refresh(),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
          for (final section in sections) ...[
            SliverPersistentHeader(
              pinned: false,
              delegate: _GalleryMonthHeaderDelegate(
                monthLabel: DateFormat.yMMMM(
                  Localizations.localeOf(context).toLanguageTag(),
                ).format(section.month),
                countLabel: l10n.tripPhotoCountLabel(section.photos.length),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final rows = buildGalleryJustifiedRows(
                    aspectRatios: section.photos
                        .map((photo) => photo.aspectRatio)
                        .toList(growable: false),
                    availableWidth: constraints.crossAxisExtent,
                  );
                  return SliverList.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, rowIndex) {
                      final row = rows[rowIndex];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: rowIndex == rows.length - 1
                              ? 0
                              : GalleryJustifiedLayoutTokens.spacing,
                        ),
                        child: SizedBox(
                          height: row.height,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (
                                var cellIndex = 0;
                                cellIndex < row.cells.length;
                                cellIndex++
                              ) ...[
                                if (cellIndex > 0)
                                  const SizedBox(
                                    width: GalleryJustifiedLayoutTokens.spacing,
                                  ),
                                SizedBox(
                                  width: row.cells[cellIndex].width,
                                  child: Builder(
                                    builder: (context) {
                                      final cell = row.cells[cellIndex];
                                      final photo = section.photos[cell.index];
                                      return StaggeredRevealItem(
                                        index: cell.index,
                                        maxAnimatedItems: 9,
                                        enabled: !reduceMotion,
                                        child: _GalleryGridTile(
                                          key: _sourceKeyFor(photo.photoId),
                                          photo: photo,
                                          logicalWidth: cell.width,
                                          reduceMotion: reduceMotion,
                                          onTap: () => _openViewer(photo),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
          ],
          SliverToBoxAdapter(
            child: AnimatedSwitcher(
              duration: reduceMotion ? Duration.zero : MotionDurations.card,
              child: state.isLoadingMore
                  ? Padding(
                      key: ValueKey('gallery-loading-more'),
                      padding: const EdgeInsets.fromLTRB(
                        0,
                        AppSpacing.sm,
                        0,
                        AppSpacing.xl,
                      ),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: colors.primaryActionDark,
                        ),
                      ),
                    )
                  : const SizedBox(key: ValueKey('gallery-loading-idle')),
            ),
          ),
        ],
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedOpacity(
          duration: reduceMotion ? Duration.zero : MotionDurations.card,
          curve: MotionCurves.entrance,
          opacity: state.isInitialLoading ? 0.72 : 1,
          child: gallery,
        ),
        Positioned(
          top: 0,
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          child: AnimatedSwitcher(
            duration: reduceMotion ? Duration.zero : MotionDurations.tap,
            child: state.isInitialLoading
                ? ClipRRect(
                    key: const ValueKey('gallery-refreshing-inline'),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      color: colors.primaryActionDark,
                      backgroundColor: colors.surfaceSoft,
                    ),
                  )
                : const SizedBox(key: ValueKey('gallery-refreshing-idle')),
          ),
        ),
      ],
    );
  }

  String _filterTypeLabel(BuildContext context, GalleryFilterType? type) {
    final l10n = context.l10n;
    return switch (type) {
      GalleryFilterType.country => l10n.galleryFilterCountry,
      GalleryFilterType.place => l10n.galleryFilterDestination,
      GalleryFilterType.poi => l10n.galleryFilterPlace,
      GalleryFilterType.trip => l10n.galleryFilterTrip,
      null => l10n.galleryAllPhotos,
    };
  }
}

class _GalleryFilterBar extends StatelessWidget {
  final GalleryFilterState filter;
  final GalleryFilterOption? selectedFilterOption;
  final VoidCallback onTapAll;
  final ValueChanged<GalleryFilterType> onTapType;

  const _GalleryFilterBar({
    required this.filter,
    required this.selectedFilterOption,
    required this.onTapAll,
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
                  _GalleryFilterChip(
                    label: l10n.galleryAll,
                    selected: filter.isEmpty,
                    icon: Icons.grid_view_rounded,
                    onTap: onTapAll,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _GalleryFilterChip(
                    label: l10n.galleryFilterCountry,
                    selected: filter.activeType == GalleryFilterType.country,
                    icon: Icons.flag_circle_rounded,
                    onTap: () => onTapType(GalleryFilterType.country),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _GalleryFilterChip(
                    label: l10n.galleryFilterDestination,
                    selected: filter.activeType == GalleryFilterType.place,
                    icon: Icons.travel_explore_rounded,
                    onTap: () => onTapType(GalleryFilterType.place),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _GalleryFilterChip(
                    label: l10n.galleryFilterPlace,
                    selected: filter.activeType == GalleryFilterType.poi,
                    icon: Icons.place_rounded,
                    onTap: () => onTapType(GalleryFilterType.poi),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _GalleryFilterChip(
                    label: l10n.galleryFilterTrip,
                    selected: filter.activeType == GalleryFilterType.trip,
                    icon: Icons.luggage_rounded,
                    onTap: () => onTapType(GalleryFilterType.trip),
                  ),
                ],
              ),
            ),
            if (!filter.isEmpty && selectedFilterOption != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Consumer(
                builder: (context, ref, _) {
                  return PressableScale(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () =>
                            ref.read(galleryFilterProvider.notifier).clear(),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: Ink(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primaryActionDark.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: colors.primaryActionDark.withValues(
                                alpha: 0.18,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _iconForType(filter.activeType),
                                size: 14,
                                color: colors.primaryActionDark,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  selectedFilterOption!.title,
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
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _iconForType(GalleryFilterType? type) {
    return switch (type) {
      GalleryFilterType.country => Icons.flag_circle_rounded,
      GalleryFilterType.place => Icons.travel_explore_rounded,
      GalleryFilterType.poi => Icons.place_rounded,
      GalleryFilterType.trip => Icons.luggage_rounded,
      null => Icons.grid_view_rounded,
    };
  }
}

class _GalleryFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final IconData icon;
  final VoidCallback onTap;

  const _GalleryFilterChip({
    required this.label,
    required this.selected,
    required this.icon,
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
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: selected ? colors.primaryActionDark : colors.surfaceSoft,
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
                  size: 16,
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

class _GalleryGridTile extends StatelessWidget {
  final GalleryPhoto photo;
  final double logicalWidth;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _GalleryGridTile({
    super.key,
    required this.photo,
    required this.logicalWidth,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final memoryTitle = photo.memoryTitle?.trim();
    final dateLabel = DateFormat.yMMMd(locale).format(photo.memoryDate);
    final semanticsLabel = memoryTitle == null || memoryTitle.isEmpty
        ? dateLabel
        : '$memoryTitle, $dateLabel';

    return Semantics(
      button: true,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: PressableScale.builder(
          pressedScale: 0.98,
          builder: (context, pressed) {
            final colors = AppColorTokens.of(context);

            return AnimatedContainer(
              key: ValueKey('gallery-source-${photo.photoId}'),
              duration: reduceMotion ? Duration.zero : MotionDurations.card,
              curve: MotionCurves.entrance,
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: colors.outlineSoft),
                boxShadow: AppShadows.none,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    child: HeroMode(
                      enabled: !reduceMotion,
                      child: Hero(
                        tag: 'gallery_photo_${photo.photoId}',
                        transitionOnUserGestures: true,
                        createRectTween: (begin, end) =>
                            MaterialRectCenterArcTween(begin: begin, end: end),
                        child: AnimatedOpacity(
                          duration: reduceMotion
                              ? Duration.zero
                              : MotionDurations.tap,
                          opacity: pressed ? 0.86 : 1,
                          child: _GalleryThumbnail(
                            photo: photo,
                            logicalWidth: logicalWidth,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GalleryThumbnail extends ConsumerStatefulWidget {
  final GalleryPhoto photo;
  final double logicalWidth;

  const _GalleryThumbnail({required this.photo, required this.logicalWidth});

  @override
  ConsumerState<_GalleryThumbnail> createState() => _GalleryThumbnailState();
}

class _GalleryThumbnailState extends ConsumerState<_GalleryThumbnail> {
  bool _recoveryStarted = false;

  GalleryPhoto get photo => widget.photo;

  void _requestDerivativeRecovery() {
    if (_recoveryStarted) return;
    _recoveryStarted = true;
    Future<void>(() async {
      final result = await ref
          .read(photoDerivativeRecoveryServiceProvider)
          .ensureThumbnail(photo.photoId);
      if (result is OperationSuccess && mounted) {
        unawaited(ref.read(galleryPaginationProvider.notifier).refresh());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final targetCacheWidth = _targetCacheWidth(context);
    final thumbnailPath = photo.thumbnailPath?.trim();
    // Grid cells must never use a full-resolution original as their normal
    // decode path. The original is reserved for the viewer/zoom surface.
    if (thumbnailPath != null && thumbnailPath.isNotEmpty) {
      return Image.file(
        File(thumbnailPath),
        fit: BoxFit.contain,
        cacheWidth: targetCacheWidth,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) {
          _requestDerivativeRecovery();
          return _buildOriginalFallback(
            context,
            targetCacheWidth: targetCacheWidth,
          );
        },
      );
    }
    _requestDerivativeRecovery();
    return _buildOriginalFallback(context, targetCacheWidth: targetCacheWidth);
  }

  Widget _buildOriginalFallback(
    BuildContext context, {
    required int targetCacheWidth,
  }) {
    return Image.file(
      File(photo.localPath),
      fit: BoxFit.contain,
      cacheWidth: targetCacheWidth,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => _buildPlaceholder(context),
    );
  }

  int _targetCacheWidth(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final tileLogicalWidth = widget.logicalWidth.clamp(96.0, 560.0);
    return PhotoImagePolicy.thumbnailPixelsFor(
      logicalTileWidth: tileLogicalWidth,
      devicePixelRatio: devicePixelRatio,
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      color: colors.surfaceSoft,
      alignment: Alignment.center,
      child: Icon(Icons.photo_outlined, color: colors.iconMuted, size: 26),
    );
  }
}

class _GalleryMonthHeaderDelegate extends SliverPersistentHeaderDelegate {
  static const double extent = 44;

  final String monthLabel;
  final String countLabel;

  const _GalleryMonthHeaderDelegate({
    required this.monthLabel,
    required this.countLabel,
  });

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = AppColorTokens.of(context);

    return Container(
      color: colors.appBackground.withValues(alpha: 0.94),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      alignment: Alignment.centerLeft,
      child: Text(
        '$monthLabel • $countLabel',
        style: AppTypography.caption(
          colors.textSecondary,
        ).copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _GalleryMonthHeaderDelegate oldDelegate) {
    return oldDelegate.monthLabel != monthLabel ||
        oldDelegate.countLabel != countLabel;
  }
}

class _GalleryFilterSheet extends ConsumerStatefulWidget {
  final GalleryFilterType type;

  const _GalleryFilterSheet({required this.type});

  @override
  ConsumerState<_GalleryFilterSheet> createState() =>
      _GalleryFilterSheetState();
}

class _GalleryFilterSheetState extends ConsumerState<_GalleryFilterSheet> {
  late final TextEditingController _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController()
      ..addListener(() {
        setState(() {
          _searchQuery = _searchController.text.trim().toLowerCase();
        });
      });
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
    final currentFilter = ref.watch(galleryFilterProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.xs,
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _sheetTitle(l10n),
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
                  final filteredOptions = options
                      .where((option) {
                        if (_searchQuery.isEmpty) return true;
                        final subtitle = option.subtitle?.toLowerCase() ?? '';
                        return option.title.toLowerCase().contains(
                              _searchQuery,
                            ) ||
                            subtitle.contains(_searchQuery);
                      })
                      .toList(growable: false);

                  if (filteredOptions.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Text(
                          l10n.galleryFilterNoResults,
                          style: AppTypography.bodySmall(colors.textSecondary),
                        ),
                      ),
                    );
                  }

                  return ListView(
                    shrinkWrap: true,
                    children: [
                      if (_isCurrentTypeActive(currentFilter))
                        ListTile(
                          onTap: () {
                            ref.read(galleryFilterProvider.notifier).clear();
                            Navigator.of(context).pop();
                          },
                          leading: Icon(
                            Icons.clear_rounded,
                            color: colors.iconMuted,
                          ),
                          title: Text(l10n.galleryClearFilter),
                        ),
                      for (final option in filteredOptions)
                        ListTile(
                          onTap: () {
                            _applyOption(option.id);
                            Navigator.of(context).pop();
                          },
                          contentPadding: EdgeInsets.zero,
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
                loading: () => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: CircularProgressIndicator(
                      color: colors.primaryActionDark,
                    ),
                  ),
                ),
                error: (_, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.commonSomethingWentWrong,
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isCurrentTypeActive(GalleryFilterState filter) {
    return filter.activeType == widget.type;
  }

  String _sheetTitle(AppLocalizations l10n) {
    return switch (widget.type) {
      GalleryFilterType.country => l10n.galleryFilterCountry,
      GalleryFilterType.place => l10n.galleryFilterDestination,
      GalleryFilterType.poi => l10n.galleryFilterPlace,
      GalleryFilterType.trip => l10n.galleryFilterTrip,
    };
  }

  void _applyOption(String id) {
    final notifier = ref.read(galleryFilterProvider.notifier);
    switch (widget.type) {
      case GalleryFilterType.country:
        notifier.setCountry(id);
      case GalleryFilterType.place:
        notifier.setPlace(id);
      case GalleryFilterType.poi:
        notifier.setPoi(id);
      case GalleryFilterType.trip:
        notifier.setTrip(id);
    }
  }
}

class _GalleryInlineError extends StatelessWidget {
  final VoidCallback onRetry;

  const _GalleryInlineError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return SizedBox(
      width: double.infinity,
      child: EditorialCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        elevated: false,
        backgroundColor: colors.error.withValues(alpha: 0.08),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: colors.error, size: 18),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                context.l10n.galleryLoadMoreFailed,
                style: AppTypography.caption(
                  colors.textSecondary,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: Text(context.l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}
