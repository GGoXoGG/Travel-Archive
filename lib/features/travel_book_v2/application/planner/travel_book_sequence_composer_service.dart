import 'travel_book_planner_models.dart';

class TravelBookSequenceComposerService {
  const TravelBookSequenceComposerService();

  TravelBookBookPlan compose({required TravelBookBookPlan plan}) {
    final adjustedChapters = <TravelBookChapterPlan>[];
    final outline = <TravelBookPlannedPage>[
      const TravelBookPlannedPage(
        role: TravelBookPageRole.cover,
        visualWeight: TravelBookVisualWeight.peak,
        debugLabel: 'cover',
      ),
    ];

    if (plan.includeIntro) {
      outline.add(
        const TravelBookPlannedPage(
          role: TravelBookPageRole.introSummary,
          visualWeight: TravelBookVisualWeight.medium,
          debugLabel: 'intro_summary',
        ),
      );
    }
    outline.add(
      const TravelBookPlannedPage(
        role: TravelBookPageRole.tripStats,
        visualWeight: TravelBookVisualWeight.low,
        debugLabel: 'trip_stats',
      ),
    );
    if (plan.includeMap) {
      outline.add(
        const TravelBookPlannedPage(
          role: TravelBookPageRole.map,
          visualWeight: TravelBookVisualWeight.low,
          debugLabel: 'overview_map',
        ),
      );
    }

    var recentSeparateEntries = 0;
    var state = TravelBookSequenceState.empty();
    for (final chapter in plan.chapters) {
      var storyDecision = chapter.storyDecision;
      if (storyDecision.entryMode == TravelBookChapterEntryMode.separate &&
          recentSeparateEntries >= 2 &&
          storyDecision.style != TravelBookChapterStyle.photoLed) {
        final softenedEntry =
            storyDecision.style == TravelBookChapterStyle.fastCompact
            ? TravelBookChapterEntryMode.none
            : TravelBookChapterEntryMode.inline;
        storyDecision = storyDecision.copyWith(
          entryMode: softenedEntry,
          clearOpenerVariant:
              softenedEntry != TravelBookChapterEntryMode.separate,
          debugLabel: '${storyDecision.debugLabel}_sequence_softened',
        );
      }

      if (storyDecision.entryMode == TravelBookChapterEntryMode.separate) {
        recentSeparateEntries += 1;
        final entryPage = TravelBookPlannedPage(
          role: TravelBookPageRole.chapterEntry,
          chapterKey: chapter.input.chapterKey,
          visualWeight: TravelBookVisualWeight.medium,
          reasonTrail: [
            const TravelBookDecisionReason(
              stage: TravelBookDecisionStage.role,
              ruleId: 'sequence_keep_entry',
              before: 'chapter_entry_candidate',
              after: 'chapterEntry',
              details:
                  'Sequence composer kept a dedicated chapter entry because recent transition density stayed acceptable.',
            ),
          ],
          debugLabel: '${storyDecision.debugLabel}_entry',
        );
        outline.add(entryPage);
        state = _appendState(state, entryPage);
      } else if (storyDecision.entryMode == TravelBookChapterEntryMode.inline) {
        recentSeparateEntries = 0;
      } else {
        recentSeparateEntries = 0;
      }

      final orderedMemoryPlans = _rebalanceMemoryOrderForEntry(
        storyDecision,
        chapter.memoryPlans,
      );
      final adjustedMemoryPlans = <TravelBookMemoryPlan>[];
      for (
        var memoryIndex = 0;
        memoryIndex < orderedMemoryPlans.length;
        memoryIndex++
      ) {
        final memoryPlan = orderedMemoryPlans[memoryIndex];
        var adjusted = memoryPlan;
        final lastTwo = state.committedPages
            .where((page) => _isContentRole(page.role))
            .toList(growable: false);
        final recentContent = lastTwo.length <= 2
            ? lastTwo
            : lastTwo.sublist(lastTwo.length - 2);

        final twoHighWeight =
            recentContent.length == 2 &&
            recentContent.every(
              (page) =>
                  page.visualWeight == TravelBookVisualWeight.high ||
                  page.visualWeight == TravelBookVisualWeight.peak,
            );
        final textHeavyStreak =
            recentContent.length == 2 &&
            recentContent.every(
              (page) =>
                  page.textMode == TravelBookTextMode.story ||
                  page.textMode == TravelBookTextMode.editorial,
            );
        final captionHeavyStreak =
            recentContent.length == 2 &&
            recentContent.every(_isCaptionHeavyPage);
        final denseFamilyStreak =
            recentContent.length == 2 &&
            recentContent.every(
              (page) =>
                  page.family == TravelBookPageFamily.trio ||
                  page.family == TravelBookPageFamily.quad,
            );
        final sameRoleStreak =
            recentContent.length == 2 &&
            recentContent.every((page) => page.role == adjusted.primaryRole);
        final singleStreak =
            recentContent.length == 2 &&
            recentContent.every(
              (page) => page.family == TravelBookPageFamily.single,
            );
        final lateBookDense =
            state.recentDenseCount >= 3 &&
            (adjusted.preferredFamily == TravelBookPageFamily.trio ||
                adjusted.preferredFamily == TravelBookPageFamily.quad) &&
            adjusted.primaryRole != TravelBookPageRole.chapterPeak;
        final firstAfterSeparateEntry =
            storyDecision.entryMode == TravelBookChapterEntryMode.separate &&
            memoryIndex == 0;

        if (adjusted.primaryRole != TravelBookPageRole.chapterPeak &&
            twoHighWeight) {
          adjusted = adjusted.copyWith(
            preferredVisualWeight: TravelBookVisualWeight.low,
            sequenceAdjusted: true,
            debugLabel: '${adjusted.debugLabel}_after_peak_relief',
          );
        }
        if (textHeavyStreak &&
            adjusted.primaryRole == TravelBookPageRole.chapterSupport) {
          adjusted = adjusted.copyWith(
            preferredVisualWeight: TravelBookVisualWeight.low,
            sequenceAdjusted: true,
            debugLabel: '${adjusted.debugLabel}_text_relief',
          );
        }
        if (sameRoleStreak &&
            adjusted.primaryRole == TravelBookPageRole.chapterSupport &&
            adjusted.preferredVisualWeight != TravelBookVisualWeight.low) {
          adjusted = adjusted.copyWith(
            preferredVisualWeight: TravelBookVisualWeight.low,
            sequenceAdjusted: true,
            debugLabel: '${adjusted.debugLabel}_role_variation',
          );
        }
        if (captionHeavyStreak &&
            adjusted.primaryRole != TravelBookPageRole.chapterPeak) {
          adjusted = adjusted.copyWith(
            preferredVisualWeight: TravelBookVisualWeight.low,
            sequenceAdjusted: true,
            textTreatment: adjusted.textTreatment.copyWith(
              prefersCompactLayout:
                  adjusted.preferredFamily == TravelBookPageFamily.single
                  ? true
                  : adjusted.textTreatment.prefersCompactLayout,
              suppressesHero:
                  adjusted.preferredFamily == TravelBookPageFamily.single
                  ? true
                  : adjusted.textTreatment.suppressesHero,
            ),
            debugLabel: '${adjusted.debugLabel}_caption_relief',
          );
        }
        if (denseFamilyStreak &&
            adjusted.primaryRole != TravelBookPageRole.chapterPeak &&
            (adjusted.preferredFamily == TravelBookPageFamily.trio ||
                adjusted.preferredFamily == TravelBookPageFamily.quad)) {
          adjusted = adjusted.copyWith(
            preferredVisualWeight: TravelBookVisualWeight.low,
            sequenceAdjusted: true,
            debugLabel: '${adjusted.debugLabel}_dense_breathing_room',
          );
        }
        if (lateBookDense) {
          adjusted = adjusted.copyWith(
            preferredVisualWeight: TravelBookVisualWeight.low,
            sequenceAdjusted: true,
            debugLabel: '${adjusted.debugLabel}_late_book_softened',
          );
        }
        if (singleStreak &&
            adjusted.preferredFamily == TravelBookPageFamily.single &&
            adjusted.primaryRole != TravelBookPageRole.chapterPeak) {
          adjusted = adjusted.copyWith(
            sequenceAdjusted: true,
            textTreatment: adjusted.textTreatment.copyWith(
              prefersCompactLayout:
                  adjusted.textTreatment.mode != TravelBookTextMode.story,
              suppressesHero: true,
              promotesStoryLayout:
                  adjusted.primaryRole == TravelBookPageRole.chapterStory,
            ),
            debugLabel: '${adjusted.debugLabel}_single_tone_relief',
          );
        }
        if (firstAfterSeparateEntry &&
            adjusted.primaryRole == TravelBookPageRole.chapterSupport &&
            adjusted.preferredVisualWeight != TravelBookVisualWeight.high) {
          adjusted = adjusted.copyWith(
            preferredVisualWeight: TravelBookVisualWeight.medium,
            sequenceAdjusted: true,
            textTreatment:
                adjusted.preferredFamily == TravelBookPageFamily.single &&
                    adjusted.textTreatment.bodyEligible
                ? adjusted.textTreatment.copyWith(
                    promotesStoryLayout: true,
                    suppressesHero: true,
                    prefersCompactLayout: false,
                  )
                : adjusted.textTreatment,
            debugLabel: '${adjusted.debugLabel}_post_entry_landing',
          );
        }

        adjustedMemoryPlans.add(adjusted);
        final page = TravelBookPlannedPage(
          role: adjusted.primaryRole,
          chapterKey: chapter.input.chapterKey,
          memoryId: adjusted.memoryId,
          family: adjusted.preferredFamily,
          visualWeight: adjusted.preferredVisualWeight,
          textMode: adjusted.textTreatment.mode,
          reasonTrail: [
            TravelBookDecisionReason(
              stage: TravelBookDecisionStage.role,
              ruleId: adjusted.sequenceAdjusted
                  ? 'sequence_adjusted_memory_role'
                  : 'sequence_keep_memory_role',
              before: chapter.storyDecision.entryMode.name,
              after: adjusted.primaryRole.name,
              details: adjusted.sequenceAdjusted
                  ? 'Sequence composer reduced visual intensity to avoid repetitive pacing.'
                  : 'Sequence composer kept the planned role and intensity.',
            ),
          ],
          debugLabel: adjusted.debugLabel,
        );
        outline.add(page);
        state = _appendState(state, page);
      }

      adjustedChapters.add(
        chapter.copyWith(
          storyDecision: storyDecision,
          memoryPlans: adjustedMemoryPlans,
        ),
      );
    }

    if (plan.includeHighlights) {
      outline.add(
        const TravelBookPlannedPage(
          role: TravelBookPageRole.highlights,
          visualWeight: TravelBookVisualWeight.medium,
          debugLabel: 'highlights',
        ),
      );
    }
    outline.add(
      const TravelBookPlannedPage(
        role: TravelBookPageRole.outro,
        visualWeight: TravelBookVisualWeight.low,
        debugLabel: 'outro',
      ),
    );

    return plan.copyWith(chapters: adjustedChapters, pageOutline: outline);
  }

