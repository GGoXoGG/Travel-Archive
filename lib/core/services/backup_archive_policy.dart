import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../database/database_failure.dart';

/// Structural and resource limits for Travel Archive backup archives.
///
/// ZIP preflight checks entry names and resource limits before the restore
/// service streams the database and media files into private staging.
class BackupArchivePolicy {
  /// First-production archive contract: cryptographic hashes and byte lengths
  /// are mandatory for the database and every media entry.
  static const formatVersion = '1.2';
  static const databaseEntryName = 'memory_map.db';
  static const metadataEntryName = 'metadata.json';
  static const photosDirectory = 'photos';
  static const thumbnailsDirectory = 'thumbs';

  final int maxCompressedBytes;
  final int maxExpandedBytes;
  final int maxDatabaseBytes;
  final int maxMediaEntryBytes;
  final int maxMetadataBytes;
  final int maxEntryCount;
  final int maxCentralDirectoryBytes;

  const BackupArchivePolicy({
    this.maxCompressedBytes = 1024 * 1024 * 1024,
    this.maxExpandedBytes = 2 * 1024 * 1024 * 1024,
    this.maxDatabaseBytes = 512 * 1024 * 1024,
    this.maxMediaEntryBytes = 512 * 1024 * 1024,
    this.maxMetadataBytes = 256 * 1024,
    this.maxEntryCount = 20000,
    this.maxCentralDirectoryBytes = 32 * 1024 * 1024,
  });

  bool isSupportedFormatVersion(Object? version) => version == formatVersion;

  bool requiresEntryIntegrity(Object? version) => version == formatVersion;

  void validateCompressedLength(int length) {
    if (length <= 0 || length > maxCompressedBytes) {
      throw _failure(
        'backup_archive_compressed_size_invalid',
        'The backup file is empty or exceeds the supported size limit.',
      );
    }
  }

  ZipPreflightReport inspectZipBytes(List<int> bytes) {
    validateCompressedLength(bytes.length);
    return ZipPreflightInspector.inspect(bytes, policy: this);
  }

  /// Reads only ZIP metadata (EOCD, central directory and short local
  /// headers) from disk. This keeps restore preflight bounded even when the
  /// backup itself is much larger than available heap memory.
  Future<ZipPreflightReport> inspectZipFile(File file) async {
    final length = await file.length();
    validateCompressedLength(length);
    return ZipPreflightInspector.inspectFile(file, policy: this);
  }

  void validateDecodedArchive(Archive archive) {
    if (archive.isEmpty || archive.length > maxEntryCount) {
      throw _failure(
        'backup_archive_entry_count_invalid',
        'The backup contains an unsupported number of files.',
      );
    }

    final normalizedNames = <String>{};
    var totalBytes = 0;
    var databaseCount = 0;
    var metadataCount = 0;

    for (final entry in archive) {
      final normalized = normalizeEntryName(entry.name);
      if (!normalizedNames.add(normalized)) {
        throw _failure(
          'backup_archive_duplicate_entry',
          'The backup contains duplicate file entries.',
        );
      }

      if (!entry.isFile) {
        if (!_isAllowedDirectory(normalized)) {
          throw _failure(
            'backup_archive_unexpected_directory',
            'The backup contains an unsupported directory.',
          );
        }
        continue;
      }

      final size = entry.content.length;
      validateEntry(normalized, size);
      totalBytes += size;
      if (totalBytes > maxExpandedBytes) {
        throw _failure(
          'backup_archive_expanded_size_invalid',
          'The expanded backup exceeds the supported size limit.',
        );
      }
      if (normalized == databaseEntryName) databaseCount += 1;
      if (normalized == metadataEntryName) metadataCount += 1;
    }

    if (databaseCount != 1) {
      throw _failure(
        'backup_archive_database_count_invalid',
        'The backup must contain exactly one database file.',
      );
    }
    if (metadataCount != 1) {
      throw _failure(
        'backup_archive_metadata_count_invalid',
        'The backup must contain exactly one metadata file.',
      );
    }
  }

