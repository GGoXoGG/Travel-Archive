import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/gallery/presentation/gallery_justified_layout.dart';

void main() {
  group('gallery justified layout', () {
    test('landscape receives more width while portrait stays vertical', () {
      final rows = buildGalleryJustifiedRows(
        aspectRatios: const <double>[16 / 9, 9 / 16, 1],
        availableWidth: 382,
      );

      expect(rows, hasLength(2));
      final mixedRow = rows.first;
      expect(mixedRow.cells, hasLength(2));
      expect(
        mixedRow.cells.first.width,
        greaterThan(mixedRow.cells.last.width * 2),
      );
      expect(mixedRow.cells.first.width, greaterThan(mixedRow.height));
      expect(mixedRow.cells.last.width, lessThan(mixedRow.height));
      expect(
        mixedRow.cells.fold<double>(0, (sum, cell) => sum + cell.width) +
            GalleryJustifiedLayoutTokens.spacing,
        closeTo(382, 0.01),
      );
    });

    test('two landscapes share a wide, fully justified row', () {
      final rows = buildGalleryJustifiedRows(
        aspectRatios: const <double>[16 / 9, 16 / 9],
        availableWidth: 382,
      );

      expect(rows, hasLength(1));
      final row = rows.single;
      expect(row.cells, hasLength(2));
      expect(row.cells.first.width, greaterThan(row.height));
      expect(
        row.cells.fold<double>(0, (sum, cell) => sum + cell.width) +
            GalleryJustifiedLayoutTokens.spacing,
        closeTo(382, 0.01),
      );
    });

    test('incomplete portrait row is not stretched to screen height', () {
      final row = buildGalleryJustifiedRows(
        aspectRatios: const <double>[9 / 16],
        availableWidth: 382,
      ).single;

      expect(row.height, GalleryJustifiedLayoutTokens.targetRowHeight);
      expect(row.cells.single.width, lessThan(row.height));
    });

    test('extreme ratios retain exact source geometry in dedicated rows', () {
      final rows = buildGalleryJustifiedRows(
        aspectRatios: const [0.125, 8],
        availableWidth: 382,
      );
      expect(rows, hasLength(2));
      expect(
        rows.first.cells.single.width / rows.first.height,
        closeTo(.125, .0001),
      );
      expect(
        rows.last.cells.single.width / rows.last.height,
        closeTo(8, .0001),
      );
    });
  });
}
