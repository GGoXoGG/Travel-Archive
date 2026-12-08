part of '../travel_book_render_service.dart';

class _TravelBookPreviewMediaScope extends InheritedWidget {
  final int photoDecodeWidth;
  const _TravelBookPreviewMediaScope({
    required this.photoDecodeWidth,
    required super.child,
  });

  @override
  bool updateShouldNotify(_TravelBookPreviewMediaScope oldWidget) =>
      photoDecodeWidth != oldWidget.photoDecodeWidth;
}

int _previewPhotoDecodeWidthOf(BuildContext context) =>
    context
        .dependOnInheritedWidgetOfExactType<_TravelBookPreviewMediaScope>()
        ?.photoDecodeWidth ??
    1440;

mixin _TravelBookPreviewMediaState<T extends StatefulWidget> on State<T> {
  int previewPhotoDecodeWidth = 1440;
  bool _previewMediaReady = false;
  void reloadPreviewMedia();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = _previewPhotoDecodeWidthOf(context);
    if (!_previewMediaReady || next != previewPhotoDecodeWidth) {
      _previewMediaReady = true;
      previewPhotoDecodeWidth = next;
      reloadPreviewMedia();
    }
  }
}

const _pageResolver = TravelBookPageResolver();
const _photoResolver = TravelBookPhotoResolver();

const _renderPresentation = TravelBookRenderPresentationService();
const _renderImageTreatment = TravelBookRenderImageTreatmentService();
const _coverLayout = TravelBookCoverLayoutService();
const _coverEditorialInkHex = '#6B2F42';
const _coverDisplayFontFamily = 'NotoSerifDisplay';
const _summaryRasterRegularFontFamily = 'TravelBookSummaryInterRegular';
const _summaryRasterBoldFontFamily = 'TravelBookSummaryInterBold';
const _travelBookRatingGold = Color(0xFFC98F45);
const _travelBookRatingGoldPdf = PdfColor.fromInt(0xFFC98F45);
// package:pdf flattens alpha colors used by BoxDecoration in some viewers.
// Preblend the rating-chip colors against the light book surface so its fill
// remains pale and the vector stars keep their intended contrast everywhere.
const _travelBookRatingChipFillPdf = PdfColor.fromInt(0xFFF5EBDD);
const _travelBookRatingChipBorderPdf = PdfColor.fromInt(0xFFDCB686);
const _summaryRasterDisplayFontFamily = 'TravelBookSummaryInterBold';
Future<void>? _summaryRasterFontLoadFuture;
Future<ui.Image?>? _summaryRouteBackdropFuture;
Future<Uint8List?>? _closingEditorialDecorationBytesFuture;
Future<Uint8List?>? _travelBookBrandLogoBytesFuture;
Future<ui.Image?>? _travelBookBrandLogoImageFuture;
const _closingDecorationAsset =
    'assets/travel_book/closing_editorial_decoration.png';
const _travelBookBrandLogoAsset = 'assets/brand/memory_map_final_logo.png';
final travelBookLandscape297x210PageFormat = PdfPageFormat(
  29.7 * PdfPageFormat.cm,
  21.0 * PdfPageFormat.cm,
);

/// A typography run resolved by the canonical Flutter painter.
///
/// Preview paints the run directly. PDF rasterizes only the photographic and
/// decorative layer, then replays these runs as real PDF text so copy/search
/// and print typography are preserved without introducing a second layout
/// calculation.
class _PdfTextRun {
  final String text;
  final Rect rect;
  final TextStyle style;
  final TextAlign textAlign;
  final TextDirection textDirection;
  final int? maxLines;
  final bool centerVertically;

  const _PdfTextRun({
    required this.text,
    required this.rect,
    required this.style,
    required this.textAlign,
    required this.textDirection,
    required this.maxLines,
    required this.centerVertically,
  });
}

class _PdfFlagPlacement {
  final String countryCode;
  final Rect rect;

  const _PdfFlagPlacement({required this.countryCode, required this.rect});
}

class _PdfImageRun {
  final pw.MemoryImage image;
  final Rect rect;

  const _PdfImageRun({required this.image, required this.rect});
}

class _PdfRasterTextLayer {
  final pw.MemoryImage image;
  final Size sourceSize;
  final List<_PdfTextRun> textRuns;
  final List<_PdfImageRun> imageRuns;

  const _PdfRasterTextLayer({
    required this.image,
    required this.sourceSize,
    required this.textRuns,
    this.imageRuns = const <_PdfImageRun>[],
  });
}

String? _resolvePreviewPhotoPath(PhotoBlock photo) {
  return _photoResolver.previewPath(photo);
}

String _previewLocaleTag(
  TravelBookResolvedPageData data,
  BuildContext context,
) {
  final explicit = data.localeTag?.trim();
  if (explicit != null && explicit.isNotEmpty) return explicit;
  return Localizations.localeOf(context).toLanguageTag();
}

String? _resolveExportPhotoPath(PhotoBlock photo) {
  return _photoResolver.exportPath(photo);
}

String? _resolveExportSummaryImagePath(SummaryEditorialPreviewImage image) {
  return _photoResolver.summaryImageExportPath(image);
}

String? _resolvePreviewSummaryImagePath(SummaryEditorialPreviewImage image) {
  return _photoResolver.summaryImagePreviewPath(image);
}

String _resolveCoverBackgroundHex(TravelBookResolvedPageData data) {
  return normalizeTravelBookHex(data.background?.colorHex ?? '') ?? '#FFFFFF';
}

String _localizedMemoryTitle(TravelBookResolvedPageData data) {
  final fallback = TravelBookEditorialCopy.forLocale(
    data.localeTag,
  ).summaryMemorySingular;
  return data.titleOr(fallback);
}

