import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;

  /// Semantic layout distances for page-level composition.
  static const double pageHorizontal = 20;
  static const double headerToContent = 24;
  static const double sectionGap = 28;
  static const double siblingGap = 12;
  static const double maxContentWidth = 720;

  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: pageHorizontal,
  );
}
