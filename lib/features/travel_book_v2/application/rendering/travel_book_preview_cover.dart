part of '../travel_book_render_service.dart';

class _PreviewCoverTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewCoverTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final localeTag = _previewLocaleTag(data, context);
    final direction = _travelBookTextDirection(localeTag);
    final backgroundHex = _resolveCoverBackgroundHex(data);
    final useSolidColor = data.background?.useSolidColor == true;
    final ink = travelBookColorFromHex(
      useSolidColor
          ? travelBookPreferredTextHex(backgroundHex)
          : _coverEditorialInkHex,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _resolveCoverPosterLayout(
          canvasWidth: constraints.maxWidth,
          canvasHeight: constraints.maxHeight,
          data: data,
          compact: compact,
        );
        final photoPath = data.firstPhoto == null
            ? null
            : _resolvePreviewPhotoPath(data.firstPhoto!);
        final photoFile = photoPath == null ? null : File(photoPath);
        final hasPhoto = photoFile?.existsSync() == true;
        final title = _upperForTravelBookDisplay(
          data.titleOr(TravelBookEditorialCopy.brandSecondary),
          localeTag: localeTag,
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: useSolidColor
                  ? [
                      travelBookColorFromHex(backgroundHex),
                      travelBookColorFromHex(backgroundHex),
                    ]
                  : hasPhoto
                  ? [
                      travelBookColorFromHex(backgroundHex),
                      const Color(0xFFF4EFE9),
                    ]
                  : const [Color(0xFFF8F3ED), Color(0xFFEFE5DC)],
            ),
          ),
          child: ClipRect(
            child: Stack(
              children: [
                if (hasPhoto && !useSolidColor)
                  Positioned.fill(
                    child: Transform.scale(
                      scale: 1.06,
                      child: ImageFiltered(
                        imageFilter: ui.ImageFilter.blur(
                          sigmaX: compact ? 8 : 18,
                          sigmaY: compact ? 8 : 18,
                          tileMode: TileMode.clamp,
                        ),
                        child: ColorFiltered(
                          colorFilter: const ColorFilter.matrix(<double>[
                            0.49,
                            0.42,
                            0.09,
                            0,
                            10,
                            0.14,
                            0.70,
                            0.16,
                            0,
                            10,
                            0.10,
                            0.46,
                            0.44,
                            0,
                            10,
                            0,
                            0,
                            0,
                            0.78,
                            0,
                          ]),
                          child: Image.file(
                            photoFile!,
                            cacheWidth: _previewPhotoDecodeWidthOf(context),
                            gaplessPlayback: true,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: ColoredBox(
                    color: useSolidColor
                        ? travelBookColorFromHex(backgroundHex)
                        : const Color(
                            0xFFF8F3ED,
                          ).withValues(alpha: hasPhoto ? 0.24 : 0.56),
                  ),
                ),
                if (hasPhoto && !layout.imageRect.isEmpty)
                  Positioned.fromRect(
                    rect: layout.imageRect,
                    child: _CoverFeatheredPhoto(
                      file: photoFile!,
                      cacheWidth: _previewPhotoDecodeWidthOf(context),
                      compact: compact,
                    ),
                  ),
                Positioned.fromRect(
                  rect: layout.overlayRect,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: direction == TextDirection.rtl
                        ? Alignment.topRight
                        : Alignment.topLeft,
                    child: SizedBox(
                      width: layout.overlayRect.width,
                      child: Text(
                        title,
                        textDirection: direction,
                        textAlign: direction == TextDirection.rtl
                            ? TextAlign.right
                            : TextAlign.left,
                        maxLines: 3,
                        style: TextStyle(
                          color: ink,
                          fontFamily: _coverDisplayFontFamilyFor(localeTag),
                          fontSize: layout.titleFontSize,
                          fontWeight: FontWeight.w400,
                          letterSpacing: compact ? 0.2 : 0.6,
                          height: 0.98,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fromRect(
                  rect: layout.metadataRect,
                  child: _CoverMetadata(
                    year: data.date?.trim(),
                    subtitle: data.subtitle?.trim(),
                    color: ink,
                    fontSize: layout.badgeFontSize,
                    compact: compact,
                    direction: direction,
                    subtitleColor: ink,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CoverFeatheredPhoto extends StatelessWidget {
  final File file;
  final int cacheWidth;
  final bool compact;

  const _CoverFeatheredPhoto({
    required this.file,
    required this.cacheWidth,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final edge = compact ? 0.055 : 0.035;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: const [
          Colors.transparent,
          Colors.white,
          Colors.white,
          Colors.transparent,
        ],
        stops: [0, edge, 1 - edge, 1],
      ).createShader(bounds),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Colors.transparent,
            Colors.white,
            Colors.white,
            Colors.transparent,
          ],
          stops: [0, edge, 1 - edge, 1],
        ).createShader(bounds),
        child: Image.file(
          file,
          cacheWidth: cacheWidth,
          gaplessPlayback: true,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _CoverMetadata extends StatelessWidget {
  final String? year;
  final String? subtitle;
  final Color color;
  final double fontSize;
  final bool compact;
  final TextDirection direction;
  final Color subtitleColor;

  const _CoverMetadata({
    required this.year,
    required this.subtitle,
    required this.color,
    required this.fontSize,
    required this.compact,
    required this.direction,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    final hasYear = year?.isNotEmpty == true;
    final hasSubtitle = subtitle?.isNotEmpty == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (hasYear)
          Text(
            year!,
            textDirection: direction,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: color,
              fontFamily: _coverDisplayFontFamilyFor(null),
              fontSize: fontSize * 1.22,
              height: 1,
            ),
          ),
        if (hasYear) SizedBox(height: compact ? 3 : 7),
        if (hasYear)
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: compact ? 30 : 54,
              height: compact ? 1 : 1.4,
              color: color.withValues(alpha: 0.78),
            ),
          ),
        if (hasYear && hasSubtitle) SizedBox(height: compact ? 4 : 8),
        if (hasSubtitle)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              subtitle!,
              textDirection: direction,
              textAlign: TextAlign.right,
              maxLines: 1,
              style: TextStyle(
                color: subtitleColor,
                fontSize: fontSize * 0.82,
                fontWeight: FontWeight.w500,
                letterSpacing: compact ? 0 : 0.25,
              ),
            ),
          ),
      ],
    );
  }
}