  void validateEntry(String normalizedName, int uncompressedSize) {
    if (uncompressedSize < 0) {
      throw _failure(
        'backup_archive_entry_size_invalid',
        'The backup contains an invalid file size.',
      );
    }

    if (normalizedName == databaseEntryName) {
      if (uncompressedSize == 0 || uncompressedSize > maxDatabaseBytes) {
        throw _failure(
          'backup_archive_database_size_invalid',
          'The backup database is empty or exceeds the supported size limit.',
        );
      }
      return;
    }

    if (normalizedName == metadataEntryName) {
      if (uncompressedSize > maxMetadataBytes) {
        throw _failure(
          'backup_archive_metadata_size_invalid',
          'The backup metadata exceeds the supported size limit.',
        );
      }
      return;
    }

    if (_isMediaEntry(normalizedName)) {
      if (uncompressedSize > maxMediaEntryBytes) {
        throw _failure(
          'backup_archive_media_size_invalid',
          'A media file in the backup exceeds the supported size limit.',
        );
      }
      return;
    }

    throw _failure(
      'backup_archive_entry_not_allowed',
      'The backup contains an unsupported file.',
    );
  }

  String normalizeEntryName(String rawName) {
    if (rawName.isEmpty ||
        rawName.contains('\\') ||
        rawName.contains('\u0000')) {
      throw _failure(
        'backup_archive_path_invalid',
        'The backup contains an unsafe file path.',
      );
    }
    if (rawName.startsWith('/') || _looksLikeWindowsAbsolutePath(rawName)) {
      throw _failure(
        'backup_archive_absolute_path',
        'The backup contains an absolute file path.',
      );
    }

    final hasTrailingSlash = rawName.endsWith('/');
    final segments = rawName.split('/');
    final pathSegments = hasTrailingSlash
        ? segments.sublist(0, segments.length - 1)
        : segments;
    if (pathSegments.isEmpty ||
        pathSegments.any((segment) => segment.isEmpty) ||
        pathSegments.any((segment) => segment == '.' || segment == '..')) {
      throw _failure(
        'backup_archive_traversal_path',
        'The backup contains an unsafe file path.',
      );
    }

    final normalized = hasTrailingSlash
        ? rawName.substring(0, rawName.length - 1)
        : rawName;
    if (normalized.isEmpty) {
      throw _failure(
        'backup_archive_empty_path',
        'The backup contains an invalid file path.',
      );
    }
    return normalized;
  }

  bool _isAllowedDirectory(String name) =>
      name == photosDirectory || name == thumbnailsDirectory;

  bool _isMediaEntry(String name) {
    final segments = name.split('/');
    if (segments.length != 2 || segments[1].isEmpty) return false;
    return segments.first == photosDirectory ||
        segments.first == thumbnailsDirectory;
  }

  bool _looksLikeWindowsAbsolutePath(String value) =>
      value.length >= 3 &&
      _isAsciiLetter(value.codeUnitAt(0)) &&
      value.codeUnitAt(1) == 0x3a &&
      value.codeUnitAt(2) == 0x2f;

  bool _isAsciiLetter(int value) =>
      (value >= 0x41 && value <= 0x5a) || (value >= 0x61 && value <= 0x7a);

  DatabaseFailure _failure(String code, String message) => DatabaseFailure(
    kind: DatabaseFailureKind.backupValidation,
    operationCode: code,
    safeMessage: message,
    retryable: false,
  );
}

class ZipPreflightReport {
  final int entryCount;
  final int compressedBytes;
  final int expandedBytes;
  final List<ZipPreflightEntry> entries;

  const ZipPreflightReport({
    required this.entryCount,
    required this.compressedBytes,
    required this.expandedBytes,
    required this.entries,
  });
}

