import '../domain/travel_book_types.dart';
import 'travel_book_adaptive_memory_surface_contract.dart';

enum PresentationTone { editorial, photoLed, atlas, recap }

enum AccentShapeMode { none, edgeAccent, panelAccent, openerAccent }

enum PhotoBackdropMode { neutralPaper, mutedDominant, none }

enum MainPhotoFitMode { containNeutral, coverSoft, coverNeutral }

enum CaptionSurfaceMode { compactCard, editorialPanel, openStory }

enum OpenerLayoutMode { photoLead, summaryLead, balancedSplit, textAnchored }

enum GridHeaderStyle { plain, recap, curated }

class BackgroundImageTreatment {
  final double backgroundImageOpacity;
  final double backgroundImageSaturation;
  final double backgroundImageContrast;
  final double paperTintStrength;
  final double imageToSurfaceTransitionSoftness;

  const BackgroundImageTreatment({
    required this.backgroundImageOpacity,
    required this.backgroundImageSaturation,
    required this.backgroundImageContrast,
    required this.paperTintStrength,
    required this.imageToSurfaceTransitionSoftness,
  });
}

class PageTonePresentation {
  final PresentationTone tone;
  final AccentShapeMode accentShapeMode;
  final double accentOpacity;
  final double accentScale;
  final bool mainPhotoAllowsAccentOverlay;
  final PhotoBackdropMode photoBackdropMode;
  final MainPhotoFitMode mainPhotoFitMode;
  final BackgroundImageTreatment backgroundImageTreatment;

  const PageTonePresentation({
    required this.tone,
    required this.accentShapeMode,
    required this.accentOpacity,
    required this.accentScale,
    required this.mainPhotoAllowsAccentOverlay,
    required this.photoBackdropMode,
    required this.mainPhotoFitMode,
    required this.backgroundImageTreatment,
  });
}

class CaptionPresentation {
  final PresentationTone tone;
  final AccentShapeMode accentShapeMode;
  final double accentOpacity;
  final CaptionSurfaceMode surfaceMode;
  final double padding;
  final double titleSize;
  final double metaSize;
  final double bodySize;
  final double dividerSpacing;
  final double cornerRadius;
  final double borderOpacity;
  final double surfaceTintOpacity;
  final double titleBottomSpacing;
  final double metaBottomSpacing;
  final double bodyLineHeight;
  final double footerTopSpacing;
  final double maxTextWidthFactor;
  final bool showOverlineMeta;
  final bool showAccentRule;
  final int maxBodyLines;

  const CaptionPresentation({
    required this.tone,
    required this.accentShapeMode,
    required this.accentOpacity,
    required this.surfaceMode,
    required this.padding,
    required this.titleSize,
    required this.metaSize,
    required this.bodySize,
    required this.dividerSpacing,
    required this.cornerRadius,
    required this.borderOpacity,
    required this.surfaceTintOpacity,
    required this.titleBottomSpacing,
    required this.metaBottomSpacing,
    required this.bodyLineHeight,
    required this.footerTopSpacing,
    required this.maxTextWidthFactor,
    required this.showOverlineMeta,
    required this.showAccentRule,
    required this.maxBodyLines,
  });
}

class OpenerPresentation {
  final PresentationTone tone;
  final AccentShapeMode accentShapeMode;
  final BackgroundImageTreatment backgroundImageTreatment;
  final OpenerLayoutMode layoutMode;
  final double titleSize;
  final double summarySize;
  final double metaSize;
  final double minTextWeight;
  final double titleMaxWidthFactor;
  final double summaryMaxWidthFactor;
  final double topPadding;
  final double bottomPadding;
  final double accentRuleLength;
  final double photoDominance;
  final double panelTintOpacity;
  final int imageFlex;
  final int textFlex;

  const OpenerPresentation({
    required this.tone,
    required this.accentShapeMode,
    required this.backgroundImageTreatment,
    required this.layoutMode,
    required this.titleSize,
    required this.summarySize,
    required this.metaSize,
    required this.minTextWeight,
    required this.titleMaxWidthFactor,
    required this.summaryMaxWidthFactor,
    required this.topPadding,
    required this.bottomPadding,
    required this.accentRuleLength,
    required this.photoDominance,
    required this.panelTintOpacity,
    required this.imageFlex,
    required this.textFlex,
  });
}

