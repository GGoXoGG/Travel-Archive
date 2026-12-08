import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Maps the real localized book pages onto a curved open hardcover surface.
/// The entire source page is retained; curvature affects its presentation only.
class OnboardingBookSpread extends StatefulWidget {
  const OnboardingBookSpread({super.key, required this.locale});
  final String locale;

  @override
  State<OnboardingBookSpread> createState() => _OnboardingBookSpreadState();
}

class _OnboardingBookSpreadState extends State<OnboardingBookSpread> {
  final _streams = <ImageStream>[];
  final _listeners = <ImageStreamListener>[];
  final _pages = <ImageInfo?>[null, null];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolvePages();
  }

  @override
  void didUpdateWidget(OnboardingBookSpread oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locale != widget.locale) _resolvePages();
  }

  void _detach() {
    for (var i = 0; i < _streams.length; i++) {
      _streams[i].removeListener(_listeners[i]);
    }
    _streams.clear();
    _listeners.clear();
  }

  void _resolvePages() {
    _detach();
    for (var i = 0; i < 2; i++) {
      _pages[i]?.dispose();
      _pages[i] = null;
      final side = i == 0 ? 'left' : 'right';
      final stream = AssetImage(
        'assets/onboarding/book/${widget.locale}_$side.webp',
      ).resolve(createLocalImageConfiguration(context));
      final listener = ImageStreamListener((info, synchronousCall) {
        _pages[i]?.dispose();
        _pages[i] = info;
        if (!synchronousCall && mounted) setState(() {});
      });
      _streams.add(stream);
      _listeners.add(listener);
      stream.addListener(listener);
    }
  }

  @override
  void dispose() {
    _detach();
    for (final page in _pages) {
      page?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    key: const ValueKey('tour-book-spread'),
    painter: _OpenBookPainter(_pages[0]?.image, _pages[1]?.image),
    size: Size.infinite,
  );
}

class _OpenBookPainter extends CustomPainter {
  const _OpenBookPainter(this.left, this.right);
  final ui.Image? left;
  final ui.Image? right;
  static const _segments = 64;

  // One coherent camera for the cover, paper block and printed surfaces.
  // The rising diagonal and visible fore-edge follow the selected landscape
  // book reference; the two pages share an identical physical scale.
  Offset _point(double x, double y, {double depth = 0}) {
    final bend = math.sin(math.pi * x.abs().clamp(0, 1));
    final lift = 46 * math.pow(bend, .8) * (1 - depth / 70);
    return Offset(
      500 + x * 416 + (y - .5) * 106,
      415 - x * 142 + (y - .5) * 260 - lift + depth,
    );
  }

  Path _outline({double depth = 0, double margin = 0}) {
    final path = Path();
    for (var i = 0; i <= _segments * 2; i++) {
      final p = _point(
        -1 - margin + (2 + 2 * margin) * i / (_segments * 2),
        -margin,
        depth: depth,
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    for (var i = _segments * 2; i >= 0; i--) {
      final p = _point(
        -1 - margin + (2 + 2 * margin) * i / (_segments * 2),
        1 + margin,
        depth: depth,
      );
      path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1000, size.height / 862);
    final cover = _outline(depth: 28, margin: .026);
    canvas.drawShadow(cover, const Color(0x99050D09), 24, false);
    canvas.drawPath(
      cover.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0x2408110B)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawPath(
      cover,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF405047), Color(0xFF182B23)],
        ).createShader(const Rect.fromLTWH(0, 100, 1000, 650)),
    );
    canvas.drawPath(
      cover,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF526052),
    );

    // Actual filled paper layers follow the leaf curvature and converge at the
    // binding. Their visible edge is a volume, rather than parallel white rails.
    for (var i = 18; i >= 1; i--) {
      final page = _outline(depth: i * 1.25);
      canvas.drawPath(
        page,
        Paint()
          ..color = i.isEven
              ? const Color(0xFFDAD8CE)
              : const Color(0xFFECEAE1),
      );
      canvas.drawPath(
        page,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .55
          ..color = const Color(0xFFB6B8AC),
      );
    }
    canvas.drawPath(_outline(), Paint()..color = const Color(0xFFFAF8F0));
    if (left != null) _paintPage(canvas, left!, isLeft: true);
    if (right != null) _paintPage(canvas, right!, isLeft: false);

    final spineTop = _point(0, 0);
    final spineBottom = _point(0, 1);
    canvas.drawLine(
      spineTop,
      spineBottom,
      Paint()
        ..strokeWidth = .8
        ..color = const Color(0x40323A2E),
    );
    canvas.restore();
  }

  void _paintPage(Canvas canvas, ui.Image image, {required bool isLeft}) {
    final points = <Offset>[];
    final texture = <Offset>[];
    final colors = <Color>[];
    final indices = <int>[];
    for (var i = 0; i <= _segments; i++) {
      final u = i / _segments;
      final x = isLeft ? u - 1 : u;
      final distance = x.abs();
      // Broad light across the raised paper, a narrow soft shadow at the gutter.
      final shade =
          1 -
          .20 * math.exp(-math.pow(distance / .065, 2)) -
          .035 * math.sin(math.pi * distance);
      final channel = (255 * shade).round().clamp(0, 255);
      for (final v in [0.0, 1.0]) {
        points.add(_point(x, v));
        texture.add(Offset(u * image.width, v * image.height));
        colors.add(Color.fromARGB(255, channel, channel, channel));
      }
      if (i < _segments) {
        final a = i * 2;
        indices.addAll([a, a + 1, a + 2, a + 2, a + 1, a + 3]);
      }
    }
    final mesh = ui.Vertices(
      ui.VertexMode.triangles,
      points,
      textureCoordinates: texture,
      colors: colors,
      indices: indices,
    );
    final shader = ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.high,
    );
    canvas.drawVertices(mesh, BlendMode.modulate, Paint()..shader = shader);
    shader.dispose();
    mesh.dispose();
  }

  @override
  bool shouldRepaint(_OpenBookPainter old) =>
      old.left != left || old.right != right;
}