TextDirection _travelBookTextDirection(String? localeTag) {
  final language = localeTag?.split(RegExp('[-_]')).first.toLowerCase();
  return const {'ar', 'fa', 'he', 'ur'}.contains(language)
      ? TextDirection.rtl
      : TextDirection.ltr;
}

String? _coverDisplayFontFamilyFor(String? localeTag) {
  final language = localeTag?.split(RegExp('[-_]')).first.toLowerCase();
  // The display serif intentionally covers the Latin-script editorial voice.
  // Script-specific app/PDF fallbacks remain authoritative elsewhere.
  return const {'ar', 'fa', 'he', 'ur', 'ja', 'ko', 'zh'}.contains(language)
      ? null
      : _coverDisplayFontFamily;
}

TravelBookCoverPosterLayout _resolveCoverPosterLayout({
  required double canvasWidth,
  required double canvasHeight,
  required TravelBookResolvedPageData data,
  required bool compact,
}) {
  return _coverLayout.resolvePosterLayout(
    canvasWidth: canvasWidth,
    canvasHeight: canvasHeight,
    titleLength: data.titleOr(TravelBookEditorialCopy.brandSecondary).length,
    photoAspectRatio: data.firstPhoto?.aspectRatio,
    compact: compact,
  );
}

Color _flagColor(String hex) => travelBookColorFromHex(hex);

List<Color>? _resolveFlagStripes(String? countryId) {
  return switch (countryId?.trim().toUpperCase()) {
    'FR' => [_flagColor('#244AA5'), Colors.white, _flagColor('#E23D42')],
    'IT' => [_flagColor('#2E8B57'), Colors.white, _flagColor('#D9454B')],
    'NL' => [_flagColor('#AE1C28'), Colors.white, _flagColor('#21468B')],
    'DE' => [Colors.black, _flagColor('#DD0000'), _flagColor('#FFCE00')],
    'ES' => [
      _flagColor('#AA151B'),
      _flagColor('#F1BF00'),
      _flagColor('#AA151B'),
    ],
    'AT' => [_flagColor('#ED2939'), Colors.white, _flagColor('#ED2939')],
    'HU' => [_flagColor('#CE2939'), Colors.white, _flagColor('#477050')],
    'BE' => [Colors.black, _flagColor('#FFD90C'), _flagColor('#EF3340')],
    _ => null,
  };
}

String? _resolveFlagCountryCode(String? countryId, String? countryName) {
  return TravelBookCountryLocalization.resolveCountryCode(
    countryId,
    fallbackName: countryName,
  );
}

String? _countryFlagAssetPath(String? countryId, String? countryName) {
  final code = _resolveFlagCountryCode(countryId, countryName);
  return code == null
      ? null
      : 'assets/travel_book/flags/${code.toLowerCase()}.png';
}

final Map<String, ui.Image> _previewCountryFlagImageCache =
    <String, ui.Image>{};
final Map<String, Future<ui.Image?>> _previewCountryFlagLoads =
    <String, Future<ui.Image?>>{};

// Story-opening pages are painted on a canonical canvas, so they cannot use
// Flutter's ImageProvider cache directly. Keep a small decoded master cache and
// hand every painter its own clone. This prevents a freshly recomposed
// one-photo story page from flashing an empty paper surface while the exact
// same photograph is decoded again.
final LinkedHashMap<String, ui.Image> _previewPhotoImageCache =
    LinkedHashMap<String, ui.Image>();
final Map<String, Future<ui.Image?>> _previewPhotoImageLoads =
    <String, Future<ui.Image?>>{};
const _previewPhotoImageCacheLimit = 12;

Future<ui.Image?> _loadPreviewPhotoUiImage(
  String path, {
  required int targetWidth,
}) async {
  final normalized = path.trim();
  if (normalized.isEmpty) return null;
  final width = targetWidth.clamp(1, 4096);
  final key = '$normalized@$width';
  final cached = _previewPhotoImageCache.remove(key);
  if (cached != null) {
    _previewPhotoImageCache[key] = cached;
    return cached.clone();
  }
  try {
    final master = await _previewPhotoImageLoads.putIfAbsent(key, () async {
      final file = File(normalized);
      if (!await file.exists()) return null;
      final decoded = await _decodeUiImage(
        await file.readAsBytes(),
        targetWidth: width,
      );
      if (decoded == null) return null;
      _previewPhotoImageCache[key] = decoded;
      while (_previewPhotoImageCache.length > _previewPhotoImageCacheLimit) {
        final oldestKey = _previewPhotoImageCache.keys.first;
        _previewPhotoImageCache.remove(oldestKey)?.dispose();
      }
      return decoded;
    });
    return master?.clone();
  } catch (_) {
    return null;
  } finally {
    _previewPhotoImageLoads.remove(key);
  }
}

Future<ui.Image?> _loadCountryFlagUiImage(
  String? countryId,
  String? countryName,
) async {
  final path = _countryFlagAssetPath(countryId, countryName);
  if (path == null) return null;
  final cached = _previewCountryFlagImageCache[path];
  if (cached != null) return cached.clone();
  try {
    final master = await _previewCountryFlagLoads.putIfAbsent(path, () async {
      final data = await rootBundle.load(path);
      final decoded = await _decodeUiImage(data.buffer.asUint8List());
      if (decoded != null) _previewCountryFlagImageCache[path] = decoded;
      return decoded;
    });
    return master?.clone();
  } catch (_) {
    _previewCountryFlagLoads.remove(path);
    return null;
  }
}

