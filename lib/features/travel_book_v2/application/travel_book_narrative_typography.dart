import 'package:flutter/painting.dart';

/// Canonical typography contract for Travel Book narrative surfaces.
///
/// Composition and rendering must use these exact metrics. Keeping pagination
/// on a different font/weight from the story painter is unsafe: a page can be
/// judged to fit and then have prose clipped at render time. The Inter family
/// is declared in pubspec.yaml with the weights used below, so both the normal
/// Flutter text engine and off-screen story rasterization resolve the same
/// glyph metrics without relying on a renderer-only FontLoader alias.
abstract final class TravelBookNarrativeTypography {
  static const String fontFamily = 'Inter';

  static const double openerTitleSize = 82;
  static const double continuationTitleSize = 72;
  static const double titleHeight = 1.02;

  static const double openerLocationSize = 24;
  static const double continuationLocationSize = 26;
  static const double locationHeight = 1.3;

  static const double openerBodySize = 31;
  static const double continuationBodySize = 28;
  static const double openerBodyHeight = 1.52;
  static const double continuationBodyHeight = 1.55;

  static const double countrySize = 24;
  static const double continuationCountrySize = 28;

  static TextStyle titleStyle({
    required bool continuation,
    Color? color,
    double scale = 1.0,
  }) {
    return TextStyle(
      color: color,
      fontFamily: fontFamily,
      fontSize:
          (continuation ? continuationTitleSize : openerTitleSize) * scale,
      fontWeight: FontWeight.w800,
      height: titleHeight,
    );
  }

  static TextStyle countryStyle({
    required bool continuation,
    Color? color,
    double scale = 1.0,
  }) {
    return TextStyle(
      color: color,
      fontFamily: fontFamily,
      fontSize: (continuation ? continuationCountrySize : countrySize) * scale,
      fontWeight: FontWeight.w700,
      height: 1.12,
      letterSpacing: 1.0 * scale,
    );
  }

  static TextStyle locationStyle({
    required bool continuation,
    Color? color,
    double scale = 1.0,
  }) {
    return TextStyle(
      color: color,
      fontFamily: fontFamily,
      fontSize:
          (continuation ? continuationLocationSize : openerLocationSize) *
          scale,
      fontWeight: FontWeight.w400,
      height: locationHeight,
    );
  }

  static TextStyle bodyStyle({required bool continuation, Color? color}) {
    return TextStyle(
      color: color,
      fontFamily: fontFamily,
      fontSize: continuation ? continuationBodySize : openerBodySize,
      fontWeight: FontWeight.w400,
      height: continuation ? continuationBodyHeight : openerBodyHeight,
    );
  }
}
