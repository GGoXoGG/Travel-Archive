import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class FileManager {
  static Future<String> get _appDir async {
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  static Future<String> get _photosDir async {
    final base = await _appDir;
    final dir = Directory(p.join(base, 'photos'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  static Future<String> get _thumbsDir async {
    final base = await _appDir;
    final dir = Directory(p.join(base, 'thumbs'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  /// Save photo to `appDir/photos/<id>.jpg`, returns local path
  static Future<String> savePhoto(String photoId, File sourceFile) async {
    final photosDir = await _photosDir;
    final ext = p.extension(sourceFile.path).isNotEmpty
        ? p.extension(sourceFile.path)
        : '.jpg';
    final destPath = p.join(photosDir, '$photoId$ext');
    return (await persistStagedFile(
      destPath,
      write: (staging) async {
        await sourceFile.copy(staging.path);
        return true;
      },
    ))!;
  }

  /// Generate thumbnail sized for high-density 3-column grids.
  static Future<String?> generateThumbnail(
    String photoId,
    String sourcePath,
  ) async {
    final thumbsDir = await _thumbsDir;
    return persistStagedFile(
      p.join(thumbsDir, '$photoId.jpg'),
      write: (staging) async {
        final result = await FlutterImageCompress.compressAndGetFile(
          sourcePath,
          staging.path,
          minWidth: 480,
          minHeight: 480,
          quality: 88,
        );
        return result != null;
      },
    );
  }

  /// Publishes an app-owned file only after its writer and flush complete.
  /// The temporary file is in the destination directory, so a failed rename
  /// is a failed save, never a non-atomic copy over the final path.
  /// Returning false from [write] means an optional encoder produced no file.
  static Future<String?> persistStagedFile(
    String destinationPath, {
    required Future<bool> Function(File staging) write,
  }) async {
    final target = File(destinationPath);
    await target.parent.create(recursive: true);
    final staging = File(
      stagingPathFor(
        destinationPath,
        nonce: DateTime.now().microsecondsSinceEpoch,
      ),
    );
    try {
      if (!await write(staging)) return null;
      if (!await staging.exists()) {
        throw FileSystemException(
          'Media writer produced no staged file',
          staging.path,
        );
      }
      final handle = await staging.open(mode: FileMode.append);
      try {
        await handle.flush();
      } finally {
        await handle.close();
      }
      await staging.rename(target.path);
      return target.path;
    } finally {
      // Includes copy/encoder failures before they return a completed file.
      if (await staging.exists()) await staging.delete();
    }
  }

  /// Delete photo + thumbnail files
  static Future<void> deletePhotoFiles(
    String? localPath,
    String? thumbnailPath,
  ) async {
    if (localPath != null) {
      final file = File(localPath);
      if (await file.exists()) await file.delete();
    }
    if (thumbnailPath != null) {
      final file = File(thumbnailPath);
      if (await file.exists()) await file.delete();
    }
  }

  /// Delete all photo files for a list of photos (used in cascade)
  static Future<void> deleteMultiplePhotoFiles(
    List<Map<String, String?>> photoPaths,
  ) async {
    for (final paths in photoPaths) {
      await deletePhotoFiles(paths['localPath'], paths['thumbnailPath']);
    }
  }

  /// Save photo from a source path string (used by MemoryCreationService)
  static Future<String> savePhotoPath(String photoId, String sourcePath) async {
    return savePhoto(photoId, File(sourcePath));
  }

  /// Builds a same-directory temporary path without changing the file type.
  ///
  /// The extension must remain last because native encoders validate it
  /// before they create the file.
  static String stagingPathFor(String destinationPath, {required int nonce}) {
    final extension = p.extension(destinationPath);
    final fileName = p.basename(destinationPath);
    final stem = extension.isEmpty
        ? fileName
        : p.basenameWithoutExtension(destinationPath);
    return p.join(p.dirname(destinationPath), '$stem.staging-$nonce$extension');
  }

  /// Delete a file if it exists
  static Future<void> deleteIfExists(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
