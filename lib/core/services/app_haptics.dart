import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Semantic haptic policy for Travel Archive.
///
/// Haptics reinforce discrete user decisions. They are deliberately not tied
/// to animation frames, scrolling, or repeated drag updates.
enum AppHapticEvent {
  selection,
  confirmation,
  saveCommitted,
  warning,
  destructiveConfirmation,
  undo,
  invalidAction,
  longPress,
  dragThreshold,
  sheetDetent,
  markerSelection,
  clusterExpansion,
  statusToggle,
  operationFailed,
}

typedef AppHapticPerformer = Future<void> Function(AppHapticEvent event);

abstract final class AppHaptics {
  static AppHapticPerformer _performer = _performOnPlatform;

  /// Flutter delegates each call to the platform feedback service. Android and
  /// iOS therefore retain ownership of user/system feedback settings, while
  /// unsupported platforms safely resolve without requiring feature code to
  /// branch.
  static Future<void> perform(AppHapticEvent event) async {
    try {
      await _performer(event);
    } on MissingPluginException {
      // Desktop/test platforms can intentionally have no haptic channel.
    } on PlatformException {
      // Platform feedback is best-effort and must never block navigation.
    }
  }

  static Future<void> selection() => perform(AppHapticEvent.selection);

  static Future<void> confirm() => perform(AppHapticEvent.confirmation);

  /// Only call after the operation's typed result confirms persistence.
  static Future<void> success() => perform(AppHapticEvent.saveCommitted);

  static Future<void> warning() => perform(AppHapticEvent.warning);

  static Future<void> destructive() =>
      perform(AppHapticEvent.destructiveConfirmation);

  static Future<void> undo() => perform(AppHapticEvent.undo);

  static Future<void> invalidAction() => perform(AppHapticEvent.invalidAction);

  static Future<void> longPress() => perform(AppHapticEvent.longPress);

  static Future<void> dragThreshold() => perform(AppHapticEvent.dragThreshold);

  static Future<void> sheetDetent() => perform(AppHapticEvent.sheetDetent);

  static Future<void> markerSelection() =>
      perform(AppHapticEvent.markerSelection);

  static Future<void> clusterExpansion() =>
      perform(AppHapticEvent.clusterExpansion);

  static Future<void> statusToggle() => perform(AppHapticEvent.statusToggle);

  static Future<void> operationFailed() =>
      perform(AppHapticEvent.operationFailed);

  @visibleForTesting
  static void debugOverridePerformer(AppHapticPerformer? performer) {
    _performer = performer ?? _performOnPlatform;
  }

  static Future<void> _performOnPlatform(AppHapticEvent event) {
    return switch (event) {
      AppHapticEvent.selection ||
      AppHapticEvent.undo ||
      AppHapticEvent.dragThreshold ||
      AppHapticEvent.sheetDetent ||
      AppHapticEvent.markerSelection ||
      AppHapticEvent.clusterExpansion ||
      AppHapticEvent.statusToggle => HapticFeedback.selectionClick(),
      AppHapticEvent.confirmation ||
      AppHapticEvent.invalidAction => HapticFeedback.lightImpact(),
      AppHapticEvent.saveCommitted ||
      AppHapticEvent.warning ||
      AppHapticEvent.longPress ||
      AppHapticEvent.operationFailed => HapticFeedback.mediumImpact(),
      AppHapticEvent.destructiveConfirmation => HapticFeedback.heavyImpact(),
    };
  }
}
