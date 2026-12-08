import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'travel_book_color_utils.dart';

class TravelBookCoverPosterLayout {
  /// Full-page decorative copy of the source photo. It may use cover fitting;
  /// [imageRect] is the authoritative, never-cropped copy.
  final Rect backdropRect;
  final Rect imageRect;
  final Rect brandRect;
  final Rect overlayRect;
  final Rect metadataRect;
  final double titleFontSize;
  final double badgeFontSize;
  final double badgeHorizontalPadding;
  final double badgeVerticalPadding;
  final double badgeBottomSpacing;

  const TravelBookCoverPosterLayout({
    required this.backdropRect,
    required this.imageRect,
    required this.brandRect,
    required this.overlayRect,
    required this.metadataRect,
    required this.titleFontSize,
    required this.badgeFontSize,
    required this.badgeHorizontalPadding,
    required this.badgeVerticalPadding,
    required this.badgeBottomSpacing,
  });
}

class TravelBookCoverAppearanceDecision {
  final String textHex;
  final String matteHex;
  final String scrimHex;
  final double scrimOpacity;
  final double localContrast;

  const TravelBookCoverAppearanceDecision({
    required this.textHex,
    required this.matteHex,
    required this.scrimHex,
    required this.scrimOpacity,
    required this.localContrast,
  });

  bool get needsScrim => scrimOpacity > 0;
}

class TravelBookCoverLayoutService {
  const TravelBookCoverLayoutService();

  TravelBookCoverPosterLayout resolvePosterLayout({
    required double canvasWidth,
    required double canvasHeight,
    required int titleLength,
    double? photoAspectRatio,
    bool compact = false,
  }) {
    final imageRect = _resolveImageRect(
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
      photoAspectRatio: photoAspectRatio,
    );
    final overlayRect = _resolveOverlayRect(
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
    );
    final titleFontSize = _resolveTitleFontSize(
      imageWidth: canvasWidth,
      titleLength: titleLength,
      compact: compact,
    );

    return TravelBookCoverPosterLayout(
      backdropRect: Rect.fromLTWH(0, 0, canvasWidth, canvasHeight),
      imageRect: imageRect,
      brandRect: Rect.fromLTWH(
        canvasWidth * 0.055,
        canvasHeight * 0.055,
        canvasWidth * 0.30,
        canvasHeight * 0.045,
      ),
      overlayRect: overlayRect,
      metadataRect: Rect.fromLTWH(
        canvasWidth * 0.775,
        canvasHeight * 0.825,
        canvasWidth * 0.185,
        canvasHeight * 0.125,
      ),
      titleFontSize: titleFontSize,
      badgeFontSize: (titleFontSize * (compact ? 0.34 : 0.32)).clamp(
        compact ? 8.0 : 11.0,
        compact ? 11.0 : 16.0,
      ),
      badgeHorizontalPadding: compact ? 8 : 12,
      badgeVerticalPadding: compact ? 4 : 6,
      badgeBottomSpacing: compact ? 8 : 12,
    );
  }

  String resolvePosterTextHex({
    String? photoDominantColorHex,
    required String backgroundColorHex,
  }) {
    final sampleHex =
        normalizeTravelBookHex(photoDominantColorHex ?? '') ??
        normalizeTravelBookHex(backgroundColorHex) ??
        '#FFFFFF';
    return travelBookPreferredTextHex(sampleHex);
  }

  String resolvePosterBadgeBackgroundHex({required String textHex}) {
    return textHex == '#FFFFFF' ? '#111111' : '#FFFFFF';
  }

