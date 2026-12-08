import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class MediaTrashFile {
  final String originalPath;
  final String trashPath;

  const MediaTrashFile({required this.originalPath, required this.trashPath});

  Map<String, Object?> toJson() => {
    'originalPath': originalPath,
    'trashPath': trashPath,
  };

  factory MediaTrashFile.fromJson(Map<String, Object?> json) {
    return MediaTrashFile(
      originalPath: json['originalPath']! as String,
      trashPath: json['trashPath']! as String,
    );
  }
}

/// Verifies that a Trash operation still contains exactly the files recorded
/// in its durable snapshot. A mismatch is never repaired by deleting the
/// directory: it is an ownership/recovery boundary and must stay in Trash.
class MediaTrashPurgeVerification {
  const MediaTrashPurgeVerification._({
    required this.isSafe,
    required this.requiresRecovery,
  });

  const MediaTrashPurgeVerification.safe()
    : this._(isSafe: true, requiresRecovery: false);

  const MediaTrashPurgeVerification.blocked()
    : this._(isSafe: false, requiresRecovery: false);

  const MediaTrashPurgeVerification.recoveryRequired()
    : this._(isSafe: false, requiresRecovery: true);

  final bool isSafe;
  final bool requiresRecovery;
}

/// Keeps application-owned media on the same filesystem while trashed so a
/// rename is normally atomic. A copy/delete fallback is explicit and only used
/// when a platform provider rejects the rename.
class MediaTrashService {
  final Future<Directory> Function() _documentsDirectoryProvider;

  MediaTrashService({Future<Directory> Function()? documentsDirectoryProvider})
    : _documentsDirectoryProvider =
          documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  Future<List<MediaTrashFile>> moveToTrash({
    required String operationId,
    required Iterable<String?> paths,
  }) async {
    final documents = await _documentsDirectoryProvider();
    final root = await _trashDirectory(operationId);
    await root.create(recursive: true);
    final moved = <MediaTrashFile>[];
    var index = 0;
    try {
      for (final rawPath in paths) {
        final originalPath = rawPath?.trim();
        if (originalPath == null || originalPath.isEmpty) continue;
        // A picked image is copied into the application directory before it
        // becomes a Photo. Never move an external/user-library path merely
        // because a legacy database row happens to point to it.
        if (!_isWithin(documents.path, originalPath)) {
          throw FileSystemException(
            'Refusing to trash media outside the application directory',
            originalPath,
          );
        }
        final source = File(originalPath);
        final target = File(
          p.join(
            root.path,
            '${index.toString().padLeft(4, '0')}_${p.basename(source.path)}',
          ),
        );
        index += 1;
        if (!await source.exists()) continue;
        await _move(source, target);
        moved.add(
          MediaTrashFile(originalPath: source.path, trashPath: target.path),
        );
      }
      return moved;
    } catch (_) {
      await restore(moved);
      rethrow;
    }
  }

  /// Reconstructs the subset already staged by an interrupted deterministic
  /// [moveToTrash] call. This closes the process-death window before the
  /// returned file list can be persisted in SQLite.
  Future<List<MediaTrashFile>> discoverInterruptedMove({
    required String operationId,
    required Iterable<String?> paths,
  }) async {
    final root = await _trashDirectory(operationId);
    if (!await root.exists()) return const <MediaTrashFile>[];
    final discovered = <MediaTrashFile>[];
    var index = 0;
    for (final rawPath in paths) {
      final originalPath = rawPath?.trim();
      if (originalPath == null || originalPath.isEmpty) continue;
      final trashPath = p.join(
        root.path,
        '${index.toString().padLeft(4, '0')}_${p.basename(originalPath)}',
      );
      index += 1;
      if (await File(trashPath).exists()) {
        discovered.add(
          MediaTrashFile(originalPath: originalPath, trashPath: trashPath),
        );
      }
    }
    return discovered;
  }

  /// Restores staged files atomically where supported. A missing staged file
  /// is a recovery condition, not a successful restore: silently skipping it
  /// would recreate the database relationship while losing user media.
  Future<void> restore(
    Iterable<MediaTrashFile> files, {
    bool requireEveryFile = true,
  }) async {
    for (final item in files) {
      final source = File(item.trashPath);
      if (!await source.exists()) {
        if (requireEveryFile) {
          throw FileSystemException('Staged media is missing', item.trashPath);
        }
        continue;
      }
      final target = File(item.originalPath);
      await target.parent.create(recursive: true);
      if (await target.exists()) {
        throw FileSystemException(
          'Cannot restore over an existing file',
          target.path,
        );
      }
      await _move(source, target);
    }
  }

