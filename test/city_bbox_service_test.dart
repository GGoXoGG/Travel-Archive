import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/city_bbox_service.dart';

void main() {
  group('CityBboxService.build', () {
    test('small town gets small delta', () {
      final bbox = CityBboxService.build(
        lat: 40.0,
        lon: 29.0,
        population: 30000,
      );
      expect(bbox.delta, 0.02);
    });

    test('megacity gets large delta', () {
      final bbox = CityBboxService.build(
        lat: 41.0,
        lon: 28.9,
        population: 16000000,
      );
      expect(bbox.delta, 0.25);
    });

    test('bbox is symmetric around center', () {
      final bbox = CityBboxService.build(
        lat: 41.0,
        lon: 29.0,
        population: 100000,
      );
      expect(bbox.latMin, lessThan(41.0));
      expect(bbox.latMax, greaterThan(41.0));
      expect(bbox.lonMin, lessThan(29.0));
      expect(bbox.lonMax, greaterThan(29.0));
    });

    test('bbox values are clamped', () {
      final bbox = CityBboxService.build(
        lat: 84.99,
        lon: 179.99,
        population: 16000000,
      );
      expect(bbox.latMax, lessThanOrEqualTo(85.0));
      expect(bbox.lonMax, lessThanOrEqualTo(180.0));
    });
  });

  group('CityBboxService.gridCells', () {
    test('small city = 1 cell', () {
      final bbox = CityBboxService.build(
        lat: 48.8,
        lon: 2.3,
        population: 2000000,
      );
      final cells = CityBboxService.gridCells(bbox: bbox, population: 2000000);
      expect(cells.length, 1);
      expect(cells.first.latMin, bbox.latMin);
      expect(cells.first.latMax, bbox.latMax);
    });

    test('megacity = 4 cells (2x2)', () {
      final bbox = CityBboxService.build(
        lat: 41.0,
        lon: 28.9,
        population: 16000000,
      );
      final cells = CityBboxService.gridCells(bbox: bbox, population: 16000000);
      expect(cells.length, 4);
    });

    test('grid cells cover full bbox with no gaps', () {
      final bbox = CityBboxService.build(
        lat: 41.0,
        lon: 28.9,
        population: 16000000,
      );
      final cells = CityBboxService.gridCells(bbox: bbox, population: 16000000);

      final allLatMin = cells
          .map((c) => c.latMin)
          .reduce((a, b) => a < b ? a : b);
      final allLatMax = cells
          .map((c) => c.latMax)
          .reduce((a, b) => a > b ? a : b);
      final allLonMin = cells
          .map((c) => c.lonMin)
          .reduce((a, b) => a < b ? a : b);
      final allLonMax = cells
          .map((c) => c.lonMax)
          .reduce((a, b) => a > b ? a : b);

      expect(allLatMin, closeTo(bbox.latMin, 0.001));
      expect(allLatMax, closeTo(bbox.latMax, 0.001));
      expect(allLonMin, closeTo(bbox.lonMin, 0.001));
      expect(allLonMax, closeTo(bbox.lonMax, 0.001));
    });
  });

  group('CityBboxService.maxRadiusKm', () {
    test('small town = 6km', () {
      expect(CityBboxService.maxRadiusKm(50000), 6);
    });

    test('medium city = 12km', () {
      expect(CityBboxService.maxRadiusKm(300000), 12);
    });

    test('megacity = 40km', () {
      expect(CityBboxService.maxRadiusKm(16000000), 40);
    });
  });

  group('CityBboxService.limitPerCell', () {
    test('megacity = 60 per cell', () {
      expect(CityBboxService.limitPerCell(16000000), 60);
    });

    test('large city = 120', () {
      expect(CityBboxService.limitPerCell(3000000), 120);
    });

    test('small city = 80', () {
      expect(CityBboxService.limitPerCell(200000), 80);
    });
  });

  group('CityBboxService.rateFilter', () {
    test('megacity = 1 (include all rated)', () {
      expect(CityBboxService.rateFilter(16000000), 1);
    });

    test('others = 2', () {
      expect(CityBboxService.rateFilter(500000), 2);
    });
  });
}
