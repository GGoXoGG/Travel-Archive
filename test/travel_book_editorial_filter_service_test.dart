import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editorial_filter_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';

void main() {
  group('TravelBookEditorialFilterService', () {
    const service = TravelBookEditorialFilterService();

    test('numeric-only title falls back to place-centric heading', () {
      final assessment = service.assessMemory(
        SourceMemory(
          id: 'm1',
          title: '48383',
          note: 'A valid reflective note about the day in Rome.',
          date: DateTime(2024, 10, 12),
          poiName: 'Colosseum',
          placeName: 'Rome',
          countryName: 'Italy',
        ),
      );

      expect(assessment.weakTitle, isTrue);
      expect(assessment.displayTitle, 'Colosseum');
    });

    test('gibberish note is treated as weak and suppressed', () {
      final assessment = service.assessMemory(
        SourceMemory(
          id: 'm2',
          title: 'Walk',
          note: 'fkfkffkfkfldldldl',
          date: DateTime(2024, 10, 12),
          placeName: 'Winnipeg',
          countryName: 'Canada',
        ),
      );

      expect(assessment.weakNote, isTrue);
      expect(assessment.displayNote, isNull);
      expect(assessment.prefersMinimalCaption, isFalse);
    });

    test('repeated low-information title falls back to place and date', () {
      final assessment = service.assessMemory(
        SourceMemory(
          id: 'm2b',
          title: 'gol gol 2',
          note: 'A short but valid note about the stop in Winnipeg.',
          date: DateTime(2024, 10, 12),
          placeName: 'Winnipeg',
          countryName: 'Canada',
        ),
      );

      expect(assessment.weakTitle, isTrue);
      expect(assessment.displayTitle, startsWith('Winnipeg - '));
      expect(assessment.displayTitle, isNot('gol gol 2'));
    });

    test('valid multilingual title and note are preserved', () {
      final assessment = service.assessMemory(
        SourceMemory(
          id: 'm3',
          title: '旅の朝',
          note: '朝の光が川に反射して、街全体が静かに見えた。',
          date: DateTime(2024, 10, 12),
          placeName: 'Tokyo',
          countryName: 'Japan',
        ),
      );

      expect(assessment.weakTitle, isFalse);
      expect(assessment.weakNote, isFalse);
      expect(assessment.displayTitle, '旅の朝');
      expect(assessment.displayNote, isNotNull);
    });
  });
}