class ZipPreflightEntry {
  final String name;
  final int compressedBytes;
  final int uncompressedBytes;
  final int localDataOffset;
  final int compressionMethod;
  final int crc32;

  const ZipPreflightEntry({
    required this.name,
    required this.compressedBytes,
    required this.uncompressedBytes,
    required this.localDataOffset,
    required this.compressionMethod,
    required this.crc32,
  });
}

/// Minimal ZIP central-directory reader used before decompression.
///
/// ZIP64 and multi-disk archives are deliberately rejected because Travel Archive
/// does not generate them and accepting them would widen the attack surface.
abstract final class ZipPreflightInspector {
  static const _endOfCentralDirectorySignature = 0x06054b50;
  static const _centralDirectorySignature = 0x02014b50;
  static const _localFileHeaderSignature = 0x04034b50;
  static const _maxCommentLength = 0xffff;

  /// File-backed counterpart of [inspect]. Only the maximum ZIP comment,
  /// central directory and fixed-size local headers are read into memory.
  /// Payload bytes remain on disk until the restore service consumes one
  /// validated entry at a time.
  static Future<ZipPreflightReport> inspectFile(
    File file, {
    required BackupArchivePolicy policy,
  }) async {
    final length = await file.length();
    policy.validateCompressedLength(length);
    final handle = await file.open(mode: FileMode.read);
    try {
      const minimumEocdLength = 22;
      final tailLength = length < minimumEocdLength + _maxCommentLength
          ? length
          : minimumEocdLength + _maxCommentLength;
      await handle.setPosition(length - tailLength);
      final tail = await handle.read(tailLength);
      final tailData = ByteData.sublistView(tail);
      final eocdInTail = _findEndOfCentralDirectory(tailData);
      final eocdOffset = length - tailLength + eocdInTail;

      final diskNumber = tailData.getUint16(eocdInTail + 4, Endian.little);
      final centralDisk = tailData.getUint16(eocdInTail + 6, Endian.little);
      final entriesOnDisk = tailData.getUint16(eocdInTail + 8, Endian.little);
      final totalEntries = tailData.getUint16(eocdInTail + 10, Endian.little);
      final centralSize = tailData.getUint32(eocdInTail + 12, Endian.little);
      final centralOffset = tailData.getUint32(eocdInTail + 16, Endian.little);

      if (diskNumber != 0 ||
          centralDisk != 0 ||
          entriesOnDisk != totalEntries) {
        throw _failure(
          'backup_archive_multidisk_unsupported',
          'Multi-disk backup archives are not supported.',
        );
      }
      if (totalEntries == 0xffff ||
          centralSize == 0xffffffff ||
          centralOffset == 0xffffffff) {
        throw _failure(
          'backup_archive_zip64_unsupported',
          'ZIP64 backup archives are not supported.',
        );
      }
      if (totalEntries == 0 || totalEntries > policy.maxEntryCount) {
        throw _failure(
          'backup_archive_entry_count_invalid',
          'The backup contains an unsupported number of files.',
        );
      }
      if (centralSize > policy.maxCentralDirectoryBytes ||
          centralOffset + centralSize != eocdOffset ||
          centralOffset < 0 ||
          centralOffset >= length) {
        throw _failure(
          'backup_archive_central_directory_invalid',
          'The backup ZIP directory is corrupted.',
        );
      }

      final central = await _readExactly(handle, centralOffset, centralSize);
      final data = ByteData.sublistView(central);
      final names = <String>{};
      final entries = <ZipPreflightEntry>[];
      final localRanges = <({int start, int end})>[];
      final localOffsets = <int>{};
      var cursor = 0;
      var expandedBytes = 0;
      var compressedBytes = 0;
      var databaseCount = 0;
      var metadataCount = 0;

      for (var index = 0; index < totalEntries; index += 1) {
        if (cursor + 46 > data.lengthInBytes ||
            data.getUint32(cursor, Endian.little) !=
                _centralDirectorySignature) {
          throw _failure(
            'backup_archive_central_entry_invalid',
            'The backup ZIP directory is corrupted.',
          );
        }
        final versionMadeBy = data.getUint16(cursor + 4, Endian.little);
        final flags = data.getUint16(cursor + 8, Endian.little);
        final method = data.getUint16(cursor + 10, Endian.little);
        final crc32 = data.getUint32(cursor + 16, Endian.little);
        final compressedSize = data.getUint32(cursor + 20, Endian.little);
        final uncompressedSize = data.getUint32(cursor + 24, Endian.little);
        final nameLength = data.getUint16(cursor + 28, Endian.little);
        final extraLength = data.getUint16(cursor + 30, Endian.little);
        final commentLength = data.getUint16(cursor + 32, Endian.little);
        final diskStart = data.getUint16(cursor + 34, Endian.little);
        final externalAttributes = data.getUint32(cursor + 38, Endian.little);
        final localOffset = data.getUint32(cursor + 42, Endian.little);
        final end = cursor + 46 + nameLength + extraLength + commentLength;
        if (end > data.lengthInBytes || localOffset == 0xffffffff) {
          throw _failure(
            'backup_archive_central_entry_bounds',
            'The backup ZIP directory is corrupted.',
          );
        }
        _validateCentralEntry(
          flags: flags,
          method: method,
          diskStart: diskStart,
          versionMadeBy: versionMadeBy,
          externalAttributes: externalAttributes,
          compressedSize: compressedSize,
          uncompressedSize: uncompressedSize,
        );
        if (!localOffsets.add(localOffset)) {
          throw _failure(
            'backup_archive_local_header_reused',
            'The backup ZIP file entries overlap unexpectedly.',
          );
        }
        if (localOffset + 30 > centralOffset) {
          throw _failure(
            'backup_archive_local_header_invalid',
            'The backup ZIP file headers are inconsistent.',
          );
        }
        final localHeader = await _readExactly(handle, localOffset, 30);
        final localData = ByteData.sublistView(localHeader);
        if (localData.getUint32(0, Endian.little) !=
            _localFileHeaderSignature) {
          throw _failure(
            'backup_archive_local_header_invalid',
            'The backup ZIP file headers are inconsistent.',
          );
        }
        final localFlags = localData.getUint16(6, Endian.little);
        final localMethod = localData.getUint16(8, Endian.little);
        final localNameLength = localData.getUint16(26, Endian.little);
        final localExtraLength = localData.getUint16(28, Endian.little);
        final localDataOffset =
            localOffset + 30 + localNameLength + localExtraLength;
        if (localFlags != flags ||
            localMethod != method ||
            localDataOffset > centralOffset ||
            localDataOffset + compressedSize > centralOffset) {
          throw _failure(
            'backup_archive_local_header_mismatch',
            'The backup ZIP file headers are inconsistent.',
          );
        }
        localRanges.add((
          start: localOffset,
          end: localDataOffset + compressedSize,
        ));

        final rawName = _decodeName(
          central.sublist(cursor + 46, cursor + 46 + nameLength),
          code: 'backup_archive_filename_encoding_invalid',
          message: 'The backup contains an invalid file name.',
        );
        final localRawName = _decodeName(
          await _readExactly(handle, localOffset + 30, localNameLength),
          code: 'backup_archive_local_filename_encoding_invalid',
          message: 'The backup contains an invalid local file name.',
        );
        if (localRawName != rawName) {
          throw _failure(
            'backup_archive_filename_mismatch',
            'The backup ZIP file names are inconsistent.',
          );
        }
        final normalized = policy.normalizeEntryName(rawName);
        if (!names.add(normalized)) {
          throw _failure(
            'backup_archive_duplicate_entry',
            'The backup contains duplicate file entries.',
          );
        }
        if (rawName.endsWith('/')) {
          if (normalized != BackupArchivePolicy.photosDirectory &&
              normalized != BackupArchivePolicy.thumbnailsDirectory) {
            throw _failure(
              'backup_archive_unexpected_directory',
              'The backup contains an unsupported directory.',
            );
          }
        } else {
          policy.validateEntry(normalized, uncompressedSize);
          expandedBytes += uncompressedSize;
          compressedBytes += compressedSize;
          if (expandedBytes > policy.maxExpandedBytes) {
            throw _failure(
              'backup_archive_expanded_size_invalid',
              'The expanded backup exceeds the supported size limit.',
            );
          }
          if (normalized == BackupArchivePolicy.databaseEntryName) {
            databaseCount += 1;
          }
          if (normalized == BackupArchivePolicy.metadataEntryName) {
            metadataCount += 1;
          }
        }
        entries.add(
          ZipPreflightEntry(
            name: normalized,
            compressedBytes: compressedSize,
            uncompressedBytes: uncompressedSize,
            localDataOffset: localDataOffset,
            compressionMethod: method,
            crc32: crc32,
          ),
        );
        cursor = end;
      }

      localRanges.sort((left, right) => left.start.compareTo(right.start));
      if (localRanges.isEmpty || localRanges.first.start != 0) {
        throw _failure(
          'backup_archive_prefix_unsupported',
          'The backup ZIP contains unsupported leading data.',
        );
      }
      for (var index = 1; index < localRanges.length; index += 1) {
        if (localRanges[index].start < localRanges[index - 1].end) {
          throw _failure(
            'backup_archive_local_data_overlap',
            'The backup ZIP file entries overlap unexpectedly.',
          );
        }
      }
      if (cursor != centralSize || databaseCount != 1 || metadataCount != 1) {
        throw _failure(
          cursor != centralSize
              ? 'backup_archive_central_directory_size_mismatch'
              : databaseCount != 1
              ? 'backup_archive_database_count_invalid'
              : 'backup_archive_metadata_count_invalid',
          cursor != centralSize
              ? 'The backup ZIP directory is inconsistent.'
              : databaseCount != 1
              ? 'The backup must contain exactly one database file.'
              : 'The backup must contain exactly one metadata file.',
        );
      }
      return ZipPreflightReport(
        entryCount: totalEntries,
        compressedBytes: compressedBytes,
        expandedBytes: expandedBytes,
        entries: List.unmodifiable(entries),
      );
    } finally {
      await handle.close();
    }
  }

