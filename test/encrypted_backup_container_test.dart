import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/encrypted_backup_container.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';

void main() {
  Future<File> sourceFixture(Directory directory) async {
    final file = File('${directory.path}/backup.zip');
    final bytes = List<int>.generate(EncryptedBackupContainer.chunkBytes + 97, (
      index,
    ) {
      return index % 251;
    });
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  test(
    'encrypts and decrypts a multi-chunk ZIP without plaintext output',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'mmbak_roundtrip_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final source = await sourceFixture(directory);
      final container = EncryptedBackupContainer();

      final encrypted = await container.encryptZip(
        sourceZip: source,
        destinationDirectory: directory,
        password: 'Türkçe parola 123!',
      );
      expect(encrypted.filePath, endsWith(EncryptedBackupContainer.extension));
      expect(File(encrypted.filePath!).existsSync(), isTrue);
      expect(File('${encrypted.filePath!}.part').existsSync(), isFalse);
      expect(
        await File(encrypted.filePath!).length(),
        EncryptedBackupContainer.estimatedEncryptedLength(
          await source.length(),
        ),
      );

      final staging = Directory('${directory.path}/staging');
      final decrypted = await container.decryptToStagedZip(
        encryptedFile: File(encrypted.filePath!),
        stagingDirectory: staging,
        password: 'Türkçe parola 123!',
      );
      expect(
        await File(decrypted.filePath!).readAsBytes(),
        await source.readAsBytes(),
      );
      expect(File('${decrypted.filePath!}.part').existsSync(), isFalse);
    },
  );

  test(
    'progress observer failure cannot invalidate encrypted output',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'mmbak_progress_observer_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final source = await sourceFixture(directory);

      final result = await EncryptedBackupContainer().encryptZip(
        sourceZip: source,
        destinationDirectory: directory,
        password: 'progress observer password',
        onProgress: (stage, progress) {
          throw StateError('disposed progress observer');
        },
      );

      expect(result.cancelled, isFalse);
      expect(result.filePath, isNotNull);
      expect(await File(result.filePath!).exists(), isTrue);
    },
  );

  test(
    'password verification authenticates without staging plaintext',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'mmbak_password_verify_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final source = await sourceFixture(directory);
      final container = EncryptedBackupContainer();
      final encrypted = await container.encryptZip(
        sourceZip: source,
        destinationDirectory: directory,
        password: 'correct password',
      );
      final pathsBefore = await directory
          .list()
          .map((entity) => entity.path)
          .toSet();

      await container.verifyPassword(
        encryptedFile: File(encrypted.filePath!),
        password: 'correct password',
      );

      final pathsAfter = await directory
          .list()
          .map((entity) => entity.path)
          .toSet();
      expect(pathsAfter, pathsBefore);
      await expectLater(
        container.verifyPassword(
          encryptedFile: File(encrypted.filePath!),
          password: 'wrong password',
        ),
        throwsA(
          isA<EncryptedBackupException>().having(
            (error) => error.code,
            'code',
            'authentication_failed',
          ),
        ),
      );
      expect(
        await directory.list().map((entity) => entity.path).toSet(),
        pathsBefore,
      );

      final cancellation = OperationCancellationToken()..cancel();
      addTearDown(cancellation.dispose);
      await expectLater(
        container.verifyPassword(
          encryptedFile: File(encrypted.filePath!),
          password: 'correct password',
          cancellationToken: cancellation,
        ),
        throwsA(isA<OperationCancelledException>()),
      );
    },
  );

  test('wrong password and tampering leave no staged plaintext', () async {
    final directory = await Directory.systemTemp.createTemp('mmbak_failure_');
    addTearDown(() => directory.delete(recursive: true));
    final source = await sourceFixture(directory);
    final container = EncryptedBackupContainer();
    final encrypted = await container.encryptZip(
      sourceZip: source,
      destinationDirectory: directory,
      password: 'correct password',
    );
    final staging = Directory('${directory.path}/staging');

    await expectLater(
      container.decryptToStagedZip(
        encryptedFile: File(encrypted.filePath!),
        stagingDirectory: staging,
        password: 'wrong password',
      ),
      throwsA(
        isA<EncryptedBackupException>().having(
          (error) => error.code,
          'code',
          'authentication_failed',
        ),
      ),
    );
    expect(await staging.list().isEmpty, isTrue);

    final bytes = await File(encrypted.filePath!).readAsBytes();
    bytes[bytes.length ~/ 2] ^= 0x01;
    await File(encrypted.filePath!).writeAsBytes(bytes, flush: true);
    await expectLater(
      container.decryptToStagedZip(
        encryptedFile: File(encrypted.filePath!),
        stagingDirectory: staging,
        password: 'correct password',
      ),
      throwsA(isA<EncryptedBackupException>()),
    );
    expect(await staging.list().isEmpty, isTrue);
  });

  test(
    'startup cleanup removes only a stale private decrypted staging file',
    () async {
      final directory = await Directory.systemTemp.createTemp('mmbak_cleanup_');
      addTearDown(() => directory.delete(recursive: true));
      final stale = File(
        '${directory.path}/.memory_map_encrypted_restore_orphan.zip',
      );
      final unrelated = File('${directory.path}/keep.zip');
      await stale.writeAsString('stale');
      await unrelated.writeAsString('keep');

      expect(
        await EncryptedBackupContainer.cleanupStagedDecryptions(directory),
        1,
      );
      expect(await stale.exists(), isFalse);
      expect(await unrelated.exists(), isTrue);
    },
  );

  test(
    'cancelled encryption publishes neither final nor partial output',
    () async {
      final directory = await Directory.systemTemp.createTemp('mmbak_cancel_');
      addTearDown(() => directory.delete(recursive: true));
      final source = await sourceFixture(directory);
      final cancellation = OperationCancellationToken()..cancel();
      addTearDown(cancellation.dispose);

      final result = await EncryptedBackupContainer().encryptZip(
        sourceZip: source,
        destinationDirectory: directory,
        password: 'cancelled password',
        outputName: 'cancelled.mmbak',
        cancellationToken: cancellation,
      );

      expect(result.cancelled, isTrue);
      expect(await File('${directory.path}/cancelled.mmbak').exists(), isFalse);
      expect(
        await File('${directory.path}/cancelled.mmbak.part').exists(),
        isFalse,
      );
    },
  );

  test('cancelling a replacement preserves the previous backup', () async {
    final directory = await Directory.systemTemp.createTemp('mmbak_replace_');
    addTearDown(() => directory.delete(recursive: true));
    final source = await sourceFixture(directory);
    final previous = File('${directory.path}/existing.mmbak');
    await previous.writeAsBytes([7, 11, 19, 23]);
    final cancellation = OperationCancellationToken();
    addTearDown(cancellation.dispose);

    final result = await EncryptedBackupContainer().encryptZip(
      sourceZip: source,
      destinationDirectory: directory,
      password: 'test-secret',
      outputName: 'existing.mmbak',
      cancellationToken: cancellation,
      onProgress: (stage, _) {
        if (stage == 'Encrypting backup...') cancellation.cancel();
      },
    );

    expect(result.cancelled, isTrue);
    expect(await previous.readAsBytes(), [7, 11, 19, 23]);
    expect(
      directory.listSync().where((file) => file.path.endsWith('.part')),
      isEmpty,
    );
  });
}