  TravelBookSequenceState _appendState(
    TravelBookSequenceState state,
    TravelBookPlannedPage page,
  ) {
    final committedPages = [...state.committedPages, page];
    final recentFamilies = [
      ...state.recentFamilies,
      if (page.family != null) page.family!,
    ];
    final recentVisualWeights = [
      ...state.recentVisualWeights,
      page.visualWeight,
    ];
    final recentTextModes = [
      ...state.recentTextModes,
      if (page.textMode != null) page.textMode!,
    ];
    final recentSlice = recentVisualWeights.length > 4
        ? recentVisualWeights.sublist(recentVisualWeights.length - 4)
        : recentVisualWeights;
    final recentFamilySlice = recentFamilies.length > 4
        ? recentFamilies.sublist(recentFamilies.length - 4)
        : recentFamilies;
    final recentTextSlice = recentTextModes.length > 4
        ? recentTextModes.sublist(recentTextModes.length - 4)
        : recentTextModes;
    return TravelBookSequenceState(
      committedPages: committedPages,
      recentFamilies: recentFamilySlice,
      recentVisualWeights: recentSlice,
      recentTextModes: recentTextSlice,
      recentHeroCount: recentSlice
          .where((weight) => weight == TravelBookVisualWeight.peak)
          .length,
      recentDenseCount: recentFamilySlice
          .where(
            (family) =>
                family == TravelBookPageFamily.trio ||
                family == TravelBookPageFamily.quad,
          )
          .length,
      recentTransitionCount: committedPages
          .where(
            (page) =>
                page.role == TravelBookPageRole.chapterEntry ||
                page.role == TravelBookPageRole.chapterInlineEntry ||
                page.role == TravelBookPageRole.chapterTransition,
          )
          .length,
    );
  }

