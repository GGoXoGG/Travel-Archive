part of '../travel_book_render_service.dart';

/// PDF-only document and template renderer.
/// Internal implementation retained while renderer responsibilities are moved
/// behind the stable [TravelBookRenderService] compatibility contract.
class _TravelBookPdfRenderer {
  final TravelBookMapSnapshotService _mapSnapshotService;
  final TravelBookAtlasService _atlasService;
  static const _assetResolver = TravelBookPdfAssetResolver();

  const _TravelBookPdfRenderer({
    TravelBookMapSnapshotService mapSnapshotService =
        const TravelBookMapSnapshotService(),
    TravelBookAtlasService atlasService = const TravelBookAtlasService(),
  }) : _mapSnapshotService = mapSnapshotService,
       _atlasService = atlasService;

  Future<Uint8List> buildPdfBytes({
    required List<TravelBookPageSpec> pages,
    required TravelBookThemePack theme,
    required String localeTag,
    TravelBookPdfFontBundle? fonts,
    PdfPageFormat? pageFormat,
    List<Uint8List?>? mapSnapshotBytesByPageIndex,
    void Function()? cancellationCheckpoint,
    void Function(int completed, int total)? onPageProgress,
  }) async {
    cancellationCheckpoint?.call();
    final pdf = pw.Document();
    final fontBundle = _resolvePdfFonts(theme, fonts);
    final pageTheme = pw.PageTheme(
      pageFormat: pageFormat ?? travelBookLandscape297x210PageFormat,
      margin: pw.EdgeInsets.zero,
      theme: pw.ThemeData.withFont(
        base: fontBundle.base,
        bold: fontBundle.bold,
        fontFallback: fontBundle.fallback,
      ),
    );

    // Build and append one page at a time. This keeps decoded image / map
    // lifetimes proportional to a single page and avoids retaining a second
    // full-book widget tree before serialization. Travel Book intentionally
    // has no printed page-number overlay: page order is editorial, while the
    // former `5 / 14` footer obscured photography and leaked exporter UI into
    // the finished book.
    for (var index = 0; index < pages.length; index++) {
      cancellationCheckpoint?.call();
      final widget = await _buildPdfPage(
        spec: pages[index],
        theme: theme,
        localeTag: localeTag,
        fontBundle: fontBundle,
        mapSnapshotBytes:
            mapSnapshotBytesByPageIndex != null &&
                mapSnapshotBytesByPageIndex.length > index
            ? mapSnapshotBytesByPageIndex[index]
            : null,
      );
      pdf.addPage(pw.Page(pageTheme: pageTheme, build: (_) => widget));
      cancellationCheckpoint?.call();
      onPageProgress?.call(index + 1, pages.length);
      // Yield after each page so image handles and raster intermediates can be
      // reclaimed before the next expensive page is prepared.
      await Future<void>.delayed(Duration.zero);
    }

    cancellationCheckpoint?.call();
    final bytes = await pdf.save(enableEventLoopBalancing: true);
    cancellationCheckpoint?.call();
    return bytes;
  }

  Future<pw.Widget> _buildPdfPage({
    required TravelBookPageSpec spec,
    required TravelBookThemePack theme,
    required String localeTag,
    required TravelBookPdfFontBundle fontBundle,
    Uint8List? mapSnapshotBytes,
  }) async {
    final data = _pageResolver.resolve(spec, localeTag: localeTag);
    return switch (spec.templateId) {
      TravelBookTemplateId.coverHero => _buildPdfCoverTemplate(
        data: data,
        theme: theme,
        fontBundle: fontBundle,
      ),
      TravelBookTemplateId.summaryInfographic => _buildPdfSummaryTemplate(
        data: data,
        theme: theme,
      ),
      TravelBookTemplateId.summaryCountriesStats =>
        _buildPdfSummaryCountriesStatsTemplate(
          data: data,
          theme: theme,
          fontBundle: fontBundle,
        ),
      TravelBookTemplateId.summaryEditorial =>
        _buildPdfSummaryEditorialTemplate(
          data: data,
          theme: theme,
          fontBundle: fontBundle,
        ),
      TravelBookTemplateId.summaryWorldMap => _buildPdfSummaryWorldMapTemplate(
        fontBundle: fontBundle,
        data: data,
        theme: theme,
        snapshotBytes: mapSnapshotBytes,
      ),
      TravelBookTemplateId.memoryStoryOpener =>
        _buildPdfMemoryStoryOpenerTemplate(
          data: data,
          theme: theme,
          fontBundle: fontBundle,
        ),
      TravelBookTemplateId.memoryStoryContinuation =>
        _buildPdfMemoryStoryContinuationTemplate(
          data: data,
          theme: theme,
          fontBundle: fontBundle,
        ),
      TravelBookTemplateId.memoryGallery1up ||
      TravelBookTemplateId.memoryGallery2up ||
      TravelBookTemplateId.memoryGallery3up ||
      TravelBookTemplateId.memoryGallery4up ||
      TravelBookTemplateId.memoryGallery5up ||
      TravelBookTemplateId.memoryGallery6up => _buildPdfMemoryGalleryTemplate(
        data: data,
        theme: theme,
      ),
      TravelBookTemplateId.memoryFullBleed => _buildPdfMemoryFullBleedTemplate(
        data: data,
        theme: theme,
      ),
      TravelBookTemplateId.memoryHeroCaption =>
        _buildPdfMemoryHeroCaptionTemplate(data: data, theme: theme),
      TravelBookTemplateId.memoryDuo => _buildPdfMemoryDuoTemplate(
        data: data,
        theme: theme,
      ),
      TravelBookTemplateId.memoryQuad => _buildPdfMemoryQuadTemplate(
        data: data,
        theme: theme,
      ),
      TravelBookTemplateId.introWelcome => _buildPdfIntroWelcomeTemplate(
        data: data,
        theme: theme,
      ),
      TravelBookTemplateId.sectionDividerCity =>
        _buildPdfSectionDividerCityTemplate(data: data, theme: theme),
      TravelBookTemplateId.daySummaryCompact =>
        _buildPdfDaySummaryCompactTemplate(data: data, theme: theme),
      TravelBookTemplateId.memoryNarrative =>
        _buildPdfDaySummaryCompactTemplate(data: data, theme: theme),
      TravelBookTemplateId.memoryTrio => _buildPdfMemoryTrioTemplate(
        data: data,
        theme: theme,
      ),
      TravelBookTemplateId.highlightsMosaic =>
        _buildPdfHighlightsMosaicTemplate(data: data, theme: theme),
      TravelBookTemplateId.closingReflection =>
        _buildPdfClosingReflectionTemplate(
          data: data,
          theme: theme,
          localeTag: localeTag,
        ),
      TravelBookTemplateId.mapSnapshot => _buildPdfMapTemplate(
        data: data,
        theme: theme,
        snapshotBytes: mapSnapshotBytes,
      ),
      TravelBookTemplateId.quoteSimple => _buildPdfQuoteTemplate(
        data: data,
        theme: theme,
      ),
    };
  }

  pw.Widget _pdfRasterTextStack(
    _PdfRasterTextLayer layer,
    TravelBookPdfFontBundle fonts,
  ) {
    final targetWidth = travelBookLandscape297x210PageFormat.width;
    final targetHeight = travelBookLandscape297x210PageFormat.height;
    final scaleX = targetWidth / layer.sourceSize.width;
    final scaleY = targetHeight / layer.sourceSize.height;
    final fontScale = math.min(scaleX, scaleY);
    return pw.Stack(
      children: [
        pw.Positioned.fill(child: pw.Image(layer.image, fit: pw.BoxFit.fill)),
        for (final run in layer.imageRuns)
          pw.Positioned(
            left: run.rect.left * scaleX,
            top: run.rect.top * scaleY,
            child: pw.Container(
              width: math.max(0.5, run.rect.width * scaleX),
              height: math.max(0.5, run.rect.height * scaleY),
              decoration: pw.BoxDecoration(
                borderRadius: pw.BorderRadius.circular(1.2),
                border: pw.Border.all(
                  color: PdfColor(0, 0, 0, 0.08),
                  width: 0.35,
                ),
              ),
              child: pw.ClipRRect(
                horizontalRadius: 1.0,
                verticalRadius: 1.0,
                child: pw.Image(run.image, fit: pw.BoxFit.fill),
              ),
            ),
          ),
        for (final run in layer.textRuns)
          pw.Positioned(
            left: run.rect.left * scaleX,
            top: run.rect.top * scaleY,
            child: pw.SizedBox(
              width: math.max(0.5, run.rect.width * scaleX),
              height: math.max(0.5, run.rect.height * scaleY),
              child: _pdfReplayTextRun(run, fontScale, fonts),
            ),
          ),
      ],
    );
  }

