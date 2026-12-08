import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('startup performance contract', () {
    test('Android startup clock spans Application, Activity and Flutter UI', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      final activity = File(
        'android/app/src/main/kotlin/com/travelarchive/app/MainActivity.kt',
      ).readAsStringSync();
      final application = File(
        'android/app/src/main/kotlin/com/travelarchive/app/TravelArchiveApplication.kt',
      ).readAsStringSync();

      expect(manifest, contains('android:name=".TravelArchiveApplication"'));
      expect(application, contains('application_attach_base_context'));
      expect(application, contains('application_on_create_begin'));
      expect(application, contains('Process.getStartElapsedRealtime()'));
      expect(activity, contains('activity_on_create_begin'));
      expect(activity, contains('configure_flutter_engine_begin'));
      expect(activity, contains('configure_flutter_engine_plugins_registered'));
      expect(activity, contains('override fun onFlutterUiDisplayed()'));
      expect(activity, contains('flutter_ui_displayed'));
      expect(activity, contains('FIRST_USEFUL_HOME_METHOD'));
      expect(activity, contains('super.onFlutterUiDisplayed()'));
    });

    test(
      'Home cold start does not eagerly initialize WebView or asset packs',
      () {
        final activity = File(
          'android/app/src/main/kotlin/com/travelarchive/app/MainActivity.kt',
        ).readAsStringSync();
        final globe = File(
          'lib/features/globe/presentation/globe3d_screen.dart',
        ).readAsStringSync();

        final onCreateStart = activity.indexOf('override fun onCreate');
        final configureStart = activity.indexOf(
          'override fun configureFlutterEngine',
        );
        expect(onCreateStart, isNonNegative);
        expect(configureStart, greaterThan(onCreateStart));
        final onCreateBody = activity.substring(onCreateStart, configureStart);
        expect(
          onCreateBody,
          isNot(contains('WebView.setWebContentsDebuggingEnabled')),
        );
        expect(activity, contains('ENABLE_WEBVIEW_DEBUGGING_METHOD'));
        expect(activity, contains('AssetPackManager by lazy'));
        expect(globe, isNot(contains('_prewarmTimer')));
        expect(globe, isNot(contains('_prewarmRequested')));
        expect(globe, isNot(contains('Duration(milliseconds: 250)')));
      },
    );

    test('operation marker is durable before the journal insert', () {
      final operationStore = File(
        'lib/core/operations/patch5_operation_store.dart',
      ).readAsStringSync();
      final activity = File(
        'android/app/src/main/kotlin/com/travelarchive/app/MainActivity.kt',
      ).readAsStringSync();
      final mainSource = File('lib/main.dart').readAsStringSync();

      final markerIndex = operationStore.indexOf(
        'await OperationRecoveryMarker.markRequired();',
      );
      final insertIndex = operationStore.indexOf(
        'INSERT INTO patch5_operation_journal',
      );
      expect(markerIndex, isNonNegative);
      expect(insertIndex, isNonNegative);
      expect(markerIndex, lessThan(insertIndex));
      expect(activity, contains('.commit()'));
      expect(mainSource, contains('db_recovery_probe_skipped_clean'));
      expect(mainSource, contains('!operationMarkerProtocolReady'));
    });

    test('Dart first-frame path contains no eager geographic activation', () {
      final source = File('lib/main.dart').readAsStringSync();
      final mainStart = source.indexOf('void main()');
      final runAppIndex = source.indexOf('runApp(', mainStart);
      expect(mainStart, isNonNegative);
      expect(runAppIndex, greaterThan(mainStart));
      final preRunApp = source.substring(mainStart, runAppIndex);

      for (final forbidden in <String>[
        'MapLibre',
        'Globe3D',
        'Wikimedia',
        'Geolocator',
        'activateGeoPackage',
      ]) {
        expect(preRunApp, isNot(contains(forbidden)));
      }
      expect(source, contains('first_flutter_frame_callback'));
      expect(source, contains('deferred_startup_complete'));
      final home = File(
        'lib/features/home/presentation/home_screen.dart',
      ).readAsStringSync();
      expect(home, contains('WidgetsBinding.instance.endOfFrame'));
      expect(home, contains('StartupPerformanceProbe.reportFirstUsefulHome()'));
    });

    test('motion diagnostics use the physical display refresh rate', () {
      final source = File(
        'lib/core/performance/motion_performance_monitor.dart',
      ).readAsStringSync();
      expect(source, contains('view.display.refreshRate'));
      expect(source, contains('targetHz: widget.targetHz ?? displayHz'));
    });
  });
}
