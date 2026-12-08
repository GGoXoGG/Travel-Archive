import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Line-style weather glyphs for Travel Book preview surfaces.
class TravelBookWeatherIconPainter extends CustomPainter {
  final String iconKey;
  final Color color;

  const TravelBookWeatherIconPainter({
    required this.iconKey,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (iconKey) {
      case 'clear':
        _paintClear(canvas, size);
      case 'partlyCloudy':
        _paintPartlyCloudy(canvas, size);
      case 'cloudy':
        _paintCloudy(canvas, size);
      case 'fog':
        _paintFog(canvas, size);
      case 'drizzle':
        _paintRain(canvas, size, dropCount: 2, shortDrops: true);
      case 'rain':
        _paintRain(canvas, size, dropCount: 3);
      case 'snow':
        _paintSnow(canvas, size);
      case 'storm':
        _paintStorm(canvas, size);
      default:
        _paintCloudy(canvas, size);
    }
  }

  void _paintClear(Canvas canvas, Size size) {
    final paint = _strokePaint(size);
    final center = Offset(size.width / 2, size.height / 2);
    final unit = size.shortestSide;
    final coreRadius = unit * 0.20;
    final rayInner = unit * 0.31;
    final rayOuter = unit * 0.43;

    canvas.drawCircle(center, coreRadius, paint);
    for (var i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4) - (math.pi / 2);
      canvas.drawLine(
        Offset(
          center.dx + rayInner * math.cos(angle),
          center.dy + rayInner * math.sin(angle),
        ),
        Offset(
          center.dx + rayOuter * math.cos(angle),
          center.dy + rayOuter * math.sin(angle),
        ),
        paint,
      );
    }
  }

