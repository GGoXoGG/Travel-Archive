import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/media/photo_viewer_zoom_policy.dart';

void main() {
  test('zoom out snaps to a portrait image fit scale instead of raw 0.8', () {
    const fit = 0.375;

    expect(
      PhotoViewerZoomPolicy.shouldSnapToFit(
        currentScale: 0.42,
        fitScale: fit,
        multiplier: PhotoViewerZoomPolicy.zoomOutStep,
      ),
      isTrue,
    );
    expect(
      PhotoViewerZoomPolicy.nextScale(
        currentScale: 0.42,
        fitScale: fit,
        multiplier: PhotoViewerZoomPolicy.zoomOutStep,
      ),
      fit,
    );
  });

  test('zoom controls are bounded relative to fit, not absolute scale', () {
    const fit = 0.375;

    expect(
      PhotoViewerZoomPolicy.nextScale(
        currentScale: fit,
        fitScale: fit,
        multiplier: PhotoViewerZoomPolicy.zoomInStep,
      ),
      closeTo(0.46875, 0.0001),
    );
    expect(
      PhotoViewerZoomPolicy.nextScale(
        currentScale: 99,
        fitScale: fit,
        multiplier: PhotoViewerZoomPolicy.zoomInStep,
      ),
      fit * PhotoViewerZoomPolicy.maximumFitMultiplier,
    );
    expect(
      PhotoViewerZoomPolicy.relativePercent(scale: fit, fitScale: fit),
      100,
    );
  });
}
