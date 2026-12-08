import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<Directory> temporaryDirectory() =>
      Directory.systemTemp.createTemp('memory_map_release_gate_test_');

  Future<void> writeExecutable(File file, String body) async {
    await file.writeAsString('#!/usr/bin/env bash\nset -euo pipefail\n$body\n');
    final result = await Process.run('chmod', <String>['+x', file.path]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
  }

  Future<void> zipFixture({
    required Directory root,
    required File output,
    required List<String> entries,
  }) async {
    final result = await Process.run('zip', <String>[
      '-q',
      output.path,
      ...entries,
    ], workingDirectory: root.path);
    expect(result.exitCode, 0, reason: result.stderr.toString());
  }

  group('release gate scripts', () {
    test(
      'release size gate fails closed for missing or invalid baselines',
      () async {
        final root = await temporaryDirectory();
        addTearDown(() => root.delete(recursive: true));
        final artifact = File('${root.path}/fixture.aab');
        await File('${root.path}/payload').writeAsString('fixture');
        await zipFixture(
          root: root,
          output: artifact,
          entries: <String>['payload'],
        );
        final missingBaseline = '${root.path}/missing-baseline';
        final invalidBaseline = File('${root.path}/invalid-baseline');
        await invalidBaseline.writeAsString('not-a-number\n');

        for (final baseline in <String>[
          missingBaseline,
          invalidBaseline.path,
        ]) {
          final result = await Process.run(
            'bash',
            <String>[
              'tool/check_release_size.sh',
              artifact.path,
              '${root.path}/size-report.txt',
            ],
            environment: <String, String>{
              ...Platform.environment,
              'PATCH5_SIZE_BASELINE_FILE': baseline,
            },
          );
          expect(result.exitCode, 1);
          expect(result.stderr.toString(), contains('release size baseline'));
        }
      },
    );

    test(
      '16 KiB gate rejects an APK/AAB native library with 4 KiB ELF loads',
      () async {
        final root = await temporaryDirectory();
        addTearDown(() => root.delete(recursive: true));
        final buildTools = Directory('${root.path}/sdk/build-tools/35.0.0');
        await buildTools.create(recursive: true);
        await writeExecutable(File('${buildTools.path}/apksigner'), 'exit 0');
        await writeExecutable(File('${buildTools.path}/zipalign'), 'exit 0');
        await writeExecutable(
          File('${buildTools.path}/aapt'),
          "printf '%s\\n' allowBackup usesCleartextTraffic dataExtractionRules networkSecurityConfig",
        );
        final readelf = File('${root.path}/readelf');
        await writeExecutable(
          readelf,
          "printf '%s\\n' '  LOAD 0x0 0x0 0x0 0x0 0x1000'",
        );

        final apkRoot = Directory('${root.path}/apk');
        final aabRoot = Directory('${root.path}/aab');
        await Directory(
          '${apkRoot.path}/lib/arm64-v8a',
        ).create(recursive: true);
        await Directory(
          '${aabRoot.path}/base/lib/arm64-v8a',
        ).create(recursive: true);
        await File(
          '${apkRoot.path}/AndroidManifest.xml',
        ).writeAsString('manifest');
        await File(
          '${apkRoot.path}/lib/arm64-v8a/libfixture.so',
        ).writeAsString('ELF');
        await File(
          '${aabRoot.path}/base/lib/arm64-v8a/libfixture.so',
        ).writeAsString('ELF');
        final apk = File('${root.path}/release.apk');
        final aab = File('${root.path}/release.aab');
        await zipFixture(
          root: apkRoot,
          output: apk,
          entries: <String>[
            'AndroidManifest.xml',
            'lib/arm64-v8a/libfixture.so',
          ],
        );
        await zipFixture(
          root: aabRoot,
          output: aab,
          entries: <String>['base/lib/arm64-v8a/libfixture.so'],
        );

        final result = await Process.run(
          'bash',
          <String>[
            'tool/inspect_patch6_release_artifacts.sh',
            apk.path,
            aab.path,
          ],
          environment: <String, String>{
            ...Platform.environment,
            'ANDROID_HOME': '${root.path}/sdk',
            'READELF': readelf.path,
          },
        );
        expect(result.exitCode, 1);
        expect(result.stderr.toString(), contains('16 KiB incompatible ELF'));
      },
    );
  });
}