class GridPresentation {
  final PresentationTone tone;
  final AccentShapeMode accentShapeMode;
  final BackgroundImageTreatment backgroundImageTreatment;
  final double gap;
  final double titleSize;
  final double metaSize;
  final double footerDensity;
  final GridHeaderStyle headerStyle;
  final double leadEmphasis;
  final double gridInset;
  final double headerBottomSpacing;
  final double footerOpacity;
  final double footerTitleScale;
  final int captionClampLines;
  final double surfaceTintOpacity;

  const GridPresentation({
    required this.tone,
    required this.accentShapeMode,
    required this.backgroundImageTreatment,
    required this.gap,
    required this.titleSize,
    required this.metaSize,
    required this.footerDensity,
    required this.headerStyle,
    required this.leadEmphasis,
    required this.gridInset,
    required this.headerBottomSpacing,
    required this.footerOpacity,
    required this.footerTitleScale,
    required this.captionClampLines,
    required this.surfaceTintOpacity,
  });
}

class TravelBookRenderPresentationService {
  const TravelBookRenderPresentationService();

  PageTonePresentation resolvePageTone({
    required TravelBookTemplateId templateId,
    required TravelBookPageKind pageKind,
    TravelBookLayoutVariant? variant,
  }) {
    final tone = _toneFor(
      templateId: templateId,
      pageKind: pageKind,
      variant: variant,
    );
    return PageTonePresentation(
      tone: tone,
      accentShapeMode: _accentModeFor(
        tone: tone,
        templateId: templateId,
        variant: variant,
      ),
      accentOpacity: switch (tone) {
        PresentationTone.editorial => 0.22,
        PresentationTone.photoLed => 0.12,
        PresentationTone.atlas => 0.24,
        PresentationTone.recap => 0.2,
      },
      accentScale: switch (tone) {
        PresentationTone.editorial => 0.7,
        PresentationTone.photoLed => 0.56,
        PresentationTone.atlas => 0.78,
        PresentationTone.recap => 0.72,
      },
      mainPhotoAllowsAccentOverlay: false,
      photoBackdropMode: switch (tone) {
        PresentationTone.photoLed => PhotoBackdropMode.none,
        PresentationTone.editorial => PhotoBackdropMode.neutralPaper,
        PresentationTone.atlas => PhotoBackdropMode.neutralPaper,
        PresentationTone.recap => PhotoBackdropMode.neutralPaper,
      },
      mainPhotoFitMode: switch (tone) {
        PresentationTone.photoLed => MainPhotoFitMode.coverSoft,
        PresentationTone.editorial => MainPhotoFitMode.containNeutral,
        PresentationTone.atlas => MainPhotoFitMode.containNeutral,
        PresentationTone.recap => MainPhotoFitMode.containNeutral,
      },
      backgroundImageTreatment: _backgroundTreatmentForTone(tone),
    );
  }

