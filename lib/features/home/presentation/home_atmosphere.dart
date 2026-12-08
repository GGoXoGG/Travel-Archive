import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Decorative material only: content remains independently laid out and sized.
class HomeAtmosphere extends StatelessWidget {
  const HomeAtmosphere({super.key, required this.child, this.cool = false});

  final Widget child;
  final bool cool;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? (cool
                    ? const [Color(0xff202d36), Color(0xff131c23)]
                    : const [Color(0xff302a22), Color(0xff1c1a16)])
              : (cool
                    ? const [Color(0xffeef0ed), Color(0xffe6eae7)]
                    : const [Color(0xfff3edde), Color(0xffece4d5)]),
        ),
      ),
      child: child,
    );
  }
}

/// A leather cover and paper edges around the actual saved page renderer.
class HomeBookBinding extends StatelessWidget {
  const HomeBookBinding({super.key, required this.child, this.spread = false});
  final Widget child;
  final bool spread;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      isComplex: true,
      painter: _BookCoverPainter(spread: spread),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 9, 9, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: const Color(0xffe6dbc3),
            boxShadow: const [
              BoxShadow(color: Color(0xffa89b80), offset: Offset(1, 2)),
              BoxShadow(color: Color(0xffd4c7aa), offset: Offset(2, 4)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Stack(
              children: [
                child,
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: spread
                              ? const [
                                  Colors.transparent,
                                  Color(0x05000000),
                                  Color(0x24000000),
                                  Color(0x0c000000),
                                  Colors.transparent,
                                ]
                              : const [
                                  Color(0x35000000),
                                  Color(0x08000000),
                                  Colors.transparent,
                                ],
                          stops: spread
                              ? const [0, .485, .5, .515, 1]
                              : const [0, .025, .09],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeBookObject extends StatelessWidget {
  const HomeBookObject({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      height: 210,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: 24,
            child: Container(
              width: 100,
              height: 12,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(60),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x50000000),
                    blurRadius: 22,
                    spreadRadius: 6,
                  ),
                ],
              ),
            ),
          ),
          Image.asset(
            'assets/home/cards/travel_book.png',
            key: const Key('home-travel-book-empty-artwork'),
            fit: BoxFit.contain,
            cacheWidth: 640,
            excludeFromSemantics: true,
          ),
        ],
      ),
    );
  }
}

/// Fine, deterministic material relief; no image stretching or text baked in.
void _paintMaterialGrain(
  Canvas canvas,
  Rect rect, {
  required bool dark,
  bool linen = false,
}) {
  canvas.save();
  canvas.clipRect(rect);
  final random = math.Random(41);
  final ink = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = .45;
  // Preserve the size of the grain on both narrow and wide cards.
  final step = math.max(4.0, math.sqrt(rect.width * rect.height / 6000));
  for (double y = rect.top; y < rect.bottom; y += step) {
    for (double x = rect.left; x < rect.right; x += step) {
      final dx = x + random.nextDouble() * step;
      final dy = y + random.nextDouble() * step;
      final path = Path()..moveTo(dx, dy);
      if (linen) {
        path.lineTo(dx + 2.5, dy + 1.2);
      } else {
        path.quadraticBezierTo(dx + 2.3, dy - 1.8, dx + 3.1, dy + .8);
      }
      ink.color = Colors.black.withValues(alpha: dark ? .17 : .075);
      canvas.drawPath(path, ink);
      ink.color = Colors.white.withValues(alpha: dark ? .055 : .16);
      canvas.drawPath(path.shift(const Offset(0, .65)), ink);
    }
  }
  canvas.restore();
}

class _BookCoverPainter extends CustomPainter {
  const _BookCoverPainter({required this.spread});
  final bool spread;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 24 || size.height < 24) return;
    final rect = Offset.zero & size;
    final cover = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    final coverPath = Path()..addRRect(cover);
    canvas.drawShadow(coverPath, const Color(0xbb000000), 8, true);
    canvas.drawRRect(
      cover,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff514334), Color(0xff29261f), Color(0xff393025)],
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipRRect(cover);
    _paintMaterialGrain(canvas, rect, dark: true);
    canvas.restore();
    canvas.drawRRect(
      cover.deflate(.7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xff867050).withValues(alpha: .45),
    );
    // Individual stitches rather than a metallic continuous frame.
    final seam = Path()..addRRect(cover.deflate(4));
    final thread = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .65
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xffb09a73).withValues(alpha: .55);
    for (final metric in seam.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 4.5) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 1.9, metric.length)),
          thread,
        );
      }
    }
    // Offset leaves form the exposed fore-edge below the live page.
    for (var i = 5; i >= 1; i--) {
      final paper = Rect.fromLTRB(
        10 + i * .28,
        9 + i * .35,
        size.width - 9 + i * .28,
        size.height - 12 + i * 1.05,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(paper, const Radius.circular(3)),
        Paint()
          ..color = i.isEven
              ? const Color(0xffb9aa8b)
              : const Color(0xffe0d3b7),
      );
    }
    // A small cloth bookmark breaks the rigid rectangular silhouette.
    final x = size.width * (spread ? .51 : .20);
    final y = size.height - 12;
    final ribbon = Path()
      ..moveTo(x, y)
      ..lineTo(x + 7, y)
      ..lineTo(x + 8, size.height + 10)
      ..lineTo(x + 4, size.height + 7)
      ..lineTo(x, size.height + 11)
      ..close();
    canvas.drawPath(
      ribbon,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xff755027), Color(0xffc4954e), Color(0xff98703c)],
        ).createShader(Rect.fromLTWH(x, y, 8, 24)),
    );
  }

  @override
  bool shouldRepaint(_BookCoverPainter oldDelegate) =>
      oldDelegate.spread != spread;
}
