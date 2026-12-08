import 'dart:io';

import 'package:flutter/widgets.dart';

/// Central, measured-safe image policy for photo surfaces. Grid/list code uses
/// thumbnails; the full-screen viewer preserves the original image dimensions
/// and aspect ratio without decode resizing.
class PhotoImagePolicy {
  static const int thumbnailMinPixels = 240;
  static const int thumbnailMaxPixels = 640;

  /// Retained for source compatibility with older diagnostics.
  static const int guardedOriginalBytes = 24 * 1024 * 1024;

  static int thumbnailPixelsFor({
    required double logicalTileWidth,
    required double devicePixelRatio,
  }) {
    final pixels = (logicalTileWidth * devicePixelRatio).round();
    return pixels.clamp(thumbnailMinPixels, thumbnailMaxPixels);
  }

  /// Retained for source compatibility. Viewer decode resizing is disabled.
  static bool needsGuardedPreview(String path) => false;

  static ImageProvider<Object> viewerProvider({
    required String path,
    required bool requestOriginal,
  }) {
    return FileImage(File(path));
  }

  static Future<void> evictPaths(Iterable<String?> paths) async {
    for (final raw in paths) {
      final path = raw?.trim();
      if (path == null || path.isEmpty) continue;
      await FileImage(File(path)).evict();
    }
  }
}

/// Keeps Flutter's decoded image cache bounded and releases both pending and
/// live images on OS memory pressure. Originals remain on disk and can be
/// decoded again without any destructive processing.
class PhotoImageCacheLifecycleObserver with WidgetsBindingObserver {
  PhotoImageCacheLifecycleObserver({
    this.maximumEntries = 200,
    this.maximumBytes = 100 * 1024 * 1024,
  });

  final int maximumEntries;
  final int maximumBytes;

  void install() {
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSize = maximumEntries;
    cache.maximumSizeBytes = maximumBytes;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didHaveMemoryPressure() {
    final cache = PaintingBinding.instance.imageCache;
    cache.clearLiveImages();
    cache.clear();
  }

  void dispose() => WidgetsBinding.instance.removeObserver(this);
}
