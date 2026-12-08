import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'performance_diagnostics.dart';

/// Crosses the Dart/native clock boundary only in diagnostic builds.
///
/// Android owns the process/activity/Flutter-UI timestamps while Dart owns the
/// main -> runApp -> first useful content stopwatch. A single early anchor lets
/// device captures correlate the two without adding production log volume.
class StartupPerformanceProbe {
  StartupPerformanceProbe._();

  static const MethodChannel _channel = MethodChannel('memory_map/performance');

  static bool get enabled => kDebugMode || kProfileMode;

  static Future<void> mark(String name, {int? dartElapsedMs}) async {
    if (!enabled) return;
    try {
      await _channel.invokeMethod<void>('startupMark', <String, Object?>{
        'name': name,
        'dartElapsedMs': ?dartElapsedMs,
      });
    } on MissingPluginException {
      // Non-Android platforms do not implement the native startup channel.
    } on PlatformException catch (error) {
      debugPrint('StartupPerformanceProbe mark failed code=${error.code}');
    }
  }

  static Future<Map<String, Object?>?> nativeTimeline() async {
    if (!enabled) return null;
    try {
      final value = await _channel.invokeMapMethod<String, Object?>(
        'startupTimeline',
      );
      return value == null ? null : Map<String, Object?>.from(value);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      debugPrint('StartupPerformanceProbe timeline failed code=${error.code}');
      return null;
    }
  }

  /// Records the first useful Home frame on Android's elapsed-realtime clock.
  /// This intentionally runs in release without Dart logging. FlutterActivity
  /// keeps its normal first-UI/fully-drawn behavior as a separate platform
  /// signal.
  static Future<void> reportFirstUsefulHome() async {
    try {
      await _channel.invokeMethod<void>('firstUsefulHome');
      final timeline = await nativeTimeline();
      if (timeline != null) {
        PerformanceDiagnostics.instant(
          'startup',
          'native_timeline',
          fields: <String, Object?>{
            for (final entry in timeline.entries)
              if (entry.key.endsWith('ProcessMs') ||
                  entry.key == 'forkRequestToProcessStartMs' ||
                  entry.key == 'snapshotProcessMs')
                entry.key: entry.value,
          },
        );
      }
    } on MissingPluginException {
      // Non-Android platforms have no Android TTFD signal.
    } on PlatformException catch (error) {
      if (enabled) {
        debugPrint(
          'StartupPerformanceProbe first useful Home failed code=${error.code}',
        );
      }
    }
  }
}
