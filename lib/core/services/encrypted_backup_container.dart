import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import '../operations/reversible_operation.dart';

enum BackupContainerKind { encrypted, zip, unknown }

/// Versioned, password-protected wrapper around a Travel Archive backup ZIP.
///
/// This class deliberately does not inspect ZIP entries or activate a restore.
/// It only authenticates/decrypts to a private staged ZIP; RestoreService
/// remains the sole authority for archive validation, promotion and rollback.
class EncryptedBackupContainer {
  static const String extension = '.mmbak';
  static const List<int> _magic = <int>[0x4d, 0x4d, 0x42, 0x4b];
  static const int _version = 1;
  static const int _saltBytes = 16;
  static const int _nonceBytes = 12;
  static const int _tagBytes = 16;
  static const int chunkBytes = 64 * 1024;
  static const int argonMemoryKiB = 19 * 1024;
  static const int argonIterations = 2;
  static const int argonParallelism = 1;
  static const int _maxArgonMemoryKiB = 64 * 1024;
  static const int _maxArgonIterations = 5;
  static const int _maxChunkBytes = 1024 * 1024;
  static const int _headerBytes = 4 + 1 + 4 + 1 + 1 + 1 + _saltBytes + 4;
  static const String _stagedDecryptPrefix = '.memory_map_encrypted_restore_';

  final Cipher _cipher;

  /// Exact upper-bound bytes written for a valid encrypted container.
  /// The clear ZIP already exists; callers use this value for the second
  /// output-space preflight before starting Argon2/AES work.
  static int estimatedEncryptedLength(int clearLength) {
    if (clearLength < 0) {
      throw ArgumentError.value(clearLength, 'clearLength');
    }
    final chunkCount = clearLength == 0
        ? 0
        : (clearLength + chunkBytes - 1) ~/ chunkBytes;
    const recordOverhead = 4 + _nonceBytes + _tagBytes;
    return _headerBytes +
        clearLength +
        (chunkCount * recordOverhead) +
        recordOverhead;
  }

  EncryptedBackupContainer({Cipher? cipher})
    : _cipher = cipher ?? AesGcm.with256bits();

  Future<EncryptedBackupResult> encryptZip({
    required File sourceZip,
    required Directory destinationDirectory,
    required String password,
    String? outputName,
    OperationCancellationToken? cancellationToken,
    void Function(String stage, double progress)? onProgress,
  }) async {
    _validatePassword(password);
    final sourceLength = await sourceZip.length();
    if (sourceLength <= 0) throw const EncryptedBackupException.malformed();
    await destinationDirectory.create(recursive: true);
    final baseName =
        outputName ?? '${p.basenameWithoutExtension(sourceZip.path)}$extension';
    if (p.basename(baseName) != baseName ||
        !baseName.toLowerCase().endsWith(extension)) {
      throw const EncryptedBackupException.malformed();
    }
    final destination = File(p.join(destinationDirectory.path, baseName));

    File? partial;
    RandomAccessFile? output;
    try {
      cancellationToken?.throwIfCancelled();
      _reportProgress(onProgress, 'Deriving encryption key...', 0);
      // The cipher supplies cryptographically random nonces. Two draws provide
      // the 16-byte Argon2id salt without introducing a separate RNG.
      final salt = <int>[
        ..._cipher.newNonce(),
        ..._cipher.newNonce().take(_saltBytes - _nonceBytes),
      ];
      final header = _encodeHeader(salt: salt);
      final key = await _deriveKey(password, salt);
      cancellationToken?.throwIfCancelled();

      final suffix = base64UrlEncode(_cipher.newNonce()).replaceAll('=', '');
      final partialName =
          '${p.basenameWithoutExtension(baseName)}_$suffix$extension.part';
      final stagedFile = File(p.join(destinationDirectory.path, partialName));
      await stagedFile.create(exclusive: true);
      partial = stagedFile;
      output = await stagedFile.open(mode: FileMode.writeOnly);
      await output.writeFrom(header);
      final input = await sourceZip.open(mode: FileMode.read);
      try {
        var index = 0;
        var processed = 0;
        while (true) {
          cancellationToken?.throwIfCancelled();
          final bytes = await input.read(chunkBytes);
          if (bytes.isEmpty) break;
          final nonce = _cipher.newNonce();
          final box = await _cipher.encrypt(
            bytes,
            secretKey: key,
            nonce: nonce,
            aad: _chunkAad(header, index),
          );
          await _writeUint32(output, bytes.length);
          await output.writeFrom(nonce);
          await output.writeFrom(box.cipherText);
          await output.writeFrom(box.mac.bytes);
          processed += bytes.length;
          index += 1;
          _reportProgress(
            onProgress,
            'Encrypting backup...',
            0.05 + (0.9 * processed / sourceLength),
          );
        }
        // An authenticated terminal record prevents valid-prefix truncation.
        final finalNonce = _cipher.newNonce();
        final finalBox = await _cipher.encrypt(
          const <int>[],
          secretKey: key,
          nonce: finalNonce,
          aad: _chunkAad(header, index),
        );
        await _writeUint32(output, 0);
        await output.writeFrom(finalNonce);
        await output.writeFrom(finalBox.mac.bytes);
      } finally {
        await input.close();
      }
      await output.flush();
      await output.close();
      output = null;
      cancellationToken?.throwIfCancelled();
      // Keep the previous backup available until the replacement is complete.
      await stagedFile.rename(destination.path);
      partial = null;
      _reportProgress(onProgress, 'Encrypted backup complete.', 1);
      return EncryptedBackupResult.completed(destination.path);
    } on OperationCancelledException {
      return const EncryptedBackupResult.cancelled();
    } on EncryptedBackupException {
      rethrow;
    } catch (_) {
      throw const EncryptedBackupException.writeFailed();
    } finally {
      await output?.close();
      if (partial != null) await _deleteIfExists(partial);
    }
  }

