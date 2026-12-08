import 'dart:ui';

/// Shared coordinate contract supplied by each map surface.
class MapPreviewCoordinateSpace {
  final Rect mapRectInGlobal;
  final Rect overlayRectInGlobal;

  const MapPreviewCoordinateSpace({
    required this.mapRectInGlobal,
    required this.overlayRectInGlobal,
  });

  Offset mapLocalToOverlayLocal(Offset mapLocal) =>
      mapLocal + mapRectInGlobal.topLeft - overlayRectInGlobal.topLeft;

  Offset overlayLocalToMapLocal(Offset overlayLocal) =>
      overlayLocal + overlayRectInGlobal.topLeft - mapRectInGlobal.topLeft;
}

enum MapOverlayOcclusionKind {
  safeArea,
  topChrome,
  bottomSheet,
  selectedPoiPopup,
  mapControl,
}

class MapOverlayOcclusion {
  final MapOverlayOcclusionKind kind;
  final Rect rect;

  const MapOverlayOcclusion(this.kind, this.rect);

  @override
  bool operator ==(Object other) =>
      other is MapOverlayOcclusion && other.kind == kind && other.rect == rect;

  @override
  int get hashCode => Object.hash(kind, rect);
}

class MapOverlayOcclusionModel {
  final Rect overlayViewport;
  final List<MapOverlayOcclusion> occlusions;

  const MapOverlayOcclusionModel({
    required this.overlayViewport,
    this.occlusions = const <MapOverlayOcclusion>[],
  });

  Iterable<Rect> get occupiedRects => occlusions.map((value) => value.rect);
}

enum SelectedPoiMemoryPreviewOrientation {
  portrait,
  square,
  landscape;

  static SelectedPoiMemoryPreviewOrientation fromAspectRatio(double ratio) {
    if (!ratio.isFinite || ratio <= 0) return square;
    if (ratio < 0.85) return portrait;
    if (ratio > 1.15) return landscape;
    return square;
  }
}

class SelectedPoiMemoryPreviewData {
  const SelectedPoiMemoryPreviewData({
    required this.poiStableId,
    required this.poiName,
    required this.photoCount,
    required this.coverPhotoId,
    required this.memoryId,
    required this.thumbnailPath,
    required this.localPath,
    required this.correctedWidth,
    required this.correctedHeight,
    required this.scopedPhotoIds,
  });

  final String poiStableId;
  final String poiName;
  final int photoCount;
  final String coverPhotoId;
  final String memoryId;
  final String thumbnailPath;
  final String localPath;
  final int correctedWidth;
  final int correctedHeight;
  final List<String> scopedPhotoIds;

  double get aspectRatio => correctedWidth > 0 && correctedHeight > 0
      ? correctedWidth / correctedHeight
      : 1;

  SelectedPoiMemoryPreviewOrientation get orientation =>
      SelectedPoiMemoryPreviewOrientation.fromAspectRatio(aspectRatio);

  Size get cardSize => switch (orientation) {
    SelectedPoiMemoryPreviewOrientation.landscape => const Size(128, 84),
    SelectedPoiMemoryPreviewOrientation.portrait => const Size(88, 118),
    SelectedPoiMemoryPreviewOrientation.square => const Size(96, 96),
  };

  int targetDecodeLongSide(double devicePixelRatio) =>
      (cardSize.longestSide * devicePixelRatio.clamp(1, 3)).round().clamp(
        256,
        512,
      );
}

String selectedPoiMemoryPreviewBadgeText(int count) =>
    count > 99 ? '99+' : count.toString();

enum SelectedPoiMemoryPreviewPlacementSide { above, below }

class SelectedPoiMemoryPreviewPlacement {
  const SelectedPoiMemoryPreviewPlacement({
    required this.cardRect,
    required this.tailCenterX,
    required this.side,
    required this.markerAnchor,
    required this.requiredTopCorrection,
    required this.tailTip,
    required this.anchorDistance,
  });

  final Rect cardRect;
  final double tailCenterX;
  final SelectedPoiMemoryPreviewPlacementSide side;
  final Offset markerAnchor;
  final double requiredTopCorrection;
  final Offset tailTip;
  final double anchorDistance;
}

enum SelectedPoiMemoryPreviewMotion { initial, reappear, dismiss, gestureHide }

class SelectedPoiMemoryPreviewState {
  const SelectedPoiMemoryPreviewState({
    this.data,
    this.placement,
    this.visible = false,
    this.interactive = false,
    this.motion = SelectedPoiMemoryPreviewMotion.initial,
  });

  final SelectedPoiMemoryPreviewData? data;
  final SelectedPoiMemoryPreviewPlacement? placement;
  final bool visible;
  final bool interactive;
  final SelectedPoiMemoryPreviewMotion motion;

  bool get canRender => data != null && placement != null;
}
