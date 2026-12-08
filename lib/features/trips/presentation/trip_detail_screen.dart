import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../app/providers/travel_book_providers.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/design/app_design.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/trip_dao.dart';
import '../../../core/data/country_display_names.dart';
import '../../../core/services/gallery_service.dart';
import '../../../core/services/memory_feed_service.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/memory_hero.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../memory/presentation/memory_detail_screen.dart';
import '../../gallery/application/gallery_providers.dart';
import '../../gallery/presentation/gallery_justified_layout.dart';
import '../../../core/widgets/app_dialog.dart';
import '../application/trip_reversibility_service.dart';

final _tripMemoriesProvider = StreamProvider.autoDispose
    .family<List<FeedMemory>, String>((ref, tripId) {
      ref.watch(userGeoRevisionProvider);
      return ref
          .watch(memoryFeedServiceProvider)
          .watchMemoryFeed(tripId: tripId, limit: 500);
    });

final _tripPhotosProvider = FutureProvider.autoDispose
    .family<List<GalleryPhoto>, String>((ref, tripId) async {
      ref.watch(galleryProjectionUpdatesProvider);
      final photos =
          (await ref
                  .read(galleryServiceProvider)
                  .getPhotos(
                    filter: GalleryFilterState(tripId: tripId),
                    limit: 500,
                  ))
              .photos;
      final missing = photos.where((photo) => !photo.hasDimensions).toList();
      if (missing.isEmpty) return photos;
      final metrics = await ref
          .read(travelBookPhotoMetricsServiceProvider)
          .ensureMetrics(
            missing
                .map(
                  (photo) => (
                    photoId: photo.photoId,
                    localPath: photo.localPath,
                    thumbnailPath: photo.thumbnailPath,
                  ),
                )
                .toList(growable: false),
          );
      return photos
          .map((photo) {
            if (photo.hasDimensions) return photo;
            final metric = metrics[photo.photoId];
            if (metric == null || metric.width <= 0 || metric.height <= 0) {
              return photo;
            }
            return photo.copyWithDimensions(
              width: metric.width,
              height: metric.height,
            );
          })
          .toList(growable: false);
    });

class TripDetailScreen extends ConsumerStatefulWidget {
  final String tripId;

  const TripDetailScreen({super.key, required this.tripId});

  @override
  ConsumerState<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends ConsumerState<TripDetailScreen> {
  bool _isEditingMemories = false;
  Future<void> _renameTrip(TripSummary trip) async {
    final l10n = context.l10n;
    final controller = TextEditingController(text: trip.title);
    try {
      final title = await showAppDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColorTokens.of(context).surface,
          title: Text(
            l10n.tripEditDialogTitle,
            style: TextStyle(color: AppColorTokens.of(context).textPrimary),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: AppColorTokens.of(context).textPrimary),
            decoration: InputDecoration(
              hintText: l10n.tripTitleHint,
              hintStyle: TextStyle(color: AppColorTokens.of(context).textMuted),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              style: FilledButton.styleFrom(
                backgroundColor: AppColorTokens.of(context).visited,
              ),
              child: Text(l10n.commonSave),
            ),
          ],
        ),
      );
      if (!mounted || title == null || title.isEmpty || title == trip.title) {
        return;
      }

