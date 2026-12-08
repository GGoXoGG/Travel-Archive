import 'dart:io';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../operations/reversible_operation.dart';
import '../utils/file_manager.dart';
import 'media_reference_store.dart';

typedef ThumbnailGenerator = Future<String?> Function(String id, String path);

class RecoveredPhotoDerivative {
  final String photoId;
  final String thumbnailPath;
  final bool regenerated;

  const RecoveredPhotoDerivative({
    required this.photoId,
    required this.thumbnailPath,
    required this.regenerated,
  });
}

/// Recovers an absent/broken derivative without ever rewriting the original.
/// It is deliberately injectable so disk-full and encoder failure paths can
/// be tested without the platform compressor.
class PhotoDerivativeRecoveryService {
  final AppDatabase _db;
  final MediaReferenceStore _references;
  final ThumbnailGenerator _generateThumbnail;

  PhotoDerivativeRecoveryService({
    required AppDatabase database,
    required MediaReferenceStore references,
    ThumbnailGenerator? generateThumbnail,
  }) : _db = database,
       _references = references,
       _generateThumbnail = generateThumbnail ?? FileManager.generateThumbnail;

  Future<OperationResult<RecoveredPhotoDerivative>> ensureThumbnail(
    String photoId,
  ) async {
    final row = await _db
        .customSelect(
          '''SELECT id, local_path, thumbnail_path FROM photos WHERE id = ? LIMIT 1''',
          variables: [Variable.withString(photoId)],
        )
        .getSingleOrNull();
    if (row == null) {
      return OperationRejected(
        operationId: photoId,
        reason: 'This photo no longer exists.',
      );
    }
    final original = row.read<String>('local_path');
    final current = row.readNullable<String>('thumbnail_path');
    if (current != null && current.isNotEmpty && await File(current).exists()) {
      return OperationSuccess(
        operationId: photoId,
        value: RecoveredPhotoDerivative(
          photoId: photoId,
          thumbnailPath: current,
          regenerated: false,
        ),
      );
    }
    if (!await File(original).exists()) {
      return OperationFailed(
        operationId: photoId,
        safeMessage:
            'The original photo is unavailable, so its preview cannot be rebuilt.',
      );
    }
    if (current != null && current.isNotEmpty) {
      await _references.markDerivativePartial(current);
    }
    try {
      final recovered = await _generateThumbnail(photoId, original);
      if (recovered == null ||
          recovered.trim().isEmpty ||
          !await File(recovered).exists()) {
        return OperationFailed(
          operationId: photoId,
          safeMessage: 'The photo preview could not be rebuilt.',
        );
      }
      await _db.customStatement(
        'UPDATE photos SET thumbnail_path = ? WHERE id = ?',
        [recovered, photoId],
      );
      await _references.registerMemoryPhoto(
        photoId: photoId,
        localPath: original,
        thumbnailPath: recovered,
      );
      return OperationSuccess(
        operationId: photoId,
        value: RecoveredPhotoDerivative(
          photoId: photoId,
          thumbnailPath: recovered,
          regenerated: true,
        ),
      );
    } on FileSystemException {
      return OperationFailed(
        operationId: photoId,
        safeMessage:
            'There is not enough storage to rebuild the photo preview.',
      );
    } catch (_) {
      return OperationFailed(
        operationId: photoId,
        safeMessage: 'The photo preview could not be rebuilt.',
      );
    }
  }
}
