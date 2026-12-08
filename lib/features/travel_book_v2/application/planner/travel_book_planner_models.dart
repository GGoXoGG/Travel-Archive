import '../../domain/travel_book_types.dart';
import '../travel_book_layout_quality_service.dart';
import '../travel_book_source_service.dart';

enum TravelBookGenerationEngineMode { v2Baseline, v3Planner }

enum TravelBookPageRole {
  cover,
  introSummary,
  tripStats,
  map,
  chapterEntry,
  chapterInlineEntry,
  chapterPeak,
  chapterSupport,
  chapterStory,
  chapterTransition,
  highlights,
  outro,
}

enum TravelBookChapterStyle {
  fastCompact,
  photoLed,
  storyLed,
  denseTravelLog,
  reflective,
}

enum TravelBookTextMode {
  minimal,
  caption,
  editorial,
  story,
  fallbackContextual,
}

enum TravelBookChapterEntryMode { separate, inline, none }

enum TravelBookPageFamily { single, duo, trio, quad }

enum TravelBookVisualWeight { low, medium, high, peak }

enum TravelBookDecisionStage {
  role,
  familyEligibility,
  ranking,
  textOverride,
  layoutFallback,
}

class TravelBookDecisionReason {
  final TravelBookDecisionStage stage;
  final String ruleId;
  final String? before;
  final String after;
  final String details;

  const TravelBookDecisionReason({
    required this.stage,
    required this.ruleId,
    this.before,
    required this.after,
    required this.details,
  });

  Map<String, Object?> toJson() => {
    'stage': stage.name,
    'ruleId': ruleId,
    'before': before,
    'after': after,
    'details': details,
  };
}

class TravelBookPlannerCheck {
  final String id;
  final bool resolved;
  final String details;

  const TravelBookPlannerCheck({
    required this.id,
    required this.resolved,
    required this.details,
  });

  Map<String, Object?> toJson() => {
    'id': id,
    'resolved': resolved,
    'details': details,
  };
}

class TravelBookChapterPlannerInput {
  final String chapterKey;
  final int chapterIndex;
  final int totalChapters;
  final String chapterName;
  final String? countryName;
  final DateTime startDate;
  final DateTime endDate;
  final List<SourceMemory> memories;
  final String heroMemoryId;
  final String? heroPhotoId;
  final int totalPhotos;
  final Map<String, int> photoCountByMemory;
  final double averageNoteStrength;
  final double peakPhotoScore;
  final TripDensityProfile densityProfile;

  const TravelBookChapterPlannerInput({
    required this.chapterKey,
    required this.chapterIndex,
    required this.totalChapters,
    required this.chapterName,
    required this.countryName,
    required this.startDate,
    required this.endDate,
    required this.memories,
    required this.heroMemoryId,
    required this.heroPhotoId,
    required this.totalPhotos,
    required this.photoCountByMemory,
    required this.averageNoteStrength,
    required this.peakPhotoScore,
    required this.densityProfile,
  });
}

class TravelBookChapterStoryDecision {
  final String chapterKey;
  final TravelBookChapterStyle style;
  final TravelBookChapterEntryMode entryMode;
  final TravelBookLayoutVariant? openerVariant;
  final String peakMemoryId;
  final bool preferPeakHero;
  final bool prefersTextLead;
  final String debugLabel;

  const TravelBookChapterStoryDecision({
    required this.chapterKey,
    required this.style,
    required this.entryMode,
    required this.openerVariant,
    required this.peakMemoryId,
    required this.preferPeakHero,
    required this.prefersTextLead,
    required this.debugLabel,
  });

  TravelBookChapterStoryDecision copyWith({
    TravelBookChapterStyle? style,
    TravelBookChapterEntryMode? entryMode,
    TravelBookLayoutVariant? openerVariant,
    bool clearOpenerVariant = false,
    String? peakMemoryId,
    bool? preferPeakHero,
    bool? prefersTextLead,
    String? debugLabel,
  }) {
    return TravelBookChapterStoryDecision(
      chapterKey: chapterKey,
      style: style ?? this.style,
      entryMode: entryMode ?? this.entryMode,
      openerVariant: clearOpenerVariant
          ? null
          : (openerVariant ?? this.openerVariant),
      peakMemoryId: peakMemoryId ?? this.peakMemoryId,
      preferPeakHero: preferPeakHero ?? this.preferPeakHero,
      prefersTextLead: prefersTextLead ?? this.prefersTextLead,
      debugLabel: debugLabel ?? this.debugLabel,
    );
  }
}

