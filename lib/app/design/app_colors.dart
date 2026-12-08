import 'package:flutter/material.dart';

/// Compile-time semantic roles for light surfaces.
///
/// `const` widget declarations cannot read an instance member of a
/// `ThemeExtension`. These values are the source used by [AppColorTokens.light]
/// as well, so static and theme-aware widgets stay on one palette rather than
/// reviving a compatibility alias layer.
abstract final class AppColorRoles {
  static const appBackground = Color(0xFFF7F1E8);
  static const appBackgroundAlt = Color(0xFFFBF6EF);
  static const canvasWarm = Color(0xFFFCF8F1);
  static const surface = Color(0xFFFFFBF4);
  static const surfaceRaised = Color(0xFFFFFFFF);
  static const surfaceSoft = Color(0xFFF2E8DA);
  static const surfaceGlassLike = Color(0xEFFFFAF2);
  static const primaryInk = Color(0xFF1E1B17);
  static const primaryActionDark = Color(0xFF2B2821);
  static const primaryActionForeground = Color(0xFFFFFBF4);
  static const accentWarm = Color(0xFFC98F45);
  static const mutedGold = Color(0xFFD9B87B);
  static const textPrimary = Color(0xFF1D1915);
  static const textSecondary = Color(0xFF63594F);
  static const textMuted = Color(0xFF70655B);
  static const outlineSoft = Color(0xFFE2D6C7);
  static const outlineStrong = Color(0xFF958779);
  static const dividerSoft = Color(0xFFE9DFD2);
  static const iconPrimary = Color(0xFF2C2923);
  static const iconMuted = Color(0xFF70655B);
  static const success = Color(0xFF287A52);
  static const warning = Color(0xFFB7791F);
  static const error = Color(0xFFC2413B);
  static const disabledSurface = Color(0xFFE6DDD1);
  static const disabledForeground = Color(0xFF70655B);
  static const selectedSurface = Color(0xFFFFE9C8);
  static const mapOverlay = Color(0xF2FFFBF4);
  static const scrim = Color(0x991D1915);
  static const visited = Color(0xFF287A52);
  // Planned must remain visually distinct from the visited green at a glance.
  static const planned = Color(0xFF245F9A);
  static const wishlist = Color(0xFFC98F45);
  static const cardGradientStart = Color(0xFFFFFBF4);
  static const cardGradientEnd = Color(0xFFF1E3D1);
}

/// Contrast colors owned by the content below a control, not by app theme.
///
/// Photos and map tiles keep their own luminance when the user changes theme.
/// Using `textPrimary` or `primaryActionForeground` on those surfaces can flip
/// otherwise legible overlays to black-on-photo or white-on-map. These roles
/// make that boundary explicit and keep it testable.
abstract final class AppContentContrastColors {
  static const mediaForeground = Color(0xFFFFFBF4);
  static const mediaForegroundMuted = Color(0xDFFFFBF4);
  static const mediaActionBackground = Color(0xF2FFFBF4);
  static const mediaActionForeground = Color(0xFF1D1915);

  static const mapChromeBackground = Color(0xF22B2821);
  static const mapChromeForeground = Color(0xFFFFFBF4);

  static const lightForeground = Color(0xFFFFFBF4);
  static const darkForeground = Color(0xFF1D1915);

  /// Foreground used by the warm map-placement pin and confirmation action.
  ///
  /// The placement accent deliberately keeps a white mark in the light map
  /// treatment and a dark mark in the dark map treatment. This is an
  /// editorial theme decision rather than an automatic luminance choice.
  static Color mapPlacementForeground(Brightness brightness) =>
      brightness == Brightness.light ? lightForeground : darkForeground;

  static Color foregroundOn(Color background) =>
      background.computeLuminance() > 0.18 ? darkForeground : lightForeground;
}

