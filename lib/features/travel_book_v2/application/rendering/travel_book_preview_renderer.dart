part of '../travel_book_render_service.dart';

class _TravelBookPreviewRenderer {
  final TravelBookAtlasService _atlasService;
  const _TravelBookPreviewRenderer({
    TravelBookAtlasService atlasService = const TravelBookAtlasService(),
  }) : _atlasService = atlasService;
  Widget buildPreviewBody({
    required TravelBookPageSpec spec,
    required TravelBookThemePack theme,
    bool compact = false,
    String? localeTag,
  }) {
    final data = _pageResolver.resolve(spec, localeTag: localeTag);
    return switch (spec.templateId) {
      TravelBookTemplateId.coverHero => _PreviewCoverTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.summaryInfographic => _PreviewSummaryTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.summaryCountriesStats =>
        _PreviewSummaryCountriesStatsTemplate(
          data: data,
          theme: theme,
          compact: compact,
        ),
      TravelBookTemplateId.summaryEditorial => _PreviewSummaryEditorialTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.summaryWorldMap => _PreviewSummaryWorldMapTemplate(
        data: data,
        theme: theme,
        compact: compact,
        atlasService: _atlasService,
      ),
      TravelBookTemplateId.memoryStoryOpener =>
        _PreviewMemoryStoryOpenerTemplate(
          data: data,
          theme: theme,
          compact: compact,
        ),
      TravelBookTemplateId.memoryStoryContinuation =>
        _PreviewMemoryStoryContinuationTemplate(
          data: data,
          theme: theme,
          compact: compact,
        ),
      TravelBookTemplateId.memoryGallery1up ||
      TravelBookTemplateId.memoryGallery2up ||
      TravelBookTemplateId.memoryGallery3up ||
      TravelBookTemplateId.memoryGallery4up ||
      TravelBookTemplateId.memoryGallery5up ||
      TravelBookTemplateId.memoryGallery6up => _PreviewMemoryGalleryTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.memoryFullBleed => _PreviewMemoryFullBleedTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.memoryHeroCaption =>
        _PreviewMemoryHeroCaptionTemplate(
          data: data,
          theme: theme,
          compact: compact,
        ),
      TravelBookTemplateId.memoryDuo => _PreviewMemoryDuoTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.memoryQuad => _PreviewMemoryQuadTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.introWelcome => _PreviewIntroWelcomeTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.sectionDividerCity =>
        _PreviewSectionDividerCityTemplate(
          data: data,
          theme: theme,
          compact: compact,
        ),
      TravelBookTemplateId.daySummaryCompact =>
        _PreviewDaySummaryCompactTemplate(
          data: data,
          theme: theme,
          compact: compact,
        ),
      TravelBookTemplateId.memoryNarrative => _PreviewDaySummaryCompactTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.memoryTrio => _PreviewMemoryTrioTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.highlightsMosaic => _PreviewHighlightsMosaicTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.closingReflection =>
        _PreviewClosingReflectionTemplate(
          data: data,
          theme: theme,
          compact: compact,
        ),
      TravelBookTemplateId.mapSnapshot => _PreviewMapTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
      TravelBookTemplateId.quoteSimple => _PreviewQuoteTemplate(
        data: data,
        theme: theme,
        compact: compact,
      ),
    };
  }
}

class _PreviewSummaryTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;
  const _PreviewSummaryTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.titleOr(TravelBookEditorialCopy.summaryTripTitle),
          style: TextStyle(
            color: travelBookColorFromHex(theme.colors.textPrimary),
            fontSize: compact ? 22 : 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (data.date != null && data.date!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            data.date!,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textSecondary),
              fontSize: compact ? 11 : 14,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final stat in data.stats.take(compact ? 4 : 6))
                _PreviewStatTile(
                  label: stat.label,
                  value: stat.value,
                  theme: theme,
                  compact: compact,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PreviewSummaryWorldMapTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;
  final TravelBookAtlasService atlasService;
  const _PreviewSummaryWorldMapTemplate({
    required this.data,
    required this.theme,
    required this.compact,
    required this.atlasService,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasSize = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 1400,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 990,
        );
        final devicePixelRatio =
            (MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1.5)
                .clamp(1.0, 2.0)
                .toDouble();
        final pixelRatio = canvasSize.width >= 1200 ? 1.0 : devicePixelRatio;
        final mapRect = _AtlasOverviewPainter.mapRectFor(
          canvasSize,
          compact: compact,
        );
        final pixelSize = Size(
          math.max(mapRect.width * pixelRatio, 480),
          math.max(mapRect.height * pixelRatio, 320),
        );
        final pins = data.map?.pins ?? const <MapPin>[];
        return FutureBuilder<_AtlasBackgroundImage?>(
          future: _loadCachedPreviewAtlasBackgroundImage(
            atlasService: atlasService,
            pins: pins,
            pixelSize: pixelSize,
            viewportMode:
                data.map?.viewportMode ?? TravelBookMapViewportMode.fitRoute,
            theme: theme,
          ),
          builder: (context, snapshot) {
            final atlas = snapshot.data;
            return CustomPaint(
              painter: _AtlasOverviewPainter(
                data: data,
                theme: theme,
                compact: compact,
                atlasImage: atlas?.image,
                atlasViewport: atlas?.viewport,
              ),
              child: const SizedBox.expand(),
            );
          },
        );
      },
    );
  }
}

class _PreviewMemoryStoryOpenerTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewMemoryStoryOpenerTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    if (!compact) {
      return _PreviewStoryEditorialCanvas(
        data: data,
        theme: theme,
        continuation: false,
      );
    }

    final surface = travelBookColorFromHex(theme.colors.background);
    final photo = data.firstPhoto;
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    final textColumn = _PreviewStoryTextColumn(
      data: data,
      theme: theme,
      compact: compact,
      continuation: false,
    );

    return Container(
      color: surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pageWidth = constraints.maxWidth;
          final pageHeight = constraints.maxHeight;
          if (!pageWidth.isFinite ||
              !pageHeight.isFinite ||
              pageWidth <= 0 ||
              pageHeight <= 0) {
            return textColumn;
          }

          final horizontalInset = compact
              ? 14.0
              : TravelBookStorySurfaceContract.horizontalInsetForWidth(
                  pageWidth,
                );
          final verticalInset = compact
              ? 14.0
              : TravelBookStorySurfaceContract.verticalInsetForHeight(
                  pageHeight,
                );
          final contentWidth = math.max(1.0, pageWidth - (horizontalInset * 2));
          final contentHeight = math.max(1.0, pageHeight - (verticalInset * 2));

          if (photo == null) {
            final textWidth = compact
                ? contentWidth * 0.56
                : math.min(
                    contentWidth,
                    TravelBookStorySurfaceContract.textOnlyWidthForWidth(
                      pageWidth,
                    ),
                  );
            return Stack(
              children: [
                Positioned(
                  left: horizontalInset,
                  top: verticalInset,
                  width: textWidth,
                  height: contentHeight,
                  child: textColumn,
                ),
              ],
            );
          }

          final geometry = const TravelBookStoryLayoutGeometryService().resolve(
            availableWidth: contentWidth,
            availableHeight: contentHeight,
            photoAspectRatio: photo.aspectRatio,
            requestedGap: compact
                ? 10
                : TravelBookStorySurfaceContract.photoGapForWidth(pageWidth),
          );
          return Stack(
            children: [
              Positioned(
                left:
                    horizontalInset +
                    (data.layoutVariant ==
                            TravelBookLayoutVariant.singlePhotoStoryReversed
                        ? contentWidth - geometry.textWidth
                        : 0),
                top: verticalInset,
                width: geometry.textWidth,
                height: contentHeight,
                child: textColumn,
              ),
              Positioned(
                left:
                    horizontalInset +
                    (data.layoutVariant ==
                            TravelBookLayoutVariant.singlePhotoStoryReversed
                        ? 0
                        : geometry.photoLeft),
                top: verticalInset + geometry.photoTop,
                width: geometry.photoWidth,
                height: geometry.photoHeight,
                child: _PreviewPhotoBlock(
                  photo: photo,
                  theme: theme,
                  tonePresentation: tone,
                  isMainPhoto: true,
                  slotAspectRatio: photo.aspectRatio,
                  compact: compact,
                  preserveFullImageBounds: true,
                  emptyLabel: _localizedMemoryTitle(data),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PreviewMemoryStoryContinuationTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewMemoryStoryContinuationTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    if (!compact) {
      return _PreviewStoryEditorialCanvas(
        data: data,
        theme: theme,
        continuation: true,
      );
    }

    return Container(
      color: travelBookColorFromHex(theme.colors.background),
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 24,
        compact ? 16 : 24,
        compact ? 16 : 24,
        compact ? 16 : 24,
      ),
      child: _PreviewStoryTextColumn(
        data: data,
        theme: theme,
        compact: compact,
        continuation: true,
        showStepMeta: data.stepMeta != null,
      ),
    );
  }
}

class _PreviewStoryEditorialCanvas extends StatefulWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool continuation;
  const _PreviewStoryEditorialCanvas({
    required this.data,
    required this.theme,
    required this.continuation,
  });

  @override
  State<_PreviewStoryEditorialCanvas> createState() =>
      _PreviewStoryEditorialCanvasState();
}

class _PreviewStoryEditorialCanvasState
    extends State<_PreviewStoryEditorialCanvas>
    with _TravelBookPreviewMediaState<_PreviewStoryEditorialCanvas> {
  ui.Image? _photoImage;
  ui.Image? _countryFlagImage;
  bool _assetsReady = false;
  bool _assetLoadFailed = false;
  int _loadGeneration = 0;

  String? get _photoPath {
    if (widget.continuation) return null;
    final photo = widget.data.firstPhoto;
    return photo == null ? null : _resolvePreviewPhotoPath(photo);
  }

  @override
  void reloadPreviewMedia() => _loadAssets();

  @override
  void didUpdateWidget(covariant _PreviewStoryEditorialCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPhoto = oldWidget.continuation ? null : oldWidget.data.firstPhoto;
    final oldPath = oldPhoto == null
        ? null
        : _resolvePreviewPhotoPath(oldPhoto);
    if (oldWidget.continuation != widget.continuation ||
        oldPath != _photoPath) {
      _loadAssets();
    }
  }

  Future<void> _loadAssets() async {
    final generation = ++_loadGeneration;
    if (mounted && _assetsReady) {
      setState(() => _assetsReady = false);
    }

    ui.Image? nextImage;
    ui.Image? nextFlagImage;
    var loadFailed = false;
    try {
      await _ensureSummaryRasterFontsLoaded();
      nextFlagImage = await _loadCountryFlagUiImage(
        widget.data.storyCountryId,
        widget.data.storyCountryName,
      );
      final path = _photoPath;
      final expectsPhoto =
          !widget.continuation && widget.data.firstPhoto != null;
      if (expectsPhoto) {
        if (path == null || path.trim().isEmpty) {
          loadFailed = true;
        } else {
          nextImage = await _loadPreviewPhotoUiImage(
            path,
            targetWidth: previewPhotoDecodeWidth,
          );
          loadFailed = nextImage == null;
        }
      }
    } catch (_) {
      nextImage?.dispose();
      nextFlagImage?.dispose();
      nextImage = null;
      nextFlagImage = null;
      loadFailed = !widget.continuation && widget.data.firstPhoto != null;
    }

    if (!mounted || generation != _loadGeneration) {
      nextImage?.dispose();
      nextFlagImage?.dispose();
      return;
    }

    final previous = _photoImage;
    final previousFlag = _countryFlagImage;
    setState(() {
      _photoImage = nextImage;
      _countryFlagImage = nextFlagImage;
      _assetLoadFailed = loadFailed;
      _assetsReady = true;
    });
    if (previous != null && previous != nextImage) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
    if (previousFlag != null && previousFlag != nextFlagImage) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => previousFlag.dispose(),
      );
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    _photoImage?.dispose();
    _photoImage = null;
    _countryFlagImage?.dispose();
    _countryFlagImage = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_assetsReady) {
      return ColoredBox(
        color: travelBookColorFromHex(widget.theme.colors.background),
        child: const SizedBox.expand(),
      );
    }
    if (_assetLoadFailed) {
      final photoId = widget.data.firstPhoto?.photoId ?? '<unknown>';
      throw StateError(
        'Adaptive memory media became unavailable before canonical preview render: $photoId',
      );
    }

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.fill,
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: TravelBookStorySurfaceContract.rasterPageWidth,
          height: TravelBookStorySurfaceContract.rasterPageHeight,
          child: CustomPaint(
            painter: _StoryEditorialPainter(
              data: widget.data,
              theme: widget.theme,
              continuation: widget.continuation,
              photoImage: _photoImage,
              countryFlagImage: _countryFlagImage,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _PreviewMemoryGalleryTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewMemoryGalleryTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final photos = data.photos;
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    final gap = compact ? 8.0 : 10.0;
    final duoLeftFlex = _getDuoFlex(photos, 0);
    final duoRightFlex = _getDuoFlex(photos, 1);

    Widget cell(int index, {double aspect = 1.0, bool hero = false}) {
      return SizedBox.expand(
        child: _PreviewPhotoBlock(
          photo: index < photos.length ? photos[index] : null,
          theme: theme,
          tonePresentation: tone,
          isMainPhoto: hero,
          slotAspectRatio: aspect,
          compact: compact,
        ),
      );
    }

    final layout = switch (photos.length) {
      1 => cell(0, aspect: 1.42, hero: true),
      2 => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: duoLeftFlex,
            child: cell(0, aspect: 0.92, hero: duoLeftFlex > duoRightFlex),
          ),
          SizedBox(width: gap),
          Expanded(
            flex: duoRightFlex,
            child: cell(1, aspect: 0.92, hero: duoRightFlex > duoLeftFlex),
          ),
        ],
      ),
      3 => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 6, child: cell(0, aspect: 0.82, hero: true)),
          SizedBox(width: gap),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cell(1, aspect: 0.92)),
                SizedBox(height: gap),
                Expanded(child: cell(2, aspect: 0.92)),
              ],
            ),
          ),
        ],
      ),
      4 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cell(0, aspect: 1.0)),
                SizedBox(width: gap),
                Expanded(child: cell(1, aspect: 1.0)),
              ],
            ),
          ),
          SizedBox(height: gap),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cell(2, aspect: 1.0)),
                SizedBox(width: gap),
                Expanded(child: cell(3, aspect: 1.0)),
              ],
            ),
          ),
        ],
      ),
      5 => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 5, child: cell(0, aspect: 0.78, hero: true)),
          SizedBox(width: gap),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cell(1, aspect: 1.0)),
                      SizedBox(width: gap),
                      Expanded(child: cell(2, aspect: 1.0)),
                    ],
                  ),
                ),
                SizedBox(height: gap),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cell(3, aspect: 1.0)),
                      SizedBox(width: gap),
                      Expanded(child: cell(4, aspect: 1.0)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var row = 0; row < 2; row++) ...[
            if (row > 0) SizedBox(height: gap),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var col = 0; col < 3; col++) ...[
                    if (col > 0) SizedBox(width: gap),
                    Expanded(child: cell((row * 3) + col, aspect: 1.0)),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    };

    return Container(
      color: _previewWarmSurface(theme, tintOpacity: 0.08),
      padding: EdgeInsets.all(compact ? 10 : 16),
      child: Stack(
        children: [
          Positioned.fill(child: layout),
          if (data.rating != null)
            Positioned(
              left: compact ? 6 : 10,
              bottom: compact ? 6 : 10,
              child: _previewRatingBadge(
                rating: data.rating!,
                compact: compact,
              ),
            ),
        ],
      ),
    );
  }
}

