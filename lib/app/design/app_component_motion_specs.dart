import 'package:flutter/foundation.dart';

/// Reviewed feature choreography that intentionally does not use a generic
/// route/component duration. Keeping these values named here makes bespoke
/// motion auditable without flattening every interaction into one speed.
@immutable
abstract final class AppComponentMotionSpecs {
  static const Duration premiumLockClose = Duration(milliseconds: 580);
  static const Duration premiumLockOpen = Duration(milliseconds: 440);
  static const Duration premiumLockError = Duration(milliseconds: 300);

  static const Duration mapPreviewInitial = Duration(milliseconds: 190);
  static const Duration mapPreviewReappear = Duration(milliseconds: 160);
  static const Duration mapPreviewDismiss = Duration(milliseconds: 90);
  static const Duration mapPreviewGestureHide = Duration(milliseconds: 75);
  static const Duration mapSelectionDismiss = mapPreviewInitial;
}
