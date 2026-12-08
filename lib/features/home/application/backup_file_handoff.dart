import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

const _backupFilesChannel = MethodChannel('com.travelarchive.app/backup_files');

/// Opens Android's Files destination picker (ACTION_CREATE_DOCUMENT) and
/// streams the prepared archive into the selected document. This deliberately
/// does not use the share sheet, so "Save to Files" and "Share backup" remain
/// distinct user actions.
Future<bool> saveBackupToAndroidFiles({
  required File source,
  required String displayName,
}) async {
  if (!await source.exists()) {
    throw FileSystemException('Backup source does not exist', source.path);
  }
  final saved = await _backupFilesChannel
      .invokeMethod<bool>('saveBackupToFiles', <String, Object?>{
        'sourcePath': source.path,
        'displayName': displayName,
        'mimeType': displayName.toLowerCase().endsWith('.zip')
            ? 'application/zip'
            : 'application/octet-stream',
      });
  return saved ?? false;
}

/// Persists a generated backup through a verified temporary file and an
/// atomic rename in the destination directory.
///
/// The source export remains untouched. Existing destination bytes are kept
/// until the new copy has been completely streamed and length-verified.
Future<File> persistBackupFileAtomically({
  required File source,
  required File destination,
}) async {
  if (!await source.exists()) {
    throw FileSystemException('Backup source does not exist', source.path);
  }

  final sourcePath = _normalizedAbsolutePath(source.path);
  final destinationPath = _normalizedAbsolutePath(destination.path);
  if (sourcePath == destinationPath) return source;

  await destination.parent.create(recursive: true);
  final nonce = '${DateTime.now().microsecondsSinceEpoch}-$pid';
  final partial = File('${destination.path}.part-$nonce');
  final previous = File('${destination.path}.previous-$nonce');
  var previousMoved = false;

  try {
    await source.openRead().pipe(partial.openWrite(mode: FileMode.writeOnly));
    final sourceLength = await source.length();
    final partialLength = await partial.length();
    if (sourceLength != partialLength) {
      throw FileSystemException(
        'Backup copy length mismatch ($partialLength/$sourceLength)',
        partial.path,
      );
    }

    if (await destination.exists()) {
      await destination.rename(previous.path);
      previousMoved = true;
    }

    try {
      await partial.rename(destination.path);
    } catch (_) {
      if (previousMoved && await previous.exists()) {
        await previous.rename(destination.path);
        previousMoved = false;
      }
      rethrow;
    }

    if (previousMoved) {
      await _deleteIfExistsBestEffort(previous);
      previousMoved = false;
    }
    return destination;
  } finally {
    await _deleteIfExistsBestEffort(partial);
    if (previousMoved &&
        await previous.exists() &&
        !await destination.exists()) {
      try {
        await previous.rename(destination.path);
        previousMoved = false;
      } catch (_) {
        // Preserve the previous bytes under their recovery name rather than
        // hiding the primary publication error.
      }
    }
    if (await destination.exists()) {
      await _deleteIfExistsBestEffort(previous);
    }
  }
}

Future<void> _deleteIfExistsBestEffort(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } catch (_) {
    // Cleanup must not invalidate an already verified and published backup.
  }
}

String _normalizedAbsolutePath(String path) {
  final normalized = p.normalize(p.absolute(path));
  return Platform.isWindows ? normalized.toLowerCase() : normalized;
}
