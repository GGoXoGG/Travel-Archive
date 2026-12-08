import 'dart:io';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../application/travel_book_render_service.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_color_utils.dart';
import 'travel_book_v2_l10n.dart';

class TravelBookPagePreviewCard extends StatelessWidget {
  static const _renderService = TravelBookRenderService();
  static const _editorialLandscapePreviewWidth = 2100.0;

  final TravelBookPageSpec spec;
  final TravelBookThemePack theme;
  final bool compact;
  final bool bookStyle;
  final int photoDecodeWidth;

  /// Locale the persisted book will use at export time. When supplied, the
  /// preview resolves localized country/date/editorial content with the same
  /// locale instead of accidentally borrowing the surrounding app locale.
  final String? localeTag;

  /// When true, compact previews use a lightweight metadata card instead of the
  /// real rendered page. Keep this disabled by default so generated previews
  /// remain WYSIWYG and visually match the exported Travel Book/PDF.
  ///
  /// Use this only as an explicit fallback for places where rendering the real
  /// page is not safe or not useful.
  final bool safeCompact;
  final double aspectRatio;

  const TravelBookPagePreviewCard({
    super.key,
    required this.spec,
    required this.theme,
    this.compact = false,
    this.bookStyle = false,
    this.photoDecodeWidth = 1440,
    this.localeTag,
    this.safeCompact = false,
    this.aspectRatio = 210 / 297,
  });

  @override
  Widget build(BuildContext context) {
    final background = spec.blocks
        .whereType<BackgroundBlock>()
        .cast<BackgroundBlock?>()
        .firstWhere((_) => true, orElse: () => null);
    // Text pages belong to the global book appearance. Older manual pages may
    // still carry the background captured when they were created, so never let
    // that persisted snapshot override the current live theme.
    final surfaceColor = travelBookColorFromHex(
      spec.pageKind == TravelBookPageKind.quote
          ? theme.colors.background
          : background?.colorHex ?? theme.colors.background,
    );
    final useSafePreview = compact && safeCompact && !bookStyle;
    final useScaledPagePreview = (compact || bookStyle) && !safeCompact;
    final borderRadius = useSafePreview ? 20.0 : (compact ? 0.0 : 4.0);
    final padding = useSafePreview ? 12.0 : 0.0;
    final shadow = compact
        ? const <BoxShadow>[]
        : bookStyle
        ? <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ];

    // Render the page at its canonical size so the preview matches export.
    // Scale the canvas into the preview card so painter-heavy pages
    // keep their typography in proportion.
    final canonicalWidth = aspectRatio >= 1
        ? (_usesEditorialPreviewCanvas(spec.templateId)
              ? _editorialLandscapePreviewWidth
              : travelBookLandscape297x210PageFormat.width)
        : (_usesEditorialPreviewCanvas(spec.templateId)
              ? _editorialLandscapePreviewWidth / aspectRatio
              : travelBookLandscape297x210PageFormat.height);
    final canonicalHeight = canonicalWidth / aspectRatio;

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: shadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: ColoredBox(
            color: surfaceColor,
            child: Padding(
              padding: EdgeInsets.all(padding),
              child: useSafePreview
                  ? _SafeCompactPagePreview(
                      spec: spec,
                      theme: theme,
                      surfaceColor: surfaceColor,
                    )
                  : ClipRect(
                      child: useScaledPagePreview
                          ? FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                width: canonicalWidth,
                                height: canonicalHeight,
                                child: _renderService.buildPreviewBody(
                                  spec: spec,
                                  theme: theme,
                                  localeTag: localeTag,
                                  photoDecodeWidth: photoDecodeWidth,
                                ),
                              ),
                            )
                          : _renderService.buildPreviewBody(
                              spec: spec,
                              theme: theme,
                              compact: compact,
                              localeTag: localeTag,
                              photoDecodeWidth: photoDecodeWidth,
                            ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  static bool _usesEditorialPreviewCanvas(TravelBookTemplateId templateId) {
    return templateId == TravelBookTemplateId.summaryEditorial ||
        templateId == TravelBookTemplateId.summaryCountriesStats ||
        templateId == TravelBookTemplateId.summaryWorldMap;
  }
}

class _SafeCompactPagePreview extends StatelessWidget {
  final TravelBookPageSpec spec;
  final TravelBookThemePack theme;
  final Color surfaceColor;

  const _SafeCompactPagePreview({
    required this.spec,
    required this.theme,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final photos = _collectPhotos(spec);
    final title =
        _previewTitle(spec) ??
        (l10n?.travelBookPageKindName(spec.pageKind) ?? spec.pageKind.name);
    final subtitle =
        l10n?.travelBookTemplateName(spec.templateId) ?? spec.templateId.name;
    final accentColor = travelBookColorFromHex(theme.colors.accent);
    final primaryColor = travelBookColorFromHex(theme.colors.textPrimary);
    final secondaryColor = travelBookColorFromHex(theme.colors.textSecondary);
    final previewPhoto = photos.isEmpty ? null : photos.first;

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= constraints.maxHeight;
        final imageWidth = horizontal
            ? (constraints.maxWidth * 0.42).clamp(58.0, 120.0).toDouble()
            : constraints.maxWidth;

        final textPanel = Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: horizontal && previewPhoto != null ? 10 : 0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: horizontal ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (horizontal && photos.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _PhotoCountPill(count: photos.length, color: accentColor),
                ],
              ],
            ),
          ),
        );

