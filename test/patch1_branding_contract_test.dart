import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app package identities use Travel Archive', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, startsWith('name: travel_archive\n'));

    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('namespace = "com.travelarchive.app"'));
    expect(gradle, contains('applicationId = "com.travelarchive.app"'));

    final mainActivity = File(
      'android/app/src/main/kotlin/com/travelarchive/app/MainActivity.kt',
    ).readAsStringSync();
    expect(mainActivity, startsWith('package com.travelarchive.app'));

    final iosProject = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    expect(
      iosProject,
      contains('PRODUCT_BUNDLE_IDENTIFIER = app.travelarchive.ios;'),
    );
  });

  test(
    'Android exposes the Travel Archive label and adaptive launcher resources',
    () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android:label="@string/app_name"'));
      expect(manifest, contains('android:icon="@mipmap/ic_memory_map"'));
      expect(manifest, contains('android:roundIcon="@mipmap/ic_memory_map"'));
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(
        gradle,
        contains('resValue("string", "app_name", "Travel Archive")'),
      );

      final adaptive = File(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_memory_map.xml',
      ).readAsStringSync();
      expect(adaptive, contains('<adaptive-icon'));
      expect(adaptive, contains('<foreground'));
      expect(adaptive, contains('<monochrome'));

      for (final path in const [
        'android/app/src/main/res/mipmap-anydpi/ic_memory_map.xml',
        'android/app/src/main/res/drawable/ic_memory_map_foreground.xml',
        'android/app/src/main/res/drawable/ic_memory_map_monochrome.xml',
        'android/app/src/main/res/values/memory_map_brand.xml',
      ]) {
        expect(
          File(path).existsSync(),
          isTrue,
          reason: 'Eksik Android kaynağı: $path',
        );
      }
    },
  );

  test('user-visible web and desktop product names use Travel Archive', () {
    expect(
      File('web/manifest.json').readAsStringSync(),
      contains('"name": "Travel Archive"'),
    );
    expect(
      File('web/index.html').readAsStringSync(),
      contains('<title>Travel Archive</title>'),
    );
    expect(
      File('linux/runner/my_application.cc').readAsStringSync(),
      contains('"Travel Archive"'),
    );
    expect(
      File('windows/runner/Runner.rc').readAsStringSync(),
      contains('"ProductName", "Travel Archive"'),
    );
  });
}
