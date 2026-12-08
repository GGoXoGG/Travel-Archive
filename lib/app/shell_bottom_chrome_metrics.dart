import 'package:flutter/widgets.dart';

import 'design/app_window_class.dart';

/// The real footprint of the persistent bottom navigation chrome.
///
/// Map screens draw behind the shell, so guessing this value makes controls
/// look detached or lets sheets slide under the floating create action.  The
/// shell publishes one metric and every full-bleed surface consumes it.
@immutable
class ShellChromeMetrics {
  final AppNavigationMode navigationMode;
  final double leadingNavigationExtent;
  double get bottomNavigationExtent =>
      navigationMode == AppNavigationMode.bottomBar
      ? navigationSurfaceBottomInset
      : 0;
  double get floatingActionClearance => protectedBottomInset;
  final bool compactLandscape;
  final double barHeight;
  final double topProjection;

  /// Distance from the bottom of the body to the top edge of the visible
  /// navigation surface.  A dock can use this to sit just above the bar
  /// without also reserving the create-button projection.
  final double navigationSurfaceBottomInset;
  final double protectedBottomInset;
  final double createButtonDiameter;
  final double createButtonShadowExtent;
  final double sheetClearance;

  const ShellChromeMetrics({
    this.navigationMode = AppNavigationMode.bottomBar,
    this.leadingNavigationExtent = 0,
    required this.compactLandscape,
    required this.barHeight,
    required this.topProjection,
    required this.navigationSurfaceBottomInset,
    required this.protectedBottomInset,
    required this.createButtonDiameter,
    required this.createButtonShadowExtent,
    required this.sheetClearance,
  });

  factory ShellChromeMetrics.fromMediaQuery(MediaQueryData mediaQuery) {
    // Navigation belongs to the global OS window, including when this factory
    // is used as a fallback from inside an effective content-region scope.
    final window = AppWindowMetrics.fromMediaQuery(mediaQuery);
    if (AppAdaptiveCapabilities(window).usesSideRail) {
      return ShellChromeMetrics(
        navigationMode: AppNavigationMode.sideRail,
        leadingNavigationExtent: 96,
        compactLandscape: false,
        barHeight: 0,
        topProjection: 0,
        navigationSurfaceBottomInset: mediaQuery.padding.bottom,
        protectedBottomInset: mediaQuery.padding.bottom,
        createButtonDiameter: 56,
        createButtonShadowExtent: 0,
        sheetClearance: 10,
      );
    }
    final compactLandscape =
        window.isLandscape && window.heightClass == AppHeightClass.compact;
    final textScale = mediaQuery.textScaler.scale(1);
    final largeText = textScale >= 1.6;
    final barHeight = textScale >= 1.8
        ? 96.0
        : textScale >= 1.5
        ? 88.0
        : textScale >= 1.2
        ? 76.0
        : compactLandscape
        ? 56.0
        : 64.0;
    // `_NavCreateButton` is a 56px circle. Its notch and shadow are part of
    // the layout contract, not a visual afterthought for map sheets.
    final createButtonDiameter = compactLandscape ? 48.0 : 56.0;
    final shadowExtent = compactLandscape ? 6.0 : 8.0;
    final sheetClearance = compactLandscape ? 8.0 : 10.0;
    final projection = compactLandscape
        ? 0.0
        : largeText
        ? 28.0
        : 26.0;
    // `_EditorialBottomNav` applies this bottom padding outside the bar and
    // SafeArea contributes the system inset.  Keep the visible bar's edge
    // separate from the projection, which is empty space on Nearby.
    final navigationSurfaceBottomInset =
        mediaQuery.padding.bottom + (compactLandscape ? 4 : 8) + barHeight;
    return ShellChromeMetrics(
      compactLandscape: compactLandscape,
      barHeight: barHeight,
      topProjection: projection,
      navigationSurfaceBottomInset: navigationSurfaceBottomInset,
      // Safe area + shell padding + full nav/FAB visual footprint.
      protectedBottomInset:
          navigationSurfaceBottomInset +
          projection +
          shadowExtent +
          sheetClearance,
      createButtonDiameter: createButtonDiameter,
      createButtonShadowExtent: shadowExtent,
      sheetClearance: sheetClearance,
    );
  }
}

class ShellChromeScope extends InheritedWidget {
  final ShellChromeMetrics metrics;

  const ShellChromeScope({
    super.key,
    required this.metrics,
    required super.child,
  });

  static ShellChromeMetrics of(BuildContext context) {
    return maybeOf(context) ??
        ShellChromeMetrics.fromMediaQuery(MediaQuery.of(context));
  }

  static ShellChromeMetrics? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ShellChromeScope>()
        ?.metrics;
  }

  @override
  bool updateShouldNotify(ShellChromeScope oldWidget) =>
      oldWidget.metrics.navigationMode != metrics.navigationMode ||
      oldWidget.metrics.leadingNavigationExtent !=
          metrics.leadingNavigationExtent ||
      oldWidget.metrics.compactLandscape != metrics.compactLandscape ||
      oldWidget.metrics.barHeight != metrics.barHeight ||
      oldWidget.metrics.topProjection != metrics.topProjection ||
      oldWidget.metrics.navigationSurfaceBottomInset !=
          metrics.navigationSurfaceBottomInset ||
      oldWidget.metrics.protectedBottomInset != metrics.protectedBottomInset ||
      oldWidget.metrics.createButtonDiameter != metrics.createButtonDiameter ||
      oldWidget.metrics.createButtonShadowExtent !=
          metrics.createButtonShadowExtent ||
      oldWidget.metrics.sheetClearance != metrics.sheetClearance;
}

// Temporary source compatibility for existing bottom-clearance consumers.
typedef ShellBottomChromeMetrics = ShellChromeMetrics;
typedef ShellBottomChromeScope = ShellChromeScope;
