import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/device_storage_space_probe.dart';

void main() {
  group('DeviceStorageSpaceProbe', () {
    test(
      'mobile platforms use the native reader without spawning a process',
      () async {
        var processCalls = 0;
        final probe = DeviceStorageSpaceProbe(
          operatingSystem: 'android',
          nativeReader: () async => 123456,
          processRunner: (executable, arguments) async {
            processCalls += 1;
            return ProcessResult(1, 0, '', '');
          },
        );

        expect(
          await probe.availableBytes(Directory('/data/user/0/app')),
          123456,
        );
        expect(processCalls, 0);
      },
    );

    test('POSIX df output is parsed in 1024-byte blocks', () async {
      final probe = DeviceStorageSpaceProbe(
        operatingSystem: 'linux',
        processRunner: (executable, arguments) async => ProcessResult(
          1,
          0,
          'Filesystem 1024-blocks Used Available Capacity Mounted on\n'
              '/dev/test 1000 250 750 25% /tmp\n',
          '',
        ),
        nativeReader: () async => null,
      );

      expect(await probe.availableBytes(Directory('/tmp')), 750 * 1024);
    });

    test('Windows uses DriveInfo through PowerShell', () async {
      String? executable;
      List<String>? arguments;
      final probe = DeviceStorageSpaceProbe(
        operatingSystem: 'windows',
        processRunner: (value, values) async {
          executable = value;
          arguments = values;
          return ProcessResult(1, 0, '987654321', '');
        },
        nativeReader: () async => null,
      );

      expect(
        await probe.availableBytes(Directory(r'C:\Users\test\backup')),
        987654321,
      );
      expect(executable, 'powershell');
      expect(arguments, contains('-NonInteractive'));
      expect(arguments!.last, contains('DriveInfo'));
    });

    test('probe failures return null instead of guessing capacity', () async {
      final probe = DeviceStorageSpaceProbe(
        operatingSystem: 'linux',
        processRunner: (executable, arguments) async {
          throw ProcessException('df', const <String>[], 'injected failure', 1);
        },
        nativeReader: () async => null,
      );

      expect(await probe.availableBytes(Directory('/tmp')), isNull);
    });
  });
}
