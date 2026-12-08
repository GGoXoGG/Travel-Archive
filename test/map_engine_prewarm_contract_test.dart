import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'MapLibre prewarm is intent-driven and absent from cold Home startup',
    () {
      final mainSource = File('lib/main.dart').readAsStringSync();
      final shellSource = File(
        'lib/app/bottom_nav_shell.dart',
      ).readAsStringSync();
      final globeSource = File(
        'lib/features/globe/presentation/globe_screen.dart',
      ).readAsStringSync();
      final prewarmerSource = File(
        'lib/core/map_engine/performance/map_engine_prewarmer.dart',
      ).readAsStringSync();

      expect(mainSource, isNot(contains('MapEnginePrewarmer')));
      expect(mainSource, isNot(contains('MapLibreMap.preWarm')));
      expect(shellSource, contains("reason: 'nearby_tab_selected'"));
      expect(globeSource, contains("reason: 'atlas_country_selected'"));
      expect(prewarmerSource, contains('mgl.MapLibreMap.preWarm()'));
    },
  );

  test('Nearby mounts its map before a user position exists', () {
    final screenSource = File(
      'lib/features/nearby/presentation/nearby_screen.dart',
    ).readAsStringSync();
    final mapSource = File(
      'lib/features/nearby/presentation/nearby_map_widget.dart',
    ).readAsStringSync();

    expect(screenSource, contains('userLat: pos?.latitude'));
    expect(screenSource, contains("'last_known_bootstrap'"));
    expect(mapSource, contains('center: userPoint ?? const MapGeoPoint(0, 0)'));
    expect(mapSource, contains('MapCameraIntentKind.restoreScene'));
  });
}
