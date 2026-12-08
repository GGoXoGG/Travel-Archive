import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/rendering/travel_book_photo_resolver.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';

void main() {
  const resolver = TravelBookPhotoResolver();
  const photo = PhotoBlock(
    slot: 0,
    photoId: 'id',
    localPath: 'original.jpg',
    thumbnailPath: 'thumb.jpg',
    width: 1,
    height: 1,
    aspectRatio: 1,
  );

  test(
    'preserves preview thumbnail-first and export original-first policies',
    () {
      expect(resolver.previewPath(photo), 'thumb.jpg');
      expect(resolver.exportPath(photo), 'original.jpg');
    },
  );

  test('uses the remaining valid path when a preferred asset is missing', () {
    expect(
      resolver.firstUsablePath([' ', null, 'fallback.jpg']),
      'fallback.jpg',
    );
  });

  test('summary previews prefer thumbnails while export prefers originals', () {
    const image = SummaryEditorialPreviewImage(
      photoId: 'summary-photo',
      localPath: 'summary-original.jpg',
      thumbnailPath: 'summary-thumb.jpg',
    );

    expect(resolver.summaryImagePreviewPath(image), 'summary-thumb.jpg');
    expect(resolver.summaryImageExportPath(image), 'summary-original.jpg');
  });
}
