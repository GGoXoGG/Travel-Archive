import '../travel_book_editorial_filter_service.dart';
import '../travel_book_layout_quality_service.dart';
import 'travel_book_planner_models.dart';
import 'travel_book_text_treatment_service.dart';

class TravelBookPagePlannerService {
  const TravelBookPagePlannerService();

  TravelBookBookPlan planBook({
    required List<TravelBookChapterPlannerInput> chapterInputs,
    required List<TravelBookChapterStoryDecision> chapterStories,
    required Map<String, EditorialTextAssessment> editorialByMemory,
    required TravelBookTextTreatmentService textTreatmentService,
    required bool mapPagesEnabled,
  }) {
    final chapterPlans = <TravelBookChapterPlan>[];
    final pageOutline = <TravelBookPlannedPage>[
      const TravelBookPlannedPage(
        role: TravelBookPageRole.cover,
        debugLabel: 'cover',
      ),
    ];

    final allMemories = chapterInputs
        .expand((chapter) => chapter.memories)
        .toList(growable: false);
    final includeIntro = allMemories.length >= 3 || chapterInputs.length >= 2;
    final includeMap =
        mapPagesEnabled &&
        chapterInputs.isNotEmpty &&
        chapterInputs.first.densityProfile != TripDensityProfile.small &&
        allMemories.length >= 4 &&
        chapterInputs.length >= 2;

    if (includeIntro) {
      pageOutline.add(
        const TravelBookPlannedPage(
          role: TravelBookPageRole.introSummary,
          debugLabel: 'intro_summary',
        ),
      );
    }
    pageOutline.add(
      const TravelBookPlannedPage(
        role: TravelBookPageRole.tripStats,
        debugLabel: 'trip_stats',
      ),
    );
    if (includeMap) {
      pageOutline.add(
        const TravelBookPlannedPage(
          role: TravelBookPageRole.map,
          debugLabel: 'overview_map',
        ),
      );
    }

    for (var index = 0; index < chapterInputs.length; index++) {
      final input = chapterInputs[index];
      final story = chapterStories[index];
      final memoryPlans = <TravelBookMemoryPlan>[];

      if (story.entryMode == TravelBookChapterEntryMode.separate) {
        pageOutline.add(
          TravelBookPlannedPage(
            role: TravelBookPageRole.chapterEntry,
            chapterKey: input.chapterKey,
            visualWeight: TravelBookVisualWeight.medium,
            reasonTrail: [
              TravelBookDecisionReason(
                stage: TravelBookDecisionStage.role,
                ruleId: 'chapter_entry_separate',
                before: 'none',
                after: TravelBookPageRole.chapterEntry.name,
                details:
                    'Chapter planner selected a dedicated entry page for ${story.style.name}.',
              ),
            ],
            debugLabel: story.debugLabel,
          ),
        );
      } else if (story.entryMode == TravelBookChapterEntryMode.inline) {
        pageOutline.add(
          TravelBookPlannedPage(
            role: TravelBookPageRole.chapterInlineEntry,
            chapterKey: input.chapterKey,
            memoryId: input.memories.first.id,
            visualWeight: TravelBookVisualWeight.low,
            reasonTrail: [
              TravelBookDecisionReason(
                stage: TravelBookDecisionStage.role,
                ruleId: 'chapter_entry_inline',
                before: 'none',
                after: TravelBookPageRole.chapterInlineEntry.name,
                details:
                    'Chapter planner selected an inline chapter entry for ${story.style.name}.',
              ),
            ],
            debugLabel: story.debugLabel,
          ),
        );
      }

      for (
        var memoryIndex = 0;
        memoryIndex < input.memories.length;
        memoryIndex++
      ) {
        final memory = input.memories[memoryIndex];
        final assessment = editorialByMemory[memory.id]!;
        final isPeak = memory.id == story.peakMemoryId;
        final isLast = memoryIndex == input.memories.length - 1;
        final role = _pickMemoryRole(
          story: story,
          assessment: assessment,
          isPeak: isPeak,
          isLast: isLast,
        );
        final preferredFamily = _preferredFamilyForMemory(
          input.photoCountByMemory[memory.id] ?? 1,
        );
        final preferredVisualWeight = _preferredVisualWeightForRole(
          role,
          story.style,
        );
        final treatment = textTreatmentService.buildMemoryTreatment(
          memory: memory,
          assessment: assessment,
          chapterStory: story,
          isPeakMemory: isPeak,
          isLastMemoryInChapter: isLast,
        );
        final preferHeroPromotion = isPeak && story.preferPeakHero;
        memoryPlans.add(
          TravelBookMemoryPlan(
            memoryId: memory.id,
            primaryRole: role,
            textTreatment: treatment,
            preferHeroPromotion: preferHeroPromotion,
            preferredFamily: preferredFamily,
            allowedFamilies: _allowedFamilies(preferredFamily),
            preferredVisualWeight: preferredVisualWeight,
            sequenceAdjusted: false,
            debugLabel: '${story.style.name}_${role.name}',
          ),
        );
        pageOutline.add(
          TravelBookPlannedPage(
            role: role,
            chapterKey: input.chapterKey,
            memoryId: memory.id,
            family: preferredFamily,
            visualWeight: preferredVisualWeight,
            textMode: treatment.mode,
            reasonTrail: [
              TravelBookDecisionReason(
                stage: TravelBookDecisionStage.role,
                ruleId: 'memory_role_assigned',
                before: isPeak ? 'peak_candidate' : 'support_candidate',
                after: role.name,
                details:
                    'Planner assigned ${memory.id} to ${role.name} in a ${story.style.name} chapter.',
              ),
            ],
            debugLabel: '${story.debugLabel}_${role.name}',
          ),
        );
      }

      chapterPlans.add(
        TravelBookChapterPlan(
          input: input,
          storyDecision: story,
          memoryPlans: memoryPlans,
        ),
      );
    }

    final includeHighlights = allMemories.length >= 4;
    if (includeHighlights) {
      pageOutline.add(
        const TravelBookPlannedPage(
          role: TravelBookPageRole.highlights,
          debugLabel: 'highlights',
        ),
      );
    }
    pageOutline.add(
      const TravelBookPlannedPage(
        role: TravelBookPageRole.outro,
        debugLabel: 'outro',
      ),
    );

    return TravelBookBookPlan(
      includeIntro: includeIntro,
      includeMap: includeMap,
      includeHighlights: includeHighlights,
      chapters: chapterPlans,
      pageOutline: pageOutline,
    );
  }

