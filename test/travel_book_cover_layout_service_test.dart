import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_cover_layout_service.dart';

void main() {
  group('TravelBookCoverLayoutService', () {
    const service = TravelBookCoverLayoutService();

    test('portrait photos are enlarged and centred without cropping', () {
      final layout = service.resolvePosterLayout(
        canvasWidth: 297,
        canvasHeight: 210,
        titleLength: 18,
        photoAspectRatio: 0.66,
      );

      expect(layout.imageRect.width, lessThan(297));
      expect(layout.imageRect.left, greaterThan(0));
      expect(layout.imageRect.height, closeTo(210 * 0.82, 0.001));
      expect(layout.imageRect.center.dy, closeTo(210 / 2, 0.001));
      expect(layout.imageRect.overlaps(layout.overlayRect), isFalse);
      expect(
        layout.imageRect.width / layout.imageRect.height,
        closeTo(0.66, 0.001),
      );
      expect(layout.backdropRect, const Rect.fromLTWH(0, 0, 297, 210));
    });

    test('landscape photos use the wider centred stage', () {
      final layout = service.resolvePosterLayout(
        canvasWidth: 297,
        canvasHeight: 210,
        titleLength: 18,
        photoAspectRatio: 1.8,
      );

      expect(layout.imageRect.width, greaterThan(297 * 0.70));
      expect(layout.imageRect.width, closeTo(297 * 0.74, 0.001));
      expect(layout.imageRect.height, lessThan(210));
      expect(layout.imageRect.top, greaterThan(layout.overlayRect.bottom));
      expect(layout.imageRect.bottom, lessThan(210));
    });

    test('no-photo layout preserves the editorial title and metadata grid', () {
      final layout = service.resolvePosterLayout(
        canvasWidth: 297,
        canvasHeight: 210,
        titleLength: 18,
      );

      expect(layout.imageRect, Rect.zero);
      expect(layout.overlayRect.top, closeTo(210 * 0.045, 0.001));
      expect(layout.overlayRect.bottom, greaterThan(layout.overlayRect.top));
      expect(layout.metadataRect.right, lessThanOrEqualTo(297));
      expect(layout.metadataRect.bottom, lessThanOrEqualTo(210));
    });

    test('text color switches for light and dark covers', () {
      expect(
        service.resolvePosterTextHex(backgroundColorHex: '#FFFFFF'),
        '#111111',
      );
      expect(
        service.resolvePosterTextHex(backgroundColorHex: '#1F2937'),
        '#FFFFFF',
      );
    });
  });
}