Map<String, ui.Image> _cloneCachedCountryFlagImages({
  required List<String> countryNames,
  required String? Function(int index) countryIdAt,
}) {
  final images = <String, ui.Image>{};
  for (var index = 0; index < countryNames.length; index++) {
    final countryId = countryIdAt(index);
    final countryName = countryNames[index];
    final code = _resolveFlagCountryCode(countryId, countryName);
    final path = _countryFlagAssetPath(countryId, countryName);
    if (code == null || path == null || images.containsKey(code)) continue;
    final cached = _previewCountryFlagImageCache[path];
    if (cached != null) images[code] = cached.clone();
  }
  return images;
}

Future<Map<String, ui.Image>> _loadCountryFlagImages({
  required List<String> countryNames,
  required String? Function(int index) countryIdAt,
}) async {
  final images = <String, ui.Image>{};
  for (var index = 0; index < countryNames.length; index++) {
    final countryId = countryIdAt(index);
    final countryName = countryNames[index];
    final code = _resolveFlagCountryCode(countryId, countryName);
    if (code == null || images.containsKey(code)) continue;
    final image = await _loadCountryFlagUiImage(countryId, countryName);
    if (image != null) images[code] = image;
  }
  return images;
}

void _paintFlagBadge(
  Canvas canvas,
  Rect rect,
  String? countryId, {
  String? countryName,
  ui.Image? flagImage,
  required Color fallbackColor,
}) {
  final normalized = _resolveFlagCountryCode(countryId, countryName);
  final badge = RRect.fromRectAndRadius(
    rect,
    Radius.circular(math.min(2.5, rect.height * 0.14)),
  );
  canvas.save();
  canvas.clipRRect(badge);

  if (flagImage != null) {
    paintImage(
      canvas: canvas,
      rect: rect,
      image: flagImage,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.high,
    );
    canvas.restore();
    canvas.drawRRect(
      badge,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    return;
  }

  void paintHorizontal(List<Color> colors) {
    final stripeHeight = rect.height / colors.length;
    for (var i = 0; i < colors.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left,
          rect.top + (i * stripeHeight),
          rect.width,
          stripeHeight,
        ),
        Paint()..color = colors[i],
      );
    }
  }

  void paintVertical(List<Color> colors) {
    final stripeWidth = rect.width / colors.length;
    for (var i = 0; i < colors.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left + (i * stripeWidth),
          rect.top,
          stripeWidth,
          rect.height,
        ),
        Paint()..color = colors[i],
      );
    }
  }

  final flagEmoji = TravelBookCountryLocalization.flagEmoji(normalized);
  final hasVectorFlag = const {
    'FR',
    'IT',
    'BE',
    'ES',
    'NL',
    'DE',
    'AT',
    'HU',
    'JP',
    'TR',
    'CZ',
    'GR',
    'AL',
  }.contains(normalized);
  if (flagEmoji != null && !hasVectorFlag) {
    canvas.drawRRect(
      badge,
      Paint()..color = Colors.white.withValues(alpha: 0.88),
    );
    final textPainter = TextPainter(
      text: TextSpan(
        text: flagEmoji,
        style: TextStyle(
          fontSize: rect.height * 0.92,
          height: 1.0,
          fontFamily: 'Noto Color Emoji',
        ),
      ),
      maxLines: 1,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: rect.width);
    textPainter.paint(
      canvas,
      Offset(
        rect.left + (rect.width - textPainter.width) / 2,
        rect.top + (rect.height - textPainter.height) / 2,
      ),
    );
  } else if (normalized == 'FR' || normalized == 'IT' || normalized == 'BE') {
    paintVertical(_resolveFlagStripes(normalized)!);
  } else if (normalized == 'ES' ||
      normalized == 'NL' ||
      normalized == 'DE' ||
      normalized == 'AT' ||
      normalized == 'HU') {
    paintHorizontal(_resolveFlagStripes(normalized)!);
  } else if (normalized == 'JP') {
    canvas.drawRect(rect, Paint()..color = Colors.white);
    canvas.drawCircle(
      rect.center,
      rect.height * 0.26,
      Paint()..color = _flagColor('#BC002D'),
    );
  } else if (normalized == 'TR') {
    canvas.drawRect(rect, Paint()..color = _flagColor('#E30A17'));
    final crescentCenter = Offset(
      rect.left + rect.width * 0.42,
      rect.center.dy,
    );
    canvas.drawCircle(
      crescentCenter,
      rect.height * 0.22,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(crescentCenter.dx + rect.height * 0.08, crescentCenter.dy),
      rect.height * 0.18,
      Paint()..color = _flagColor('#E30A17'),
    );
    canvas.drawCircle(
      Offset(rect.left + rect.width * 0.63, rect.center.dy),
      rect.height * 0.07,
      Paint()..color = Colors.white,
    );
  } else if (normalized == 'CZ') {
    paintHorizontal([Colors.white, _flagColor('#D7141A')]);
    final triangle = Path()
      ..moveTo(rect.left, rect.top)
      ..lineTo(rect.left + rect.width * 0.45, rect.center.dy)
      ..lineTo(rect.left, rect.bottom)
      ..close();
    canvas.drawPath(triangle, Paint()..color = _flagColor('#11457E'));
  } else if (normalized == 'GR') {
    final blue = _flagColor('#0D5EAF');
    paintHorizontal([blue, Colors.white, blue, Colors.white, blue]);
    final canton = Rect.fromLTWH(
      rect.left,
      rect.top,
      rect.width * 0.42,
      rect.height * 0.56,
    );
    canvas.drawRect(canton, Paint()..color = blue);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(canton.center.dx, canton.center.dy),
        width: canton.width * 0.18,
        height: canton.height,
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(canton.center.dx, canton.center.dy),
        width: canton.width,
        height: canton.height * 0.18,
      ),
      Paint()..color = Colors.white,
    );
  } else if (normalized == 'AL') {
    canvas.drawRect(rect, Paint()..color = _flagColor('#E41E20'));
    final eagle = Path()
      ..moveTo(rect.center.dx, rect.top + rect.height * 0.20)
      ..lineTo(rect.left + rect.width * 0.25, rect.top + rect.height * 0.37)
      ..lineTo(rect.left + rect.width * 0.42, rect.center.dy)
      ..lineTo(rect.left + rect.width * 0.28, rect.bottom - rect.height * 0.22)
      ..lineTo(rect.center.dx, rect.bottom - rect.height * 0.35)
      ..lineTo(rect.right - rect.width * 0.28, rect.bottom - rect.height * 0.22)
      ..lineTo(rect.right - rect.width * 0.42, rect.center.dy)
      ..lineTo(rect.right - rect.width * 0.25, rect.top + rect.height * 0.37)
      ..close();
    canvas.drawPath(eagle, Paint()..color = Colors.black);
  } else {
    canvas.drawRect(
      rect,
      Paint()..color = fallbackColor.withValues(alpha: 0.16),
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, rect.width * 0.33, rect.height),
      Paint()..color = fallbackColor,
    );
  }

  canvas.restore();
  canvas.drawRRect(
    badge,
    Paint()
      ..color = Colors.black.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );
}

