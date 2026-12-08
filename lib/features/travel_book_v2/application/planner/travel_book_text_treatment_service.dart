import '../travel_book_editorial_filter_service.dart';
import '../travel_book_source_service.dart';
import 'travel_book_planner_models.dart';

class TravelBookTextTreatmentService {
  const TravelBookTextTreatmentService();

  TravelBookTextTreatment buildMemoryTreatment({
    required SourceMemory memory,
    required EditorialTextAssessment assessment,
    required TravelBookChapterStoryDecision chapterStory,
    required bool isPeakMemory,
    required bool isLastMemoryInChapter,
  }) {
    final fallbackHeadingSource = assessment.weakTitle
        ? 'contextual_fallback'
        : 'raw_title';
    final excerpt = _buildExcerpt(assessment.displayNote);
    final excerptLengthClass = _excerptLengthClass(excerpt);

    if (assessment.weakTitle && assessment.weakNote) {
      return TravelBookTextTreatment(
        displayTitle: assessment.displayTitle,
        displaySubtitle: memory.poiName ?? memory.placeName,
        displayMeta: memory.locationLabel,
        excerpt: excerpt,
        bodyText: null,
        bodyEligible: false,
        fallbackHeadingSource: fallbackHeadingSource,
        mode: TravelBookTextMode.fallbackContextual,
        suppressesHero: true,
        prefersCompactLayout: true,
        excerptLengthClass: excerptLengthClass,
      );
    }

    if (chapterStory.prefersTextLead && assessment.noteStrength >= 60) {
      return TravelBookTextTreatment(
        displayTitle: assessment.displayTitle,
        displaySubtitle: memory.poiName ?? memory.placeName,
        displayMeta: memory.locationLabel,
        excerpt: excerpt,
        bodyText: assessment.displayNote,
        bodyEligible: true,
        fallbackHeadingSource: fallbackHeadingSource,
        mode: TravelBookTextMode.story,
        promotesStoryLayout: true,
        suppressesHero: true,
        excerptLengthClass: excerptLengthClass,
      );
    }

    if (assessment.weakNote || assessment.noteStrength < 40) {
      return TravelBookTextTreatment(
        displayTitle: assessment.displayTitle,
        displaySubtitle: memory.poiName ?? memory.placeName,
        displayMeta: memory.locationLabel,
        excerpt: excerpt,
        bodyText: null,
        bodyEligible: false,
        fallbackHeadingSource: fallbackHeadingSource,
        mode: assessment.weakTitle
            ? TravelBookTextMode.fallbackContextual
            : TravelBookTextMode.minimal,
        suppressesHero: true,
        prefersCompactLayout: true,
        excerptLengthClass: excerptLengthClass,
      );
    }

    if (isPeakMemory && !chapterStory.prefersTextLead) {
      return TravelBookTextTreatment(
        displayTitle: assessment.displayTitle,
        displaySubtitle: memory.poiName ?? memory.placeName,
        displayMeta: memory.locationLabel,
        excerpt: excerpt,
        bodyText: assessment.noteStrength >= 62 ? assessment.displayNote : null,
        bodyEligible: assessment.noteStrength >= 62,
        fallbackHeadingSource: fallbackHeadingSource,
        mode: assessment.noteStrength >= 62
            ? TravelBookTextMode.editorial
            : TravelBookTextMode.caption,
        promotesStoryLayout: assessment.noteStrength >= 72,
        suppressesHero: assessment.noteStrength >= 72,
        excerptLengthClass: excerptLengthClass,
      );
    }

    if (isLastMemoryInChapter && assessment.noteStrength >= 60) {
      return TravelBookTextTreatment(
        displayTitle: assessment.displayTitle,
        displaySubtitle: memory.poiName ?? memory.placeName,
        displayMeta: memory.locationLabel,
        excerpt: excerpt,
        bodyText: assessment.displayNote,
        bodyEligible: true,
        fallbackHeadingSource: fallbackHeadingSource,
        mode: TravelBookTextMode.editorial,
        promotesStoryLayout:
            assessment.noteStrength >= 74 || excerptLengthClass == 'long',
        suppressesHero: assessment.noteStrength >= 68,
        excerptLengthClass: excerptLengthClass,
      );
    }

    return TravelBookTextTreatment(
      displayTitle: assessment.displayTitle,
      displaySubtitle: memory.poiName ?? memory.placeName,
      displayMeta: memory.locationLabel,
      excerpt: excerpt,
      bodyText: assessment.noteStrength >= 58 ? assessment.displayNote : null,
      bodyEligible: assessment.noteStrength >= 58,
      fallbackHeadingSource: fallbackHeadingSource,
      mode: assessment.noteStrength >= 58
          ? TravelBookTextMode.editorial
          : TravelBookTextMode.caption,
      promotesStoryLayout:
          assessment.noteStrength >= 78 ||
          (excerptLengthClass == 'long' && assessment.noteStrength >= 58),
      suppressesHero: assessment.noteStrength >= 72,
      prefersCompactLayout: assessment.noteStrength < 52,
      excerptLengthClass: excerptLengthClass,
    );
  }

  EditorialTextAssessment applyTreatment({
    required EditorialTextAssessment base,
    required TravelBookTextTreatment treatment,
  }) {
    return EditorialTextAssessment(
      displayTitle: treatment.displayTitle,
      displayNote: treatment.bodyEligible
          ? (treatment.bodyText ?? treatment.excerpt)
          : treatment.excerpt,
      weakTitle: base.weakTitle,
      weakNote: !treatment.bodyEligible,
      titleStrength: base.titleStrength,
      noteStrength: treatment.bodyEligible ? base.noteStrength : 0,
    );
  }

  String? _buildExcerpt(String? note) {
    final trimmed = note?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length <= 180) return trimmed;
    return '${trimmed.substring(0, 177).trimRight()}...';
  }

  String _excerptLengthClass(String? excerpt) {
    if (excerpt == null || excerpt.isEmpty) return 'none';
    if (excerpt.length < 60) return 'short';
    if (excerpt.length < 140) return 'medium';
    return 'long';
  }
}
