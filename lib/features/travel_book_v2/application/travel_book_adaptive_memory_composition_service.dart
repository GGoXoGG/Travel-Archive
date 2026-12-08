import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_generation_models.dart';
import 'travel_book_memory_layout_decision_service.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_memory_composition_policy.dart';
import 'travel_book_narrative_layout_service.dart';
import 'travel_book_page_rhythm_optimizer.dart';
import 'travel_book_photo_grouping_service.dart';
import 'travel_book_photo_relevance_service.dart';
import 'travel_book_source_service.dart';
import 'travel_book_step_text_cleanup_service.dart';
import 'travel_book_memory_selection.dart';
import 'travel_book_memory_semantic_resolver.dart';

/// One explainable memory-composition decision.
class TravelBookAdaptiveMemoryDecision {
  final String memoryId;
  final int photoCount;
  final int pageCount;
  final TravelBookNarrativeDensity narrativeDensity;
  final bool manualGroupingPreserved;
  final bool manualGroupingAdjusted;
  final List<String> pageSignatures;
  final List<List<String>> resolvedPhotoGroups;
  final List<String> layoutDebugLabels;

  const TravelBookAdaptiveMemoryDecision({
    required this.memoryId,
    required this.photoCount,
    required this.pageCount,
    required this.narrativeDensity,
    required this.manualGroupingPreserved,
    this.manualGroupingAdjusted = false,
    required this.pageSignatures,
    this.resolvedPhotoGroups = const <List<String>>[],
    this.layoutDebugLabels = const <String>[],
  });
}

class TravelBookAdaptiveMemoryCompositionResult {
  final List<GeneratedTravelBookPage> pages;
  final List<TravelBookAdaptiveMemoryDecision> decisions;
  final List<String> warnings;
  final int rhythmAdjustedPageCount;
  final double rhythmTotalCost;
  final List<TravelBookRhythmTraceEntry> rhythmTrace;

  const TravelBookAdaptiveMemoryCompositionResult({
    required this.pages,
    required this.decisions,
    required this.warnings,
    this.rhythmAdjustedPageCount = 0,
    this.rhythmTotalCost = 0,
    this.rhythmTrace = const <TravelBookRhythmTraceEntry>[],
  });
}

/// Adaptive composition for memory/story pages in the Polarsteps-like book.
///
/// Hard invariants:
/// - every selected, available photo is emitted exactly once on a memory page;
/// - manual photo-group boundaries and author order are preserved;
/// - no layout depends on cropping a memory photo;
/// - text is measured before it is assigned to a clamped caption surface;
/// - missing media never reserves an empty visual slot;
/// - title/location/date metadata travels with every memory page.
///
/// The service intentionally reuses the repository's modern memory templates
/// (hero/duo/trio/quad) rather than introducing a parallel rendering system.
class TravelBookAdaptiveMemoryCompositionService {
  final TravelBookPhotoGroupingService _grouping;
  final TravelBookMemoryLayoutDecisionService _layoutDecision;
  final TravelBookNarrativeLayoutService _narrative;
  final TravelBookPhotoRelevanceService _photoRelevance;
  final TravelBookStepTextCleanupService _textCleanup;
  final TravelBookMemorySemanticResolver _semantics;
  final TravelBookPageRhythmOptimizer _rhythmOptimizer;

  const TravelBookAdaptiveMemoryCompositionService({
    TravelBookPhotoGroupingService grouping =
        const TravelBookPhotoGroupingService(),
    TravelBookMemoryLayoutDecisionService layoutDecision =
        const TravelBookMemoryLayoutDecisionService(),
    TravelBookNarrativeLayoutService narrative =
        const TravelBookNarrativeLayoutService(),
    TravelBookPhotoRelevanceService photoRelevance =
        const TravelBookPhotoRelevanceService(),
    TravelBookStepTextCleanupService textCleanup =
        const TravelBookStepTextCleanupService(),
    TravelBookMemorySemanticResolver semantics =
        const TravelBookMemorySemanticResolver(),
    TravelBookPageRhythmOptimizer rhythmOptimizer =
        const TravelBookPageRhythmOptimizer(),
  }) : _grouping = grouping,
       _layoutDecision = layoutDecision,
       _narrative = narrative,
       _photoRelevance = photoRelevance,
       _textCleanup = textCleanup,
       _semantics = semantics,
       _rhythmOptimizer = rhythmOptimizer;