  /// Decrypts to a private staging ZIP. RestoreService remains responsible for
  /// archive validation, live promotion, and durable rollback.
  Future<EncryptedBackupResult> decryptToStagedZip({
    required File encryptedFile,
    required Directory stagingDirectory,
    required String password,
    OperationCancellationToken? cancellationToken,
    void Function(String stage, double progress)? onProgress,
  }) async {
    _validatePassword(password);
    await stagingDirectory.create(recursive: true);
    final destination = File(
      p.join(
        stagingDirectory.path,
        '$_stagedDecryptPrefix${base64UrlEncode(_cipher.newNonce()).replaceAll('=', '')}.zip.part',
      ),
    );
    RandomAccessFile? input;
    RandomAccessFile? output;
    try {
      input = await encryptedFile.open(mode: FileMode.read);
      final header = await _readExactly(input, _headerBytes);
      final parsed = _parseHeader(header);
      final key = await _deriveKey(password, parsed.salt);
      final totalLength = await encryptedFile.length();
      var processed = _headerBytes;
      var index = 0;
      output = await destination.open(mode: FileMode.writeOnly);

      while (true) {
        cancellationToken?.throwIfCancelled();
        final clearLength = await _readUint32(input);
        processed += 4;
        if (clearLength > parsed.chunkSize) {
          throw const EncryptedBackupException.malformed();
        }
        final nonce = await _readExactly(input, _nonceBytes);
        processed += _nonceBytes;
        final cipherText = clearLength == 0
            ? const <int>[]
            : await _readExactly(input, clearLength);
        processed += clearLength;
        final mac = await _readExactly(input, _tagBytes);
        processed += _tagBytes;
        final clearText = await _cipher.decrypt(
          SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
          secretKey: key,
          aad: _chunkAad(header, index),
        );
        if (clearLength == 0) {
          if (clearText.isNotEmpty || await input.position() != totalLength) {
            throw const EncryptedBackupException.malformed();
          }
          break;
        }
        if (clearText.length != clearLength) {
          throw const EncryptedBackupException.malformed();
        }
        await output.writeFrom(clearText);
        index += 1;
        _reportProgress(
          onProgress,
          'Decrypting backup...',
          totalLength == 0 ? 0 : processed / totalLength,
        );
      }
      cancellationToken?.throwIfCancelled();
      await output.close();
      output = null;
      final staged = File(
        destination.path.substring(0, destination.path.length - 5),
      );
      await destination.rename(staged.path);
      _reportProgress(onProgress, 'Encrypted backup verified.', 1);
      return EncryptedBackupResult.completed(staged.path);
    } on OperationCancelledException {
      return const EncryptedBackupResult.cancelled();
    } on SecretBoxAuthenticationError {
      throw const EncryptedBackupException.authenticationFailed();
    } on EncryptedBackupException {
      rethrow;
    } on FileSystemException {
      throw const EncryptedBackupException.readFailed();
    } catch (_) {
      throw const EncryptedBackupException.malformed();
    } finally {
      await input?.close();
      await output?.close();
      if (await destination.exists()) await _deleteIfExists(destination);
    }
  }

