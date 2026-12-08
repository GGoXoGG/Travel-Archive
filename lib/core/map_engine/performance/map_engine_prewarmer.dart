import 'package:flutter/foundation.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../performance/performance_diagnostics.dart';

/// Starts MapLibre only after the user has expressed an intent to open a map.
///
/// Keeping this out of `main()` preserves the lightweight Home/Onboarding
/// startup path. Multiple callers may safely race here; the plugin itself is
/// idempotent and this wrapper also shares the first in-flight request.
abstract final class MapEnginePrewarmer {
  static Future<void>? _request;

  static Future<void> request({required String reason}) {
    final existing = _request;
    if (existing != null) return existing;

    final span = PerformanceDiagnostics.begin('map', 'engine_prewarm');
    final stopwatch = Stopwatch()..start();
    late final Future<void> pending;
    pending = mgl.MapLibreMap.preWarm()
        .then((_) {
          stopwatch.stop();
          span.finish(
            fields: <String, Object?>{
              'reason': reason,
              'durationMs': stopwatch.elapsedMilliseconds,
              'outcome': 'ready',
            },
          );
        })
        .catchError((Object error, StackTrace stackTrace) {
          stopwatch.stop();
          if (identical(_request, pending)) _request = null;
          span.finish(
            fields: <String, Object?>{
              'reason': reason,
              'durationMs': stopwatch.elapsedMilliseconds,
              'outcome': 'failed',
            },
          );
          if (kDebugMode) {
            debugPrint('[MapPrewarm] failed reason=$reason error=$error');
          }
        });
    _request = pending;
    return pending;
  }

  @visibleForTesting
  static void resetForTest() {
    _request = null;
  }
}