      await ref
          .read(tripDaoProvider)
          .updateTrip(trip.id, TripsCompanion(title: Value(title)));
    } finally {
      controller.dispose();
    }
  }

  Future<void> _changeCover(TripSummary trip, List<GalleryPhoto> photos) async {
    final l10n = context.l10n;
    final selected = await showAppModalBottomSheet<GalleryPhoto>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColorTokens.of(context).surfaceRaised,
      builder: (context) =>
          _TripCoverPicker(photos: photos, selectedPath: trip.coverPhotoPath),
    );
    if (!mounted || selected == null) return;
    final result = await ref
        .read(tripReversibilityServiceProvider)
        .setTripCover(tripId: trip.id, coverPath: selected.localPath);
    if (!mounted) return;
    if (result case OperationSuccess<TripCoverChange>(:final value)) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: l10n.tripCoverChanged,
        actionLabel: l10n.commonUndo,
        onAction: () => ref
            .read(tripReversibilityServiceProvider)
            .undoTripCoverChange(value),
      );
      return;
    }
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.error,
      title: l10n.tripCoverChangeFailed,
    );
  }

  void _openCoverViewer(TripSummary trip, List<GalleryPhoto> photos) {
    final coverPath = trip.coverPhotoPath;
    if (coverPath == null || coverPath.isEmpty) return;
    GalleryPhoto? photo;
    for (final candidate in photos) {
      if (candidate.localPath == coverPath) {
        photo = candidate;
        break;
      }
    }
    if (photo == null) return;
    context.push(
      Uri(
        path: '/gallery/view',
        queryParameters: {
          'photoId': photo.photoId,
          // Supplying a one-item scope makes this cover open in the same
          // gallery viewer without paging into unrelated trip photos.
          'photoIds': photo.photoId,
        },
      ).toString(),
    );
  }

  Future<void> _removeMemoryFromTrip(FeedMemory memory) async {
    final result = await ref
        .read(tripReversibilityServiceProvider)
        .setMemoryTrip(memoryId: memory.id);
    if (!mounted || result is! OperationSuccess<MemoryTripAssociation>) return;
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.saved,
      title: context.l10n.tripMemoryRemoved,
      actionLabel: context.l10n.commonUndo,
      onAction: () => ref
          .read(tripReversibilityServiceProvider)
          .undoMemoryTripAssociation(result.value),
    );
  }

  Future<void> _addExistingMemory() async {
    final allMemories = await ref
        .read(memoryFeedServiceProvider)
        .getMemoryFeed(limit: 500);
    if (!mounted) return;
    final available = allMemories
        .where((memory) => memory.tripId != widget.tripId)
        .toList(growable: false);
    final selected = await showAppModalBottomSheet<FeedMemory>(
      context: context,
      backgroundColor: AppColorTokens.of(context).surfaceRaised,
      builder: (context) => _TripMemoryPicker(memories: available),
    );
    if (!mounted || selected == null) return;

    final result = await ref
        .read(tripReversibilityServiceProvider)
        .setMemoryTrip(memoryId: selected.id, tripId: widget.tripId);
    if (!mounted) return;
    if (result case OperationSuccess<MemoryTripAssociation>(:final value)) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: context.l10n.tripMemoryAdded,
        actionLabel: context.l10n.commonUndo,
        onAction: () => ref
            .read(tripReversibilityServiceProvider)
            .undoMemoryTripAssociation(value),
      );
      return;
    }
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.error,
      title: context.l10n.commonSomethingWentWrong,
    );
  }

  Future<void> _deleteTrip(TripSummary trip) async {
    final l10n = context.l10n;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColorTokens.of(context).surface,
        title: Text(
          l10n.tripDeleteTitle,
          style: TextStyle(color: AppColorTokens.of(context).textPrimary),
        ),
        content: Text(
          l10n.tripDeleteBody,
          style: TextStyle(color: AppColorTokens.of(context).textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColorTokens.of(context).error,
            ),
            child: Text(l10n.commonMoveToTrash),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final result = await ref
        .read(tripReversibilityServiceProvider)
        .moveTripToTrash(trip.id);
    if (!mounted) return;
    if (result is OperationSuccess<TrashedTrip>) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: l10n.tripMovedToTrash,
        actionLabel: l10n.commonUndo,
        onAction: () async {
          final restored = await ref
              .read(tripReversibilityServiceProvider)
              .restoreTrip(result.value.trashEntryId);
          if (!mounted) return;
          if (restored is! OperationSuccess<String>) {
            AppFeedback.showStatus(
              context,
              kind: AppFeedbackKind.error,
              title: l10n.tripRestoreFailed,
            );
          }
        },
      );
      context.pop();
      return;
    }
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.error,
      title: l10n.tripDeleteFailed,
    );
  }

  Future<void> _openTravelBook(TripSummary trip) async {
    final projects = await ref
        .read(travelBookDaoProvider)
        .getProjectsForTrip(trip.id);
    if (!mounted) return;

    if (projects.isEmpty) {
      await context.push('/trip/${Uri.encodeComponent(trip.id)}/book');
      return;
    }

    if (projects.length == 1) {
      await context.push(
        '/travel-book/projects/${Uri.encodeComponent(projects.single.id)}',
      );
      return;
    }

    final selected = await showAppModalBottomSheet<TravelBookProject>(
      context: context,
      backgroundColor: AppColorTokens.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final l10n = context.l10n;
        return SafeArea(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            itemCount: projects.length + 1,
            separatorBuilder: (_, _) => Divider(
              color: AppColorTokens.of(context).outlineStrong,
              height: 1,
            ),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                  child: Text(
                    l10n.travelBookEditorTitle,
                    style: TextStyle(
                      color: AppColorTokens.of(context).textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              }
              final project = projects[index - 1];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: Icon(
                  Icons.menu_book_rounded,
                  color: AppColorTokens.of(context).visited,
                ),
                title: Text(
                  project.title,
                  style: TextStyle(
                    color: AppColorTokens.of(context).textPrimary,
                  ),
                ),
                subtitle: Text(
                  project.previewState,
                  style: TextStyle(color: AppColorTokens.of(context).textMuted),
                ),
                onTap: () => Navigator.of(context).pop(project),
              );
            },
          ),
        );
      },
    );
    if (!mounted || selected == null) return;
    await context.push(
      '/travel-book/projects/${Uri.encodeComponent(selected.id)}',
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(_tripMemoriesProvider(widget.tripId));
    ref.invalidate(_tripPhotosProvider(widget.tripId));
    ref.invalidate(tripSummaryProvider(widget.tripId));
    await ref.read(_tripMemoriesProvider(widget.tripId).future);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tripAsync = ref.watch(tripSummaryProvider(widget.tripId));
    final memoriesAsync = ref.watch(_tripMemoriesProvider(widget.tripId));
    final photosAsync = ref.watch(_tripPhotosProvider(widget.tripId));

    return Scaffold(
      backgroundColor: AppColorTokens.of(context).appBackground,
      body: AppContentFrame(
        role: AppContentRole.wideDetail,
        child: SafeArea(
          child: Column(
            children: [
              AppScreenHeader(
                family: AppScreenHeaderFamily.child,
                contentRole: AppContentRole.wideDetail,
                title: l10n.tripLabel,
                leading: const AppRouteLeadingButton(
                  fallbackLocation: '/memories',
                ),
              ),
              Expanded(
                child: MotionFadeSwitcher(
                  duration: MotionDurations.skeletonSwap,
                  beginOffsetY: 0.01,
                  child: tripAsync.when(
                    skipLoadingOnReload: true,
                    skipLoadingOnRefresh: true,
                    data: (trip) {
                      if (trip == null) {
                        return AppStateView(
                          key: const ValueKey('trip-detail-not-found'),
                          kind: AppStateKind.unavailable,
                          title: l10n.tripNotFound,
                          message: l10n.commonTryAgainLater,
                        );
                      }

                      final photos =
                          photosAsync.asData?.value ?? const <GalleryPhoto>[];
                      return RefreshIndicator(
                        key: ValueKey('trip-detail-${trip.id}'),
                        onRefresh: _refresh,
                        color: AppColorTokens.of(context).visited,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                          children: [
                            AnimatedSectionReveal(
                              child: _TripHero(
                                trip: trip,
                                photos: photos,
                                onOpenCover: () =>
                                    _openCoverViewer(trip, photos),
                                onChangeCover: () => _changeCover(trip, photos),
                              ),
                            ),
                            const SizedBox(height: 16),
                            AnimatedSectionReveal(
                              delay: AppMotion.revealDelay1,
                              child: _TripTitleCard(
                                trip: trip,
                                onRename: () => _renameTrip(trip),
                                onDelete: () => _deleteTrip(trip),
                                onTravelBook: () => _openTravelBook(trip),
                              ),
                            ),
                            const SizedBox(height: 16),
                            AnimatedSectionReveal(
                              delay: AppMotion.revealDelay3,
                              child: _TripStatsCard(trip: trip),
                            ),
                            const SizedBox(height: 24),
                            AnimatedSectionReveal(
                              delay: AppMotion.revealDelay4,
                              child: _TripSectionHeader(
                                title: l10n.tripMemoriesTitle,
                                actionLabel: l10n.tripAddExistingMemory,
                                actionIcon: Icons.add_rounded,
                                onAction: _addExistingMemory,
                                iconActionTooltip: _isEditingMemories
                                    ? l10n.commonClose
                                    : l10n.tripEditMemories,
                                iconActionIcon: _isEditingMemories
                                    ? Icons.check_rounded
                                    : Icons.edit_outlined,
                                onIconAction: () => setState(
                                  () =>
                                      _isEditingMemories = !_isEditingMemories,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            memoriesAsync.when(
                              data: (memories) {
                                if (memories.isEmpty) {
                                  return AppStateView(
                                    kind: AppStateKind.empty,
                                    compact: true,
                                    title: l10n.tripNoMemories,
                                    message: l10n.tripsEmptySubtitle,
                                  );
                                }
                                return Column(
                                  children: [
                                    for (
                                      var index = 0;
                                      index < memories.length;
                                      index++
                                    )
                                      StaggeredRevealItem(
                                        index: index,
                                        child: _TripMemoryCard(
                                          memory: memories[index],
                                          editing: _isEditingMemories,
                                          onRemove: () => _removeMemoryFromTrip(
                                            memories[index],
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                              loading: () => AppStateView(
                                kind: AppStateKind.loading,
                                compact: true,
                                title: l10n.tripMemoriesTitle,
                                message: l10n.commonLoading,
                              ),
                              error: (_, _) => AppStateView(
                                kind: AppStateKind.error,
                                compact: true,
                                title: l10n.commonSomethingWentWrong,
                                message: l10n.commonTryAgainLater,
                                primaryActionLabel: l10n.commonRetry,
                                onPrimaryAction: () => ref.invalidate(
                                  _tripMemoriesProvider(widget.tripId),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            AnimatedSectionReveal(
                              delay: AppMotion.revealDelay4,
                              child: _TripSectionHeader(
                                title: l10n.galleryTitle,
                              ),
                            ),
                            const SizedBox(height: 12),
                            photosAsync.when(
                              data: (tripPhotos) =>
                                  _TripPhotoGrid(photos: tripPhotos),
                              loading: () => const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(AppSpacing.lg),
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                              error: (_, _) => AppStateView(
                                kind: AppStateKind.error,
                                compact: true,
                                title: l10n.commonSomethingWentWrong,
                                message: l10n.commonTryAgainLater,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    loading: () => AppStateView(
                      key: ValueKey('trip-detail-loading'),
                      kind: AppStateKind.loading,
                      title: l10n.tripsLabel,
                      message: l10n.commonLoading,
                    ),
                    error: (_, _) => AppStateView(
                      key: const ValueKey('trip-detail-error'),
                      kind: AppStateKind.error,
                      title: l10n.commonSomethingWentWrong,
                      message: l10n.commonTryAgainLater,
                      primaryActionLabel: l10n.commonRetry,
                      onPrimaryAction: () =>
                          ref.invalidate(tripSummaryProvider(widget.tripId)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripHero extends StatelessWidget {
  final TripSummary trip;
  final List<GalleryPhoto> photos;
  final VoidCallback onOpenCover;
  final VoidCallback onChangeCover;

  const _TripHero({
    required this.trip,
    required this.photos,
    required this.onOpenCover,
    required this.onChangeCover,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasCover =
        trip.coverPhotoPath != null && trip.coverPhotoPath!.isNotEmpty;
    final colors = AppColorTokens.of(context);
    return ClipRRect(
      borderRadius: AppRadius.borderXl,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          border: Border.all(color: colors.outlineSoft),
          borderRadius: AppRadius.borderXl,
        ),
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            SizedBox(
              height: 220,
              width: double.infinity,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: hasCover ? onOpenCover : null,
                  child: hasCover
                      ? Hero(
                          tag: 'trip_cover_${trip.id}',
                          transitionOnUserGestures: true,
                          createRectTween: (begin, end) =>
                              MaterialRectArcTween(begin: begin, end: end),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Image.file(
                              File(trip.coverPhotoPath!),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _placeholder(context),
                            ),
                          ),
                        )
                      : _placeholder(context),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: photos.isEmpty ? null : onChangeCover,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.55),
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white54,
                    ),
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: Text(l10n.tripChangeCover),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    return Container(
      color: AppColorTokens.of(context).surfaceSoft,
      child: Center(
        child: Icon(
          Icons.luggage_rounded,
          size: 42,
          color: AppColorTokens.of(context).iconMuted,
        ),
      ),
    );
  }
}

class _TripTitleCard extends StatelessWidget {
  final TripSummary trip;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onTravelBook;

  const _TripTitleCard({
    required this.trip,
    required this.onRename,
    required this.onDelete,
    required this.onTravelBook,
  });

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trip.title,
            style: AppTypography.editorialPageTitle(
              colors.textPrimary,
            ).copyWith(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.md),
          _TripDateRange(trip: trip),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              PressableScale(
                child: OutlinedButton.icon(
                  onPressed: onTravelBook,
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: Text(l10n.tripCreateBook),
                ),
              ),
              PressableScale(
                child: OutlinedButton.icon(
                  onPressed: onRename,
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: Text(l10n.commonEdit),
                ),
              ),
              PressableScale(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColorTokens.of(context).error,
                  ),
                  label: Text(l10n.commonDelete),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TripDateRange extends StatelessWidget {
  final TripSummary trip;

  const _TripDateRange({required this.trip});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final localizations = MaterialLocalizations.of(context);
    final start = trip.startDate;
    final end = trip.endDate;
    final startText = start == null
        ? context.l10n.tripNoMemories
        : localizations.formatMediumDate(start);
    final endText = end == null
        ? startText
        : localizations.formatMediumDate(end);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.borderLg,
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_month_rounded, color: colors.visited),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.tripDateRange,
                  style: AppTypography.caption(colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: [
                    Expanded(
                      child: _TripDateValue(
                        label: context.l10n.tripDateStart,
                        value: startText,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _TripDateValue(
                        label: context.l10n.tripDateEnd,
                        value: endText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TripDateValue extends StatelessWidget {
  final String label;
  final String value;

  const _TripDateValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.caption(colors.textMuted)),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodySmall(
            colors.textPrimary,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _TripSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final String? iconActionTooltip;
  final IconData? iconActionIcon;
  final VoidCallback? onIconAction;

  const _TripSectionHeader({
    required this.title,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.iconActionTooltip,
    this.iconActionIcon,
    this.onIconAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTypography.sectionTitle(colors.textPrimary),
          ),
        ),
        if (actionLabel != null)
          TextButton.icon(
            onPressed: onAction,
            icon: Icon(actionIcon, size: 18),
            label: Text(actionLabel!),
          ),
        if (iconActionTooltip != null && iconActionIcon != null)
          IconButton(
            tooltip: iconActionTooltip,
            onPressed: onIconAction,
            icon: Icon(iconActionIcon, size: 20),
          ),
      ],
    );
  }
}

class _TripPhotoGrid extends StatelessWidget {
  final List<GalleryPhoto> photos;

  const _TripPhotoGrid({required this.photos});

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return AppStateView(
        kind: AppStateKind.empty,
        compact: true,
        title: context.l10n.tripNoPhotos,
        message: context.l10n.tripNoMemories,
      );
    }
    final photoIds = photos.map((photo) => photo.photoId).join(',');
    return LayoutBuilder(
      builder: (context, constraints) {
        final rows = buildGalleryJustifiedRows(
          aspectRatios: photos.map((photo) => photo.aspectRatio).toList(),
          availableWidth: constraints.maxWidth,
        );
        return Column(
          children: [
            for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (
                    var cellIndex = 0;
                    cellIndex < rows[rowIndex].cells.length;
                    cellIndex++
                  ) ...[
                    if (cellIndex > 0)
                      const SizedBox(
                        width: GalleryJustifiedLayoutTokens.spacing,
                      ),
                    _TripPhotoTile(
                      photo: photos[rows[rowIndex].cells[cellIndex].index],
                      photoIds: photoIds,
                      width: rows[rowIndex].cells[cellIndex].width,
                      height: rows[rowIndex].height,
                    ),
                  ],
                ],
              ),
              if (rowIndex < rows.length - 1)
                const SizedBox(height: GalleryJustifiedLayoutTokens.spacing),
            ],
          ],
        );
      },
    );
  }
}

class _TripPhotoTile extends StatelessWidget {
  final GalleryPhoto photo;
  final String photoIds;
  final double width;
  final double height;

  const _TripPhotoTile({
    required this.photo,
    required this.photoIds,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: PressableScale(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.push(
              Uri(
                path: '/gallery/view',
                queryParameters: {
                  'photoId': photo.photoId,
                  'photoIds': photoIds,
                },
              ).toString(),
            ),
            borderRadius: AppRadius.borderMd,
            child: ClipRRect(
              borderRadius: AppRadius.borderMd,
              child: Image.file(
                File(photo.thumbnailPath ?? photo.localPath),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: AppColorTokens.of(context).surfaceSoft,
                  child: const Icon(Icons.photo_outlined),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TripMemoryPicker extends StatelessWidget {
  final List<FeedMemory> memories;

  const _TripMemoryPicker({required this.memories});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tripChooseMemory,
              style: AppTypography.sectionTitle(colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.tripChooseMemorySubtitle,
              style: AppTypography.bodySmall(colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            if (memories.isEmpty)
              AppStateView(
                kind: AppStateKind.empty,
                compact: true,
                title: l10n.tripNoAvailableMemories,
                message: l10n.tripNoAvailableMemoriesSubtitle,
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: memories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final memory = memories[index];
                    final title = memory.title?.trim().isNotEmpty == true
                        ? memory.title!.trim()
                        : memory.poiName?.trim().isNotEmpty == true
                        ? memory.poiName!.trim()
                        : l10n.quickAddDefaultTitle;
                    final subtitle = [
                      LocaleFormatters.shortDate(context, memory.entryDateTime),
                      if (memory.tripTitle?.trim().isNotEmpty == true)
                        memory.tripTitle!.trim(),
                    ].join(' · ');
                    return Material(
                      color: colors.surfaceSoft,
                      borderRadius: AppRadius.borderMd,
                      child: ListTile(
                        onTap: () => Navigator.pop(context, memory),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.borderMd,
                        ),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child:
                              (memory.firstThumbnailPath ??
                                          memory.firstPhotoPath)
                                      ?.trim()
                                      .isNotEmpty ==
                                  true
                              ? Image.file(
                                  File(
                                    memory.firstThumbnailPath ??
                                        memory.firstPhotoPath!,
                                  ),
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const SizedBox(
                                    width: 52,
                                    height: 52,
                                    child: Icon(Icons.photo_outlined),
                                  ),
                                )
                              : const SizedBox(
                                  width: 52,
                                  height: 52,
                                  child: Icon(Icons.auto_stories_outlined),
                                ),
                        ),
                        title: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.add_circle_outline_rounded),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TripCoverPicker extends StatelessWidget {
  final List<GalleryPhoto> photos;
  final String? selectedPath;

  const _TripCoverPicker({required this.photos, required this.selectedPath});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return FractionallySizedBox(
      heightFactor: 0.82,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.tripCoverPickerTitle,
                style: AppTypography.sectionTitle(colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.l10n.tripCoverPickerSubtitle,
                style: AppTypography.bodySmall(colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              if (photos.isEmpty)
                Text(
                  context.l10n.tripNoPhotos,
                  style: AppTypography.body(colors.textSecondary),
                )
              else
                Expanded(
                  child: GridView.builder(
                    primary: false,
                    itemCount: photos.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: AppSpacing.xs,
                          mainAxisSpacing: AppSpacing.xs,
                        ),
                    itemBuilder: (context, index) {
                      final photo = photos[index];
                      final selected = photo.localPath == selectedPath;
                      return InkWell(
                        onTap: () => Navigator.pop(context, photo),
                        borderRadius: AppRadius.borderMd,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: AppRadius.borderMd,
                              child: Image.file(
                                File(photo.thumbnailPath ?? photo.localPath),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => ColoredBox(
                                  color: colors.surfaceSoft,
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: colors.iconMuted,
                                  ),
                                ),
                              ),
                            ),
                            if (selected)
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: colors.visited,
                                    width: 3,
                                  ),
                                  borderRadius: AppRadius.borderMd,
                                ),
                                child: const Align(
                                  alignment: Alignment.topRight,
                                  child: Padding(
                                    padding: EdgeInsets.all(6),
                                    child: Icon(Icons.check_circle_rounded),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripStatsCard extends StatelessWidget {
  final TripSummary trip;

  const _TripStatsCard({required this.trip});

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.tripSummary,
            style: AppTypography.sectionTitle(colors.textPrimary),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _StatTile(
                    icon: Icons.auto_stories_rounded,
                    label: l10n.statsMemoriesCount,
                    value: '${trip.memoryCount}',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatTile(
                    icon: Icons.photo_library_rounded,
                    label: l10n.statsPhotosCount,
                    value: '${trip.photoCount}',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatTile(
                    icon: Icons.place_rounded,
                    label: l10n.statsPlacesCount,
                    value: '${trip.placeCount}',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colors.visited),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            height: 18,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TripMemoryCard extends StatelessWidget {
  final FeedMemory memory;
  final bool editing;
  final VoidCallback onRemove;

  const _TripMemoryCard({
    required this.memory,
    required this.editing,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final date = LocaleFormatters.shortDate(context, memory.entryDateTime);
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PressableScale(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: editing
                ? null
                : () async {
                    final coverPath =
                        memory.firstPhotoPath ?? memory.firstThumbnailPath;
                    unawaited(
                      precacheMemoryDetailCover(
                        context,
                        path: coverPath,
                        aspectRatio: memory.firstPhotoAspectRatio,
                      ),
                    );
                    await context.push(
                      '/memory/${Uri.encodeComponent(memory.id)}?origin=trip',
                      extra: MemoryDetailRouteArgs(
                        coverPath: coverPath,
                        coverAspectRatio: memory.firstPhotoAspectRatio,
                      ),
                    );
                  },
            borderRadius: BorderRadius.circular(18),
            child: Ink(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.outlineSoft),
              ),
              child: Row(
                children: [
                  Hero(
                    tag: memoryCoverHeroTag(memory.id, origin: 'trip'),
                    createRectTween: memoryCoverRectTween,
                    flightShuttleBuilder: memoryCoverFlightShuttleBuilder,
                    transitionOnUserGestures: true,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 74,
                        height: 74,
                        child: memory.firstThumbnailPath != null
                            ? Image.file(
                                File(memory.firstThumbnailPath!),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _placeholder(context),
                              )
                            : _placeholder(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          memory.displayTitleOr(
                            context.l10n.quickAddDefaultTitle,
                          ),
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (_localizedLocation(context).isNotEmpty)
                          Text(
                            _localizedLocation(context),
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: 8),
                        Text(
                          date,
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (editing)
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).deleteButtonTooltip,
                      onPressed: onRemove,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.error,
                      ),
                    )
                  else
                    DirectionalChevronIcon(
                      rounded: true,
                      color: colors.textMuted,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    return Container(
      color: AppColorTokens.of(context).surfaceSoft,
      child: Icon(
        Icons.photo_outlined,
        color: AppColorTokens.of(context).iconMuted,
      ),
    );
  }

  String _localizedLocation(BuildContext context) {
    final country = memory.countryId == null
        ? memory.countryName
        : localizedCountryDisplayNames[Localizations.localeOf(
                context,
              ).languageCode]?[memory.countryId!] ??
              localizedCountryDisplayNames['en']?[memory.countryId!] ??
              memory.countryName;
    return [
      memory.placeName,
      country,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(', ');
  }
}
