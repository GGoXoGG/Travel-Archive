import 'dart:math' as math;
import 'dart:ui';

import 'selected_poi_memory_preview_models.dart';

abstract final class SelectedPoiMemoryPreviewPositioner {
  static const double safeMargin = 12;
  static const double tailWidth = 12;
  static const double tailHeight = 7;
  static const double markerGap = 6;
  static const double markerVisualRadius = 16;
  static const double tailCornerInset = 18;
  static const double maximumPanDp = 72;
  static const double maximumPanViewportFraction = 0.12;
  static const double maximumAnchorDistance = 34;

  static SelectedPoiMemoryPreviewPlacement? position({
    required Offset markerAnchor,
    required Size cardSize,
    Rect? usableViewport,
    MapOverlayOcclusionModel? occlusionModel,
    bool allowTopCorrection = true,
  }) {
    final viewport = occlusionModel?.overlayViewport ?? usableViewport;
    if (viewport == null ||
        !markerAnchor.dx.isFinite ||
        !markerAnchor.dy.isFinite ||
        viewport.width <= 0 ||
        viewport.height <= 0) {
      return null;
    }
    final safe = Rect.fromLTRB(
      viewport.left + safeMargin,
      viewport.top + safeMargin,
      viewport.right - safeMargin,
      viewport.bottom - safeMargin,
    );
    if (safe.width < cardSize.width || safe.height < cardSize.height) {
      return null;
    }
    final occupied =
        occlusionModel?.occupiedRects.toList(growable: false) ?? const <Rect>[];
    final above = _candidate(
      side: SelectedPoiMemoryPreviewPlacementSide.above,
      markerAnchor: markerAnchor,
      cardSize: cardSize,
      safe: safe,
      occupied: occupied,
      allowTopCorrection: allowTopCorrection,
    );
    if (above != null &&
        (above.requiredTopCorrection == 0 || allowTopCorrection)) {
      return above;
    }
    final below = _candidate(
      side: SelectedPoiMemoryPreviewPlacementSide.below,
      markerAnchor: markerAnchor,
      cardSize: cardSize,
      safe: safe,
      occupied: occupied,
      allowTopCorrection: false,
    );
    if (below != null) return below;
    return above;
  }

  static SelectedPoiMemoryPreviewPlacement? _candidate({
    required SelectedPoiMemoryPreviewPlacementSide side,
    required Offset markerAnchor,
    required Size cardSize,
    required Rect safe,
    required List<Rect> occupied,
    required bool allowTopCorrection,
  }) {
    final desiredLeft = markerAnchor.dx - cardSize.width / 2;
    final initialLeft = desiredLeft
        .clamp(safe.left, safe.right - cardSize.width)
        .toDouble();
    final rawTop = side == SelectedPoiMemoryPreviewPlacementSide.above
        ? markerAnchor.dy -
              markerVisualRadius -
              markerGap -
              tailHeight -
              cardSize.height
        : markerAnchor.dy + markerVisualRadius + markerGap + tailHeight;
    final topOverflow = side == SelectedPoiMemoryPreviewPlacementSide.above
        ? math.max(0, safe.top - rawTop).toDouble()
        : 0.0;
    if (side == SelectedPoiMemoryPreviewPlacementSide.above &&
        topOverflow > 0 &&
        (!allowTopCorrection ||
            !allowsSemanticTopCorrection(
              correction: topOverflow,
              usableViewportHeight: safe.height,
            ))) {
      return null;
    }
    if (side == SelectedPoiMemoryPreviewPlacementSide.below &&
        rawTop + cardSize.height > safe.bottom) {
      return null;
    }
    final top = rawTop + topOverflow;
    final candidateLefts = <double>[
      initialLeft,
      for (final obstacle in occupied) ...<double>[
        obstacle.left - safeMargin - cardSize.width,
        obstacle.right + safeMargin,
      ],
    ];
    candidateLefts.sort(
      (a, b) => (a - desiredLeft).abs().compareTo((b - desiredLeft).abs()),
    );
    for (final rawLeft in candidateLefts) {
      final left = rawLeft
          .clamp(safe.left, safe.right - cardSize.width)
          .toDouble();
      final cardRect = Rect.fromLTWH(
        left,
        top,
        cardSize.width,
        cardSize.height,
      );
      final compositeRect = side == SelectedPoiMemoryPreviewPlacementSide.above
          ? Rect.fromLTRB(
              cardRect.left,
              cardRect.top,
              cardRect.right,
              cardRect.bottom + tailHeight,
            )
          : Rect.fromLTRB(
              cardRect.left,
              cardRect.top - tailHeight,
              cardRect.right,
              cardRect.bottom,
            );
      if (occupied.any((rect) => rect.overlaps(compositeRect))) continue;
      final tailCenterX = (markerAnchor.dx - left)
          .clamp(tailCornerInset, cardSize.width - tailCornerInset)
          .toDouble();
      final tailTip = Offset(
        left + tailCenterX,
        side == SelectedPoiMemoryPreviewPlacementSide.above
            ? cardRect.bottom + tailHeight
            : cardRect.top - tailHeight,
      );
      final anchorDistance = (tailTip - markerAnchor).distance;
      if (anchorDistance > maximumAnchorDistance) continue;
      return SelectedPoiMemoryPreviewPlacement(
        cardRect: cardRect,
        tailCenterX: tailCenterX,
        side: side,
        markerAnchor: markerAnchor,
        requiredTopCorrection: topOverflow,
        tailTip: tailTip,
        anchorDistance: anchorDistance,
      );
    }
    return null;
  }

  static bool allowsSemanticTopCorrection({
    required double correction,
    required double usableViewportHeight,
  }) {
    if (!correction.isFinite || correction <= 0) return false;
    return correction <=
        math.min(
          maximumPanDp,
          usableViewportHeight * maximumPanViewportFraction,
        );
  }
}