  static Future<Uint8List> _readExactly(
    RandomAccessFile handle,
    int offset,
    int length,
  ) async {
    await handle.setPosition(offset);
    final value = await handle.read(length);
    if (value.length != length) {
      throw _failure(
        'backup_archive_read_truncated',
        'The backup ZIP file is incomplete.',
      );
    }
    return value;
  }

  static String _decodeName(
    List<int> bytes, {
    required String code,
    required String message,
  }) {
    try {
      return utf8.decode(bytes, allowMalformed: false);
    } on FormatException {
      throw _failure(code, message);
    }
  }

  static void _validateCentralEntry({
    required int flags,
    required int method,
    required int diskStart,
    required int versionMadeBy,
    required int externalAttributes,
    required int compressedSize,
    required int uncompressedSize,
  }) {
    if ((flags & 0x1) != 0) {
      throw _failure(
        'backup_archive_encrypted_unsupported',
        'Encrypted ZIP entries are not supported.',
      );
    }
    const supportedFlags = 0x0800;
    if ((flags & ~supportedFlags) != 0) {
      throw _failure(
        'backup_archive_flags_unsupported',
        'The backup uses unsupported ZIP entry features.',
      );
    }
    if (diskStart != 0) {
      throw _failure(
        'backup_archive_multidisk_entry',
        'Multi-disk backup archives are not supported.',
      );
    }
    if (method != 0 && method != 8) {
      throw _failure(
        'backup_archive_compression_unsupported',
        'The backup uses an unsupported compression method.',
      );
    }
    if (compressedSize == 0xffffffff || uncompressedSize == 0xffffffff) {
      throw _failure(
        'backup_archive_zip64_entry_unsupported',
        'ZIP64 backup entries are not supported.',
      );
    }
    if (versionMadeBy >> 8 == 3) {
      final fileType = (externalAttributes >> 16) & 0xf000;
      if (fileType == 0xa000) {
        throw _failure(
          'backup_archive_symlink_unsupported',
          'Symbolic links are not supported in backups.',
        );
      }
      if (fileType != 0 && fileType != 0x4000 && fileType != 0x8000) {
        throw _failure(
          'backup_archive_special_file_unsupported',
          'Special filesystem entries are not supported in backups.',
        );
      }
    }
  }