class _PreviewWeatherBadge extends StatelessWidget {
  final _StoryWeatherBadgeData weatherBadge;
  final Color accentColor;
  final Color textColor;
  final bool compact;
  final double scale;

  const _PreviewWeatherBadge({
    required this.weatherBadge,
    required this.accentColor,
    required this.textColor,
    required this.compact,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final iconSize = (compact ? 13.0 : 14.5) * scale;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (weatherBadge.iconKey != null) ...[
          TravelBookWeatherIcon(
            iconKey: weatherBadge.iconKey!,
            color: accentColor,
            size: iconSize,
          ),
          SizedBox(width: (compact ? 3.5 : 4) * scale),
        ],
        Text(
          weatherBadge.temperatureLabel.toUpperCase(),
          style: TextStyle(
            color: textColor,
            fontSize: (compact ? 8.5 : 10.5) * scale,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

class _PreviewStoryTextColumn extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;
  final bool continuation;
  final bool showStepMeta;

  const _PreviewStoryTextColumn({
    required this.data,
    required this.theme,
    required this.compact,
    required this.continuation,
    this.showStepMeta = false,
  });

  @override
  Widget build(BuildContext context) {
    final localeTag = _previewLocaleTag(data, context);
    final countryLabel = _storyCountryLabel(data, localeTag: localeTag);
    final footerSegments = _storyFooterSegments(data);
    final weatherBadge = _storyWeatherBadgeData(data);
    final locationLabel = data.storyLocationLabel?.trim();
    final textPrimary = travelBookColorFromHex(theme.colors.textPrimary);
    final textSecondary = travelBookColorFromHex(theme.colors.textSecondary);
    final metadataScale = data.memoryMetadataScale;
    final showMetadata = data.showMemoryMetadata;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showMetadata && countryLabel != null) ...[
          Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              _FlagBadgeWidget(
                countryId: data.storyCountryId,
                countryName: data.storyCountryName,
                fallbackColor: travelBookColorFromHex(theme.colors.accent),
                width: (compact ? 16 : 22) * metadataScale,
                height: (compact ? 10 : 14) * metadataScale,
              ),
              SizedBox(width: (compact ? 6 : 8) * metadataScale),
              Flexible(
                child: Text(
                  countryLabel,
                  maxLines: compact ? 2 : null,
                  softWrap: true,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: (compact ? 9.5 : 11) * metadataScale,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: continuation ? 8 : 10),
        ],
        if (showMetadata)
          Text(
            _upperForTravelBookDisplay(
              _localizedMemoryTitle(data),
              localeTag: localeTag,
            ),
            style: TextStyle(
              color: textPrimary,
              fontSize:
                  (continuation ? (compact ? 18 : 24) : (compact ? 22 : 30)) *
                  metadataScale,
              fontWeight: FontWeight.w800,
              height: 1.04,
              letterSpacing: 0.2,
            ),
          ),
        if (showMetadata &&
            locationLabel != null &&
            locationLabel.isNotEmpty) ...[
          SizedBox(height: compact ? 6 : 8),
          Text(
            locationLabel,
            style: TextStyle(
              color: textSecondary,
              fontSize: (compact ? 9.5 : 11.5) * metadataScale,
              height: 1.35,
            ),
          ),
        ],
        if (showMetadata)
          SizedBox(
            height: continuation ? (compact ? 10 : 14) : (compact ? 12 : 16),
          ),
        Expanded(
          child: Text(
            data.note?.trim().isNotEmpty == true ? data.note!.trim() : '',
            style: TextStyle(
              color: textPrimary,
              fontSize: continuation
                  ? (compact ? 10.5 : 13.2)
                  : (compact ? 11 : 14.2),
              height: 1.55,
            ),
          ),
        ),
        if (showMetadata && (!continuation || showStepMeta)) ...[
          if (footerSegments.isNotEmpty ||
              weatherBadge != null ||
              data.rating != null) ...[
            SizedBox(height: compact ? 10 : 14),
            Wrap(
              spacing: compact ? 12 : 16,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final segment in footerSegments)
                  Text(
                    _upperForTravelBookDisplay(segment, localeTag: localeTag),
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: (compact ? 8.5 : 10.5) * metadataScale,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.35,
                    ),
                  ),
                if (weatherBadge != null)
                  _PreviewWeatherBadge(
                    weatherBadge: weatherBadge,
                    accentColor: travelBookColorFromHex(theme.colors.accent),
                    textColor: textSecondary,
                    compact: compact,
                    scale: metadataScale,
                  ),
                if (data.rating != null)
                  _previewRatingBadge(
                    rating: data.rating!,
                    compact: compact,
                    scale: metadataScale,
                  ),
              ],
            ),
          ],
          if (data.tripDayLabel?.trim().isNotEmpty == true) ...[
            SizedBox(height: compact ? 10 : 14),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: (compact ? 10 : 12) * metadataScale,
                vertical: (compact ? 5 : 7) * metadataScale,
              ),
              decoration: BoxDecoration(
                color: travelBookColorFromHex(theme.colors.accent),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                data.tripDayLabel!.trim(),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: (compact ? 8.5 : 10.5) * metadataScale,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _PreviewMemoryFullBleedTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewMemoryFullBleedTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    return _PreviewMemoryScaffold(
      data: data,
      theme: theme,
      compact: compact,
      hero: _PreviewPhotoBlock(
        photo: data.firstPhoto,
        theme: theme,
        tonePresentation: tone,
        isMainPhoto: true,
        slotAspectRatio: 1.48,
        compact: compact,
      ),
    );
  }
}

class _PreviewMemoryHeroCaptionTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewMemoryHeroCaptionTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final variant = data.layoutVariant;
    final presentation = _renderPresentation.resolveCaption(
      variant: variant,
      compact: compact,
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
    final photoStage = _PreviewAdaptivePhotoStage(
      photos: data.photos.take(1).toList(growable: false),
      layout: data.photoLayout,
      preferredVariant: variant,
      theme: theme,
      compact: compact,
    );
    if (!data.showMemoryMetadata) {
      return Container(
        color: travelBookColorFromHex(theme.colors.background),
        padding: EdgeInsets.all(
          compact ? 16 : TravelBookAdaptiveMemorySurfaceContract.pagePadding,
        ),
        child: photoStage,
      );
    }
    return Container(
      color: travelBookColorFromHex(theme.colors.background),
      padding: EdgeInsets.all(
        compact ? 16 : TravelBookAdaptiveMemorySurfaceContract.pagePadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (data.chapterTitle != null &&
              data.chapterTitle!.isNotEmpty &&
              data.chapterTitle != data.title) ...[
            _PreviewChapterHeader(data: data, theme: theme, compact: compact),
            SizedBox(
              height: compact
                  ? 10
                  : TravelBookAdaptiveMemorySurfaceContract.chapterSpacing,
            ),
          ],
          Expanded(
            child: isEditorial
                ? Column(
                    children: [
                      Expanded(flex: isStory ? 5 : 6, child: photoStage),
                      SizedBox(height: presentation.dividerSpacing),
                      _PreviewCaptionCard(
                        data: data,
                        theme: theme,
                        compact: compact,
                        variant: variant,
                      ),
                    ],
                  )
                : compact
                ? Column(
                    children: [
                      Expanded(flex: 7, child: photoStage),
                      const SizedBox(height: 8),
                      Expanded(
                        flex: cardFlex,
                        child: _PreviewCaptionCard(
                          data: data,
                          theme: theme,
                          compact: compact,
                          variant: variant,
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(flex: photoFlex, child: photoStage),
                      SizedBox(
                        width: TravelBookAdaptiveMemorySurfaceContract
                            .heroCompactRowGap,
                      ),
                      Expanded(
                        flex: cardFlex,
                        child: _PreviewCaptionCard(
                          data: data,
                          theme: theme,
                          compact: compact,
                          variant: variant,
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

class _PreviewMemoryDuoTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewMemoryDuoTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final presentation = _renderPresentation.resolveGrid(
      variant: data.layoutVariant,
      compact: compact,
      hasNarrative: data.note?.trim().isNotEmpty == true,
    );
    return _PreviewMemoryScaffold(
      data: data,
      theme: theme,
      compact: compact,
      gridPresentation: presentation,
      hero: _PreviewAdaptivePhotoStage(
        photos: data.photos.take(2).toList(growable: false),
        layout: data.photoLayout,
        preferredVariant: data.layoutVariant,
        theme: theme,
        compact: compact,
      ),
    );
  }
}

class _PreviewMemoryQuadTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewMemoryQuadTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final presentation = _renderPresentation.resolveGrid(
      variant: data.layoutVariant,
      compact: compact,
      hasNarrative: data.note?.trim().isNotEmpty == true,
    );
    return _PreviewMemoryScaffold(
      data: data,
      theme: theme,
      compact: compact,
      gridPresentation: presentation,
      hero: _PreviewAdaptivePhotoStage(
        photos: data.photos.take(6).toList(growable: false),
        layout: data.photoLayout,
        preferredVariant: data.layoutVariant,
        theme: theme,
        compact: compact,
      ),
    );
  }
}

class _PreviewMapTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewMapTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final map = data.map;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.titleOr(TravelBookEditorialCopy.journeyMapTitle),
          style: TextStyle(
            color: travelBookColorFromHex(theme.colors.textPrimary),
            fontSize: compact ? 16 : 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: travelBookColorFromHex(theme.colors.surface),
              ),
              child: TravelBookMapSnapshotPreview(
                pins: map?.pins ?? const <MapPin>[],
                theme: theme,
                viewportMode:
                    map?.viewportMode ?? TravelBookMapViewportMode.fitRoute,
                visualStyle:
                    map?.visualStyle ?? TravelBookMapVisualStyle.lightAtlas,
                showLabels: map?.showLabels ?? true,
                localeTag: data.localeTag,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PreviewQuoteTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewQuoteTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        data.quoteOr(
          TravelBookEditorialCopy.forLocale(data.localeTag).quotePrompt,
        ),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: travelBookColorFromHex(theme.colors.textPrimary),
          fontSize: compact ? 18 : 22,
          fontWeight: FontWeight.w800,
          height: 1.32,
        ),
      ),
    );
  }
}

class _PreviewAdaptivePhotoStage extends StatelessWidget {
  final List<PhotoBlock> photos;
  final PhotoLayoutBlock? layout;
  final TravelBookLayoutVariant? preferredVariant;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewAdaptivePhotoStage({
    required this.photos,
    this.layout,
    required this.preferredVariant,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : 1.46;
        final height =
            constraints.maxHeight.isFinite && constraints.maxHeight > 0
            ? constraints.maxHeight
            : 1.0;
        final resolution = const TravelBookResolvedPhotoLayoutService().resolve(
          persistedLayout: layout,
          photos: photos,
          preferredVariant: preferredVariant,
        );
        final stageSize = const TravelBookPhotoStageGeometryService().fit(
          availableWidth: width,
          availableHeight: height,
          stageAspectRatio: resolution.layout.stageAspectRatio,
        );
        final placements = resolution.placements;
        final templateId = switch (photos.length) {
          1 => TravelBookTemplateId.memoryHeroCaption,
          2 => TravelBookTemplateId.memoryDuo,
          3 => TravelBookTemplateId.memoryTrio,
          _ => TravelBookTemplateId.memoryQuad,
        };
        final tone = _renderPresentation.resolvePageTone(
          templateId: templateId,
          pageKind: TravelBookPageKind.memory,
          variant: preferredVariant,
        );
        return Center(
          child: SizedBox(
            width: stageSize.width,
            height: stageSize.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final placement in placements)
                  Positioned(
                    left: placement.rect.left * stageSize.width,
                    top: placement.rect.top * stageSize.height,
                    width: placement.rect.width * stageSize.width,
                    height: placement.rect.height * stageSize.height,
                    child: _PreviewPhotoBlock(
                      photo: placement.photo,
                      theme: theme,
                      tonePresentation: tone,
                      isMainPhoto: photos.length == 1,
                      slotAspectRatio: placement.photo.aspectRatio,
                      compact: compact,
                      preserveFullImageBounds: true,
                      requireResolvedMedia: true,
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

class _PreviewMemoryScaffold extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;
  final Widget hero;
  final GridPresentation? gridPresentation;

  const _PreviewMemoryScaffold({
    required this.data,
    required this.theme,
    required this.compact,
    required this.hero,
    this.gridPresentation,
  });

  @override
  Widget build(BuildContext context) {
    final localeTag = _previewLocaleTag(data, context);
    final countryLabel = _storyCountryLabel(data, localeTag: localeTag);
    final double titleSize =
        gridPresentation?.titleSize ?? (compact ? 16.0 : 28.0);
    final double metaSize =
        gridPresentation?.metaSize ?? (compact ? 10.0 : 14.0);
    final double noteSize = compact
        ? (gridPresentation == null
              ? 11.0
              : (gridPresentation!.footerDensity <= 0.3 ? 10.0 : 10.5))
        : TravelBookAdaptiveMemorySurfaceContract.gridBodySizeForFooterDensity(
            gridPresentation?.footerDensity,
          );
    final footerSurface = _previewWarmSurface(
      theme,
      tintOpacity: gridPresentation?.surfaceTintOpacity ?? 0.12,
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.chapterTitle != null &&
            data.chapterTitle!.isNotEmpty &&
            data.chapterTitle != data.title) ...[
          _PreviewChapterHeader(data: data, theme: theme, compact: compact),
          SizedBox(
            height: compact
                ? 8
                : TravelBookAdaptiveMemorySurfaceContract.chapterSpacing,
          ),
        ],
        Expanded(flex: 5, child: hero),
        if (data.showMemoryMetadata) ...[
          SizedBox(
            height: compact
                ? (gridPresentation == null ? 10 : 9)
                : TravelBookAdaptiveMemorySurfaceContract.scaffoldFooterSpacing,
          ),
          Container(
            margin: EdgeInsets.symmetric(
              horizontal: gridPresentation?.gridInset ?? 0,
            ),
            padding: gridPresentation == null
                ? EdgeInsets.zero
                : EdgeInsets.fromLTRB(
                    compact
                        ? 12
                        : TravelBookAdaptiveMemorySurfaceContract
                              .scaffoldFooterHorizontalPadding,
                    compact
                        ? 10
                        : TravelBookAdaptiveMemorySurfaceContract
                              .scaffoldFooterVerticalPadding,
                    compact
                        ? 12
                        : TravelBookAdaptiveMemorySurfaceContract
                              .scaffoldFooterHorizontalPadding,
                    compact
                        ? 10
                        : TravelBookAdaptiveMemorySurfaceContract
                              .scaffoldFooterVerticalPadding,
                  ),
            decoration: gridPresentation == null
                ? null
                : BoxDecoration(
                    color: footerSurface.withValues(
                      alpha: gridPresentation?.footerOpacity ?? 1.0,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (countryLabel != null) ...[
                  Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      _FlagBadgeWidget(
                        countryId: data.storyCountryId,
                        countryName: data.storyCountryName,
                        fallbackColor: travelBookColorFromHex(
                          theme.colors.accent,
                        ),
                        width: 14,
                        height: compact ? 9 : 8,
                      ),
                      SizedBox(width: compact ? 5 : 7),
                      Flexible(
                        child: Text(
                          countryLabel,
                          maxLines: compact
                              ? TravelBookAdaptiveMemorySurfaceContract
                                    .countryMaxLines
                              : null,
                          softWrap: true,
                          style: TextStyle(
                            color: travelBookColorFromHex(
                              theme.colors.textSecondary,
                            ),
                            fontSize: compact
                                ? math.max(8.0, metaSize - 0.5)
                                : math.max(10.0, metaSize - 1),
                            fontWeight: FontWeight.w700,
                            height: 1.18,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 5 : 7),
                ],
                Text(
                  _localizedMemoryTitle(data),
                  // Composition already proved this semantic metadata fits.
                  maxLines: compact
                      ? TravelBookAdaptiveMemorySurfaceContract
                            .gridTitleMaxLines
                      : null,
                  style: TextStyle(
                    color: travelBookColorFromHex(theme.colors.textPrimary),
                    fontSize:
                        titleSize * (gridPresentation?.footerTitleScale ?? 1.0),
                    fontWeight: FontWeight.w800,
                    height: 1.16,
                  ),
                ),
                if (data.storyLocationLabel?.trim().isNotEmpty == true) ...[
                  SizedBox(
                    height: compact
                        ? 6
                        : TravelBookAdaptiveMemorySurfaceContract
                              .scaffoldLocationSpacing,
                  ),
                  Text(
                    data.storyLocationLabel!.trim(),
                    maxLines: compact
                        ? TravelBookAdaptiveMemorySurfaceContract
                              .gridLocationMaxLines
                        : null,
                    style: TextStyle(
                      color: travelBookColorFromHex(theme.colors.textSecondary),
                      fontSize: metaSize,
                      height: 1.25,
                    ),
                  ),
                ],
                if (data.note?.trim().isNotEmpty == true) ...[
                  SizedBox(
                    height: compact
                        ? (gridPresentation == null ? 8 : 6)
                        : TravelBookAdaptiveMemorySurfaceContract
                              .scaffoldNarrativeSpacing,
                  ),
                  Text(
                    data.note!.trim(),
                    style: TextStyle(
                      color: travelBookColorFromHex(theme.colors.textPrimary),
                      fontSize: noteSize,
                      height: compact
                          ? (gridPresentation == null ? 1.4 : 1.3)
                          : (gridPresentation == null
                                ? 1.34
                                : TravelBookAdaptiveMemorySurfaceContract
                                      .adaptiveGridBodyLineHeight),
                    ),
                  ),
                ],
                _PreviewAdaptiveMemoryMetaFooter(
                  data: data,
                  theme: theme,
                  compact: compact,
                  includeDate: true,
                  topSpacing: compact
                      ? (gridPresentation == null ? 9 : 7)
                      : TravelBookAdaptiveMemorySurfaceContract
                            .scaffoldMetadataTopSpacing,
                ),
              ],
            ),
          ),
        ],
      ],
    );
    if (compact) return content;
    return Padding(
      padding: const EdgeInsets.all(
        TravelBookAdaptiveMemorySurfaceContract.pagePadding,
      ),
      child: content,
    );
  }
}

class _PreviewAdaptiveMemoryMetaFooter extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;
  final bool includeDate;
  final double topSpacing;

  const _PreviewAdaptiveMemoryMetaFooter({
    required this.data,
    required this.theme,
    required this.compact,
    required this.includeDate,
    this.topSpacing = 8,
  });

  @override
  Widget build(BuildContext context) {
    final localeTag = _previewLocaleTag(data, context);
    final weatherBadge = _storyWeatherBadgeData(data);
    final date = includeDate ? data.date?.trim() : null;
    final tripDay = data.tripDayLabel?.trim();
    final hasAny =
        date?.isNotEmpty == true ||
        weatherBadge != null ||
        data.rating != null ||
        tripDay?.isNotEmpty == true;
    if (!hasAny) return const SizedBox.shrink();

    final secondary = travelBookColorFromHex(theme.colors.textSecondary);
    final accent = travelBookColorFromHex(theme.colors.accent);
    return Padding(
      padding: EdgeInsets.only(top: topSpacing),
      child: Wrap(
        spacing: compact ? 8 : 12,
        runSpacing: compact ? 5 : 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (date?.isNotEmpty == true)
            Text(
              _upperForTravelBookDisplay(date!, localeTag: localeTag),
              style: TextStyle(
                color: secondary,
                fontSize: compact ? 8.5 : 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          if (weatherBadge != null)
            _PreviewWeatherBadge(
              weatherBadge: weatherBadge,
              accentColor: accent,
              textColor: secondary,
              compact: compact,
            ),
          if (data.rating != null)
            _previewRatingBadge(rating: data.rating!, compact: compact),
          if (tripDay?.isNotEmpty == true)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: compact
                    ? TravelBookAdaptiveMemorySurfaceContract
                              .footerChipMaxWidth *
                          0.78
                    : TravelBookAdaptiveMemorySurfaceContract
                          .footerChipMaxWidth,
              ),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 10,
                  vertical: compact ? 3 : 4,
                ),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tripDay!,
                  maxLines: compact
                      ? 1
                      : TravelBookAdaptiveMemorySurfaceContract
                            .footerChipMaxLines,
                  overflow: compact ? TextOverflow.fade : TextOverflow.visible,
                  softWrap: !compact,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 8 : 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PreviewCaptionCard extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;
  final TravelBookLayoutVariant? variant;

  const _PreviewCaptionCard({
    required this.data,
    required this.theme,
    required this.compact,
    this.variant,
  });

  @override
  Widget build(BuildContext context) {
    final localeTag = _previewLocaleTag(data, context);
    final countryLabel = _storyCountryLabel(data, localeTag: localeTag);
    final hasNote = data.note != null && data.note!.isNotEmpty;
    final presentation = _renderPresentation.resolveCaption(
      variant: variant,
      compact: compact,
    );
    final metaLine = _previewMetaLine(data);
    final accentWidth = presentation.surfaceMode == CaptionSurfaceMode.openStory
        ? (compact ? 42.0 : 54.0)
        : (compact ? 30.0 : 40.0);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (countryLabel != null) ...[
          Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              _FlagBadgeWidget(
                countryId: data.storyCountryId,
                countryName: data.storyCountryName,
                fallbackColor: travelBookColorFromHex(theme.colors.accent),
                width: 14,
                height: compact ? 9 : 8,
              ),
              SizedBox(width: compact ? 5 : 7),
              Flexible(
                child: Text(
                  countryLabel,
                  maxLines: compact
                      ? TravelBookAdaptiveMemorySurfaceContract.countryMaxLines
                      : null,
                  softWrap: true,
                  style: TextStyle(
                    color: travelBookColorFromHex(theme.colors.textSecondary),
                    fontSize: compact ? 8.5 : 10,
                    fontWeight: FontWeight.w700,
                    height: 1.18,
                    letterSpacing: 0.65,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 5 : 7),
        ],
        if (presentation.showOverlineMeta && metaLine != null) ...[
          Text(
            metaLine,
            maxLines: compact
                ? TravelBookAdaptiveMemorySurfaceContract.captionMetaMaxLines
                : null,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textSecondary),
              fontSize: presentation.metaSize,
              height: 1.3,
              letterSpacing: 0.4,
            ),
          ),
          SizedBox(height: presentation.metaBottomSpacing),
        ],
        if (presentation.showAccentRule) ...[
          _previewAccentRule(
            theme,
            width: accentWidth,
            opacity: presentation.accentOpacity == 0
                ? 0.88
                : presentation.accentOpacity,
          ),
          SizedBox(height: presentation.dividerSpacing),
        ],
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth:
                (compact
                    ? 420.0
                    : TravelBookAdaptiveMemorySurfaceContract
                          .captionTextBaseWidth) *
                presentation.maxTextWidthFactor,
          ),
          child: Text(
            _localizedMemoryTitle(data),
            maxLines: compact
                ? (presentation.surfaceMode == CaptionSurfaceMode.openStory
                      ? TravelBookAdaptiveMemorySurfaceContract
                            .openStoryTitleMaxLines
                      : 3)
                : null,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textPrimary),
              fontWeight: FontWeight.w800,
              fontSize: presentation.titleSize,
              height: presentation.surfaceMode == CaptionSurfaceMode.openStory
                  ? 1.22
                  : 1.14,
            ),
          ),
        ),
        if (hasNote) ...[
          SizedBox(height: presentation.titleBottomSpacing),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth:
                  (compact
                      ? 420.0
                      : TravelBookAdaptiveMemorySurfaceContract
                            .captionTextBaseWidth) *
                  presentation.maxTextWidthFactor,
            ),
            child: Text(
              data.note!,
              style: TextStyle(
                color: travelBookColorFromHex(theme.colors.textPrimary),
                fontSize: presentation.bodySize,
                height: presentation.bodyLineHeight,
              ),
            ),
          ),
        ],
        if (!presentation.showOverlineMeta && metaLine != null) ...[
          SizedBox(height: presentation.footerTopSpacing),
          Text(
            metaLine,
            maxLines: compact
                ? TravelBookAdaptiveMemorySurfaceContract.captionMetaMaxLines
                : null,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textSecondary),
              fontSize: presentation.metaSize,
              height: 1.35,
              letterSpacing: 0.2,
            ),
          ),
        ],
        _PreviewAdaptiveMemoryMetaFooter(
          data: data,
          theme: theme,
          compact: compact,
          includeDate: false,
          topSpacing: presentation.footerTopSpacing,
        ),
      ],
    );
    // Adaptive V4 pages are fixed print surfaces. Scrolling here used to mask
    // composition bugs: preview could appear usable while PDF clipped the same
    // content. The composition contract now guarantees fit, so preview paints
    // the exact finite surface and lets tests catch any future overflow.
    final body = content;
    if (presentation.surfaceMode == CaptionSurfaceMode.openStory) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: presentation.padding,
          vertical: presentation.padding * 0.4,
        ),
        child: body,
      );
    }
    return Container(
      padding: EdgeInsets.all(presentation.padding),
      decoration: BoxDecoration(
        color: _previewWarmSurface(
          theme,
          tintOpacity: presentation.surfaceTintOpacity,
        ),
        borderRadius: BorderRadius.circular(presentation.cornerRadius),
        border: presentation.borderOpacity <= 0
            ? null
            : Border.all(
                color: _previewWarmBorder(
                  theme,
                  opacity: presentation.borderOpacity,
                ),
                width: 0.65,
              ),
      ),
      child: body,
    );
  }
}

