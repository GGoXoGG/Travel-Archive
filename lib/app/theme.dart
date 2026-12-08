import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'design/app_design.dart';

class AppPredictiveBackPageTransitionsBuilder
    extends PredictiveBackPageTransitionsBuilder {
  const AppPredictiveBackPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.photoHero;

  @override
  Duration get reverseTransitionDuration => AppMotion.spatialBackCommit;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduceMotionOf(context)) {
      return _ReducedMotionPageTransition(
        animation: animation,
        disableHeroes: true,
        child: child,
      );
    }
    return super.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

class AppCupertinoPageTransitionsBuilder
    extends CupertinoPageTransitionsBuilder {
  const AppCupertinoPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.photoHero;

  @override
  Duration get reverseTransitionDuration => AppMotion.spatialBackCommit;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduceMotionOf(context)) {
      return _ReducedMotionPageTransition(
        animation: animation,
        disableHeroes: true,
        child: child,
      );
    }
    return super.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

class AppFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const AppFadePageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.emphasized;

  @override
  Duration get reverseTransitionDuration => AppMotion.standard;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _ReducedMotionPageTransition(animation: animation, child: child);
  }
}

class _ReducedMotionPageTransition extends StatelessWidget {
  final Animation<double> animation;
  final bool disableHeroes;
  final Widget child;

  const _ReducedMotionPageTransition({
    required this.animation,
    this.disableHeroes = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final transition = FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: Curves.linear,
        reverseCurve: Curves.linear,
      ),
      child: child,
    );
    return disableHeroes
        ? HeroMode(enabled: false, child: transition)
        : transition;
  }
}

class AppTheme {
  static ThemeData get lightTheme => lightThemeFor();

