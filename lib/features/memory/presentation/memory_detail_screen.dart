import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../core/widgets/app_supporting_content.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../core/services/stat_drilldown_service.dart';
import '../../../core/operations/reversible_operation.dart';
import '../application/memory_reversibility_service.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/app_aspect_media.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/memory_hero.dart';
import '../../../l10n/app_localizations.dart';
import 'create_flow_ui.dart';
import '../../poi/presentation/poi_ui.dart';

final _memoryDetailProvider = StreamProvider.autoDispose
    .family<MemoryDetailData?, String>((ref, memoryId) {
      ref.watch(userGeoRevisionProvider);
      return ref
          .watch(statDrilldownServiceProvider)
          .watchMemoryDetail(memoryId);
    });

class MemoryDetailRouteArgs {
  final String? coverPath;
  final double? coverAspectRatio;

  const MemoryDetailRouteArgs({this.coverPath, this.coverAspectRatio});
}

class MemoryDetailScreen extends ConsumerWidget {
  final String memoryId;
  final String heroOrigin;
  final MemoryDetailRouteArgs? preview;

  const MemoryDetailScreen({
    super.key,
    required this.memoryId,
    this.heroOrigin = 'direct',
    this.preview,
  });

  Future<void> _deleteMemory(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.memoryMoveToTrashTitle),
        content: Text(l10n.memoryDeleteWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: colors.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.commonMoveToTrash),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final result = await ref
        .read(memoryReversibilityServiceProvider)
        .moveMemoryToTrash(memoryId);
    if (!context.mounted) return;
    if (result is OperationSuccess<TrashedMemory>) {
      ref.invalidate(_memoryDetailProvider(memoryId));
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: l10n.memoryMovedToTrash,
        actionLabel: l10n.commonUndo,
        onAction: () async {
          final restored = await ref
              .read(memoryReversibilityServiceProvider)
              .restoreMemory(result.value.trashEntryId);
          if (restored is! OperationSuccess<String>) {
            if (!context.mounted) return;
            AppFeedback.showStatus(
              context,
              kind: AppFeedbackKind.error,
              title: l10n.memoryRestoreFailed,
            );
          }
        },
      );
      if (context.canPop()) context.pop();
      return;
    }
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.error,
      title: l10n.memoryDeleteFailed,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memoryAsync = ref.watch(_memoryDetailProvider(memoryId));
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppContentFrame(
        role: AppContentRole.wideDetail,
        child: SafeArea(
          child: Column(
            children: [
              AppScreenHeader(
                family: AppScreenHeaderFamily.child,
                contentRole: AppContentRole.wideDetail,
                title: l10n.drilldownMemoryDetailsTitle,
                leading: const AppRouteLeadingButton(
                  fallbackLocation: '/memories',
                ),
                trailing: memoryAsync.maybeWhen<Widget?>(
                  data: (memory) {
                    if (memory == null) return null;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EditorialIconButton(
                          tooltip: l10n.commonDelete,
                          icon: Icons.delete_outline_rounded,
                          onPressed: () => _deleteMemory(context, ref),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        EditorialIconButton(
                          tooltip: l10n.commonEdit,
                          icon: Icons.edit_rounded,
                          variant: EditorialIconButtonVariant.strong,
                          onPressed: () async {
                            final updated = await context.push<bool>(
                              '/memory/${Uri.encodeComponent(memory.memoryId)}/edit',
                            );
                            if (updated == true) {
                              ref.invalidate(_memoryDetailProvider(memoryId));
                            }
                          },
                        ),
                      ],
                    );
                  },
                  orElse: () => null,
                ),
              ),
              Expanded(
                child: _MemoryDetailStateTransition(
                  animate: preview == null,
                  child: memoryAsync.when(
                    data: (memory) {
                      if (memory == null) {
                        return CreateFlowStateCard(
                          key: const ValueKey('memory-detail-empty'),
                          icon: Icons.auto_stories_outlined,
                          title: l10n.memoryDetailNotFound,
                          subtitle: l10n.memoryDetailUnavailableSubtitle,
                          fillHeight: true,
                        );
                      }

                      final locale = Localizations.localeOf(context);
                      final localizedContent = ref.read(
                        localizedContentServiceProvider,
                      );
                      final formattedDate = LocaleFormatters.longDate(
                        context,
                        memory.entryDateTime,
                      );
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
                                .maybeWhen(
                                  data: (value) => value,
                                  orElse: () => memory.poiName,
                                );
                      final localizedPlaceName =
                          memory.placeId == null || memory.placeName == null
                          ? memory.placeName
                          : ref
                                .watch(
                                  localizedPlaceNameByIdProvider((
                                    placeId: memory.placeId!,
                                    fallbackName: memory.placeName!,
                                    languageCode: locale.languageCode,
                                  )),
                                )
                                .maybeWhen(
                                  data: (value) => value,
                                  orElse: () => memory.placeName,
                                );
                      final poiTitle = localizedPoiName?.trim();
                      final memoryTitle = memory.title?.trim();
                      final hasMemoryTitle = memoryTitle?.isNotEmpty == true;
                      final hasPoiTitle = poiTitle?.isNotEmpty == true;
                      final displayTitle = hasMemoryTitle
                          ? memoryTitle!
                          : (hasPoiTitle
                                ? poiTitle!
                                : l10n.quickAddDefaultTitle);
                      final showSeparatePoiTitle =
                          hasMemoryTitle &&
                          hasPoiTitle &&
                          poiTitle != displayTitle;
                      final poiType = memory.poiType?.trim();
                      final locationLabel = localizedContent.locationLabel(
                        placeName: localizedPlaceName,
                        countryId: memory.countryId,
                        countryName: memory.countryName,
                        locale: locale,
                      );
                      final memoryPhotoIds = <String>[
                        for (final memoryPhoto in memory.photos)
                          if (memoryPhoto.photoId.trim().isNotEmpty)
                            memoryPhoto.photoId,
                      ];
                      void openGalleryViewer(MemoryDetailPhoto photo) {
                        context.push(
                          Uri(
                            path: '/gallery/view',
                            queryParameters: {
                              'photoId': photo.photoId,
                              if (memoryPhotoIds.isNotEmpty)
                                'photoIds': memoryPhotoIds.join(','),
                            },
                          ).toString(),
                        );
                      }

                      return RefreshIndicator(
                        key: const ValueKey('memory-detail-data'),
                        onRefresh: () {
                          ref.invalidate(_memoryDetailProvider(memoryId));
                          return ref.read(
                            _memoryDetailProvider(memoryId).future,
                          );
                        },
                        color: colors.accentWarm,
                        child: ListView(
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
                          children: [
                            if (memory.photos.isNotEmpty) ...[
                              _MemoryHeroPhoto(
                                heroTag: memoryCoverHeroTag(
                                  memory.memoryId,
                                  origin: heroOrigin,
                                ),
                                photo: memory.photos.first,
                                guardArrival: preview != null,
                                onTap: () =>
                                    openGalleryViewer(memory.photos.first),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ] else ...[
                              AnimatedSectionReveal(
                                child: CreateFlowPhotoPlaceholder(
                                  height: 168,
                                  label: l10n.drilldownPhotosTitle,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            AppSupportingContent(
                              primary: AnimatedSectionReveal(
                                delay: AppMotion.revealDelay1,
                                child: EditorialCard(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        formattedDate,
                                        style: AppTypography.bodySmall(
                                          colors.textSecondary,
                                        ).copyWith(fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.sm,
                                          ),
                                          onTap:
                                              hasMemoryTitle ||
                                                  memory.poiId == null
                                              ? null
                                              : () => context.push(
                                                  '/poi/${Uri.encodeComponent(memory.poiId!)}',
                                                ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: AppSpacing.xxs,
                                            ),
                                            child: Text(
                                              displayTitle,
                                              key: const Key(
                                                'memory-detail-memory-title',
                                              ),
                                              style: AppTypography.sectionTitle(
                                                colors.textPrimary,
                                              ).copyWith(fontSize: 26),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (showSeparatePoiTitle) ...[
                                        const SizedBox(height: AppSpacing.xs),
                                        Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.sm,
                                            ),
                                            onTap: memory.poiId == null
                                                ? null
                                                : () => context.push(
                                                    '/poi/${Uri.encodeComponent(memory.poiId!)}',
                                                  ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: AppSpacing.xxs,
                                                  ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.location_on_outlined,
                                                    size: 18,
                                                    color: colors.accentWarm,
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.xxs,
                                                  ),
                                                  Flexible(
                                                    child: Text(
                                                      poiTitle!,
                                                      key: const Key(
                                                        'memory-detail-poi-title',
                                                      ),
                                                      style:
                                                          AppTypography.body(
                                                            colors
                                                                .textSecondary,
                                                          ).copyWith(
                                                            fontSize: 17,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (locationLabel.isNotEmpty) ...[
                                        const SizedBox(height: AppSpacing.xxs),
                                        Text(
                                          locationLabel,
                                          style:
                                              AppTypography.body(
                                                colors.textSecondary,
                                              ).copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.lg),
                                      _DetailSection(
                                        title: l10n.memoryDetailNotesSection,
                                        child: Text(
                                          memory.note?.trim().isNotEmpty == true
                                              ? memory.note!.trim()
                                              : l10n.drilldownStoryFallback,
                                          style: AppTypography.body(
                                            colors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      if (memory.tripId != null &&
                                          memory.tripTitle?.trim().isNotEmpty ==
                                              true) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        Align(
                                          alignment:
                                              AlignmentDirectional.centerStart,
                                          child: CreateFlowPill(
                                            label: memory.tripTitle!.trim(),
                                            icon: Icons.luggage_rounded,
                                            accentColor: colors.planned,
                                            onTap: () => context.push(
                                              '/trip/${Uri.encodeComponent(memory.tripId!)}',
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (memory.rating != null &&
                                          memory.rating! > 0) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        Wrap(
                                          spacing: AppSpacing.xs,
                                          runSpacing: AppSpacing.xs,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              l10n.memoryDetailRating,
                                              style:
                                                  AppTypography.body(
                                                    colors.textPrimary,
                                                  ).copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: List.generate(
                                                5,
                                                (index) => Icon(
                                                  index < memory.rating!
                                                      ? Icons.star_rounded
                                                      : Icons
                                                            .star_border_rounded,
                                                  color: colors.wishlist,
                                                  size: 28,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                      if (poiType?.isNotEmpty == true) ...[
                                        const SizedBox(height: AppSpacing.lg),
                                        PoiPill(
                                          icon: poiTypeIcon(poiType!),
                                          label: l10n.poiTypeLabel(poiType),
                                          color: poiTypeColor(context, poiType),
                                          filled: true,
                                          large: true,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              supporting: memory.photos.isEmpty
                                  ? null
                                  : AnimatedSectionReveal(
                                      delay: AppMotion.revealDelay2,
                                      child: CreateFlowSectionCard(
                                        icon: Icons.photo_library_rounded,
                                        title: l10n.addMemoryPhotos,
                                        child: LayoutBuilder(
                                          builder: (context, constraints) {
                                            final columns =
                                                ((constraints.maxWidth + 8) /
                                                        176)
                                                    .floor()
                                                    .clamp(1, 20);
                                            final extent =
                                                ((constraints.maxWidth -
                                                            (columns - 1) * 8) /
                                                        columns)
                                                    .clamp(0.0, 220.0);
                                            return Wrap(
                                              spacing: AppSpacing.sm,
                                              runSpacing: AppSpacing.sm,
                                              children: [
                                                for (
                                                  var index = 0;
                                                  index < memory.photos.length;
                                                  index++
                                                )
                                                  _MemoryPhotoThumb(
                                                    extent: extent,
                                                    photo: memory.photos[index],
                                                    onTap: () =>
                                                        openGalleryViewer(
                                                          memory.photos[index],
                                                        ),
                                                  ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      );
                    },
                    loading: () => preview == null
                        ? AppStateView(
                            key: const ValueKey('memory-detail-loading'),
                            kind: AppStateKind.loading,
                            title: l10n.commonLoading,
                            message: l10n.drilldownMemoryDetailsTitle,
                          )
                        : _MemoryDetailLoadingPreview(
                            heroTag: memoryCoverHeroTag(
                              memoryId,
                              origin: heroOrigin,
                            ),
                            coverPath: preview!.coverPath,
                            coverAspectRatio: preview!.coverAspectRatio,
                          ),
                    error: (error, _) => AppStateView(
                      key: const ValueKey('memory-detail-error'),
                      kind: AppStateKind.error,
                      title: l10n.commonSomethingWentWrong,
                      message: l10n.commonTryAgainLater,
                      primaryActionLabel: l10n.commonRetry,
                      onPrimaryAction: () =>
                          ref.invalidate(_memoryDetailProvider(memoryId)),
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

class _MemoryDetailStateTransition extends StatelessWidget {
  final bool animate;
  final Widget child;

  const _MemoryDetailStateTransition({
    required this.animate,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    // During a shared-element handoff an AnimatedSwitcher, even with a zero
    // duration, may retain the old loading subtree for a frame while mounting
    // the loaded subtree. Both contain the same Hero tag. Reconcile the state
    // directly for handoffs so the route can never own two endpoints at once.
    if (!animate) return child;
    return MotionFadeSwitcher(duration: MotionDurations.card, child: child);
  }
}

class _MemoryDetailLoadingPreview extends StatelessWidget {
  final String heroTag;
  final String? coverPath;
  final double? coverAspectRatio;

  const _MemoryDetailLoadingPreview({
    required this.heroTag,
    required this.coverPath,
    required this.coverAspectRatio,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final path = coverPath?.trim();
    return ListView(
      key: const ValueKey('memory-detail-loading-preview'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        HeroMode(
          enabled: true,
          child: Hero(
            tag: heroTag,
            createRectTween: memoryCoverRectTween,
            flightShuttleBuilder: memoryCoverFlightShuttleBuilder,
            transitionOnUserGestures: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: path != null && path.isNotEmpty
                  ? AppLocalAspectMedia(
                      imagePath: path,
                      measurementPath: path,
                      knownAspectRatio: coverAspectRatio,
                      maxHeight: (MediaQuery.sizeOf(context).height * .55)
                          .clamp(
                            0.0,
                            context.adaptiveCapabilities.isShortWindow
                                ? 420.0
                                : 500.0,
                          ),
                      errorBuilder: (_, _, _) => _placeholder(colors),
                    )
                  : _placeholder(colors),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        LinearProgressIndicator(
          minHeight: 2,
          color: colors.accentWarm,
          backgroundColor: Colors.transparent,
        ),
      ],
    );
  }

  Widget _placeholder(AppColorTokens colors) {
    return Container(
      height: 240,
      color: colors.surfaceSoft,
      alignment: Alignment.center,
      child: Icon(Icons.photo_outlined, color: colors.iconMuted, size: 34),
    );
  }
}

class _MemoryHeroPhoto extends StatelessWidget {
  final String heroTag;
  final MemoryDetailPhoto photo;
  final bool guardArrival;
  final VoidCallback onTap;

  const _MemoryHeroPhoto({
    required this.heroTag,
    required this.photo,
    required this.guardArrival,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final hero = HeroMode(
      enabled: true,
      child: Hero(
        tag: heroTag,
        createRectTween: memoryCoverRectTween,
        flightShuttleBuilder: memoryCoverFlightShuttleBuilder,
        transitionOnUserGestures: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AppLocalAspectMedia(
            imagePath: photo.localPath,
            measurementPath: photo.localPath,
            knownAspectRatio: photo.aspectRatio,
            maxHeight: (MediaQuery.sizeOf(context).height * .55).clamp(
              0.0,
              context.adaptiveCapabilities.isShortWindow ? 420.0 : 500.0,
            ),
            errorBuilder: (_, _, _) => Container(
              height: 240,
              color: colors.surfaceSoft,
              alignment: Alignment.center,
              child: Icon(
                Icons.photo_outlined,
                color: colors.iconMuted,
                size: 34,
              ),
            ),
          ),
        ),
      ),
    );

    return PressableScale(
      pressedScale: 0.985,
      pressedOpacity: 0.9,
      child: Stack(
        children: [
          GestureDetector(
            onTap: onTap,
            child: guardArrival ? MemoryHeroArrivalGuard(child: hero) : hero,
          ),
        ],
      ),
    );
  }
}

class _MemoryPhotoThumb extends StatelessWidget {
  final double extent;
  final MemoryDetailPhoto photo;
  final VoidCallback onTap;

  const _MemoryPhotoThumb({
    required this.photo,
    required this.onTap,
    required this.extent,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return SizedBox(
      width: extent,
      child: PressableScale(
        pressedScale: 0.97,
        pressedOpacity: 0.88,
        child: Stack(
          children: [
            GestureDetector(
              onTap: onTap,
              child: Hero(
                tag: 'photo_${photo.photoId}',
                transitionOnUserGestures: true,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AppLocalAspectMedia(
                    imagePath: photo.thumbnailPath ?? photo.localPath,
                    measurementPath: photo.localPath,
                    knownAspectRatio: photo.aspectRatio,
                    maxHeight: 220,
                    maxWidth: extent,
                    errorBuilder: (_, _, _) => Container(
                      width: extent,
                      height: extent,
                      color: colors.surfaceSoft,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.photo_outlined,
                        color: colors.iconMuted,
                      ),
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
}

class _DetailSection extends StatelessWidget {
  final String title;
  final Widget child;

  const _DetailSection({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.cardTitle(colors.textPrimary)),
        const SizedBox(height: AppSpacing.sm),
        child,
      ],
    );
  }
}
