import 'dart:math';

import 'package:flutter/widgets.dart';

/// Keeps attribution at the right edge, below the map's 56px header and 8px gap.
/// iOS lays out map ornaments relative to contentInset as well as their margins;
/// camera occlusion insets must not move the attribution control with the camera.
abstract final class MapOrnamentLayout {
  static Point<double> attributionMargins({
    required bool isIOS,
    required EdgeInsets safeArea,
    required EdgeInsets? contentInsets,
  }) {
    const headerClearance = 64.0;
    // Android's native ornament margins are relative to the map frame, whereas
    // iOS already anchors ornaments to its physical safe area.
    if (!isIOS) return Point<double>(12, safeArea.top + headerClearance);
    if (contentInsets == null) return const Point<double>(12, headerClearance);
    // MapLibre iOS 6.28 clamps contentInset - safeArea to zero before laying
    // out its ornaments. Mirror that clamp when cancelling the extra offset.
    return Point<double>(
      12 - max(0.0, contentInsets.right - safeArea.right),
      headerClearance - max(0.0, contentInsets.top - safeArea.top),
    );
  }
}
