import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/database_failure.dart';
import 'package:travel_archive/core/services/backup_archive_policy.dart';

void main() {
  group('BackupArchivePolicy', () {
    const policy = BackupArchivePolicy(
      maxCompressedBytes: 1024 * 1024,
      maxExpandedBytes: 1024 * 1024,
      maxDatabaseBytes: 512 * 1024,
      maxMediaEntryBytes: 256 * 1024,
      maxMetadataBytes: 16 * 1024,
      maxEntryCount: 20,
    );

    test('accepts the exact current archive structure', () {
      final bytes = _encode(<ArchiveFile>[
        _file(BackupArchivePolicy.databaseEntryName, <int>[1, 2, 3]),
        _file(
          BackupArchivePolicy.metadataEntryName,
          utf8.encode('{"schemaVersion":18}'),
        ),
        _file('photos/photo.jpg', <int>[4, 5]),
      ]);

      final report = policy.inspectZipBytes(bytes);
      final decoded = ZipDecoder().decodeBytes(bytes, verify: true);
      policy.validateDecodedArchive(decoded);

      expect(report.entryCount, 3);
      expect(report.expandedBytes, greaterThan(0));
    });

    test('file-backed preflight keeps the same structural verdict', () async {
      final directory = await Directory.systemTemp.createTemp(
        'memory_map_backup_preflight_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final archive = File('${directory.path}/backup.zip');
      await archive.writeAsBytes(
        _encode(<ArchiveFile>[
          _file(BackupArchivePolicy.databaseEntryName, <int>[1, 2, 3]),
          _file(BackupArchivePolicy.metadataEntryName, utf8.encode('{}')),
          _file('photos/photo.jpg', <int>[4, 5]),
        ]),
        flush: true,
      );

      final report = await policy.inspectZipFile(archive);

      expect(report.entryCount, 3);
      expect(report.expandedBytes, greaterThan(0));
    });

    test('rejects traversal paths before extraction', () {
      final bytes = _encode(<ArchiveFile>[
        _file(BackupArchivePolicy.databaseEntryName, <int>[1]),
        _file(BackupArchivePolicy.metadataEntryName, utf8.encode('{}')),
        _file('photos/../escape.jpg', <int>[2]),
      ]);

      expect(
        () => policy.inspectZipBytes(bytes),
        throwsA(_failureCode('backup_archive_traversal_path')),
      );
    });

    test('rejects duplicate normalized entries', () {
      final bytes = _encode(<ArchiveFile>[
        _file(BackupArchivePolicy.databaseEntryName, <int>[1]),
        _file(BackupArchivePolicy.metadataEntryName, utf8.encode('{}')),
        _file('photos/a.jpg', <int>[2]),
        // ZipEncoder coalesces byte-for-byte duplicate names. A trailing
        // slash retains a distinct central-directory entry while normalizing
        // to the same path, exercising the preflight duplicate-path guard.
        _file('photos/a.jpg/', <int>[3]),
      ]);

      expect(
        () => policy.inspectZipBytes(bytes),
        throwsA(_failureCode('backup_archive_duplicate_entry')),
      );
    });

    test('rejects reference databases and unexpected files', () {
      final bytes = _encode(<ArchiveFile>[
        _file(BackupArchivePolicy.databaseEntryName, <int>[1]),
        _file(BackupArchivePolicy.metadataEntryName, utf8.encode('{}')),
        _file('ref.db', <int>[2]),
      ]);

      expect(
        () => policy.inspectZipBytes(bytes),
        throwsA(_failureCode('backup_archive_entry_not_allowed')),
      );
    });

    test('requires exactly one metadata file', () {
      final bytes = _encode(<ArchiveFile>[
        _file(BackupArchivePolicy.databaseEntryName, <int>[1]),
      ]);

      expect(
        () => policy.inspectZipBytes(bytes),
        throwsA(_failureCode('backup_archive_metadata_count_invalid')),
      );
    });

    test('rejects a local-header filename mismatch', () {
      final bytes = Uint8List.fromList(
        _encode(<ArchiveFile>[
          _file(BackupArchivePolicy.databaseEntryName, <int>[1]),
          _file(BackupArchivePolicy.metadataEntryName, utf8.encode('{}')),
        ]),
      );
      // First local filename starts at offset 30 for archives generated here.
      bytes[30] = bytes[30] == 0x6d ? 0x6e : 0x6d;

      expect(
        () => policy.inspectZipBytes(bytes),
        throwsA(_failureCode('backup_archive_filename_mismatch')),
      );
    });

    test('rejects multiple central entries that reuse one local header', () {
      final bytes = Uint8List.fromList(
        _encode(<ArchiveFile>[
          _file(BackupArchivePolicy.databaseEntryName, <int>[1]),
          _file(BackupArchivePolicy.metadataEntryName, utf8.encode('{}')),
        ]),
      );
      final firstCentral = _findSignature(bytes, 0x02014b50);
      final secondCentral = _findSignature(
        bytes,
        0x02014b50,
        start: firstCentral + 4,
      );
      expect(firstCentral, isNonNegative);
      expect(secondCentral, isNonNegative);
      for (var offset = 0; offset < 4; offset += 1) {
        bytes[secondCentral + 42 + offset] = bytes[firstCentral + 42 + offset];
      }

      expect(
        () => policy.inspectZipBytes(bytes),
        throwsA(_failureCode('backup_archive_local_header_reused')),
      );
    });

    test('rejects unsupported data-descriptor flags', () {
      final bytes = Uint8List.fromList(
        _encode(<ArchiveFile>[
          _file(BackupArchivePolicy.databaseEntryName, <int>[1]),
          _file(BackupArchivePolicy.metadataEntryName, utf8.encode('{}')),
        ]),
      );
      final central = _findSignature(bytes, 0x02014b50);
      expect(central, isNonNegative);
      final local = _readUint32(bytes, central + 42);
      // General-purpose bit 3 signals a trailing data descriptor. Travel Archive
      // backups never generate it, so both headers must reject it.
      bytes[central + 8] |= 0x08;
      bytes[local + 6] |= 0x08;

      expect(
        () => policy.inspectZipBytes(bytes),
        throwsA(_failureCode('backup_archive_flags_unsupported')),
      );
    });

    test('rejects Unix symbolic-link entries', () {
      final bytes = Uint8List.fromList(
        _encode(<ArchiveFile>[
          _file(BackupArchivePolicy.databaseEntryName, <int>[1]),
          _file(BackupArchivePolicy.metadataEntryName, utf8.encode('{}')),
        ]),
      );
      final central = _findSignature(bytes, 0x02014b50);
      expect(central, isNonNegative);
      // Creator system = Unix (high byte of version-made-by).
      bytes[central + 5] = 3;
      // External attributes high 16 bits = Unix symlink mode 0120000.
      bytes[central + 40] = 0x00;
      bytes[central + 41] = 0xa0;

      expect(
        () => policy.inspectZipBytes(bytes),
        throwsA(_failureCode('backup_archive_symlink_unsupported')),
      );
    });
  });
}

ArchiveFile _file(String name, List<int> bytes) =>
    ArchiveFile(name, bytes.length, bytes);

List<int> _encode(List<ArchiveFile> files) {
  final archive = Archive();
  for (final file in files) {
    archive.addFile(file);
  }
  return ZipEncoder().encode(archive);
}

Matcher _failureCode(String code) => isA<DatabaseFailure>().having(
  (failure) => failure.operationCode,
  'operationCode',
  code,
);

int _findSignature(List<int> bytes, int signature, {int start = 0}) {
  for (var index = start; index <= bytes.length - 4; index += 1) {
    final value =
        bytes[index] |
        (bytes[index + 1] << 8) |
        (bytes[index + 2] << 16) |
        (bytes[index + 3] << 24);
    if (value == signature) return index;
  }
  return -1;
}

int _readUint32(List<int> bytes, int offset) =>
    bytes[offset] |
    (bytes[offset + 1] << 8) |
    (bytes[offset + 2] << 16) |
    (bytes[offset + 3] << 24);