Color _previewBlend(Color base, Color tint, double amount) {
  return Color.fromARGB(
    (base.a * 255.0).round().clamp(0, 255),
    ((base.r + ((tint.r - base.r) * amount)) * 255.0).round().clamp(0, 255),
    ((base.g + ((tint.g - base.g) * amount)) * 255.0).round().clamp(0, 255),
    ((base.b + ((tint.b - base.b) * amount)) * 255.0).round().clamp(0, 255),
  );
}

Color _previewWarmSurface(
  TravelBookThemePack theme, {
  required double tintOpacity,
}) {
  return _previewBlend(
    travelBookColorFromHex(theme.colors.surface),
    travelBookColorFromHex(theme.colors.background),
    tintOpacity.clamp(0.0, 1.0),
  );
}

Color _previewWarmBorder(TravelBookThemePack theme, {required double opacity}) {
  final blended = _previewBlend(
    travelBookColorFromHex(theme.colors.divider),
    travelBookColorFromHex(theme.colors.accent),
    0.12,
  );
  return blended.withValues(alpha: opacity.clamp(0.0, 1.0));
}

Color _previewPhotoBackdropColor(
  TravelBookThemePack theme,
  String? dominantColorHex,
  TravelBookImageTreatment treatment,
) {
  return switch (treatment.backdropMode) {
    PhotoBackdropMode.none => travelBookColorFromHex(theme.colors.surface),
    PhotoBackdropMode.neutralPaper => _previewWarmSurface(
      theme,
      tintOpacity: 0.14,
    ),
    PhotoBackdropMode.mutedDominant when dominantColorHex != null =>
      _previewBlend(
        _previewWarmSurface(theme, tintOpacity: 0.12),
        travelBookColorFromHex(dominantColorHex),
        treatment.dominantColorOpacity,
      ),
    _ => _previewWarmSurface(theme, tintOpacity: 0.12),
  };
}

