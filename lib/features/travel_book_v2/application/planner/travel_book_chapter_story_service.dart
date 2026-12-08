import '../../domain/travel_book_types.dart';
import '../travel_book_layout_quality_service.dart';
import 'travel_book_planner_models.dart';

class TravelBookChapterStoryService {
  const TravelBookChapterStoryService();

  TravelBookChapterStoryDecision analyzeChapter(
    TravelBookChapterPlannerInput input,
  ) {
    final style = _pickStyle(input);
    final entryMode = _pickEntryMode(input, style);
    final prefersTextLead =
        style == TravelBookChapterStyle.storyLed ||
        style == TravelBookChapterStyle.reflective;
    final preferPeakHero =
        style == TravelBookChapterStyle.photoLed ||
        (style == TravelBookChapterStyle.denseTravelLog &&
            input.peakPhotoScore >= 82);
    final openerVariant = entryMode == TravelBookChapterEntryMode.separate
        ? prefersTextLead
              ? TravelBookLayoutVariant.sectionSummaryHeavy
              : TravelBookLayoutVariant.sectionPhotoHeavy
        : null;

    return TravelBookChapterStoryDecision(
      chapterKey: input.chapterKey,
      style: style,
      entryMode: entryMode,
      openerVariant: openerVariant,
      peakMemoryId: input.heroMemoryId,
      preferPeakHero: preferPeakHero,
      prefersTextLead: prefersTextLead,
      debugLabel: '${style.name}_${entryMode.name}',
    );
  }

  TravelBookChapterStyle _pickStyle(TravelBookChapterPlannerInput input) {
    if (input.totalPhotos <= 4 &&
        input.memories.length >= 4 &&
        input.peakPhotoScore >= 74) {
      return TravelBookChapterStyle.photoLed;
    }
    if (input.averageNoteStrength >= 60 && input.totalPhotos <= 2) {
      return TravelBookChapterStyle.storyLed;
    }
    if (input.averageNoteStrength >= 68 && input.totalPhotos <= 4) {
      return TravelBookChapterStyle.storyLed;
    }
    if (input.totalPhotos >= 8 || input.memories.length >= 5) {
      return TravelBookChapterStyle.denseTravelLog;
    }
    if (input.peakPhotoScore >= 80 && input.totalPhotos >= 3) {
      return TravelBookChapterStyle.photoLed;
    }
    if (input.totalPhotos <= 4 && input.averageNoteStrength >= 50) {
      return TravelBookChapterStyle.reflective;
    }
    if (input.averageNoteStrength >= 58 && input.totalPhotos <= 3) {
      return TravelBookChapterStyle.reflective;
    }
    return TravelBookChapterStyle.fastCompact;
  }

  TravelBookChapterEntryMode _pickEntryMode(
    TravelBookChapterPlannerInput input,
    TravelBookChapterStyle style,
  ) {
    switch (input.densityProfile) {
      case TripDensityProfile.small:
        if (input.totalChapters <= 1) {
          return TravelBookChapterEntryMode.none;
        }
        if (style == TravelBookChapterStyle.storyLed ||
            input.averageNoteStrength >= 56 ||
            input.chapterIndex == 0) {
          return TravelBookChapterEntryMode.inline;
        }
        return TravelBookChapterEntryMode.none;
      case TripDensityProfile.medium:
        if (style == TravelBookChapterStyle.storyLed &&
            input.totalChapters >= 4 &&
            input.peakPhotoScore >= 68 &&
            (input.chapterIndex == 0 || input.chapterIndex % 3 == 0)) {
          return TravelBookChapterEntryMode.separate;
        }
        if ((style == TravelBookChapterStyle.photoLed ||
                style == TravelBookChapterStyle.denseTravelLog) &&
            input.peakPhotoScore >= 74 &&
            (input.memories.length >= 3 ||
                input.totalPhotos >= 5 ||
                (style == TravelBookChapterStyle.photoLed &&
                    input.memories.length >= 4))) {
          return TravelBookChapterEntryMode.separate;
        }
        if (style == TravelBookChapterStyle.storyLed ||
            style == TravelBookChapterStyle.reflective ||
            input.averageNoteStrength >= 52) {
          return TravelBookChapterEntryMode.inline;
        }
        return TravelBookChapterEntryMode.none;
      case TripDensityProfile.large:
        if (style == TravelBookChapterStyle.storyLed &&
            input.totalChapters >= 6 &&
            input.peakPhotoScore >= 66 &&
            (input.chapterIndex == 0 || input.chapterIndex % 3 == 0)) {
          return TravelBookChapterEntryMode.separate;
        }
        if ((style == TravelBookChapterStyle.photoLed ||
                style == TravelBookChapterStyle.denseTravelLog) &&
            ((style == TravelBookChapterStyle.photoLed &&
                    input.peakPhotoScore >= 72 &&
                    input.memories.length >= 4) ||
                (style == TravelBookChapterStyle.denseTravelLog &&
                    ((input.peakPhotoScore >= 70 &&
                            (input.memories.length >= 3 ||
                                input.totalPhotos >= 5)) ||
                        (input.totalPhotos >= 12 &&
                            input.peakPhotoScore >= 60 &&
                            input.chapterIndex == 0))))) {
          return TravelBookChapterEntryMode.separate;
        }
        if (style == TravelBookChapterStyle.storyLed ||
            style == TravelBookChapterStyle.reflective ||
            input.totalPhotos >= 4) {
          return TravelBookChapterEntryMode.inline;
        }
        return TravelBookChapterEntryMode.none;
    }
  }
}
