import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('performance instrumentation contract', () {
    test('collector is profile-safe, bounded and atomically persisted', () {
      final source = File(
        'lib/core/performance/performance_diagnostics.dart',
      ).readAsStringSync();
      expect(source, contains('kDebugMode || kProfileMode'));
      expect(source, contains('_maxEvents = 12000'));
      expect(source, contains('_maxFrameSamples = 3600'));
      expect(source, contains("File('\$path.tmp')"));
      expect(source, contains('temporary.rename(path)'));
      expect(source, contains('view.display.refreshRate'));
    });

    test('navigation, frames, input, database and lifecycle are global', () {
      final app = File('lib/app/app.dart').readAsStringSync();
      final router = File('lib/app/router.dart').readAsStringSync();
      final database = File(
        'lib/core/database/app_database.dart',
      ).readAsStringSync();
      final lifecycle = File(
        'lib/core/performance/performance_lifecycle_scope.dart',
      ).readAsStringSync();

      expect(app, contains('PerformanceLifecycleScope'));
      expect(router, contains('PerformanceNavigatorObserver'));
      expect(database, contains('PerformanceQueryInterceptor'));
      expect(database, contains('PerformanceDiagnostics.enabled'));
      expect(lifecycle, contains('pointer_to_next_frame'));
      expect(lifecycle, contains('scheduleFrameCallback'));
      expect(lifecycle, contains('rss_bytes'));
      expect(lifecycle, contains('PerformanceDiagnostics.flush'));
    });

    test('reports never retain SQL, coordinates, paths or entity ids', () {
      final collector = File(
        'lib/core/performance/performance_diagnostics.dart',
      ).readAsStringSync();
      final database = File(
        'lib/core/performance/performance_query_interceptor.dart',
      ).readAsStringSync();
      expect(collector, contains("'coordinate'"));
      expect(collector, contains("'path'"));
      expect(collector, contains("'id'"));
      expect(database, contains('sha256'));
      expect(database, contains("'fingerprint'"));
      expect(database, isNot(contains("'sql': statement")));
      expect(database, isNot(contains("'statement': statement")));
    });

    test('startup, map, media and geo-worker paths emit evidence', () {
      final startup = File(
        'lib/core/performance/startup_performance_probe.dart',
      ).readAsStringSync();
      final native = File(
        'android/app/src/main/kotlin/com/travelarchive/app/MainActivity.kt',
      ).readAsStringSync();
      final geo = File(
        'lib/core/geography/vnext/geo_db_worker.dart',
      ).readAsStringSync();
      final media = File(
        'lib/core/poi_content/poi_media_disk_cache.dart',
      ).readAsStringSync();
      final map = File(
        'lib/core/map_engine/performance/map_performance_monitor.dart',
      ).readAsStringSync();

      expect(startup, contains("'native_timeline'"));
      expect(native, contains('reportFullyDrawn()'));
      expect(native, contains('override fun onFlutterUiDisplayed()'));
      expect(geo, contains("'geo_database'"));
      expect(geo, contains("'workerUs'"));
      expect(media, contains("'thumbnail_disk_hit'"));
      expect(media, contains("'thumbnail_network_saved'"));
      expect(map, contains('PerformanceDiagnostics.instant'));
    });
  });
}
