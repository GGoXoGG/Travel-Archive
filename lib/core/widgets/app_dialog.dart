import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/design/app_motion.dart';
import '../accessibility/app_focus.dart';
import '../accessibility/app_route_exit.dart';

/// Opens a Material dialog with Travel Archive's semantic motion policy.
///
/// The platform keeps ownership of focus trapping, barrier semantics, and back
/// handling; this boundary only standardizes timing and Reduced Motion.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
  TraversalEdgeBehavior? traversalEdgeBehavior,
  bool fullscreenDialog = false,
  bool? requestFocus,
  FocusNode? focusSource,
  FocusNode? initialFocus,
}) async {
  final reduceMotion = AppMotion.reduceMotionOf(context);
  final exitTransition = Completer<Future<void>>();
  final focusRestorer = AppFocusRestorer.capture(
    source: focusSource ?? FocusManager.instance.primaryFocus,
  );
  final result = await showDialog<T>(
    context: context,
    builder: (dialogContext) => AppRouteExitObserver(
      onRouteAvailable: (route) {
        if (!exitTransition.isCompleted) {
          exitTransition.complete(route.completed);
        }
      },
      child: AppModalFocusScope(
        initialFocus: initialFocus,
        child: builder(dialogContext),
      ),
    ),
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor,
    barrierLabel:
        barrierLabel ??
        MaterialLocalizations.of(context).modalBarrierDismissLabel,
    useSafeArea: useSafeArea,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    anchorPoint: anchorPoint,
    traversalEdgeBehavior:
        traversalEdgeBehavior ?? TraversalEdgeBehavior.closedLoop,
    fullscreenDialog: fullscreenDialog,
    requestFocus: requestFocus ?? true,
    animationStyle: reduceMotion
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: AppMotion.contentSwap,
            reverseDuration: AppMotion.fast,
            curve: AppMotion.standardEnterCurve,
            reverseCurve: AppMotion.standardExitCurve,
          ),
  );

  // Follow the actual reverse transition rather than a duration: motion
  // speed, Predictive Back, and Reduced Motion must not change when focus may
  // safely return to the durable source node.
  await (await exitTransition.future);
  focusRestorer.restore();
  return result;
}