  Future<TravelBookCoverAppearanceDecision> resolveAppearance({
    required Image? image,
    required TravelBookCoverPosterLayout layout,
    required String backgroundColorHex,
  }) async {
    if (image == null) {
      final normalizedBackground =
          normalizeTravelBookHex(backgroundColorHex) ?? '#FFFFFF';
      final text = travelBookPreferredTextHex(normalizedBackground);
      return TravelBookCoverAppearanceDecision(
        textHex: text,
        matteHex: normalizedBackground,
        scrimHex: text == '#FFFFFF' ? '#000000' : '#FFFFFF',
        scrimOpacity: 0,
        localContrast: _contrastRatio(
          _rgbFromHex(text),
          _rgbFromHex(normalizedBackground),
        ),
      );
    }
    final byteData = await image.toByteData(format: ImageByteFormat.rawRgba);
    if (byteData == null) {
      return resolveAppearance(
        image: null,
        layout: layout,
        backgroundColorHex: backgroundColorHex,
      );
    }
    return resolveAppearanceFromRgba(
      rgba: byteData.buffer.asUint8List(),
      imageWidth: image.width,
      imageHeight: image.height,
      layout: layout,
      backgroundColorHex: backgroundColorHex,
    );
  }

  TravelBookCoverAppearanceDecision resolveAppearanceFromRgba({
    required Uint8List rgba,
    required int imageWidth,
    required int imageHeight,
    required TravelBookCoverPosterLayout layout,
    required String backgroundColorHex,
  }) {
    if (imageWidth <= 0 ||
        imageHeight <= 0 ||
        rgba.length < imageWidth * imageHeight * 4) {
      final background =
          normalizeTravelBookHex(backgroundColorHex) ?? '#FFFFFF';
      final text = travelBookPreferredTextHex(background);
      return TravelBookCoverAppearanceDecision(
        textHex: text,
        matteHex: background,
        scrimHex: text == '#FFFFFF' ? '#000000' : '#FFFFFF',
        scrimOpacity: 0,
        localContrast: _contrastRatio(
          _rgbFromHex(text),
          _rgbFromHex(background),
        ),
      );
    }

    final imageRect = layout.imageRect;
    final sampleRect = layout.overlayRect.inflate(layout.titleFontSize * 0.16);
    final left = ((sampleRect.left - imageRect.left) / imageRect.width).clamp(
      0.0,
      1.0,
    );
    final top = ((sampleRect.top - imageRect.top) / imageRect.height).clamp(
      0.0,
      1.0,
    );
    final right = ((sampleRect.right - imageRect.left) / imageRect.width).clamp(
      0.0,
      1.0,
    );
    final bottom = ((sampleRect.bottom - imageRect.top) / imageRect.height)
        .clamp(0.0, 1.0);
    final pixels = _samplePixels(
      rgba,
      imageWidth,
      imageHeight,
      Rect.fromLTRB(left, top, right, bottom),
    );
    final edgePixels = _sampleEdgePixels(rgba, imageWidth, imageHeight);
    final background = _rgbFromHex(
      normalizeTravelBookHex(backgroundColorHex) ?? '#FFFFFF',
    );
    final matteSource = edgePixels.isEmpty ? background : _average(edgePixels);
    final matte = _blend(_desaturate(matteSource, 0.62), background, 0.34);

    if (pixels.isEmpty) {
      final matteHex = _hexFromRgb(matte);
      return TravelBookCoverAppearanceDecision(
        textHex: travelBookPreferredTextHex(matteHex),
        matteHex: matteHex,
        scrimHex: '#000000',
        scrimOpacity: 0,
        localContrast: 4.5,
      );
    }

    const light = _Rgb(255, 255, 255);
    const dark = _Rgb(17, 17, 17);
    final lightScore = _percentileContrast(light, pixels, 0.18);
    final darkScore = _percentileContrast(dark, pixels, 0.18);
    final useLight = lightScore >= darkScore;
    final foreground = useLight ? light : dark;
    final scrim = useLight ? const _Rgb(0, 0, 0) : const _Rgb(255, 255, 255);
    final initialScore = useLight ? lightScore : darkScore;
    var opacity = 0.0;
    var resolvedScore = initialScore;
    while (resolvedScore < 4.5 && opacity < 0.46) {
      opacity += 0.02;
      final treated = [
        for (final pixel in pixels) _blend(scrim, pixel, opacity),
      ];
      resolvedScore = _percentileContrast(foreground, treated, 0.18);
    }

    return TravelBookCoverAppearanceDecision(
      textHex: _hexFromRgb(foreground),
      matteHex: _hexFromRgb(matte),
      scrimHex: _hexFromRgb(scrim),
      scrimOpacity: initialScore >= 4.5 ? 0 : opacity.clamp(0.10, 0.46),
      localContrast: resolvedScore,
    );
  }