// Normal memory/story/gallery photo frames must never crop the user's image.
// Cover/background paths use _previewBackgroundFitFor instead.
BoxFit _previewFitFor(MainPhotoFitMode mode) => BoxFit.contain;

BoxFit _previewBackgroundFitFor(MainPhotoFitMode mode) => switch (mode) {
  MainPhotoFitMode.containNeutral => BoxFit.contain,
  MainPhotoFitMode.coverSoft => BoxFit.cover,
  MainPhotoFitMode.coverNeutral => BoxFit.cover,
};

Widget _previewAccentRule(
  TravelBookThemePack theme, {
  double width = 34,
  double opacity = 1,
}) {
  return Container(
    width: width,
    height: 1.6,
    color: travelBookColorFromHex(
      theme.colors.accent,
    ).withValues(alpha: opacity),
  );
}

String? _previewMetaLine(TravelBookResolvedPageData data) {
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

String? _previewChapterMetaLine(TravelBookResolvedPageData data) {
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

class _PreviewChapterHeader extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewChapterHeader({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.chapterTitle ?? '',
          style: TextStyle(
            color: travelBookColorFromHex(theme.colors.textPrimary),
            fontSize: compact ? 14 : 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (data.chapterDate != null && data.chapterDate!.isNotEmpty) ...[
          SizedBox(height: compact ? 2 : 4),
          Text(
            data.chapterDate!,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textSecondary),
              fontSize: compact ? 9 : 10,
            ),
          ),
        ],
        if (data.chapterSummary != null && data.chapterSummary!.isNotEmpty) ...[
          SizedBox(height: compact ? 4 : 6),
          Text(
            data.chapterSummary!,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textPrimary),
              fontSize: compact ? 9 : 10,
              height: 1.35,
            ),
          ),
        ],
        if (data.chapterStats != null && data.chapterStats!.isNotEmpty) ...[
          SizedBox(height: compact ? 2 : 4),
          Text(
            data.chapterStats!,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textSecondary),
              fontSize: compact ? 8 : 9,
            ),
          ),
        ],
      ],
    );
  }
}

class _PreviewPhotoBlock extends StatelessWidget {
  final PhotoBlock? photo;
  final TravelBookThemePack? theme;
  final PageTonePresentation? tonePresentation;
  final bool isMainPhoto;
  final double slotAspectRatio;
  final bool softenAsBackground;
  final bool compact;
  final bool preserveFullImageBounds;
  final bool requireResolvedMedia;
  final String? emptyLabel;

  const _PreviewPhotoBlock({
    required this.photo,
    this.theme,
    this.tonePresentation,
    this.isMainPhoto = false,
    this.slotAspectRatio = 1.3,
    this.softenAsBackground = false,
    required this.compact,
    this.preserveFullImageBounds = false,
    this.requireResolvedMedia = false,
    this.emptyLabel,
  });