class TravelBookTextTreatment {
  final String displayTitle;
  final String? displaySubtitle;
  final String? displayMeta;
  final String? excerpt;
  final String? bodyText;
  final bool bodyEligible;
  final String fallbackHeadingSource;
  final TravelBookTextMode mode;
  final bool promotesStoryLayout;
  final bool suppressesHero;
  final bool prefersCompactLayout;
  final String excerptLengthClass;

  const TravelBookTextTreatment({
    required this.displayTitle,
    this.displaySubtitle,
    this.displayMeta,
    this.excerpt,
    this.bodyText,
    required this.bodyEligible,
    required this.fallbackHeadingSource,
    required this.mode,
    this.promotesStoryLayout = false,
    this.suppressesHero = false,
    this.prefersCompactLayout = false,
    this.excerptLengthClass = 'none',
  });

  TravelBookTextTreatment copyWith({
    String? displayTitle,
    String? displaySubtitle,
    String? displayMeta,
    String? excerpt,
    String? bodyText,
    bool? bodyEligible,
    String? fallbackHeadingSource,
    TravelBookTextMode? mode,
    bool? promotesStoryLayout,
    bool? suppressesHero,
    bool? prefersCompactLayout,
    String? excerptLengthClass,
  }) {
    return TravelBookTextTreatment(
      displayTitle: displayTitle ?? this.displayTitle,
      displaySubtitle: displaySubtitle ?? this.displaySubtitle,
      displayMeta: displayMeta ?? this.displayMeta,
      excerpt: excerpt ?? this.excerpt,
      bodyText: bodyText ?? this.bodyText,
      bodyEligible: bodyEligible ?? this.bodyEligible,
      fallbackHeadingSource:
          fallbackHeadingSource ?? this.fallbackHeadingSource,
      mode: mode ?? this.mode,
      promotesStoryLayout: promotesStoryLayout ?? this.promotesStoryLayout,
      suppressesHero: suppressesHero ?? this.suppressesHero,
      prefersCompactLayout: prefersCompactLayout ?? this.prefersCompactLayout,
      excerptLengthClass: excerptLengthClass ?? this.excerptLengthClass,
    );
  }
}

class TravelBookMemoryPlan {
  final String memoryId;
  final TravelBookPageRole primaryRole;
  final TravelBookTextTreatment textTreatment;
  final bool preferHeroPromotion;
  final TravelBookPageFamily preferredFamily;
  final List<TravelBookPageFamily> allowedFamilies;
  final TravelBookVisualWeight preferredVisualWeight;
  final bool sequenceAdjusted;
  final String debugLabel;

  const TravelBookMemoryPlan({
    required this.memoryId,
    required this.primaryRole,
    required this.textTreatment,
    required this.preferHeroPromotion,
    required this.preferredFamily,
    required this.allowedFamilies,
    required this.preferredVisualWeight,
    required this.sequenceAdjusted,
    required this.debugLabel,
  });

  TravelBookMemoryPlan copyWith({
    TravelBookPageRole? primaryRole,
    TravelBookTextTreatment? textTreatment,
    bool? preferHeroPromotion,
    TravelBookPageFamily? preferredFamily,
    List<TravelBookPageFamily>? allowedFamilies,
    TravelBookVisualWeight? preferredVisualWeight,
    bool? sequenceAdjusted,
    String? debugLabel,
  }) {
    return TravelBookMemoryPlan(
      memoryId: memoryId,
      primaryRole: primaryRole ?? this.primaryRole,
      textTreatment: textTreatment ?? this.textTreatment,
      preferHeroPromotion: preferHeroPromotion ?? this.preferHeroPromotion,
      preferredFamily: preferredFamily ?? this.preferredFamily,
      allowedFamilies: allowedFamilies ?? this.allowedFamilies,
      preferredVisualWeight:
          preferredVisualWeight ?? this.preferredVisualWeight,
      sequenceAdjusted: sequenceAdjusted ?? this.sequenceAdjusted,
      debugLabel: debugLabel ?? this.debugLabel,
    );
  }
}

class TravelBookChapterPlan {
  final TravelBookChapterPlannerInput input;
  final TravelBookChapterStoryDecision storyDecision;
  final List<TravelBookMemoryPlan> memoryPlans;

  const TravelBookChapterPlan({
    required this.input,
    required this.storyDecision,
    required this.memoryPlans,
  });

  TravelBookChapterPlan copyWith({
    TravelBookChapterStoryDecision? storyDecision,
    List<TravelBookMemoryPlan>? memoryPlans,
  }) {
    return TravelBookChapterPlan(
      input: input,
      storyDecision: storyDecision ?? this.storyDecision,
      memoryPlans: memoryPlans ?? this.memoryPlans,
    );
  }
}