  void _paintPartlyCloudy(Canvas canvas, Size size) {
    final sunRect = Rect.fromLTWH(
      size.width * 0.48,
      size.height * 0.03,
      size.width * 0.46,
      size.height * 0.46,
    );
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.58));
    _paintSunInRect(canvas, sunRect, size);
    canvas.restore();

    _paintCloudOutline(
      canvas,
      Rect.fromLTWH(
        size.width * 0.04,
        size.height * 0.28,
        size.width * 0.84,
        size.height * 0.56,
      ),
      _strokePaint(size),
    );
  }

  void _paintCloudy(Canvas canvas, Size size) {
    _paintCloudOutline(
      canvas,
      Rect.fromLTWH(
        size.width * 0.08,
        size.height * 0.24,
        size.width * 0.84,
        size.height * 0.56,
      ),
      _strokePaint(size),
    );
  }

  void _paintFog(Canvas canvas, Size size) {
    final paint = _strokePaint(size);
    final lines = [
      (y: 0.34, x0: 0.12, x1: 0.88, alpha: 0.82),
      (y: 0.52, x0: 0.18, x1: 0.78, alpha: 0.72),
      (y: 0.70, x0: 0.10, x1: 0.84, alpha: 0.60),
    ];
    for (final line in lines) {
      canvas.drawLine(
        Offset(size.width * line.x0, size.height * line.y),
        Offset(size.width * line.x1, size.height * line.y),
        paint..color = color.withValues(alpha: line.alpha),
      );
    }
  }

  void _paintRain(
    Canvas canvas,
    Size size, {
    required int dropCount,
    bool shortDrops = false,
  }) {
    final paint = _strokePaint(size);
    _paintCloudOutline(
      canvas,
      Rect.fromLTWH(
        size.width * 0.05,
        size.height * 0.05,
        size.width * 0.84,
        size.height * 0.50,
      ),
      paint,
    );

    final dropPaint = _strokePaint(size)..color = color.withValues(alpha: 0.78);
    final drops = dropCount == 2
        ? [
            (x: 0.34, y0: 0.66, y1: shortDrops ? 0.76 : 0.82),
            (x: 0.58, y0: 0.68, y1: shortDrops ? 0.78 : 0.84),
          ]
        : [
            (x: 0.28, y0: 0.64, y1: 0.82),
            (x: 0.50, y0: 0.68, y1: 0.88),
            (x: 0.70, y0: 0.64, y1: 0.82),
          ];
    for (final drop in drops) {
      canvas.drawLine(
        Offset(size.width * drop.x, size.height * drop.y0),
        Offset(size.width * (drop.x - 0.04), size.height * drop.y1),
        dropPaint,
      );
    }
  }

  void _paintSnow(Canvas canvas, Size size) {
    _paintCloudOutline(
      canvas,
      Rect.fromLTWH(
        size.width * 0.05,
        size.height * 0.05,
        size.width * 0.84,
        size.height * 0.50,
      ),
      _strokePaint(size),
    );

    final paint = _strokePaint(size)..color = color.withValues(alpha: 0.78);
    final center = Offset(size.width * 0.50, size.height * 0.76);
    final arm = size.shortestSide * 0.12;
    for (var i = 0; i < 3; i++) {
      final angle = i * math.pi / 3;
      canvas.drawLine(
        Offset(
          center.dx - arm * math.cos(angle),
          center.dy - arm * math.sin(angle),
        ),
        Offset(
          center.dx + arm * math.cos(angle),
          center.dy + arm * math.sin(angle),
        ),
        paint,
      );
    }
  }

  void _paintStorm(Canvas canvas, Size size) {
    _paintCloudOutline(
      canvas,
      Rect.fromLTWH(
        size.width * 0.05,
        size.height * 0.05,
        size.width * 0.84,
        size.height * 0.50,
      ),
      _strokePaint(size),
    );

    final paint = _strokePaint(size)
      ..strokeWidth = _strokeWidth(size) * 1.15
      ..strokeJoin = StrokeJoin.miter;
    final path = Path()
      ..moveTo(size.width * 0.52, size.height * 0.58)
      ..lineTo(size.width * 0.42, size.height * 0.75)
      ..lineTo(size.width * 0.52, size.height * 0.75)
      ..lineTo(size.width * 0.43, size.height * 0.92)
      ..lineTo(size.width * 0.64, size.height * 0.69)
      ..lineTo(size.width * 0.54, size.height * 0.69);
    canvas.drawPath(path, paint);
  }

  void _paintSunInRect(Canvas canvas, Rect rect, Size size) {
    final paint = _strokePaint(size);
    final center = rect.center;
    final unit = rect.shortestSide;
    final coreRadius = unit * 0.20;
    final rayInner = unit * 0.31;
    final rayOuter = unit * 0.43;

    canvas.drawCircle(center, coreRadius, paint);
    for (var i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4) - (math.pi / 2);
      canvas.drawLine(
        Offset(
          center.dx + rayInner * math.cos(angle),
          center.dy + rayInner * math.sin(angle),
        ),
        Offset(
          center.dx + rayOuter * math.cos(angle),
          center.dy + rayOuter * math.sin(angle),
        ),
        paint,
      );
    }
  }

  void _paintCloudOutline(Canvas canvas, Rect rect, Paint paint) {
    final path = Path()
      ..moveTo(rect.left + rect.width * 0.12, rect.top + rect.height * 0.70)
      ..cubicTo(
        rect.left + rect.width * 0.03,
        rect.top + rect.height * 0.70,
        rect.left + rect.width * 0.05,
        rect.top + rect.height * 0.52,
        rect.left + rect.width * 0.22,
        rect.top + rect.height * 0.52,
      )
      ..cubicTo(
        rect.left + rect.width * 0.25,
        rect.top + rect.height * 0.34,
        rect.left + rect.width * 0.42,
        rect.top + rect.height * 0.25,
        rect.left + rect.width * 0.54,
        rect.top + rect.height * 0.38,
      )
      ..cubicTo(
        rect.left + rect.width * 0.65,
        rect.top + rect.height * 0.24,
        rect.left + rect.width * 0.88,
        rect.top + rect.height * 0.33,
        rect.left + rect.width * 0.82,
        rect.top + rect.height * 0.55,
      )
      ..cubicTo(
        rect.left + rect.width * 0.95,
        rect.top + rect.height * 0.56,
        rect.left + rect.width * 0.98,
        rect.top + rect.height * 0.70,
        rect.left + rect.width * 0.86,
        rect.top + rect.height * 0.70,
      )
      ..lineTo(rect.left + rect.width * 0.12, rect.top + rect.height * 0.70);

    canvas.drawPath(path, paint);
  }

  Paint _strokePaint(Size size) {
    return Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth(size)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
  }

  double _strokeWidth(Size size) {
    return (size.shortestSide * 0.105).clamp(1.35, 1.8).toDouble();
  }

  @override
  bool shouldRepaint(covariant TravelBookWeatherIconPainter oldDelegate) {
    return oldDelegate.iconKey != iconKey || oldDelegate.color != color;
  }
}

/// Convenience widget wrapping [TravelBookWeatherIconPainter].
class TravelBookWeatherIcon extends StatelessWidget {
  final String iconKey;
  final Color color;
  final double size;

  const TravelBookWeatherIcon({
    super.key,
    required this.iconKey,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: TravelBookWeatherIconPainter(iconKey: iconKey, color: color),
      ),
    );
  }
}
