import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/home/application/backup_file_handoff.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('backup_handoff_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test(
    'streams and atomically publishes the selected backup destination',
    () async {
      final source = File('${tempDir.path}/source.mmbak');
      final destination = File('${tempDir.path}/cloud/backup.mmbak');
      final bytes = List<int>.generate(256 * 1024, (index) => index % 251);
      await source.writeAsBytes(bytes, flush: true);

      final result = await persistBackupFileAtomically(
        source: source,
        destination: destination,
      );

      expect(result.path, destination.path);
      expect(await destination.readAsBytes(), bytes);
      expect(await source.readAsBytes(), bytes);
      expect(
        destination.parent.listSync().where(
          (entry) =>
              entry.path.contains('.part-') ||
              entry.path.contains('.previous-'),
        ),
        isEmpty,
      );
    },
  );

  test(
    'replaces an existing destination only after the new copy is complete',
    () async {
      final source = File('${tempDir.path}/source.mmbak');
      final destination = File('${tempDir.path}/backup.mmbak');
      await source.writeAsString('new encrypted backup', flush: true);
      await destination.writeAsString('old backup', flush: true);

      await persistBackupFileAtomically(
        source: source,
        destination: destination,
      );

      expect(await destination.readAsString(), 'new encrypted backup');
      expect(
        tempDir.listSync().where(
          (entry) =>
              entry.path.contains('.part-') ||
              entry.path.contains('.previous-'),
        ),
        isEmpty,
      );
    },
  );

  test('same source and destination is a safe no-op', () async {
    final file = File('${tempDir.path}/backup.mmbak');
    await file.writeAsString('keep me', flush: true);

    final result = await persistBackupFileAtomically(
      source: file,
      destination: file,
    );

    expect(result.path, file.path);
    expect(await file.readAsString(), 'keep me');
  });

  test(
    'Android Files handoff uses the document-save platform channel',
    () async {
      const channel = MethodChannel('com.travelarchive.app/backup_files');
      final source = File('${tempDir.path}/memory_map_backup.mmbak');
      await source.writeAsString('encrypted backup', flush: true);
      MethodCall? captured;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            captured = call;
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final saved = await saveBackupToAndroidFiles(
        source: source,
        displayName: 'Anılarım.mmbak',
      );

      expect(saved, isTrue);
      expect(captured?.method, 'saveBackupToFiles');
      expect(captured?.arguments, <String, Object?>{
        'sourcePath': source.path,
        'displayName': 'Anılarım.mmbak',
        'mimeType': 'application/octet-stream',
      });
    },
  );
}
