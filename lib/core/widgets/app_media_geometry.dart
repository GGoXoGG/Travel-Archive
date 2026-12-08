import 'dart:math' as math;
import 'package:flutter/painting.dart';

enum AppMediaIntent {
  archivalDetail,
  remoteReferenceDetail,
  editorialHero,
  collectionPreview,
  navigationThumbnail,
  authoredArtwork,
  safeBleedBackground;

  BoxFit fitFor({required Size source, required Size frame}) => switch (this) {
    navigationThumbnail || safeBleedBackground => BoxFit.cover,
    editorialHero when coverCropFraction(source: source, frame: frame) <= .10 =>
      BoxFit.cover,
    _ => BoxFit.contain,
  };
}

double validMediaAspectRatio(double? ratio) =>
    ratio != null && ratio.isFinite && ratio > 0 ? ratio : 16 / 9;

/// Largest exact-ratio rectangle. Invalid metadata uses an explicit fallback;
/// valid extreme ratios are never changed to make the layout fuller.
Size fitAspectInside({
  required double aspectRatio,
  required double maxWidth,
  required double maxHeight,
}) {
  final ratio = validMediaAspectRatio(aspectRatio);
  if (maxWidth.isNaN || maxHeight.isNaN || maxWidth <= 0 || maxHeight <= 0) {
    return Size.zero;
  }
  if (!maxWidth.isFinite && !maxHeight.isFinite) return Size.zero;
  final width = math.min(maxWidth, maxHeight * ratio);
  return Size(width, width / ratio);
}

double coverCropFraction({required Size source, required Size frame}) {
  if (source.isEmpty || frame.isEmpty || !source.isFinite || !frame.isFinite) {
    return 1.0;
  }
  final sourceRatio = source.width / source.height;
  final frameRatio = frame.width / frame.height;
  return (1 - math.min(sourceRatio / frameRatio, frameRatio / sourceRatio))
      .clamp(0.0, 1.0)
      .toDouble();
}