Future<ui.Image?> _loadSummaryUiImage(
  SummaryEditorialPreviewImage? image, {
  bool preview = false,
  int? targetWidth,
}) async {
  if (image == null) return null;
  final path = preview
      ? _resolvePreviewSummaryImagePath(image)
      : _resolveExportSummaryImagePath(image);
  if (path == null || path.isEmpty) return null;
  final file = File(path);
  if (!await file.exists()) return null;
  try {
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: targetWidth,
    );
    try {
      final frame = await codec.getNextFrame();
      return frame.image;
    } finally {
      codec.dispose();
    }
  } catch (_) {
    return null;
  }
}

Future<Map<String, ui.Image>> _loadSummaryPreviewImages(
  SummaryEditorialBlock? summary, {
  bool lightweight = false,
}) async {
  final stops = summary?.routePreview?.previewStops ?? const [];
  final decoded = await Future.wait([
    for (final stop in stops)
      _loadSummaryUiImage(
        stop.image,
        preview: lightweight,
        targetWidth: lightweight ? 320 : null,
      ),
  ]);
  final images = <String, ui.Image>{};
  for (var index = 0; index < stops.length; index++) {
    final image = decoded[index];
    if (image != null) images[stops[index].memoryId] = image;
  }
  return images;
}

class _SummaryEditorialAssets {
  final Map<String, ui.Image> stopImages;
  final Map<String, ui.Image> flagImages;
  final ui.Image? routeBackdrop;
  final ui.Image? brandLogo;

  const _SummaryEditorialAssets({
    required this.stopImages,
    required this.flagImages,
    required this.routeBackdrop,
    required this.brandLogo,
  });
}

Future<_SummaryEditorialAssets> _loadSummaryEditorialAssets(
  SummaryEditorialBlock? summary, {
  bool loadFlags = true,
  bool lightweightPreview = false,
}) async {
  final flagImages = <String, ui.Image>{};
  if (loadFlags) {
    for (final country
        in summary?.countries.items ?? const <SummaryEditorialCountry>[]) {
      final code = _resolveFlagCountryCode(country.countryId, country.name);
      if (code == null || flagImages.containsKey(code)) continue;
      final image = await _loadCountryFlagUiImage(
        country.countryId,
        country.name,
      );
      if (image != null) flagImages[code] = image;
    }
  }
  final results = await Future.wait<Object?>([
    _loadSummaryPreviewImages(summary, lightweight: lightweightPreview),
    _loadSummaryRouteBackdropImage(),
    _loadTravelBookBrandLogoImage(),
  ]);
  return _SummaryEditorialAssets(
    stopImages: results[0] as Map<String, ui.Image>,
    flagImages: flagImages,
    routeBackdrop: results[1] as ui.Image?,
    brandLogo: results[2] as ui.Image?,
  );
}

class _AtlasBackgroundImage {
  final ui.Image image;
  final TravelBookResolvedMapViewport viewport;

  const _AtlasBackgroundImage({required this.image, required this.viewport});
}

final Map<String, Future<_AtlasBackgroundImage?>> _previewAtlasCache = {};
const int _previewAtlasCacheLimit = 12;

Future<_AtlasBackgroundImage?> _loadCachedPreviewAtlasBackgroundImage({
  required TravelBookAtlasService atlasService,
  required List<MapPin> pins,
  required Size pixelSize,
  required TravelBookMapViewportMode viewportMode,
  required TravelBookThemePack theme,
}) {
  final key =
      '${viewportMode.name}|${pixelSize.width.round()}x'
      '${pixelSize.height.round()}|${theme.colors.background}|'
      '${theme.colors.surface}|${theme.colors.accent}|'
      '${theme.colors.textPrimary}|'
      '${[for (final pin in pins) '${pin.lat},${pin.lon}'].join(';')}';
  return _previewAtlasCache.putIfAbsent(key, () {
    if (_previewAtlasCache.length >= _previewAtlasCacheLimit) {
      _previewAtlasCache.remove(_previewAtlasCache.keys.first);
    }
    return _loadAtlasBackgroundImage(
      atlasService: atlasService,
      pins: pins,
      pixelSize: pixelSize,
      viewportMode: viewportMode,
      theme: theme,
    );
  });
}