  CaptionPresentation resolveCaption({
    required TravelBookLayoutVariant? variant,
    required bool compact,
  }) {
    switch (variant) {
      case TravelBookLayoutVariant.heroCaptionStory:
        return CaptionPresentation(
          tone: PresentationTone.editorial,
          accentShapeMode: AccentShapeMode.none,
          accentOpacity: 0.16,
          surfaceMode: CaptionSurfaceMode.openStory,
          padding: compact ? 10 : 8,
          titleSize: compact ? 15.6 : 22.2,
          metaSize: compact ? 8.8 : 10.0,
          bodySize: compact ? 11.6 : 13.2,
          dividerSpacing: compact ? 10 : 15,
          cornerRadius: 0,
          borderOpacity: 0,
          surfaceTintOpacity: 0,
          titleBottomSpacing: compact ? 10 : 14,
          metaBottomSpacing: compact ? 6 : 8,
          bodyLineHeight: 1.66,
          footerTopSpacing: compact ? 12 : 18,
          maxTextWidthFactor:
              TravelBookAdaptiveMemorySurfaceContract.openStoryTextWidth /
              TravelBookAdaptiveMemorySurfaceContract.captionTextBaseWidth,
          showOverlineMeta: true,
          showAccentRule: true,
          maxBodyLines: compact ? 6 : 10,
        );
      case TravelBookLayoutVariant.heroCaptionEditorial:
        return CaptionPresentation(
          tone: PresentationTone.editorial,
          accentShapeMode: AccentShapeMode.panelAccent,
          accentOpacity: 0.16,
          surfaceMode: CaptionSurfaceMode.editorialPanel,
          padding: compact ? 15 : 22,
          titleSize: compact ? 15.0 : 18.8,
          metaSize: compact ? 8.8 : 10.1,
          bodySize: compact ? 10.9 : 12.0,
          dividerSpacing: compact ? 10 : 13,
          cornerRadius: compact ? 18 : 20,
          borderOpacity: 0.055,
          surfaceTintOpacity: 0.15,
          titleBottomSpacing: compact ? 8 : 10,
          metaBottomSpacing: compact ? 6 : 8,
          bodyLineHeight: 1.56,
          footerTopSpacing: compact ? 10 : 14,
          maxTextWidthFactor: 0.82,
          showOverlineMeta: true,
          showAccentRule: true,
          maxBodyLines: compact ? 5 : 8,
        );
      default:
        return CaptionPresentation(
          tone: PresentationTone.editorial,
          accentShapeMode: AccentShapeMode.none,
          accentOpacity: 0,
          surfaceMode: CaptionSurfaceMode.compactCard,
          padding: compact
              ? 12
              : TravelBookAdaptiveMemorySurfaceContract.heroCompactCardPadding,
          titleSize: compact ? 12 : 15.2,
          metaSize: compact ? 8.7 : 9.8,
          bodySize: compact ? 9.9 : 11.0,
          dividerSpacing: compact ? 6 : 8,
          cornerRadius: compact ? 16 : 18,
          borderOpacity: 0.025,
          surfaceTintOpacity: 0.11,
          titleBottomSpacing: compact ? 7 : 8,
          metaBottomSpacing: compact ? 7 : 9,
          bodyLineHeight: 1.48,
          footerTopSpacing: compact ? 8 : 11,
          maxTextWidthFactor: 0.88,
          showOverlineMeta: false,
          showAccentRule: false,
          maxBodyLines: compact ? 4 : 6,
        );
    }
  }

  OpenerPresentation resolveOpener({
    required TravelBookLayoutVariant? variant,
    required bool hasPhoto,
    required bool hasSummary,
    required bool compact,
  }) {
    final tone = PresentationTone.atlas;
    final backgroundImageTreatment = _backgroundTreatmentForTone(tone);
    if (!hasPhoto) {
      return OpenerPresentation(
        tone: tone,
        accentShapeMode: AccentShapeMode.edgeAccent,
        backgroundImageTreatment: backgroundImageTreatment,
        layoutMode: OpenerLayoutMode.textAnchored,
        titleSize: compact ? 27 : 38,
        summarySize: compact ? 12 : 14.8,
        metaSize: compact ? 9.6 : 10.8,
        minTextWeight: hasSummary ? 1.0 : 0.82,
        titleMaxWidthFactor: 0.76,
        summaryMaxWidthFactor: 0.66,
        topPadding: compact ? 10 : 14,
        bottomPadding: compact ? 14 : 20,
        accentRuleLength: compact ? 44 : 58,
        photoDominance: 0,
        panelTintOpacity: 0.16,
        imageFlex: 0,
        textFlex: 10,
      );
    }
    if (variant == TravelBookLayoutVariant.sectionSummaryHeavy) {
      return OpenerPresentation(
        tone: tone,
        accentShapeMode: AccentShapeMode.panelAccent,
        backgroundImageTreatment: backgroundImageTreatment,
        layoutMode: hasSummary
            ? OpenerLayoutMode.summaryLead
            : OpenerLayoutMode.balancedSplit,
        titleSize: compact ? 27 : 37,
        summarySize: compact ? 12.4 : 15.2,
        metaSize: compact ? 9.8 : 10.8,
        minTextWeight: 1.0,
        titleMaxWidthFactor: 0.74,
        summaryMaxWidthFactor: 0.66,
        topPadding: compact ? 10 : 12,
        bottomPadding: compact ? 14 : 18,
        accentRuleLength: compact ? 48 : 64,
        photoDominance: 0.48,
        panelTintOpacity: 0.17,
        imageFlex: 4,
        textFlex: 6,
      );
    }
    return OpenerPresentation(
      tone: tone,
      accentShapeMode: AccentShapeMode.openerAccent,
      backgroundImageTreatment: backgroundImageTreatment,
      layoutMode: hasSummary
          ? OpenerLayoutMode.balancedSplit
          : OpenerLayoutMode.photoLead,
      titleSize: compact ? 26.5 : 35.5,
      summarySize: compact ? 12.2 : 14.6,
      metaSize: compact ? 9.8 : 10.8,
      minTextWeight: hasSummary ? 0.98 : 0.86,
      titleMaxWidthFactor: hasSummary ? 0.8 : 0.84,
      summaryMaxWidthFactor: hasSummary ? 0.7 : 0.74,
      topPadding: compact ? 9 : 12,
      bottomPadding: compact ? 13 : 18,
      accentRuleLength: compact ? 46 : 58,
      photoDominance: hasSummary ? 0.58 : 0.68,
      panelTintOpacity: hasSummary ? 0.14 : 0.12,
      imageFlex: hasSummary ? 6 : 7,
      textFlex: hasSummary ? 5 : 4,
    );
  }