  /// Verifies that [password] can authenticate this container without
  /// decrypting the full backup or writing any plaintext to disk.
  ///
  /// Full archive integrity is still checked by [decryptToStagedZip]. This
  /// deliberately authenticates only the first data record so password entry
  /// stays independent from the potentially long restore preparation phase.
  Future<void> verifyPassword({
    required File encryptedFile,
    required String password,
    OperationCancellationToken? cancellationToken,
  }) async {
    _validatePassword(password);
    RandomAccessFile? input;
    try {
      cancellationToken?.throwIfCancelled();
      input = await encryptedFile.open(mode: FileMode.read);
      final header = await _readExactly(input, _headerBytes);
      final parsed = _parseHeader(header);
      final key = await _deriveKey(password, parsed.salt);
      cancellationToken?.throwIfCancelled();

      final clearLength = await _readUint32(input);
      if (clearLength == 0 || clearLength > parsed.chunkSize) {
        throw const EncryptedBackupException.malformed();
      }
      final nonce = await _readExactly(input, _nonceBytes);
      final cipherText = await _readExactly(input, clearLength);
      final mac = await _readExactly(input, _tagBytes);
      final clearText = await _cipher.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
        aad: _chunkAad(header, 0),
      );
      if (clearText.length != clearLength) {
        throw const EncryptedBackupException.malformed();
      }
      cancellationToken?.throwIfCancelled();
    } on OperationCancelledException {
      rethrow;
    } on SecretBoxAuthenticationError {
      throw const EncryptedBackupException.authenticationFailed();
    } on EncryptedBackupException {
      rethrow;
    } on FileSystemException {
      throw const EncryptedBackupException.readFailed();
    } catch (_) {
      throw const EncryptedBackupException.malformed();
    } finally {
      await input?.close();
    }
  }

  static bool looksEncryptedPath(String path) =>
      p.extension(path).toLowerCase() == extension;

  /// Sniffs the container bytes. The filename is only a picker hint: Android
  /// document providers and share targets may rename a file or expose it
  /// through a cache path with an unrelated extension.
  static Future<BackupContainerKind> detectFileKind(File file) async {
    if (!await file.exists() || await file.length() < _magic.length) {
      return BackupContainerKind.unknown;
    }
    RandomAccessFile? handle;
    try {
      handle = await file.open(mode: FileMode.read);
      final signature = await handle.read(_magic.length);
      if (_equals(signature, _magic)) return BackupContainerKind.encrypted;
      if (_isZipSignature(signature)) return BackupContainerKind.zip;
      return BackupContainerKind.unknown;
    } on FileSystemException {
      return BackupContainerKind.unknown;
    } finally {
      await handle?.close();
    }
  }

  static Future<bool> looksEncryptedFile(File file) async =>
      await detectFileKind(file) == BackupContainerKind.encrypted;

  static bool _isZipSignature(List<int> bytes) {
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4b) {
      return false;
    }
    final third = bytes[2];
    final fourth = bytes[3];
    return (third == 0x03 && fourth == 0x04) ||
        (third == 0x05 && fourth == 0x06) ||
        (third == 0x07 && fourth == 0x08);
  }

  /// Deletes only a stale private decrypted ZIP left by process death. This is
  /// called after startup restore recovery, while no restore is
  /// active. It intentionally leaves user-selected ZIPs and every live file
  /// untouched.
  static Future<int> cleanupStagedDecryptions(Directory directory) async {
    if (!await directory.exists()) return 0;
    var deleted = 0;
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File || !_isStagedDecryptPath(entity.path)) continue;
      try {
        await entity.delete();
        deleted += 1;
      } on FileSystemException {
        // Leave it for a deterministic retry after the next safe startup.
      }
    }
    return deleted;
  }

  static bool _isStagedDecryptPath(String path) {
    final name = p.basename(path);
    return name.startsWith(_stagedDecryptPrefix) &&
        (name.endsWith('.zip') || name.endsWith('.zip.part'));
  }

  Future<SecretKey> _deriveKey(String password, List<int> salt) {
    final kdf = Argon2id(
      memory: argonMemoryKiB,
      iterations: argonIterations,
      parallelism: argonParallelism,
      hashLength: 32,
    );
    return kdf.deriveKeyFromPassword(password: password, nonce: salt);
  }

  List<int> _encodeHeader({required List<int> salt}) {
    final bytes = BytesBuilder(copy: false)
      ..add(_magic)
      ..addByte(_version)
      ..add(_uint32(argonMemoryKiB))
      ..addByte(argonIterations)
      ..addByte(argonParallelism)
      ..addByte(_saltBytes)
      ..add(salt)
      ..add(_uint32(chunkBytes));
    return bytes.toBytes();
  }

  _EncryptedBackupHeader _parseHeader(List<int> bytes) {
    if (bytes.length != _headerBytes ||
        !_equals(bytes.sublist(0, 4), _magic) ||
        bytes[4] != _version) {
      throw const EncryptedBackupException.unsupported();
    }
    final memory = _readUint32From(bytes, 5);
    final iterations = bytes[9];
    final parallelism = bytes[10];
    final saltLength = bytes[11];
    final salt = bytes.sublist(12, 12 + _saltBytes);
    final declaredChunk = _readUint32From(bytes, 12 + _saltBytes);
    if (saltLength != _saltBytes ||
        memory < argonMemoryKiB ||
        memory > _maxArgonMemoryKiB ||
        iterations < 1 ||
        iterations > _maxArgonIterations ||
        parallelism < 1 ||
        parallelism > 4 ||
        declaredChunk < 4096 ||
        declaredChunk > _maxChunkBytes) {
      throw const EncryptedBackupException.malformed();
    }
    if (memory != argonMemoryKiB ||
        iterations != argonIterations ||
        parallelism != argonParallelism ||
        declaredChunk != chunkBytes) {
      throw const EncryptedBackupException.unsupported();
    }
    return _EncryptedBackupHeader(salt: salt, chunkSize: declaredChunk);
  }

  List<int> _chunkAad(List<int> header, int index) => <int>[
    ...header,
    ..._uint64(index),
  ];

  static void _validatePassword(String password) {
    if (password.isEmpty || utf8.encode(password).length > 1024) {
      throw const EncryptedBackupException.passwordInvalid();
    }
  }

  static Future<List<int>> _readExactly(
    RandomAccessFile file,
    int length,
  ) async {
    // A file handle is allowed to return a short read without being at EOF.
    // Treat only an empty read before the requested length as truncation.
    final result = Uint8List(length);
    var offset = 0;
    while (offset < length) {
      final chunk = await file.read(length - offset);
      if (chunk.isEmpty) throw const EncryptedBackupException.malformed();
      result.setRange(offset, offset + chunk.length, chunk);
      offset += chunk.length;
    }
    return result;
  }

  static Future<int> _readUint32(RandomAccessFile file) async =>
      _readUint32From(await _readExactly(file, 4), 0);

  static void _reportProgress(
    void Function(String stage, double progress)? callback,
    String stage,
    double progress,
  ) {
    try {
      callback?.call(stage, progress);
    } catch (_) {
      // UI observers are not part of encrypted-container publication.
    }
  }

  static Future<void> _writeUint32(RandomAccessFile file, int value) =>
      file.writeFrom(_uint32(value));

  static List<int> _uint32(int value) {
    final data = ByteData(4)..setUint32(0, value, Endian.big);
    return data.buffer.asUint8List();
  }

  static List<int> _uint64(int value) {
    final data = ByteData(8)..setUint64(0, value, Endian.big);
    return data.buffer.asUint8List();
  }

  static int _readUint32From(List<int> bytes, int offset) =>
      ByteData.sublistView(
        Uint8List.fromList(bytes),
        offset,
        offset + 4,
      ).getUint32(0, Endian.big);

  static bool _equals(List<int> first, List<int> second) {
    if (first.length != second.length) return false;
    var difference = 0;
    for (var index = 0; index < first.length; index += 1) {
      difference |= first[index] ^ second[index];
    }
    return difference == 0;
  }

  static Future<void> _deleteIfExists(File file) async {
    if (await file.exists()) await file.delete();
  }
}

class _EncryptedBackupHeader {
  final List<int> salt;
  final int chunkSize;
  const _EncryptedBackupHeader({required this.salt, required this.chunkSize});
}

class EncryptedBackupResult {
  final String? filePath;
  final bool cancelled;
  const EncryptedBackupResult._({this.filePath, this.cancelled = false});
  factory EncryptedBackupResult.completed(String path) =>
      EncryptedBackupResult._(filePath: path);
  const EncryptedBackupResult.cancelled() : this._(cancelled: true);
}

class EncryptedBackupException implements Exception {
  final String code;
  const EncryptedBackupException._(this.code);
  const EncryptedBackupException.passwordInvalid() : this._('password_invalid');
  const EncryptedBackupException.authenticationFailed()
    : this._('authentication_failed');
  const EncryptedBackupException.malformed() : this._('malformed');
  const EncryptedBackupException.unsupported() : this._('unsupported');
  const EncryptedBackupException.readFailed() : this._('read_failed');
  const EncryptedBackupException.writeFailed() : this._('write_failed');
}
