import 'package:flutter/material.dart';

import 'performance_diagnostics.dart';

/// Captures navigation request -> first frame and transition completion without
/// recording route arguments or concrete entity identifiers.
class PerformanceNavigatorObserver extends NavigatorObserver {
  static int _nextMotionId = 0;
  final Map<Route<dynamic>, PerformanceSpan> _transitionSpans =
      <Route<dynamic>, PerformanceSpan>{};

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _entered(route, 'push');
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (oldRoute != null) _finish(oldRoute, outcome: 'replaced');
    if (newRoute != null) _entered(newRoute, 'replace');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _finish(route, outcome: 'popped');
    if (previousRoute != null) _entered(previousRoute, 'reveal');
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _finish(route, outcome: 'removed');
  }

  void _entered(Route<dynamic> route, String navigation) {
    if (!PerformanceDiagnostics.enabled) return;
    final raw = route.settings.name ?? '/unnamed';
    final motionId = ++_nextMotionId;
    PerformanceDiagnostics.routeChanged(raw, navigation: navigation);
    final safeRoute = PerformanceDiagnostics.sanitizeRoute(raw);
    final firstFrame = PerformanceDiagnostics.begin(
      'navigation',
      'first_frame',
      fields: <String, Object?>{
        'routePattern': safeRoute,
        'motionId': motionId,
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      firstFrame.finish(fields: const <String, Object?>{'outcome': 'painted'});
    });

    if (route is! TransitionRoute<dynamic>) return;
    final animation = route.animation;
    if (animation == null || animation.isCompleted) return;
    final span = PerformanceDiagnostics.begin(
      'navigation',
      'transition',
      fields: <String, Object?>{
        'routePattern': safeRoute,
        'motionId': motionId,
      },
    );
    _transitionSpans[route]?.finish(fields: const {'outcome': 'superseded'});
    _transitionSpans[route] = span;
    late final AnimationStatusListener listener;
    listener = (status) {
      if (status != AnimationStatus.completed &&
          status != AnimationStatus.dismissed) {
        return;
      }
      animation.removeStatusListener(listener);
      _finish(route, outcome: status.name);
    };
    animation.addStatusListener(listener);
  }

  void _finish(Route<dynamic> route, {required String outcome}) {
    _transitionSpans
        .remove(route)
        ?.finish(fields: <String, Object?>{'outcome': outcome});
  }
}
