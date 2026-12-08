import 'package:flutter/widgets.dart';

/// Results fit is evaluated in the map's local region, after shell layout.
/// Zero means the map retains its draggable bottom results surface.
double nearbyResultsPaneWidth(Size region, {required bool shortWindow}) {
  if (shortWindow) {
    final width = (region.width * .4).clamp(300.0, 360.0);
    return region.width >= 700 && region.width >= width + 24 + 340 ? width : 0;
  }
  final width = (region.width * .34).clamp(320.0, 420.0);
  final minimumMap = region.width > region.height ? 380 : 480;
  return region.width >= width + 24 + minimumMap ? width : 0;
}
