import 'dart:io';

import 'package:flutter/material.dart';

import '../performance/performance_diagnostics.dart';
import '../performance/performance_file_image.dart';
import 'app_media_geometry.dart';

/// Shared geometry for photo-led surfaces. It preserves ordinary portrait,
/// square and landscape ratios while bounding extreme panoramas and tall
/// screenshots so one image cannot consume an entire scrolling page.
abstract final class AdaptivePhotoGeometry {
  static const double fallbackAspectRatio = 16 / 9;

  static double boundedAspectRatio(
    double ratio, {
    double minAspectRatio = 0.72,
    double maxAspectRatio = 2.2,
  }) {
    if (!ratio.isFinite || ratio <= 0) return fallbackAspectRatio;
    return ratio.clamp(minAspectRatio, maxAspectRatio).toDouble();
  }

  static double frameHeight({
    required double availableWidth,
    required double aspectRatio,
    required double minHeight,
    required double maxHeight,
    double minAspectRatio = 0.72,
    double maxAspectRatio = 2.2,
  }) {
    if (!availableWidth.isFinite || availableWidth <= 0) return minHeight;
    final bounded = boundedAspectRatio(
      aspectRatio,
      minAspectRatio: minAspectRatio,
      maxAspectRatio: maxAspectRatio,
    );
    return (availableWidth / bounded).clamp(minHeight, maxHeight).toDouble();
  }

  static double thumbnailWidth({
    required double height,
    required double aspectRatio,
    required double minWidth,
    required double maxWidth,
  }) {
    final bounded = boundedAspectRatio(
      aspectRatio,
      minAspectRatio: minWidth / height,
      maxAspectRatio: maxWidth / height,
    );
    return (height * bounded).clamp(minWidth, maxWidth).toDouble();
  }

  static int coverDecodeWidth({
    required double logicalWidth,
    required double logicalHeight,
    required double aspectRatio,
    required double devicePixelRatio,
  }) {
    final physicalWidth = logicalWidth * devicePixelRatio;
    final physicalHeight = logicalHeight * devicePixelRatio;
    final widthNeededForHeight =
        physicalHeight * boundedAspectRatio(aspectRatio);
    final targetWidth = physicalWidth > widthNeededForHeight
        ? physicalWidth
        : widthNeededForHeight;
    return targetWidth.round().clamp(1, 4096).toInt();
  }
}

/// Resolves the intrinsic ratio of [path] and exposes it without forcing a
/// particular presentation. Consumers can use an original file for geometry
/// while rendering a smaller thumbnail inside the resulting frame.
class LocalPhotoAspectRatio extends StatefulWidget {
  final String path;
  final double? knownAspectRatio;
  final Widget Function(BuildContext context, double aspectRatio) builder;

  const LocalPhotoAspectRatio({
    super.key,
    required this.path,
    required this.builder,
    this.knownAspectRatio,
  });

  @override
  State<LocalPhotoAspectRatio> createState() => _LocalPhotoAspectRatioState();
}

class _LocalPhotoAspectRatioState extends State<LocalPhotoAspectRatio> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  late double _aspectRatio;

  @override
  void initState() {
    super.initState();
    _aspectRatio = _initialRatio;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant LocalPhotoAspectRatio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path ||
        oldWidget.knownAspectRatio != widget.knownAspectRatio) {
      _aspectRatio = _initialRatio;
      _resolve();
    }
  }

  double get _initialRatio => validMediaAspectRatio(
    widget.knownAspectRatio ?? AdaptivePhotoGeometry.fallbackAspectRatio,
  );

  void _resolve() {
    _removeListener();
    if (widget.knownAspectRatio != null &&
        widget.knownAspectRatio!.isFinite &&
        widget.knownAspectRatio! > 0) {
      return;
    }
    final span = PerformanceDiagnostics.begin('image', 'intrinsic_geometry');
    final stream = FileImage(
      File(widget.path),
    ).resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener(
      (info, _) {
        span.finish(
          fields: <String, Object?>{
            'pixelWidth': info.image.width,
            'pixelHeight': info.image.height,
            'outcome': 'resolved',
          },
        );
        final next = validMediaAspectRatio(
          info.image.width / info.image.height,
        );
        if (!mounted || next == _aspectRatio) return;
        setState(() => _aspectRatio = next);
      },
      onError: (error, _) {
        span.finish(error: error);
      },
    );
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  void _removeListener() {
    final stream = _stream;
    final listener = _listener;
    if (stream != null && listener != null) stream.removeListener(listener);
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _removeListener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _aspectRatio);
}