  TravelBookAdaptiveMemoryCompositionResult compose({
    required String localeTag,
    required TravelBookEditorState editorState,
    required TravelBookThemePack theme,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    final copy = TravelBookEditorialCopy.forLocale(localeTag);
    final memoryById = <String, SourceMemory>{
      for (final memory in memories) memory.id: memory,
    };
    final photoById = <String, SourcePhoto>{
      for (final photos in photosByMemory.values)
        for (final photo in photos) photo.id: photo,
    };
    final relevance = _scoreRelevance(
      editorState: editorState,
      memoryById: memoryById,
      photoById: photoById,
      photoMetrics: photoMetrics,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );

    final pages = <GeneratedTravelBookPage>[];
    final decisionDrafts = <_AdaptiveDecisionDraft>[];
    final warnings = <String>[];

    for (final step in editorState.steps.where((value) => value.included)) {
      final memory = memoryById[step.memoryId];
      if (memory == null) {
        warnings.add('missing_memory:${step.memoryId}');
        continue;
      }

      final availableIds = _availableIncludedPhotoIds(
        step,
        photoById: photoById,
        photoMetrics: photoMetrics,
      );
      final cleanedNote = editorState.settings.showStepText
          ? _textCleanup.clean(step.note)
          : null;
      final note = cleanedNote?.trim() ?? '';
      final narrativeContext = _narrativeContext(
        step,
        memory,
        copy,
        localeTag: localeTag,
      );
      final density = _narrative.classify(
        note,
        localeTag: localeTag,
        context: narrativeContext,
      );
      for (final photoId in availableIds) {
        final metrics = photoMetrics[photoId];
        if (metrics != null &&
            _shortSide(metrics) <
                TravelBookMemoryCompositionPolicy
                    .lowResolutionWarningShortSidePx) {
          warnings.add('low_resolution_media:${memory.id}:$photoId');
        }
      }
      final grouping = _resolveGroups(
        step: step,
        availablePhotoIds: availableIds,
        photoMetrics: photoMetrics,
        relevance: relevance,
        narrativeDensity: density,
        hasNarrative: note.isNotEmpty,
        note: note,
        localeTag: localeTag,
        narrativeContext: narrativeContext,
      );
      final groups = grouping.groups;
      warnings.addAll(grouping.warnings);

      final memoryPages = <GeneratedTravelBookPage>[];
      // With no photos, preserve the memory's metadata even in photo-only mode.
      final photosOnly =
          !editorState.settings.showStepText && availableIds.isNotEmpty;

      // Photo-only is a non-destructive presentation mode. It deliberately
      // consumes the same persisted groups, order and layout locks as the
      // regular composition, but emits no visible title, date, location or
      // narrative blocks. Turning the setting off therefore restores copy on
      // top of the latest authored photo arrangement instead of reviving an
      // old snapshot.
      if (photosOnly) {
        for (final group in groups) {
          final ids = group.photoIds;
          if (ids.isEmpty) continue;
          final useSingleStorySurface =
              ids.length == 1 &&
              (group.layoutVariantOverride ==
                      TravelBookLayoutVariant.singlePhotoStory ||
                  group.layoutVariantOverride ==
                      TravelBookLayoutVariant.singlePhotoStoryReversed);
          memoryPages.add(
            useSingleStorySurface
                ? _storyPage(
                    step: step,
                    memory: memory,
                    theme: theme,
                    copy: copy,
                    localeTag: localeTag,
                    note: '',
                    photoId: ids.first,
                    reversed:
                        group.layoutVariantOverride ==
                        TravelBookLayoutVariant.singlePhotoStoryReversed,
                    photoById: photoById,
                    photoMetrics: photoMetrics,
                    includeStepMeta: false,
                    showMetadata: false,
                  )
                : _photoPage(
                    step: step,
                    memory: memory,
                    theme: theme,
                    copy: copy,
                    localeTag: localeTag,
                    photoIds: ids,
                    note: '',
                    photoById: photoById,
                    photoMetrics: photoMetrics,
                    relevance: relevance,
                    manualOrder: step.photoGroupingIsManual,
                    preferredVariant: group.layoutVariantOverride,
                    preferredPlanId: group.layoutPlanIdOverride,
                    preferredHeroPhotoId: group.heroPhotoIdOverride,
                    userLocked: group.hasAuthorLayoutIntent,
                    includeStepMeta: false,
                    showMetadata: false,
                  ),
          );
        }
        if (memoryPages.isEmpty) {
          warnings.add('photo_only_memory_without_media:${step.memoryId}');
          continue;
        }
        final startPageIndex = pages.length;
        pages.addAll(memoryPages);
        decisionDrafts.add(
          _AdaptiveDecisionDraft(
            memoryId: memory.id,
            photoCount: availableIds.length,
            narrativeDensity: density,
            manualGroupingPreserved:
                step.photoGroupingIsManual && !grouping.manualGroupingAdjusted,
            manualGroupingAdjusted: grouping.manualGroupingAdjusted,
            startPageIndex: startPageIndex,
            pageCount: memoryPages.length,
          ),
        );
        continue;
      }

      var firstPageHasMeta = false;
      var narrativeAssigned = false;
      var groupCursor = 0;
      final forceSeparateNarrative =
          step.narrativePlacement ==
          TravelBookNarrativePlacement.separateTextPage;
      final forceSharedNarrative =
          step.narrativePlacement ==
          TravelBookNarrativePlacement.shareWithFirstPhotoPage;

      if (note.isNotEmpty && groups.isNotEmpty && !forceSeparateNarrative) {
        final firstGroup = groups.first;
        final firstPhotoIds = firstGroup.photoIds;
        final firstSlot = _narrativeSlotForPhotoGroup(
          firstPhotoIds,
          photoMetrics: photoMetrics,
          preferredVariant: firstGroup.layoutVariantOverride,
        );
        if (firstSlot != null) {
          final firstContext = firstPhotoIds.length == 1
              ? narrativeContext.withPhotoAspectRatio(
                  photoMetrics[firstPhotoIds.first]?.aspectRatio,
                )
              : narrativeContext;
          final resolvedNarrative = _shareableNarrativePlan(
            note,
            slot: firstSlot,
            localeTag: localeTag,
            context: firstContext,
          );
          if (resolvedNarrative != null) {
            final plan = resolvedNarrative.plan;
            final useStorySurface =
                firstPhotoIds.length == 1 &&
                firstGroup.layoutVariantOverride !=
                    TravelBookLayoutVariant.singlePhotoCard;
            memoryPages.add(
              useStorySurface
                  ? _storyPage(
                      step: step,
                      memory: memory,
                      theme: theme,
                      copy: copy,
                      localeTag: localeTag,
                      note: plan.firstChunk,
                      photoId: firstPhotoIds.first,
                      reversed:
                          firstGroup.layoutVariantOverride ==
                          TravelBookLayoutVariant.singlePhotoStoryReversed,
                      photoById: photoById,
                      photoMetrics: photoMetrics,
                      includeStepMeta: true,
                      metadataScale: resolvedNarrative.metadataScale,
                    )
                  : _photoPage(
                      step: step,
                      memory: memory,
                      theme: theme,
                      copy: copy,
                      localeTag: localeTag,
                      photoIds: firstPhotoIds,
                      note: plan.firstChunk,
                      photoById: photoById,
                      photoMetrics: photoMetrics,
                      relevance: relevance,
                      manualOrder: step.photoGroupingIsManual,
                      preferredVariant: firstGroup.layoutVariantOverride,
                      preferredPlanId: firstGroup.layoutPlanIdOverride,
                      preferredHeroPhotoId: firstGroup.heroPhotoIdOverride,
                      userLocked: firstGroup.hasAuthorLayoutIntent,
                      includeStepMeta: true,
                    ),
            );
            firstPageHasMeta = true;
            narrativeAssigned = true;
            groupCursor = 1;
            _appendContinuations(
              memoryPages,
              chunks: plan.continuationChunks,
              step: step,
              memory: memory,
              theme: theme,
              copy: copy,
              localeTag: localeTag,
              metadataScale: resolvedNarrative.metadataScale,
            );
          }
        }
      }

      if (note.isNotEmpty && !narrativeAssigned) {
        if (forceSharedNarrative && groups.isNotEmpty) {
          warnings.add(
            'narrative_share_override_incompatible:${step.memoryId}',
          );
        }
        // Sharing is opportunistic, never lossy. One- or two-photo groups can
        // carry measured prose when their exact metadata/body budget allows it;
        // otherwise the authored photo group remains intact and the story gets
        // a deliberate full-width opener. Three-to-six-photo groups are always
        // photo-led and therefore take this safe path as well.
        final resolvedNarrative = _requiredStoryNarrativePlan(
          note,
          slot: TravelBookNarrativeSlot.storyTextOnly,
          localeTag: localeTag,
          context: narrativeContext,
          memoryId: step.memoryId,
        );
        final plan = resolvedNarrative.plan;
        memoryPages.add(
          _storyPage(
            step: step,
            memory: memory,
            theme: theme,
            copy: copy,
            localeTag: localeTag,
            note: plan.firstChunk,
            photoId: null,
            photoById: photoById,
            photoMetrics: photoMetrics,
            includeStepMeta: true,
            metadataScale: resolvedNarrative.metadataScale,
          ),
        );
        firstPageHasMeta = true;
        narrativeAssigned = true;
        _appendContinuations(
          memoryPages,
          chunks: plan.continuationChunks,
          step: step,
          memory: memory,
          theme: theme,
          copy: copy,
          localeTag: localeTag,
          metadataScale: resolvedNarrative.metadataScale,
        );
      }

      for (var index = groupCursor; index < groups.length; index++) {
        final group = groups[index];
        final ids = group.photoIds;
        if (ids.isEmpty) continue;

        // Metadata is content, not decoration. Every visible caption/footer
        // must prove that the *actual localized strings* fit its physical
        // surface. If they do not, metadata is presented once on a measured
        // story surface and this photo page becomes intentionally photo-only.
        // This avoids the previous failure mode where a safe metadata opener
        // was inserted but the same overflowing caption was still repeated on
        // the following grid page.
        final metadataFitsThisSurface = _metadataFitsPhotoGroup(
          ids,
          localeTag: localeTag,
          context: narrativeContext,
          photoMetrics: photoMetrics,
          preferredVariant: group.layoutVariantOverride,
        );
        if (!firstPageHasMeta && !metadataFitsThisSurface) {
          final metadataScale = _requiredStoryMetadataScale(
            slot: TravelBookNarrativeSlot.storyTextOnly,
            localeTag: localeTag,
            context: narrativeContext,
            memoryId: step.memoryId,
          );
          memoryPages.add(
            _storyPage(
              step: step,
              memory: memory,
              theme: theme,
              copy: copy,
              localeTag: localeTag,
              note: '',
              photoId: null,
              photoById: photoById,
              photoMetrics: photoMetrics,
              includeStepMeta: true,
              metadataScale: metadataScale,
            ),
          );
          warnings.add('metadata_reflowed_to_story:${step.memoryId}');
          firstPageHasMeta = true;
        }

        final showMetadataOnThisSurface =
            !firstPageHasMeta && metadataFitsThisSurface;
        final useSingleStorySurface =
            ids.length == 1 &&
            (group.layoutVariantOverride ==
                    TravelBookLayoutVariant.singlePhotoStory ||
                group.layoutVariantOverride ==
                    TravelBookLayoutVariant.singlePhotoStoryReversed);
        memoryPages.add(
          useSingleStorySurface
              ? _storyPage(
                  step: step,
                  memory: memory,
                  theme: theme,
                  copy: copy,
                  localeTag: localeTag,
                  note: '',
                  photoId: ids.first,
                  reversed:
                      group.layoutVariantOverride ==
                      TravelBookLayoutVariant.singlePhotoStoryReversed,
                  photoById: photoById,
                  photoMetrics: photoMetrics,
                  includeStepMeta: showMetadataOnThisSurface,
                  showMetadata: showMetadataOnThisSurface,
                )
              : _photoPage(
                  step: step,
                  memory: memory,
                  theme: theme,
                  copy: copy,
                  localeTag: localeTag,
                  photoIds: ids,
                  note: '',
                  photoById: photoById,
                  photoMetrics: photoMetrics,
                  relevance: relevance,
                  manualOrder: step.photoGroupingIsManual,
                  preferredVariant: group.layoutVariantOverride,
                  preferredPlanId: group.layoutPlanIdOverride,
                  preferredHeroPhotoId: group.heroPhotoIdOverride,
                  userLocked: group.hasAuthorLayoutIntent,
                  includeStepMeta: showMetadataOnThisSurface,
                  showMetadata: showMetadataOnThisSurface,
                ),
        );
        if (showMetadataOnThisSurface) firstPageHasMeta = true;
      }

      if (memoryPages.isEmpty) {
        // A memory with no surviving media and no note is still a meaningful
        // story record. Rendering a metadata-only opener is preferable to
        // silently dropping it from the book.
        final metadataScale = _requiredStoryMetadataScale(
          slot: TravelBookNarrativeSlot.storyTextOnly,
          localeTag: localeTag,
          context: narrativeContext,
          memoryId: step.memoryId,
        );
        memoryPages.add(
          _storyPage(
            step: step,
            memory: memory,
            theme: theme,
            copy: copy,
            localeTag: localeTag,
            note: '',
            photoId: null,
            photoById: photoById,
            photoMetrics: photoMetrics,
            includeStepMeta: true,
            metadataScale: metadataScale,
          ),
        );
      }

      final startPageIndex = pages.length;
      pages.addAll(memoryPages);
      decisionDrafts.add(
        _AdaptiveDecisionDraft(
          memoryId: memory.id,
          photoCount: availableIds.length,
          narrativeDensity: density,
          manualGroupingPreserved:
              step.photoGroupingIsManual && !grouping.manualGroupingAdjusted,
          manualGroupingAdjusted: grouping.manualGroupingAdjusted,
          startPageIndex: startPageIndex,
          pageCount: memoryPages.length,
        ),
      );
    }

    final rhythm = _rhythmOptimizer.optimize(
      pages: pages,
      photoMetrics: photoMetrics,
      relevance: relevance,
    );
    if (rhythm.adjustedPageCount > 0) {
      warnings.add('rhythm_adjusted_pages:${rhythm.adjustedPageCount}');
    }

    final decisions = <TravelBookAdaptiveMemoryDecision>[
      for (final draft in decisionDrafts)
        _finalizeDecision(
          draft,
          pages: rhythm.pages,
          photoMetrics: photoMetrics,
          relevance: relevance,
        ),
    ];

    return TravelBookAdaptiveMemoryCompositionResult(
      pages: rhythm.pages,
      decisions: List<TravelBookAdaptiveMemoryDecision>.unmodifiable(decisions),
      warnings: List<String>.unmodifiable(warnings),
      rhythmAdjustedPageCount: rhythm.adjustedPageCount,
      rhythmTotalCost: rhythm.totalCost,
      rhythmTrace: rhythm.trace,
    );
  }

  List<String> _availableIncludedPhotoIds(
    TravelBookEditorStepState step, {
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final ids = resolveTravelBookSelectedPhotoIds(step);
    final seen = <String>{};
    return <String>[
      for (final id in ids)
        if (seen.add(id) &&
            photoById.containsKey(id) &&
            photoMetrics.containsKey(id))
          id,
    ];
  }

  _ResolvedPhotoGrouping _resolveGroups({
    required TravelBookEditorStepState step,
    required List<String> availablePhotoIds,
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> relevance,
    required TravelBookNarrativeDensity narrativeDensity,
    required bool hasNarrative,
    required String note,
    required String localeTag,
    required TravelBookNarrativeContext narrativeContext,
  }) {
    if (availablePhotoIds.isEmpty) {
      return const _ResolvedPhotoGrouping(groups: <_ResolvedPhotoGroup>[]);
    }
    final allowed = availablePhotoIds.toSet();
    if (step.photoGroupingIsManual) {
      final seen = <String>{};
      final groups = <_ResolvedPhotoGroup>[];
      final warnings = <String>[];
      var adjusted = false;
      for (final sourceGroup in step.pageGroups) {
        final ids = <String>[
          for (final id in sourceGroup.photoIds)
            if (allowed.contains(id) && seen.add(id)) id,
        ];
        final sourceChanged = !_sameStringList(ids, sourceGroup.photoIds);
        var requestedVariant = sourceChanged
            ? null
            : sourceGroup.layoutVariantOverride;
        var requestedPlanId = sourceChanged
            ? null
            : sourceGroup.layoutPlanIdOverride;
        final sourceHero = sourceGroup.heroPhotoIdOverride?.trim();
        var requestedHero =
            sourceHero != null &&
                sourceHero.isNotEmpty &&
                ids.contains(sourceHero)
            ? sourceHero
            : null;
        if (sourceHero != null &&
            sourceHero.isNotEmpty &&
            requestedHero == null) {
          adjusted = true;
          warnings.add(
            'manual_hero_cleared_media_change:${step.memoryId}:'
            '${sourceGroup.id}:$sourceHero',
          );
        }
        if (sourceChanged && sourceGroup.hasLayoutOverride) {
          adjusted = true;
          warnings.add(
            'manual_layout_override_cleared_media_change:${step.memoryId}:'
            '${sourceGroup.id}',
          );
        }
        if (ids.length > TravelBookPhotoGroupingService.maxPhotosPerPage) {
          adjusted = true;
          requestedVariant = null;
          requestedPlanId = null;
          warnings.add(
            'manual_group_split:${step.memoryId}:${sourceGroup.id}:'
            '${ids.length}',
          );
        }
        for (
          var cursor = 0;
          cursor < ids.length;
          cursor += TravelBookPhotoGroupingService.maxPhotosPerPage
        ) {
          final end =
              (cursor + TravelBookPhotoGroupingService.maxPhotosPerPage) <
                  ids.length
              ? cursor + TravelBookPhotoGroupingService.maxPhotosPerPage
              : ids.length;
          final chunk = List<String>.unmodifiable(ids.sublist(cursor, end));
          var compatibleVariant = cursor == 0 ? requestedVariant : null;
          var compatiblePlanId = cursor == 0 ? requestedPlanId : null;
          if (compatiblePlanId != null &&
              !_planCompatible(
                compatiblePlanId,
                variant: compatibleVariant,
                photoIds: chunk,
                photoMetrics: photoMetrics,
                preferredHeroPhotoId: requestedHero,
              )) {
            adjusted = true;
            warnings.add(
              'manual_layout_plan_incompatible:${step.memoryId}:'
              '${sourceGroup.id}:$compatiblePlanId',
            );
            // Keep the broader variant lock when possible so a solver-version
            // migration does not discard more author intent than necessary.
            compatiblePlanId = null;
          }
          if (compatibleVariant != null &&
              !_variantCompatible(
                compatibleVariant,
                photoIds: chunk,
                photoMetrics: photoMetrics,
                preferredHeroPhotoId: requestedHero,
              )) {
            adjusted = true;
            warnings.add(
              'manual_layout_override_incompatible:${step.memoryId}:'
              '${sourceGroup.id}:${compatibleVariant.name}',
            );
            compatibleVariant = null;
            compatiblePlanId = null;
          }
          groups.add(
            _ResolvedPhotoGroup(
              photoIds: chunk,
              sourceGroupId: sourceGroup.id,
              layoutVariantOverride: compatibleVariant,
              layoutPlanIdOverride: compatiblePlanId,
              heroPhotoIdOverride:
                  requestedHero != null && chunk.contains(requestedHero)
                  ? requestedHero
                  : null,
            ),
          );
        }
      }
      // Defensive preservation: if persisted manual state somehow omits an
      // included photo, append it without disturbing authored groups. This is
      // recoverable corruption, but it is not truthful to report the grouping
      // as perfectly preserved, so surface the adjustment in diagnostics.
      final omitted = <String>[
        for (final id in availablePhotoIds)
          if (seen.add(id)) id,
      ];
      if (omitted.isNotEmpty) {
        adjusted = true;
        warnings.add(
          'manual_group_repaired_omitted_media:${step.memoryId}:'
          '${omitted.length}',
        );
      }
      for (
        var cursor = 0;
        cursor < omitted.length;
        cursor += TravelBookPhotoGroupingService.maxPhotosPerPage
      ) {
        final end =
            (cursor + TravelBookPhotoGroupingService.maxPhotosPerPage) <
                omitted.length
            ? cursor + TravelBookPhotoGroupingService.maxPhotosPerPage
            : omitted.length;
        groups.add(
          _ResolvedPhotoGroup(
            photoIds: List<String>.unmodifiable(omitted.sublist(cursor, end)),
          ),
        );
      }
      return _ResolvedPhotoGrouping(
        groups: List<_ResolvedPhotoGroup>.unmodifiable(groups),
        manualGroupingAdjusted: adjusted,
        warnings: List<String>.unmodifiable(warnings),
      );
    }

    int? maxFirst;
    int? preferredFirst;
    if (hasNarrative) {
      switch (narrativeDensity) {
        case TravelBookNarrativeDensity.none:
          break;
        case TravelBookNarrativeDensity.short:
          maxFirst =
              TravelBookMemoryCompositionPolicy.maxNarrativePhotosPerPage;
          // Short prose can make an excellent two-photo editorial opening. The
          // exact narrative cost still wins over this soft preference when a
          // single-photo composition is materially stronger.
          preferredFirst = availablePhotoIds.length >= 2
              ? 2
              : availablePhotoIds.length;
          break;
        case TravelBookNarrativeDensity.medium:
          maxFirst =
              TravelBookMemoryCompositionPolicy.maxNarrativePhotosPerPage;
          preferredFirst = availablePhotoIds.length >= 2 ? 2 : 1;
          break;
        case TravelBookNarrativeDensity.long:
          // Long prose normally starts with one photo, while a measured two-photo
          // opening remains valid because the remainder can flow into lossless
          // continuation pages.
          maxFirst =
              TravelBookMemoryCompositionPolicy.maxNarrativePhotosPerPage;
          preferredFirst = 1;
          break;
      }
    }

    final planned = _grouping.planAutomaticGroups(
      orderedPhotoIds: availablePhotoIds,
      photoMetrics: photoMetrics,
      relevance: relevance,
      firstGroupMaxPhotos: maxFirst,
      preferredFirstGroupSize: preferredFirst,
      firstGroupCostAdjustment: hasNarrative
          ? (ids) => _firstGroupNarrativeCost(
              ids,
              note: note,
              localeTag: localeTag,
              context: narrativeContext,
              photoMetrics: photoMetrics,
            )
          : null,
    );
    return _ResolvedPhotoGrouping(
      groups: List<_ResolvedPhotoGroup>.unmodifiable([
        for (final ids in planned)
          _ResolvedPhotoGroup(photoIds: List<String>.unmodifiable(ids)),
      ]),
    );
  }

  double _firstGroupNarrativeCost(
    List<String> photoIds, {
    required String note,
    required String localeTag,
    required TravelBookNarrativeContext context,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    if (note.trim().isEmpty || photoIds.isEmpty) return 0.0;
    final slot = _narrativeSlotForPhotoGroup(
      photoIds,
      photoMetrics: photoMetrics,
    );
    if (slot == null) return 8.0;
    final resolvedContext = photoIds.length == 1
        ? context.withPhotoAspectRatio(
            photoMetrics[photoIds.first]?.aspectRatio,
          )
        : context;
    final plan = _shareableNarrativePlan(
      note,
      slot: slot,
      localeTag: localeTag,
      context: resolvedContext,
    );
    if (plan == null) {
      // Strongly prefer a different first boundary when one can actually carry
      // prose. This remains a soft cost, not a hard ban: exceptionally awkward
      // media can still keep the best visual grouping and receive a deliberate
      // text-only opener rather than losing/cropping content.
      return 5.4;
    }

    // Pagination is already measured by TextPainter. Price the number of
    // continuation surfaces instead of using character-count heuristics. A
    // composition that carries the complete note receives a modest reward; a
    // composition that needs continuations remains valid but slightly costlier.
    if (plan.plan.continuationChunks.isEmpty) return -0.42;
    return plan.plan.continuationChunks.length * 0.34;
  }

  bool _planCompatible(
    String planId, {
    required TravelBookLayoutVariant? variant,
    required List<String> photoIds,
    required Map<String, PhotoMetrics> photoMetrics,
    String? preferredHeroPhotoId,
  }) {
    if (photoIds.length < 2 || photoIds.length > 6) return false;
    final ratios = <double>[];
    for (final id in _promoteHero(photoIds, preferredHeroPhotoId)) {
      final metrics = photoMetrics[id];
      if (metrics == null ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        return false;
      }
      ratios.add(metrics.aspectRatio);
    }
    final normalizedPlanId = planId.trim();
    if (normalizedPlanId.isEmpty) return false;
    const solver = TravelBookMemoryLayoutSolver();
    if (!solver.isCurrentExactPlanId(normalizedPlanId)) return false;
    final hasHero = preferredHeroPhotoId?.trim().isNotEmpty == true;
    final runtimePlans = solver.compatiblePlans(aspectRatios: ratios);
    return runtimePlans.any(
      (plan) =>
          (!hasHero || solver.isLeadSlotDominant(plan)) &&
          solver.matchesPlanId(plan, normalizedPlanId) &&
          (variant == null || plan.variant == variant),
    );
  }

  bool _variantCompatible(
    TravelBookLayoutVariant variant, {
    required List<String> photoIds,
    required Map<String, PhotoMetrics> photoMetrics,
    String? preferredHeroPhotoId,
  }) {
    if (photoIds.length == 1) {
      return variant == TravelBookLayoutVariant.singlePhotoCard ||
          variant == TravelBookLayoutVariant.singlePhotoStory ||
          variant == TravelBookLayoutVariant.singlePhotoStoryReversed;
    }
    if (photoIds.length < 2 || photoIds.length > 6) return false;
    final ratios = <double>[];
    for (final id in _promoteHero(photoIds, preferredHeroPhotoId)) {
      final metrics = photoMetrics[id];
      if (metrics == null ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        return false;
      }
      ratios.add(metrics.aspectRatio);
    }
    const solver = TravelBookMemoryLayoutSolver();
    final hasHero = preferredHeroPhotoId?.trim().isNotEmpty == true;
    if (hasHero) {
      return solver
          .editorHeroCompatiblePlans(aspectRatios: ratios, variant: variant)
          .isNotEmpty;
    }
    return solver.isVariantCompatible(aspectRatios: ratios, variant: variant);
  }

  List<String> _promoteHero(
    List<String> photoIds,
    String? preferredHeroPhotoId,
  ) {
    final hero = preferredHeroPhotoId?.trim();
    if (hero == null || hero.isEmpty || !photoIds.contains(hero)) {
      return photoIds;
    }
    return <String>[
      hero,
      for (final id in photoIds)
        if (id != hero) id,
    ];
  }

  bool _sameStringList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }

  GeneratedTravelBookPage _storyPage({
    required TravelBookEditorStepState step,
    required SourceMemory memory,
    required TravelBookThemePack theme,
    required TravelBookEditorialCopySet copy,
    required String localeTag,
    required String note,
    required String? photoId,
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required bool includeStepMeta,
    bool showMetadata = true,
    bool reversed = false,
    double metadataScale = 1.0,
  }) {
    final blocks = _metadataBlocks(
      step: step,
      memory: memory,
      theme: theme,
      copy: copy,
      localeTag: localeTag,
      note: note,
      includeStepMeta: includeStepMeta && showMetadata,
      includeVisibleMetadata: showMetadata,
      includeStoryHeader: true,
    );
    if (!showMetadata) {
      blocks.add(const MemorySurfacePolicyBlock(showMetadata: false));
    }
    if ((metadataScale - 1.0).abs() > 0.000001) {
      blocks.add(MemorySurfacePolicyBlock(metadataScale: metadataScale));
    }
    if (photoId != null) {
      final block = _photoBlock(
        photoId,
        photoById: photoById,
        photoMetrics: photoMetrics,
        slot: 0,
      );
      if (block != null) blocks.insert(1, block);
    }
    return GeneratedTravelBookPage(
      memoryId: memory.id,
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryStoryOpener,
        layoutVariant: reversed
            ? TravelBookLayoutVariant.singlePhotoStoryReversed
            : null,
        blocks: blocks,
      ),
    );
  }

  GeneratedTravelBookPage _continuationPage({
    required TravelBookEditorStepState step,
    required SourceMemory memory,
    required TravelBookThemePack theme,
    required TravelBookEditorialCopySet copy,
    required String localeTag,
    required String note,
    double metadataScale = 1.0,
  }) {
    final blocks = _metadataBlocks(
      step: step,
      memory: memory,
      theme: theme,
      copy: copy,
      localeTag: localeTag,
      note: note,
      includeStepMeta: false,
      includeVisibleMetadata: false,
      includeStoryHeader: true,
    );
    // Continuations carry semantic identity in StoryHeaderBlock but never
    // repeat the visible title/location/date surface. Repeating metadata was
    // both visually noisy and contradicted the composition invariant that a
    // memory owns exactly one visible metadata surface.
    blocks.add(
      MemorySurfacePolicyBlock(
        showMetadata: false,
        metadataScale: metadataScale,
      ),
    );
    return GeneratedTravelBookPage(
      memoryId: memory.id,
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryStoryContinuation,
        blocks: blocks,
      ),
    );
  }