  /// Compensates a failed database restore by putting the just-restored files
  /// back at their original Trash paths. This is the inverse of [restore] and
  /// never deletes a file that it cannot first move safely.
  Future<void> returnToTrash(
    Iterable<MediaTrashFile> files, {
    bool requireEveryFile = true,
  }) async {
    for (final item in files) {
      final source = File(item.originalPath);
      if (!await source.exists()) {
        if (requireEveryFile) {
          throw FileSystemException(
            'Restored media is missing',
            item.originalPath,
          );
        }
        continue;
      }
      final target = File(item.trashPath);
      await target.parent.create(recursive: true);
      if (await target.exists()) {
        throw FileSystemException(
          'Cannot return over an existing Trash file',
          target.path,
        );
      }
      await _move(source, target);
    }
  }

  Future<void> purge(String operationId) async {
    final directory = await _trashDirectory(operationId);
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  /// The purge service calls this immediately before removing a staged Trash
  /// directory. It verifies both directions: every snapshot file exists and
  /// no unrecorded file, link or directory has appeared in the operation.
  Future<MediaTrashPurgeVerification> verifyPurgeFiles({
    required String operationId,
    required Iterable<MediaTrashFile> files,
    bool allowMissingFiles = false,
  }) async {
    try {
      final directory = await _trashDirectory(operationId);
      final documents = await _documentsDirectoryProvider();
      final directoryType = await FileSystemEntity.type(
        directory.path,
        followLinks: false,
      );
      if (directoryType != FileSystemEntityType.directory &&
          directoryType != FileSystemEntityType.notFound) {
        return const MediaTrashPurgeVerification.blocked();
      }
      final root = p.normalize(directory.path);
      final expected = <String>{};
      for (final file in files) {
        final original = file.originalPath.trim();
        final staged = p.normalize(file.trashPath.trim());
        if (original.isEmpty ||
            !p.isWithin(p.normalize(documents.path), p.normalize(original)) ||
            staged.isEmpty ||
            !p.isWithin(root, staged) ||
            !expected.add(staged)) {
          return const MediaTrashPurgeVerification.blocked();
        }
      }

      if (directoryType == FileSystemEntityType.notFound) {
        return allowMissingFiles
            ? const MediaTrashPurgeVerification.safe()
            : const MediaTrashPurgeVerification.recoveryRequired();
      }
      final actual = <String>{};
      await for (final entity in directory.list(
        recursive: true,
        followLinks: false,
      )) {
        // Nested folders and links are not created by [moveToTrash]. Treating
        // either as an owned media file would make an unverified deletion
        // possible.
        if (entity is! File || !actual.add(p.normalize(entity.path))) {
          return const MediaTrashPurgeVerification.blocked();
        }
      }
      return (allowMissingFiles
              ? expected.containsAll(actual)
              : actual.length == expected.length &&
                    actual.containsAll(expected))
          ? const MediaTrashPurgeVerification.safe()
          : const MediaTrashPurgeVerification.blocked();
    } on FileSystemException {
      return const MediaTrashPurgeVerification.recoveryRequired();
    }
  }

  Future<void> _move(File source, File target) async {
    try {
      await source.rename(target.path);
    } on FileSystemException {
      await source.copy(target.path);
      await source.delete();
    }
  }

  Future<Directory> _trashDirectory(String operationId) async {
    if (operationId.trim().isEmpty ||
        operationId == '.' ||
        operationId == '..' ||
        p.isAbsolute(operationId) ||
        p.basename(operationId) != operationId) {
      throw FileSystemException('Invalid Trash operation identity');
    }
    final documents = await _documentsDirectoryProvider();
    return Directory(p.join(documents.path, '.memory_map_trash', operationId));
  }

  bool _isWithin(String parent, String child) {
    final normalizedParent = p.normalize(parent);
    final normalizedChild = p.normalize(child);
    return normalizedChild == normalizedParent ||
        p.isWithin(normalizedParent, normalizedChild);
  }
}
