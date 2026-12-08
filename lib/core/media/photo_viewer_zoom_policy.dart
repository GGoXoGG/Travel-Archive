/// Scale math for photo viewers.
///
/// [PhotoView] resolves `contained` differently for each image and viewport.
/// All button-driven zoom therefore stays relative to that resolved fit scale;
/// it must never use a raw, cross-image scale such as `0.8`.
class PhotoViewerZoomPolicy {
  static const zoomInStep = 1.25;
  static const zoomOutStep = 0.8;
  static const maximumFitMultiplier = 4.0;
  static const _fitSnapTolerance = 1.02;

  static double nextScale({
    required double currentScale,
    required double fitScale,
    required double multiplier,
  }) {
    final requested = currentScale * multiplier;
    return requested
        .clamp(fitScale, fitScale * maximumFitMultiplier)
        .toDouble();
  }

  static bool shouldSnapToFit({
    required double currentScale,
    required double fitScale,
    required double multiplier,
  }) {
    if (multiplier >= 1) return false;
    return currentScale * multiplier <= fitScale * _fitSnapTolerance;
  }

  static int relativePercent({
    required double scale,
    required double fitScale,
  }) {
    if (fitScale <= 0) return 100;
    return ((scale / fitScale) * 100).round().clamp(
      100,
      (maximumFitMultiplier * 100).round(),
    );
  }
}