  Rect _resolveImageRect({
    required double canvasWidth,
    required double canvasHeight,
    required double? photoAspectRatio,
  }) {
    if (photoAspectRatio == null || photoAspectRatio <= 0) {
      return Rect.zero;
    }

    // The sharp copy is always contained inside a generous central stage.
    // Both axes remain symmetric so portrait, square, landscape and panorama
    // sources feel intentionally centred without ever trimming a photo.
    final maxWidth = canvasWidth * 0.74;
    final maxHeight = canvasHeight * 0.82;
    var imageWidth = math.min(maxWidth, maxHeight * photoAspectRatio);
    var imageHeight = imageWidth / photoAspectRatio;
    var left = (canvasWidth - imageWidth) / 2;
    var top = (canvasHeight - imageHeight) / 2;
    var rect = Rect.fromLTWH(left, top, imageWidth, imageHeight);

    // Typography owns a real exclusion zone, not merely a higher paint layer.
    // Tall/square photos can retain their size by moving beside it. Wider
    // photos use the large stage below it and only shrink when the lower page
    // margin would otherwise be breached.
    final titleExclusion = Rect.fromLTRB(
      canvasWidth * 0.035,
      canvasHeight * 0.025,
      canvasWidth * 0.385,
      canvasHeight * 0.29,
    );
    if (rect.overlaps(titleExclusion)) {
      final rightShift = titleExclusion.right;
      if (rightShift + imageWidth <= canvasWidth * 0.95) {
        left = rightShift;
      } else {
        final availableHeight = canvasHeight * 0.94 - titleExclusion.bottom;
        imageHeight = math.min(imageHeight, availableHeight);
        imageWidth = imageHeight * photoAspectRatio;
        if (imageWidth > maxWidth) {
          imageWidth = maxWidth;
          imageHeight = imageWidth / photoAspectRatio;
        }
        left = (canvasWidth - imageWidth) / 2;
        top = titleExclusion.bottom;
      }
      rect = Rect.fromLTWH(left, top, imageWidth, imageHeight);
    }
    return rect;
  }

  Rect _resolveOverlayRect({
    required double canvasWidth,
    required double canvasHeight,
  }) {
    return Rect.fromLTWH(
      canvasWidth * 0.055,
      canvasHeight * 0.045,
      canvasWidth * 0.31,
      canvasHeight * 0.215,
    );
  }

  double _resolveTitleFontSize({
    required double imageWidth,
    required int titleLength,
    required bool compact,
  }) {
    var scale = compact ? 0.090 : 0.057;
    if (titleLength > 48) {
      scale *= 0.72;
    } else if (titleLength > 34) {
      scale *= 0.82;
    } else if (titleLength > 22) {
      scale *= 0.92;
    }
    return (imageWidth * scale).clamp(
      compact ? 15.0 : 30.0,
      compact ? 27.0 : 52.0,
    );
  }
}

class _Rgb {
  final int r;
  final int g;
  final int b;

  const _Rgb(this.r, this.g, this.b);
}

List<_Rgb> _samplePixels(
  Uint8List rgba,
  int width,
  int height,
  Rect normalized,
) {
  final x0 = (normalized.left * width).floor().clamp(0, width - 1);
  final x1 = (normalized.right * width).ceil().clamp(x0 + 1, width);
  final y0 = (normalized.top * height).floor().clamp(0, height - 1);
  final y1 = (normalized.bottom * height).ceil().clamp(y0 + 1, height);
  final step = math.max(1, math.sqrt(((x1 - x0) * (y1 - y0)) / 4096).floor());
  final result = <_Rgb>[];
  for (var y = y0; y < y1; y += step) {
    for (var x = x0; x < x1; x += step) {
      final offset = (y * width + x) * 4;
      if (rgba[offset + 3] < 24) continue;
      result.add(_Rgb(rgba[offset], rgba[offset + 1], rgba[offset + 2]));
    }
  }
  return result;
}