class AdaptiveLocalPhotoFrame extends StatelessWidget {
  final String imagePath;
  final String? measurementPath;
  final double? knownAspectRatio;
  final double minHeight;
  final double maxHeight;
  final double minAspectRatio;
  final double maxAspectRatio;
  final BoxFit fit;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;

  const AdaptiveLocalPhotoFrame({
    super.key,
    required this.imagePath,
    this.measurementPath,
    this.knownAspectRatio,
    this.minHeight = 176,
    this.maxHeight = 440,
    this.minAspectRatio = 0.72,
    this.maxAspectRatio = 2.2,
    this.fit = BoxFit.cover,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return LocalPhotoAspectRatio(
      path: measurementPath ?? imagePath,
      knownAspectRatio: knownAspectRatio,
      builder: (context, aspectRatio) => LayoutBuilder(
        builder: (context, constraints) {
          final mediaQuery = MediaQuery.of(context);
          final height = AdaptivePhotoGeometry.frameHeight(
            availableWidth: constraints.maxWidth,
            aspectRatio: aspectRatio,
            minHeight: minHeight,
            maxHeight: maxHeight,
            minAspectRatio: minAspectRatio,
            maxAspectRatio: maxAspectRatio,
          );
          final cacheWidth = fit == BoxFit.cover
              ? AdaptivePhotoGeometry.coverDecodeWidth(
                  // Hero transitions continuously change their child
                  // constraints. A viewport-derived target stays stable for
                  // the whole flight and avoids starting a new decode on
                  // every animation frame.
                  logicalWidth: mediaQuery.size.width,
                  logicalHeight: maxHeight,
                  aspectRatio: aspectRatio,
                  devicePixelRatio: mediaQuery.devicePixelRatio,
                )
              : (mediaQuery.size.width * mediaQuery.devicePixelRatio)
                    .round()
                    .clamp(1, 4096)
                    .toInt();
          return SizedBox(
            width: double.infinity,
            height: height,
            child: PerformanceFileImage(
              file: File(imagePath),
              fit: fit,
              gaplessPlayback: true,
              cacheWidth: cacheWidth,
              errorBuilder: errorBuilder,
            ),
          );
        },
      ),
    );
  }
}

class AdaptiveLocalPhotoThumbnail extends StatelessWidget {
  final String imagePath;
  final String? measurementPath;
  final double? knownAspectRatio;
  final double height;
  final double minWidth;
  final double maxWidth;
  final BoxFit fit;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;

  const AdaptiveLocalPhotoThumbnail({
    super.key,
    required this.imagePath,
    this.measurementPath,
    this.knownAspectRatio,
    this.height = 116,
    this.minWidth = 82,
    this.maxWidth = 206,
    this.fit = BoxFit.cover,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return LocalPhotoAspectRatio(
      path: measurementPath ?? imagePath,
      knownAspectRatio: knownAspectRatio,
      builder: (context, aspectRatio) {
        final width = AdaptivePhotoGeometry.thumbnailWidth(
          height: height,
          aspectRatio: aspectRatio,
          minWidth: minWidth,
          maxWidth: maxWidth,
        );
        return SizedBox(
          width: width,
          height: height,
          child: PerformanceFileImage(
            file: File(imagePath),
            fit: fit,
            gaplessPlayback: true,
            cacheHeight: (height * MediaQuery.devicePixelRatioOf(context))
                .round()
                .clamp(1, 640)
                .toInt(),
            errorBuilder: errorBuilder,
          ),
        );
      },
    );
  }
}
