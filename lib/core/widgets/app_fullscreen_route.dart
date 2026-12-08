import 'package:flutter/material.dart';

/// Central route boundary for feature-owned fullscreen workflows that do not
/// have a durable URL of their own, such as pickers and organizers.
Future<T?> showAppFullscreenRoute<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return Navigator.of(
    context,
  ).push<T>(MaterialPageRoute<T>(fullscreenDialog: true, builder: builder));
}
