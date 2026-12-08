import 'package:flutter/material.dart';

abstract final class AppTypography {
  /// The one product typeface used by application UI and generated media.
  ///
  /// Inter's Turkish Latin coverage and dense, neutral forms keep navigation,
  /// long place names, and editorial-sized titles in the same visual system.
  static const String fontFamily = 'Inter';

  /// CJK interface glyphs deliberately use the platform fallback chain. The
  /// large deterministic CJK fonts are delivered on demand only for PDF
  /// export, so they never inflate every user's initial install.
  static List<String>? fallbackFontFamiliesFor(Locale locale) {
    return null;
  }

  /// Approved semantic hierarchy. Legacy method names below delegate to these
  /// roles so a feature cannot silently invent a second size for the same job.
  static TextStyle displayHero(Color color) {
    return TextStyle(
      color: color,
      fontSize: 34,
      height: 37 / 34,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
    );
  }

  static TextStyle rootTitle(Color color) {
    return TextStyle(
      color: color,
      fontSize: 30,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    );
  }

  static TextStyle childTitle(Color color) {
    return topBarTitle(color);
  }

  static TextStyle contentHeroTitle(Color color) {
    return TextStyle(
      color: color,
      fontSize: 28,
      height: 34 / 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    );
  }

  static TextStyle sectionHeading(Color color) {
    return TextStyle(
      color: color,
      fontSize: 20,
      height: 26 / 20,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
  }

  static TextStyle cardHeading(Color color) {
    return TextStyle(
      color: color,
      fontSize: 17,
      height: 22 / 17,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
  }

  static TextStyle bodyPrimary(Color color) {
    return TextStyle(
      color: color,
      fontSize: 16,
      height: 1.45,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
    );
  }

  static TextStyle meta(Color color) {
    return TextStyle(
      color: color,
      fontSize: 14,
      height: 1.35,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
    );
  }

  static TextStyle display(Color color) {
    return displayHero(color);
  }

  static TextStyle editorialPageTitle(Color color) {
    return TextStyle(
      color: color,
      fontSize: 30,
      height: 1.08,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
  }

  static TextStyle topBarTitle(Color color) {
    return TextStyle(
      color: color,
      fontSize: 22,
      height: 28 / 22,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
  }

  /// Compatibility name; [topBarTitle] is the semantic authority.
  static TextStyle appBarTitle(Color color) => topBarTitle(color);

  static TextStyle sectionTitle(Color color) {
    return TextStyle(
      color: color,
      fontSize: 20,
      height: 26 / 20,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
  }

  /// Place names are functional navigation labels, not editorial headlines.
  /// A platform sans serif keeps long, multilingual names crisp at the sizes
  /// used in the POI hero.
  static TextStyle placeTitle(Color color) {
    return TextStyle(
      color: color,
      fontSize: 25,
      height: 1.16,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    );
  }

  static TextStyle cardTitle(Color color) {
    return TextStyle(
      color: color,
      fontSize: 17,
      height: 1.25,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
  }

  static TextStyle body(Color color) {
    return TextStyle(
      color: color,
      fontSize: 15,
      height: 1.45,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
    );
  }

  static TextStyle bodyStrong(Color color) {
    return bodyPrimary(color).copyWith(fontWeight: FontWeight.w600);
  }

  static TextStyle bodySmall(Color color) {
    return TextStyle(
      color: color,
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
    );
  }

  static TextStyle caption(Color color) {
    return TextStyle(
      color: color,
      fontSize: 12,
      height: 1.35,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
    );
  }

  static TextStyle buttonLabel(Color color) {
    return TextStyle(
      color: color,
      fontSize: 14,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
  }

  static TextStyle label(Color color) {
    return TextStyle(
      color: color,
      fontSize: 14,
      height: 18 / 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    );
  }

  static TextStyle statNumber(Color color) {
    return TextStyle(
      color: color,
      fontSize: 30,
      height: 1,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
  }
}
