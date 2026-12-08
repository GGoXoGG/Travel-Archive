import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_cover_layout_service.dart';

void main() {
  const service = TravelBookCoverLayoutService();

  Uint8List image(int width, int height, int Function(int x, int y) value) {
    final bytes = Uint8List(width * height * 4);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final offset = (y * width + x) * 4;
        final channel = value(x, y);
        bytes[offset] = channel;
        bytes[offset + 1] = channel;
        bytes[offset + 2] = channel;
        bytes[offset + 3] = 255;
      }
    }
    return bytes;
  }

  TravelBookCoverAppearanceDecision decision(
    Uint8List rgba, {
    int width = 100,
    int height = 100,
    double aspect = 1,
    int titleLength = 18,
  }) {
    final layout = service.resolvePosterLayout(
      canvasWidth: 1200,
      canvasHeight: 800,
      titleLength: titleLength,
      photoAspectRatio: aspect,
    );
    return service.resolveAppearanceFromRgba(
      rgba: rgba,
      imageWidth: width,
      imageHeight: height,
      layout: layout,
      backgroundColorHex: '#F8F4EE',
    );
  }

  test('dark and bright images select contrasting title colors', () {
    expect(decision(image(100, 100, (_, _) => 18)).textHex, '#FFFFFF');
    expect(decision(image(100, 100, (_, _) => 245)).textHex, '#111111');
  });

  test('title-region luminance wins over the opposite image edge', () {
    final brightTop = image(100, 100, (_, y) => y < 74 ? 245 : 12);
    final darkTop = image(100, 100, (_, y) => y < 74 ? 12 : 245);
    expect(decision(brightTop).textHex, '#111111');
    expect(decision(darkTop).textHex, '#FFFFFF');
  });

  test('busy low-contrast title region receives a restrained fallback', () {
    final busy = image(100, 100, (x, y) => (x + y).isEven ? 105 : 150);
    final result = decision(busy);
    expect(result.needsScrim, isTrue);
    expect(result.scrimOpacity, inInclusiveRange(0.10, 0.46));
    expect(result.localContrast, greaterThanOrEqualTo(4.5));
  });

  test('portrait, square, landscape and panoramic photos remain contained', () {
    for (final aspect in [0.35, 0.55, 1.0, 1.9, 4.0]) {
      final layout = service.resolvePosterLayout(
        canvasWidth: 1200,
        canvasHeight: 800,
        titleLength: 80,
        photoAspectRatio: aspect,
      );
      expect(layout.imageRect.left, greaterThanOrEqualTo(0));
      expect(layout.imageRect.top, greaterThanOrEqualTo(0));
      expect(layout.imageRect.right, lessThanOrEqualTo(1200));
      expect(layout.imageRect.bottom, lessThanOrEqualTo(800));
      expect(layout.imageRect.overlaps(layout.overlayRect), isFalse);
      expect(
        layout.imageRect.width / layout.imageRect.height,
        closeTo(aspect, 0.001),
      );
      expect(layout.titleFontSize, lessThanOrEqualTo(54));
    }
  });
}