  TravelBookNarrativeSlot? _narrativeSlotForPhotoGroup(
    List<String> photoIds, {
    required Map<String, PhotoMetrics> photoMetrics,
    TravelBookLayoutVariant? preferredVariant,
  }) {
    if (!TravelBookMemoryCompositionPolicy.canShareNarrativeWithPhotoCount(
      photoIds.length,
    )) {
      return null;
    }
    return switch (photoIds.length) {
      1 =>
        preferredVariant == TravelBookLayoutVariant.singlePhotoCard
            ? TravelBookNarrativeSlot.heroCaptionCompactMetadata
            : TravelBookNarrativeSlot.storyWithPhoto,
      2 => TravelBookNarrativeSlot.duoCaption,
      3 => TravelBookNarrativeSlot.trioCaption,
      4 => TravelBookNarrativeSlot.quadCaption,
      _ => null,
    };
  }

  bool _metadataFitsPhotoGroup(
    List<String> photoIds, {
    required String localeTag,
    required TravelBookNarrativeContext context,
    required Map<String, PhotoMetrics> photoMetrics,
    TravelBookLayoutVariant? preferredVariant,
  }) {
    if (photoIds.isEmpty) return false;
    final slot = switch (photoIds.length) {
      1 =>
        (preferredVariant == TravelBookLayoutVariant.singlePhotoStory ||
                preferredVariant ==
                    TravelBookLayoutVariant.singlePhotoStoryReversed)
            ? TravelBookNarrativeSlot.storyWithPhoto
            : TravelBookNarrativeSlot.heroCaptionCompactMetadata,
      2 => TravelBookNarrativeSlot.duoCaption,
      3 => TravelBookNarrativeSlot.trioCaption,
      4 => TravelBookNarrativeSlot.quadCaption,
      _ => TravelBookNarrativeSlot.denseGridMetadata,
    };
    final resolvedContext = photoIds.length == 1
        ? context.withPhotoAspectRatio(
            photoMetrics[photoIds.first]?.aspectRatio,
          )
        : context;
    return _narrative.metadataFits(
      slot: slot,
      localeTag: localeTag,
      context: resolvedContext,
    );
  }