  TravelBookPageRole _pickMemoryRole({
    required TravelBookChapterStoryDecision story,
    required EditorialTextAssessment assessment,
    required bool isPeak,
    required bool isLast,
  }) {
    if (isPeak) {
      return story.prefersTextLead && assessment.noteStrength >= 60
          ? TravelBookPageRole.chapterStory
          : TravelBookPageRole.chapterPeak;
    }
    if (assessment.noteStrength >= 68 && !assessment.weakNote) {
      return TravelBookPageRole.chapterStory;
    }
    if (story.style == TravelBookChapterStyle.denseTravelLog &&
        assessment.noteStrength >= 62 &&
        !assessment.weakNote) {
      return TravelBookPageRole.chapterStory;
    }
    if ((story.style == TravelBookChapterStyle.storyLed ||
            story.style == TravelBookChapterStyle.reflective ||
            story.prefersTextLead) &&
        assessment.noteStrength >= 58 &&
        !assessment.weakNote) {
      return TravelBookPageRole.chapterStory;
    }
    if (isLast &&
        (story.style == TravelBookChapterStyle.reflective ||
            story.style == TravelBookChapterStyle.storyLed)) {
      return TravelBookPageRole.chapterTransition;
    }
    return TravelBookPageRole.chapterSupport;
  }

  TravelBookPlanningTrace buildTrace({
    required TravelBookGenerationEngineMode engineMode,
    required TravelBookBookPlan plan,
    List<TravelBookPlannerCheck> plannerChecks =
        const <TravelBookPlannerCheck>[],
  }) {
    final chapterStyleCounts = <String, int>{};
    final entryStyleCounts = <String, int>{};
    for (final chapter in plan.chapters) {
      chapterStyleCounts.update(
        chapter.storyDecision.style.name,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
      entryStyleCounts.update(
        chapter.storyDecision.entryMode.name,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    final sequenceSummary = <String, int>{};
    for (final page in plan.pageOutline) {
      sequenceSummary.update(
        page.role.name,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    return TravelBookPlanningTrace(
      engineMode: engineMode,
      chapters: plan.chapters,
      pages: plan.pageOutline,
      plannerChecks: plannerChecks,
      sequenceSummary: sequenceSummary,
      chapterStyleCounts: chapterStyleCounts,
      entryStyleCounts: entryStyleCounts,
    );
  }

  TravelBookPageFamily _preferredFamilyForMemory(int photoCount) {
    if (photoCount >= 4) {
      return TravelBookPageFamily.quad;
    }
    if (photoCount == 3) {
      return TravelBookPageFamily.trio;
    }
    if (photoCount == 2) {
      return TravelBookPageFamily.duo;
    }
    return TravelBookPageFamily.single;
  }

  List<TravelBookPageFamily> _allowedFamilies(
    TravelBookPageFamily preferredFamily,
  ) {
    return switch (preferredFamily) {
      TravelBookPageFamily.quad => const [
        TravelBookPageFamily.quad,
        TravelBookPageFamily.trio,
        TravelBookPageFamily.duo,
        TravelBookPageFamily.single,
      ],
      TravelBookPageFamily.trio => const [
        TravelBookPageFamily.trio,
        TravelBookPageFamily.duo,
        TravelBookPageFamily.single,
      ],
      TravelBookPageFamily.duo => const [
        TravelBookPageFamily.duo,
        TravelBookPageFamily.single,
      ],
      TravelBookPageFamily.single => const [TravelBookPageFamily.single],
    };
  }

  TravelBookVisualWeight _preferredVisualWeightForRole(
    TravelBookPageRole role,
    TravelBookChapterStyle style,
  ) {
    switch (role) {
      case TravelBookPageRole.chapterPeak:
        return TravelBookVisualWeight.peak;
      case TravelBookPageRole.chapterStory:
        return style == TravelBookChapterStyle.storyLed
            ? TravelBookVisualWeight.high
            : TravelBookVisualWeight.medium;
      case TravelBookPageRole.chapterTransition:
        return TravelBookVisualWeight.low;
      case TravelBookPageRole.chapterSupport:
        return style == TravelBookChapterStyle.denseTravelLog
            ? TravelBookVisualWeight.medium
            : TravelBookVisualWeight.low;
      default:
        return TravelBookVisualWeight.medium;
    }
  }
}
