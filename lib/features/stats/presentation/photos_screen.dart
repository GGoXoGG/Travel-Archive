import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/travel_book_providers.dart';
import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../core/services/stat_drilldown_service.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../gallery/presentation/gallery_justified_layout.dart';

final _photosProvider = StreamProvider.autoDispose<List<PhotoGalleryItem>>((
  ref,
) async* {
  ref.watch(userGeoRevisionProvider);
  final metricsService = ref.watch(travelBookPhotoMetricsServiceProvider);
  await for (final photos
      in ref.watch(statDrilldownServiceProvider).watchPhotos()) {
    final missing = photos
        .where((photo) => photo.width == null || photo.height == null)
        .toList(growable: false);
    if (missing.isEmpty) {
      yield photos;
      continue;
    }
    final metrics = await metricsService.ensureMetrics(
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
    yield photos
        .map((photo) {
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
  }
});

class PhotosScreen extends ConsumerWidget {
  const PhotosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photosAsync = ref.watch(_photosProvider);
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: AppColorTokens.of(context).appBackground,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenHeader(
              family: AppScreenHeaderFamily.child,
              title: l10n.drilldownPhotosTitle,
              leading: const AppRouteLeadingButton(),
            ),
            Expanded(
              child: MotionFadeSwitcher(
                child: photosAsync.when(
                  data: (photos) {
                    if (photos.isEmpty) {
                      return _PhotosEmptyState(
                        key: const ValueKey('photos-empty'),
                        title: l10n.galleryEmptyTitle,
                        subtitle: l10n.galleryEmptySubtitle,
                      );
                    }

                    return RefreshIndicator(
                      key: const ValueKey('photos-data'),
                      onRefresh: () {
                        ref.invalidate(_photosProvider);
                        return ref.read(_photosProvider.future);
                      },
                      color: AppColorTokens.of(context).visited,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final rows = buildGalleryJustifiedRows(
                            aspectRatios: photos
                                .map((photo) => photo.aspectRatio)
                                .toList(growable: false),
                            availableWidth: constraints.maxWidth - 32,
                            targetRowHeight: 190,
                            spacing: 12,
                          );
                          return ListView.separated(
                            padding: const EdgeInsets.all(16),
                            physics: appAdaptiveScrollPhysics(
                              context,
                              parent: const AlwaysScrollableScrollPhysics(),
                            ),
                            itemCount: rows.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, rowIndex) {
                              final row = rows[rowIndex];
                              return SizedBox(
                                height: row.height,
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (
                                      var cellIndex = 0;
                                      cellIndex < row.cells.length;
                                      cellIndex++
                                    ) ...[
                                      if (cellIndex > 0)
                                        const SizedBox(width: 12),
                                      SizedBox(
                                        key: ValueKey(
                                          'stats-photo-${photos[row.cells[cellIndex].index].photoId}',
                                        ),
                                        width: row.cells[cellIndex].width,
                                        child: StaggeredRevealItem(
                                          index: row.cells[cellIndex].index,
                                          child: _PhotoTile(
                                            item:
                                                photos[row
                                                    .cells[cellIndex]
                                                    .index],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                  loading: () => AppStateView(
                    key: ValueKey('photos-loading'),
                    kind: AppStateKind.loading,
                    title: l10n.drilldownPhotosTitle,
                    message: l10n.commonLoading,
                  ),
                  error: (_, _) => AppStateView(
                    key: const ValueKey('photos-error'),
                    kind: AppStateKind.error,
                    title: l10n.galleryLoadMoreFailed,
                    message: l10n.commonTryAgainLater,
                    primaryActionLabel: l10n.commonRetry,
                    onPrimaryAction: () => ref.invalidate(_photosProvider),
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

class _PhotoTile extends StatelessWidget {
  final PhotoGalleryItem item;

  const _PhotoTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final formattedDate = DateFormat.yMMMd(locale).format(item.memoryDate);

    return PressableScale.builder(
      pressedScale: 0.97,
      builder: (context, pressed) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () =>
              context.push('/memory/${Uri.encodeComponent(item.memoryId)}'),
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: MotionDurations.tap,
            curve: MotionCurves.tap,
            decoration: BoxDecoration(
              color: AppColorTokens.of(context).surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColorTokens.of(context).outlineStrong,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: pressed ? 0.32 : 0.18),
                  blurRadius: pressed ? 18 : 10,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(item.thumbnailPath ?? item.localPath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColorTokens.of(context).surfaceSoft,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.photo_outlined,
                        color: AppColorTokens.of(context).textMuted,
                        size: 30,
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.02),
                          Colors.black.withValues(alpha: 0.18),
                          Colors.black.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.displayTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (item.locationLabel.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          formattedDate,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotosEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;

  const _PhotosEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      kind: AppStateKind.empty,
      icon: Icons.photo_library_outlined,
      title: title,
      message: subtitle,
    );
  }
}
