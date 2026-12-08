import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_layout_quality_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookLayoutQualityService', () {
    const service = TravelBookLayoutQualityService();

    test('empty hero caption fails', () {
      final assessment = service.assessMemoryLayout(
        templateId: TravelBookTemplateId.memoryHeroCaption,
        layoutVariant: null,
        photoCount: 1,
        primaryScore: 82,
        secondaryScore: 0,
        titleStrength: 18,
        noteStrength: 20,
        weakTitle: true,
        weakNote: true,
      );

      expect(assessment.failed, isTrue);
      expect(assessment.reason, 'hero_caption_empty_panel');
    });

    test('weak second duo photo fails layout quality check', () {
      final assessment = service.assessMemoryLayout(
        templateId: TravelBookTemplateId.memoryDuo,
        layoutVariant: TravelBookLayoutVariant.duoAsymmetric,
        photoCount: 2,
        primaryScore: 86,
        secondaryScore: 34,
        titleStrength: 72,
        noteStrength: 55,
        weakTitle: false,
        weakNote: false,
      );

      expect(assessment.failed, isTrue);
      expect(
        assessment.reason,
        anyOf('duo_secondary_too_weak', 'duo_asymmetric_underfilled'),
      );
    });

    test('small-trip section divider fails when underfilled', () {
      final assessment = service.assessSectionDivider(
        densityProfile: TripDensityProfile.small,
        hasPhoto: false,
        hasSummary: false,
        hasStats: true,
        memoryCount: 2,
      );

      expect(assessment.failed, isTrue);
      expect(assessment.reason, 'section_divider_underfilled');
    });
  });
}
