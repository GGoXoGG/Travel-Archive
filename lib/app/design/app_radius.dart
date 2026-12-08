import 'package:flutter/material.dart';

abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
  static const double xxl = 32;
  static const double pill = 999;
  static const double full = 9999;

  /// Semantic radii. Legacy size aliases above remain stable while screens
  /// migrate deliberately instead of changing every surface at once.
  static const double compactSurface = 16;
  static const double card = 22;
  static const double hero = 28;

  static BorderRadius borderXs = BorderRadius.circular(xs);
  static BorderRadius borderSm = BorderRadius.circular(sm);
  static BorderRadius borderMd = BorderRadius.circular(md);
  static BorderRadius borderLg = BorderRadius.circular(lg);
  static BorderRadius borderXl = BorderRadius.circular(xl);
  static BorderRadius borderPill = BorderRadius.circular(pill);
  static BorderRadius borderCompactSurface = BorderRadius.circular(
    compactSurface,
  );
  static BorderRadius borderCard = BorderRadius.circular(card);
  static BorderRadius borderHero = BorderRadius.circular(hero);
}