  _ResolvedNarrativePlan? _shareableNarrativePlan(
    String note, {
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    required TravelBookNarrativeContext context,
  }) {
    final metadataScale = _metadataScaleForSlot(
      slot: slot,
      localeTag: localeTag,
      context: context,
      requireBodyCapacity: true,
    );
    if (metadataScale == null ||
        !_narrative.hasBodyCapacity(
          slot: slot,
          localeTag: localeTag,
          context: context,
          metadataScale: metadataScale,
        )) {
      return null;
    }
    final plan = _narrative.paginate(
      note,
      firstSlot: slot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    );
    if (plan.firstChunk.trim().isEmpty) return null;
    final continuationCapacity = _narrative.measuredLineCapacity(
      slot: TravelBookNarrativeSlot.continuation,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    );
    final minimumMeaningfulTailLines = (continuationCapacity * 0.20)
        .ceil()
        .clamp(3, continuationCapacity);
    if (plan.continuationChunks.length == 1 &&
        _narrative.measuredLineCount(
              plan.continuationChunks.single,
              slot: TravelBookNarrativeSlot.continuation,
              localeTag: localeTag,
              context: context,
              metadataScale: metadataScale,
            ) <
            minimumMeaningfulTailLines) {
      // A one- or two-line tail on an otherwise empty continuation is an
      // editorial widow. Let the caller use the deliberate text-page + photo
      // fallback instead of emitting a nearly blank page.
      return null;
    }
    return _ResolvedNarrativePlan(plan: plan, metadataScale: metadataScale);
  }

