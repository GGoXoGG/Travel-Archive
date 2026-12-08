import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/design/app_motion.dart';
import '../accessibility/app_focus.dart';
import '../accessibility/app_route_exit.dart';

Future<T?> showAppModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? barrierLabel,
  bool isScrollControlled = false,
  double scrollControlDisabledMaxHeightRatio = 9 / 16,
  bool useRootNavigator = false,
  bool isDismissible = true,
  bool enableDrag = true,
  // Route-level handles reserve a separate Material surface above the caller's
  // content. Most sheets own a single editorial surface instead, so the
  // default stays seamless; sheets that need the system handle opt in.
  bool showDragHandle = false,
  bool useSafeArea = true,
  Color? backgroundColor,
  Color? barrierColor,
  double? elevation,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  RouteSettings? routeSettings,
  AnimationController? transitionAnimationController,
  Offset? anchorPoint,
  bool? requestFocus,
  FocusNode? focusSource,
  FocusNode? initialFocus,
}) async {
  final exitTransition = Completer<Future<void>>();
  final focusRestorer = AppFocusRestorer.capture(
    source: focusSource ?? FocusManager.instance.primaryFocus,
  );
  final result = await showModalBottomSheet<T>(
    context: context,
    builder: (sheetContext) => AppRouteExitObserver(
      onRouteAvailable: (route) {
        if (!exitTransition.isCompleted) {
          exitTransition.complete(route.completed);
        }
      },
      child: AppModalFocusScope(
        initialFocus: initialFocus,
        child: builder(sheetContext),
      ),
    ),
    barrierLabel:
        barrierLabel ??
        MaterialLocalizations.of(context).modalBarrierDismissLabel,
    isScrollControlled: isScrollControlled,
    scrollControlDisabledMaxHeightRatio: scrollControlDisabledMaxHeightRatio,
    useRootNavigator: useRootNavigator,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: showDragHandle,
    useSafeArea: useSafeArea,
    backgroundColor: backgroundColor,
    barrierColor: barrierColor,
    elevation: elevation,
    shape: shape,
    clipBehavior: clipBehavior,
    constraints: constraints,
    routeSettings: routeSettings,
    transitionAnimationController: transitionAnimationController,
    anchorPoint: anchorPoint,
    requestFocus: requestFocus ?? true,
    sheetAnimationStyle: AppMotion.sheetAnimationStyleOf(context),
  );

  // Navigator completes a popup route's Future when pop begins, not after
  // its reverse transition has removed the overlay. Follow the route status
  // rather than using a duration, which would race Predictive Back and make
  // accessibility behavior depend on the active motion preference.
  await (await exitTransition.future);
  focusRestorer.restore();
  return result;
}

/// Waits for a modal sheet's reverse transition to relinquish its overlay.
///
/// Use this after calling [Navigator.pop] directly from inside a sheet and
/// before replacing it with another route. Prefer awaiting
/// [showAppModalBottomSheet] where possible.
Future<void> settleAppModalBottomSheetExit() =>
    WidgetsBinding.instance.endOfFrame;
