import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../core/poi/poi_category_presentation.dart';
import '../../../core/poi_content/poi_content_models.dart';
import '../../../core/poi_content/poi_content_request_session.dart';
import '../../../core/poi_content/poi_media_disk_cache.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/memory_hero.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../gallery/presentation/gallery_viewer_contract.dart';

class PoiBackground extends StatelessWidget {
  final Widget child;

  const PoiBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.appBackgroundAlt, colors.appBackground],
        ),
      ),
      child: child,
    );
  }
}

class PoiHeroCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String typeLabel;
  final String? sourceLabel;
  final IconData typeIcon;
  final Color typeColor;
  final String? heroImageUrl;
  final Object? heroTag;
  final VoidCallback? onBack;
  final VoidCallback? onShowMap;
  final VoidCallback? onDelete;

  const PoiHeroCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.typeLabel,
    this.sourceLabel,
    required this.typeIcon,
    required this.typeColor,
    this.heroImageUrl,
    this.heroTag,
    this.onBack,
    this.onShowMap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return AnimatedSectionReveal(
      child: EditorialCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (onBack != null) ...[
                  EditorialIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: onBack,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          PoiPill(
                            icon: typeIcon,
                            label: typeLabel,
                            color: typeColor,
                            filled: true,
                            large: true,
                          ),
                          if (sourceLabel?.trim().isNotEmpty == true)
                            PoiPill(
                              icon: Icons.public_rounded,
                              label: sourceLabel!,
                              color: colors.planned,
                              large: true,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        title,
                        maxLines: 5,
                        overflow: TextOverflow.visible,
                        style: AppTypography.placeTitle(colors.textPrimary),
                      ),
                      if (subtitle?.trim().isNotEmpty == true) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          subtitle!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body(colors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onShowMap != null || onDelete != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onShowMap != null)
                        EditorialIconButton(
                          icon: Icons.map_outlined,
                          tooltip: context.l10n.a11yShowOnMap,
                          onPressed: onShowMap,
                        ),
                      if (onDelete != null) ...[
                        if (onShowMap != null)
                          const SizedBox(width: AppSpacing.xxs),
                        EditorialIconButton(
                          icon: Icons.delete_outline_rounded,
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).deleteButtonTooltip,
                          onPressed: onDelete,
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact, thumbnail-sized visual shared by the City map source card and
/// POI detail hero. Keeping both endpoints on the same cached image/fallback
/// avoids a photo-to-icon pop while never decoding a full-resolution image as
/// a transition source.
class PoiMotionVisual extends StatelessWidget {
  final String? imageUrl;
  final IconData icon;
  final Color color;
  final double size;

  const PoiMotionVisual({
    super.key,
    required this.imageUrl,
    required this.icon,
    required this.color,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final url = imageUrl?.trim();
    // Keep the icon fallback pixel-identical to the pre-motion detail badge.
    // This is also the source visual for POIs without an approved thumbnail.
    if (url == null || url.isEmpty) {
      return PoiIconBadge(icon: icon, color: color, size: size);
    }

    return SizedBox.square(
      dimension: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          size >= 52 ? AppRadius.xl : AppRadius.lg,
        ),
        child: Image.network(
          url,
          fit: BoxFit.cover,
          cacheWidth: (size * 4).round(),
          cacheHeight: (size * 4).round(),
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) =>
              PoiIconBadge(icon: icon, color: color, size: size),
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : ColoredBox(color: colors.surfaceSoft),
        ),
      ),
    );
  }
}

class PoiSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;

  const PoiSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
    this.accentColor,
    this.padding = AppSpacing.cardPadding,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = accentColor ?? colors.accentWarm;
    return EditorialCard(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            // Section labels should sit on the visual centerline of their
            // 40px badge, not hug the badge's top edge.
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              PoiIconBadge(icon: icon, color: accent, size: 40),
              const SizedBox(width: AppSpacing.sm),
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
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class PoiStatusChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  const PoiStatusChip({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: PressableScale(
        enabled: onTap != null,
        pressedScale: 0.96,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: onTap,
            child: AnimatedContainer(
              duration: MotionDurations.card,
              curve: MotionCurves.entrance,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              decoration: BoxDecoration(
                color: selected
                    ? color.withValues(alpha: 0.16)
                    : colors.surfaceSoft.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: selected
                      ? color.withValues(alpha: 0.46)
                      : colors.outlineSoft,
                  width: selected ? 1.4 : 1,
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 16,
                      color: selected ? color : colors.iconMuted,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(
                      label,
                      maxLines: 1,
                      style: AppTypography.buttonLabel(
                        selected ? color : colors.textSecondary,
                      ).copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PoiMemoryCard extends StatelessWidget {
  final String? photoPath;
  final String dateLabel;
  final String? title;
  final String? note;
  final int? rating;
  final String? photosLabel;
  final Object? heroTag;
  final VoidCallback onTap;

  const PoiMemoryCard({
    super.key,
    required this.dateLabel,
    required this.onTap,
    this.photoPath,
    this.title,
    this.note,
    this.rating,
    this.photosLabel,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return EditorialCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (photoPath != null)
              Hero(
                tag: heroTag ?? photoPath!,
                createRectTween: memoryCoverRectTween,
                flightShuttleBuilder: memoryCoverFlightShuttleBuilder,
                transitionOnUserGestures: true,
                child: PoiAdaptiveMemoryPhoto(
                  path: photoPath!,
                  errorBuilder: (_, _, _) => PoiPhotoPlaceholder(
                    label: context.l10n.poiPhotoUnavailable,
                    icon: Icons.broken_image_rounded,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PoiPill(
                        icon: Icons.schedule_rounded,
                        label: dateLabel,
                        color: colors.planned,
                      ),
                      const Spacer(),
                      if (rating != null && rating! > 0)
                        Row(
                          children: List.generate(
                            5,
                            (index) => Icon(
                              index < rating!
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 15,
                              color: index < rating!
                                  ? colors.wishlist
                                  : colors.iconMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (photosLabel != null &&
                      photosLabel!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    PoiPill(
                      icon: Icons.photo_library_rounded,
                      label: photosLabel!,
                      color: colors.accentWarm,
                    ),
                  ],
                  if (title != null && title!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      title!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle(colors.textPrimary),
                    ),
                  ],
                  if (note != null && note!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      note!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bounded geometry for a POI memory cover. Common source ratios are retained;
/// only extreme portraits and panoramas receive a controlled crop.
abstract final class PoiMemoryPhotoGeometry {
  static const double fallbackAspectRatio = 16 / 9;
  static const double minAspectRatio = 0.9;
  static const double maxAspectRatio = 2.1;
  static const double minHeight = 176;
  static const double maxHeight = 320;

  static double boundedAspectRatio({required int width, required int height}) {
    if (width <= 0 || height <= 0) return fallbackAspectRatio;
    return (width / height).clamp(minAspectRatio, maxAspectRatio).toDouble();
  }

  static double frameHeight({
    required double availableWidth,
    required double sourceAspectRatio,
  }) {
    if (!availableWidth.isFinite || availableWidth <= 0) return minHeight;
    final ratio = sourceAspectRatio.isFinite && sourceAspectRatio > 0
        ? sourceAspectRatio.clamp(minAspectRatio, maxAspectRatio).toDouble()
        : fallbackAspectRatio;
    return (availableWidth / ratio).clamp(minHeight, maxHeight).toDouble();
  }
}

/// Resolves the local image dimensions once and lets the card grow for a
/// portrait or square image instead of forcing every cover into 152 px.
class PoiAdaptiveMemoryPhoto extends StatefulWidget {
  final String path;
  final Widget Function(BuildContext context, Object error, StackTrace? stack)?
  errorBuilder;

  const PoiAdaptiveMemoryPhoto({
    super.key,
    required this.path,
    this.errorBuilder,
  });

  @override
  State<PoiAdaptiveMemoryPhoto> createState() => _PoiAdaptiveMemoryPhotoState();
}

class _PoiAdaptiveMemoryPhotoState extends State<PoiAdaptiveMemoryPhoto> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  double _aspectRatio = PoiMemoryPhotoGeometry.fallbackAspectRatio;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveImage();
  }

  @override
  void didUpdateWidget(covariant PoiAdaptiveMemoryPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _aspectRatio = PoiMemoryPhotoGeometry.fallbackAspectRatio;
      _resolveImage();
    }
  }

  void _resolveImage() {
    _removeListener();
    final stream = FileImage(
      File(widget.path),
    ).resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener(
      (imageInfo, _) {
        final next = PoiMemoryPhotoGeometry.boundedAspectRatio(
          width: imageInfo.image.width,
          height: imageInfo.image.height,
        );
        if (!mounted || next == _aspectRatio) return;
        setState(() => _aspectRatio = next);
      },
      // The visible Image widget owns the localized error fallback. This
      // metadata-only listener should not report the same file failure twice.
      onError: (_, _) {},
    );
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  void _removeListener() {
    final stream = _stream;
    final listener = _listener;
    if (stream != null && listener != null) stream.removeListener(listener);
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _removeListener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          height: PoiMemoryPhotoGeometry.frameHeight(
            availableWidth: constraints.maxWidth,
            sourceAspectRatio: _aspectRatio,
          ),
          child: Image.file(
            File(widget.path),
            fit: BoxFit.cover,
            errorBuilder: widget.errorBuilder,
          ),
        );
      },
    );
  }
}

class PoiStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  final bool loading;

  const PoiStateCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: AnimatedSectionReveal(
        child: SizedBox(
          width: double.infinity,
          child: EditorialCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PoiIconBadge(
                  icon: icon,
                  color: loading ? colors.accentWarm : colors.planned,
                  size: 58,
                  loading: loading,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.sectionTitle(colors.textPrimary),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: AppTypography.body(colors.textSecondary),
                  ),
                ],
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PoiPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;
  final bool filled;
  final bool large;

  const PoiPill({
    super.key,
    this.icon,
    required this.label,
    required this.color,
    this.filled = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return AnimatedContainer(
      duration: MotionDurations.card,
      curve: MotionCurves.entrance,
      constraints: BoxConstraints(minHeight: large ? 36 : 30),
      padding: EdgeInsets.symmetric(
        horizontal: large ? AppSpacing.md : AppSpacing.sm,
        vertical: large ? AppSpacing.xs : AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: filled ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: color.withValues(alpha: filled ? 0.34 : 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: large ? 16 : 12, color: color),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (large
                          ? AppTypography.bodySmall(
                              filled ? color : colors.textSecondary,
                            )
                          : AppTypography.caption(
                              filled ? color : colors.textSecondary,
                            ))
                      .copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class PoiIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool loading;

  const PoiIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: MotionDurations.card,
      curve: MotionCurves.entrance,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(
          size >= 52 ? AppRadius.xl : AppRadius.lg,
        ),
      ),
      child: Center(
        child: loading
            ? SizedBox.square(
                dimension: size * 0.36,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            : Icon(icon, color: color, size: size * 0.46),
      ),
    );
  }
}

class PoiPhotoPlaceholder extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onRetry;

  const PoiPhotoPlaceholder({
    super.key,
    required this.label,
    this.onRetry,
    this.icon = Icons.image_not_supported_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceSoft.withValues(alpha: 0.62),
        border: Border.all(color: colors.outlineSoft),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: colors.iconMuted),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.caption(colors.textMuted),
            ),
            if (onRetry != null)
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(context.l10n.commonRetry),
              ),
          ],
        ),
      ),
    );
  }
}

/// A fixed-geometry, thumbnail-first surface for attributable Commons media.
/// It avoids the old one-URL behaviour and keeps the route layout stable while
/// a disk thumbnail is materialized.
class PoiMediaCarousel extends StatefulWidget {
  final List<PoiMediaAsset> media;
  final PoiMediaDiskCache cache;
  final String unavailableLabel;

  const PoiMediaCarousel({
    super.key,
    required this.media,
    required this.cache,
    required this.unavailableLabel,
  });

  @override
  State<PoiMediaCarousel> createState() => _PoiMediaCarouselState();
}

class _PoiMediaCarouselState extends State<PoiMediaCarousel> {
  late final PageController _controller;
  final PoiContentRequestSession _requestSession = PoiContentRequestSession();
  final Set<int> _requestedIndexes = <int>{0};
  var _index = 0;
  var _isOpeningViewer = false;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _requestSession.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    if (widget.media.isEmpty) {
      return PoiPhotoPlaceholder(label: widget.unavailableLabel);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = MediaQuery.of(context);
        final availableHeight =
            viewport.size.height - viewport.padding.vertical;
        // One stable stage for every photo. Short windows retain room for copy.
        final heightCap = (availableHeight * .48).clamp(120.0, 360.0);
        final stageHeight = (constraints.maxWidth / 1.6).clamp(
          120.0,
          heightCap,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: stageHeight,
              child: PageView.builder(
                controller: _controller,
                itemCount: widget.media.length,
                onPageChanged: (value) {
                  setState(() {
                    _index = value;
                    _requestedIndexes.add(value);
                  });
                },
                itemBuilder: (context, index) => Semantics(
                  button: true,
                  label:
                      '${context.l10n.a11yPhotoPosition(index + 1, widget.media.length)}. ${widget.media[index].licenseName}',
                  hint: context.l10n.commonOpen,
                  child: GestureDetector(
                    onTap: _isOpeningViewer
                        ? null
                        : () => unawaited(_showViewer(context, index)),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_requestedIndexes.contains(index))
                          _PoiCachedThumbnail(
                            asset: widget.media[index],
                            cache: widget.cache,
                            requestSession: _requestSession,
                            unavailableLabel: widget.unavailableLabel,
                          )
                        else
                          PoiPhotoPlaceholder(label: widget.unavailableLabel),
                        if (_isOpeningViewer)
                          ColoredBox(
                            color: Colors.black.withValues(alpha: 0.28),
                            child: const Center(
                              child: SizedBox.square(
                                dimension: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.media.length > 1) ...[
              const SizedBox(height: AppSpacing.xxs),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < widget.media.length; index++)
                    AnimatedContainer(
                      duration: MotionDurations.card,
                      width: index == _index ? 16 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: index == _index
                            ? colors.accentWarm
                            : colors.outlineSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _showViewer(BuildContext context, int initialMediaIndex) async {
    if (_isOpeningViewer) return;
    setState(() => _isOpeningViewer = true);

    // The tapped page is already visible in the carousel, so this is normally
    // an immediate disk hit. Never wait for an uncached neighbour (especially
    // a rate-limited third image) before opening the viewer.
    File? selectedFile;
    try {
      selectedFile = await widget.cache.thumbnailFile(
        widget.media[initialMediaIndex],
        session: _requestSession,
      );
    } catch (_) {
      selectedFile = null;
    }
    final files = await Future.wait<File?>([
      for (var index = 0; index < widget.media.length; index++)
        if (index == initialMediaIndex)
          Future<File?>.value(selectedFile)
        else
          widget.cache.existingThumbnailFile(widget.media[index]),
    ]);
    if (!mounted) return;
    setState(() => _isOpeningViewer = false);

    final photos = <PhotoViewerItem>[];
    var initialViewerIndex = 0;
    for (var index = 0; index < widget.media.length; index++) {
      final file = files[index];
      if (file == null) continue;
      if (index == initialMediaIndex) initialViewerIndex = photos.length;
      final asset = widget.media[index];
      photos.add(
        PhotoViewerItem(
          id: asset.assetKey,
          localPath: file.path,
          attribution: _attributionFor(asset),
          loadHighDefinitionPath: () async {
            final hdFile = await widget.cache.highDefinitionFile(
              asset,
              session: _requestSession,
            );
            return hdFile?.path;
          },
        ),
      );
    }
    if (photos.isEmpty) {
      if (context.mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.blocked,
          title: widget.unavailableLabel,
        );
      }
      return;
    }
    if (!context.mounted) return;
    await context.push<void>(
      '/gallery/view',
      extra: PhotoViewerRouteArgs(
        photos: photos,
        initialIndex: initialViewerIndex,
      ),
    );
  }

  PhotoViewerAttribution _attributionFor(PoiMediaAsset asset) {
    return PhotoViewerAttribution(
      title: asset.fileTitle,
      sourceLabel: 'Wikimedia Commons',
      sourcePageUrl: asset.sourcePageUrl,
      originalUrl: asset.originalUrl,
      author: asset.author,
      credit: asset.credit,
      licenseName: asset.licenseName,
      licenseUrl: asset.licenseUrl,
    );
  }
}

class _PoiCachedThumbnail extends StatefulWidget {
  final PoiMediaAsset asset;
  final PoiMediaDiskCache cache;
  final PoiContentRequestSession requestSession;
  final String unavailableLabel;

  const _PoiCachedThumbnail({
    required this.asset,
    required this.cache,
    required this.requestSession,
    required this.unavailableLabel,
  });

  @override
  State<_PoiCachedThumbnail> createState() => _PoiCachedThumbnailState();
}

class _PoiCachedThumbnailState extends State<_PoiCachedThumbnail> {
  Future<File?>? _thumbnailFuture;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant _PoiCachedThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset.assetKey != widget.asset.assetKey) {
      _loadThumbnail();
    }
  }

  void _loadThumbnail() {
    _thumbnailFuture = widget.cache.thumbnailFile(
      widget.asset,
      session: widget.requestSession,
    );
  }

  Future<void> _retryFromUser() async {
    if (!mounted) return;
    setState(() {
      // [retryThumbnail] evicts the coalesced in-flight future before it
      // starts again, so this tap is always a new provider request.
      _thumbnailFuture = widget.cache.retryThumbnail(
        widget.asset,
        session: widget.requestSession,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return FutureBuilder<File?>(
      future: _thumbnailFuture,
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting &&
            file == null) {
          return ColoredBox(
            color: colors.surfaceSoft,
            child: const Center(
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        if (file == null) {
          return _PoiRetryablePhotoPlaceholder(
            label: widget.unavailableLabel,
            onRetry: _retryFromUser,
          );
        }
        return ColoredBox(
          color: colors.surfaceSoft,
          child: SizedBox.expand(
            child: Image.file(
              file,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) {
                return _PoiRetryablePhotoPlaceholder(
                  label: widget.unavailableLabel,
                  onRetry: _retryFromUser,
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _PoiRetryablePhotoPlaceholder extends StatelessWidget {
  final String label;
  final VoidCallback onRetry;

  const _PoiRetryablePhotoPlaceholder({
    required this.label,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        PoiPhotoPlaceholder(label: label, icon: Icons.broken_image_rounded),
        Align(
          alignment: Alignment.bottomCenter,
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(context.l10n.commonRetry),
          ),
        ),
      ],
    );
  }
}

IconData poiTypeIcon(String type) {
  return poiCategoryIcon(type);
}

Color poiTypeColor(BuildContext context, String type) {
  return poiCategoryColor(context, type);
}