  @override
  Widget build(BuildContext context) {
    final path = photo == null ? null : _resolvePreviewPhotoPath(photo!);
    if (requireResolvedMedia) {
      final photoId = photo?.photoId ?? '<missing-photo-block>';
      if (photo == null ||
          path == null ||
          path.trim().isEmpty ||
          !File(path).existsSync()) {
        throw StateError(
          'Adaptive memory media became unavailable before canonical preview photo-stage render: $photoId',
        );
      }
    }
    final resolvedTheme = theme ?? minimalTheme;
    final resolvedTone =
        tonePresentation ??
        _renderPresentation.resolvePageTone(
          templateId: TravelBookTemplateId.memoryHeroCaption,
          pageKind: TravelBookPageKind.memory,
          variant: null,
        );
    final treatment = softenAsBackground
        ? _renderImageTreatment.resolveBackgroundPhoto(
            tonePresentation: resolvedTone,
          )
        : isMainPhoto
        ? _renderImageTreatment.resolveMainPhoto(
            tonePresentation: resolvedTone,
            photoAspectRatio: photo?.aspectRatio ?? slotAspectRatio,
            slotAspectRatio: slotAspectRatio,
          )
        : _renderImageTreatment.resolveSecondaryPhoto(tone: resolvedTone.tone);
    final backgroundColor = _previewPhotoBackdropColor(
      resolvedTheme,
      photo?.dominantColorHex,
      treatment,
    );
    final image = path == null
        ? null
        : Image.file(
            File(path),
            // Preview-only decode; PDF still reads the original bytes.
            cacheWidth: _previewPhotoDecodeWidthOf(context),
            gaplessPlayback: true,
            fit: softenAsBackground
                ? _previewBackgroundFitFor(treatment.fitMode)
                : _previewFitFor(treatment.fitMode),
            errorBuilder: (context, error, stackTrace) {
              if (requireResolvedMedia) {
                final photoId = photo?.photoId ?? '<missing-photo-block>';
                throw StateError(
                  'Adaptive memory media became unreadable during canonical preview photo-stage render: $photoId',
                );
              }
              return Container(
                color: const Color(0xFFE5E7EB),
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_outlined),
              );
            },
          );

    final body = path == null
        ? Container(
            color: const Color(0xFFE5E7EB),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(16),
            child: Text(
              emptyLabel ??
                  TravelBookEditorialCopy.forLocale(
                    Localizations.maybeLocaleOf(context)?.toLanguageTag(),
                  ).noPhotoLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF6B7280),
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        : Container(
            color: backgroundColor,
            child: softenAsBackground
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Opacity(
                        opacity: resolvedTone
                            .backgroundImageTreatment
                            .backgroundImageOpacity,
                        child: image,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color:
                              _previewWarmSurface(
                                resolvedTheme,
                                tintOpacity: resolvedTone
                                    .backgroundImageTreatment
                                    .paperTintStrength,
                              ).withValues(
                                alpha:
                                    resolvedTone
                                        .backgroundImageTreatment
                                        .paperTintStrength +
                                    0.08,
                              ),
                        ),
                      ),
                    ],
                  )
                : image,
          );
    if (preserveFullImageBounds || isMainPhoto) return body;
    return ClipRRect(borderRadius: BorderRadius.circular(18), child: body);
  }
}

class _PreviewIntroWelcomeTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewIntroWelcomeTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: travelBookColorFromHex(theme.colors.background),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 20 : 32,
        vertical: compact ? 24 : 64,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (data.firstPhoto != null) ...[
              SizedBox(
                width: compact ? 56 : 76,
                height: compact ? 56 : 76,
                child: ClipOval(
                  child: _PreviewPhotoBlock(
                    photo: data.firstPhoto,
                    compact: compact,
                  ),
                ),
              ),
              SizedBox(height: compact ? 16 : 20),
            ],
            Text(
              data.titleOr('Welcome'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: travelBookColorFromHex(theme.colors.textPrimary),
                fontSize: compact ? 24 : 36,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (data.date != null) ...[
              SizedBox(height: compact ? 10 : 16),
              Text(
                data.date!,
                style: TextStyle(
                  color: travelBookColorFromHex(theme.colors.textSecondary),
                  fontSize: compact ? 11 : 14,
                ),
              ),
            ],
            if (data.author != null && data.author!.isNotEmpty) ...[
              SizedBox(height: compact ? 6 : 10),
              Text(
                data.author!,
                style: TextStyle(
                  color: travelBookColorFromHex(theme.colors.accent),
                  fontSize: compact ? 10 : 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            SizedBox(height: compact ? 18 : 48),
            Wrap(
              spacing: compact ? 8 : 12,
              runSpacing: compact ? 8 : 12,
              alignment: WrapAlignment.center,
              children: [
                for (final stat in data.stats)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : 16,
                      vertical: compact ? 6 : 8,
                    ),
                    decoration: BoxDecoration(
                      color: travelBookColorFromHex(theme.colors.surface),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${stat.value} ${stat.label}',
                      style: TextStyle(
                        color: travelBookColorFromHex(theme.colors.textPrimary),
                        fontSize: compact ? 10 : 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewSectionDividerCityTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewSectionDividerCityTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final isSummaryHeavy =
        data.layoutVariant == TravelBookLayoutVariant.sectionSummaryHeavy;
    final presentation = _renderPresentation.resolveOpener(
      variant: data.layoutVariant,
      hasPhoto: data.firstPhoto != null,
      hasSummary:
          data.chapterSummary != null && data.chapterSummary!.isNotEmpty,
      compact: compact,
    );
    final tone = _renderPresentation.resolvePageTone(
      templateId: data.spec.templateId,
      pageKind: data.spec.pageKind,
      variant: data.layoutVariant,
    );
    final textPanel = _PreviewSectionDividerText(
      data: data,
      theme: theme,
      compact: compact,
      presentation: presentation,
      emphasizeSummary: isSummaryHeavy,
    );
    return Container(
      color: travelBookColorFromHex(theme.colors.background),
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 24,
        compact ? 14 : 20,
        compact ? 16 : 24,
        compact ? 14 : 18,
      ),
      child: data.firstPhoto == null
          ? Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (compact ? 110 : 150) * presentation.minTextWeight,
                ),
                child: textPanel,
              ),
            )
          : isSummaryHeavy ||
                presentation.layoutMode != OpenerLayoutMode.photoLead
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: presentation.textFlex,
                  child: SingleChildScrollView(child: textPanel),
                ),
                SizedBox(width: compact ? 10 : 16),
                Expanded(
                  flex: presentation.imageFlex,
                  child: _PreviewPhotoBlock(
                    photo: data.firstPhoto,
                    theme: theme,
                    tonePresentation: tone,
                    isMainPhoto: true,
                    slotAspectRatio: 1.36,
                    softenAsBackground: true,
                    compact: compact,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: presentation.imageFlex,
                  child: _PreviewPhotoBlock(
                    photo: data.firstPhoto,
                    theme: theme,
                    tonePresentation: tone,
                    isMainPhoto: true,
                    slotAspectRatio: 1.44,
                    softenAsBackground: true,
                    compact: compact,
                  ),
                ),
                SizedBox(height: compact ? 16 : 22),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        (compact ? 90 : 120) * presentation.minTextWeight,
                  ),
                  child: textPanel,
                ),
              ],
            ),
    );
  }
}

