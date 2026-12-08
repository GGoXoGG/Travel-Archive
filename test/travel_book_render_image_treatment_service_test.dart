import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_image_treatment_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_presentation_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookRenderImageTreatmentService', () {
    const presentation = TravelBookRenderPresentationService();
    const service = TravelBookRenderImageTreatmentService();

    test('main editorial photo uses neutral paper backdrop', () {
      final tone = presentation.resolvePageTone(
        templateId: TravelBookTemplateId.memoryHeroCaption,
        pageKind: TravelBookPageKind.memory,
        variant: TravelBookLayoutVariant.heroCaptionStory,
      );
      final treatment = service.resolveMainPhoto(
        tonePresentation: tone,
        photoAspectRatio: 1.5,
        slotAspectRatio: 1.36,
      );

      expect(treatment.backdropMode, PhotoBackdropMode.neutralPaper);
      expect(treatment.fitMode, MainPhotoFitMode.containNeutral);
    });

    test('main image never crops, even when aspect delta is low', () {
      final tone = presentation.resolvePageTone(
        templateId: TravelBookTemplateId.coverHero,
        pageKind: TravelBookPageKind.cover,
      );
      final mismatchTreatment = service.resolveMainPhoto(
        tonePresentation: tone,
        photoAspectRatio: 0.8,
        slotAspectRatio: 1.42,
      );
      final matchingTreatment = service.resolveMainPhoto(
        tonePresentation: tone,
        photoAspectRatio: 1.46,
        slotAspectRatio: 1.42,
      );

      expect(mismatchTreatment.fitMode, MainPhotoFitMode.containNeutral);
      expect(matchingTreatment.fitMode, MainPhotoFitMode.containNeutral);
      expect(matchingTreatment.backdropMode, PhotoBackdropMode.neutralPaper);
    });

    test('secondary cells use muted dominant at low opacity', () {
      final treatment = service.resolveSecondaryPhoto(
        tone: PresentationTone.recap,
      );

      expect(treatment.backdropMode, PhotoBackdropMode.mutedDominant);
      expect(treatment.fitMode, MainPhotoFitMode.containNeutral);
      expect(treatment.dominantColorOpacity, lessThanOrEqualTo(0.08));
      expect(treatment.dominantColorSaturation, lessThanOrEqualTo(0.65));
    });

    test('secondary preferCover is ignored for no-crop policy', () {
      final treatment = service.resolveSecondaryPhoto(
        tone: PresentationTone.photoLed,
        preferCover: true,
      );

      expect(treatment.fitMode, MainPhotoFitMode.containNeutral);
      expect(treatment.backdropMode, PhotoBackdropMode.mutedDominant);
    });
  });
}
