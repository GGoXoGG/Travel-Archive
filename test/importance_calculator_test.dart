import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/importance_calculator.dart';

void main() {
  group('ImportanceCalculator.calculate', () {
    test('treats PPLA stronger than PPLA2 and PPLA3', () {
      final ppla = ImportanceCalculator.calculate(
        population: 500000,
        isCapital: false,
        featureCode: 'PPLA',
      );
      final ppla2 = ImportanceCalculator.calculate(
        population: 500000,
        isCapital: false,
        featureCode: 'PPLA2',
      );
      final ppla3 = ImportanceCalculator.calculate(
        population: 500000,
        isCapital: false,
        featureCode: 'PPLA3',
      );

      expect(ppla, greaterThan(ppla2));
      expect(ppla2, greaterThan(ppla3));
    });

    test('fallback admin level bonus is weaker than explicit feature code', () {
      final fallbackAdmin1 = ImportanceCalculator.calculate(
        population: 500000,
        isCapital: false,
        featureCode: 'PPL',
        adminLevel: 1,
      );
      final explicitPpla = ImportanceCalculator.calculate(
        population: 500000,
        isCapital: false,
        featureCode: 'PPLA',
      );

      expect(explicitPpla, greaterThan(fallbackAdmin1));
    });
  });
}