  static ZipPreflightReport inspect(
    List<int> rawBytes, {
    required BackupArchivePolicy policy,
  }) {
    final bytes = rawBytes is Uint8List
        ? rawBytes
        : Uint8List.fromList(rawBytes);
    final data = ByteData.sublistView(bytes);
    final eocdOffset = _findEndOfCentralDirectory(data);

    final diskNumber = data.getUint16(eocdOffset + 4, Endian.little);
    final centralDisk = data.getUint16(eocdOffset + 6, Endian.little);
    final entriesOnDisk = data.getUint16(eocdOffset + 8, Endian.little);
    final totalEntries = data.getUint16(eocdOffset + 10, Endian.little);
    final centralSize = data.getUint32(eocdOffset + 12, Endian.little);
    final centralOffset = data.getUint32(eocdOffset + 16, Endian.little);

    if (diskNumber != 0 || centralDisk != 0 || entriesOnDisk != totalEntries) {
      throw _failure(
        'backup_archive_multidisk_unsupported',
        'Multi-disk backup archives are not supported.',
      );
    }
    if (totalEntries == 0xffff ||
        centralSize == 0xffffffff ||
        centralOffset == 0xffffffff) {
      throw _failure(
        'backup_archive_zip64_unsupported',
        'ZIP64 backup archives are not supported.',
      );
    }
    if (totalEntries == 0 || totalEntries > policy.maxEntryCount) {
      throw _failure(
        'backup_archive_entry_count_invalid',
        'The backup contains an unsupported number of files.',
      );
    }
    if (centralOffset + centralSize != eocdOffset ||
        centralOffset < 0 ||
        centralOffset >= data.lengthInBytes) {
      throw _failure(
        'backup_archive_central_directory_invalid',
        'The backup ZIP directory is corrupted.',
      );
    }

    final names = <String>{};
    final entries = <ZipPreflightEntry>[];
    final localRanges = <({int start, int end})>[];
    final localOffsets = <int>{};
    var cursor = centralOffset;
    var expandedBytes = 0;
    var compressedBytes = 0;
    var databaseCount = 0;
    var metadataCount = 0;

    for (var index = 0; index < totalEntries; index += 1) {
      if (cursor + 46 > data.lengthInBytes ||
          data.getUint32(cursor, Endian.little) != _centralDirectorySignature) {
        throw _failure(
          'backup_archive_central_entry_invalid',
          'The backup ZIP directory is corrupted.',
        );
      }

      final versionMadeBy = data.getUint16(cursor + 4, Endian.little);
      final flags = data.getUint16(cursor + 8, Endian.little);
      final method = data.getUint16(cursor + 10, Endian.little);
      final crc32 = data.getUint32(cursor + 16, Endian.little);
      final compressedSize = data.getUint32(cursor + 20, Endian.little);
      final uncompressedSize = data.getUint32(cursor + 24, Endian.little);
      final nameLength = data.getUint16(cursor + 28, Endian.little);
      final extraLength = data.getUint16(cursor + 30, Endian.little);
      final commentLength = data.getUint16(cursor + 32, Endian.little);
      final diskStart = data.getUint16(cursor + 34, Endian.little);
      final externalAttributes = data.getUint32(cursor + 38, Endian.little);
      final localOffset = data.getUint32(cursor + 42, Endian.little);
      final end = cursor + 46 + nameLength + extraLength + commentLength;

      if (end > data.lengthInBytes || localOffset == 0xffffffff) {
        throw _failure(
          'backup_archive_central_entry_bounds',
          'The backup ZIP directory is corrupted.',
        );
      }
      if ((flags & 0x1) != 0) {
        throw _failure(
          'backup_archive_encrypted_unsupported',
          'Encrypted ZIP entries are not supported.',
        );
      }
      const supportedFlags = 0x0800; // UTF-8 file names only.
      if ((flags & ~supportedFlags) != 0) {
        throw _failure(
          'backup_archive_flags_unsupported',
          'The backup uses unsupported ZIP entry features.',
        );
      }
      if (diskStart != 0) {
        throw _failure(
          'backup_archive_multidisk_entry',
          'Multi-disk backup archives are not supported.',
        );
      }
      if (method != 0 && method != 8) {
        throw _failure(
          'backup_archive_compression_unsupported',
          'The backup uses an unsupported compression method.',
        );
      }
      if (compressedSize == 0xffffffff || uncompressedSize == 0xffffffff) {
        throw _failure(
          'backup_archive_zip64_entry_unsupported',
          'ZIP64 backup entries are not supported.',
        );
      }

      final creatorSystem = versionMadeBy >> 8;
      if (creatorSystem == 3) {
        final unixMode = externalAttributes >> 16;
        final fileType = unixMode & 0xf000;
        if (fileType == 0xa000) {
          throw _failure(
            'backup_archive_symlink_unsupported',
            'Symbolic links are not supported in backups.',
          );
        }
        if (fileType != 0 && fileType != 0x4000 && fileType != 0x8000) {
          throw _failure(
            'backup_archive_special_file_unsupported',
            'Special filesystem entries are not supported in backups.',
          );
        }
      }

      if (!localOffsets.add(localOffset)) {
        throw _failure(
          'backup_archive_local_header_reused',
          'The backup ZIP file entries overlap unexpectedly.',
        );
      }
      if (localOffset + 30 > centralOffset ||
          data.getUint32(localOffset, Endian.little) !=
              _localFileHeaderSignature) {
        throw _failure(
          'backup_archive_local_header_invalid',
          'The backup ZIP file headers are inconsistent.',
        );
      }
      final localFlags = data.getUint16(localOffset + 6, Endian.little);
      final localMethod = data.getUint16(localOffset + 8, Endian.little);
      final localNameLength = data.getUint16(localOffset + 26, Endian.little);
      final localExtraLength = data.getUint16(localOffset + 28, Endian.little);
      final localDataOffset =
          localOffset + 30 + localNameLength + localExtraLength;
      if (localFlags != flags ||
          localMethod != method ||
          localDataOffset > centralOffset ||
          localDataOffset + compressedSize > centralOffset) {
        throw _failure(
          'backup_archive_local_header_mismatch',
          'The backup ZIP file headers are inconsistent.',
        );
      }
      localRanges.add((
        start: localOffset,
        end: localDataOffset + compressedSize,
      ));

      final nameBytes = bytes.sublist(cursor + 46, cursor + 46 + nameLength);
      late final String rawName;
      try {
        rawName = utf8.decode(nameBytes, allowMalformed: false);
      } on FormatException {
        throw _failure(
          'backup_archive_filename_encoding_invalid',
          'The backup contains an invalid file name.',
        );
      }
      final localNameBytes = bytes.sublist(
        localOffset + 30,
        localOffset + 30 + localNameLength,
      );
      late final String localRawName;
      try {
        localRawName = utf8.decode(localNameBytes, allowMalformed: false);
      } on FormatException {
        throw _failure(
          'backup_archive_local_filename_encoding_invalid',
          'The backup contains an invalid local file name.',
        );
      }
      if (localRawName != rawName) {
        throw _failure(
          'backup_archive_filename_mismatch',
          'The backup ZIP file names are inconsistent.',
        );
      }

      final normalized = policy.normalizeEntryName(rawName);
      if (!names.add(normalized)) {
        throw _failure(
          'backup_archive_duplicate_entry',
          'The backup contains duplicate file entries.',
        );
      }

      final isDirectory = rawName.endsWith('/');
      if (isDirectory) {
        if (normalized != BackupArchivePolicy.photosDirectory &&
            normalized != BackupArchivePolicy.thumbnailsDirectory) {
          throw _failure(
            'backup_archive_unexpected_directory',
            'The backup contains an unsupported directory.',
          );
        }
      } else {
        policy.validateEntry(normalized, uncompressedSize);
        expandedBytes += uncompressedSize;
        compressedBytes += compressedSize;
        if (expandedBytes > policy.maxExpandedBytes) {
          throw _failure(
            'backup_archive_expanded_size_invalid',
            'The expanded backup exceeds the supported size limit.',
          );
        }
        if (normalized == BackupArchivePolicy.databaseEntryName) {
          databaseCount += 1;
        }
        if (normalized == BackupArchivePolicy.metadataEntryName) {
          metadataCount += 1;
        }
      }

      entries.add(
        ZipPreflightEntry(
          name: normalized,
          compressedBytes: compressedSize,
          uncompressedBytes: uncompressedSize,
          localDataOffset: localDataOffset,
          compressionMethod: method,
          crc32: crc32,
        ),
      );
      cursor = end;
    }

    localRanges.sort((a, b) => a.start.compareTo(b.start));
    if (localRanges.isEmpty || localRanges.first.start != 0) {
      throw _failure(
        'backup_archive_prefix_unsupported',
        'The backup ZIP contains unsupported leading data.',
      );
    }
    for (var index = 1; index < localRanges.length; index += 1) {
      if (localRanges[index].start < localRanges[index - 1].end) {
        throw _failure(
          'backup_archive_local_data_overlap',
          'The backup ZIP file entries overlap unexpectedly.',
        );
      }
    }

    if (cursor != centralOffset + centralSize) {
      throw _failure(
        'backup_archive_central_directory_size_mismatch',
        'The backup ZIP directory is inconsistent.',
      );
    }
    if (databaseCount != 1) {
      throw _failure(
        'backup_archive_database_count_invalid',
        'The backup must contain exactly one database file.',
      );
    }
    if (metadataCount != 1) {
      throw _failure(
        'backup_archive_metadata_count_invalid',
        'The backup must contain exactly one metadata file.',
      );
    }

    return ZipPreflightReport(
      entryCount: totalEntries,
      compressedBytes: compressedBytes,
      expandedBytes: expandedBytes,
      entries: List.unmodifiable(entries),
    );
  }

  static int _findEndOfCentralDirectory(ByteData data) {
    final minimum = 22;
    if (data.lengthInBytes < minimum) {
      throw _failure(
        'backup_archive_too_short',
        'The backup ZIP file is incomplete.',
      );
    }
    final earliest = data.lengthInBytes - minimum - _maxCommentLength;
    final lowerBound = earliest < 0 ? 0 : earliest;
    for (
      var offset = data.lengthInBytes - minimum;
      offset >= lowerBound;
      offset -= 1
    ) {
      if (data.getUint32(offset, Endian.little) ==
          _endOfCentralDirectorySignature) {
        final commentLength = data.getUint16(offset + 20, Endian.little);
        if (offset + minimum + commentLength == data.lengthInBytes) {
          return offset;
        }
      }
    }
    throw _failure(
      'backup_archive_eocd_missing',
      'The backup ZIP file is corrupted.',
    );
  }

  static DatabaseFailure _failure(String code, String message) =>
      DatabaseFailure(
        kind: DatabaseFailureKind.backupValidation,
        operationCode: code,
        safeMessage: message,
        retryable: false,
      );
}
