/// Physical size of the canonical no-crop photo stage inside one memory page.
///
/// The photo solver owns normalized rectangles and [stageAspectRatio]. This
/// service owns the final "contain this whole stage inside the available page
/// region" operation so Flutter preview and PDF cannot drift by reimplementing
/// the same aspect-fit math independently.
class TravelBookPhotoStageSize {
  final double width;
  final double height;

  const TravelBookPhotoStageSize({required this.width, required this.height});

  double get aspectRatio => width / height;
}

class TravelBookPhotoStageGeometryService {
  const TravelBookPhotoStageGeometryService();

  TravelBookPhotoStageSize fit({
    required double availableWidth,
    required double availableHeight,
    required double stageAspectRatio,
  }) {
    _requirePositiveFinite(availableWidth, 'availableWidth');
    _requirePositiveFinite(availableHeight, 'availableHeight');
    _requirePositiveFinite(stageAspectRatio, 'stageAspectRatio');

    var width = availableWidth;
    var height = width / stageAspectRatio;
    if (height > availableHeight) {
      height = availableHeight;
      width = height * stageAspectRatio;
    }

    // Keep this boundary fail-closed. If floating point or a future caller ever
    // produces an invalid result, silently reserving a bogus photo rectangle is
    // worse than aborting composition/render and preserving the previous book.
    _requirePositiveFinite(width, 'resolvedWidth');
    _requirePositiveFinite(height, 'resolvedHeight');
    if (width > availableWidth + 1e-7 || height > availableHeight + 1e-7) {
      throw StateError(
        'Resolved Travel Book photo stage exceeds its available surface.',
      );
    }

    return TravelBookPhotoStageSize(width: width, height: height);
  }

  void _requirePositiveFinite(double value, String name) {
    if (!value.isFinite || value <= 0) {
      throw ArgumentError.value(
        value,
        name,
        'Travel Book photo-stage geometry must be positive and finite.',
      );
    }
  }
}