class TravelBookPlannedPage {
  final TravelBookPageRole role;
  final String? chapterKey;
  final String? memoryId;
  final TravelBookPageFamily? family;
  final TravelBookLayoutVariant? layoutVariant;
  final TravelBookVisualWeight visualWeight;
  final TravelBookTextMode? textMode;
  final List<TravelBookDecisionReason> reasonTrail;
  final String debugLabel;

  const TravelBookPlannedPage({
    required this.role,
    this.chapterKey,
    this.memoryId,
    this.family,
    this.layoutVariant,
    this.visualWeight = TravelBookVisualWeight.medium,
    this.textMode,
    this.reasonTrail = const <TravelBookDecisionReason>[],
    required this.debugLabel,
  });

  TravelBookPlannedPage copyWith({
    TravelBookPageRole? role,
    TravelBookPageFamily? family,
    bool clearFamily = false,
    TravelBookLayoutVariant? layoutVariant,
    bool clearLayoutVariant = false,
    TravelBookVisualWeight? visualWeight,
    TravelBookTextMode? textMode,
    bool clearTextMode = false,
    List<TravelBookDecisionReason>? reasonTrail,
    String? debugLabel,
  }) {
    return TravelBookPlannedPage(
      role: role ?? this.role,
      chapterKey: chapterKey,
      memoryId: memoryId,
      family: clearFamily ? null : (family ?? this.family),
      layoutVariant: clearLayoutVariant
          ? null
          : (layoutVariant ?? this.layoutVariant),
      visualWeight: visualWeight ?? this.visualWeight,
      textMode: clearTextMode ? null : (textMode ?? this.textMode),
      reasonTrail: reasonTrail ?? this.reasonTrail,
      debugLabel: debugLabel ?? this.debugLabel,
    );
  }

  Map<String, Object?> toJson() => {
    'role': role.name,
    'chapterKey': chapterKey,
    'memoryId': memoryId,
    'family': family?.name,
    'layoutVariant': layoutVariant?.name,
    'visualWeight': visualWeight.name,
    'textMode': textMode?.name,
    'reasonTrail': [for (final reason in reasonTrail) reason.toJson()],
    'debugLabel': debugLabel,
  };
}

class TravelBookPageDecision {
  final TravelBookPageRole role;
  final String? chapterKey;
  final String? memoryId;
  final TravelBookPageFamily family;
  final TravelBookTemplateId templateId;
  final TravelBookLayoutVariant? layoutVariant;
  final List<String> selectedPhotoIds;
  final TravelBookVisualWeight visualWeight;
  final TravelBookTextMode textMode;
  final List<TravelBookDecisionReason> reasonTrail;
  final String debugLabel;

  const TravelBookPageDecision({
    required this.role,
    required this.chapterKey,
    required this.memoryId,
    required this.family,
    required this.templateId,
    required this.layoutVariant,
    required this.selectedPhotoIds,
    required this.visualWeight,
    required this.textMode,
    required this.reasonTrail,
    required this.debugLabel,
  });

  TravelBookPageDecision copyWith({
    TravelBookPageRole? role,
    TravelBookPageFamily? family,
    TravelBookTemplateId? templateId,
    TravelBookLayoutVariant? layoutVariant,
    bool clearLayoutVariant = false,
    List<String>? selectedPhotoIds,
    TravelBookVisualWeight? visualWeight,
    TravelBookTextMode? textMode,
    List<TravelBookDecisionReason>? reasonTrail,
    String? debugLabel,
  }) {
    return TravelBookPageDecision(
      role: role ?? this.role,
      chapterKey: chapterKey,
      memoryId: memoryId,
      family: family ?? this.family,
      templateId: templateId ?? this.templateId,
      layoutVariant: clearLayoutVariant
          ? null
          : (layoutVariant ?? this.layoutVariant),
      selectedPhotoIds: selectedPhotoIds ?? this.selectedPhotoIds,
      visualWeight: visualWeight ?? this.visualWeight,
      textMode: textMode ?? this.textMode,
      reasonTrail: reasonTrail ?? this.reasonTrail,
      debugLabel: debugLabel ?? this.debugLabel,
    );
  }

  Map<String, Object?> toJson() => {
    'role': role.name,
    'chapterKey': chapterKey,
    'memoryId': memoryId,
    'family': family.name,
    'templateId': templateId.name,
    'layoutVariant': layoutVariant?.name,
    'selectedPhotoIds': selectedPhotoIds,
    'visualWeight': visualWeight.name,
    'textMode': textMode.name,
    'reasonTrail': [for (final reason in reasonTrail) reason.toJson()],
    'debugLabel': debugLabel,
  };
}