class _PreviewSectionDividerText extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;
  final bool emphasizeSummary;
  final OpenerPresentation presentation;

  const _PreviewSectionDividerText({
    required this.data,
    required this.theme,
    required this.compact,
    required this.presentation,
    this.emphasizeSummary = false,
  });

  @override
  Widget build(BuildContext context) {
    final metaLine = _previewChapterMetaLine(data);
    return Container(
      constraints: BoxConstraints(
        minHeight: (compact ? 118 : 165) * presentation.minTextWeight,
      ),
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 24,
        (compact ? 14 : 20) + presentation.topPadding,
        compact ? 16 : 24,
        (compact ? 12 : 18) + presentation.bottomPadding,
      ),
      decoration: BoxDecoration(
        color: _previewWarmSurface(
          theme,
          tintOpacity: presentation.panelTintOpacity,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _previewWarmBorder(theme, opacity: 0.08),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (metaLine != null) ...[
            Text(
              metaLine,
              style: TextStyle(
                color: travelBookColorFromHex(theme.colors.textSecondary),
                fontSize: presentation.metaSize,
                letterSpacing: 0.3,
              ),
            ),
            SizedBox(height: compact ? 10 : 12),
          ],
          _previewAccentRule(
            theme,
            width: compact
                ? presentation.accentRuleLength * 0.72
                : presentation.accentRuleLength,
            opacity: 0.82,
          ),
          SizedBox(height: compact ? 12 : 16),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth:
                  (compact ? 220 : 360) * presentation.titleMaxWidthFactor,
            ),
            child: Text(
              data.chapterTitle ?? data.titleOr('Section'),
              style: TextStyle(
                color: travelBookColorFromHex(theme.colors.textPrimary),
                fontSize: compact
                    ? (emphasizeSummary
                          ? presentation.titleSize
                          : presentation.titleSize + 1)
                    : (emphasizeSummary
                          ? presentation.titleSize
                          : presentation.titleSize + 3),
                fontWeight: FontWeight.w800,
                height: 1.08,
              ),
            ),
          ),
          if (data.subtitle != null && data.subtitle!.isNotEmpty) ...[
            SizedBox(height: compact ? 8 : 10),
            Text(
              data.subtitle!,
              style: TextStyle(
                color: travelBookColorFromHex(theme.colors.textSecondary),
                fontSize: presentation.metaSize + 1,
              ),
            ),
          ],
          if (data.chapterSummary != null &&
              data.chapterSummary!.isNotEmpty) ...[
            SizedBox(height: compact ? 12 : 16),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth:
                    (compact ? 210 : 330) * presentation.summaryMaxWidthFactor,
              ),
              child: Text(
                data.chapterSummary!,
                maxLines: compact
                    ? (emphasizeSummary ? 6 : 4)
                    : (emphasizeSummary ? 7 : 5),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: travelBookColorFromHex(theme.colors.textPrimary),
                  fontSize: presentation.summarySize,
                  height: 1.48,
                ),
              ),
            ),
          ],
          if (data.chapterStats != null && data.chapterStats!.isNotEmpty) ...[
            SizedBox(height: compact ? 10 : 14),
            Text(
              data.chapterStats!,
              style: TextStyle(
                color: travelBookColorFromHex(theme.colors.textSecondary),
                fontSize: presentation.metaSize,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewDaySummaryCompactTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewDaySummaryCompactTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: travelBookColorFromHex(theme.colors.background),
      padding: EdgeInsets.all(compact ? 16 : 28),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data.titleOr(TravelBookEditorialCopy.daySummaryTitle),
              style: TextStyle(
                color: travelBookColorFromHex(theme.colors.textPrimary),
                fontSize: compact ? 22 : 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (data.date != null) ...[
              SizedBox(height: compact ? 6 : 8),
              Text(
                data.date!,
                style: TextStyle(
                  color: travelBookColorFromHex(theme.colors.textSecondary),
                  fontSize: compact ? 11 : 14,
                ),
              ),
            ],
            SizedBox(height: compact ? 16 : 28),
            if (data.note != null)
              Text(
                data.note!,
                style: TextStyle(
                  color: travelBookColorFromHex(theme.colors.textPrimary),
                  fontSize: compact ? 11 : 13,
                  height: 1.6,
                ),
              ),
            SizedBox(height: compact ? 24 : 40),
            if (data.photos.isNotEmpty)
              SizedBox(
                height: compact ? 80 : 120,
                child: Row(
                  children: [
                    for (int i = 0; i < data.photos.length && i < 4; i++) ...[
                      Expanded(
                        child: _PreviewPhotoBlock(
                          photo: data.photos[i],
                          compact: compact,
                        ),
                      ),
                      if (i < data.photos.length - 1 && i < 3)
                        SizedBox(width: compact ? 8 : 12),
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

class _PreviewMemoryTrioTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewMemoryTrioTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final presentation = _renderPresentation.resolveGrid(
      variant: data.layoutVariant,
      compact: compact,
      hasNarrative: data.note?.trim().isNotEmpty == true,
    );
    return _PreviewMemoryScaffold(
      data: data,
      theme: theme,
      compact: compact,
      gridPresentation: presentation,
      hero: _PreviewAdaptivePhotoStage(
        photos: data.photos.take(3).toList(growable: false),
        layout: data.photoLayout,
        preferredVariant: data.layoutVariant,
        theme: theme,
        compact: compact,
      ),
    );
  }
}

class _PreviewHighlightsMosaicTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewHighlightsMosaicTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final presentation = _renderPresentation.resolveGrid(
      variant: data.layoutVariant,
      compact: compact,
      hasNarrative: data.note?.trim().isNotEmpty == true,
    );
    final photoGrid = switch (data.layoutVariant) {
      TravelBookLayoutVariant.highlightsFour => Column(
        children: [
          Expanded(
            child: Row(
              children: [
                for (int i = 0; i < 2; i++) ...[
                  if (i > 0) SizedBox(width: presentation.gap),
                  Expanded(
                    child: _PreviewPhotoBlock(
                      photo: data.photos.length > i ? data.photos[i] : null,
                      compact: compact,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: presentation.gap),
          Expanded(
            child: Row(
              children: [
                for (int i = 2; i < 4; i++) ...[
                  if (i > 2) SizedBox(width: presentation.gap),
                  Expanded(
                    child: _PreviewPhotoBlock(
                      photo: data.photos.length > i ? data.photos[i] : null,
                      compact: compact,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      TravelBookLayoutVariant.highlightsThree => Column(
        children: [
          Expanded(
            flex: 6,
            child: _PreviewPhotoBlock(
              photo: data.photos.isNotEmpty ? data.photos[0] : null,
              compact: compact,
            ),
          ),
          SizedBox(height: presentation.gap),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                for (int i = 1; i < 3; i++) ...[
                  if (i > 1) SizedBox(width: presentation.gap),
                  Expanded(
                    child: _PreviewPhotoBlock(
                      photo: data.photos.length > i ? data.photos[i] : null,
                      compact: compact,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      _ => Column(
        children: [
          Expanded(
            child: Row(
              children: [
                for (int i = 0; i < 3; i++) ...[
                  if (i > 0) SizedBox(width: presentation.gap),
                  Expanded(
                    child: _PreviewPhotoBlock(
                      photo: data.photos.length > i ? data.photos[i] : null,
                      compact: compact,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: presentation.gap),
          Expanded(
            child: Row(
              children: [
                for (int i = 3; i < 6; i++) ...[
                  if (i > 3) SizedBox(width: presentation.gap),
                  Expanded(
                    child: _PreviewPhotoBlock(
                      photo: data.photos.length > i ? data.photos[i] : null,
                      compact: compact,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    };

    return Container(
      color: travelBookColorFromHex(theme.colors.background),
      padding: EdgeInsets.all(
        (compact ? 16 : 28) +
            (compact ? presentation.gridInset * 0.35 : presentation.gridInset),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            presentation.headerStyle == GridHeaderStyle.recap
                ? 'Trip recap'
                : 'Curated selection',
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textSecondary),
              fontSize: presentation.metaSize,
              letterSpacing: 0.3,
            ),
          ),
          SizedBox(height: compact ? 6 : 8),
          _previewAccentRule(
            theme,
            width: compact
                ? (presentation.headerStyle == GridHeaderStyle.recap ? 42 : 32)
                : (presentation.headerStyle == GridHeaderStyle.recap ? 56 : 42),
            opacity: 0.84,
          ),
          SizedBox(height: compact ? 10 : presentation.headerBottomSpacing),
          Text(
            data.titleOr(TravelBookEditorialCopy.highlightsTitle),
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textPrimary),
              fontSize: presentation.titleSize * presentation.footerTitleScale,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: compact ? 12 : 24),
          Expanded(child: photoGrid),
        ],
      ),
    );
  }
}

class _PreviewClosingReflectionTemplate extends StatelessWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewClosingReflectionTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final copy = TravelBookEditorialCopy.forLocale(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final brandSecondary =
        data.textByField['brandSecondary']?.displayValue ?? copy.brandSecondary;
    final accent = travelBookColorFromHex(theme.colors.accent);
    final primaryColor = travelBookColorFromHex(theme.colors.textPrimary);
    final signOffDate = _closingDateLine(data) ?? _closingFallbackYear(data);
    final footer = data.branding?.trim().isNotEmpty == true
        ? data.branding!.trim()
        : copy.brandFooter;
    final footerYear = _yearFromDate(signOffDate);
    final headline = _closingHeadlineParts(data, copy);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final scale = (width / 842).clamp(0.32, 1.0).toDouble();
        final left = width * 0.052;
        final headingTop = height * 0.14;
        final headlineSize = compact ? 24.0 : 55.0 * scale;
        final paragraphSize = compact ? 7.0 : 15.4 * scale;
        final signOffSize = compact ? 7.2 : 16.4 * scale;
        final dateSize = compact ? 5.9 : 13.2 * scale;
        final footerSize = compact ? 5.0 : 10.4 * scale;

        return Container(
          color: _previewWarmSurface(theme, tintOpacity: 0.08),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: width * (compact ? 0.50 : 0.47),
                child: Image.asset(
                  _closingDecorationAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  errorBuilder: (context, error, stackTrace) => CustomPaint(
                    painter: _ClosingReflectionMotifPainter(
                      accent: accent,
                      compact: compact,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: left,
                top: headingTop,
                width: width * (compact ? 0.58 : 0.56),
                height: height * 0.29,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: width * (compact ? 0.58 : 0.56),
                    child: RichText(
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: headline.lead,
                            style: TextStyle(
                              fontFamily: _summaryRasterDisplayFontFamily,
                              color: primaryColor,
                              fontSize: headlineSize,
                              height: 1.0,
                              letterSpacing: compact ? -0.25 : -1.2 * scale,
                            ),
                          ),
                          TextSpan(
                            text: headline.accent,
                            style: TextStyle(
                              fontFamily: _summaryRasterDisplayFontFamily,
                              color: accent,
                              fontSize: headlineSize,
                              height: 1.0,
                              letterSpacing: compact ? -0.25 : -1.0 * scale,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: left,
                top: height * (compact ? 0.43 : 0.430),
                child: _ClosingStarRule(accent: accent, compact: compact),
              ),
              Positioned(
                left: left,
                top: height * (compact ? 0.485 : 0.500),
                width: width * (compact ? 0.50 : 0.36),
                child: Text(
                  _closingReflectionText(data, copy),
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: _summaryRasterDisplayFontFamily,
                    color: primaryColor,
                    fontSize: paragraphSize,
                    height: 1.35,
                  ),
                ),
              ),
              Positioned(
                left: left,
                bottom: height * 0.142,
                width: width * 0.40,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(compact ? 3 : 6),
                      child: Image.asset(
                        _travelBookBrandLogoAsset,
                        width: compact ? 10 : 18 * scale,
                        height: compact ? 10 : 18 * scale,
                        fit: BoxFit.cover,
                      ),
                    ),
                    SizedBox(width: compact ? 7 : 14 * scale),
                    Container(
                      width: 1,
                      height: compact ? 24 : 48 * scale,
                      color: accent.withValues(alpha: 0.45),
                    ),
                    SizedBox(width: compact ? 9 : 20 * scale),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            data.titleOr(brandSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: _summaryRasterDisplayFontFamily,
                              color: accent,
                              fontSize: signOffSize,
                              height: 1.12,
                            ),
                          ),
                          SizedBox(height: compact ? 2 : 5 * scale),
                          Text(
                            signOffDate,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: _summaryRasterDisplayFontFamily,
                              color: primaryColor,
                              fontSize: dateSize,
                              fontStyle: FontStyle.italic,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: left,
                bottom: height * 0.058,
                child: Text(
                  '$footer · $footerYear',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: _summaryRasterDisplayFontFamily,
                    color: accent,
                    fontSize: footerSize,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _closingReflectionText(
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

  static String? _closingDateLine(TravelBookResolvedPageData data) {
    final subtitle = data.subtitle?.trim();
    if (subtitle != null && subtitle.isNotEmpty) return subtitle;
    final date = data.date?.trim();
    if (date != null && date.isNotEmpty) return date;
    return null;
  }

  static String _closingFallbackYear(TravelBookResolvedPageData data) {
    final footer = data.branding ?? data.subtitle ?? data.date ?? '';
    final match = RegExp(r'(20\d{2}|19\d{2})').firstMatch(footer);
    return match?.group(0) ?? DateTime.now().year.toString();
  }

  static String _yearFromDate(String date) {
    final match = RegExp(r'(20\d{2}|19\d{2})').firstMatch(date);
    return match?.group(0) ?? date;
  }
}

class _ClosingStarRule extends StatelessWidget {
  final Color accent;
  final bool compact;

  const _ClosingStarRule({required this.accent, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 12 : 28,
          height: 1,
          color: accent.withValues(alpha: 0.72),
        ),
        SizedBox(width: compact ? 4 : 7),
        Text(
          '✦',
          style: TextStyle(color: accent, fontSize: compact ? 7 : 13),
        ),
        SizedBox(width: compact ? 4 : 7),
        Container(
          width: compact ? 12 : 28,
          height: 1,
          color: accent.withValues(alpha: 0.72),
        ),
      ],
    );
  }
}

class _ClosingReflectionMotifPainter extends CustomPainter {
  final Color accent;
  final bool compact;

  const _ClosingReflectionMotifPainter({
    required this.accent,
    required this.compact,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _paintWatercolorMap(canvas, size);
    _paintDottedRoute(canvas, size);
    _paintCompass(canvas, size);
  }

  void _paintWatercolorMap(Canvas canvas, Size size) {
    final base = Paint()
      ..color = accent.withValues(alpha: compact ? 0.035 : 0.055)
      ..style = PaintingStyle.fill;
    final right = size.width;
    final bottom = size.height;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(right * 0.82, bottom * 0.80),
        width: size.width * 0.58,
        height: size.height * 0.24,
      ),
      base,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(right * 0.68, bottom * 0.82),
        width: size.width * 0.22,
        height: size.height * 0.14,
      ),
      base..color = accent.withValues(alpha: compact ? 0.025 : 0.042),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(right * 0.92, bottom * 0.72),
        width: size.width * 0.22,
        height: size.height * 0.18,
      ),
      base..color = accent.withValues(alpha: compact ? 0.020 : 0.035),
    );
  }

  void _paintDottedRoute(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.63, size.height * 0.68)
      ..cubicTo(
        size.width * 0.54,
        size.height * 0.58,
        size.width * 0.66,
        size.height * 0.52,
        size.width * 0.74,
        size.height * 0.56,
      )
      ..cubicTo(
        size.width * 0.86,
        size.height * 0.62,
        size.width * 0.89,
        size.height * 0.49,
        size.width * 0.86,
        size.height * 0.43,
      );
    final paint = Paint()
      ..color = accent.withValues(alpha: compact ? 0.30 : 0.44)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 0.55 : 1.0;
    _drawDashedPath(
      canvas,
      path,
      paint,
      dash: compact ? 2.2 : 4.5,
      gap: compact ? 2.6 : 5.2,
    );

    final dot = Paint()..color = accent.withValues(alpha: 0.82);
    canvas.drawCircle(
      Offset(size.width * 0.86, size.height * 0.43),
      compact ? 1.4 : 3.0,
      dot,
    );
    canvas.drawCircle(
      Offset(size.width * 0.87, size.height * 0.81),
      compact ? 1.4 : 3.0,
      dot,
    );
  }

  void _paintCompass(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.86, size.height * 0.37);
    final radius =
        math.min(size.width, size.height) * (compact ? 0.045 : 0.055);
    final stroke = Paint()
      ..color = accent.withValues(alpha: compact ? 0.18 : 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 0.45 : 0.8;
    canvas.drawCircle(center, radius, stroke);

    final line = Paint()
      ..color = accent.withValues(alpha: compact ? 0.18 : 0.25)
      ..strokeWidth = compact ? 0.45 : 0.8;
    canvas.drawLine(
      Offset(center.dx - radius * 1.55, center.dy),
      Offset(center.dx + radius * 1.55, center.dy),
      line,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius * 1.55),
      Offset(center.dx, center.dy + radius * 1.55),
      line,
    );

    final rose = Paint()
      ..color = accent.withValues(alpha: compact ? 0.34 : 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 0.55 : 1.0;
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final longR = i.isEven ? radius * 0.72 : radius * 0.47;
      canvas.drawLine(
        center,
        Offset(
          center.dx + math.cos(angle) * longR,
          center.dy + math.sin(angle) * longR,
        ),
        rose,
      );
    }
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ClosingReflectionMotifPainter oldDelegate) {
    return accent != oldDelegate.accent || compact != oldDelegate.compact;
  }
}

class _PreviewStatTile extends StatelessWidget {
  final String label;
  final String value;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewStatTile({
    required this.label,
    required this.value,
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 130 : 180,
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: travelBookColorFromHex(theme.colors.surface),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: travelBookColorFromHex(theme.colors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textPrimary),
              fontSize: compact ? 22 : 32,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: compact ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.textSecondary),
              fontSize: compact ? 12 : 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryEditorialPainter extends CustomPainter {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool continuation;
  final ui.Image? photoImage;
  final ui.Image? countryFlagImage;
  final bool paintTypography;
  final List<_PdfTextRun>? textRuns;

  const _StoryEditorialPainter({
    required this.data,
    required this.theme,
    required this.continuation,
    required this.photoImage,
    this.countryFlagImage,
    this.paintTypography = true,
    this.textRuns,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paper = travelBookColorFromHex(theme.colors.background);
    final primary = travelBookColorFromHex(theme.colors.textPrimary);
    final secondary = travelBookColorFromHex(theme.colors.textSecondary);
    final accent = travelBookColorFromHex(theme.colors.accent);
    final metadataScale = data.memoryMetadataScale;
    final showMetadata = data.showMemoryMetadata;
    final pageRect = Offset.zero & size;
    canvas.drawRect(pageRect, Paint()..color = paper);

    // photo layout. If no decoded photo is available, use intentional
    // editorial whitespace instead of reserving a ghost photo surface.
    final sourcePhoto = data.firstPhoto;
    final hasRenderablePhoto =
        !continuation && sourcePhoto != null && photoImage != null;
    final contentLeft = TravelBookStorySurfaceContract.horizontalInsetForWidth(
      size.width,
    );
    final contentTop = TravelBookStorySurfaceContract.verticalInsetForHeight(
      size.height,
    );
    final contentWidth = TravelBookStorySurfaceContract.contentWidthForWidth(
      size.width,
    );
    final contentHeight = TravelBookStorySurfaceContract.contentHeightForHeight(
      size.height,
    );

    TravelBookStoryLayoutGeometry? storyGeometry;
    if (hasRenderablePhoto) {
      storyGeometry = const TravelBookStoryLayoutGeometryService().resolve(
        availableWidth: contentWidth,
        availableHeight: contentHeight,
        photoAspectRatio: sourcePhoto.aspectRatio,
        requestedGap: TravelBookStorySurfaceContract.photoGapForWidth(
          size.width,
        ),
      );
    }
    final textWidth =
        storyGeometry?.textWidth ??
        TravelBookStorySurfaceContract.textOnlyWidthForWidth(size.width);
    final reversed =
        data.layoutVariant == TravelBookLayoutVariant.singlePhotoStoryReversed;
    final textRect = Rect.fromLTWH(
      contentLeft +
          (reversed && storyGeometry != null ? contentWidth - textWidth : 0),
      contentTop,
      textWidth,
      contentHeight,
    );
    final photoRect = storyGeometry == null
        ? null
        : Rect.fromLTWH(
            contentLeft + (reversed ? 0 : storyGeometry.photoLeft),
            contentTop + storyGeometry.photoTop,
            storyGeometry.photoWidth,
            storyGeometry.photoHeight,
          );

    final resolvedPhotoImage = photoImage;
    if (photoRect != null && resolvedPhotoImage != null) {
      // The rectangle itself matches the source aspect ratio. Unlike the old
      // fixed landscape panel, there is no internal letterbox area to expose
      // white gutters around portrait photos. Keep archival pixels rectangular
      // and complete instead of clipping corners for decorative rounding.
      canvas.drawShadow(
        Path()..addRect(photoRect),
        Colors.black.withValues(alpha: 0.16),
        14,
        false,
      );
      canvas.drawRect(
        photoRect,
        Paint()..color = Colors.white.withValues(alpha: 0.96),
      );
      paintImage(
        canvas: canvas,
        rect: photoRect,
        image: resolvedPhotoImage,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      );
    }

    final countryLabel = _storyCountryLabel(data);
    final title = _upperForTravelBookDisplay(
      _localizedMemoryTitle(data),
      localeTag: data.localeTag,
    );
    final locationLabel = data.storyLocationLabel?.trim();
    final note = data.note?.trim() ?? '';
    final footerSegments = _storyFooterSegments(data);
    final weatherBadge = _storyWeatherBadgeData(data);

    var cursorY = textRect.top + 6;
    if (showMetadata) {
      if (countryLabel != null) {
        final flagRect = Rect.fromLTWH(
          textRect.left,
          cursorY + (continuation ? 8 : 7),
          continuation ? 28 : 24,
          continuation ? 18 : 16,
        );
        _paintFlagBadge(
          canvas,
          flagRect,
          data.storyCountryId,
          countryName: data.storyCountryName,
          flagImage: countryFlagImage,
          fallbackColor: accent,
        );
        final countryHeight = _paintParagraph(
          canvas,
          text: countryLabel,
          rect: Rect.fromLTWH(
            textRect.left + flagRect.width + 14,
            cursorY,
            textRect.width - flagRect.width - 14,
            continuation ? 76 : (hasRenderablePhoto ? 64 : 92),
          ),
          style: TravelBookNarrativeTypography.countryStyle(
            continuation: continuation,
            color: primary,
            scale: metadataScale,
          ),
        );
        cursorY += math.max(continuation ? 40.0 : 34.0, countryHeight + 8.0);
      }

      cursorY += _paintParagraph(
        canvas,
        text: title,
        rect: Rect.fromLTWH(
          textRect.left,
          cursorY,
          textRect.width,
          math.max(0.0, textRect.bottom - cursorY),
        ),
        style: TravelBookNarrativeTypography.titleStyle(
          continuation: continuation,
          color: primary,
          scale: metadataScale,
        ),
      );

      if (locationLabel != null && locationLabel.isNotEmpty) {
        cursorY += 18;
        cursorY += _paintParagraph(
          canvas,
          text: locationLabel,
          rect: Rect.fromLTWH(
            textRect.left,
            cursorY,
            textRect.width,
            math.max(0.0, textRect.bottom - cursorY),
          ),
          style: TravelBookNarrativeTypography.locationStyle(
            continuation: continuation,
            color: secondary,
            scale: metadataScale,
          ),
        );
      }
    }

    final showStepMeta =
        showMetadata && (!continuation || data.stepMeta != null);
    final footerReserve = showStepMeta ? 170.0 : 0.0;
    final noteTop = showMetadata ? cursorY + 28 : textRect.top + 6;
    final noteBottom = textRect.bottom - footerReserve;
    if (noteTop > noteBottom + 0.5) {
      throw StateError(
        'Adaptive story metadata consumed the composition-approved narrative area: '
        '${noteTop.toStringAsFixed(2)} > ${noteBottom.toStringAsFixed(2)}.',
      );
    }
    final noteRect = Rect.fromLTWH(
      textRect.left,
      noteTop,
      textRect.width,
      math.max(0.0, noteBottom - noteTop),
    );
    canvas.save();
    canvas.clipRect(noteRect);
    _paintParagraph(
      canvas,
      text: note,
      rect: noteRect,
      style: TravelBookNarrativeTypography.bodyStyle(
        continuation: continuation,
        color: primary,
      ),
    );
    canvas.restore();

    if (showStepMeta) {
      final footerY = textRect.bottom - 150;
      final footerValues =
          <({String? text, _StoryWeatherBadgeData? weather, bool rating})>[
            for (final segment in footerSegments)
              (text: segment, weather: null, rating: false),
            if (weatherBadge != null)
              (text: null, weather: weatherBadge, rating: false),
            if (_storyRatingValue(data) case final ratingValue?)
              (text: ratingValue, weather: null, rating: true),
          ];
      if (footerValues.isNotEmpty) {
        final columnWidth = (textRect.width - 24) / footerValues.length;
        for (var index = 0; index < footerValues.length; index++) {
          final itemRect = Rect.fromLTWH(
            textRect.left + (index * (columnWidth + 12)),
            footerY,
            columnWidth,
            64,
          );
          final item = footerValues[index];
          final weather = item.weather;
          if (weather != null) {
            _paintWeatherBadge(
              canvas,
              weather: weather,
              rect: itemRect,
              accent: accent,
              textColor: secondary,
              metadataScale: metadataScale,
            );
          } else {
            _paintParagraph(
              canvas,
              text: _upperForTravelBookDisplay(
                item.text!,
                localeTag: data.localeTag,
              ),
              rect: itemRect,
              style: TextStyle(
                color: item.rating ? _travelBookRatingGold : secondary,
                fontSize: (item.rating ? 28 : 22) * metadataScale,
                fontWeight: item.rating ? FontWeight.w800 : FontWeight.w600,
                height: 1.22,
                fontFamily: _summaryRasterRegularFontFamily,
              ),
            );
          }
        }
      }

      if (data.tripDayLabel?.trim().isNotEmpty == true) {
        final tripDay = data.tripDayLabel!.trim();
        final chipStyle = TextStyle(
          color: Colors.white,
          fontSize: 22 * metadataScale,
          fontWeight: FontWeight.w700,
          height: 1.2,
          letterSpacing: 0.4,
          fontFamily: _summaryRasterBoldFontFamily,
        );
        final labelPainter =
            TextPainter(
              text: TextSpan(text: tripDay, style: chipStyle),
              textDirection: _storyTextDirection,
              maxLines: 1,
            )..layout(
              maxWidth: math.max(1.0, math.min(220.0, textRect.width) - 28.0),
            );
        final chipMaxWidth = math.min(220.0, textRect.width);
        final chipMinWidth = math.min(136.0, chipMaxWidth);
        final chipWidth = (labelPainter.width + 28.0)
            .clamp(chipMinWidth, chipMaxWidth)
            .toDouble();
        final chipRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(textRect.left, textRect.bottom - 50, chipWidth, 42),
          const Radius.circular(999),
        );
        canvas.drawRRect(chipRect, Paint()..color = accent);
        _paintFreeText(
          canvas,
          text: tripDay,
          rect: Rect.fromLTWH(
            textRect.left,
            textRect.bottom - 43,
            chipWidth,
            28,
          ),
          style: chipStyle,
          textAlign: TextAlign.center,
        );
      }
    }
  }

  void _paintWeatherBadge(
    Canvas canvas, {
    required _StoryWeatherBadgeData weather,
    required Rect rect,
    required Color accent,
    required Color textColor,
    required double metadataScale,
  }) {
    final iconKey = weather.iconKey;
    var textLeft = rect.left;
    if (iconKey != null) {
      final iconSize = 30.0;
      final iconRect = Rect.fromLTWH(
        rect.left,
        rect.top + 2,
        iconSize,
        iconSize,
      );
      canvas.save();
      canvas.translate(iconRect.left, iconRect.top);
      TravelBookWeatherIconPainter(
        iconKey: iconKey,
        color: accent,
      ).paint(canvas, iconRect.size);
      canvas.restore();
      textLeft = iconRect.right + 10;
    }

    _paintFreeText(
      canvas,
      text: weather.temperatureLabel.toUpperCase(),
      rect: Rect.fromLTWH(textLeft, rect.top + 1, rect.right - textLeft, 32),
      style: TextStyle(
        color: textColor,
        fontSize: 22 * metadataScale,
        fontWeight: FontWeight.w600,
        height: 1.0,
        fontFamily: _summaryRasterRegularFontFamily,
      ),
    );
  }

  double _paintParagraph(
    Canvas canvas, {
    required String text,
    required Rect rect,
    required TextStyle style,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: _storyTextDirection,
      textAlign: TextAlign.left,
    )..layout(maxWidth: rect.width);
    textRuns?.add(
      _PdfTextRun(
        text: text,
        rect: rect,
        style: style,
        textAlign: TextAlign.left,
        textDirection: _storyTextDirection,
        maxLines: null,
        centerVertically: false,
      ),
    );
    if (painter.height > rect.height + 0.5) {
      throw StateError(
        'Adaptive story text exceeded its composition-approved rectangle: '
        '${painter.height.toStringAsFixed(2)} > ${rect.height.toStringAsFixed(2)}.',
      );
    }
    if (paintTypography) painter.paint(canvas, Offset(rect.left, rect.top));
    return painter.height;
  }

  double _paintFreeText(
    Canvas canvas, {
    required String text,
    required Rect rect,
    required TextStyle style,
    TextAlign textAlign = TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: _storyTextDirection,
      textAlign: textAlign,
    )..layout(maxWidth: rect.width);
    textRuns?.add(
      _PdfTextRun(
        text: text,
        rect: rect,
        style: style,
        textAlign: textAlign,
        textDirection: _storyTextDirection,
        maxLines: 1,
        centerVertically: false,
      ),
    );
    if (painter.height > rect.height + 0.5) {
      throw StateError(
        'Adaptive story metadata exceeded its composition-approved rectangle: '
        '${painter.height.toStringAsFixed(2)} > ${rect.height.toStringAsFixed(2)}.',
      );
    }
    final dx = textAlign == TextAlign.center
        ? rect.left + (rect.width - painter.width) / 2
        : rect.left;
    if (paintTypography) painter.paint(canvas, Offset(dx, rect.top));
    return painter.height;
  }

  TextDirection get _storyTextDirection {
    final language = (data.localeTag ?? '')
        .trim()
        .toLowerCase()
        .split(RegExp('[-_]'))
        .first;
    return const {'ar', 'fa', 'he', 'ur'}.contains(language)
        ? TextDirection.rtl
        : TextDirection.ltr;
  }

  @override
  bool shouldRepaint(covariant _StoryEditorialPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.theme != theme ||
        oldDelegate.continuation != continuation ||
        oldDelegate.photoImage != photoImage ||
        oldDelegate.countryFlagImage != countryFlagImage ||
        oldDelegate.paintTypography != paintTypography;
  }
}

class _GalleryEditorialPainter extends CustomPainter {
  final List<PhotoBlock> photos;
  final List<ui.Image?> images;
  final TravelBookThemePack theme;
  final int? rating;

  const _GalleryEditorialPainter({
    required this.photos,
    required this.images,
    required this.theme,
    this.rating,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final background = _previewWarmSurface(theme, tintOpacity: 0.08);
    canvas.drawRect(Offset.zero & size, Paint()..color = background);

    const inset = 34.0;
    const gap = 24.0;
    final frame = Rect.fromLTWH(
      inset,
      inset,
      size.width - (inset * 2),
      size.height - (inset * 2),
    );
    final rects = _resolveRects(frame, gap);
    for (var index = 0; index < rects.length; index++) {
      _paintPhoto(canvas, rects[index], index);
    }
    _paintRatingBadge(canvas, frame);
  }

  List<Rect> _resolveRects(Rect frame, double gap) {
    if (photos.isEmpty) return const <Rect>[];
    return switch (photos.length) {
      1 => <Rect>[frame],
      2 => _resolveDuoRects(frame, gap),
      3 => <Rect>[
        Rect.fromLTWH(
          frame.left,
          frame.top,
          (frame.width - gap) * 0.59,
          frame.height,
        ),
        Rect.fromLTWH(
          frame.left + ((frame.width - gap) * 0.59) + gap,
          frame.top,
          (frame.width - gap) * 0.41,
          (frame.height - gap) / 2,
        ),
        Rect.fromLTWH(
          frame.left + ((frame.width - gap) * 0.59) + gap,
          frame.top + ((frame.height - gap) / 2) + gap,
          (frame.width - gap) * 0.41,
          (frame.height - gap) / 2,
        ),
      ],
      4 => _resolveFourGridRects(frame, gap),
      5 => _resolveFiveRects(frame, gap),
      _ => _resolveSixGridRects(frame, gap),
    };
  }

  List<Rect> _resolveDuoRects(Rect frame, double gap) {
    final leftFlex = _getDuoFlex(photos, 0).toDouble();
    final rightFlex = _getDuoFlex(photos, 1).toDouble();
    final usableWidth = frame.width - gap;
    final leftWidth = usableWidth * (leftFlex / (leftFlex + rightFlex));
    final rightWidth = usableWidth - leftWidth;
    return <Rect>[
      Rect.fromLTWH(frame.left, frame.top, leftWidth, frame.height),
      Rect.fromLTWH(
        frame.left + leftWidth + gap,
        frame.top,
        rightWidth,
        frame.height,
      ),
    ];
  }

  List<Rect> _resolveFourGridRects(Rect frame, double gap) {
    final cellWidth = (frame.width - gap) / 2;
    final cellHeight = (frame.height - gap) / 2;
    return <Rect>[
      Rect.fromLTWH(frame.left, frame.top, cellWidth, cellHeight),
      Rect.fromLTWH(
        frame.left + cellWidth + gap,
        frame.top,
        cellWidth,
        cellHeight,
      ),
      Rect.fromLTWH(
        frame.left,
        frame.top + cellHeight + gap,
        cellWidth,
        cellHeight,
      ),
      Rect.fromLTWH(
        frame.left + cellWidth + gap,
        frame.top + cellHeight + gap,
        cellWidth,
        cellHeight,
      ),
    ];
  }

  List<Rect> _resolveFiveRects(Rect frame, double gap) {
    final heroWidth = (frame.width - gap) * 0.56;
    final sideWidth = (frame.width - gap) - heroWidth;
    final cellHeight = (frame.height - gap) / 2;
    final halfSideWidth = (sideWidth - gap) / 2;
    final sideLeft = frame.left + heroWidth + gap;
    return <Rect>[
      Rect.fromLTWH(frame.left, frame.top, heroWidth, frame.height),
      Rect.fromLTWH(sideLeft, frame.top, halfSideWidth, cellHeight),
      Rect.fromLTWH(
        sideLeft + halfSideWidth + gap,
        frame.top,
        halfSideWidth,
        cellHeight,
      ),
      Rect.fromLTWH(
        sideLeft,
        frame.top + cellHeight + gap,
        halfSideWidth,
        cellHeight,
      ),
      Rect.fromLTWH(
        sideLeft + halfSideWidth + gap,
        frame.top + cellHeight + gap,
        halfSideWidth,
        cellHeight,
      ),
    ];
  }

  List<Rect> _resolveSixGridRects(Rect frame, double gap) {
    final cellWidth = (frame.width - (gap * 2)) / 3;
    final cellHeight = (frame.height - gap) / 2;
    return <Rect>[
      for (var row = 0; row < 2; row++)
        for (var col = 0; col < 3; col++)
          Rect.fromLTWH(
            frame.left + ((cellWidth + gap) * col),
            frame.top + ((cellHeight + gap) * row),
            cellWidth,
            cellHeight,
          ),
    ];
  }

  void _paintRatingBadge(Canvas canvas, Rect frame) {
    final label = travelBookRatingLabel(rating);
    if (label == null) return;
    const accent = _travelBookRatingGold;
    const textColor = _travelBookRatingGold;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(frame.left + 18, frame.bottom - 70, 180, 52),
      const Radius.circular(999),
    );
    canvas.drawRRect(rect, Paint()..color = accent.withValues(alpha: 0.20));
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = accent.withValues(alpha: 0.68),
    );
    _paintFreeText(
      canvas,
      text: label,
      rect: Rect.fromLTWH(rect.left + 12, rect.top + 10, rect.width - 24, 32),
      style: TextStyle(
        color: textColor,
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.5,
        fontFamily: _summaryRasterBoldFontFamily,
      ),
      textAlign: TextAlign.center,
    );
  }

  double _paintFreeText(
    Canvas canvas, {
    required String text,
    required Rect rect,
    required TextStyle style,
    TextAlign textAlign = TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: textAlign,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: rect.width);
    final dx = textAlign == TextAlign.center
        ? rect.left + (rect.width - painter.width) / 2
        : rect.left;
    painter.paint(canvas, Offset(dx, rect.top));
    return painter.height;
  }

  void _paintPhoto(Canvas canvas, Rect rect, int index) {
    final photo = index < photos.length ? photos[index] : null;
    final image = index < images.length ? images[index] : null;
    final base = _previewWarmSurface(theme, tintOpacity: 0.12);
    final fill = photo?.dominantColorHex == null
        ? base
        : _previewBlend(
            base,
            travelBookColorFromHex(photo!.dominantColorHex!),
            0.18,
          );
    final radius = Radius.circular(
      index == 0 && photos.length != 4 && photos.length != 6 ? 30 : 24,
    );
    final photoRect = RRect.fromRectAndRadius(rect, radius);
    canvas.drawRRect(photoRect, Paint()..color = fill);
    if (image == null) {
      return;
    }
    canvas.save();
    canvas.clipRRect(photoRect);
    paintImage(
      canvas: canvas,
      rect: rect,
      image: image,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GalleryEditorialPainter oldDelegate) {
    return oldDelegate.photos != photos ||
        oldDelegate.images != images ||
        oldDelegate.theme != theme ||
        oldDelegate.rating != rating;
  }
}
