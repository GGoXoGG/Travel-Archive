import 'dart:io';

import 'package:flutter/material.dart';

import 'performance_diagnostics.dart';

/// Image.file equivalent that records provider resolution -> first rendered
/// frame. Paths and image identities never enter the report.
class PerformanceFileImage extends StatefulWidget {
  final File file;
  final BoxFit? fit;
  final FilterQuality filterQuality;
  final bool gaplessPlayback;
  final int? cacheWidth;
  final int? cacheHeight;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;

  const PerformanceFileImage({
    super.key,
    required this.file,
    this.fit,
    this.filterQuality = FilterQuality.medium,
    this.gaplessPlayback = false,
    this.cacheWidth,
    this.cacheHeight,
    this.errorBuilder,
  });

  @override
  State<PerformanceFileImage> createState() => _PerformanceFileImageState();
}

class _PerformanceFileImageState extends State<PerformanceFileImage> {
  PerformanceSpan? _span;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(covariant PerformanceFileImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path != widget.file.path ||
        oldWidget.cacheWidth != widget.cacheWidth ||
        oldWidget.cacheHeight != widget.cacheHeight) {
      _span?.finish(fields: const <String, Object?>{'outcome': 'superseded'});
      _start();
    }
  }

  void _start() {
    _finished = false;
    _span = PerformanceDiagnostics.begin(
      'image',
      'file_first_frame',
      fields: <String, Object?>{
        'cacheWidth': widget.cacheWidth ?? 0,
        'cacheHeight': widget.cacheHeight ?? 0,
      },
    );
  }

  void _finish({required bool synchronous}) {
    if (_finished) return;
    _finished = true;
    _span?.finish(
      fields: <String, Object?>{
        'synchronous': synchronous,
        'outcome': 'rendered',
      },
    );
  }

  @override
  void dispose() {
    if (!_finished) {
      _span?.finish(fields: const <String, Object?>{'outcome': 'disposed'});
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Image.file(
      widget.file,
      fit: widget.fit,
      filterQuality: widget.filterQuality,
      gaplessPlayback: widget.gaplessPlayback,
      cacheWidth: widget.cacheWidth,
      cacheHeight: widget.cacheHeight,
      frameBuilder: (context, child, frame, synchronouslyLoaded) {
        if (frame != null) _finish(synchronous: synchronouslyLoaded);
        return child;
      },
      errorBuilder: (context, error, stackTrace) {
        if (!_finished) {
          _finished = true;
          _span?.finish(error: error);
        }
        return widget.errorBuilder?.call(context, error, stackTrace) ??
            const SizedBox.shrink();
      },
    );
  }
}