  GridPresentation resolveGrid({
    required TravelBookLayoutVariant? variant,
    required bool compact,
    bool hasNarrative = false,
  }) {
    // Adaptive V4 keeps the layout variant as the *actual photo geometry* so
    // preview, PDF and the future editor can reason about the same choice.
    // Narrative treatment is therefore an orthogonal presentation concern,
    // not a fake geometry variant such as duoPhotoCaption.
    final isAdaptiveMemoryGeometry = switch (variant) {
      TravelBookLayoutVariant.duoStacked ||
      TravelBookLayoutVariant.duoSideBySide ||
      TravelBookLayoutVariant.duoBalanced ||
      TravelBookLayoutVariant.duoAsymmetric ||
      TravelBookLayoutVariant.duoAsymmetricStrong ||
      TravelBookLayoutVariant.trioHeroLeft ||
      TravelBookLayoutVariant.trioHeroTop ||
      TravelBookLayoutVariant.trioBalanced ||
      TravelBookLayoutVariant.trioTextAssist ||
      TravelBookLayoutVariant.quadBalanced ||
      TravelBookLayoutVariant.quadHeroTop ||
      TravelBookLayoutVariant.quadHeroPlus3 ||
      TravelBookLayoutVariant.quadDense ||
      TravelBookLayoutVariant.quadCurated => true,
      _ => false,
    };
    if (hasNarrative && isAdaptiveMemoryGeometry) {
      return GridPresentation(
        tone: PresentationTone.editorial,
        accentShapeMode: AccentShapeMode.panelAccent,
        backgroundImageTreatment: _backgroundTreatmentForTone(
          PresentationTone.editorial,
        ),
        gap: compact ? 10 : 14,
        titleSize: compact ? 14.8 : 18.2,
        metaSize: compact ? 8.5 : 9.7,
        footerDensity: 0.22,
        headerStyle: GridHeaderStyle.curated,
        leadEmphasis: 0.58,
        gridInset: compact ? 7 : 9,
        headerBottomSpacing: compact ? 12 : 18,
        footerOpacity: 0.78,
        footerTitleScale: 0.93,
        captionClampLines: 3,
        surfaceTintOpacity: 0.13,
      );
    }
    switch (variant) {
      case TravelBookLayoutVariant.quadHeroPlus3:
      case TravelBookLayoutVariant.quadHeroTop:
        return GridPresentation(
          tone: PresentationTone.photoLed,
          accentShapeMode: AccentShapeMode.none,
          backgroundImageTreatment: _backgroundTreatmentForTone(
            PresentationTone.photoLed,
          ),
          gap: compact ? 10 : 14,
          titleSize: compact ? 15.0 : 17.2,
          metaSize: compact ? 8.5 : 9.3,
          footerDensity: 0.16,
          headerStyle: GridHeaderStyle.plain,
          leadEmphasis: 0.88,
          gridInset: compact ? 6 : 8,
          headerBottomSpacing: compact ? 12 : 16,
          footerOpacity: 0.68,
          footerTitleScale: 0.9,
          captionClampLines: 2,
          surfaceTintOpacity: 0.08,
        );
      case TravelBookLayoutVariant.quadDense:
        return GridPresentation(
          tone: PresentationTone.atlas,
          accentShapeMode: AccentShapeMode.none,
          backgroundImageTreatment: _backgroundTreatmentForTone(
            PresentationTone.atlas,
          ),
          gap: compact ? 8 : 11,
          titleSize: compact ? 13.2 : 15.4,
          metaSize: compact ? 8 : 8.8,
          footerDensity: 0.1,
          headerStyle: GridHeaderStyle.plain,
          leadEmphasis: 0.36,
          gridInset: compact ? 7 : 11,
          headerBottomSpacing: compact ? 12 : 16,
          footerOpacity: 0.66,
          footerTitleScale: 0.88,
          captionClampLines: 2,
          surfaceTintOpacity: 0.08,
        );
      case TravelBookLayoutVariant.quadCurated:
        return GridPresentation(
          tone: PresentationTone.recap,
          accentShapeMode: AccentShapeMode.edgeAccent,
          backgroundImageTreatment: _backgroundTreatmentForTone(
            PresentationTone.recap,
          ),
          gap: compact ? 9 : 13,
          titleSize: compact ? 14.0 : 17.0,
          metaSize: compact ? 8.4 : 9.4,
          footerDensity: 0.14,
          headerStyle: GridHeaderStyle.curated,
          leadEmphasis: 0.58,
          gridInset: compact ? 8 : 12,
          headerBottomSpacing: compact ? 14 : 20,
          footerOpacity: 0.72,
          footerTitleScale: 0.92,
          captionClampLines: 3,
          surfaceTintOpacity: 0.12,
        );
      case TravelBookLayoutVariant.quadBalanced:
        return GridPresentation(
          tone: PresentationTone.photoLed,
          accentShapeMode: AccentShapeMode.none,
          backgroundImageTreatment: _backgroundTreatmentForTone(
            PresentationTone.photoLed,
          ),
          gap: compact ? 11 : 16,
          titleSize: compact ? 14.8 : 18.0,
          metaSize: compact ? 8.7 : 9.8,
          footerDensity: 0.18,
          headerStyle: GridHeaderStyle.curated,
          leadEmphasis: 0.5,
          gridInset: compact ? 9 : 14,
          headerBottomSpacing: compact ? 14 : 22,
          footerOpacity: 0.74,
          footerTitleScale: 0.94,
          captionClampLines: 3,
          surfaceTintOpacity: 0.1,
        );
      case TravelBookLayoutVariant.highlightsFour:
        return GridPresentation(
          tone: PresentationTone.recap,
          accentShapeMode: AccentShapeMode.edgeAccent,
          backgroundImageTreatment: _backgroundTreatmentForTone(
            PresentationTone.recap,
          ),
          gap: compact ? 12 : 18,
          titleSize: compact ? 20 : 26,
          metaSize: compact ? 8.9 : 10.8,
          footerDensity: 0,
          headerStyle: GridHeaderStyle.curated,
          leadEmphasis: 0.56,
          gridInset: compact ? 8 : 12,
          headerBottomSpacing: compact ? 18 : 28,
          footerOpacity: 0,
          footerTitleScale: 1,
          captionClampLines: 0,
          surfaceTintOpacity: 0.12,
        );
      case TravelBookLayoutVariant.highlightsThree:
        return GridPresentation(
          tone: PresentationTone.recap,
          accentShapeMode: AccentShapeMode.edgeAccent,
          backgroundImageTreatment: _backgroundTreatmentForTone(
            PresentationTone.recap,
          ),
          gap: compact ? 12 : 18,
          titleSize: compact ? 21 : 30,
          metaSize: compact ? 8.9 : 10.8,
          footerDensity: 0,
          headerStyle: GridHeaderStyle.recap,
          leadEmphasis: 0.88,
          gridInset: compact ? 8 : 12,
          headerBottomSpacing: compact ? 18 : 30,
          footerOpacity: 0,
          footerTitleScale: 1,
          captionClampLines: 0,
          surfaceTintOpacity: 0.14,
        );
      case TravelBookLayoutVariant.trioTextAssist:
        return GridPresentation(
          tone: PresentationTone.editorial,
          accentShapeMode: AccentShapeMode.panelAccent,
          backgroundImageTreatment: _backgroundTreatmentForTone(
            PresentationTone.editorial,
          ),
          gap: compact ? 10 : 14,
          titleSize: compact ? 14.8 : 18.6,
          metaSize: compact ? 8.5 : 9.8,
          footerDensity: 0.22,
          headerStyle: GridHeaderStyle.curated,
          leadEmphasis: 0.6,
          gridInset: compact ? 6 : 8,
          headerBottomSpacing: compact ? 12 : 18,
          footerOpacity: 0.78,
          footerTitleScale: 0.93,
          captionClampLines: 3,
          surfaceTintOpacity: 0.14,
        );
      case TravelBookLayoutVariant.duoPhotoCaption:
        return GridPresentation(
          tone: PresentationTone.editorial,
          accentShapeMode: AccentShapeMode.panelAccent,
          backgroundImageTreatment: _backgroundTreatmentForTone(
            PresentationTone.editorial,
          ),
          gap: compact ? 10 : 13,
          titleSize: compact ? 15.0 : 17.2,
          metaSize: compact ? 8.6 : 9.6,
          footerDensity: 0.18,
          headerStyle: GridHeaderStyle.curated,
          leadEmphasis: 0.58,
          gridInset: compact ? 7 : 10,
          headerBottomSpacing: compact ? 12 : 18,
          footerOpacity: 0.76,
          footerTitleScale: 0.92,
          captionClampLines: 3,
          surfaceTintOpacity: 0.12,
        );
      default:
        return GridPresentation(
          tone: _toneFor(
            templateId: TravelBookTemplateId.memoryDuo,
            pageKind: TravelBookPageKind.memory,
            variant: variant,
          ),
          accentShapeMode: AccentShapeMode.none,
          backgroundImageTreatment: _backgroundTreatmentForTone(
            PresentationTone.photoLed,
          ),
          gap: compact ? 9 : 12,
          titleSize: compact ? 15.2 : 19.2,
          metaSize: compact ? 8.8 : 10.4,
          footerDensity: 0.28,
          headerStyle: GridHeaderStyle.plain,
          leadEmphasis: 0.5,
          gridInset: compact ? 5 : 6,
          headerBottomSpacing: compact ? 10 : 14,
          footerOpacity: 0.8,
          footerTitleScale: 0.94,
          captionClampLines: 4,
          surfaceTintOpacity: 0.1,
        );
    }
  }

