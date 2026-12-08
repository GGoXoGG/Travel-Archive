import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_stage_geometry_service.dart';

void main() {
  const geometry = TravelBookPhotoStageGeometryService();

  test('wide available surface constrains canonical stage by width', () {
    final size = geometry.fit(
      availableWidth: 730,
      availableHeight: 520,
      stageAspectRatio: 1.46,
    );

    expect(size.width, 730);
    expect(size.height, closeTo(500, 1e-9));
    expect(size.aspectRatio, closeTo(1.46, 1e-12));
  });

  test('short available surface constrains canonical stage by height', () {
    final size = geometry.fit(
      availableWidth: 800,
      availableHeight: 400,
      stageAspectRatio: 1.46,
    );

    expect(size.height, 400);
    expect(size.width, closeTo(584, 1e-9));
    expect(size.aspectRatio, closeTo(1.46, 1e-12));
  });

  test('preview and PDF scale changes cannot alter normalized stage ratio', () {
    final preview = geometry.fit(
      availableWidth: 730,
      availableHeight: 420,
      stageAspectRatio: 1.237,
    );
    final pdf = geometry.fit(
      availableWidth: 730 / 3.0,
      availableHeight: 420 / 3.0,
      stageAspectRatio: 1.237,
    );

    expect(preview.aspectRatio, closeTo(pdf.aspectRatio, 1e-12));
    expect(preview.width / pdf.width, closeTo(3, 1e-12));
    expect(preview.height / pdf.height, closeTo(3, 1e-12));
  });

  test(
    'invalid dimensions fail closed instead of reserving a phantom stage',
    () {
      for (final invalid in <double>[0, -1, double.infinity, double.nan]) {
        expect(
          () => geometry.fit(
            availableWidth: invalid,
            availableHeight: 400,
            stageAspectRatio: 1.46,
          ),
          throwsArgumentError,
        );
        expect(
          () => geometry.fit(
            availableWidth: 700,
            availableHeight: invalid,
            stageAspectRatio: 1.46,
          ),
          throwsArgumentError,
        );
        expect(
          () => geometry.fit(
            availableWidth: 700,
            availableHeight: 400,
            stageAspectRatio: invalid,
          ),
          throwsArgumentError,
        );
      }
    },
  );
}
