import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_story_layout_geometry_service.dart';

void main() {
  const service = TravelBookStoryLayoutGeometryService();

  test(
    'story photo rectangle preserves source aspect ratio without overlap',
    () {
      const ratios = <double>[
        0.08,
        0.12,
        0.35,
        0.56,
        0.75,
        1.0,
        1.45,
        2.4,
        3.8,
        8.0,
        12.0,
      ];
      for (final ratio in ratios) {
        final geometry = service.resolve(
          availableWidth: 1940,
          availableHeight: 1305,
          photoAspectRatio: ratio,
          requestedGap: 46,
        );
        expect(geometry.photoAspectRatio, closeTo(ratio, 1e-10));
        expect(geometry.photoLeft, greaterThanOrEqualTo(0));
        expect(geometry.photoTop, greaterThanOrEqualTo(0));
        expect(
          geometry.photoLeft + geometry.photoWidth,
          lessThanOrEqualTo(1940),
        );
        expect(
          geometry.photoTop + geometry.photoHeight,
          lessThanOrEqualTo(1305),
        );
        expect(
          geometry.textWidth + geometry.gap,
          lessThanOrEqualTo(geometry.photoLeft + 1e-8),
          reason: 'text and photo must not collide for ratio=$ratio',
        );
      }
    },
  );

  test(
    'portrait photo grows narrative column instead of creating a white landscape slot',
    () {
      final portrait = service.resolve(
        availableWidth: 1940,
        availableHeight: 1305,
        photoAspectRatio: 9 / 16,
        requestedGap: 46,
      );
      final landscape = service.resolve(
        availableWidth: 1940,
        availableHeight: 1305,
        photoAspectRatio: 16 / 9,
        requestedGap: 46,
      );

      expect(portrait.photoHeight, closeTo(1305, 1e-8));
      expect(portrait.textWidth, greaterThan(landscape.textWidth));
      expect(
        portrait.photoWidth / portrait.photoHeight,
        closeTo(9 / 16, 1e-10),
      );
    },
  );

  test('extreme archival ratios remain exact rather than being normalized', () {
    for (final ratio in <double>[0.05, 0.12, 8.0, 20.0]) {
      final geometry = service.resolve(
        availableWidth: 1940,
        availableHeight: 1305,
        photoAspectRatio: ratio,
        requestedGap: 46,
      );
      expect(geometry.photoAspectRatio, closeTo(ratio, 1e-10));
      expect(geometry.photoWidth, greaterThan(0));
      expect(geometry.photoHeight, greaterThan(0));
      expect(geometry.photoLeft + geometry.photoWidth, lessThanOrEqualTo(1940));
      expect(geometry.photoTop + geometry.photoHeight, lessThanOrEqualTo(1305));
    }
  });

  test('invalid aspect ratios are sanitized deterministically', () {
    for (final ratio in <double>[0, -1, double.infinity, double.nan]) {
      final geometry = service.resolve(
        availableWidth: 1000,
        availableHeight: 700,
        photoAspectRatio: ratio,
      );
      expect(geometry.photoAspectRatio, closeTo(1, 1e-10));
    }
  });
}
