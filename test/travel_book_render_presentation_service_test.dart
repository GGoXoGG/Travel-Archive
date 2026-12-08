import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_presentation_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_adaptive_memory_surface_contract.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookRenderPresentationService', () {
    const service = TravelBookRenderPresentationService();

    test('caption presentations split compact editorial and story tones', () {
      final compact = service.resolveCaption(
        variant: TravelBookLayoutVariant.heroCaptionCompact,
        compact: false,
      );
      final editorial = service.resolveCaption(
        variant: TravelBookLayoutVariant.heroCaptionEditorial,
        compact: false,
      );
      final story = service.resolveCaption(
        variant: TravelBookLayoutVariant.heroCaptionStory,
        compact: false,
      );

      expect(compact.surfaceMode, CaptionSurfaceMode.compactCard);
      expect(editorial.surfaceMode, CaptionSurfaceMode.editorialPanel);
      expect(story.surfaceMode, CaptionSurfaceMode.openStory);
      expect(compact.tone, PresentationTone.editorial);
      expect(editorial.accentShapeMode, AccentShapeMode.panelAccent);
      expect(editorial.showAccentRule, isTrue);
      expect(story.titleSize, greaterThan(editorial.titleSize));
      expect(
        editorial.surfaceTintOpacity,
        greaterThan(compact.surfaceTintOpacity),
      );
      expect(
        story.maxTextWidthFactor *
            TravelBookAdaptiveMemorySurfaceContract.captionTextBaseWidth,
        TravelBookAdaptiveMemorySurfaceContract.openStoryTextWidth,
      );
      expect(
        story.maxTextWidthFactor,
        greaterThan(editorial.maxTextWidthFactor),
      );
      expect(compact.borderOpacity, lessThan(editorial.borderOpacity));
    });

    test('opener presentations differ for photo and summary led entries', () {
      final photoLead = service.resolveOpener(
        variant: TravelBookLayoutVariant.sectionPhotoHeavy,
        hasPhoto: true,
        hasSummary: false,
        compact: false,
      );
      final summaryLead = service.resolveOpener(
        variant: TravelBookLayoutVariant.sectionSummaryHeavy,
        hasPhoto: true,
        hasSummary: true,
        compact: false,
      );

      expect(photoLead.layoutMode, OpenerLayoutMode.photoLead);
      expect(summaryLead.layoutMode, OpenerLayoutMode.summaryLead);
      expect(photoLead.tone, PresentationTone.atlas);
      expect(summaryLead.accentShapeMode, AccentShapeMode.panelAccent);
      expect(summaryLead.textFlex, greaterThan(photoLead.textFlex));
      expect(
        summaryLead.panelTintOpacity,
        greaterThan(photoLead.panelTintOpacity),
      );
      expect(photoLead.photoDominance, greaterThan(summaryLead.photoDominance));
    });

    test('grid presentations differ for balanced dense curated and recap', () {
      final balanced = service.resolveGrid(
        variant: TravelBookLayoutVariant.quadBalanced,
        compact: false,
      );
      final dense = service.resolveGrid(
        variant: TravelBookLayoutVariant.quadDense,
        compact: false,
      );
      final curated = service.resolveGrid(
        variant: TravelBookLayoutVariant.quadCurated,
        compact: false,
      );
      final recap = service.resolveGrid(
        variant: TravelBookLayoutVariant.highlightsThree,
        compact: false,
      );
      final coverTone = service.resolvePageTone(
        templateId: TravelBookTemplateId.coverHero,
        pageKind: TravelBookPageKind.cover,
      );

      expect(balanced.gap, greaterThan(dense.gap));
      expect(balanced.tone, PresentationTone.photoLed);
      expect(dense.tone, PresentationTone.atlas);
      expect(curated.headerStyle, GridHeaderStyle.curated);
      expect(curated.tone, PresentationTone.recap);
      expect(recap.headerStyle, GridHeaderStyle.recap);
      expect(dense.footerDensity, lessThan(balanced.footerDensity));
      expect(
        recap.headerBottomSpacing,
        greaterThan(balanced.headerBottomSpacing),
      );
      expect(curated.surfaceTintOpacity, greaterThan(dense.surfaceTintOpacity));
      expect(coverTone.tone, PresentationTone.photoLed);
      expect(coverTone.mainPhotoAllowsAccentOverlay, isFalse);
      expect(coverTone.photoBackdropMode, PhotoBackdropMode.none);
    });
  });
}
