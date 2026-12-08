import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/widgets/adaptive_local_photo.dart';
import 'package:travel_archive/core/services/stat_drilldown_service.dart';

void main() {
  group('AdaptivePhotoGeometry', () {
    test('portrait frames are taller than landscape frames', () {
      final portrait = AdaptivePhotoGeometry.frameHeight(
        availableWidth: 382,
        aspectRatio: 9 / 16,
        minHeight: 220,
        maxHeight: 480,
      );
      final landscape = AdaptivePhotoGeometry.frameHeight(
        availableWidth: 382,
        aspectRatio: 16 / 9,
        minHeight: 220,
        maxHeight: 480,
      );

      expect(portrait, 480);
      expect(landscape, 220);
      expect(portrait, greaterThan(landscape));
    });

    test('thumbnail widths preserve orientation within safe bounds', () {
      final portrait = AdaptivePhotoGeometry.thumbnailWidth(
        height: 118,
        aspectRatio: 9 / 16,
        minWidth: 82,
        maxWidth: 206,
      );
      final landscape = AdaptivePhotoGeometry.thumbnailWidth(
        height: 118,
        aspectRatio: 16 / 9,
        minWidth: 82,
        maxWidth: 206,
      );

      expect(portrait, 82);
      expect(landscape, closeTo(206, 0.01));
    });

    test('cover decode width is screen-sized and bounded', () {
      final portrait = AdaptivePhotoGeometry.coverDecodeWidth(
        logicalWidth: 430,
        logicalHeight: 480,
        aspectRatio: 2252 / 4000,
        devicePixelRatio: 3,
      );
      final landscape = AdaptivePhotoGeometry.coverDecodeWidth(
        logicalWidth: 430,
        logicalHeight: 480,
        aspectRatio: 4000 / 2252,
        devicePixelRatio: 3,
      );
      final huge = AdaptivePhotoGeometry.coverDecodeWidth(
        logicalWidth: 2000,
        logicalHeight: 2000,
        aspectRatio: 2,
        devicePixelRatio: 4,
      );

      expect(portrait, 1290);
      expect(landscape, 2558);
      expect(huge, 4096);
    });
  });

  test('stats photo items expose persisted landscape and portrait ratios', () {
    PhotoGalleryItem item({required int width, required int height}) {
      return PhotoGalleryItem(
        photoId: '$width-$height',
        memoryId: 'memory',
        localPath: '/tmp/photo.jpg',
        thumbnailPath: null,
        memoryDate: DateTime(2026),
        width: width,
        height: height,
      );
    }

    expect(item(width: 1600, height: 900).aspectRatio, greaterThan(1));
    expect(item(width: 900, height: 1600).aspectRatio, lessThan(1));
  });
}