  _ResolvedNarrativePlan _requiredStoryNarrativePlan(
    String note, {
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    required TravelBookNarrativeContext context,
    required String memoryId,
  }) {
    final metadataScale = _metadataScaleForSlot(
      slot: slot,
      localeTag: localeTag,
      context: context,
      requireBodyCapacity: true,
    );
    if (metadataScale == null) {
      throw StateError(
        'Adaptive narrative cannot fit semantic metadata plus readable body text: $memoryId',
      );
    }
    final plan = _narrative.paginate(
      note,
      firstSlot: slot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    );
    if (note.trim().isNotEmpty && plan.firstChunk.trim().isEmpty) {
      throw StateError(
        'Adaptive narrative has no printable first chunk: $memoryId',
      );
    }
    return _ResolvedNarrativePlan(plan: plan, metadataScale: metadataScale);
  }

  double _requiredStoryMetadataScale({
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    required TravelBookNarrativeContext context,
    required String memoryId,
  }) {
    final scale = _metadataScaleForSlot(
      slot: slot,
      localeTag: localeTag,
      context: context,
    );
    if (scale == null) {
      throw StateError(
        'Adaptive semantic metadata cannot fit a story surface without truncation: $memoryId',
      );
    }
    return scale;
  }

  double? _metadataScaleForSlot({
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    required TravelBookNarrativeContext context,
    bool requireBodyCapacity = false,
  }) {
    if (slot == TravelBookNarrativeSlot.storyTextOnly ||
        slot == TravelBookNarrativeSlot.storyWithPhoto ||
        slot == TravelBookNarrativeSlot.continuation) {
      return _narrative.resolveStoryMetadataScale(
        slot: slot,
        localeTag: localeTag,
        context: context,
        requireBodyCapacity: requireBodyCapacity,
      );
    }
    final metadataFits = _narrative.metadataFits(
      slot: slot,
      localeTag: localeTag,
      context: context,
    );
    if (!metadataFits) return null;
    if (requireBodyCapacity &&
        !_narrative.hasBodyCapacity(
          slot: slot,
          localeTag: localeTag,
          context: context,
        )) {
      return null;
    }
    return 1.0;
  }

