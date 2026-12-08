import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

export 'app_motion_scheme.dart';

import 'app_motion_scheme.dart';

@immutable
class AppMotionPreferences {
  final bool reduceMotion;
  final bool accessibleNavigation;

  const AppMotionPreferences({
    required this.reduceMotion,
    required this.accessibleNavigation,
  });
}

abstract final class AppMotion {
  /// Use when a state must change without any visual interpolation.
  static const Duration noMotion = Duration.zero;
  static const Duration instant = Duration(milliseconds: 80);
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration contentSwap = Duration(milliseconds: 180);
  static const Duration standard = Duration(milliseconds: 200);
  static const Duration emphasized = Duration(milliseconds: 240);
  static const Duration sharedElement = Duration(milliseconds: 260);
  static const Duration photoHero = Duration(milliseconds: 280);
  static const Duration emotional = Duration(milliseconds: 320);
  static const Duration globeFocus = Duration(milliseconds: 420);
  static const Duration restorationHighlight = Duration(milliseconds: 520);

  static const Duration spatialBackCommit = Duration(milliseconds: 210);
  static const Duration spatialBackCancel = Duration(milliseconds: 180);
  static const Duration sheet = Duration(milliseconds: 240);
  static const Duration sheetSettle = Duration(milliseconds: 240);
  static const Duration atlasCamera = globeFocus;
  static const Duration mapCamera = Duration(milliseconds: 280);
  // A country-to-city descent crosses several zoom levels and introduces a
  // different information density.  It needs more visual runway than an
  // ordinary in-city camera nudge, while still staying shorter than a route
  // transition plus a second loading state.
  static const Duration mapSceneDescent = Duration(milliseconds: 720);
  static const Duration feedback = fast;
  static const Duration reduced = Duration(milliseconds: 140);
  static const Duration locationPulse = Duration(milliseconds: 2400);

  // Route and surface semantics. These aliases deliberately describe intent,
  // so feature code does not need to choose a duration by visual guesswork.
  static const Duration selectionFeedback = instant;
  static const Duration contentReplace = contentSwap;
  static const Duration routeEnter = emphasized;
  static const Duration routeExit = standard;
  static const Duration containerTransform = sharedElement;
  static const Duration dialog = contentSwap;
  static const Duration predictiveBackCommit = spatialBackCommit;
  static const Duration predictiveBackCancel = spatialBackCancel;
  static const Duration cameraContextShift = mapCamera;
  static const Duration globeContextShift = globeFocus;

  // Compatibility aliases for existing components. New code should prefer the
  // semantic tokens above.
  static const Duration medium = standard;
  static const Duration slow = emotional;
  static const Duration progress = Duration(milliseconds: 820);
  static const Duration progressSync = Duration(milliseconds: 100);

  static const Curve standardEnterCurve = Cubic(0.20, 0, 0, 1);
  static const Curve standardExitCurve = Cubic(0.30, 0, 1, 1);
  static const Curve emphasizedEnterCurve = Cubic(0.18, 0, 0, 1);
  static const Curve sharedAxisForwardCurve = Cubic(0.20, 0, 0, 1);
  static const Curve sharedAxisReverseCurve = Cubic(0.30, 0, 1, 1);
  static const Curve cameraCurve = Cubic(0.18, 0, 0, 1);
  static const Curve gestureCommitCurve = Cubic(0.10, 0.10, 0, 1);
  static const Curve gestureCancelCurve = Cubic(0.20, 0, 0, 1);
  static const Curve linearOpacityCurve = Curves.linear;
  static const Curve opacityCurve = linearOpacityCurve;

  static const Curve pressCurve = standardEnterCurve;
  static const Curve revealCurve = standardEnterCurve;
  static const Curve componentCurve = emphasizedEnterCurve;
  static const Curve pageCurve = emphasizedEnterCurve;
  static const Curve progressCurve = Curves.easeInOutCubic;

