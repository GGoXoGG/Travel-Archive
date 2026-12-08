part of '../travel_book_render_service.dart';

class _PreviewSummaryEditorialTemplate extends StatefulWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewSummaryEditorialTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  State<_PreviewSummaryEditorialTemplate> createState() =>
      _PreviewSummaryEditorialTemplateState();
}

class _PreviewSummaryEditorialTemplateState
    extends State<_PreviewSummaryEditorialTemplate> {
  late Future<_SummaryEditorialAssets> _assetsFuture;
  _SummaryEditorialAssets? _ownedAssets;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _reloadAssets();
  }

  @override
  void didUpdateWidget(_PreviewSummaryEditorialTemplate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.summaryEditorial != widget.data.summaryEditorial) {
      _reloadAssets();
    }
  }

  void _reloadAssets() {
    final generation = ++_loadGeneration;
    _disposeOwnedAssets(_ownedAssets);
    _ownedAssets = null;
    _assetsFuture =
        _loadSummaryEditorialAssets(
          widget.data.summaryEditorial,
          lightweightPreview: true,
        ).then((assets) {
          if (!mounted || generation != _loadGeneration) {
            _disposeOwnedAssets(assets);
          } else {
            _ownedAssets = assets;
          }
          return assets;
        });
  }

  void _disposeOwnedAssets(_SummaryEditorialAssets? assets) {
    for (final image in assets?.stopImages.values ?? const <ui.Image>[]) {
      image.dispose();
    }
    for (final image in assets?.flagImages.values ?? const <ui.Image>[]) {
      image.dispose();
    }
    // Route backdrop and brand logo are process-level decoded assets shared by
    // every compact and full preview. Disposing them from one preview invalidates
    // the image still used by the other surface.
  }

  @override
  void dispose() {
    _loadGeneration += 1;
    _disposeOwnedAssets(_ownedAssets);
    _ownedAssets = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_SummaryEditorialAssets>(
      future: _assetsFuture,
      builder: (context, snapshot) {
        final assets =
            (snapshot.connectionState == ConnectionState.done
                ? snapshot.data
                : null) ??
            const _SummaryEditorialAssets(
              stopImages: <String, ui.Image>{},
              flagImages: <String, ui.Image>{},
              routeBackdrop: null,
              brandLogo: null,
            );
        return CustomPaint(
          painter: _SummaryEditorialPainter(
            summary: widget.data.summaryEditorial,
            theme: widget.theme,
            compact: widget.compact,
            stopImages: assets.stopImages,
            flagImages: assets.flagImages,
            routeBackdropImage: assets.routeBackdrop,
            brandLogoImage: assets.brandLogo,
            localeTag: _previewLocaleTag(widget.data, context),
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _PreviewSummaryCountriesStatsTemplate extends StatefulWidget {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;

  const _PreviewSummaryCountriesStatsTemplate({
    required this.data,
    required this.theme,
    required this.compact,
  });

  @override
  State<_PreviewSummaryCountriesStatsTemplate> createState() =>
      _PreviewSummaryCountriesStatsTemplateState();
}

class _PreviewSummaryCountriesStatsTemplateState
    extends State<_PreviewSummaryCountriesStatsTemplate> {
  late Future<Map<String, ui.Image>> _flagImagesFuture;
  Map<String, ui.Image>? _ownedFlagImages;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _reloadFlags();
  }

  @override
  void didUpdateWidget(_PreviewSummaryCountriesStatsTemplate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.countryList != widget.data.countryList) {
      _reloadFlags();
    }
  }

  void _reloadFlags() {
    final generation = ++_loadGeneration;
    _disposeFlags(_ownedFlagImages);
    final countries = widget.data.countryList?.countries ?? const <String>[];
    _ownedFlagImages = _cloneCachedCountryFlagImages(
      countryNames: countries,
      countryIdAt: widget.data.summaryCountryIdAt,
    );
    _flagImagesFuture =
        _loadCountryFlagImages(
          countryNames: countries,
          countryIdAt: widget.data.summaryCountryIdAt,
        ).then((images) {
          if (!mounted || generation != _loadGeneration) {
            _disposeFlags(images);
          } else {
            _disposeFlags(_ownedFlagImages);
            _ownedFlagImages = images;
          }
          return images;
        });
  }

  void _disposeFlags(Map<String, ui.Image>? images) {
    for (final image in images?.values ?? const <ui.Image>[]) {
      image.dispose();
    }
  }

  @override
  void dispose() {
    _loadGeneration += 1;
    _disposeFlags(_ownedFlagImages);
    _ownedFlagImages = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, ui.Image>>(
      future: _flagImagesFuture,
      initialData: _ownedFlagImages,
      builder: (context, snapshot) => CustomPaint(
        painter: _SummaryCountriesStatsPainter(
          data: widget.data,
          theme: widget.theme,
          compact: widget.compact,
          localeTag: _previewLocaleTag(widget.data, context),
          flagImages: snapshot.data ?? const <String, ui.Image>{},
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}
