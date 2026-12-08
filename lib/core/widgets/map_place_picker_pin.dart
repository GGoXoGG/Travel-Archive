import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';

/// Shared stationary pin shown while the user moves a map to pick a place.
///
/// Keeping this visual in one widget prevents Nearby and City from drifting
/// apart while preserving each surface's own map and confirmation flow.
class MapPlacePickerPin extends StatelessWidget {
  const MapPlacePickerPin({super.key, required this.semanticsLabel});

  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final accent = AppColorTokens.of(context).accentWarm;
    final foreground = AppContentContrastColors.mapPlacementForeground(
      Theme.of(context).brightness,
    );
    return Semantics(
      label: semanticsLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
              boxShadow: AppShadows.floatingAction,
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(Icons.add_location_alt_rounded, color: foreground),
            ),
          ),
          Container(width: 2, height: 18, color: accent),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }
}