        if (horizontal) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: imageWidth,
                child: _SafeCompactPhotoThumb(
                  photo: previewPhoto,
                  accentColor: accentColor,
                  surfaceColor: surfaceColor,
                ),
              ),
              textPanel,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: previewPhoto == null ? 1 : 3,
              child: _SafeCompactPhotoThumb(
                photo: previewPhoto,
                accentColor: accentColor,
                surfaceColor: surfaceColor,
              ),
            ),
            const SizedBox(height: 8),
            textPanel,
          ],
        );
      },
    );
  }

  static List<PhotoBlock> _collectPhotos(TravelBookPageSpec spec) {
    final photos = <PhotoBlock>[];
    for (final block in spec.blocks) {
      if (block is PhotoBlock) {
        photos.add(block);
      } else if (block is PhotoGridBlock) {
        photos.addAll(block.photos);
      }
    }
    return photos;
  }

  static String? _previewTitle(TravelBookPageSpec spec) {
    for (final block in spec.blocks) {
      if (block is TextBlock && block.field == 'title') {
        final value = block.displayValue.trim();
        if (value.isNotEmpty) return value;
      }
    }
    for (final block in spec.blocks) {
      if (block is TextBlock) {
        final value = block.displayValue.trim();
        if (value.isNotEmpty) return value;
      }
    }
    return null;
  }
}

class _SafeCompactPhotoThumb extends StatelessWidget {
  final PhotoBlock? photo;
  final Color accentColor;
  final Color surfaceColor;

  const _SafeCompactPhotoThumb({
    required this.photo,
    required this.accentColor,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    final path = _photoPath(photo);
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.16)),
      ),
      child: Center(
        child: Icon(
          _iconForTemplate(context),
          color: accentColor.withValues(alpha: 0.72),
          size: 22,
        ),
      ),
    );

    if (path == null) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: DecoratedBox(
        decoration: BoxDecoration(color: surfaceColor),
        child: Image.file(
          File(path),
          // This fallback card is only used for very small surfaces. Bound the
          // decode as well as preferring the persisted thumbnail so it can
          // never pull a full-resolution bitmap into the filmstrip cache.
          cacheWidth: 256,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => fallback,
        ),
      ),
    );
  }

  static String? _photoPath(PhotoBlock? photo) {
    if (photo == null) return null;
    final thumbnailPath = photo.thumbnailPath?.trim();
    if (thumbnailPath != null && thumbnailPath.isNotEmpty) return thumbnailPath;
    final localPath = photo.localPath.trim();
    if (localPath.isEmpty) return null;
    return localPath;
  }

  IconData _iconForTemplate(BuildContext context) =>
      Icons.auto_stories_outlined;
}

class _PhotoCountPill extends StatelessWidget {
  final int count;
  final Color color;

  const _PhotoCountPill({required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_library_outlined, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
