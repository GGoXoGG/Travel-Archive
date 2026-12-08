import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String read(String path) => File(path).readAsStringSync();

  group('Patch 6 security contract', () {
    test('release manifest explicitly disables system data extraction', () {
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      final backupRules = read('android/app/src/main/res/xml/backup_rules.xml');
      final extractionRules = read(
        'android/app/src/main/res/xml/data_extraction_rules.xml',
      );
      final networkConfig = read(
        'android/app/src/main/res/xml/network_security_config.xml',
      );

      expect(manifest, contains('android:allowBackup="false"'));
      expect(
        manifest,
        contains('android:fullBackupContent="@xml/backup_rules"'),
      );
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );
      expect(
        manifest,
        contains(
          'android:networkSecurityConfig="@xml/network_security_config"',
        ),
      );
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      for (final rules in [backupRules, extractionRules]) {
        expect(rules, contains('<exclude domain="database" path="." />'));
        expect(rules, contains('<exclude domain="file" path="." />'));
        expect(rules, contains('<exclude domain="sharedpref" path="." />'));
        expect(rules, contains('<exclude domain="external" path="." />'));
        expect(rules, contains('<exclude domain="root" path="." />'));
      }
      expect(networkConfig, contains('cleartextTrafficPermitted="false"'));
    });

    test(
      'release keeps foreground location plugin without background permissions',
      () {
        final manifest = read('android/app/src/main/AndroidManifest.xml');

        expect(manifest, isNot(contains('GeolocatorLocationService')));
        expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
        expect(manifest, isNot(contains('FOREGROUND_SERVICE')));
      },
    );

    test(
      'Globe is local-only with a fail-closed bridge and navigation policy',
      () {
        final screen = read(
          'lib/features/globe/presentation/globe3d_screen.dart',
        );
        final bridge = read(
          'lib/features/globe/application/globe_bridge_contract.dart',
        );
        final html = read('assets/globe/index.html');

        expect(
          screen,
          contains('allowFileAccessFromFileURLs: !useAndroidAssetLoader'),
        );
        expect(screen, contains('allowUniversalAccessFromFileURLs: false'));
        expect(screen, contains('allowFileAccess: !useAndroidAssetLoader'));
        expect(screen, contains('allowContentAccess: false'));
        expect(screen, contains('MIXED_CONTENT_NEVER_ALLOW'));
        expect(screen, contains('safeBrowsingEnabled: true'));
        expect(screen, contains('webViewAssetLoader: useAndroidAssetLoader'));
        expect(screen, contains('WebViewAssetLoader('));
        expect(
          screen,
          contains('AssetsPathHandler(path: _globeAssetLoaderAssetPath)'),
        );
        expect(screen, contains('NavigationActionPolicy.CANCEL'));
        expect(screen, contains('PermissionResponseAction.DENY'));
        expect(
          screen,
          contains('onCreateWindow: (ctrl, action) async => false'),
        );
        expect(bridge, contains('maxCommandBytes = 4 * 1024'));
        expect(bridge, contains('maxEventsPerSecond = 20'));
        for (final key in ['version', 'session', 'type', 'payload']) {
          expect(bridge, contains("'$key'"));
        }
        expect(bridge, contains('expectedType.wireName'));
        // Atlas fetches only packaged same-origin JSON through the Android
        // asset loader; external navigation remains denied by the WebView.
        expect(html, contains("connect-src 'self'"));
        expect(html, contains('setBridgeSession'));
      },
    );

    test('release WebView debugging and credential diagnostics are closed', () {
      final activity = read(
        'android/app/src/main/kotlin/com/travelarchive/app/MainActivity.kt',
      );
      final sanitizer = read('lib/core/services/provider_log_sanitizer.dart');

      expect(
        activity,
        contains('WebView.setWebContentsDebuggingEnabled(debuggable)'),
      );
      expect(activity, contains('ApplicationInfo.FLAG_DEBUGGABLE'));
      expect(sanitizer, contains('redactedValue'));
      expect(sanitizer, contains('_sensitiveQueryNames'));
    });

    test('encrypted backup stays outside the Patch 3 restore authority', () {
      final container = read(
        'lib/core/services/encrypted_backup_container.dart',
      );
      final service = read('lib/core/services/backup_service.dart');

      expect(container, contains('class EncryptedBackupContainer'));
      expect(container, contains('Argon2id'));
      expect(container, contains('AesGcm.with256bits'));
      expect(container, contains('authenticated terminal record'));
      expect(container, contains('cleanupStagedDecryptions'));
      expect(service, contains('exportEncryptedBackup'));
      expect(service, contains('cleanupStagedDecryptions'));
      expect(container, isNot(contains('ZipCrypto')));
    });

    test('release signing, R8, and registrant filtering are fail-closed', () {
      final gradle = read('android/app/build.gradle.kts');

      expect(gradle, contains('Release signing is required.'));
      expect(
        gradle,
        contains(
          'releaseBuildRequested && !hasReleaseKeystore && !localReleaseBuild',
        ),
      );
      expect(gradle, contains('applicationIdSuffix = ".localrelease'));
      expect(
        gradle,
        contains('signingConfig = signingConfigs.getByName("debug")'),
      );
      expect(gradle, contains('isMinifyEnabled = true'));
      expect(gradle, contains('isShrinkResources = true'));
      expect(gradle, contains('prepareReleasePluginRegistrant'));
      expect(
        gradle,
        contains('setSource(files(releaseSources, releaseRegistrant))'),
      );
      expect(gradle, isNot(contains('generatedPluginRegistrant.writeText')));
    });

    test('production log policy is centralized and release-safe', () {
      final diagnostics = read('lib/core/services/provider_log_sanitizer.dart');
      final main = read('lib/main.dart');

      expect(diagnostics, contains('installFlutterLogPolicy'));
      expect(
        diagnostics,
        contains('if (!kDebugMode || message == null) return'),
      );
      expect(main, contains('PrivacyDiagnostics.installFlutterLogPolicy()'));
      expect(main, isNot(contains('exceptionAsString()')));
      expect(main, isNot(contains('debugPrintStack')));
    });
  });
}
