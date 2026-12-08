import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release geography uses VNext asset packs and no legacy ref database', () {
    final settings = File('android/settings.gradle.kts').readAsStringSync();
    final appGradle = File('android/app/build.gradle.kts').readAsStringSync();
    final appDelegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();

    expect(Directory('bundled_ref_db').existsSync(), isFalse);
    expect(File('assets/ref.db').existsSync(), isFalse);
    expect(settings, contains('include(":geo_seed")'));
    for (final locale in const [
      'tr',
      'de',
      'fr',
      'es',
      'it',
      'ru',
      'ja',
      'zh',
      'ko',
      'pt',
    ]) {
      expect(settings, contains('include(":geo_locale_$locale")'));
      expect(appGradle, contains('":geo_locale_$locale"'));
      expect(
        appGradle,
        contains(
          'geo_locale_$locale/src/main/assets/geo_locale_${locale}_manifest.json',
        ),
      );
      expect(
        File('android/geo_locale_$locale/build.gradle.kts').readAsStringSync(),
        contains('deliveryType.set("install-time")'),
      );
    }
    expect(
      File('android/geo_seed/build.gradle.kts').readAsStringSync(),
      contains('deliveryType.set("install-time")'),
    );
    for (final locale in const ['ja', 'ko', 'zh']) {
      expect(settings, contains('include(":cjk_font_$locale")'));
      expect(appGradle, contains('":cjk_font_$locale"'));
      expect(
        File('android/cjk_font_$locale/build.gradle.kts').readAsStringSync(),
        contains('deliveryType.set("on-demand")'),
      );
    }
    expect(appGradle, contains('geo_seed/src/main/assets/geo_core.db'));
    expect(appGradle, contains('geo_seed/src/main/assets/geo_locale_en.db'));
    expect(
      appGradle,
      contains('geo_seed/src/main/assets/geo_seed_manifest.json'),
    );
    expect(appGradle, isNot(contains('ref.db')));
    expect(appDelegate, contains('com.travelarchive.app/geo_packages'));
    expect(appDelegate, contains('com.travelarchive.app/cjk_fonts'));
    expect(appDelegate, contains('GeoVNext'));
    expect(Directory('ios/Runner/GeoVNext').existsSync(), isTrue);
    expect(File('tool/prepare_vnext_release_catalog.py').existsSync(), isTrue);
    expect(appDelegate, isNot(contains('prepareBundledRefDb')));
  });

  test('release trusts only system CAs while debug may trust user CAs', () {
    final releasePolicy = File(
      'android/app/src/main/res/xml/network_security_config.xml',
    ).readAsStringSync();
    final debugPolicy = File(
      'android/app/src/debug/res/xml/network_security_config.xml',
    ).readAsStringSync();

    expect(releasePolicy, contains('certificates src="system"'));
    expect(releasePolicy, isNot(contains('certificates src="user"')));
    expect(debugPolicy, contains('certificates src="system"'));
    expect(debugPolicy, contains('certificates src="user"'));
    expect(debugPolicy, contains('cleartextTrafficPermitted="false"'));
  });
}