  PresentationTone _toneFor({
    required TravelBookTemplateId templateId,
    required TravelBookPageKind pageKind,
    TravelBookLayoutVariant? variant,
  }) {
    switch (templateId) {
      case TravelBookTemplateId.coverHero:
      case TravelBookTemplateId.memoryFullBleed:
      case TravelBookTemplateId.memoryGallery1up:
      case TravelBookTemplateId.memoryGallery2up:
      case TravelBookTemplateId.memoryGallery3up:
      case TravelBookTemplateId.memoryGallery4up:
      case TravelBookTemplateId.memoryGallery5up:
      case TravelBookTemplateId.memoryGallery6up:
        return PresentationTone.photoLed;
      case TravelBookTemplateId.summaryInfographic:
      case TravelBookTemplateId.summaryCountriesStats:
      case TravelBookTemplateId.summaryEditorial:
      case TravelBookTemplateId.summaryWorldMap:
      case TravelBookTemplateId.mapSnapshot:
      case TravelBookTemplateId.introWelcome:
        return PresentationTone.atlas;
      case TravelBookTemplateId.memoryStoryOpener:
      case TravelBookTemplateId.memoryStoryContinuation:
      case TravelBookTemplateId.memoryNarrative:
      case TravelBookTemplateId.daySummaryCompact:
        return PresentationTone.editorial;
      case TravelBookTemplateId.highlightsMosaic:
      case TravelBookTemplateId.closingReflection:
        return PresentationTone.recap;
      case TravelBookTemplateId.sectionDividerCity:
        return PresentationTone.atlas;
      case TravelBookTemplateId.memoryHeroCaption:
        if (variant == TravelBookLayoutVariant.heroCaptionStory ||
            variant == TravelBookLayoutVariant.heroCaptionEditorial ||
            variant == TravelBookLayoutVariant.heroCaptionCompact) {
          return PresentationTone.editorial;
        }
        return PresentationTone.photoLed;
      case TravelBookTemplateId.memoryDuo:
        if (variant == TravelBookLayoutVariant.duoPhotoCaption) {
          return PresentationTone.editorial;
        }
        return PresentationTone.photoLed;
      case TravelBookTemplateId.memoryTrio:
        if (variant == TravelBookLayoutVariant.trioTextAssist) {
          return PresentationTone.editorial;
        }
        return PresentationTone.photoLed;
      case TravelBookTemplateId.memoryQuad:
        if (variant == TravelBookLayoutVariant.quadCurated) {
          return PresentationTone.recap;
        }
        if (variant == TravelBookLayoutVariant.quadDense) {
          return PresentationTone.atlas;
        }
        return PresentationTone.photoLed;
      default:
        return switch (pageKind) {
          TravelBookPageKind.highlights => PresentationTone.recap,
          TravelBookPageKind.sectionDivider => PresentationTone.atlas,
          TravelBookPageKind.map ||
          TravelBookPageKind.summary => PresentationTone.atlas,
          _ => PresentationTone.editorial,
        };
    }
  }