  bool _isContentRole(TravelBookPageRole role) {
    return role == TravelBookPageRole.chapterPeak ||
        role == TravelBookPageRole.chapterStory ||
        role == TravelBookPageRole.chapterSupport ||
        role == TravelBookPageRole.chapterTransition;
  }

  bool _isCaptionHeavyPage(TravelBookPlannedPage page) {
    return page.textMode == TravelBookTextMode.story ||
        page.textMode == TravelBookTextMode.editorial;
  }

  List<TravelBookMemoryPlan> _rebalanceMemoryOrderForEntry(
    TravelBookChapterStoryDecision storyDecision,
    List<TravelBookMemoryPlan> memoryPlans,
  ) {
    if (storyDecision.entryMode != TravelBookChapterEntryMode.separate ||
        memoryPlans.isEmpty ||
        memoryPlans.first.primaryRole == TravelBookPageRole.chapterPeak) {
      return memoryPlans;
    }
    final peakIndex = memoryPlans.indexWhere(
      (plan) => plan.primaryRole == TravelBookPageRole.chapterPeak,
    );
    if (peakIndex <= 0) {
      return memoryPlans;
    }
    final reordered = [...memoryPlans];
    final peak = reordered.removeAt(peakIndex);
    reordered.insert(
      0,
      peak.copyWith(debugLabel: '${peak.debugLabel}_entry_landing'),
    );
    return reordered;
  }
}
