import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'release Java compilation filters the dev-only integration_test registrant in build output',
    () {
      final buildScript = File(
        'android/app/build.gradle.kts',
      ).readAsStringSync();

      expect(buildScript, contains('prepareReleasePluginRegistrant'));
      expect(buildScript, contains('compileReleaseJavaWithJavac'));
      expect(buildScript, contains('integrationTestRegistration'));
      expect(
        buildScript,
        contains('dev\\.flutter\\.plugins\\.integration_test'),
      );
      expect(buildScript, contains('filteredReleasePluginRegistrant'));
      expect(
        buildScript,
        contains('setSource(files(releaseSources, releaseRegistrant))'),
      );
      expect(
        buildScript,
        isNot(contains('generatedPluginRegistrant.writeText')),
      );
    },
  );

  test(
    'iOS release uses CocoaPods and retains the generated Xcode package',
    () {
      final project = File(
        'ios/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();
      final scheme = File(
        'ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme',
      ).readAsStringSync();
      final podfile = File('ios/Podfile').readAsStringSync();
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final workflow = File('.github/workflows/quality.yml').readAsStringSync();

      expect(project, contains('FlutterGeneratedPluginSwiftPackage'));
      expect(project, contains('XCLocalSwiftPackageReference'));
      expect(project, contains('XCSwiftPackageProductDependency'));
      expect(
        project,
        contains(
          'Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage',
        ),
      );
      expect(scheme, contains('Run Prepare Flutter Framework Script'));
      expect(scheme, contains('xcode_backend.sh&quot; prepare'));
      expect(podfile, contains("platform :ios, '15.0'"));
      expect(podfile, contains('flutter_install_all_ios_pods'));
      expect(podfile, contains('BYPASS_PERMISSION_LOCATION_ALWAYS=1'));
      expect(pubspec, contains('enable-swift-package-manager: false'));
      expect(workflow, contains('flutter build ios --release --no-codesign'));
    },
  );

  test('iOS app target declares its direct disk-space privacy reason', () {
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    final manifest = File(
      'ios/Runner/PrivacyInfo.xcprivacy',
    ).readAsStringSync();

    expect(project, contains('PrivacyInfo.xcprivacy in Resources'));
    expect(manifest, contains('<key>NSPrivacyTracking</key>'));
    expect(manifest, contains('<false/>'));
    expect(manifest, contains('NSPrivacyAccessedAPICategoryDiskSpace'));
    expect(manifest, contains('<string>E174.1</string>'));
  });
}
