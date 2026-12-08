import 'dart:math' as math;

import '../camera/map_camera_intent.dart';
import '../scene/map_scene_restoration.dart';

/// Resolves the part of a map viewport occupied by application chrome.
///
/// It is Flutter-independent: a map scene gives it measured safe-area,
/// keyboard, shell and sheet values, and camera planners consume the resulting
/// [MapViewportInsets]. This avoids per-screen padding guesses.
class MapViewportLayout {
  const MapViewportLayout._();

  static MapViewportInsets resolve({
    required double topSafeArea,
    required double bottomSafeArea,
    required double sheetHeight,
    double keyboardInset = 0,
    double headerHeight = 0,
    double horizontal = 16,
    double trailingBottomGap = 16,
  }) {
    double finitePositive(double value) =>
        value.isFinite && value > 0 ? value : 0;

    final protectedBottom = math.max(
      finitePositive(sheetHeight),
      finitePositive(bottomSafeArea) + finitePositive(keyboardInset),
    );
    return MapViewportInsets(
      left: finitePositive(horizontal),
      top: finitePositive(topSafeArea) + finitePositive(headerHeight),
      right: finitePositive(horizontal),
      bottom: protectedBottom + finitePositive(trailingBottomGap),
    );
  }
}

class MapSheetLayoutContract {
  final double collapsedFactor;
  final double selectedFactor;
  final double halfFactor;
  final double expandedFactor;
  final double minimumVisibleMapHeight;

  const MapSheetLayoutContract({
    this.collapsedFactor = 0.16,
    this.selectedFactor = 0.25,
    this.halfFactor = 0.48,
    this.expandedFactor = 0.82,
    this.minimumVisibleMapHeight = 152,
  }) : assert(collapsedFactor > 0 && collapsedFactor < 1),
       assert(selectedFactor >= collapsedFactor && selectedFactor < 1),
       assert(halfFactor >= selectedFactor && halfFactor < 1),
       assert(expandedFactor >= halfFactor && expandedFactor < 1);

  double factorFor(MapSheetDetent detent) => switch (detent) {
    MapSheetDetent.collapsed => collapsedFactor,
    MapSheetDetent.selected => selectedFactor,
    MapSheetDetent.half => halfFactor,
    MapSheetDetent.expanded => expandedFactor,
  };

  double heightFor({
    required MapSheetDetent detent,
    required double viewportHeight,
    required double bottomSafeArea,
  }) {
    if (!viewportHeight.isFinite || viewportHeight <= 0) return 0;
    final maximum = (viewportHeight - minimumVisibleMapHeight)
        .clamp(0, viewportHeight)
        .toDouble();
    final target = viewportHeight * factorFor(detent) + bottomSafeArea;
    return target.clamp(0, maximum).toDouble();
  }

  MapViewportInsets insetsFor({
    required MapSheetDetent detent,
    required double viewportHeight,
    required double topSafeArea,
    required double bottomSafeArea,
    double horizontal = 16,
    double headerHeight = 88,
    double keyboardInset = 0,
  }) {
    return MapViewportLayout.resolve(
      topSafeArea: topSafeArea,
      bottomSafeArea: bottomSafeArea,
      sheetHeight: heightFor(
        detent: detent,
        viewportHeight: viewportHeight,
        bottomSafeArea: bottomSafeArea,
      ),
      keyboardInset: keyboardInset,
      horizontal: horizontal,
      headerHeight: headerHeight,
    );
  }

  MapSheetDetent nearestDetent(double factor) {
    final candidates = <MapSheetDetent, double>{
      MapSheetDetent.collapsed: collapsedFactor,
      MapSheetDetent.selected: selectedFactor,
      MapSheetDetent.half: halfFactor,
      MapSheetDetent.expanded: expandedFactor,
    };
    return candidates.entries.reduce((best, candidate) {
      return (factor - candidate.value).abs() < (factor - best.value).abs()
          ? candidate
          : best;
    }).key;
  }
}