  // PDF's natural font line box is not Flutter's TextStyle.height. Reflowing
  // the paragraph with lineSpacing = fontSize * (height - 1) accumulated the
  // font ascent/descent difference on every line, overlapping following runs.
  // Replay Flutter's line breaks and baselines as searchable single-line text.
  pw.Widget _pdfReplayTextRun(
    _PdfTextRun run,
    double scale,
    TravelBookPdfFontBundle fonts,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: run.text, style: run.style),
      textDirection: run.textDirection,
      textAlign: run.textAlign,
      maxLines: run.maxLines,
    )..layout(maxWidth: math.max(0.5, run.rect.width));
    final verticalOffset = run.centerVertically
        ? math.max(0.0, (run.rect.height - painter.height) / 2)
        : 0.0;
    final horizontalOffset = switch (run.textAlign) {
      TextAlign.center => (run.rect.width - painter.width) / 2,
      TextAlign.right || TextAlign.end => run.rect.width - painter.width,
      TextAlign.start when run.textDirection == TextDirection.rtl =>
        run.rect.width - painter.width,
      _ => 0.0,
    };
    final lines = <({String text, double left, double baseline})>[];
    for (final line in painter.computeLineMetrics()) {
      final position = painter.getPositionForOffset(
        Offset(line.left + line.width / 2, line.baseline - line.ascent / 2),
      );
      final range = painter.getLineBoundary(position);
      final text = run.text.substring(range.start, range.end).trimRight();
      if (text.isEmpty) continue;
      lines.add((
        text: text,
        left: horizontalOffset + line.left,
        baseline: verticalOffset + line.baseline,
      ));
    }
    painter.dispose();
    final style = _pdfRunStyle(run.style, scale, fonts);
    return pw.Builder(
      builder: (context) {
        final resolved = pw.Theme.of(context).defaultTextStyle.merge(style);
        final primary = resolved.font!.getFont(context);
        final fallbacks = [
          for (final font in resolved.fontFallback) font.getFont(context),
        ];
        return pw.Stack(
          overflow: pw.Overflow.visible,
          children: [
            for (final line in lines)
              pw.Positioned(
                left: line.left * scale,
                top:
                    line.baseline * scale -
                    _pdfLineAscent(line.text, primary, fallbacks) *
                        resolved.fontSize!,
                child: pw.Text(
                  line.text,
                  style: style,
                  textDirection: run.textDirection == TextDirection.rtl
                      ? pw.TextDirection.rtl
                      : pw.TextDirection.ltr,
                  softWrap: false,
                  maxLines: 1,
                  overflow: pw.TextOverflow.visible,
                ),
              ),
          ],
        );
      },
    );
  }

  double _pdfLineAscent(String text, PdfFont primary, List<PdfFont> fallbacks) {
    var ascent = 0.0;
    for (final rune in text.runes) {
      final font = primary.isRuneSupported(rune)
          ? primary
          : fallbacks.where((font) => font.isRuneSupported(rune)).firstOrNull ??
                primary;
      ascent = math.max(ascent, font.ascent);
    }
    return ascent;
  }

  pw.TextStyle _pdfRunStyle(
    TextStyle style,
    double scale,
    TravelBookPdfFontBundle fonts,
  ) {
    final fontSize = (style.fontSize ?? 14) * scale;
    final color = style.color ?? Colors.black;
    return pw.TextStyle(
      color: PdfColor(color.r, color.g, color.b, color.a),
      fontSize: fontSize,
      fontWeight:
          (style.fontWeight ?? FontWeight.normal).value >= FontWeight.w600.value
          ? pw.FontWeight.bold
          : pw.FontWeight.normal,
      letterSpacing: (style.letterSpacing ?? 0) * scale,
      // Every run is already split and positioned by the Flutter text engine.
      lineSpacing: 0,
      font:
          style.fontFamily == TravelBookNarrativeTypography.fontFamily &&
              (style.fontWeight ?? FontWeight.normal).value >=
                  FontWeight.w800.value
          ? fonts.extraBold ?? fonts.bold
          : null,
    );
  }

  // Normal memory/story/gallery photo frames must never crop the user's image.
  // Cover/background paths use _pdfBackgroundFitFor instead.
  pw.BoxFit _pdfFitFor(MainPhotoFitMode mode) => pw.BoxFit.contain;

  pw.BoxFit _pdfBackgroundFitFor(MainPhotoFitMode mode) => switch (mode) {
    MainPhotoFitMode.containNeutral => pw.BoxFit.contain,
    MainPhotoFitMode.coverSoft => pw.BoxFit.cover,
    MainPhotoFitMode.coverNeutral => pw.BoxFit.cover,
  };

  PdfColor _pdfPhotoBackdropColor(
    TravelBookThemePack theme,
    String? dominantColorHex,
    TravelBookImageTreatment treatment,
  ) {
    return switch (treatment.backdropMode) {
      PhotoBackdropMode.none => _pdfColor(theme.colors.surface),
      PhotoBackdropMode.neutralPaper => _pdfWarmSurface(
        theme,
        tintOpacity: 0.14,
      ),
      PhotoBackdropMode.mutedDominant when dominantColorHex != null =>
        _pdfBlend(
          _pdfWarmSurface(theme, tintOpacity: 0.12),
          _pdfColor(dominantColorHex),
          treatment.dominantColorOpacity,
        ),
      _ => _pdfWarmSurface(theme, tintOpacity: 0.12),
    };
  }

  pw.Widget _pdfPhotoFrame({
    required TravelBookThemePack theme,
    required String? localeTag,
    required PageTonePresentation tonePresentation,
    required PhotoBlock? photoBlock,
    required pw.MemoryImage? image,
    required bool isMainPhoto,
    required double slotAspectRatio,
    double radius = 18,
    String? emptyLabel,
  }) {
    if (image == null || photoBlock == null) {
      return _pdfFallbackBlock(
        text:
            emptyLabel ??
            TravelBookEditorialCopy.forLocale(localeTag).noPhotoLabel,
        textColor: _pdfColor(theme.colors.textSecondary),
        background: _pdfWarmSurface(theme, tintOpacity: 0.12),
      );
    }
    final treatment = isMainPhoto
        ? _renderImageTreatment.resolveMainPhoto(
            tonePresentation: tonePresentation,
            photoAspectRatio: photoBlock.aspectRatio,
            slotAspectRatio: slotAspectRatio,
          )
        : _renderImageTreatment.resolveSecondaryPhoto(
            tone: tonePresentation.tone,
          );
    final frame = pw.Container(
      color: _pdfPhotoBackdropColor(
        theme,
        photoBlock.dominantColorHex,
        treatment,
      ),
      child: pw.Image(image, fit: _pdfFitFor(treatment.fitMode)),
    );
    if (isMainPhoto || radius <= 0) {
      return frame;
    }
    return pw.ClipRRect(
      horizontalRadius: radius,
      verticalRadius: radius,
      child: frame,
    );
  }

  pw.Widget _pdfBackgroundPhotoFrame({
    required TravelBookThemePack theme,
    required PageTonePresentation tonePresentation,
    required PhotoBlock? photoBlock,
    required pw.MemoryImage? image,
    required double radius,
  }) {
    if (image == null || photoBlock == null) {
      return _pdfEmptyPhoto(theme);
    }
    final treatment = _renderImageTreatment.resolveBackgroundPhoto(
      tonePresentation: tonePresentation,
    );
    final backgroundTreatment = tonePresentation.backgroundImageTreatment;
    final frame = pw.Stack(
      children: [
        pw.Container(
          color: _pdfWarmSurface(theme, tintOpacity: 0.08),
          child: pw.Opacity(
            opacity: backgroundTreatment.backgroundImageOpacity,
            child: pw.Image(
              image,
              fit: _pdfBackgroundFitFor(treatment.fitMode),
            ),
          ),
        ),
        pw.Positioned.fill(
          child: pw.Container(
            color: _pdfWithOpacity(
              _pdfWarmSurface(
                theme,
                tintOpacity: backgroundTreatment.paperTintStrength,
              ),
              backgroundTreatment.paperTintStrength + 0.06,
            ),
          ),
        ),
      ],
    );
    if (radius <= 0) {
      return frame;
    }
    return pw.ClipRRect(
      horizontalRadius: radius,
      verticalRadius: radius,
      child: frame,
    );
  }

  Future<pw.Widget> _buildPdfCoverTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
    required TravelBookPdfFontBundle fontBundle,
  }) async {
    final photo = await _loadPdfImage(data.firstPhoto);
    final backgroundHex = _resolveCoverBackgroundHex(data);
    final useSolidColor = data.background?.useSolidColor == true;
    final backdrop = photo == null || useSolidColor
        ? null
        : await _renderPdfCoverBackdrop(data);
    final inkHex = useSolidColor
        ? travelBookPreferredTextHex(backgroundHex)
        : _coverEditorialInkHex;
    final canvasWidth = travelBookLandscape297x210PageFormat.width;
    final canvasHeight = travelBookLandscape297x210PageFormat.height;
    final layout = _resolveCoverPosterLayout(
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
      data: data,
      compact: false,
    );
    final displayFont = _coverDisplayFontFamilyFor(data.localeTag) == null
        ? fontBundle.bold
        : (fontBundle.display ?? fontBundle.bold);
    final isRtl = _travelBookTextDirection(data.localeTag) == TextDirection.rtl;
    final pdfDirection = isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    final title = _upperForTravelBookDisplay(
      data.titleOr(TravelBookEditorialCopy.brandSecondary),
      localeTag: data.localeTag,
    );
    final subtitle = data.subtitle?.trim();
    final year = data.date?.trim();
    return _pdfPageSurface(
      background: _pdfColor(
        useSolidColor
            ? backgroundHex
            : backdrop == null
            ? '#F8F3ED'
            : backgroundHex,
      ),
      child: pw.Container(
        width: canvasWidth,
        height: canvasHeight,
        color: _pdfColor(
          useSolidColor
              ? backgroundHex
              : backdrop == null
              ? '#F8F3ED'
              : backgroundHex,
        ),
        child: pw.Stack(
          children: [
            if (backdrop != null)
              pw.Positioned.fill(
                child: pw.Image(backdrop, fit: pw.BoxFit.fill),
              ),
            if (backdrop == null && !useSolidColor)
              pw.Positioned.fill(
                child: pw.Container(
                  decoration: pw.BoxDecoration(
                    gradient: pw.LinearGradient(
                      begin: pw.Alignment.topCenter,
                      end: pw.Alignment.bottomCenter,
                      colors: [_pdfColor('#F8F3ED'), _pdfColor('#EFE5DC')],
                    ),
                  ),
                ),
              ),
            if (photo != null)
              pw.Positioned(
                left: layout.imageRect.left,
                top: layout.imageRect.top,
                child: pw.SizedBox(
                  width: layout.imageRect.width,
                  height: layout.imageRect.height,
                  child: pw.Image(photo, fit: pw.BoxFit.contain),
                ),
              ),
            pw.Positioned(
              left: layout.overlayRect.left,
              top: layout.overlayRect.top,
              child: pw.SizedBox(
                width: layout.overlayRect.width,
                height: layout.overlayRect.height,
                child: pw.FittedBox(
                  fit: pw.BoxFit.scaleDown,
                  alignment: isRtl
                      ? pw.Alignment.topRight
                      : pw.Alignment.topLeft,
                  child: pw.SizedBox(
                    width: layout.overlayRect.width,
                    child: pw.Text(
                      title,
                      maxLines: 3,
                      textDirection: pdfDirection,
                      textAlign: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                      style: pw.TextStyle(
                        color: _pdfColor(inkHex),
                        font: displayFont,
                        fontFallback: fontBundle.fallback,
                        fontSize: layout.titleFontSize,
                        fontWeight: pw.FontWeight.normal,
                        letterSpacing: 0.6,
                        lineSpacing: _pdfExtraLineSpacing(
                          layout.titleFontSize,
                          0.98,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            pw.Positioned(
              left: layout.metadataRect.left,
              top: layout.metadataRect.top,
              child: pw.SizedBox(
                width: layout.metadataRect.width,
                height: layout.metadataRect.height,
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    if (year?.isNotEmpty == true)
                      pw.Text(
                        year!,
                        textDirection: pdfDirection,
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                          color: _pdfColor(inkHex),
                          font: displayFont,
                          fontFallback: fontBundle.fallback,
                          fontSize: layout.badgeFontSize * 1.22,
                        ),
                      ),
                    if (year?.isNotEmpty == true) pw.SizedBox(height: 7),
                    if (year?.isNotEmpty == true)
                      pw.Container(
                        width: 54,
                        height: 1.4,
                        color: _pdfColor(inkHex),
                      ),
                    if (year?.isNotEmpty == true &&
                        subtitle?.isNotEmpty == true)
                      pw.SizedBox(height: 8),
                    if (subtitle?.isNotEmpty == true)
                      pw.FittedBox(
                        fit: pw.BoxFit.scaleDown,
                        alignment: pw.Alignment.centerRight,
                        child: pw.Text(
                          subtitle!,
                          maxLines: 1,
                          textDirection: pdfDirection,
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(
                            color: _pdfColor(inkHex),
                            font: fontBundle.base,
                            fontFallback: fontBundle.fallback,
                            fontSize: layout.badgeFontSize * 0.82,
                            letterSpacing: 0.25,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<pw.MemoryImage?> _renderPdfCoverBackdrop(
    TravelBookResolvedPageData data,
  ) async {
    final source = await _loadUiImage(data.firstPhoto);
    if (source == null) return null;
    final width = travelBookLandscape297x210PageFormat.width.round();
    final height = travelBookLandscape297x210PageFormat.height.round();
    ui.Image? rendered;
    ui.Picture? picture;
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final target = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
      canvas.drawRect(target, Paint()..color = const Color(0xFFF8F3ED));
      final sourceAspect = source.width / source.height;
      final targetAspect = width / height;
      late final Rect sourceRect;
      if (sourceAspect > targetAspect) {
        final cropWidth = source.height * targetAspect;
        sourceRect = Rect.fromLTWH(
          (source.width - cropWidth) / 2,
          0,
          cropWidth,
          source.height.toDouble(),
        );
      } else {
        final cropHeight = source.width / targetAspect;
        sourceRect = Rect.fromLTWH(
          0,
          (source.height - cropHeight) / 2,
          source.width.toDouble(),
          cropHeight,
        );
      }
      final paint = Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: 14,
          sigmaY: 14,
          tileMode: TileMode.clamp,
        )
        ..colorFilter = const ColorFilter.matrix(<double>[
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
        ]);
      canvas.save();
      canvas.clipRect(target);
      canvas.translate(width * -0.03, height * -0.03);
      canvas.drawImageRect(
        source,
        sourceRect,
        Rect.fromLTWH(0, 0, width * 1.06, height * 1.06),
        paint,
      );
      canvas.restore();
      canvas.drawRect(target, Paint()..color = const Color(0x3DF8F3ED));
      picture = recorder.endRecording();
      rendered = await picture.toImage(width, height);
      final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
      return bytes == null ? null : pw.MemoryImage(bytes.buffer.asUint8List());
    } catch (_) {
      return null;
    } finally {
      source.dispose();
      rendered?.dispose();
      picture?.dispose();
    }
  }

  Future<pw.Widget> _buildPdfSummaryTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    return _pdfPageSurface(
      background: _pdfBackground(theme, data),
      child: pw.Padding(
        padding: const pw.EdgeInsets.all(28),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              data.titleOr(TravelBookEditorialCopy.summaryTripTitle),
              style: _pdfHeadline(theme, size: 24),
            ),
            if (data.date != null && data.date!.isNotEmpty) ...[
              pw.SizedBox(height: 8),
              pw.Text(data.date!, style: _pdfMuted(theme)),
            ],
            pw.SizedBox(height: 24),
            pw.Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final stat in data.stats.take(6))
                  _pdfStatTile(theme, stat.label, stat.value),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<pw.Widget> _buildPdfSummaryCountriesStatsTemplate({
    required TravelBookPdfFontBundle fontBundle,
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final layer = await _renderSummaryCountriesStatsImage(data, theme);
    if (layer == null) {
      return _buildPdfSummaryTemplate(data: data, theme: theme);
    }
    return _pdfPageSurface(
      background: _pdfColor(theme.colors.background),
      child: pw.SizedBox.expand(child: _pdfRasterTextStack(layer, fontBundle)),
    );
  }

  Future<pw.Widget> _buildPdfSummaryEditorialTemplate({
    required TravelBookPdfFontBundle fontBundle,
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final layer = await _renderSummaryEditorialImage(data, theme);
    if (layer == null) {
      return _buildPdfSummaryTemplate(data: data, theme: theme);
    }
    return _pdfPageSurface(
      background: _pdfColor(theme.colors.background),
      child: pw.SizedBox.expand(child: _pdfRasterTextStack(layer, fontBundle)),
    );
  }

  Future<pw.Widget> _buildPdfMemoryStoryOpenerTemplate({
    required TravelBookPdfFontBundle fontBundle,
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final layer = await _renderStoryEditorialPageImage(
      data: data,
      theme: theme,
      continuation: false,
    );
    return _pdfPageSurface(
      background: _pdfWarmSurface(theme, tintOpacity: 0.18),
      child: pw.SizedBox.expand(child: _pdfRasterTextStack(layer, fontBundle)),
    );
  }

  Future<pw.Widget> _buildPdfMemoryStoryContinuationTemplate({
    required TravelBookPdfFontBundle fontBundle,
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final layer = await _renderStoryEditorialPageImage(
      data: data,
      theme: theme,
      continuation: true,
    );
    return _pdfPageSurface(
      background: _pdfWarmSurface(theme, tintOpacity: 0.2),
      child: pw.SizedBox.expand(child: _pdfRasterTextStack(layer, fontBundle)),
    );
  }

  Future<pw.Widget> _buildPdfMemoryGalleryTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final rasterGallery = await _renderGalleryEditorialPageImage(
      data: data,
      theme: theme,
    );
    if (rasterGallery != null) {
      return _pdfPageSurface(
        background: _pdfWarmSurface(theme, tintOpacity: 0.1),
        child: pw.SizedBox.expand(
          child: pw.Image(rasterGallery, fit: pw.BoxFit.fill),
        ),
      );
    }
    final images = await Future.wait([
      for (final photo in data.photos.take(6)) _loadPdfImage(photo),
    ]);
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    final gap = 10.0;
    final duoLeftFlex = _getDuoFlex(data.photos, 0);
    final duoRightFlex = _getDuoFlex(data.photos, 1);

    pw.Widget cell(int index, {double aspect = 1.0, bool hero = false}) {
      return pw.SizedBox.expand(
        child: _pdfPhotoFrame(
          theme: theme,
          localeTag: data.localeTag,
          tonePresentation: tone,
          photoBlock: index < data.photos.length ? data.photos[index] : null,
          image: index < images.length ? images[index] : null,
          isMainPhoto: hero,
          radius: hero ? 0 : 16,
          slotAspectRatio: aspect,
        ),
      );
    }

    pw.Widget layout = switch (data.photos.length) {
      1 => cell(0, aspect: 1.42, hero: true),
      2 => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Expanded(
            flex: duoLeftFlex,
            child: cell(0, aspect: 0.92, hero: duoLeftFlex > duoRightFlex),
          ),
          pw.SizedBox(width: gap),
          pw.Expanded(
            flex: duoRightFlex,
            child: cell(1, aspect: 0.92, hero: duoRightFlex > duoLeftFlex),
          ),
        ],
      ),
      3 => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Expanded(flex: 6, child: cell(0, aspect: 0.82, hero: true)),
          pw.SizedBox(width: gap),
          pw.Expanded(
            flex: 4,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Expanded(child: cell(1, aspect: 0.92)),
                pw.SizedBox(height: gap),
                pw.Expanded(child: cell(2, aspect: 0.92)),
              ],
            ),
          ),
        ],
      ),
      4 => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Expanded(
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Expanded(child: cell(0, aspect: 1.0)),
                pw.SizedBox(width: gap),
                pw.Expanded(child: cell(1, aspect: 1.0)),
              ],
            ),
          ),
          pw.SizedBox(height: gap),
          pw.Expanded(
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Expanded(child: cell(2, aspect: 1.0)),
                pw.SizedBox(width: gap),
                pw.Expanded(child: cell(3, aspect: 1.0)),
              ],
            ),
          ),
        ],
      ),
      5 => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Expanded(flex: 5, child: cell(0, aspect: 0.78, hero: true)),
          pw.SizedBox(width: gap),
          pw.Expanded(
            flex: 4,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Expanded(
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      pw.Expanded(child: cell(1, aspect: 1.0)),
                      pw.SizedBox(width: gap),
                      pw.Expanded(child: cell(2, aspect: 1.0)),
                    ],
                  ),
                ),
                pw.SizedBox(height: gap),
                pw.Expanded(
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      pw.Expanded(child: cell(3, aspect: 1.0)),
                      pw.SizedBox(width: gap),
                      pw.Expanded(child: cell(4, aspect: 1.0)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      _ => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          for (var row = 0; row < 2; row++) ...[
            if (row > 0) pw.SizedBox(height: gap),
            pw.Expanded(
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  for (var col = 0; col < 3; col++) ...[
                    if (col > 0) pw.SizedBox(width: gap),
                    pw.Expanded(child: cell((row * 3) + col, aspect: 1.0)),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    };

    return _pdfPageSurface(
      background: _pdfWarmSurface(theme, tintOpacity: 0.1),
      child: pw.Padding(
        padding: const pw.EdgeInsets.all(18),
        child: pw.SizedBox.expand(child: layout),
      ),
    );
  }

  Future<pw.Widget> _buildPdfMemoryFullBleedTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final photo = await _loadPdfImage(data.firstPhoto);
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    return _buildPdfMemoryScaffold(
      data: data,
      theme: theme,
      hero: _pdfPhotoFrame(
        theme: theme,
        localeTag: data.localeTag,
        tonePresentation: tone,
        photoBlock: data.firstPhoto,
        image: photo,
        isMainPhoto: true,
        slotAspectRatio: 1.48,
        emptyLabel: _localizedMemoryTitle(data),
      ),
    );
  }

  Future<pw.Widget> _buildPdfMemoryHeroCaptionTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final images = await Future.wait([
      for (final photo in data.photos.take(1)) _loadPdfImage(photo),
    ]);
    final countryFlag = await _loadPdfCountryFlag(data);
    final variant = data.layoutVariant;
    final presentation = _renderPresentation.resolveCaption(
      variant: variant,
      compact: false,
    );
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: variant,
    );
    final isEditorial =
        variant == TravelBookLayoutVariant.heroCaptionEditorial ||
        variant == TravelBookLayoutVariant.heroCaptionStory;
    final isStory = variant == TravelBookLayoutVariant.heroCaptionStory;
    final photoFlex = variant == TravelBookLayoutVariant.heroCaptionCompact
        ? TravelBookAdaptiveMemorySurfaceContract.heroCompactPhotoFlex
        : (isStory ? 6 : 7);
    final cardFlex = variant == TravelBookLayoutVariant.heroCaptionCompact
        ? TravelBookAdaptiveMemorySurfaceContract.heroCompactCardFlex
        : (isStory ? 4 : 3);
    final photoStage = _buildPdfAdaptivePhotoStage(
      data: data,
      theme: theme,
      images: images,
      tone: tone,
      preferredVariant: variant,
    );
    if (!data.showMemoryMetadata) {
      return _pdfPageSurface(
        background: _pdfBackground(theme, data),
        child: pw.Padding(
          padding: const pw.EdgeInsets.all(
            TravelBookAdaptiveMemorySurfaceContract.pagePadding,
          ),
          child: photoStage,
        ),
      );
    }
    return _pdfPageSurface(
      background: _pdfBackground(theme, data),
      child: pw.Padding(
        padding: const pw.EdgeInsets.all(
          TravelBookAdaptiveMemorySurfaceContract.pagePadding,
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (data.chapterTitle != null &&
                data.chapterTitle!.isNotEmpty &&
                data.chapterTitle != data.title) ...[
              _pdfChapterHeader(theme, data),
              pw.SizedBox(
                height: TravelBookAdaptiveMemorySurfaceContract.chapterSpacing,
              ),
            ],
            pw.Expanded(
              child: isEditorial
                  ? pw.Column(
                      children: [
                        pw.Expanded(flex: isStory ? 5 : 6, child: photoStage),
                        pw.SizedBox(height: presentation.dividerSpacing),
                        _pdfCaptionCard(
                          theme,
                          data,
                          variant: variant,
                          countryFlag: countryFlag,
                        ),
                      ],
                    )
                  : pw.Row(
                      children: [
                        pw.Expanded(flex: photoFlex, child: photoStage),
                        pw.SizedBox(
                          width: TravelBookAdaptiveMemorySurfaceContract
                              .heroCompactRowGap,
                        ),
                        pw.Expanded(
                          flex: cardFlex,
                          child: pw.Column(
                            mainAxisSize: pw.MainAxisSize.min,
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              _pdfCaptionCard(
                                theme,
                                data,
                                variant: variant,
                                countryFlag: countryFlag,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<pw.Widget> _buildPdfMemoryDuoTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final images = await Future.wait([
      for (final photo in data.photos.take(2)) _loadPdfImage(photo),
    ]);
    final presentation = _renderPresentation.resolveGrid(
      variant: data.layoutVariant,
      compact: false,
      hasNarrative: data.note?.trim().isNotEmpty == true,
    );
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    return _buildPdfMemoryScaffold(
      data: data,
      theme: theme,
      gridPresentation: presentation,
      hero: _buildPdfAdaptivePhotoStage(
        data: data,
        theme: theme,
        images: images,
        tone: tone,
        preferredVariant: data.layoutVariant,
      ),
    );
  }

  Future<pw.Widget> _buildPdfMemoryQuadTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final images = await Future.wait([
      for (final photo in data.photos.take(6)) _loadPdfImage(photo),
    ]);
    final presentation = _renderPresentation.resolveGrid(
      variant: data.layoutVariant,
      compact: false,
      hasNarrative: data.note?.trim().isNotEmpty == true,
    );
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    return _buildPdfMemoryScaffold(
      data: data,
      theme: theme,
      gridPresentation: presentation,
      hero: _buildPdfAdaptivePhotoStage(
        data: data,
        theme: theme,
        images: images,
        tone: tone,
        preferredVariant: data.layoutVariant,
      ),
    );
  }

  Future<pw.Widget> _buildPdfMapTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
    Uint8List? snapshotBytes,
  }) async {
    final snapshot = snapshotBytes == null || snapshotBytes.isEmpty
        ? await _buildMapSnapshot(data, theme)
        : pw.MemoryImage(snapshotBytes);
    return _pdfPageSurface(
      background: _pdfBackground(theme, data),
      child: pw.Padding(
        padding: const pw.EdgeInsets.all(24),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              data.titleOr(TravelBookEditorialCopy.journeyMapTitle),
              style: _pdfHeadline(theme, size: 22),
            ),
            pw.SizedBox(height: 16),
            pw.Expanded(
              child: snapshot == null
                  ? _pdfFallbackBlock(
                      text: TravelBookEditorialCopy.forLocale(
                        data.localeTag,
                      ).unknownStopLabel,
                      textColor: _pdfColor(theme.colors.textSecondary),
                      background: _pdfColor(theme.colors.surface),
                    )
                  : pw.ClipRRect(
                      horizontalRadius: 20,
                      verticalRadius: 20,
                      child: pw.Container(
                        color: _pdfColor(theme.colors.surface),
                        child: pw.Image(snapshot, fit: pw.BoxFit.contain),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<pw.Widget> _buildPdfSummaryWorldMapTemplate({
    required TravelBookPdfFontBundle fontBundle,
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
    Uint8List? snapshotBytes,
  }) async {
    final layer = await _renderSummaryWorldMapAtlasImage(data, theme);
    if (layer == null) {
      return _pdfPageSurface(
        background: _pdfBackground(theme, data),
        child: pw.Center(
          child: pw.Text(
            TravelBookEditorialCopy.forLocale(data.localeTag).unknownStopLabel,
            style: pw.TextStyle(
              color: _pdfColor(theme.colors.textPrimary),
              fontSize: 16,
            ),
          ),
        ),
      );
    }
    return _pdfPageSurface(
      background: _pdfColor(theme.colors.background),
      child: pw.SizedBox.expand(child: _pdfRasterTextStack(layer, fontBundle)),
    );
  }

  Future<pw.Widget> _buildPdfQuoteTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    return _pdfPageSurface(
      background: _pdfBackground(theme, data),
      child: pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 54),
        child: pw.Column(
          children: [
            pw.Spacer(),
            pw.Text(
              data.quoteOr(
                TravelBookEditorialCopy.forLocale(data.localeTag).quotePrompt,
              ),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                color: _pdfColor(theme.colors.textPrimary),
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
                lineSpacing: 5,
              ),
            ),
            pw.Spacer(),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildPdfAdaptivePhotoStage({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
    required List<pw.MemoryImage?> images,
    required PageTonePresentation tone,
    TravelBookLayoutVariant? preferredVariant,
  }) {
    final photos = data.photos.toList(growable: false);
    if (photos.isEmpty) return pw.Container();
    if (images.length != photos.length ||
        images.any((image) => image == null)) {
      final missingIds = <String>[
        for (var index = 0; index < photos.length; index++)
          if (index >= images.length || images[index] == null)
            photos[index].photoId,
      ];
      throw StateError(
        'Adaptive memory media became unavailable before PDF photo-stage render: ${missingIds.join(', ')}',
      );
    }
    return pw.LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints?.maxWidth ?? 1.46;
        final height = constraints?.maxHeight ?? 1.0;
        final safeWidth = width.isFinite && width > 0 ? width : 1.46;
        final safeHeight = height.isFinite && height > 0 ? height : 1.0;
        final resolution = const TravelBookResolvedPhotoLayoutService().resolve(
          persistedLayout: data.photoLayout,
          photos: photos,
          preferredVariant: preferredVariant,
        );
        final stageSize = const TravelBookPhotoStageGeometryService().fit(
          availableWidth: safeWidth,
          availableHeight: safeHeight,
          stageAspectRatio: resolution.layout.stageAspectRatio,
        );
        final imageBySlot = <int, pw.MemoryImage?>{
          for (var index = 0; index < photos.length; index++)
            photos[index].slot: images[index],
        };
        final placements =
            <
              ({
                PhotoBlock photo,
                PhotoLayoutRectSpec rect,
                pw.MemoryImage? image,
              })
            >[
              for (final placement in resolution.placements)
                (
                  photo: placement.photo,
                  rect: placement.rect,
                  image: imageBySlot[placement.photo.slot],
                ),
            ];
        return pw.Center(
          child: pw.SizedBox(
            width: stageSize.width,
            height: stageSize.height,
            child: pw.Stack(
              children: [
                for (final placement in placements)
                  pw.Positioned(
                    left: placement.rect.left * stageSize.width,
                    top: placement.rect.top * stageSize.height,
                    child: pw.SizedBox(
                      width: placement.rect.width * stageSize.width,
                      height: placement.rect.height * stageSize.height,
                      child: _pdfGridCell(
                        theme,
                        <pw.MemoryImage?>[placement.image],
                        0,
                        tonePresentation: tone,
                        dominantColorHex: placement.photo.dominantColorHex,
                        preserveFullImageBounds: true,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<pw.Widget> _buildPdfMemoryScaffold({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
    required pw.Widget hero,
    GridPresentation? gridPresentation,
  }) async {
    final countryLabel = _storyCountryLabel(data);
    final countryFlag = await _loadPdfCountryFlag(data);
    final titleSize = gridPresentation?.titleSize ?? 28;
    final metaSize = gridPresentation?.metaSize ?? 14;
    final noteFontSize =
        TravelBookAdaptiveMemorySurfaceContract.gridBodySizeForFooterDensity(
          gridPresentation?.footerDensity,
        );
    final footerSpacing =
        TravelBookAdaptiveMemorySurfaceContract.scaffoldFooterSpacing;
    final footerInset = gridPresentation?.gridInset ?? 0;
    final footerTitleSize =
        titleSize * (gridPresentation?.footerTitleScale ?? 1.0);
    final footerSurface = _pdfWarmSurface(
      theme,
      tintOpacity: gridPresentation?.surfaceTintOpacity ?? 0.12,
    );
    final footerOpacity = gridPresentation?.footerOpacity ?? 1.0;
    return _pdfPageSurface(
      background: _pdfBackground(theme, data),
      child: pw.Padding(
        padding: const pw.EdgeInsets.all(
          TravelBookAdaptiveMemorySurfaceContract.pagePadding,
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (data.chapterTitle != null &&
                data.chapterTitle!.isNotEmpty &&
                data.chapterTitle != data.title) ...[
              _pdfChapterHeader(theme, data),
              pw.SizedBox(
                height: TravelBookAdaptiveMemorySurfaceContract.chapterSpacing,
              ),
            ],
            pw.Expanded(child: hero),
            if (data.showMemoryMetadata) ...[
              pw.SizedBox(height: footerSpacing),
              pw.Container(
                margin: pw.EdgeInsets.symmetric(horizontal: footerInset),
                padding: pw.EdgeInsets.fromLTRB(
                  gridPresentation == null
                      ? 0
                      : TravelBookAdaptiveMemorySurfaceContract
                            .scaffoldFooterHorizontalPadding,
                  gridPresentation == null
                      ? 0
                      : TravelBookAdaptiveMemorySurfaceContract
                            .scaffoldFooterVerticalPadding,
                  gridPresentation == null
                      ? 0
                      : TravelBookAdaptiveMemorySurfaceContract
                            .scaffoldFooterHorizontalPadding,
                  gridPresentation == null
                      ? 0
                      : TravelBookAdaptiveMemorySurfaceContract
                            .scaffoldFooterVerticalPadding,
                ),
                decoration: gridPresentation == null
                    ? null
                    : pw.BoxDecoration(
                        color: _pdfWithOpacity(footerSurface, footerOpacity),
                        borderRadius: pw.BorderRadius.circular(20),
                      ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (countryLabel != null) ...[
                      pw.Row(
                        mainAxisSize: pw.MainAxisSize.max,
                        children: [
                          _pdfCountryFlagBadge(
                            countryFlag,
                            theme,
                            width: 14,
                            height: 9,
                          ),
                          pw.SizedBox(width: 7),
                          pw.Expanded(
                            child: pw.Text(
                              countryLabel,
                              style: pw.TextStyle(
                                color: _pdfColor(theme.colors.textSecondary),
                                fontSize: math.max(10.0, metaSize - 1),
                                fontWeight: pw.FontWeight.bold,
                                lineSpacing: _pdfExtraLineSpacing(
                                  math.max(10.0, metaSize - 1),
                                  1.18,
                                ),
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 7),
                    ],
                    pw.Text(
                      _localizedMemoryTitle(data),
                      style: _pdfHeadline(theme, size: footerTitleSize)
                          .copyWith(
                            lineSpacing: _pdfExtraLineSpacing(
                              footerTitleSize,
                              1.16,
                            ),
                          ),
                    ),
                    if (data.storyLocationLabel?.trim().isNotEmpty == true) ...[
                      pw.SizedBox(
                        height: TravelBookAdaptiveMemorySurfaceContract
                            .scaffoldLocationSpacing,
                      ),
                      pw.Text(
                        data.storyLocationLabel!.trim(),
                        style: _pdfMuted(theme).copyWith(
                          fontSize: metaSize,
                          lineSpacing: _pdfExtraLineSpacing(metaSize, 1.25),
                        ),
                      ),
                    ],
                    if (data.note?.trim().isNotEmpty == true) ...[
                      pw.SizedBox(
                        height: TravelBookAdaptiveMemorySurfaceContract
                            .scaffoldNarrativeSpacing,
                      ),
                      pw.Text(
                        data.note!.trim(),
                        style: pw.TextStyle(
                          color: _pdfColor(theme.colors.textPrimary),
                          fontSize: noteFontSize,
                          lineSpacing: _pdfExtraLineSpacing(
                            noteFontSize,
                            gridPresentation == null
                                ? 1.34
                                : TravelBookAdaptiveMemorySurfaceContract
                                      .adaptiveGridBodyLineHeight,
                          ),
                        ),
                      ),
                    ],
                    _pdfAdaptiveMemoryMetaFooter(
                      theme,
                      data,
                      includeDate: true,
                      topSpacing: TravelBookAdaptiveMemorySurfaceContract
                          .scaffoldMetadataTopSpacing,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  pw.Widget _pdfAdaptiveMemoryMetaFooter(
    TravelBookThemePack theme,
    TravelBookResolvedPageData data, {
    required bool includeDate,
    double topSpacing = 12,
  }) {
    final date = includeDate ? data.date?.trim() : null;
    final weatherBadge = _storyWeatherBadgeData(data);
    final tripDay = data.tripDayLabel?.trim();
    final hasAny =
        date?.isNotEmpty == true ||
        weatherBadge != null ||
        data.rating != null ||
        tripDay?.isNotEmpty == true;
    if (!hasAny) return pw.SizedBox();

    final accent = _pdfColor(theme.colors.accent);
    final secondary = _pdfColor(theme.colors.textSecondary);
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: topSpacing),
      child: pw.Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          if (date?.isNotEmpty == true)
            pw.Text(
              _upperForTravelBookDisplay(date!, localeTag: data.localeTag),
              style: pw.TextStyle(
                color: secondary,
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.3,
              ),
            ),
          if (weatherBadge != null)
            _pdfWeatherBadge(
              weatherBadge,
              accent: accent,
              textColor: secondary,
              compact: false,
            ),
          if (data.rating != null)
            _pdfRatingBadge(data.rating!, compact: false),
          if (tripDay?.isNotEmpty == true)
            pw.ConstrainedBox(
              constraints: pw.BoxConstraints(
                maxWidth:
                    TravelBookAdaptiveMemorySurfaceContract.footerChipMaxWidth,
              ),
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: accent,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Text(
                  tripDay!,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<pw.MemoryImage?> _loadPdfImage(PhotoBlock? photo) async {
    return _assetResolver.loadPdfImage(
      photo == null ? null : _resolveExportPhotoPath(photo),
    );
  }

  Future<pw.MemoryImage?> _loadPdfCountryFlag(
    TravelBookResolvedPageData data,
  ) async {
    final path = _countryFlagAssetPath(
      data.storyCountryId,
      data.storyCountryName,
    );
    if (path == null) return null;
    try {
      final bytes = await rootBundle.load(path);
      return pw.MemoryImage(bytes.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  Future<List<_PdfImageRun>> _loadPdfFlagImageRuns(
    List<_PdfFlagPlacement> placements,
  ) async {
    final images = <String, pw.MemoryImage>{};
    final runs = <_PdfImageRun>[];
    for (final placement in placements) {
      var image = images[placement.countryCode];
      if (image == null) {
        final path = _countryFlagAssetPath(placement.countryCode, null);
        if (path == null) continue;
        final bytes = await rootBundle.load(path);
        image = pw.MemoryImage(bytes.buffer.asUint8List());
        images[placement.countryCode] = image;
      }
      runs.add(_PdfImageRun(image: image, rect: placement.rect));
    }
    return runs;
  }

  pw.Widget _pdfCountryFlagBadge(
    pw.MemoryImage? image,
    TravelBookThemePack theme, {
    required double width,
    required double height,
  }) {
    if (image == null) {
      return pw.Container(
        width: width,
        height: height,
        decoration: pw.BoxDecoration(
          color: _pdfColor(theme.colors.accent),
          borderRadius: pw.BorderRadius.circular(2),
        ),
      );
    }
    return pw.Container(
      width: width,
      height: height,
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(1.5),
        border: pw.Border.all(color: PdfColor(0, 0, 0, 0.10), width: 0.4),
      ),
      child: pw.ClipRRect(
        horizontalRadius: 1.2,
        verticalRadius: 1.2,
        child: pw.Image(image, fit: pw.BoxFit.fill),
      ),
    );
  }

  Future<ui.Image?> _loadUiImage(PhotoBlock? photo) async {
    return _assetResolver.loadUiImage(
      photo == null ? null : _resolveExportPhotoPath(photo),
    );
  }

  Future<pw.MemoryImage?> _buildMapSnapshot(
    TravelBookResolvedPageData data,
    TravelBookThemePack theme,
  ) async {
    final mapBlock = data.map;
    final pins = mapBlock?.pins ?? const <MapPin>[];
    if (pins.isEmpty || mapBlock == null) return null;
    final bytes = await _mapSnapshotService.renderSnapshot(
      pins: pins,
      theme: theme,
      viewportMode: mapBlock.viewportMode,
      visualStyle: mapBlock.visualStyle,
      showLabels: mapBlock.showLabels,
      localeTag: data.localeTag,
    );
    if (bytes.isEmpty) return null;
    return pw.MemoryImage(bytes);
  }

  Future<_PdfRasterTextLayer?> _renderSummaryWorldMapAtlasImage(
    TravelBookResolvedPageData data,
    TravelBookThemePack theme,
  ) async {
    await _ensureSummaryRasterFontsLoaded();
    final map = data.map;
    if (map == null || map.pins.isEmpty) return null;

    const width = 2100.0;
    const height = 1485.0;
    const pageSize = Size(width, height);
    final atlasMapRect = _AtlasOverviewPainter.mapRectFor(
      pageSize,
      compact: false,
    );
    final atlasBackground = await _loadAtlasBackgroundImage(
      atlasService: _atlasService,
      pins: map.pins,
      pixelSize: atlasMapRect.size,
      viewportMode: map.viewportMode,
      theme: theme,
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final textRuns = <_PdfTextRun>[];
    final painter = _AtlasOverviewPainter(
      data: data,
      theme: theme,
      compact: false,
      atlasImage: atlasBackground?.image,
      atlasViewport: atlasBackground?.viewport,
      paintTypography: false,
      textRuns: textRuns,
    );
    painter.paint(canvas, pageSize);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width.round(), height.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    atlasBackground?.image.dispose();
    image.dispose();
    picture.dispose();
    if (bytes == null) return null;
    return _PdfRasterTextLayer(
      image: pw.MemoryImage(bytes.buffer.asUint8List()),
      sourceSize: pageSize,
      textRuns: textRuns,
    );
  }

  Future<_PdfRasterTextLayer?> _renderSummaryCountriesStatsImage(
    TravelBookResolvedPageData data,
    TravelBookThemePack theme,
  ) async {
    await _ensureSummaryRasterFontsLoaded();
    final recorder = ui.PictureRecorder();
    const width = 2100.0;
    const height = 1485.0;
    final canvas = Canvas(recorder);
    final textRuns = <_PdfTextRun>[];
    final flagPlacements = <_PdfFlagPlacement>[];
    final painter = _SummaryCountriesStatsPainter(
      data: data,
      theme: theme,
      compact: false,
      localeTag: data.localeTag,
      paintTypography: false,
      paintFlags: false,
      textRuns: textRuns,
      flagPlacements: flagPlacements,
    );
    painter.paint(canvas, const Size(width, height));
    final imageRuns = await _loadPdfFlagImageRuns(flagPlacements);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width.round(), height.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    if (bytes == null) return null;
    return _PdfRasterTextLayer(
      image: pw.MemoryImage(bytes.buffer.asUint8List()),
      sourceSize: const Size(width, height),
      textRuns: textRuns,
      imageRuns: imageRuns,
    );
  }

  Future<_PdfRasterTextLayer?> _renderSummaryEditorialImage(
    TravelBookResolvedPageData data,
    TravelBookThemePack theme,
  ) async {
    await _ensureSummaryRasterFontsLoaded();
    final recorder = ui.PictureRecorder();
    const width = 2100.0;
    const height = 1485.0;
    final canvas = Canvas(recorder);
    final assets = await _loadSummaryEditorialAssets(
      data.summaryEditorial,
      loadFlags: false,
    );
    final textRuns = <_PdfTextRun>[];
    final flagPlacements = <_PdfFlagPlacement>[];
    final painter = _SummaryEditorialPainter(
      summary: data.summaryEditorial,
      theme: theme,
      compact: false,
      stopImages: assets.stopImages,
      flagImages: assets.flagImages,
      routeBackdropImage: assets.routeBackdrop,
      brandLogoImage: assets.brandLogo,
      localeTag: data.localeTag,
      paintTypography: false,
      paintFlags: false,
      textRuns: textRuns,
      flagPlacements: flagPlacements,
    );
    painter.paint(canvas, const Size(width, height));
    final imageRuns = await _loadPdfFlagImageRuns(flagPlacements);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width.round(), height.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    for (final image in assets.stopImages.values) {
      image.dispose();
    }
    for (final image in assets.flagImages.values) {
      image.dispose();
    }
    image.dispose();
    picture.dispose();
    if (bytes == null) return null;
    return _PdfRasterTextLayer(
      image: pw.MemoryImage(bytes.buffer.asUint8List()),
      sourceSize: const Size(width, height),
      textRuns: textRuns,
      imageRuns: imageRuns,
    );
  }

  Future<_PdfRasterTextLayer> _renderStoryEditorialPageImage({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
    required bool continuation,
  }) async {
    await _ensureSummaryRasterFontsLoaded();
    final recorder = ui.PictureRecorder();
    const width = TravelBookStorySurfaceContract.rasterPageWidth;
    const height = TravelBookStorySurfaceContract.rasterPageHeight;
    final canvas = Canvas(recorder);
    final textRuns = <_PdfTextRun>[];
    final photoImage = continuation
        ? null
        : await _loadUiImage(data.firstPhoto);
    final countryFlagImage = await _loadCountryFlagUiImage(
      data.storyCountryId,
      data.storyCountryName,
    );
    final countryFlagCode = _resolveFlagCountryCode(
      data.storyCountryId,
      data.storyCountryName,
    );
    if (countryFlagCode != null && countryFlagImage == null) {
      throw StateError(
        'Bundled Travel Book flag could not be decoded for $countryFlagCode.',
      );
    }
    if (!continuation && data.firstPhoto != null && photoImage == null) {
      throw StateError(
        'Adaptive memory media became unavailable before PDF story render: ${data.firstPhoto!.photoId}',
      );
    }
    final painter = _StoryEditorialPainter(
      data: data,
      theme: theme,
      continuation: continuation,
      photoImage: photoImage,
      countryFlagImage: countryFlagImage,
      paintTypography: false,
      textRuns: textRuns,
    );
    painter.paint(canvas, const Size(width, height));
    final picture = recorder.endRecording();
    final image = await picture.toImage(width.round(), height.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    photoImage?.dispose();
    countryFlagImage?.dispose();
    image.dispose();
    picture.dispose();
    if (bytes == null) {
      throw StateError(
        'Canonical adaptive story rasterization returned no PNG bytes.',
      );
    }
    return _PdfRasterTextLayer(
      image: pw.MemoryImage(bytes.buffer.asUint8List()),
      sourceSize: const Size(width, height),
      textRuns: textRuns,
    );
  }

  Future<pw.MemoryImage?> _renderGalleryEditorialPageImage({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final recorder = ui.PictureRecorder();
    const width = 2100.0;
    const height = 1485.0;
    final canvas = Canvas(recorder);
    final uiImages = <ui.Image?>[
      for (final photo in data.photos.take(6)) await _loadUiImage(photo),
    ];
    final painter = _GalleryEditorialPainter(
      photos: data.photos.take(6).toList(growable: false),
      images: uiImages,
      theme: theme,
      rating: data.rating,
    );
    painter.paint(canvas, const Size(width, height));
    final picture = recorder.endRecording();
    final image = await picture.toImage(width.round(), height.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    for (final uiImage in uiImages) {
      uiImage?.dispose();
    }
    image.dispose();
    picture.dispose();
    if (bytes == null) return null;
    return pw.MemoryImage(bytes.buffer.asUint8List());
  }

  TravelBookPdfFontBundle _resolvePdfFonts(
    TravelBookThemePack theme,
    TravelBookPdfFontBundle? custom,
  ) {
    if (custom != null) return custom;
    return switch (theme.id) {
      TravelBookThemeId.vintage => TravelBookPdfFontBundle(
        base: pw.Font.times(),
        bold: pw.Font.timesBold(),
        fallback: const <pw.Font>[],
      ),
      _ => TravelBookPdfFontBundle(
        base: pw.Font.helvetica(),
        bold: pw.Font.helveticaBold(),
        fallback: const <pw.Font>[],
      ),
    };
  }

  pw.TextStyle _pdfHeadline(TravelBookThemePack theme, {required double size}) {
    return pw.TextStyle(
      color: _pdfColor(theme.colors.textPrimary),
      fontSize: size,
      fontWeight: pw.FontWeight.bold,
    );
  }

  pw.TextStyle _pdfMuted(TravelBookThemePack theme) {
    return pw.TextStyle(
      color: _pdfColor(theme.colors.textSecondary),
      fontSize: 11,
    );
  }

  pw.Widget _pdfPageSurface({
    required PdfColor background,
    required pw.Widget child,
  }) {
    return pw.Container(
      width: double.infinity,
      height: double.infinity,
      color: background,
      child: child,
    );
  }

  PdfColor _pdfBackground(
    TravelBookThemePack theme,
    TravelBookResolvedPageData data,
  ) {
    return _pdfColor(theme.colors.background);
  }

  PdfColor _pdfColor(String hex) {
    final normalized = hex.replaceFirst('#', '');
    final value = normalized.length == 6 ? 'FF$normalized' : normalized;
    final color = int.parse(value, radix: 16);
    return PdfColor(
      ((color >> 16) & 0xFF) / 255,
      ((color >> 8) & 0xFF) / 255,
      (color & 0xFF) / 255,
      ((color >> 24) & 0xFF) / 255,
    );
  }

  PdfColor _pdfWithOpacity(PdfColor color, double opacity) {
    return PdfColor(
      color.red,
      color.green,
      color.blue,
      opacity.clamp(0.0, 1.0),
    );
  }

  PdfColor _pdfBlend(PdfColor base, PdfColor tint, double amount) {
    final t = amount.clamp(0.0, 1.0);
    return PdfColor(
      base.red + ((tint.red - base.red) * t),
      base.green + ((tint.green - base.green) * t),
      base.blue + ((tint.blue - base.blue) * t),
      base.alpha,
    );
  }

  PdfColor _pdfWarmSurface(
    TravelBookThemePack theme, {
    required double tintOpacity,
  }) {
    return _pdfBlend(
      _pdfColor(theme.colors.surface),
      _pdfColor(theme.colors.background),
      tintOpacity,
    );
  }

  PdfColor _pdfWarmBorder(
    TravelBookThemePack theme, {
    required double opacity,
  }) {
    final blended = _pdfBlend(
      _pdfColor(theme.colors.divider),
      _pdfColor(theme.colors.accent),
      0.12,
    );
    return _pdfWithOpacity(blended, opacity);
  }

  double _pdfExtraLineSpacing(double fontSize, double height) {
    return fontSize * (height - 1.0);
  }

  pw.Widget _pdfStatTile(
    TravelBookThemePack theme,
    String label,
    String value,
  ) {
    return pw.Container(
      width: 240,
      padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: pw.BoxDecoration(
        color: _pdfColor(theme.colors.surface),
        borderRadius: pw.BorderRadius.circular(16),
        border: pw.Border.all(color: _pdfColor(theme.colors.divider)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              color: _pdfColor(theme.colors.textPrimary),
              fontSize: 32,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(label, style: _pdfMuted(theme).copyWith(fontSize: 14)),
        ],
      ),
    );
  }

  pw.Widget _pdfCaptionCard(
    TravelBookThemePack theme,
    TravelBookResolvedPageData data, {
    TravelBookLayoutVariant? variant,
    pw.MemoryImage? countryFlag,
  }) {
    final countryLabel = _storyCountryLabel(data);
    final hasNote = data.note != null && data.note!.isNotEmpty;
    final presentation = _renderPresentation.resolveCaption(
      variant: variant,
      compact: false,
    );
    final metaLine = _metaLine(data);
    final accentWidth = presentation.surfaceMode == CaptionSurfaceMode.openStory
        ? 54.0
        : 40.0;
    final warmSurface = _pdfWarmSurface(
      theme,
      tintOpacity: presentation.surfaceTintOpacity,
    );
    final content = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.start,
      children: [
        if (countryLabel != null) ...[
          pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              _pdfCountryFlagBadge(countryFlag, theme, width: 14, height: 8),
              pw.SizedBox(width: 7),
              pw.Expanded(
                child: pw.Text(
                  countryLabel,
                  style: pw.TextStyle(
                    color: _pdfColor(theme.colors.textSecondary),
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    lineSpacing: _pdfExtraLineSpacing(10, 1.18),
                    letterSpacing: 0.65,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 7),
        ],
        if (presentation.showOverlineMeta && metaLine != null) ...[
          pw.Text(
            metaLine,
            style: pw.TextStyle(
              color: _pdfColor(theme.colors.textSecondary),
              fontSize: presentation.metaSize,
              lineSpacing: _pdfExtraLineSpacing(presentation.metaSize, 1.3),
              letterSpacing: 0.4,
            ),
          ),
          pw.SizedBox(height: presentation.metaBottomSpacing),
        ],
        if (presentation.showAccentRule) ...[
          _pdfAccentRule(
            theme,
            width: accentWidth,
            opacity: presentation.accentOpacity == 0
                ? 0.88
                : presentation.accentOpacity,
          ),
          pw.SizedBox(height: presentation.dividerSpacing),
        ],
        pw.ConstrainedBox(
          constraints: pw.BoxConstraints(
            maxWidth:
                TravelBookAdaptiveMemorySurfaceContract.captionTextBaseWidth *
                presentation.maxTextWidthFactor,
          ),
          child: pw.Text(
            _localizedMemoryTitle(data),
            style: pw.TextStyle(
              color: _pdfColor(theme.colors.textPrimary),
              fontSize: presentation.titleSize,
              fontWeight: pw.FontWeight.bold,
              lineSpacing: _pdfExtraLineSpacing(
                presentation.titleSize,
                presentation.surfaceMode == CaptionSurfaceMode.openStory
                    ? 1.22
                    : 1.14,
              ),
            ),
          ),
        ),
        if (hasNote) ...[
          pw.SizedBox(height: presentation.titleBottomSpacing),
          pw.ConstrainedBox(
            constraints: pw.BoxConstraints(
              maxWidth:
                  TravelBookAdaptiveMemorySurfaceContract.captionTextBaseWidth *
                  presentation.maxTextWidthFactor,
            ),
            child: pw.Text(
              data.note!,
              style: pw.TextStyle(
                color: _pdfColor(theme.colors.textPrimary),
                fontSize: presentation.bodySize,
                lineSpacing: _pdfExtraLineSpacing(
                  presentation.bodySize,
                  presentation.bodyLineHeight,
                ),
              ),
            ),
          ),
        ],
        if (!presentation.showOverlineMeta && metaLine != null) ...[
          pw.SizedBox(height: presentation.footerTopSpacing),
          pw.Text(
            metaLine,
            style: pw.TextStyle(
              color: _pdfColor(theme.colors.textSecondary),
              fontSize: presentation.metaSize,
              letterSpacing: 0.2,
            ),
          ),
        ],
        _pdfAdaptiveMemoryMetaFooter(
          theme,
          data,
          includeDate: false,
          topSpacing: presentation.footerTopSpacing,
        ),
      ],
    );
    if (presentation.surfaceMode == CaptionSurfaceMode.openStory) {
      return pw.Padding(
        padding: pw.EdgeInsets.symmetric(
          horizontal: presentation.padding,
          vertical: presentation.padding * 0.4,
        ),
        child: content,
      );
    }
    return pw.Container(
      padding: pw.EdgeInsets.all(presentation.padding),
      decoration: pw.BoxDecoration(
        color: warmSurface,
        borderRadius: pw.BorderRadius.circular(presentation.cornerRadius),
        border: presentation.borderOpacity <= 0
            ? null
            : pw.Border.all(
                color: _pdfWarmBorder(
                  theme,
                  opacity: presentation.borderOpacity,
                ),
                width: 0.65,
              ),
      ),
      child: content,
    );
  }

  pw.Widget _pdfAccentRule(
    TravelBookThemePack theme, {
    double width = 42,
    double opacity = 1,
  }) {
    return pw.Container(
      width: width,
      height: 1.6,
      color: _pdfWithOpacity(_pdfColor(theme.colors.accent), opacity),
    );
  }

  String? _metaLine(TravelBookResolvedPageData data) {
    final parts = <String>[];
    final location = data.location?.trim();
    final date = data.date?.trim();
    if (location != null && location.isNotEmpty) {
      parts.add(location);
    }
    if (date != null && date.isNotEmpty) {
      parts.add(date);
    }
    if (parts.isEmpty) return null;
    return parts.join(' - ');
  }

  String? _chapterMetaLine(TravelBookResolvedPageData data) {
    final parts = <String>[];
    final date = data.chapterDate?.trim();
    final subtitle = data.subtitle?.trim();
    if (date != null && date.isNotEmpty) {
      parts.add(date);
    }
    if (subtitle != null && subtitle.isNotEmpty) {
      parts.add(subtitle);
    }
    if (parts.isEmpty) return null;
    return parts.join(' - ');
  }

  pw.Widget _pdfChapterHeader(
    TravelBookThemePack theme,
    TravelBookResolvedPageData data,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(data.chapterTitle ?? '', style: _pdfHeadline(theme, size: 18)),
        if (data.chapterDate != null && data.chapterDate!.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            data.chapterDate!,
            style: _pdfMuted(theme).copyWith(fontSize: 11),
          ),
        ],
        if (data.chapterSummary != null && data.chapterSummary!.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          pw.Text(
            data.chapterSummary!,
            maxLines: 3,
            style: pw.TextStyle(
              color: _pdfColor(theme.colors.textPrimary),
              fontSize: 11,
              lineSpacing: 3,
            ),
          ),
        ],
        if (data.chapterStats != null && data.chapterStats!.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            data.chapterStats!,
            style: _pdfMuted(theme).copyWith(fontSize: 10),
          ),
        ],
      ],
    );
  }

  pw.Widget _pdfGridCell(
    TravelBookThemePack theme,
    List<pw.MemoryImage?> images,
    int index, {
    required PageTonePresentation tonePresentation,
    String? dominantColorHex,
    bool preserveFullImageBounds = false,
  }) {
    if (index < images.length && images[index] != null) {
      final treatment = _renderImageTreatment.resolveSecondaryPhoto(
        tone: tonePresentation.tone,
      );
      final body = pw.Container(
        color: _pdfPhotoBackdropColor(theme, dominantColorHex, treatment),
        child: pw.Image(images[index]!, fit: _pdfFitFor(treatment.fitMode)),
      );
      if (preserveFullImageBounds) return body;
      return pw.ClipRRect(
        horizontalRadius: 18,
        verticalRadius: 18,
        child: body,
      );
    }
    return _pdfEmptyPhoto(theme);
  }

  pw.Widget _pdfEmptyPhoto(TravelBookThemePack theme) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        color: _pdfColor(theme.colors.surface),
        borderRadius: pw.BorderRadius.circular(18),
      ),
    );
  }

  pw.Widget _pdfFallbackBlock({
    required String text,
    required PdfColor textColor,
    required PdfColor background,
  }) {
    return pw.Container(
      color: background,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 28),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          color: textColor,
          fontSize: 22,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  Future<pw.Widget> _buildPdfIntroWelcomeTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final profileImage = await _loadPdfImage(data.firstPhoto);
    return _pdfPageSurface(
      background: _pdfBackground(theme, data),
      child: pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 80),
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (profileImage != null) ...[
              pw.Container(
                width: 92,
                height: 92,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(
                    color: _pdfColor(theme.colors.divider),
                    width: 1,
                  ),
                ),
                child: pw.ClipOval(
                  child: pw.Image(profileImage, fit: pw.BoxFit.cover),
                ),
              ),
              pw.SizedBox(height: 22),
            ],
            pw.Text(
              data.titleOr('Welcome'),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                color: _pdfColor(theme.colors.textPrimary),
                fontSize: 42,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            if (data.date != null) ...[
              pw.SizedBox(height: 16),
              pw.Text(
                data.date!,
                style: _pdfMuted(theme).copyWith(fontSize: 16),
              ),
            ],
            if (data.author != null && data.author!.isNotEmpty) ...[
              pw.SizedBox(height: 10),
              pw.Text(
                data.author!,
                style: _pdfMuted(
                  theme,
                ).copyWith(fontSize: 14, color: _pdfColor(theme.colors.accent)),
              ),
            ],
            pw.SizedBox(height: 60),
            pw.Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: pw.WrapAlignment.center,
              children: [
                for (final stat in data.stats)
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: pw.BoxDecoration(
                      color: _pdfColor(theme.colors.surface),
                      borderRadius: pw.BorderRadius.circular(20),
                    ),
                    child: pw.Text(
                      '${stat.value} ${stat.label}',
                      style: pw.TextStyle(
                        color: _pdfColor(theme.colors.textPrimary),
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            if (data.subtitle != null && data.subtitle!.isNotEmpty) ...[
              pw.SizedBox(height: 40),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: pw.BoxDecoration(
                  border: pw.Border(
                    top: pw.BorderSide(
                      color: _pdfColor(theme.colors.divider),
                      width: 0.5,
                    ),
                  ),
                ),
                child: pw.Text(
                  data.subtitle!,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    color: _pdfColor(theme.colors.textSecondary),
                    fontSize: 13,
                    lineSpacing: 4,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<pw.Widget> _buildPdfSectionDividerCityTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final photo = await _loadPdfImage(data.firstPhoto);
    final isSummaryHeavy =
        data.layoutVariant == TravelBookLayoutVariant.sectionSummaryHeavy;
    final openerPresentation = _renderPresentation.resolveOpener(
      variant: data.layoutVariant,
      hasPhoto: photo != null,
      hasSummary:
          data.chapterSummary != null && data.chapterSummary!.isNotEmpty,
      compact: false,
    );
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    final textPanel = _pdfSectionDividerText(
      theme,
      data,
      presentation: openerPresentation,
      emphasizeSummary: isSummaryHeavy,
    );
    return _pdfPageSurface(
      background: _pdfBackground(theme, data),
      child: pw.Padding(
        padding: pw.EdgeInsets.fromLTRB(
          32,
          24 + openerPresentation.topPadding,
          32,
          24 + openerPresentation.bottomPadding,
        ),
        child: photo == null
            ? pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.ConstrainedBox(
                  constraints: pw.BoxConstraints(
                    minHeight: 160 * openerPresentation.minTextWeight,
                  ),
                  child: textPanel,
                ),
              )
            : isSummaryHeavy ||
                  openerPresentation.layoutMode != OpenerLayoutMode.photoLead
            ? pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: openerPresentation.textFlex,
                    child: textPanel,
                  ),
                  pw.SizedBox(width: 20),
                  pw.Expanded(
                    flex: openerPresentation.imageFlex,
                    child: _pdfBackgroundPhotoFrame(
                      theme: theme,
                      tonePresentation: tone,
                      photoBlock: data.firstPhoto,
                      image: photo,
                      radius: 18,
                    ),
                  ),
                ],
              )
            : pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: openerPresentation.imageFlex,
                    child: _pdfBackgroundPhotoFrame(
                      theme: theme,
                      tonePresentation: tone,
                      photoBlock: data.firstPhoto,
                      image: photo,
                      radius: 18,
                    ),
                  ),
                  pw.SizedBox(height: 28),
                  pw.ConstrainedBox(
                    constraints: pw.BoxConstraints(
                      minHeight: 140 * openerPresentation.minTextWeight,
                    ),
                    child: textPanel,
                  ),
                ],
              ),
      ),
    );
  }

  pw.Widget _pdfSectionDividerText(
    TravelBookThemePack theme,
    TravelBookResolvedPageData data, {
    required OpenerPresentation presentation,
    bool emphasizeSummary = false,
  }) {
    final metaLine = _chapterMetaLine(data);
    return pw.Container(
      constraints: pw.BoxConstraints(
        minHeight: 180 * presentation.minTextWeight,
      ),
      padding: pw.EdgeInsets.fromLTRB(
        24,
        22 + presentation.topPadding,
        24,
        18 + presentation.bottomPadding,
      ),
      decoration: pw.BoxDecoration(
        color: _pdfWarmSurface(
          theme,
          tintOpacity: presentation.panelTintOpacity,
        ),
        borderRadius: pw.BorderRadius.circular(24),
        border: pw.Border.all(
          color: _pdfWarmBorder(theme, opacity: 0.08),
          width: 0.8,
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (metaLine != null) ...[
            pw.Text(
              metaLine,
              style: _pdfMuted(
                theme,
              ).copyWith(fontSize: presentation.metaSize, letterSpacing: 0.3),
            ),
            pw.SizedBox(height: 12),
          ],
          _pdfAccentRule(
            theme,
            width: presentation.accentRuleLength,
            opacity: 0.82,
          ),
          pw.SizedBox(height: 16),
          pw.ConstrainedBox(
            constraints: pw.BoxConstraints(
              maxWidth: 480 * presentation.titleMaxWidthFactor,
            ),
            child: pw.Text(
              data.chapterTitle ?? data.titleOr('Section'),
              style: _pdfHeadline(
                theme,
                size: emphasizeSummary
                    ? presentation.titleSize
                    : presentation.titleSize + 3,
              ),
            ),
          ),
          if (data.subtitle != null && data.subtitle!.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            pw.Text(
              data.subtitle!,
              style: _pdfMuted(
                theme,
              ).copyWith(fontSize: presentation.metaSize + 1),
            ),
          ],
          if (data.chapterSummary != null &&
              data.chapterSummary!.isNotEmpty) ...[
            pw.SizedBox(height: emphasizeSummary ? 20 : 16),
            pw.ConstrainedBox(
              constraints: pw.BoxConstraints(
                maxWidth: 480 * presentation.summaryMaxWidthFactor,
              ),
              child: pw.Text(
                data.chapterSummary!,
                style: pw.TextStyle(
                  color: _pdfColor(theme.colors.textPrimary),
                  fontSize: presentation.summarySize,
                  lineSpacing: _pdfExtraLineSpacing(
                    presentation.summarySize,
                    1.46,
                  ),
                ),
              ),
            ),
          ],
          if (data.chapterStats != null && data.chapterStats!.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              data.chapterStats!,
              style: _pdfMuted(theme).copyWith(fontSize: presentation.metaSize),
            ),
          ],
        ],
      ),
    );
  }

  Future<pw.Widget> _buildPdfDaySummaryCompactTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final images = await Future.wait(data.photos.map(_loadPdfImage));
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );

    return _pdfPageSurface(
      background: _pdfBackground(theme, data),
      child: pw.Padding(
        padding: const pw.EdgeInsets.all(32),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            pw.Text(
              data.titleOr(TravelBookEditorialCopy.daySummaryTitle),
              style: _pdfHeadline(theme, size: 36),
            ),
            if (data.date != null) ...[
              pw.SizedBox(height: 12),
              pw.Text(
                data.date!,
                style: _pdfMuted(theme).copyWith(fontSize: 16),
              ),
            ],
            pw.SizedBox(height: 36),
            if (data.note != null)
              pw.Text(
                data.note!,
                style: pw.TextStyle(
                  color: _pdfColor(theme.colors.textPrimary),
                  fontSize: 15,
                  lineSpacing: 8,
                ),
              ),
            pw.SizedBox(height: 48),
            if (images.isNotEmpty)
              pw.SizedBox(
                height: 140,
                child: pw.Row(
                  children: [
                    for (int i = 0; i < images.length && i < 4; i++) ...[
                      pw.Expanded(
                        child: _pdfGridCell(
                          theme,
                          images,
                          i,
                          tonePresentation: tone,
                        ),
                      ),
                      if (i < images.length - 1 && i < 3)
                        pw.SizedBox(width: 16),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<pw.Widget> _buildPdfMemoryTrioTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final images = await Future.wait([
      for (final photo in data.photos.take(3)) _loadPdfImage(photo),
    ]);
    final presentation = _renderPresentation.resolveGrid(
      variant: data.layoutVariant,
      compact: false,
      hasNarrative: data.note?.trim().isNotEmpty == true,
    );
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    return _buildPdfMemoryScaffold(
      data: data,
      theme: theme,
      gridPresentation: presentation,
      hero: _buildPdfAdaptivePhotoStage(
        data: data,
        theme: theme,
        images: images,
        tone: tone,
        preferredVariant: data.layoutVariant,
      ),
    );
  }

  Future<pw.Widget> _buildPdfHighlightsMosaicTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
  }) async {
    final images = await Future.wait(data.photos.map(_loadPdfImage));
    final presentation = _renderPresentation.resolveGrid(
      variant: data.layoutVariant,
      compact: false,
      hasNarrative: data.note?.trim().isNotEmpty == true,
    );
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    final photoGrid = switch (data.layoutVariant) {
      TravelBookLayoutVariant.highlightsFour => pw.Column(
        children: [
          pw.Expanded(
            child: pw.Row(
              children: [
                for (int i = 0; i < 2; i++) ...[
                  if (i > 0) pw.SizedBox(width: presentation.gap),
                  pw.Expanded(
                    child: _pdfGridCell(
                      theme,
                      images,
                      i,
                      tonePresentation: tone,
                    ),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(height: presentation.gap),
          pw.Expanded(
            child: pw.Row(
              children: [
                for (int i = 2; i < 4; i++) ...[
                  if (i > 2) pw.SizedBox(width: presentation.gap),
                  pw.Expanded(
                    child: _pdfGridCell(
                      theme,
                      images,
                      i,
                      tonePresentation: tone,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      TravelBookLayoutVariant.highlightsThree => pw.Column(
        children: [
          pw.Expanded(
            flex: 6,
            child: _pdfGridCell(theme, images, 0, tonePresentation: tone),
          ),
          pw.SizedBox(height: presentation.gap),
          pw.Expanded(
            flex: 4,
            child: pw.Row(
              children: [
                for (int i = 1; i < 3; i++) ...[
                  if (i > 1) pw.SizedBox(width: presentation.gap),
                  pw.Expanded(
                    child: _pdfGridCell(
                      theme,
                      images,
                      i,
                      tonePresentation: tone,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      _ => pw.Column(
        children: [
          pw.Expanded(
            child: pw.Row(
              children: [
                for (int i = 0; i < 3; i++) ...[
                  if (i > 0) pw.SizedBox(width: presentation.gap),
                  pw.Expanded(
                    child: _pdfGridCell(
                      theme,
                      images,
                      i,
                      tonePresentation: tone,
                    ),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(height: presentation.gap),
          pw.Expanded(
            child: pw.Row(
              children: [
                for (int i = 3; i < 6; i++) ...[
                  if (i > 3) pw.SizedBox(width: presentation.gap),
                  pw.Expanded(
                    child: _pdfGridCell(
                      theme,
                      images,
                      i,
                      tonePresentation: tone,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    };

    return _pdfPageSurface(
      background: _pdfBackground(theme, data),
      child: pw.Padding(
        padding: pw.EdgeInsets.all(32 + presentation.gridInset),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              presentation.headerStyle == GridHeaderStyle.recap
                  ? 'Trip recap'
                  : 'Curated selection',
              style: _pdfMuted(
                theme,
              ).copyWith(fontSize: presentation.metaSize, letterSpacing: 0.6),
            ),
            pw.SizedBox(height: 8),
            _pdfAccentRule(
              theme,
              width: presentation.headerStyle == GridHeaderStyle.recap
                  ? 56
                  : 42,
              opacity: 0.84,
            ),
            pw.SizedBox(height: presentation.headerBottomSpacing),
            pw.Text(
              data.titleOr(TravelBookEditorialCopy.highlightsTitle),
              style: _pdfHeadline(
                theme,
                size: presentation.titleSize * presentation.footerTitleScale,
              ),
            ),
            pw.SizedBox(height: 24),
            pw.Expanded(child: photoGrid),
          ],
        ),
      ),
    );
  }

  Future<pw.Widget> _buildPdfClosingReflectionTemplate({
    required TravelBookResolvedPageData data,
    required TravelBookThemePack theme,
    required String localeTag,
  }) async {
    final background = _pdfWarmSurface(theme, tintOpacity: 0.08);
    final accent = _pdfColor(theme.colors.accent);
    final primary = _pdfColor(theme.colors.textPrimary);
    final decorationBytes = await _loadClosingEditorialDecorationBytes();
    final decoration = decorationBytes == null
        ? null
        : pw.MemoryImage(decorationBytes);
    final brandLogoBytes = await _loadTravelBookBrandLogoBytes();
    final brandLogo = brandLogoBytes == null
        ? null
        : pw.MemoryImage(brandLogoBytes);
    final copy = TravelBookEditorialCopy.forLocale(localeTag);
    final brandSecondary =
        data.textByField['brandSecondary']?.displayValue ?? copy.brandSecondary;
    final signOffTitle = data.titleOr(brandSecondary);
    final signOffDate = _closingDateLine(data) ?? _closingFallbackYear(data);
    final footer = data.branding?.trim().isNotEmpty == true
        ? data.branding!.trim()
        : copy.brandFooter;
    final footerYear = _yearFromDate(signOffDate);
    final headline = _closingHeadlineParts(data, copy);

    return _pdfPageSurface(
      background: background,
      child: pw.Stack(
        children: [
          if (decoration != null)
            pw.Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: pw.SizedBox(
                width: 392,
                child: pw.Image(decoration, fit: pw.BoxFit.cover),
              ),
            )
          else
            ..._buildPdfClosingFallbackDecoration(accent),
          pw.Positioned(
            left: 42,
            top: 76,
            child: pw.SizedBox(
              width: 368,
              height: 176,
              child: pw.FittedBox(
                fit: pw.BoxFit.scaleDown,
                alignment: pw.Alignment.topLeft,
                child: pw.SizedBox(
                  width: 368,
                  child: pw.RichText(
                    text: pw.TextSpan(
                      children: [
                        pw.TextSpan(
                          text: headline.lead,
                          style: pw.TextStyle(
                            color: primary,
                            fontSize: 55,
                            lineSpacing: 1.0,
                            letterSpacing: -1.2,
                          ),
                        ),
                        pw.TextSpan(
                          text: headline.accent,
                          style: pw.TextStyle(
                            color: accent,
                            fontSize: 55,
                            lineSpacing: 1.0,
                            letterSpacing: -1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          pw.Positioned(
            left: 42,
            top: 252,
            child: _buildPdfClosingStarRule(accent),
          ),
          pw.Positioned(
            left: 42,
            top: 286,
            child: pw.SizedBox(
              width: 296,
              height: 142,
              child: pw.FittedBox(
                fit: pw.BoxFit.scaleDown,
                alignment: pw.Alignment.topLeft,
                child: pw.SizedBox(
                  width: 296,
                  child: pw.Text(
                    _closingReflectionText(data, copy),
                    maxLines: 10,
                    overflow: pw.TextOverflow.clip,
                    style: pw.TextStyle(
                      color: primary,
                      fontSize: 15.4,
                      lineSpacing: 1.35,
                    ),
                  ),
                ),
              ),
            ),
          ),
          pw.Positioned(
            left: 42,
            bottom: 83,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (brandLogo != null)
                  pw.ClipRRect(
                    horizontalRadius: 4,
                    verticalRadius: 4,
                    child: pw.Image(brandLogo, width: 16, height: 16),
                  )
                else
                  pw.Text(
                    'MM',
                    style: pw.TextStyle(color: accent, fontSize: 8),
                  ),
                pw.SizedBox(width: 14),
                pw.Container(
                  width: 1,
                  height: 48,
                  color: _pdfWithOpacity(accent, 0.45),
                ),
                pw.SizedBox(width: 20),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.SizedBox(
                      width: 240,
                      child: pw.Text(
                        signOffTitle,
                        maxLines: 1,
                        style: pw.TextStyle(color: accent, fontSize: 16.4),
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      signOffDate,
                      maxLines: 1,
                      style: pw.TextStyle(color: primary, fontSize: 13.2),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.Positioned(
            left: 42,
            bottom: 30,
            child: pw.Text(
              '$footer · $footerYear',
              style: pw.TextStyle(color: accent, fontSize: 10.4),
            ),
          ),
        ],
      ),
    );
  }

  List<pw.Widget> _buildPdfClosingFallbackDecoration(PdfColor accent) {
    return [
      pw.Positioned(
        right: -40,
        bottom: -30,
        child: pw.SizedBox(
          width: 420,
          height: 230,
          child: pw.Container(
            decoration: pw.BoxDecoration(
              color: _pdfWithOpacity(accent, 0.045),
              borderRadius: pw.BorderRadius.circular(128),
            ),
          ),
        ),
      ),
      pw.Positioned(
        right: 88,
        top: 126,
        child: _buildPdfClosingCompass(accent),
      ),
      ..._buildPdfClosingDottedRoute(accent),
    ];
  }

  pw.Widget _buildPdfClosingCompass(PdfColor accent) {
    return pw.Container(
      width: 88,
      height: 88,
      decoration: pw.BoxDecoration(
        shape: pw.BoxShape.circle,
        border: pw.Border.all(
          color: _pdfWithOpacity(accent, 0.22),
          width: 0.65,
        ),
      ),
      child: pw.Center(
        child: pw.Text(
          '*',
          style: pw.TextStyle(
            color: _pdfWithOpacity(accent, 0.58),
            fontSize: 38,
          ),
        ),
      ),
    );
  }

  pw.Widget _buildPdfClosingStarRule(PdfColor accent) {
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Container(
          width: 24,
          height: 0.7,
          color: _pdfWithOpacity(accent, 0.72),
        ),
        pw.SizedBox(width: 6),
        pw.Text('*', style: pw.TextStyle(color: accent, fontSize: 10)),
        pw.SizedBox(width: 6),
        pw.Container(
          width: 24,
          height: 0.7,
          color: _pdfWithOpacity(accent, 0.72),
        ),
      ],
    );
  }

  List<pw.Widget> _buildPdfClosingDottedRoute(PdfColor accent) {
    const points = <List<double>>[
      [420, 286],
      [438, 270],
      [462, 270],
      [490, 278],
      [520, 272],
      [548, 246],
      [572, 200],
    ];
    return [
      for (final point in points)
        pw.Positioned(
          left: point[0],
          top: point[1],
          child: pw.Container(
            width: 2.5,
            height: 2.5,
            decoration: pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              color: _pdfWithOpacity(accent, 0.34),
            ),
          ),
        ),
      pw.Positioned(
        left: 570,
        top: 246,
        child: pw.Container(
          width: 5,
          height: 5,
          decoration: pw.BoxDecoration(
            shape: pw.BoxShape.circle,
            color: _pdfWithOpacity(accent, 0.80),
          ),
        ),
      ),
    ];
  }

  String _closingReflectionText(
    TravelBookResolvedPageData data,
    TravelBookEditorialCopySet copy,
  ) {
    final note = data.textByField['closingReflection']?.displayValue.trim();
    if (note == null || note.isEmpty) {
      return copy.defaultClosingReflectionText;
    }
    if (_isGeneratedDefaultClosingReflection(note, copy)) {
      return copy.defaultClosingReflectionText;
    }
    return _boundedClosingCopy(
      _normalizeGeneratedClosingCopy(note),
      TravelBookBookSettings.closingReflectionTextMaxLength,
    );
  }

  String? _closingDateLine(TravelBookResolvedPageData data) {
    final subtitle = data.subtitle?.trim();
    if (subtitle != null && subtitle.isNotEmpty) return subtitle;
    final date = data.date?.trim();
    if (date != null && date.isNotEmpty) return date;
    return null;
  }

  String _closingFallbackYear(TravelBookResolvedPageData data) {
    final footer = data.branding ?? data.subtitle ?? data.date ?? '';
    final match = RegExp(r'(20\d{2}|19\d{2})').firstMatch(footer);
    return match?.group(0) ?? DateTime.now().year.toString();
  }

  String _yearFromDate(String date) {
    final match = RegExp(r'(20\d{2}|19\d{2})').firstMatch(date);
    return match?.group(0) ?? date;
  }
}