List<_Rgb> _sampleEdgePixels(Uint8List rgba, int width, int height) {
  final insetX = math.max(1, (width * 0.04).round());
  final insetY = math.max(1, (height * 0.04).round());
  final result = <_Rgb>[];
  void add(int x, int y) {
    final offset = (y * width + x) * 4;
    if (rgba[offset + 3] >= 24) {
      result.add(_Rgb(rgba[offset], rgba[offset + 1], rgba[offset + 2]));
    }
  }

  final stepX = math.max(1, width ~/ 96);
  final stepY = math.max(1, height ~/ 96);
  for (var x = 0; x < width; x += stepX) {
    add(x, insetY.clamp(0, height - 1));
    add(x, (height - 1 - insetY).clamp(0, height - 1));
  }
  for (var y = 0; y < height; y += stepY) {
    add(insetX.clamp(0, width - 1), y);
    add((width - 1 - insetX).clamp(0, width - 1), y);
  }
  return result;
}

_Rgb _average(List<_Rgb> values) {
  var r = 0;
  var g = 0;
  var b = 0;
  for (final value in values) {
    r += value.r;
    g += value.g;
    b += value.b;
  }
  return _Rgb(r ~/ values.length, g ~/ values.length, b ~/ values.length);
}

_Rgb _desaturate(_Rgb value, double amount) {
  final gray = (value.r * 0.2126 + value.g * 0.7152 + value.b * 0.0722).round();
  return _Rgb(
    (value.r * (1 - amount) + gray * amount).round(),
    (value.g * (1 - amount) + gray * amount).round(),
    (value.b * (1 - amount) + gray * amount).round(),
  );
}

_Rgb _blend(_Rgb foreground, _Rgb background, double foregroundOpacity) {
  final opacity = foregroundOpacity.clamp(0.0, 1.0);
  return _Rgb(
    (foreground.r * opacity + background.r * (1 - opacity)).round(),
    (foreground.g * opacity + background.g * (1 - opacity)).round(),
    (foreground.b * opacity + background.b * (1 - opacity)).round(),
  );
}

double _percentileContrast(
  _Rgb foreground,
  List<_Rgb> backgrounds,
  double percentile,
) {
  final values = [
    for (final background in backgrounds)
      _contrastRatio(foreground, background),
  ]..sort();
  final index = ((values.length - 1) * percentile).round();
  return values[index];
}

double _contrastRatio(_Rgb a, _Rgb b) {
  final first = _relativeLuminance(a);
  final second = _relativeLuminance(b);
  final light = math.max(first, second);
  final dark = math.min(first, second);
  return (light + 0.05) / (dark + 0.05);
}

double _relativeLuminance(_Rgb value) {
  double channel(int raw) {
    final normalized = raw / 255;
    return normalized <= 0.03928
        ? normalized / 12.92
        : math.pow((normalized + 0.055) / 1.055, 2.4).toDouble();
  }

  return channel(value.r) * 0.2126 +
      channel(value.g) * 0.7152 +
      channel(value.b) * 0.0722;
}

_Rgb _rgbFromHex(String hex) {
  final normalized = normalizeTravelBookHex(hex) ?? '#FFFFFF';
  final value = int.parse(normalized.substring(1), radix: 16);
  return _Rgb((value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF);
}

String _hexFromRgb(_Rgb value) =>
    '#${value.r.toRadixString(16).padLeft(2, '0')}'
            '${value.g.toRadixString(16).padLeft(2, '0')}'
            '${value.b.toRadixString(16).padLeft(2, '0')}'
        .toUpperCase();