@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  final Color appBackground;
  final Color appBackgroundAlt;
  final Color canvasWarm;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceSoft;
  final Color surfaceGlassLike;
  final Color primaryInk;
  final Color primaryActionDark;
  final Color primaryActionForeground;
  final Color accentWarm;
  final Color mutedGold;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color outlineSoft;
  final Color outlineStrong;
  final Color dividerSoft;
  final Color iconPrimary;
  final Color iconMuted;
  final Color success;
  final Color warning;
  final Color error;
  final Color disabledSurface;
  final Color disabledForeground;
  final Color selectedSurface;
  final Color mapOverlay;
  final Color scrim;
  final Color visited;
  final Color planned;
  final Color wishlist;
  final Color cardGradientStart;
  final Color cardGradientEnd;

  const AppColorTokens({
    required this.appBackground,
    required this.appBackgroundAlt,
    required this.canvasWarm,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSoft,
    required this.surfaceGlassLike,
    required this.primaryInk,
    required this.primaryActionDark,
    required this.primaryActionForeground,
    required this.accentWarm,
    required this.mutedGold,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.outlineSoft,
    required this.outlineStrong,
    required this.dividerSoft,
    required this.iconPrimary,
    required this.iconMuted,
    required this.success,
    required this.warning,
    required this.error,
    required this.disabledSurface,
    required this.disabledForeground,
    required this.selectedSurface,
    required this.mapOverlay,
    required this.scrim,
    required this.visited,
    required this.planned,
    required this.wishlist,
    required this.cardGradientStart,
    required this.cardGradientEnd,
  });

  static const light = AppColorTokens(
    appBackground: AppColorRoles.appBackground,
    appBackgroundAlt: AppColorRoles.appBackgroundAlt,
    canvasWarm: AppColorRoles.canvasWarm,
    surface: AppColorRoles.surface,
    surfaceRaised: AppColorRoles.surfaceRaised,
    surfaceSoft: AppColorRoles.surfaceSoft,
    surfaceGlassLike: AppColorRoles.surfaceGlassLike,
    primaryInk: AppColorRoles.primaryInk,
    primaryActionDark: AppColorRoles.primaryActionDark,
    primaryActionForeground: AppColorRoles.primaryActionForeground,
    accentWarm: AppColorRoles.accentWarm,
    mutedGold: AppColorRoles.mutedGold,
    textPrimary: AppColorRoles.textPrimary,
    textSecondary: AppColorRoles.textSecondary,
    // 5.05:1 against the app background and 5.50:1 against the main
    // content surface. This token is safe for compact metadata text.
    textMuted: AppColorRoles.textMuted,
    outlineSoft: AppColorRoles.outlineSoft,
    // Interactive outlines use this stronger token instead of divider colors.
    outlineStrong: AppColorRoles.outlineStrong,
    dividerSoft: AppColorRoles.dividerSoft,
    iconPrimary: AppColorRoles.iconPrimary,
    iconMuted: AppColorRoles.iconMuted,
    success: AppColorRoles.success,
    warning: AppColorRoles.warning,
    error: AppColorRoles.error,
    disabledSurface: AppColorRoles.disabledSurface,
    disabledForeground: AppColorRoles.disabledForeground,
    selectedSurface: AppColorRoles.selectedSurface,
    mapOverlay: AppColorRoles.mapOverlay,
    scrim: AppColorRoles.scrim,
    visited: AppColorRoles.visited,
    planned: AppColorRoles.planned,
    wishlist: AppColorRoles.wishlist,
    cardGradientStart: AppColorRoles.cardGradientStart,
    cardGradientEnd: AppColorRoles.cardGradientEnd,
  );

  static const dark = AppColorTokens(
    appBackground: Color(0xFF15130F),
    appBackgroundAlt: Color(0xFF1C1914),
    canvasWarm: Color(0xFF211D17),
    surface: Color(0xFF24201A),
    surfaceRaised: Color(0xFF2C2720),
    surfaceSoft: Color(0xFF342E26),
    surfaceGlassLike: Color(0xEB24201A),
    primaryInk: Color(0xFFF7F1E8),
    primaryActionDark: Color(0xFFF7F1E8),
    primaryActionForeground: Color(0xFF1D1915),
    accentWarm: Color(0xFFE0AD67),
    mutedGold: Color(0xFFCDAF76),
    textPrimary: Color(0xFFF7F1E8),
    textSecondary: Color(0xFFD2C7B8),
    textMuted: Color(0xFFB4A898),
    outlineSoft: Color(0xFF554C40),
    outlineStrong: Color(0xFF897A68),
    dividerSoft: Color(0xFF453E35),
    iconPrimary: Color(0xFFF7F1E8),
    iconMuted: Color(0xFFB4A898),
    success: Color(0xFF75C69A),
    warning: Color(0xFFE4B361),
    error: Color(0xFFFF9189),
    disabledSurface: Color(0xFF3C3730),
    disabledForeground: Color(0xFFACA194),
    selectedSurface: Color(0xFF493B28),
    mapOverlay: Color(0xF224201A),
    scrim: Color(0xB3000000),
    visited: Color(0xFF75C69A),
    planned: Color(0xFF5E9ED8),
    wishlist: Color(0xFFE0AD67),
    cardGradientStart: Color(0xFF2C2720),
    cardGradientEnd: Color(0xFF1C1914),
  );

  static AppColorTokens of(BuildContext context) {
    return Theme.of(context).extension<AppColorTokens>() ?? dark;
  }

  @override
  AppColorTokens copyWith({
    Color? appBackground,
    Color? appBackgroundAlt,
    Color? canvasWarm,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceSoft,
    Color? surfaceGlassLike,
    Color? primaryInk,
    Color? primaryActionDark,
    Color? primaryActionForeground,
    Color? accentWarm,
    Color? mutedGold,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? outlineSoft,
    Color? outlineStrong,
    Color? dividerSoft,
    Color? iconPrimary,
    Color? iconMuted,
    Color? success,
    Color? warning,
    Color? error,
    Color? disabledSurface,
    Color? disabledForeground,
    Color? selectedSurface,
    Color? mapOverlay,
    Color? scrim,
    Color? visited,
    Color? planned,
    Color? wishlist,
    Color? cardGradientStart,
    Color? cardGradientEnd,
  }) {
    return AppColorTokens(
      appBackground: appBackground ?? this.appBackground,
      appBackgroundAlt: appBackgroundAlt ?? this.appBackgroundAlt,
      canvasWarm: canvasWarm ?? this.canvasWarm,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceSoft: surfaceSoft ?? this.surfaceSoft,
      surfaceGlassLike: surfaceGlassLike ?? this.surfaceGlassLike,
      primaryInk: primaryInk ?? this.primaryInk,
      primaryActionDark: primaryActionDark ?? this.primaryActionDark,
      primaryActionForeground:
          primaryActionForeground ?? this.primaryActionForeground,
      accentWarm: accentWarm ?? this.accentWarm,
      mutedGold: mutedGold ?? this.mutedGold,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      outlineSoft: outlineSoft ?? this.outlineSoft,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      dividerSoft: dividerSoft ?? this.dividerSoft,
      iconPrimary: iconPrimary ?? this.iconPrimary,
      iconMuted: iconMuted ?? this.iconMuted,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      disabledSurface: disabledSurface ?? this.disabledSurface,
      disabledForeground: disabledForeground ?? this.disabledForeground,
      selectedSurface: selectedSurface ?? this.selectedSurface,
      mapOverlay: mapOverlay ?? this.mapOverlay,
      scrim: scrim ?? this.scrim,
      visited: visited ?? this.visited,
      planned: planned ?? this.planned,
      wishlist: wishlist ?? this.wishlist,
      cardGradientStart: cardGradientStart ?? this.cardGradientStart,
      cardGradientEnd: cardGradientEnd ?? this.cardGradientEnd,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;

    return AppColorTokens(
      appBackground: Color.lerp(appBackground, other.appBackground, t)!,
      appBackgroundAlt: Color.lerp(
        appBackgroundAlt,
        other.appBackgroundAlt,
        t,
      )!,
      canvasWarm: Color.lerp(canvasWarm, other.canvasWarm, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      surfaceSoft: Color.lerp(surfaceSoft, other.surfaceSoft, t)!,
      surfaceGlassLike: Color.lerp(
        surfaceGlassLike,
        other.surfaceGlassLike,
        t,
      )!,
      primaryInk: Color.lerp(primaryInk, other.primaryInk, t)!,
      primaryActionDark: Color.lerp(
        primaryActionDark,
        other.primaryActionDark,
        t,
      )!,
      primaryActionForeground: Color.lerp(
        primaryActionForeground,
        other.primaryActionForeground,
        t,
      )!,
      accentWarm: Color.lerp(accentWarm, other.accentWarm, t)!,
      mutedGold: Color.lerp(mutedGold, other.mutedGold, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      outlineSoft: Color.lerp(outlineSoft, other.outlineSoft, t)!,
      outlineStrong: Color.lerp(outlineStrong, other.outlineStrong, t)!,
      dividerSoft: Color.lerp(dividerSoft, other.dividerSoft, t)!,
      iconPrimary: Color.lerp(iconPrimary, other.iconPrimary, t)!,
      iconMuted: Color.lerp(iconMuted, other.iconMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      disabledSurface: Color.lerp(disabledSurface, other.disabledSurface, t)!,
      disabledForeground: Color.lerp(
        disabledForeground,
        other.disabledForeground,
        t,
      )!,
      selectedSurface: Color.lerp(selectedSurface, other.selectedSurface, t)!,
      mapOverlay: Color.lerp(mapOverlay, other.mapOverlay, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      visited: Color.lerp(visited, other.visited, t)!,
      planned: Color.lerp(planned, other.planned, t)!,
      wishlist: Color.lerp(wishlist, other.wishlist, t)!,
      cardGradientStart: Color.lerp(
        cardGradientStart,
        other.cardGradientStart,
        t,
      )!,
      cardGradientEnd: Color.lerp(cardGradientEnd, other.cardGradientEnd, t)!,
    );
  }
}
