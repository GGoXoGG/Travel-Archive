import 'package:flutter/widgets.dart';

import 'app_display_regions.dart';

/// Product-level window classes for responsive decisions.
///
/// A landscape phone can be wider than a portrait tablet while still having
/// very little usable height. Keeping that case separate prevents width-only
/// breakpoints from accidentally selecting tablet layouts.
@Deprecated('Use AppWindowMetrics width and height capabilities.')
enum AppWindowClass { compactPortrait, compactLandscape, medium, expanded }

enum AppWidthClass { compact, medium, expanded, large, extraLarge }

enum AppHeightClass { compact, medium, expanded }

@immutable
class AppWindowMetrics {
  final Size size;
  double get width => size.width;
  double get height => size.height;
  final AppWidthClass widthClass;
  final AppHeightClass heightClass;
  final bool isLandscape;
  final bool keyboardVisible;

  const AppWindowMetrics({
    this.size = Size.zero,
    required this.widthClass,
    required this.heightClass,
    required this.isLandscape,
    required this.keyboardVisible,
  });

  /// System data stays global; only adaptive geometry can be region-local.
  factory AppWindowMetrics.fromMediaQuery(
    MediaQueryData mediaQuery, {
    Size? effectiveSize,
  }) {
    final size = effectiveSize ?? mediaQuery.size;
    final widthClass = size.width < 600
        ? AppWidthClass.compact
        : size.width < 840
        ? AppWidthClass.medium
        : size.width < 1200
        ? AppWidthClass.expanded
        : size.width < 1600
        ? AppWidthClass.large
        : AppWidthClass.extraLarge;
    final heightClass = size.height < 480
        ? AppHeightClass.compact
        : size.height < 900
        ? AppHeightClass.medium
        : AppHeightClass.expanded;
    return AppWindowMetrics(
      size: size,
      widthClass: widthClass,
      heightClass: heightClass,
      isLandscape: size.width > size.height,
      keyboardVisible: mediaQuery.viewInsets.bottom > 0,
    );
  }
}

AppWindowClass resolveAppWindowClass(Size size) {
  if (!size.width.isFinite ||
      !size.height.isFinite ||
      size.width <= 0 ||
      size.height <= 0) {
    return AppWindowClass.compactPortrait;
  }

  if (size.width > size.height && size.height < 500) {
    return AppWindowClass.compactLandscape;
  }
  if (size.width >= 840) return AppWindowClass.expanded;
  if (size.width >= 600) return AppWindowClass.medium;
  return AppWindowClass.compactPortrait;
}

extension AppWindowClassContext on BuildContext {
  /// Whole OS window, for shell navigation and global layout decisions.
  AppWindowMetrics get globalAppWindowMetrics =>
      AppWindowMetrics.fromMediaQuery(MediaQuery.of(this));

  /// Continuous content region, falling back to the OS window on flat displays.
  AppWindowMetrics get appWindowMetrics => AppWindowMetrics.fromMediaQuery(
    MediaQuery.of(this),
    effectiveSize: AppRegionScope.maybeOf(this)?.effectiveSize,
  );

  AppWindowClass get appWindowClass =>
      resolveAppWindowClass(appWindowMetrics.size);

  bool get isCompactLandscape =>
      appWindowClass == AppWindowClass.compactLandscape;
}

enum AppNavigationMode { bottomBar, sideRail }

@immutable
class AppAdaptiveCapabilities {
  const AppAdaptiveCapabilities(this.metrics);
  final AppWindowMetrics metrics;
  bool get isShortWindow => metrics.heightClass == AppHeightClass.compact;
  bool get usesBottomNavigation =>
      metrics.widthClass == AppWidthClass.compact || isShortWindow;
  bool get usesSideRail => !usesBottomNavigation;
  AppNavigationMode get navigationMode =>
      usesSideRail ? AppNavigationMode.sideRail : AppNavigationMode.bottomBar;
  bool get supportsGeneralTwoPane =>
      metrics.widthClass.index >= AppWidthClass.expanded.index &&
      !isShortWindow;
  bool get supportsGeneralThreeRegion =>
      metrics.widthClass.index >= AppWidthClass.large.index && !isShortWindow;
}

extension AppAdaptiveContext on BuildContext {
  AppAdaptiveCapabilities get adaptiveCapabilities =>
      AppAdaptiveCapabilities(appWindowMetrics);
}
