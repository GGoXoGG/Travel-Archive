import '../../domain/travel_book_page_spec.dart';

/// Centralized, non-destructive photo-path policy. Preview prefers its
/// thumbnail; PDF export keeps the original-first policy unchanged.
class TravelBookPhotoResolver {
  const TravelBookPhotoResolver();

  String? firstUsablePath(Iterable<String?> candidates) {
    for (final candidate in candidates) {
      final trimmed = candidate?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  String? previewPath(PhotoBlock photo) =>
      firstUsablePath([photo.thumbnailPath, photo.localPath]);

  String? exportPath(PhotoBlock photo) =>
      firstUsablePath([photo.localPath, photo.thumbnailPath]);

  String? summaryImageExportPath(SummaryEditorialPreviewImage image) =>
      firstUsablePath([image.localPath, image.thumbnailPath]);

  String? summaryImagePreviewPath(SummaryEditorialPreviewImage image) =>
      firstUsablePath([image.thumbnailPath, image.localPath]);
}
