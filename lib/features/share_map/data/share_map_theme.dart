import 'package:flutter/material.dart';

/// Theme presets for the shareable 2D travel-map export.
class ShareMapTheme {
  final String id;
  final Color background;
  final Color ocean;
  final Color land; // unvisited country fill
  final Color border; // country borders
  final Color visited;
  final Color planned;
  final Color wishlist;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Brightness brightness;

  const ShareMapTheme({
    required this.id,
    required this.background,
    required this.ocean,
    required this.land,
    required this.border,
    required this.visited,
    required this.planned,
    required this.wishlist,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.brightness,
  });

  // ── Dark Premium ─────────────────────────────
  // Matched to reference: solid medium-gray land, deep navy ocean,
  // light visible borders, teal-green visited.
  static const dark = ShareMapTheme(
    id: 'dark',
    background: Color(0xFF141E2B),
    ocean: Color(0xFF1A2332), // deep navy
    land: Color(0xFF445368), // one tick lighter gray — cleaner contrast
    border: Color(0xFF62738A), // slightly brighter gray-blue — crisp edges
    visited: Color(0xFF75C69A), // app-wide visited green
    planned: Color(0xFF5E9ED8), // app-wide planned blue
    wishlist: Color(0xFFE0AD67), // app-wide wishlist gold
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF94A3B8),
    textMuted: Color(0xFF64748B),
    brightness: Brightness.dark,
  );

  // ── Light Atlas ──────────────────────────────
  static const light = ShareMapTheme(
    id: 'light',
    background: Color(0xFFF8F6F0),
    ocean: Color(0xFFD4E4F1), // soft blue
    land: Color(0xFFE8E2D6), // warm cream-gray
    border: Color(0xFFCAC0AF), // warm brown
    visited: Color(0xFF287A52), // app-wide visited green
    planned: Color(0xFF245F9A), // app-wide planned blue
    wishlist: Color(0xFFC98F45), // app-wide wishlist gold
    textPrimary: Color(0xFF1E293B),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF94A3B8),
    brightness: Brightness.light,
  );

  static const List<ShareMapTheme> all = [dark, light];
}

/// Export format presets.
enum ShareMapFormat {
  post(width: 1080, height: 1080, icon: Icons.crop_square_rounded),
  story(width: 1080, height: 1920, icon: Icons.crop_portrait_rounded);

  final int width;
  final int height;
  final IconData icon;

  const ShareMapFormat({
    required this.width,
    required this.height,
    required this.icon,
  });

  double get aspectRatio => width / height;
}
