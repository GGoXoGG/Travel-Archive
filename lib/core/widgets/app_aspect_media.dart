import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../performance/performance_file_image.dart';
import 'adaptive_local_photo.dart';
import 'app_media_geometry.dart';

class AppAspectMedia extends StatelessWidget {
  const AppAspectMedia({
    super.key,
    required this.aspectRatio,
    required this.child,
    this.maxWidth = 900,
    this.maxHeight = 500,
  });
  final double aspectRatio, maxWidth, maxHeight;
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = fitAspectInside(
        aspectRatio: aspectRatio,
        maxWidth: math.min(maxWidth, constraints.maxWidth),
        maxHeight: math.min(maxHeight, constraints.maxHeight),
      );
      return Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: SizedBox(width: size.width, height: size.height, child: child),
      );
    },
  );
}

class AppLocalAspectMedia extends StatelessWidget {
  const AppLocalAspectMedia({
    super.key,
    required this.imagePath,
    this.measurementPath,
    this.knownAspectRatio,
    this.maxWidth = 900,
    this.maxHeight = 500,
    this.errorBuilder,
  });
  final String imagePath;
  final String? measurementPath;
  final double? knownAspectRatio;
  final double maxWidth, maxHeight;
  final ImageErrorWidgetBuilder? errorBuilder;
  @override
  Widget build(BuildContext context) => LocalPhotoAspectRatio(
    path: measurementPath ?? imagePath,
    knownAspectRatio: knownAspectRatio,
    builder: (context, ratio) => AppAspectMedia(
      aspectRatio: ratio,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      child: LayoutBuilder(
        builder: (context, constraints) => PerformanceFileImage(
          file: File(imagePath),
          fit: BoxFit.contain,
          gaplessPlayback: true,
          cacheWidth:
              (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                  .ceil()
                  .clamp(1, 4096),
          errorBuilder: errorBuilder,
        ),
      ),
    ),
  );
}