  void _appendContinuations(
    List<GeneratedTravelBookPage> output, {
    required List<String> chunks,
    required TravelBookEditorStepState step,
    required SourceMemory memory,
    required TravelBookThemePack theme,
    required TravelBookEditorialCopySet copy,
    required String localeTag,
    required double metadataScale,
  }) {
    for (final chunk in chunks) {
      if (chunk.trim().isEmpty) continue;
      output.add(
        _continuationPage(
          step: step,
          memory: memory,
          theme: theme,
          copy: copy,
          localeTag: localeTag,
          note: chunk,
          metadataScale: metadataScale,
        ),
      );
    }
  }

  GeneratedTravelBookPage _photoPage({
    required TravelBookEditorStepState step,
    required SourceMemory memory,
    required TravelBookThemePack theme,
    required TravelBookEditorialCopySet copy,
    required String localeTag,
    required List<String> photoIds,
    required String note,
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> relevance,
    required bool manualOrder,
    TravelBookLayoutVariant? preferredVariant,
    String? preferredPlanId,
    String? preferredHeroPhotoId,
    bool userLocked = false,
    required bool includeStepMeta,
    bool showMetadata = true,
  }) {
    var ordered = List<String>.from(photoIds);
    final templateId = switch (ordered.length) {
      1 => TravelBookTemplateId.memoryHeroCaption,
      2 => TravelBookTemplateId.memoryDuo,
      3 => TravelBookTemplateId.memoryTrio,
      _ => TravelBookTemplateId.memoryQuad,
    };

    TravelBookLayoutVariant? variant;
    TravelBookPhotoLayoutPlan? resolvedPhotoLayout;
    if (ordered.length == 1) {
      variant = preferredVariant == TravelBookLayoutVariant.singlePhotoCard
          ? TravelBookLayoutVariant.heroCaptionCompact
          : note.trim().isNotEmpty
          ? TravelBookLayoutVariant.heroCaptionStory
          : TravelBookLayoutVariant.heroCaptionCompact;
      resolvedPhotoLayout = const TravelBookMemoryLayoutSolver().solve(
        aspectRatios: <double>[photoMetrics[ordered.first]!.aspectRatio],
      );
    } else {
      // One decision service now owns both automatic photo order and the exact
      // no-crop geometry. Preview/PDF renderers consume the same variant with
      // the same aspect ratios, eliminating paginator/renderer disagreement.
      final decision = _layoutDecision.resolve(
        photoIds: ordered,
        photoMetrics: photoMetrics,
        relevance: relevance,
        preserveOrder: manualOrder,
        preferredVariant: preferredVariant,
        requirePreferredVariant:
            preferredVariant != null && preferredPlanId == null,
        preferredPlanId: preferredPlanId,
        requirePreferredPlanId: preferredPlanId != null,
        preferredLeadPhotoId: preferredHeroPhotoId,
      );
      ordered = decision.orderedPhotoIds;
      variant = decision.plan.variant;
      resolvedPhotoLayout = decision.plan;
    }
    final blocks = _metadataBlocks(
      step: step,
      memory: memory,
      theme: theme,
      copy: copy,
      localeTag: localeTag,
      note: note,
      includeStepMeta: includeStepMeta && showMetadata,
      includeVisibleMetadata: showMetadata,
      // Every memory surface keeps its semantic story header even when the
      // visible caption is intentionally suppressed. This preserves identity
      // for diagnostics/accessibility without forcing duplicate or overflowing
      // metadata back into the printed composition.
      includeStoryHeader: true,
    );
    if (!showMetadata) {
      blocks.add(const MemorySurfacePolicyBlock(showMetadata: false));
    }
    final photos = <PhotoBlock>[];
    for (var index = 0; index < ordered.length; index++) {
      final block = _photoBlock(
        ordered[index],
        photoById: photoById,
        photoMetrics: photoMetrics,
        slot: index,
        userSelected: userLocked,
      );
      if (block != null) photos.add(block);
    }
    if (photos.length >= 4) {
      blocks.insert(
        1,
        PhotoGridBlock(photos: List<PhotoBlock>.unmodifiable(photos)),
      );
    } else {
      blocks.insertAll(1, photos);
    }
    if (photos.length == ordered.length) {
      blocks.add(
        _photoLayoutBlock(resolvedPhotoLayout, userLocked: userLocked),
      );
    }
    return GeneratedTravelBookPage(
      memoryId: memory.id,
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: templateId,
        layoutVariant: variant,
        blocks: blocks,
      ),
    );
  }

  List<TravelBookBlockSpec> _metadataBlocks({
    required TravelBookEditorStepState step,
    required SourceMemory memory,
    required TravelBookThemePack theme,
    required TravelBookEditorialCopySet copy,
    required String localeTag,
    required String note,
    required bool includeStepMeta,
    bool includeVisibleMetadata = true,
    required bool includeStoryHeader,
  }) {
    final labels = _semantics.resolve(
      step: step,
      memory: memory,
      copy: copy,
      localeTag: localeTag,
    );
    final title = labels.title;
    final location = labels.locationLabel ?? '';
    final blocks = <TravelBookBlockSpec>[
      BackgroundBlock(colorHex: theme.colors.background),
      if (includeVisibleMetadata)
        _textBlock(
          field: 'title',
          value: title,
          userAuthored: step.titleIsManual,
          generatedValue: _sourceTitle(memory, copy),
        ),
      if (includeVisibleMetadata && location.isNotEmpty)
        _textBlock(
          field: 'locationLabel',
          value: location,
          userAuthored: step.locationLabelIsManual,
        ),
      if (includeVisibleMetadata && labels.dateLabel?.isNotEmpty == true)
        _textBlock(
          field: 'date',
          value: labels.dateLabel!,
          userAuthored: step.dateLabelIsManual,
        ),
      if (note.trim().isNotEmpty)
        _textBlock(
          field: 'note',
          value: note.trim(),
          userAuthored: step.noteIsManual,
          generatedValue: memory.note?.trim(),
        ),
      if (includeStoryHeader)
        StoryHeaderBlock(
          countryId: labels.countryId,
          countryName: labels.countryName,
          title: title,
          locationLabel: location.isEmpty ? null : location,
        ),
      if (includeStepMeta) _stepMeta(step, copy, dateLabel: labels.dateLabel),
    ];
    return blocks;
  }

  StepMetaBlock _stepMeta(
    TravelBookEditorStepState step,
    TravelBookEditorialCopySet copy, {
    required String? dateLabel,
  }) {
    final meta = step.stepMeta;
    final weatherLabel = meta?.weatherLabel?.trim();
    return StepMetaBlock(
      dateLabel: dateLabel,
      tripDayLabel: step.tripDayNumber == null
          ? null
          : copy.tripDayLabel(step.tripDayNumber!),
      weatherLabel: weatherLabel == null || weatherLabel.isEmpty
          ? null
          : weatherLabel,
      weatherCode: meta?.weatherCode,
      weatherIconKey: meta?.weatherIconKey,
      temperatureLabel: meta?.temperatureC == null
          ? null
          : '${meta!.temperatureC!.round()}°C',
      rating: step.rating,
    );
  }

  PhotoBlock? _photoBlock(
    String photoId, {
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required int slot,
    bool userSelected = false,
  }) {
    final source = photoById[photoId];
    final metrics = photoMetrics[photoId];
    if (source == null || metrics == null || source.localPath.trim().isEmpty) {
      return null;
    }
    return PhotoBlock(
      slot: slot,
      photoId: photoId,
      localPath: source.localPath,
      thumbnailPath: source.thumbnailPath,
      width: metrics.width,
      height: metrics.height,
      aspectRatio: metrics.aspectRatio,
      source: userSelected ? 'user' : 'generated',
      dominantColorHex: metrics.dominantColorHex,
    );
  }

  TextBlock _textBlock({
    required String field,
    required String value,
    required bool userAuthored,
    String? generatedValue,
  }) {
    return TextBlock(
      field: field,
      generatedValue: userAuthored ? (generatedValue ?? value) : value,
      userOverride: userAuthored ? value : null,
      source: userAuthored ? 'user' : 'generated',
    );
  }

  String _sourceTitle(SourceMemory memory, TravelBookEditorialCopySet copy) {
    for (final candidate in <String?>[
      memory.title,
      memory.poiName,
      memory.placeName,
    ]) {
      final value = candidate?.trim();
      if (value != null &&
          value.isNotEmpty &&
          value.toLowerCase() != 'memory') {
        return value;
      }
    }
    return copy.summaryMemorySingular;
  }

  TravelBookAdaptiveMemoryDecision _finalizeDecision(
    _AdaptiveDecisionDraft draft, {
    required List<GeneratedTravelBookPage> pages,
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> relevance,
  }) {
    final requestedEnd = draft.startPageIndex + draft.pageCount;
    final end = requestedEnd < pages.length ? requestedEnd : pages.length;
    final memoryPages = pages.sublist(draft.startPageIndex, end);
    final pageSignatures = <String>[];
    final resolvedGroups = <List<String>>[];
    final layoutDebugLabels = <String>[];

    for (final page in memoryPages) {
      pageSignatures.add(_signature(page.spec));
      final pagePhotos = _photosIn(page.spec);
      if (pagePhotos.isEmpty) {
        layoutDebugLabels.add('text_only');
        continue;
      }
      final ids = <String>[for (final photo in pagePhotos) photo.photoId];
      resolvedGroups.add(List<String>.unmodifiable(ids));
      final persistedLayout = _photoLayoutIn(page.spec);
      if (persistedLayout != null) {
        layoutDebugLabels.add(persistedLayout.debugLabel);
      } else if (ids.length == 1) {
        layoutDebugLabels.add('single_story_or_legacy');
      } else {
        final plan = _layoutDecision
            .resolve(
              photoIds: ids,
              photoMetrics: photoMetrics,
              relevance: relevance,
              preserveOrder: true,
            )
            .plan;
        layoutDebugLabels.add(plan.debugLabel);
      }
    }

    return TravelBookAdaptiveMemoryDecision(
      memoryId: draft.memoryId,
      photoCount: draft.photoCount,
      pageCount: memoryPages.length,
      narrativeDensity: draft.narrativeDensity,
      manualGroupingPreserved: draft.manualGroupingPreserved,
      manualGroupingAdjusted: draft.manualGroupingAdjusted,
      pageSignatures: List<String>.unmodifiable(pageSignatures),
      resolvedPhotoGroups: List<List<String>>.unmodifiable(resolvedGroups),
      layoutDebugLabels: List<String>.unmodifiable(layoutDebugLabels),
    );
  }

  List<PhotoBlock> _photosIn(TravelBookPageSpec spec) {
    final output = <PhotoBlock>[];
    for (final block in spec.blocks) {
      if (block is PhotoBlock) {
        output.add(block);
      } else if (block is PhotoGridBlock) {
        output.addAll(block.photos);
      }
    }
    output.sort((a, b) => a.slot.compareTo(b.slot));
    return output;
  }

  PhotoLayoutBlock? _photoLayoutIn(TravelBookPageSpec spec) {
    for (final block in spec.blocks) {
      if (block is PhotoLayoutBlock) return block;
    }
    return null;
  }

  PhotoLayoutBlock _photoLayoutBlock(
    TravelBookPhotoLayoutPlan plan, {
    bool userLocked = false,
  }) {
    return PhotoLayoutBlock(
      solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
      planId: const TravelBookMemoryLayoutSolver().planIdFor(plan),
      stageAspectRatio: plan.stageAspectRatio,
      debugLabel: plan.debugLabel,
      totalCost: plan.totalCost,
      userLocked: userLocked,
      rects: <PhotoLayoutRectSpec>[
        for (var index = 0; index < plan.rects.length; index++)
          PhotoLayoutRectSpec(
            slot: index,
            left: plan.rects[index].left,
            top: plan.rects[index].top,
            width: plan.rects[index].width,
            height: plan.rects[index].height,
          ),
      ],
    );
  }

  Map<String, PhotoRelevanceMetrics> _scoreRelevance({
    required TravelBookEditorState editorState,
    required Map<String, SourceMemory> memoryById,
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    final candidates = <TravelBookPhotoRelevanceCandidate>[];
    final seen = <String>{};
    for (final step in editorState.steps.where((value) => value.included)) {
      final memory = memoryById[step.memoryId];
      if (memory == null) continue;
      for (final photoId in resolveTravelBookSelectedPhotoIds(step)) {
        if (!seen.add(photoId)) continue;
        final photo = photoById[photoId];
        final metrics = photoMetrics[photoId];
        if (photo == null || metrics == null) continue;
        candidates.add(
          TravelBookPhotoRelevanceCandidate(
            photo: photo,
            memory: memory,
            metrics: metrics,
            chapterKey: _chapterKey(memory),
          ),
        );
      }
    }
    if (candidates.isEmpty) return const <String, PhotoRelevanceMetrics>{};
    return _photoRelevance.scorePhotos(
      candidates: candidates,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );
  }

  TravelBookNarrativeContext _narrativeContext(
    TravelBookEditorStepState step,
    SourceMemory memory,
    TravelBookEditorialCopySet copy, {
    required String localeTag,
  }) {
    final labels = _semantics.resolve(
      step: step,
      memory: memory,
      copy: copy,
      localeTag: localeTag,
    );
    final country = labels.countryName?.trim();
    return TravelBookNarrativeContext(
      title: labels.title,
      locationLabel: labels.locationLabel,
      dateLabel: labels.dateLabel,
      countryLabel: country == null || country.isEmpty ? null : country,
      hasCountryLabel:
          labels.countryId?.trim().isNotEmpty == true ||
          (country != null && country.isNotEmpty),
      hasSupplementalMetadata:
          step.rating != null ||
          step.tripDayNumber != null ||
          step.stepMeta?.temperatureC != null,
      tripDayLabel: step.tripDayNumber == null
          ? null
          : copy.tripDayLabel(step.tripDayNumber!),
      temperatureLabel: step.stepMeta?.temperatureC == null
          ? null
          : '${step.stepMeta!.temperatureC!.round()}°C',
      weatherIconKey: step.stepMeta?.weatherIconKey,
      rating: step.rating,
    );
  }

  int _shortSide(PhotoMetrics metrics) =>
      metrics.width < metrics.height ? metrics.width : metrics.height;

  String _chapterKey(SourceMemory memory) {
    final country = memory.countryId?.trim();
    if (country != null && country.isNotEmpty) return 'country:$country';
    final place = memory.placeId?.trim();
    if (place != null && place.isNotEmpty) return 'place:$place';
    final name = memory.placeName?.trim().toLowerCase();
    if (name != null && name.isNotEmpty) return 'placeName:$name';
    return 'memory:${memory.id}';
  }

  String _signature(TravelBookPageSpec spec) =>
      '${spec.templateId.name}:${spec.layoutVariant?.name ?? 'default'}';
}

