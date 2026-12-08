import 'package:flutter/material.dart';

import 'globe3d_screen.dart';

/// Explore screen — immersive 3D Globe.
///
/// Always mounts [Globe3DScreen]. The globe screen itself is the sole
/// authority for when to mount/unmount the WebView engine.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) => const Globe3DScreen();
}