  // High-damping, low-bounce springs. These are intentionally reserved for
  // direct-manipulation surfaces and selection feedback, not page routes.
  static const SpringDescription snappySpring = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 41,
  );
  static const SpringDescription smoothSpring = SpringDescription(
    mass: 1,
    stiffness: 320,
    damping: 33,
  );
  static const SpringDescription sheetSpring = SpringDescription(
    mass: 1,
    stiffness: 360,
    damping: 39,
  );
  static const SpringDescription cameraSpring = SpringDescription(
    mass: 1,
    stiffness: 260,
    damping: 32,
  );
  static const SpringDescription reorderSpring = SpringDescription(
    mass: 1,
    stiffness: 280,
    damping: 29,
  );

  static const Duration maxRevealDelay = Duration(milliseconds: 120);
  // Entrance motion is structural, not per-card decoration. Three meaningful
  // groups are enough to establish hierarchy without delaying reading.
  static const int maxStaggeredItems = 3;
  static const int staggerStepMilliseconds = 25;
  static const Duration revealDelay0 = Duration.zero;
  static const Duration revealDelay1 = Duration(milliseconds: 25);
  static const Duration revealDelay2 = Duration(milliseconds: 50);
  static const Duration revealDelay3 = Duration(milliseconds: 75);
  static const Duration revealDelay4 = Duration(milliseconds: 100);

  /// A bounded reveal schedule keeps contextual entrance feedback calm. Items
  /// beyond the first five share the final delay rather than producing a long
  /// cascading animation while the user is already reading the list.
  static Duration revealDelayForIndex(int index) {
    if (index <= 0) return revealDelay0;
    // Keep the legacy helper bounded at the established 100 ms ceiling. New
    // list choreography is limited separately by [maxStaggeredItems].
    final step = index.clamp(1, 4).toInt();
    return switch (step) {
      1 => revealDelay1,
      2 => revealDelay2,
      3 => revealDelay3,
      _ => revealDelay4,
    };
  }

  static AppMotionPreferences preferencesOf(BuildContext context) {
    final scheme = AppMotionScheme.of(context);
    return AppMotionPreferences(
      reduceMotion: scheme.reduceMotion,
      accessibleNavigation: scheme.accessibleNavigation,
    );
  }

  static AppMotionScheme schemeOf(BuildContext context) =>
      AppMotionScheme.of(context);

  static bool reduceMotionOf(BuildContext context) =>
      preferencesOf(context).reduceMotion;

  static bool accessibleNavigationOf(BuildContext context) =>
      preferencesOf(context).accessibleNavigation;

  static Duration durationOf(
    BuildContext context,
    Duration duration, {
    Duration reducedDuration = reduced,
  }) {
    return reduceMotionOf(context) ? reducedDuration : duration;
  }

  static SpringSimulation springSimulation({
    required SpringDescription spring,
    required double start,
    required double end,
    double velocity = 0,
  }) {
    return SpringSimulation(
      spring,
      start,
      end,
      velocity,
      tolerance: const Tolerance(distance: 0.001, velocity: 0.001),
    );
  }

  static AnimationStyle sheetAnimationStyleOf(BuildContext context) {
    if (reduceMotionOf(context)) {
      return AnimationStyle.noAnimation;
    }
    return const AnimationStyle(
      duration: sheet,
      reverseDuration: standard,
      curve: standardEnterCurve,
      reverseCurve: standardExitCurve,
    );
  }
}

/// Documents the rare motion values that must stay local because they are
/// derived from direct manipulation rather than a visual style choice.
///
/// The static contract test keeps this list intentionally small. New entries
/// require an interaction-specific explanation and a motion review.
abstract final class AppMotionLocalValuePolicy {
  static const manuallyDerivedAllowlist = <String>{
    'lib/features/travel_place/presentation/map/travel_place_map_actions.dart:mapSettlePoiSheet',
  };
}