Future<_AtlasBackgroundImage?> _loadAtlasBackgroundImage({
  required TravelBookAtlasService atlasService,
  required List<MapPin> pins,
  required Size pixelSize,
  required TravelBookThemePack theme,
  TravelBookMapViewportMode viewportMode = TravelBookMapViewportMode.fitRoute,
}) async {
  final result = await atlasService.renderAtlasBackground(
    pins: pins,
    pixelSize: pixelSize,
    style: TravelBookAtlasStyle.fromTheme(theme),
    viewportMode: viewportMode,
  );
  if (result == null || result.bytes.isEmpty) return null;
  final image = await _decodeUiImage(result.bytes);
  if (image == null) return null;
  return _AtlasBackgroundImage(image: image, viewport: result.viewport);
}

Future<ui.Image?> _decodeUiImage(Uint8List bytes, {int? targetWidth}) async {
  ui.Codec? codec;
  try {
    codec = await ui.instantiateImageCodec(bytes, targetWidth: targetWidth);
    final frame = await codec.getNextFrame();
    return frame.image;
  } catch (_) {
    return null;
  } finally {
    codec?.dispose();
  }
}

class _FlagBadgeWidget extends StatelessWidget {
  final String? countryId;
  final String? countryName;
  final Color fallbackColor;
  final double width;
  final double height;

  const _FlagBadgeWidget({
    required this.countryId,
    this.countryName,
    required this.fallbackColor,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final assetPath = _countryFlagAssetPath(countryId, countryName);
    final fallback = CustomPaint(
      painter: _FlagBadgeWidgetPainter(
        countryId: countryId,
        countryName: countryName,
        fallbackColor: fallbackColor,
      ),
    );
    return SizedBox(
      width: width,
      height: height,
      child: assetPath == null
          ? fallback
          : ClipRRect(
              borderRadius: BorderRadius.circular(math.min(2.5, height * 0.14)),
              child: Image.asset(
                assetPath,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) => fallback,
              ),
            ),
    );
  }
}

class _FlagBadgeWidgetPainter extends CustomPainter {
  final String? countryId;
  final String? countryName;
  final Color fallbackColor;

  const _FlagBadgeWidgetPainter({
    required this.countryId,
    required this.countryName,
    required this.fallbackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _paintFlagBadge(
      canvas,
      Offset.zero & size,
      countryId,
      countryName: countryName,
      fallbackColor: fallbackColor,
    );
  }

  @override
  bool shouldRepaint(covariant _FlagBadgeWidgetPainter oldDelegate) {
    return oldDelegate.countryId != countryId ||
        oldDelegate.countryName != countryName ||
        oldDelegate.fallbackColor != fallbackColor;
  }
}

String _upperForTravelBookDisplay(String value, {String? localeTag}) {
  return TravelBookTextLocalization.displayUppercase(
    value,
    localeTag: localeTag,
  );
}

String? _storyCountryLabel(
  TravelBookResolvedPageData data, {
  String? localeTag,
}) {
  final value = data.storyCountryName?.trim();
  if (value == null || value.isEmpty) return null;
  return _upperForTravelBookDisplay(
    value,
    localeTag: localeTag ?? data.localeTag,
  );
}

class _StoryWeatherBadgeData {
  final String? iconKey;
  final String temperatureLabel;

