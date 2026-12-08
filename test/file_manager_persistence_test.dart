import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/utils/file_manager.dart';

void main() {
  late Directory root;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('memory-media-finalize-');
  });
  tearDown(() => root.delete(recursive: true));
  test(
    'publication waits for writer completion and preserves large file bytes',
    () async {
      final gate = Completer<void>();
      final started = Completer<void>();
      final bytes = Uint8List(8 * 1024 * 1024)..[0] = 31;
      bytes[bytes.length - 1] = 97;
      final target = File('${root.path}/large.jpg');
      var completed = false;
      final pending =
          FileManager.persistStagedFile(
            target.path,
            write: (staging) async {
              await staging.writeAsBytes(bytes);
              started.complete();
              await gate.future;
              return true;
            },
          ).then((path) {
            completed = true;
            return path;
          });
      await started.future;
      expect(completed, isFalse);
      expect(await target.exists(), isFalse);
      gate.complete();
      expect(await pending, target.path);
      expect(await target.readAsBytes(), bytes);
      expect(await root.list().length, 1);
    },
  );
  test(
    'partial copy/disk-full error removes staging and allows retry',
    () async {
      final target = File('${root.path}/photo.jpg');
      await expectLater(
        FileManager.persistStagedFile(
          target.path,
          write: (staging) async {
            await staging.writeAsString('partial');
            throw const FileSystemException(
              'No space left on device',
              '',
              OSError('ENOSPC', 28),
            );
          },
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(await root.list().length, 0);
      await FileManager.persistStagedFile(
        target.path,
        write: (staging) async {
          await staging.writeAsString('complete');
          return true;
        },
      );
      expect(await target.readAsString(), 'complete');
    },
  );
  test(
    'optional thumbnail null and throwing encoder clean partial output',
    () async {
      final path = '${root.path}/thumb.jpg';
      expect(
        await FileManager.persistStagedFile(
          path,
          write: (staging) async {
            await staging.writeAsString('partial');
            return false;
          },
        ),
        isNull,
      );
      expect(await root.list().length, 0);
      await expectLater(
        FileManager.persistStagedFile(
          path,
          write: (staging) async {
            await staging.writeAsString('partial');
            throw StateError('encoder failed');
          },
        ),
        throwsStateError,
      );
      expect(await root.list().length, 0);
    },
  );
  test(
    'failed atomic rename preserves existing destination and cleans staging',
    () async {
      final target = Directory('${root.path}/occupied.jpg');
      await target.create();
      final existing = File('${target.path}/retained');
      await existing.writeAsString('keep');
      await expectLater(
        FileManager.persistStagedFile(
          target.path,
          write: (staging) async {
            await staging.writeAsString('new');
            return true;
          },
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(await existing.readAsString(), 'keep');
      expect(await root.list().length, 1);
    },
  );
  test(
    'writer success without a file cannot publish an empty reference',
    () async {
      await expectLater(
        FileManager.persistStagedFile(
          '${root.path}/missing.jpg',
          write: (_) async => true,
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(await root.list().length, 0);
    },
  );
}