class TravelBookSequenceState {
  final List<TravelBookPlannedPage> committedPages;
  final List<TravelBookPageFamily> recentFamilies;
  final List<TravelBookVisualWeight> recentVisualWeights;
  final List<TravelBookTextMode> recentTextModes;
  final int recentHeroCount;
  final int recentDenseCount;
  final int recentTransitionCount;

  const TravelBookSequenceState({
    required this.committedPages,
    required this.recentFamilies,
    required this.recentVisualWeights,
    required this.recentTextModes,
    required this.recentHeroCount,
    required this.recentDenseCount,
    required this.recentTransitionCount,
  });

  factory TravelBookSequenceState.empty() => const TravelBookSequenceState(
    committedPages: <TravelBookPlannedPage>[],
    recentFamilies: <TravelBookPageFamily>[],
    recentVisualWeights: <TravelBookVisualWeight>[],
    recentTextModes: <TravelBookTextMode>[],
    recentHeroCount: 0,
    recentDenseCount: 0,
    recentTransitionCount: 0,
  );
}

class TravelBookBookPlan {
  final bool includeIntro;
  final bool includeMap;
  final bool includeHighlights;
  final List<TravelBookChapterPlan> chapters;
  final List<TravelBookPlannedPage> pageOutline;

  const TravelBookBookPlan({
    required this.includeIntro,
    required this.includeMap,
    required this.includeHighlights,
    required this.chapters,
    required this.pageOutline,
  });

  TravelBookBookPlan copyWith({
    List<TravelBookChapterPlan>? chapters,
    List<TravelBookPlannedPage>? pageOutline,
  }) {
    return TravelBookBookPlan(
      includeIntro: includeIntro,
      includeMap: includeMap,
      includeHighlights: includeHighlights,
      chapters: chapters ?? this.chapters,
      pageOutline: pageOutline ?? this.pageOutline,
    );
  }
}

class TravelBookPlanningTrace {
  final TravelBookGenerationEngineMode engineMode;
  final List<TravelBookChapterPlan> chapters;
  final List<TravelBookPlannedPage> pages;
  final List<TravelBookPlannerCheck> plannerChecks;
  final Map<String, int> sequenceSummary;
  final Map<String, int> chapterStyleCounts;
  final Map<String, int> entryStyleCounts;

  const TravelBookPlanningTrace({
    required this.engineMode,
    required this.chapters,
    required this.pages,
    this.plannerChecks = const <TravelBookPlannerCheck>[],
    this.sequenceSummary = const <String, int>{},
    this.chapterStyleCounts = const <String, int>{},
    this.entryStyleCounts = const <String, int>{},
  });

  Map<String, Object?> toJson() => {
    'engineMode': engineMode.name,
    'chapters': [
      for (final chapter in chapters)
        {
          'chapterKey': chapter.input.chapterKey,
          'chapterName': chapter.input.chapterName,
          'style': chapter.storyDecision.style.name,
          'entryMode': chapter.storyDecision.entryMode.name,
          'openerVariant': chapter.storyDecision.openerVariant?.name,
          'peakMemoryId': chapter.storyDecision.peakMemoryId,
          'preferPeakHero': chapter.storyDecision.preferPeakHero,
          'prefersTextLead': chapter.storyDecision.prefersTextLead,
          'debugLabel': chapter.storyDecision.debugLabel,
          'memories': [
            for (final memory in chapter.memoryPlans)
              {
                'memoryId': memory.memoryId,
                'role': memory.primaryRole.name,
                'textMode': memory.textTreatment.mode.name,
                'preferHeroPromotion': memory.preferHeroPromotion,
                'preferredFamily': memory.preferredFamily.name,
                'allowedFamilies': [
                  for (final family in memory.allowedFamilies) family.name,
                ],
                'preferredVisualWeight': memory.preferredVisualWeight.name,
                'sequenceAdjusted': memory.sequenceAdjusted,
                'debugLabel': memory.debugLabel,
                'title': memory.textTreatment.displayTitle,
              },
          ],
        },
    ],
    'pages': [for (final page in pages) page.toJson()],
    'plannerChecks': [for (final check in plannerChecks) check.toJson()],
    'sequenceSummary': sequenceSummary,
    'chapterStyleCounts': chapterStyleCounts,
    'entryStyleCounts': entryStyleCounts,
  };
}