class _ResolvedNarrativePlan {
  final TravelBookNarrativePlan plan;
  final double metadataScale;

  const _ResolvedNarrativePlan({
    required this.plan,
    required this.metadataScale,
  });
}

class _AdaptiveDecisionDraft {
  final String memoryId;
  final int photoCount;
  final TravelBookNarrativeDensity narrativeDensity;
  final bool manualGroupingPreserved;
  final bool manualGroupingAdjusted;
  final int startPageIndex;
  final int pageCount;

  const _AdaptiveDecisionDraft({
    required this.memoryId,
    required this.photoCount,
    required this.narrativeDensity,
    required this.manualGroupingPreserved,
    required this.manualGroupingAdjusted,
    required this.startPageIndex,
    required this.pageCount,
  });
}

class _ResolvedPhotoGroup {
  final List<String> photoIds;
  final String? sourceGroupId;
  final TravelBookLayoutVariant? layoutVariantOverride;
  final String? layoutPlanIdOverride;
  final String? heroPhotoIdOverride;

  const _ResolvedPhotoGroup({
    required this.photoIds,
    this.sourceGroupId,
    this.layoutVariantOverride,
    this.layoutPlanIdOverride,
    this.heroPhotoIdOverride,
  });

  bool get hasLayoutOverride =>
      layoutPlanIdOverride != null || layoutVariantOverride != null;

  bool get hasAuthorLayoutIntent =>
      hasLayoutOverride || heroPhotoIdOverride != null;
}

class _ResolvedPhotoGrouping {
  final List<_ResolvedPhotoGroup> groups;
  final bool manualGroupingAdjusted;
  final List<String> warnings;

  const _ResolvedPhotoGrouping({
    required this.groups,
    this.manualGroupingAdjusted = false,
    this.warnings = const <String>[],
  });
}