  AccentShapeMode _accentModeFor({
    required PresentationTone tone,
    required TravelBookTemplateId templateId,
    TravelBookLayoutVariant? variant,
  }) {
    if (templateId == TravelBookTemplateId.highlightsMosaic ||
        templateId == TravelBookTemplateId.closingReflection) {
      return AccentShapeMode.edgeAccent;
    }
    if (templateId == TravelBookTemplateId.sectionDividerCity) {
      return AccentShapeMode.openerAccent;
    }
    if (templateId == TravelBookTemplateId.memoryHeroCaption &&
        variant == TravelBookLayoutVariant.heroCaptionEditorial) {
      return AccentShapeMode.panelAccent;
    }
    return switch (tone) {
      PresentationTone.editorial => AccentShapeMode.none,
      PresentationTone.photoLed => AccentShapeMode.none,
      PresentationTone.atlas => AccentShapeMode.edgeAccent,
      PresentationTone.recap => AccentShapeMode.edgeAccent,
    };
  }

  BackgroundImageTreatment _backgroundTreatmentForTone(PresentationTone tone) {
    return switch (tone) {
      PresentationTone.editorial => const BackgroundImageTreatment(
        backgroundImageOpacity: 0.72,
        backgroundImageSaturation: 0.78,
        backgroundImageContrast: 0.88,
        paperTintStrength: 0.18,
        imageToSurfaceTransitionSoftness: 0.58,
      ),
      PresentationTone.photoLed => const BackgroundImageTreatment(
        backgroundImageOpacity: 0.82,
        backgroundImageSaturation: 0.88,
        backgroundImageContrast: 0.92,
        paperTintStrength: 0.1,
        imageToSurfaceTransitionSoftness: 0.34,
      ),
      PresentationTone.atlas => const BackgroundImageTreatment(
        backgroundImageOpacity: 0.68,
        backgroundImageSaturation: 0.72,
        backgroundImageContrast: 0.84,
        paperTintStrength: 0.2,
        imageToSurfaceTransitionSoftness: 0.64,
      ),
      PresentationTone.recap => const BackgroundImageTreatment(
        backgroundImageOpacity: 0.74,
        backgroundImageSaturation: 0.76,
        backgroundImageContrast: 0.86,
        paperTintStrength: 0.22,
        imageToSurfaceTransitionSoftness: 0.62,
      ),
    };
  }
}
