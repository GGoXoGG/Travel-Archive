import 'package:flutter/material.dart';

/// The visual importance of a transition, independent from the widget that
/// happens to render it.
enum AppMotionEmphasis { standard, expressive }

/// Spatial motion changes geometry. Effect motion changes appearance without
/// moving layout bounds. Keeping these separate prevents a harmless colour
/// fade from inheriting a long route transition and lets Reduce Motion remove
/// travel without removing every piece of state feedback.
enum AppMotionKind { effects, spatial }

/// Identifies who owns progress. Gesture-owned transitions must be reversible
/// and preserve release velocity; system-owned transitions should be delegated
/// to the platform whenever a stable implementation exists.
enum AppMotionOwnership { system, gesture, appState, ambient }

@immutable
class AppMotionSpec {
  final AppMotionKind kind;
  final AppMotionEmphasis emphasis;
  final Duration duration;
  final Duration reverseDuration;
  final Curve curve;
  final Curve reverseCurve;
  final SpringDescription? spring;

  const AppMotionSpec({
    required this.kind,
    required this.emphasis,
    required this.duration,
    required this.reverseDuration,
    required this.curve,
    required this.reverseCurve,
    this.spring,
  });

  bool get isPhysicsBased => spring != null;

  AppMotionSpec copyWith({
    Duration? duration,
    Duration? reverseDuration,
    Curve? curve,
    Curve? reverseCurve,
    SpringDescription? spring,
    bool removeSpring = false,
  }) {
    return AppMotionSpec(
      kind: kind,
      emphasis: emphasis,
      duration: duration ?? this.duration,
      reverseDuration: reverseDuration ?? this.reverseDuration,
      curve: curve ?? this.curve,
      reverseCurve: reverseCurve ?? this.reverseCurve,
      spring: removeSpring ? null : spring ?? this.spring,
    );
  }
}

/// One semantic source of truth for Flutter, MapLibre and the Atlas WebView.
///
/// Durations remain available for platform APIs that cannot consume a spring,
/// while [spring] is the preferred contract for geometry and gesture settling.
@immutable
class AppMotionScheme {
  static const SpringDescription standardSpatialSpring = SpringDescription(
    mass: 1,
    stiffness: 360,
    damping: 39,
  );
  static const SpringDescription expressiveSpatialSpring = SpringDescription(
    mass: 1,
    stiffness: 300,
    damping: 32,
  );

  static const AppMotionSpec defaultStandardEffects = AppMotionSpec(
    kind: AppMotionKind.effects,
    emphasis: AppMotionEmphasis.standard,
    duration: Duration(milliseconds: 180),
    reverseDuration: Duration(milliseconds: 140),
    curve: Cubic(0.20, 0, 0, 1),
    reverseCurve: Cubic(0.30, 0, 1, 1),
  );
  static const AppMotionSpec defaultExpressiveEffects = AppMotionSpec(
    kind: AppMotionKind.effects,
    emphasis: AppMotionEmphasis.expressive,
    duration: Duration(milliseconds: 240),
    reverseDuration: Duration(milliseconds: 180),
    curve: Cubic(0.18, 0, 0, 1),
    reverseCurve: Cubic(0.30, 0, 1, 1),
  );
  static const AppMotionSpec defaultStandardSpatial = AppMotionSpec(
    kind: AppMotionKind.spatial,
    emphasis: AppMotionEmphasis.standard,
    duration: Duration(milliseconds: 240),
    reverseDuration: Duration(milliseconds: 180),
    curve: Cubic(0.20, 0, 0, 1),
    reverseCurve: Cubic(0.30, 0, 1, 1),
    spring: standardSpatialSpring,
  );
  static const AppMotionSpec defaultExpressiveSpatial = AppMotionSpec(
    kind: AppMotionKind.spatial,
    emphasis: AppMotionEmphasis.expressive,
    duration: Duration(milliseconds: 320),
    reverseDuration: Duration(milliseconds: 210),
    curve: Cubic(0.18, 0, 0, 1),
    reverseCurve: Cubic(0.30, 0, 1, 1),
    spring: expressiveSpatialSpring,
  );

  final AppMotionSpec standardEffects;
  final AppMotionSpec expressiveEffects;
  final AppMotionSpec standardSpatial;
  final AppMotionSpec expressiveSpatial;
  final bool reduceMotion;
  final bool accessibleNavigation;

  const AppMotionScheme({
    this.standardEffects = defaultStandardEffects,
    this.expressiveEffects = defaultExpressiveEffects,
    this.standardSpatial = defaultStandardSpatial,
    this.expressiveSpatial = defaultExpressiveSpatial,
    this.reduceMotion = false,
    this.accessibleNavigation = false,
  });

  factory AppMotionScheme.of(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    final platform =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
    return AppMotionScheme(
      reduceMotion:
          (media?.disableAnimations ?? false) || platform.reduceMotion,
      accessibleNavigation:
          (media?.accessibleNavigation ?? false) ||
          platform.accessibleNavigation,
    );
  }

  AppMotionSpec resolve({
    required AppMotionKind kind,
    AppMotionEmphasis emphasis = AppMotionEmphasis.standard,
  }) {
    final base = switch ((kind, emphasis)) {
      (AppMotionKind.effects, AppMotionEmphasis.standard) => standardEffects,
      (AppMotionKind.effects, AppMotionEmphasis.expressive) =>
        expressiveEffects,
      (AppMotionKind.spatial, AppMotionEmphasis.standard) => standardSpatial,
      (AppMotionKind.spatial, AppMotionEmphasis.expressive) =>
        expressiveSpatial,
    };
    if (!reduceMotion) return base;

    // Keep a brief dissolve for state legibility, but remove geometry travel,
    // parallax and spring overshoot. This is an alternative motion language,
    // not merely every duration multiplied by the same scalar.
    return base.copyWith(
      duration: kind == AppMotionKind.spatial
          ? Duration.zero
          : const Duration(milliseconds: 80),
      reverseDuration: kind == AppMotionKind.spatial
          ? Duration.zero
          : const Duration(milliseconds: 80),
      curve: Curves.linear,
      reverseCurve: Curves.linear,
      removeSpring: true,
    );
  }

  /// Stable, primitive-only bridge payload for non-Flutter renderers.
  Map<String, Object> toBridgePayload() => <String, Object>{
    'reduceMotion': reduceMotion,
    'accessibleNavigation': accessibleNavigation,
    'effectsStandardMs': resolve(
      kind: AppMotionKind.effects,
    ).duration.inMilliseconds,
    'effectsExpressiveMs': resolve(
      kind: AppMotionKind.effects,
      emphasis: AppMotionEmphasis.expressive,
    ).duration.inMilliseconds,
    'spatialStandardMs': resolve(
      kind: AppMotionKind.spatial,
    ).duration.inMilliseconds,
    'spatialExpressiveMs': resolve(
      kind: AppMotionKind.spatial,
      emphasis: AppMotionEmphasis.expressive,
    ).duration.inMilliseconds,
    'staggerStepMs': reduceMotion ? 0 : 25,
    'maxStaggeredItems': reduceMotion ? 0 : 3,
  };
}