  const _StoryWeatherBadgeData({
    required this.iconKey,
    required this.temperatureLabel,
  });
}

_StoryWeatherBadgeData? _storyWeatherBadgeData(
  TravelBookResolvedPageData data,
) {
  final temperature = data.temperatureLabel?.trim();
  if (temperature == null || temperature.isEmpty) return null;
  final iconKey = data.weatherIconKey?.trim().isNotEmpty == true
      ? data.weatherIconKey!.trim()
      : null;
  return _StoryWeatherBadgeData(
    iconKey: iconKey,
    temperatureLabel: temperature,
  );
}

String? _storyRatingValue(TravelBookResolvedPageData data) {
  return travelBookRatingLabel(data.rating);
}

Widget _previewRatingBadge({
  required int rating,
  required bool compact,
  double scale = 1.0,
}) {
  final label = travelBookRatingLabel(rating);
  if (label == null) return const SizedBox.shrink();
  return Container(
    padding: EdgeInsets.symmetric(
      horizontal: (compact ? 7 : 9) * scale,
      vertical: (compact ? 3 : 4) * scale,
    ),
    decoration: BoxDecoration(
      color: _travelBookRatingGold.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(
        color: _travelBookRatingGold.withValues(alpha: 0.65),
        width: 1.0,
      ),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
      style: TextStyle(
        color: _travelBookRatingGold,
        fontSize: (compact ? 10.5 : 12.5) * scale,
        fontWeight: FontWeight.w800,
        letterSpacing: compact ? 0.2 : 0.35,
      ),
    ),
  );
}

pw.Widget _pdfRatingBadge(
  int rating, {
  required bool compact,
  double scale = 1.0,
}) {
  final normalizedRating = rating.clamp(1, 5);
  final starSize = (compact ? 10.5 : 12.5) * scale;
  final starGap = (compact ? 1.1 : 1.35) * scale;
  final starsWidth = (starSize * 5) + (starGap * 4);
  return pw.Container(
    padding: pw.EdgeInsets.symmetric(
      horizontal: (compact ? 7 : 9) * scale,
      vertical: (compact ? 3 : 4) * scale,
    ),
    decoration: pw.BoxDecoration(
      color: _travelBookRatingChipFillPdf,
      // Unlike Flutter, package:pdf does not clamp oversized corner radii to
      // the widget bounds. Keep the radius within half the badge height so the
      // PDF path cannot escape the chip and paint across the page.
      borderRadius: pw.BorderRadius.circular(10),
      border: pw.Border.all(color: _travelBookRatingChipBorderPdf, width: 1.0),
    ),
    child: pw.CustomPaint(
      size: PdfPoint(starsWidth, starSize),
      painter: (canvas, size) {
        for (var index = 0; index < 5; index++) {
          _pdfDrawRatingStar(
            canvas,
            centerX: (starSize / 2) + index * (starSize + starGap),
            centerY: size.y / 2,
            outerRadius: starSize * 0.47,
            filled: index < normalizedRating,
          );
        }
      },
    ),
  );
}

void _pdfDrawRatingStar(
  PdfGraphics canvas, {
  required double centerX,
  required double centerY,
  required double outerRadius,
  required bool filled,
}) {
  final innerRadius = outerRadius * 0.45;
  canvas
    ..setLineJoin(PdfLineJoin.round)
    ..setLineWidth(math.max(0.7, outerRadius * 0.13))
    ..setStrokeColor(_travelBookRatingGoldPdf)
    ..setFillColor(_travelBookRatingGoldPdf);
  for (var point = 0; point < 10; point++) {
    final radius = point.isEven ? outerRadius : innerRadius;
    final angle = (math.pi / 2) + (point * math.pi / 5);
    final x = centerX + radius * math.cos(angle);
    final y = centerY + radius * math.sin(angle);
    if (point == 0) {
      canvas.moveTo(x, y);
    } else {
      canvas.lineTo(x, y);
    }
  }
  if (filled) {
    canvas.fillPath();
  } else {
    canvas.strokePath(close: true);
  }
}

List<String> _storyFooterSegments(TravelBookResolvedPageData data) {
  return [if (data.date?.trim().isNotEmpty == true) data.date!.trim()];
}

pw.Widget _pdfWeatherBadge(
  _StoryWeatherBadgeData data, {
  required PdfColor accent,
  required PdfColor textColor,
  required bool compact,
  double scale = 1.0,
}) {
  final size = (compact ? 12.0 : 13.0) * scale;
  return pw.Row(
    mainAxisSize: pw.MainAxisSize.min,
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      if (data.iconKey != null) ...[
        _pdfWeatherGlyph(data.iconKey!, color: accent, size: size),
        pw.SizedBox(width: (compact ? 3.5 : 4) * scale),
      ],
      pw.Text(
        data.temperatureLabel.toUpperCase(),
        style: pw.TextStyle(
          color: textColor,
          fontSize: (compact ? 9.5 : 10.25) * scale,
          letterSpacing: 0.2,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    ],
  );
}

pw.Widget _pdfWeatherGlyph(
  String iconKey, {
  required PdfColor color,
  required double size,
}) {
  final lineWidth = math.max(1.15, size * 0.105);
  final fadeColor = _pdfAlphaColor(color, 0.66);

  switch (iconKey) {
    case 'clear':
      return pw.CustomPaint(
        size: PdfPoint(size * 1.1, size * 1.1),
        painter: (canvas, glyphSize) {
          final cx = glyphSize.x / 2;
          final cy = glyphSize.y / 2;
          final coreR = glyphSize.x * 0.20;
          final rayIn = glyphSize.x * 0.31;
          final rayOut = glyphSize.x * 0.43;
          _pdfSetStroke(canvas, color, lineWidth);
          canvas
            ..drawEllipse(cx, cy, coreR, coreR)
            ..strokePath();
          for (var i = 0; i < 8; i++) {
            final angle = i * math.pi / 4;
            canvas
              ..moveTo(
                cx + rayIn * math.cos(angle),
                cy + rayIn * math.sin(angle),
              )
              ..lineTo(
                cx + rayOut * math.cos(angle),
                cy + rayOut * math.sin(angle),
              )
              ..strokePath();
          }
        },
      );

    case 'partlyCloudy':
      return pw.CustomPaint(
        size: PdfPoint(size * 1.3, size * 1.1),
        painter: (canvas, glyphSize) {
          final sunCx = glyphSize.x * 0.68;
          final sunCy = glyphSize.y * 0.72;
          final sunR = glyphSize.x * 0.12;
          final rayIn = sunR + glyphSize.x * 0.04;
          final rayLen = glyphSize.x * 0.07;
          _pdfSetStroke(canvas, fadeColor, lineWidth);
          canvas
            ..drawEllipse(sunCx, sunCy, sunR, sunR)
            ..strokePath();
          for (var i = 0; i < 8; i++) {
            final angle = i * math.pi / 4;
            canvas
              ..moveTo(
                sunCx + rayIn * math.cos(angle),
                sunCy + rayIn * math.sin(angle),
              )
              ..lineTo(
                sunCx + (rayIn + rayLen) * math.cos(angle),
                sunCy + (rayIn + rayLen) * math.sin(angle),
              )
              ..strokePath();
          }
          _pdfCanvasCloudOutline(
            canvas,
            x: glyphSize.x * 0.04,
            y: glyphSize.y * 0.12,
            w: glyphSize.x * 0.82,
            h: glyphSize.y * 0.58,
            color: color,
            lineWidth: lineWidth,
          );
        },
      );

    case 'cloudy':
      return pw.CustomPaint(
        size: PdfPoint(size * 1.3, size * 1.1),
        painter: (canvas, glyphSize) {
          _pdfCanvasCloudOutline(
            canvas,
            x: glyphSize.x * 0.08,
            y: glyphSize.y * 0.16,
            w: glyphSize.x * 0.82,
            h: glyphSize.y * 0.60,
            color: color,
            lineWidth: lineWidth,
          );
        },
      );

    case 'fog':
      return pw.CustomPaint(
        size: PdfPoint(size * 1.3, size * 1.1),
        painter: (canvas, glyphSize) {
          final lines = [
            (y: 0.66, x0: 0.12, x1: 0.88, alpha: 0.82),
            (y: 0.48, x0: 0.18, x1: 0.78, alpha: 0.72),
            (y: 0.30, x0: 0.10, x1: 0.84, alpha: 0.60),
          ];
          for (final line in lines) {
            _pdfSetStroke(canvas, _pdfAlphaColor(color, line.alpha), lineWidth);
            canvas
              ..moveTo(glyphSize.x * line.x0, glyphSize.y * line.y)
              ..lineTo(glyphSize.x * line.x1, glyphSize.y * line.y)
              ..strokePath();
          }
        },
      );

    case 'drizzle':
    case 'rain':
      final dropCount = iconKey == 'drizzle' ? 2 : 3;
      return pw.CustomPaint(
        size: PdfPoint(size * 1.3, size * 1.2),
        painter: (canvas, glyphSize) {
          _pdfCanvasCloudOutline(
            canvas,
            x: glyphSize.x * 0.05,
            y: glyphSize.y * 0.42,
            w: glyphSize.x * 0.84,
            h: glyphSize.y * 0.48,
            color: color,
            lineWidth: lineWidth,
          );
          _pdfSetStroke(canvas, _pdfAlphaColor(color, 0.78), lineWidth);
          final drops = dropCount == 2
              ? [(x: 0.34, yt: 0.32, yb: 0.22), (x: 0.58, yt: 0.30, yb: 0.20)]
              : [
                  (x: 0.28, yt: 0.34, yb: 0.18),
                  (x: 0.50, yt: 0.30, yb: 0.10),
                  (x: 0.70, yt: 0.34, yb: 0.18),
                ];
          for (final d in drops) {
            canvas
              ..moveTo(glyphSize.x * d.x, glyphSize.y * d.yt)
              ..lineTo(glyphSize.x * (d.x - 0.04), glyphSize.y * d.yb)
              ..strokePath();
          }
        },
      );

    case 'snow':
      return pw.CustomPaint(
        size: PdfPoint(size * 1.3, size * 1.2),
        painter: (canvas, glyphSize) {
          _pdfCanvasCloudOutline(
            canvas,
            x: glyphSize.x * 0.05,
            y: glyphSize.y * 0.42,
            w: glyphSize.x * 0.84,
            h: glyphSize.y * 0.48,
            color: color,
            lineWidth: lineWidth,
          );
          _pdfSetStroke(canvas, _pdfAlphaColor(color, 0.78), lineWidth);
          final fx = glyphSize.x * 0.50;
          final fy = glyphSize.y * 0.24;
          final arm = glyphSize.x * 0.10;
          for (var i = 0; i < 3; i++) {
            final angle = i * math.pi / 3;
            canvas
              ..moveTo(fx - arm * math.cos(angle), fy - arm * math.sin(angle))
              ..lineTo(fx + arm * math.cos(angle), fy + arm * math.sin(angle))
              ..strokePath();
          }
        },
      );

    case 'storm':
      return pw.CustomPaint(
        size: PdfPoint(size * 1.3, size * 1.2),
        painter: (canvas, glyphSize) {
          _pdfCanvasCloudOutline(
            canvas,
            x: glyphSize.x * 0.05,
            y: glyphSize.y * 0.42,
            w: glyphSize.x * 0.84,
            h: glyphSize.y * 0.48,
            color: color,
            lineWidth: lineWidth,
          );
          _pdfSetStroke(canvas, color, lineWidth * 1.1);
          canvas.setLineJoin(PdfLineJoin.miter);
          canvas
            ..moveTo(glyphSize.x * 0.52, glyphSize.y * 0.40)
            ..lineTo(glyphSize.x * 0.42, glyphSize.y * 0.24)
            ..lineTo(glyphSize.x * 0.52, glyphSize.y * 0.24)
            ..lineTo(glyphSize.x * 0.43, glyphSize.y * 0.06)
            ..lineTo(glyphSize.x * 0.64, glyphSize.y * 0.30)
            ..lineTo(glyphSize.x * 0.54, glyphSize.y * 0.30)
            ..strokePath();
        },
      );

    default:
      return _pdfWeatherGlyph('cloudy', color: color, size: size);
  }
}

PdfColor _pdfAlphaColor(PdfColor color, double alpha) {
  return PdfColor(color.red, color.green, color.blue, alpha);
}

void _pdfSetStroke(PdfGraphics canvas, PdfColor color, double lineWidth) {
  canvas
    ..setStrokeColor(color)
    ..setLineWidth(lineWidth)
    ..setLineCap(PdfLineCap.round)
    ..setLineJoin(PdfLineJoin.round);
}

void _pdfCanvasCloudOutline(
  PdfGraphics canvas, {
  required double x,
  required double y,
  required double w,
  required double h,
  required PdfColor color,
  required double lineWidth,
}) {
  _pdfSetStroke(canvas, color, lineWidth);
  final baseY = y + h * 0.30;
  canvas
    ..moveTo(x + w * 0.12, baseY)
    ..curveTo(
      x + w * 0.03,
      baseY,
      x + w * 0.05,
      y + h * 0.48,
      x + w * 0.22,
      y + h * 0.48,
    )
    ..curveTo(
      x + w * 0.25,
      y + h * 0.66,
      x + w * 0.42,
      y + h * 0.75,
      x + w * 0.54,
      y + h * 0.62,
    )
    ..curveTo(
      x + w * 0.65,
      y + h * 0.76,
      x + w * 0.88,
      y + h * 0.67,
      x + w * 0.82,
      y + h * 0.45,
    )
    ..curveTo(
      x + w * 0.95,
      y + h * 0.44,
      x + w * 0.98,
      baseY,
      x + w * 0.86,
      baseY,
    )
    ..lineTo(x + w * 0.12, baseY)
    ..strokePath();
}

Future<void> _ensureSummaryRasterFontsLoaded() {
  try {
    ServicesBinding.instance;
  } on FlutterError {
    // Pure application-service tests have no binding. Avoid rootBundle and,
    // critically, do not cache a failed load that would poison a later run.
    return Future<void>.value();
  }
  return _summaryRasterFontLoadFuture ??= () async {
    // Off-screen PictureRecorder rendering does not cause Flutter to lazily
    // resolve pubspec font families through a widget tree. Register the
    // canonical narrative family explicitly before story pages are painted;
    // otherwise glyph advances are measured correctly but the PDF raster can
    // contain solid tofu bars instead of letters in headless export.
    final narrativeLoader = FontLoader(
      TravelBookNarrativeTypography.fontFamily,
    );
    narrativeLoader
      ..addFont(rootBundle.load('assets/fonts/inter-regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/inter-medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/inter-semibold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/inter-bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/inter-extrabold.ttf'));
    final regularLoader = FontLoader(_summaryRasterRegularFontFamily);
    regularLoader.addFont(rootBundle.load('assets/fonts/inter-regular.ttf'));
    final boldLoader = FontLoader(_summaryRasterBoldFontFamily);
    boldLoader.addFont(rootBundle.load('assets/fonts/inter-bold.ttf'));
    final displayLoader = FontLoader(_summaryRasterDisplayFontFamily);
    displayLoader.addFont(rootBundle.load('assets/fonts/inter-bold.ttf'));
    await Future.wait([
      narrativeLoader.load(),
      regularLoader.load(),
      boldLoader.load(),
      displayLoader.load(),
    ]);
  }();
}

Future<ui.Image?> _loadSummaryRouteBackdropImage() {
  return _summaryRouteBackdropFuture ??= () async {
    try {
      final data = await rootBundle.load(
        'assets/travel_book/summary_route_backdrop.png',
      );
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }();
}

Future<Uint8List?> _loadClosingEditorialDecorationBytes() {
  return _closingEditorialDecorationBytesFuture ??= () async {
    try {
      final data = await rootBundle.load(_closingDecorationAsset);
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }();
}

Future<Uint8List?> _loadTravelBookBrandLogoBytes() {
  return _travelBookBrandLogoBytesFuture ??= () async {
    try {
      final data = await rootBundle.load(_travelBookBrandLogoAsset);
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }();
}

Future<ui.Image?> _loadTravelBookBrandLogoImage() {
  return _travelBookBrandLogoImageFuture ??= () async {
    final bytes = await _loadTravelBookBrandLogoBytes();
    return bytes == null ? null : _decodeUiImage(bytes);
  }();
}

class _ClosingHeadlineParts {
  final String lead;
  final String accent;

  const _ClosingHeadlineParts({required this.lead, required this.accent});
}

bool _isGeneratedDefaultClosingReflection(
  String value,
  TravelBookEditorialCopySet copy,
) {
  final normalized = _normalizeGeneratedClosingCopy(value);
  return normalized ==
          _normalizeGeneratedClosingCopy(copy.defaultClosingReflectionText) ||
      normalized ==
          _normalizeGeneratedClosingCopy(
            TravelBookEditorialCopy.english.defaultClosingReflectionText,
          ) ||
      normalized ==
          _normalizeGeneratedClosingCopy(
            TravelBookEditorialCopy.defaultClosingReflectionText,
          );
}

String _normalizeGeneratedClosingCopy(String value) {
  return value
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .join('\n')
      .trim();
}

String _boundedClosingCopy(String value, int maxCharacters) {
  final characters = value.characters;
  if (characters.length <= maxCharacters) return value;
  final candidate = characters.take(maxCharacters - 1).toString().trimRight();
  final lastWhitespace = candidate.lastIndexOf(RegExp(r'\s'));
  final safelyTrimmed = lastWhitespace >= candidate.length * 0.72
      ? candidate.substring(0, lastWhitespace).trimRight()
      : candidate;
  return '$safelyTrimmed…';
}

_ClosingHeadlineParts _closingHeadlineParts(
  TravelBookResolvedPageData data,
  TravelBookEditorialCopySet copy,
) {
  final raw = data.textByField['closingTitle']?.displayValue.trim();
  final normalized = _boundedClosingCopy(
    (raw == null || raw.isEmpty)
        ? copy.defaultClosingPageTitle
        : raw.replaceAll(RegExp(r'\s+'), ' ').trim(),
    TravelBookBookSettings.closingPageTitleMaxLength,
  );
  final defaultTitle =
      normalized.toLowerCase() == copy.defaultClosingPageTitle.toLowerCase() ||
      normalized.toLowerCase() ==
          TravelBookEditorialCopy.defaultClosingPageTitle.toLowerCase();
  if (defaultTitle &&
      copy.defaultClosingPageTitle ==
          TravelBookEditorialCopy.defaultClosingPageTitle) {
    return const _ClosingHeadlineParts(
      lead: 'Until the\nNext ',
      accent: 'Journey',
    );
  }
  final words = normalized.split(' ');
  if (words.length == 1) {
    return _ClosingHeadlineParts(lead: '', accent: words.single);
  }
  final accent = words.last;
  final leadWords = words.sublist(0, words.length - 1);
  if (leadWords.length <= 2) {
    return _ClosingHeadlineParts(
      lead: '${leadWords.join(' ')} ',
      accent: accent,
    );
  }
  final breakAt = (leadWords.length / 2).ceil();
  final firstLine = leadWords.take(breakAt).join(' ');
  final secondLine = leadWords.skip(breakAt).join(' ');
  return _ClosingHeadlineParts(
    lead: '$firstLine\n$secondLine ',
    accent: accent,
  );
}
