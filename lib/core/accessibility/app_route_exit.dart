import 'package:flutter/material.dart';

/// Publishes a popup route's completion Future to its caller.
///
/// A popup route's result Future can complete when a pop starts. Its
/// [Route.completed] Future completes only when the reverse transition has
/// removed the overlay entries. Focus restoration follows that route-owned
/// lifecycle boundary rather than guessing a duration, which keeps Predictive
/// Back and Reduced Motion correct.
class AppRouteExitObserver extends StatefulWidget {
  const AppRouteExitObserver({
    required this.onRouteAvailable,
    required this.child,
    super.key,
  });

  final ValueChanged<ModalRoute<dynamic>> onRouteAvailable;
  final Widget child;

  @override
  State<AppRouteExitObserver> createState() => _AppRouteExitObserverState();
}

class _AppRouteExitObserverState extends State<AppRouteExitObserver> {
  ModalRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextRoute = ModalRoute.of(context);
    if (nextRoute == null || identical(_route, nextRoute)) return;
    _route = nextRoute;
    widget.onRouteAvailable(nextRoute);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
