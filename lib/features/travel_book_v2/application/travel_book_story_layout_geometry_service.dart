/// Pure geometry used by the single-photo story surface.
///
/// The key rule is that the visual photo rectangle itself has the source
/// aspect ratio. We never create a large fixed white panel and then letterbox
/// the image inside it. Any remaining area is intentional editorial whitespace
/// that can be used by the narrative column.
class TravelBookStoryLayoutGeometry {
  final double textWidth;
  final double photoLeft;
  final double photoTop;
  final double photoWidth;
  final double photoHeight;
  final double gap;

  const TravelBookStoryLayoutGeometry({
    required this.textWidth,
    required this.photoLeft,
    required this.photoTop,
    required this.photoWidth,
    required this.photoHeight,
    required this.gap,
  });

  double get photoAspectRatio =>
      photoHeight <= 0 ? 1 : photoWidth / photoHeight;
}

class TravelBookStoryLayoutGeometryService {
  const TravelBookStoryLayoutGeometryService();

  TravelBookStoryLayoutGeometry resolve({
    required double availableWidth,
    required double availableHeight,
    required double photoAspectRatio,
    double? requestedGap,
  }) {
    if (!availableWidth.isFinite || availableWidth <= 0) {
      throw ArgumentError.value(availableWidth, 'availableWidth');
    }
    if (!availableHeight.isFinite || availableHeight <= 0) {
      throw ArgumentError.value(availableHeight, 'availableHeight');
    }
    final ratio = _safeRatio(photoAspectRatio);
    final maxGap = availableWidth * 0.06;
    final minGap = maxGap < 10.0 ? maxGap : 10.0;
    final gap = (requestedGap ?? (availableWidth * 0.024))
        .clamp(minGap, maxGap)
        .toDouble();

    // The photo may use most of the page, but the narrative must retain a
    // stable readable column. Landscape/square media become width-limited;
    // portrait media naturally become height-limited.
    final maxPhotoWidth = availableWidth * 0.68;
    var photoHeight = availableHeight;
    var photoWidth = ratio * photoHeight;
    if (photoWidth > maxPhotoWidth) {
      photoWidth = maxPhotoWidth;
      photoHeight = photoWidth / ratio;
    }
    if (photoHeight > availableHeight) {
      photoHeight = availableHeight;
      photoWidth = ratio * photoHeight;
    }

    final maxTextWidth = availableWidth * 0.42;
    final minTextWidth = availableWidth * 0.24;
    final remainingForText = availableWidth - gap - photoWidth;
    // maxPhotoWidth (68%) + max gap (6%) deliberately leaves at least 26%
    // for prose. This direct clamp is easier to audit and guarantees the text
    // rectangle cannot intrude into the photo rectangle.
    final textWidth = remainingForText
        .clamp(minTextWidth, maxTextWidth)
        .toDouble();

    // Right-align the photo. For very tall portraits this deliberately leaves
    // calm whitespace between narrative and image instead of manufacturing
    // white gutters inside a fake landscape photo surface.
    final photoLeft = availableWidth - photoWidth;
    final photoTop = (availableHeight - photoHeight) / 2;
    return TravelBookStoryLayoutGeometry(
      textWidth: textWidth,
      photoLeft: photoLeft,
      photoTop: photoTop,
      photoWidth: photoWidth,
      photoHeight: photoHeight,
      gap: gap,
    );
  }

  double _safeRatio(double value) {
    if (!value.isFinite || value <= 0) return 1.0;
    // Never clamp a valid archival photo's aspect ratio. The photo rectangle
    // itself is the no-crop contract: changing 1:8 into 0.28 or an 8:1
    // panorama into 4.5 would reintroduce letterboxing when BoxFit.contain
    // paints the real image inside the altered rectangle. Extreme media may
    // create intentional editorial whitespace, but every source pixel remains
    // represented at its true geometry.
    return value;
  }
}