  static ThemeData lightThemeFor([Locale locale = const Locale('en')]) {
    const colors = AppColorTokens.light;
    final fallbackFonts = AppTypography.fallbackFontFamiliesFor(locale);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppTypography.fontFamily,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      pageTransitionsTheme: _pageTransitionsTheme,
      scaffoldBackgroundColor: colors.appBackground,
      extensions: const <ThemeExtension<dynamic>>[AppColorTokens.light],
      colorScheme: ColorScheme.light(
        primary: colors.primaryActionDark,
        secondary: colors.planned,
        tertiary: colors.wishlist,
        surface: colors.surface,
        error: colors.error,
        onPrimary: colors.primaryActionForeground,
        onSecondary: Colors.white,
        onSurface: colors.textPrimary,
        onError: Colors.white,
        outline: colors.outlineStrong,
        outlineVariant: colors.outlineSoft,
        surfaceContainerLow: colors.appBackgroundAlt,
        surfaceContainer: colors.surfaceSoft,
        surfaceContainerHigh: colors.surfaceRaised,
        scrim: colors.scrim,
      ),
      // A single bundled family avoids platform-dependent UI typography.
      textTheme: _textTheme(colors).apply(
        fontFamily: AppTypography.fontFamily,
        fontFamilyFallback: fallbackFonts,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.appBackground,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colors.textPrimary,
          fontFamily: AppTypography.fontFamily,
          fontFamilyFallback: fallbackFonts,
          fontSize: 20,
          height: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(color: colors.outlineSoft),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primaryActionDark,
        foregroundColor: colors.primaryActionForeground,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colors.outlineStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colors.outlineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colors.primaryActionDark, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
        hintStyle: TextStyle(color: colors.textMuted),
        labelStyle: TextStyle(color: colors.textSecondary),
        helperStyle: TextStyle(color: colors.textSecondary),
        errorStyle: TextStyle(color: colors.error, fontWeight: FontWeight.w600),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primaryActionDark,
          foregroundColor: colors.primaryActionForeground,
          disabledBackgroundColor: colors.disabledSurface,
          disabledForegroundColor: colors.disabledForeground,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.sm,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primaryActionDark,
          foregroundColor: colors.primaryActionForeground,
          disabledBackgroundColor: colors.disabledSurface,
          disabledForegroundColor: colors.disabledForeground,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.textPrimary,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: colors.outlineStrong),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.textPrimary,
          minimumSize: const Size(48, 48),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: colors.iconPrimary,
          disabledForegroundColor: colors.disabledForeground,
          minimumSize: const Size.square(48),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceSoft,
        selectedColor: colors.selectedSurface,
        labelStyle: TextStyle(color: colors.textPrimary, fontSize: 13),
        secondaryLabelStyle: TextStyle(
          color: colors.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide(color: colors.outlineStrong),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.borderSm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colors.surface,
        selectedItemColor: colors.primaryActionDark,
        unselectedItemColor: colors.textMuted,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        barrierColor: colors.scrim,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
        titleTextStyle: AppTypography.cardTitle(colors.textPrimary),
        contentTextStyle: AppTypography.body(colors.textSecondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        modalBackgroundColor: colors.surface,
        modalBarrierColor: colors.scrim,
        // Modal routes opt into their single handle through
        // showAppModalBottomSheet. Keeping the theme implicit here makes
        // custom/persistent sheets render an unexpected second handle.
        showDragHandle: false,
        dragHandleColor: colors.outlineStrong,
        dragHandleSize: const Size(40, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.surfaceRaised,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        contentTextStyle: TextStyle(
          color: colors.textPrimary,
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: colors.primaryActionDark,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(
            color: colors.primaryActionDark.withValues(alpha: 0.30),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.dividerSoft, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primaryActionDark,
        linearTrackColor: colors.surfaceSoft,
        circularTrackColor: colors.surfaceSoft,
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(colors.surfaceRaised),
        hintStyle: WidgetStatePropertyAll(TextStyle(color: colors.textMuted)),
        textStyle: WidgetStatePropertyAll(TextStyle(color: colors.textPrimary)),
        side: WidgetStatePropertyAll(BorderSide(color: colors.outlineStrong)),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
        ),
      ),
    );
  }

  static ThemeData get darkTheme => darkThemeFor();

  static ThemeData darkThemeFor([Locale locale = const Locale('en')]) {
    const colors = AppColorTokens.dark;
    final fallbackFonts = AppTypography.fallbackFontFamiliesFor(locale);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: AppTypography.fontFamily,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      pageTransitionsTheme: _pageTransitionsTheme,
      scaffoldBackgroundColor: colors.appBackground,
      extensions: const <ThemeExtension<dynamic>>[AppColorTokens.dark],
      colorScheme: ColorScheme.dark(
        primary: colors.primaryActionDark,
        secondary: colors.planned,
        tertiary: colors.wishlist,
        surface: colors.surface,
        error: colors.error,
        onPrimary: colors.primaryActionForeground,
        onSecondary: colors.primaryActionForeground,
        onSurface: colors.textPrimary,
        onError: colors.primaryInk,
        outline: colors.outlineStrong,
        outlineVariant: colors.outlineSoft,
        surfaceContainerLow: colors.appBackgroundAlt,
        surfaceContainer: colors.surfaceSoft,
        surfaceContainerHigh: colors.surfaceRaised,
        scrim: colors.scrim,
      ),
      textTheme: _textTheme(colors).apply(
        fontFamily: AppTypography.fontFamily,
        fontFamilyFallback: fallbackFonts,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.appBackground,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colors.textPrimary,
          fontFamily: AppTypography.fontFamily,
          fontFamilyFallback: fallbackFonts,
          fontSize: 20,
          height: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(color: colors.outlineSoft),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primaryActionDark,
        foregroundColor: colors.primaryActionForeground,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceRaised,
        border: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colors.outlineStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colors.outlineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colors.primaryActionDark, width: 2),
        ),
        hintStyle: TextStyle(color: colors.textMuted),
        labelStyle: TextStyle(color: colors.textSecondary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primaryActionDark,
          foregroundColor: colors.primaryActionForeground,
          disabledBackgroundColor: colors.disabledSurface,
          disabledForegroundColor: colors.disabledForeground,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.sm,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primaryActionDark,
          foregroundColor: colors.primaryActionForeground,
          disabledBackgroundColor: colors.disabledSurface,
          disabledForegroundColor: colors.disabledForeground,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.textPrimary,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: colors.outlineStrong),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.textPrimary,
          minimumSize: const Size(48, 48),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: colors.iconPrimary,
          disabledForegroundColor: colors.disabledForeground,
          minimumSize: const Size.square(48),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceSoft,
        selectedColor: colors.selectedSurface,
        labelStyle: TextStyle(color: colors.textPrimary, fontSize: 13),
        side: BorderSide(color: colors.outlineStrong),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.borderSm),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colors.surface,
        selectedItemColor: colors.primaryActionDark,
        unselectedItemColor: colors.textMuted,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        barrierColor: colors.scrim,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        modalBackgroundColor: colors.surface,
        modalBarrierColor: colors.scrim,
        // Modal routes own their handle explicitly. Persistent bottom sheets
        // must not inherit another visual handle from the app theme.
        showDragHandle: false,
        dragHandleColor: colors.outlineStrong,
        dragHandleSize: const Size(40, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.surfaceRaised,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        contentTextStyle: TextStyle(
          color: colors.textPrimary,
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: colors.primaryActionDark,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(
            color: colors.primaryActionDark.withValues(alpha: 0.30),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.dividerSoft, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primaryActionDark,
        linearTrackColor: colors.surfaceSoft,
        circularTrackColor: colors.surfaceSoft,
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(colors.surfaceRaised),
        hintStyle: WidgetStatePropertyAll(TextStyle(color: colors.textMuted)),
        side: WidgetStatePropertyAll(BorderSide(color: colors.outlineStrong)),
        elevation: const WidgetStatePropertyAll(0),
      ),
    );
  }

  static TextTheme _textTheme(AppColorTokens colors) {
    return TextTheme(
      displayLarge: TextStyle(
        color: colors.textPrimary,
        fontSize: 36,
        height: 1.08,
        fontWeight: FontWeight.w700,
      ),
      headlineLarge: TextStyle(
        color: colors.textPrimary,
        fontSize: 30,
        height: 1.12,
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: TextStyle(
        color: colors.textPrimary,
        fontSize: 22,
        height: 1.18,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: TextStyle(
        color: colors.textPrimary,
        fontSize: 20,
        height: 1.25,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(
        color: colors.textPrimary,
        fontSize: 17,
        height: 1.3,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: TextStyle(
        color: colors.textPrimary,
        fontSize: 16,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        color: colors.textPrimary,
        fontSize: 15,
        height: 1.45,
      ),
      bodySmall: TextStyle(
        color: colors.textSecondary,
        fontSize: 13,
        height: 1.4,
      ),
      labelLarge: TextStyle(
        color: colors.textPrimary,
        fontSize: 14,
        height: 1.25,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: TextStyle(
        color: colors.textSecondary,
        fontSize: 12,
        height: 1.35,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static Color statusColor(String status, AppColorTokens colors) {
    switch (status) {
      case 'visited':
        return colors.visited;
      case 'planned':
        return colors.planned;
      case 'wishlist':
        return colors.wishlist;
      default:
        return colors.textMuted;
    }
  }

  static const PageTransitionsTheme _pageTransitionsTheme =
      PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: AppPredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: AppCupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: AppCupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: AppFadePageTransitionsBuilder(),
          TargetPlatform.linux: AppFadePageTransitionsBuilder(),
          TargetPlatform.windows: AppFadePageTransitionsBuilder(),
        },
      );
}
