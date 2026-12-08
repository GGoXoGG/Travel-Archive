import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../core/database/daos/trip_dao.dart';
import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_template_schema.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import 'planner/travel_book_chapter_story_service.dart';
import 'planner/travel_book_page_planner_service.dart';
import 'planner/travel_book_planner_models.dart';
import 'planner/travel_book_sequence_composer_service.dart';
import 'planner/travel_book_text_treatment_service.dart';
import 'planner/travel_book_variant_orchestration_service.dart';
import 'travel_book_editorial_filter_service.dart';
import 'travel_book_layout_quality_service.dart';
import 'travel_book_photo_quality_service.dart';
import 'travel_book_photo_relevance_service.dart';
import 'travel_book_source_service.dart';

class TravelBookGenerationWarning {
  final String code;
  final String message;

  const TravelBookGenerationWarning({
    required this.code,
    required this.message,
  });
}

class GeneratedTravelBookPage {
  final TravelBookPageSpec spec;
  final String? memoryId;
  final bool isManual;

  const GeneratedTravelBookPage({
    required this.spec,
    this.memoryId,
    this.isManual = false,
  });
}

class TravelBookGenerationResult {
  final List<GeneratedTravelBookPage> pages;
  final List<TravelBookGenerationWarning> warnings;
  final TravelBookPlanningTrace? planningTrace;

  const TravelBookGenerationResult({
    required this.pages,
    this.warnings = const <TravelBookGenerationWarning>[],
    this.planningTrace,
  });
}

class TravelBookGenerator {
  static const _maxPages = 100;
  static const _warnAtPages = 80;
  static const _maxAutoPagesPerMemory = 4;
  static const _maxPhotosPerMemory = _maxAutoPagesPerMemory * 4;

  const TravelBookGenerator();

  TravelBookGenerationResult generate({
    required TripSummary trip,
    required BookSourceScope sourceScope,
    required TravelBookGenerationPrefs prefs,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    TravelBookGenerationEngineMode engineMode =
        TravelBookGenerationEngineMode.v2Baseline,
  }) {
    final warnings = <TravelBookGenerationWarning>[];
    final theme = getThemePack(prefs.themeId);
    final strings = _GeneratorStrings.forLocale(prefs.localeTag);
    final qualityService = const TravelBookPhotoQualityService();
    final relevanceService = const TravelBookPhotoRelevanceService();
    final editorialService = const TravelBookEditorialFilterService();
    final layoutQualityService = const TravelBookLayoutQualityService();
    final chapterStoryService = const TravelBookChapterStoryService();
    final textTreatmentService = const TravelBookTextTreatmentService();
    final pagePlannerService = const TravelBookPagePlannerService();
    final sequenceComposerService = const TravelBookSequenceComposerService();
    final variantOrchestrationService =
        const TravelBookVariantOrchestrationService();
    final orderedMemories = List<SourceMemory>.from(memories)
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        if (byDate != 0) return byDate;
        return a.id.compareTo(b.id);
      });
    final memoryById = {
      for (final memory in orderedMemories) memory.id: memory,
    };
    final baseEditorialByMemory = {
      for (final memory in orderedMemories)
        memory.id: editorialService.assessMemory(
          memory,
          localeTag: prefs.localeTag,
        ),
    };
    final editorialByMemory = _resolveEditorialAssessments(
      memories: orderedMemories,
      baseAssessments: baseEditorialByMemory,
      localeTag: prefs.localeTag,
    );

    final rawResolvedPhotosByMemory =
        <String, List<({SourcePhoto source, PhotoMetrics metrics})>>{};
    final qualityCandidates = <TravelBookPhotoQualityCandidate>[];
    for (final entry in photosByMemory.entries) {
      final resolved = <({SourcePhoto source, PhotoMetrics metrics})>[];
      for (final photo in entry.value) {
        final metrics =
            photoMetrics[photo.id] ??
            PhotoMetrics(
              photoId: photo.id,
              width: 1200,
              height: 1200,
              orientation: PhotoOrientation.square,
            );
        resolved.add((source: photo, metrics: metrics));
        qualityCandidates.add(
          TravelBookPhotoQualityCandidate(
            photo: photo,
            metrics: metrics,
            placeKey:
                memoryById[photo.memoryId]?.placeId ??
                memoryById[photo.memoryId]?.placeName,
          ),
        );
      }
      resolved.sort((a, b) {
        final byCreatedAt = a.source.createdAt.compareTo(b.source.createdAt);
        if (byCreatedAt != 0) return byCreatedAt;
        return a.source.id.compareTo(b.source.id);
      });
      rawResolvedPhotosByMemory[entry.key] = resolved;
    }

    final qualityByPhotoId = qualityService.scorePhotos(
      candidates: qualityCandidates,
    );

    final provisionalResolvedPhotosByMemory = <String, List<_ResolvedPhoto>>{};
    for (final entry in rawResolvedPhotosByMemory.entries) {
      final resolved = <_ResolvedPhoto>[];
      for (final item in entry.value) {
        final qualityMetrics =
            qualityByPhotoId[item.source.id] ??
            _fallbackQualityMetrics(qualityService, item.metrics);
        final resolvedPhoto = _ResolvedPhoto(
          source: item.source,
          metrics: item.metrics,
          qualityMetrics: qualityMetrics,
          relevanceMetrics: _fallbackRelevanceMetrics(),
        );
        resolved.add(resolvedPhoto);
      }
      provisionalResolvedPhotosByMemory[entry.key] = resolved;
    }

    // === ENHANCED IMPORTANCE SCORING ===
    final memoryScores = <String, int>{};
    final isFirstDay = orderedMemories.isNotEmpty
        ? orderedMemories.first.date
        : null;
    final isLastDay = orderedMemories.isNotEmpty
        ? orderedMemories.last.date
        : null;

    for (final memory in orderedMemories) {
      final photos = provisionalResolvedPhotosByMemory[memory.id] ?? const [];
      var score = 0;
      score += math.min(photos.length * 3, 12); // cap photo bonus
      final editorial = editorialByMemory[memory.id]!;
      score += editorial.noteStrength >= 65 ? 4 : 0;
      score += editorial.noteStrength >= 82 ? 3 : 0;
      score += memory.poiName != null ? 3 : 0;
      score += memory.placeName != null ? 1 : 0;

      // First/last day boost
      if (isFirstDay != null && _isSameDay(memory.date, isFirstDay)) score += 3;
      if (isLastDay != null && _isSameDay(memory.date, isLastDay)) score += 3;

      // Burst penalty: many photos in rapid succession
      if (photos.length >= 5) {
        final firstTs = photos.first.source.createdAt.millisecondsSinceEpoch;
        final lastTs = photos.last.source.createdAt.millisecondsSinceEpoch;
        if ((lastTs - firstTs) < 10 * 60 * 1000) score -= 2; // <10min = burst
      }

      memoryScores[memory.id] = score;
    }

    // === CHAPTER SEGMENTATION ===
    final provisionalChapters = _segmentIntoChapters(
      orderedMemories,
      provisionalResolvedPhotosByMemory,
      memoryScores,
      editorialByMemory: editorialByMemory,
    );
    final relevanceCandidates = <TravelBookPhotoRelevanceCandidate>[];
    for (
      var chapterIndex = 0;
      chapterIndex < provisionalChapters.length;
      chapterIndex++
    ) {
      final chapter = provisionalChapters[chapterIndex];
      final chapterKey =
          '${chapter.chapterName}:${chapter.startDate.millisecondsSinceEpoch}:$chapterIndex';
      for (final memory in chapter.memories) {
        final memoryPhotos =
            provisionalResolvedPhotosByMemory[memory.id] ??
            const <_ResolvedPhoto>[];
        for (final photo in memoryPhotos) {
          relevanceCandidates.add(
            TravelBookPhotoRelevanceCandidate(
              photo: photo.source,
              memory: memory,
              metrics: photo.metrics,
              chapterKey: chapterKey,
            ),
          );
        }
      }
    }
    final relevanceByPhotoId = relevanceService.scorePhotos(
      candidates: relevanceCandidates,
    );

    final resolvedPhotosByMemory = <String, List<_ResolvedPhoto>>{};
    final resolvedPhotosById = <String, _ResolvedPhoto>{};
    for (final entry in rawResolvedPhotosByMemory.entries) {
      final resolved = <_ResolvedPhoto>[];
      for (final item in entry.value) {
        final qualityMetrics =
            qualityByPhotoId[item.source.id] ??
            _fallbackQualityMetrics(qualityService, item.metrics);
        final resolvedPhoto = _ResolvedPhoto(
          source: item.source,
          metrics: item.metrics,
          qualityMetrics: qualityMetrics,
          relevanceMetrics:
              relevanceByPhotoId[item.source.id] ?? _fallbackRelevanceMetrics(),
        );
        resolved.add(resolvedPhoto);
        resolvedPhotosById[item.source.id] = resolvedPhoto;
      }
      resolvedPhotosByMemory[entry.key] = resolved;
    }

    final chapters = _segmentIntoChapters(
      orderedMemories,
      resolvedPhotosByMemory,
      memoryScores,
      editorialByMemory: editorialByMemory,
    );
    final densityProfile = _pickTripDensityProfile(
      memories: orderedMemories,
      totalPhotos: resolvedPhotosById.length,
    );
    TravelBookBookPlan? v3BookPlan;
    TravelBookPlanningTrace? planningTrace;
    var plannerChecks = const <TravelBookPlannerCheck>[];
    late final List<GeneratedTravelBookPage> contentPages;

    if (engineMode == TravelBookGenerationEngineMode.v3Planner) {
      final chapterInputs = _buildChapterPlannerInputs(
        chapters: chapters,
        densityProfile: densityProfile,
        editorialByMemory: editorialByMemory,
      );
      final chapterStories = [
        for (final input in chapterInputs)
          chapterStoryService.analyzeChapter(input),
      ];
      v3BookPlan = pagePlannerService.planBook(
        chapterInputs: chapterInputs,
        chapterStories: chapterStories,
        editorialByMemory: editorialByMemory,
        textTreatmentService: textTreatmentService,
        mapPagesEnabled: prefs.mapPagesEnabled,
      );
      v3BookPlan = sequenceComposerService.compose(plan: v3BookPlan);
      final decisionBundle = _buildV3PageDecisions(
        chapters: chapters,
        bookPlan: v3BookPlan,
        editorialByMemory: editorialByMemory,
        variantOrchestrationService: variantOrchestrationService,
        layoutQualityService: layoutQualityService,
      );
      plannerChecks = decisionBundle.plannerChecks;
      final tracedBookPlan = v3BookPlan.copyWith(
        pageOutline: _applyDecisionsToPageOutline(
          outline: v3BookPlan.pageOutline,
          pageDecisions: decisionBundle.pageDecisions,
        ),
      );
      planningTrace = pagePlannerService.buildTrace(
        engineMode: engineMode,
        plan: tracedBookPlan,
        plannerChecks: plannerChecks,
      );
      contentPages = _buildContentPagesFromV3Plan(
        chapters: chapters,
        bookPlan: v3BookPlan,
        theme: theme,
        strings: strings,
        warnings: warnings,
        localeTag: prefs.localeTag,
        editorialByMemory: editorialByMemory,
        densityProfile: densityProfile,
        layoutQualityService: layoutQualityService,
        editorialService: editorialService,
        textTreatmentService: textTreatmentService,
        pageDecisions: decisionBundle.pageDecisions,
      );
    } else {
      // Dynamic hero count: sqrt(N) is more natural than fixed 30%
      final heroCount = math.sqrt(orderedMemories.length).round().clamp(1, 5);
      final sortedByScore = orderedMemories.toList()
        ..sort(
          (a, b) =>
              (memoryScores[b.id] ?? 0).compareTo(memoryScores[a.id] ?? 0),
        );
      final heroMemoryIds = sortedByScore
          .take(heroCount)
          .map((m) => m.id)
          .toSet();

      // === BUILD CONTENT PAGES BY CHAPTER ===
      final legacyContentPages = <GeneratedTravelBookPage>[];

      for (var ci = 0; ci < chapters.length; ci++) {
        final chapter = chapters[ci];
        final chapterPresentation = _pickChapterPresentation(
          chapter: chapter,
          chapterIndex: ci,
          totalChapters: chapters.length,
          densityProfile: densityProfile,
          editorialByMemory: editorialByMemory,
          localeTag: prefs.localeTag,
          editorialService: editorialService,
        );
        if (kDebugMode) {
          debugPrint(
            '[TravelBook] chapter=${chapter.chapterName} '
            'heroMemory=${chapter.heroMemory.id} '
            'heroPhoto=${chapter.heroPhoto?.source.id ?? 'none'} '
            'photoScore=${chapter.heroPhoto == null ? 'n/a' : _heroCombinedScore(chapter.heroPhoto!).toStringAsFixed(1)} '
            'opener=${chapterPresentation.debugLabel}',
          );
        }

        if (chapterPresentation.separateOpener) {
          legacyContentPages.add(
            _buildChapterOpenerPage(
              chapter: chapter,
              chapterIndex: ci,
              theme: theme,
              localeTag: prefs.localeTag,
              editorialService: editorialService,
              layoutVariant: chapterPresentation.openerVariant,
            ),
          );
        }

        for (
          var memoryIndex = 0;
          memoryIndex < chapter.memories.length;
          memoryIndex++
        ) {
          final memory = chapter.memories[memoryIndex];
          final memoryPhotos = resolvedPhotosByMemory[memory.id] ?? const [];
          final isHero = heroMemoryIds.contains(memory.id);
          legacyContentPages.addAll(
            _buildMemoryPages(
              memory: memory,
              photos: memoryPhotos,
              theme: theme,
              strings: strings,
              warnings: warnings,
              localeTag: prefs.localeTag,
              forceHero: isHero,
              editorial: editorialByMemory[memory.id]!,
              densityProfile: densityProfile,
              layoutQualityService: layoutQualityService,
              chapterHeader: memoryIndex == 0
                  ? chapterPresentation.inlineHeader
                  : null,
            ),
          );
        }
      }
      contentPages = legacyContentPages;
    }

    // === PAGE RHYTHM BALANCING ===
    if (engineMode == TravelBookGenerationEngineMode.v2Baseline) {
      _rebalancePageRhythm(contentPages);
    }

    final pages = <GeneratedTravelBookPage>[
      _buildCoverPage(
        trip: trip,
        prefs: prefs,
        theme: theme,
        strings: strings,
        localeTag: prefs.localeTag,
        orderedMemories: orderedMemories,
        resolvedPhotosById: resolvedPhotosById,
      ),
    ];

    if (v3BookPlan?.includeIntro ??
        _shouldIncludeIntro(memories: orderedMemories, chapters: chapters)) {
      pages.add(
        _buildIntroPage(
          trip: trip,
          memories: orderedMemories,
          theme: theme,
          localeTag: prefs.localeTag,
        ),
      );
    }

    pages.add(
      _buildSummaryPage(
        trip: trip,
        memories: orderedMemories,
        photosByMemory: resolvedPhotosByMemory,
        theme: theme,
        strings: strings,
        localeTag: prefs.localeTag,
      ),
    );

    final overviewMapPage =
        prefs.mapPagesEnabled &&
            (v3BookPlan?.includeMap ??
                _shouldIncludeMapPage(
                  densityProfile: densityProfile,
                  memories: orderedMemories,
                  chapterCount: chapters.length,
                ))
        ? _buildOverviewMapPage(
            memories: orderedMemories,
            theme: theme,
            strings: strings,
            localeTag: prefs.localeTag,
          )
        : null;
    if (overviewMapPage != null) {
      pages.add(overviewMapPage);
    }

    // Add chapter-based content pages.
    pages.addAll(contentPages);

    final highlightsPlan = (v3BookPlan?.includeHighlights ?? true)
        ? _planHighlightsPage(chapters)
        : null;
    final highlightsPage = highlightsPlan == null || highlightsPlan.suppressed
        ? null
        : _buildHighlightsPageFromPlan(
            highlightsPlan: highlightsPlan,
            theme: theme,
          );
    if (highlightsPage != null) {
      pages.add(highlightsPage);
    }

    final closingStripPhotos =
        highlightsPage == null && _shouldUseClosingStripRecap(chapters)
        ? _planClosingRecapStrip(chapters)
        : const <_ResolvedPhoto>[];

    pages.add(
      _buildClosingSummaryPage(
        trip: trip,
        memories: orderedMemories,
        photosByMemory: resolvedPhotosByMemory,
        theme: theme,
        strings: strings,
        localeTag: prefs.localeTag,
        recapPhotos: closingStripPhotos,
      ),
    );

    var finalPages = List<GeneratedTravelBookPage>.from(pages);
    if (finalPages.length > _maxPages) {
      warnings.add(
        const TravelBookGenerationWarning(
          code: 'page_limit_trimmed',
          message: 'Book exceeded 100 pages and was trimmed to fit the limit.',
        ),
      );
      final head = finalPages.take(2).toList();
      final tail = finalPages.last;
      final middleBudget = _maxPages - head.length - 1;
      final middle = finalPages.skip(head.length).take(middleBudget).toList();
      finalPages = [...head, ...middle, tail];
    } else if (finalPages.length >= _warnAtPages) {
      warnings.add(
        TravelBookGenerationWarning(
          code: 'high_page_count',
          message:
              'Book has ${finalPages.length} pages. Review density before export.',
        ),
      );
    }

    return TravelBookGenerationResult(
      pages: List<GeneratedTravelBookPage>.unmodifiable(finalPages),
      warnings: List<TravelBookGenerationWarning>.unmodifiable(warnings),
      planningTrace: planningTrace,
    );
  }

  List<GeneratedTravelBookPage> _buildMemoryPages({
    required SourceMemory memory,
    required List<_ResolvedPhoto> photos,
    required TravelBookThemePack theme,
    required _GeneratorStrings strings,
    required List<TravelBookGenerationWarning> warnings,
    required String localeTag,
    required EditorialTextAssessment editorial,
    required TripDensityProfile densityProfile,
    required TravelBookLayoutQualityService layoutQualityService,
    _InlineChapterHeader? chapterHeader,
    TravelBookPageRole? roleHint,
    bool forceHero = false,
  }) {
    if (photos.isEmpty) {
      return [
        _buildMemoryQuotePage(
          memory: memory,
          theme: theme,
          strings: strings,
          localeTag: localeTag,
          editorial: editorial,
        ),
      ];
    }

    var cappedPhotos = photos;
    if (photos.length > _maxPhotosPerMemory) {
      cappedPhotos = photos.take(_maxPhotosPerMemory).toList();
      warnings.add(
        TravelBookGenerationWarning(
          code: 'memory_photo_truncated',
          message:
              'Memory ${memory.id} had ${photos.length} photos. Only the first $_maxPhotosPerMemory were used.',
        ),
      );
    }

    final pages = <GeneratedTravelBookPage>[];
    final primaryPlan = _planPrimaryMemoryLayout(
      memory: memory,
      photos: cappedPhotos,
      themeId: theme.id,
      forceHero: forceHero,
      editorial: editorial,
    );
    final reservedHeroPhoto = primaryPlan.reservedHeroPhoto;
    final reservedHeroScore = reservedHeroPhoto == null
        ? 0.0
        : _heroCombinedScore(reservedHeroPhoto);
    final reserveHeroPage = primaryPlan.reserveHeroPage;

    if (forceHero && kDebugMode) {
      if (reserveHeroPage) {
        debugPrint(
          '[TravelBook] hero memory=${memory.id} '
          'heroPhoto=${reservedHeroPhoto?.source.id ?? 'none'} '
          'score=${reservedHeroScore.toStringAsFixed(1)} '
          'mode=exceptional',
        );
      } else {
        debugPrint(
          '[TravelBook] hero_downgrade memory=${memory.id} '
          'reason=${primaryPlan.debugReason} '
          'heroPhoto=${reservedHeroPhoto?.source.id ?? 'none'} '
          'score=${reservedHeroScore.toStringAsFixed(1)}',
        );
      }
    }

    final supportingPool = List<_ResolvedPhoto>.from(
      primaryPlan.remainingPhotos,
    );
    final allowAdditionalPage = _shouldOpenAdditionalMemoryPage(
      photos: supportingPool,
      editorial: editorial,
      densityProfile: densityProfile,
      reserveHeroPage: reserveHeroPage,
    );
    final maxSupportingPages = allowAdditionalPage ? 1 : 0;
    final chunkPlan = _planPhotoChunks(
      supportingPool.length,
      maxPages: maxSupportingPages,
    );
    final plannedSupportingCount = chunkPlan.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    if (supportingPool.length > plannedSupportingCount) {
      supportingPool.removeRange(plannedSupportingCount, supportingPool.length);
      warnings.add(
        TravelBookGenerationWarning(
          code: 'memory_photo_truncated',
          message:
              'Memory ${memory.id} exceeded the supporting page budget. Extra photos were skipped after hero prioritization.',
        ),
      );
    }
    final totalPages = 1 + chunkPlan.length;

    if (reserveHeroPage && reservedHeroPhoto != null) {
      var templateId = primaryPlan.templateId;
      templateId = _applyRoleTemplatePreference(
        templateId: templateId,
        roleHint: roleHint,
        editorial: editorial,
        photos: [reservedHeroPhoto],
      );
      var layoutVariant = _pickSinglePhotoLayoutVariant(
        templateId: templateId,
        photo: reservedHeroPhoto,
        editorial: editorial,
        forceHero: true,
        roleHint: roleHint,
      );
      var includeHeroNote = !editorial.weakNote;
      final heroAssessment = layoutQualityService.assessMemoryLayout(
        templateId: templateId,
        layoutVariant: layoutVariant,
        photoCount: 1,
        primaryScore: _heroCombinedScore(reservedHeroPhoto),
        secondaryScore: 0,
        titleStrength: editorial.titleStrength,
        noteStrength: editorial.noteStrength,
        weakTitle: editorial.weakTitle,
        weakNote: editorial.weakNote,
      );
      if (heroAssessment.failed &&
          heroAssessment.reason == 'hero_caption_empty_panel') {
        if (_heroCombinedScore(reservedHeroPhoto) >= 70 &&
            reservedHeroPhoto.qualityMetrics.aspectSuitabilityScore > 6) {
          templateId = TravelBookTemplateId.memoryFullBleed;
        }
        includeHeroNote = false;
        layoutVariant = templateId == TravelBookTemplateId.memoryHeroCaption
            ? TravelBookLayoutVariant.heroCaptionCompact
            : null;
      }
      pages.add(
        _buildGeneratedMemoryPage(
          memory: memory,
          theme: theme,
          localeTag: localeTag,
          editorial: editorial,
          photos: [reservedHeroPhoto],
          templateId: templateId,
          totalPages: totalPages,
          pageOrdinal: 1,
          includeNote: includeHeroNote,
          layoutVariant: layoutVariant,
          chapterHeader: chapterHeader,
        ),
      );
    } else {
      var templateId = primaryPlan.templateId;
      templateId = _applyRoleTemplatePreference(
        templateId: templateId,
        roleHint: roleHint,
        editorial: editorial,
        photos: primaryPlan.firstPagePhotos,
      );
      var layoutVariant = primaryPlan.firstPagePhotos.length == 1
          ? _pickSinglePhotoLayoutVariant(
              templateId: templateId,
              photo: primaryPlan.firstPagePhotos.first,
              editorial: editorial,
              forceHero: false,
              roleHint: roleHint,
            )
          : _pickLayoutVariant(templateId, primaryPlan.firstPagePhotos);
      var orderedPrimary = _orderPhotosForLayout(
        photos: primaryPlan.firstPagePhotos,
        templateId: templateId,
        layoutVariant: layoutVariant,
      );
      var includeNote = !editorial.weakNote;
      final layoutAssessment = layoutQualityService.assessMemoryLayout(
        templateId: templateId,
        layoutVariant: layoutVariant,
        photoCount: orderedPrimary.length,
        primaryScore: orderedPrimary.isEmpty
            ? 0
            : _supportingCombinedScore(orderedPrimary.first),
        secondaryScore: orderedPrimary.length > 1
            ? _supportingCombinedScore(orderedPrimary[1])
            : 0,
        titleStrength: editorial.titleStrength,
        noteStrength: editorial.noteStrength,
        weakTitle: editorial.weakTitle,
        weakNote: editorial.weakNote,
      );
      if (layoutAssessment.failed) {
        if (layoutAssessment.reason == 'duo_secondary_too_weak' ||
            layoutAssessment.reason == 'duo_asymmetric_underfilled') {
          orderedPrimary = [orderedPrimary.first];
          templateId = _pickMemoryTemplate(
            themeId: theme.id,
            photos: orderedPrimary,
            editorial: editorial,
            forceHero: false,
          );
          layoutVariant = _pickSinglePhotoLayoutVariant(
            templateId: templateId,
            photo: orderedPrimary.first,
            editorial: editorial,
            forceHero: false,
          );
        } else if (layoutAssessment.reason == 'hero_caption_empty_panel') {
          if (orderedPrimary.isNotEmpty &&
              _heroCombinedScore(orderedPrimary.first) >= 70 &&
              orderedPrimary.first.qualityMetrics.aspectSuitabilityScore > 6) {
            templateId = TravelBookTemplateId.memoryFullBleed;
          }
          includeNote = false;
          layoutVariant = templateId == TravelBookTemplateId.memoryHeroCaption
              ? TravelBookLayoutVariant.heroCaptionCompact
              : null;
        }
      }
      if (kDebugMode && orderedPrimary.isNotEmpty) {
        final photoIds = orderedPrimary
            .map((photo) => photo.source.id)
            .join(',');
        debugPrint(
          '[TravelBook] primary memory=${memory.id} '
          'template=${templateId.name} '
          'variant=${layoutVariant?.name ?? 'legacy'} '
          'photos=$photoIds',
        );
      }
      pages.add(
        _buildGeneratedMemoryPage(
          memory: memory,
          theme: theme,
          localeTag: localeTag,
          editorial: editorial,
          photos: orderedPrimary,
          templateId: templateId,
          totalPages: totalPages,
          pageOrdinal: 1,
          includeNote: includeNote,
          layoutVariant: layoutVariant,
          chapterHeader: chapterHeader,
        ),
      );
    }

    for (var pageIndex = 0; pageIndex < chunkPlan.length; pageIndex++) {
      final chunkSize = chunkPlan[pageIndex];
      final chunk = _selectSupportingPhotos(
        supportingPool,
        chunkSize,
        memory: memory,
      );
      final selectedIds = chunk.map((photo) => photo.source.id).toSet();
      supportingPool.removeWhere(
        (photo) => selectedIds.contains(photo.source.id),
      );

      var templateId = _pickMemoryTemplate(
        themeId: theme.id,
        photos: chunk,
        editorial: editorial,
        forceHero: false,
      );
      var layoutVariant = chunk.length == 1
          ? _pickSinglePhotoLayoutVariant(
              templateId: templateId,
              photo: chunk.first,
              editorial: editorial,
              forceHero: false,
            )
          : _pickLayoutVariant(templateId, chunk);
      var orderedChunk = _orderPhotosForLayout(
        photos: chunk,
        templateId: templateId,
        layoutVariant: layoutVariant,
      );
      var includeNote =
          !editorial.weakNote && !reserveHeroPage && pageIndex == 0;
      final layoutAssessment = layoutQualityService.assessMemoryLayout(
        templateId: templateId,
        layoutVariant: layoutVariant,
        photoCount: orderedChunk.length,
        primaryScore: orderedChunk.isEmpty
            ? 0
            : _supportingCombinedScore(orderedChunk.first),
        secondaryScore: orderedChunk.length > 1
            ? _supportingCombinedScore(orderedChunk[1])
            : 0,
        titleStrength: editorial.titleStrength,
        noteStrength: editorial.noteStrength,
        weakTitle: editorial.weakTitle,
        weakNote: editorial.weakNote,
      );
      if (layoutAssessment.failed) {
        if (layoutAssessment.reason == 'duo_secondary_too_weak' ||
            layoutAssessment.reason == 'duo_asymmetric_underfilled') {
          orderedChunk = [orderedChunk.first];
          templateId = _pickMemoryTemplate(
            themeId: theme.id,
            photos: orderedChunk,
            editorial: editorial,
            forceHero: false,
          );
          layoutVariant = orderedChunk.length == 1
              ? _pickSinglePhotoLayoutVariant(
                  templateId: templateId,
                  photo: orderedChunk.first,
                  editorial: editorial,
                  forceHero: false,
                )
              : null;
        } else if (layoutAssessment.reason == 'hero_caption_empty_panel') {
          if (orderedChunk.isNotEmpty &&
              _heroCombinedScore(orderedChunk.first) >= 70 &&
              orderedChunk.first.qualityMetrics.aspectSuitabilityScore > 6) {
            templateId = TravelBookTemplateId.memoryFullBleed;
          }
          includeNote = false;
          layoutVariant = templateId == TravelBookTemplateId.memoryHeroCaption
              ? TravelBookLayoutVariant.heroCaptionCompact
              : null;
        }
      }
      if (kDebugMode && orderedChunk.isNotEmpty) {
        final photoIds = orderedChunk.map((photo) => photo.source.id).join(',');
        debugPrint(
          '[TravelBook] supporting memory=${memory.id} '
          'template=${templateId.name} '
          'variant=${layoutVariant?.name ?? 'legacy'} '
          'photos=$photoIds',
        );
      }
      pages.add(
        _buildGeneratedMemoryPage(
          memory: memory,
          theme: theme,
          localeTag: localeTag,
          editorial: editorial,
          photos: orderedChunk,
          templateId: templateId,
          totalPages: totalPages,
          pageOrdinal: pageIndex + 2,
          includeNote: includeNote,
          layoutVariant: layoutVariant,
          chapterHeader: null,
        ),
      );
    }

    return pages;
  }

  _PrimaryMemoryLayoutPlan _planPrimaryMemoryLayout({
    required SourceMemory memory,
    required List<_ResolvedPhoto> photos,
    required TravelBookThemeId themeId,
    required bool forceHero,
    required EditorialTextAssessment editorial,
  }) {
    final heroRankedPhotos = _sortPhotos(
      photos,
      _compareResolvedPhotosByHeroPriority,
    );
    final supportingRankedPhotos = _sortPhotos(
      photos,
      _compareResolvedPhotosBySupportingPriority,
    );
    final heroPhoto = forceHero ? _selectBestHeroPhoto(heroRankedPhotos) : null;

    if (supportingRankedPhotos.length == 1) {
      final primaryPhoto = supportingRankedPhotos.first;
      final reserveHeroPage =
          heroPhoto != null &&
          _heroCombinedScore(heroPhoto) >=
              TravelBookQualityTuning.heroCaptionMinScore;
      final selectedPhoto = reserveHeroPage ? heroPhoto : primaryPhoto;
      return _PrimaryMemoryLayoutPlan(
        reserveHeroPage: reserveHeroPage,
        reservedHeroPhoto: reserveHeroPage ? heroPhoto : null,
        firstPagePhotos: [selectedPhoto],
        remainingPhotos: const [],
        templateId: _pickMemoryTemplate(
          themeId: themeId,
          photos: [selectedPhoto],
          editorial: editorial,
          forceHero: reserveHeroPage,
        ),
        debugReason: reserveHeroPage ? 'single_hero' : 'single_photo',
      );
    }

    final lockedTemplateId = _selectLockedFamilyTemplate(
      rankedPhotos: supportingRankedPhotos,
    );
    if (lockedTemplateId == null) {
      final primaryPhoto = supportingRankedPhotos.first;
      return _PrimaryMemoryLayoutPlan(
        reserveHeroPage: false,
        reservedHeroPhoto: heroPhoto,
        firstPagePhotos: [primaryPhoto],
        remainingPhotos: supportingRankedPhotos.skip(1).toList(growable: true),
        templateId: _pickMemoryTemplate(
          themeId: themeId,
          photos: [primaryPhoto],
          editorial: editorial,
          forceHero: false,
        ),
        debugReason: 'no_family_candidate',
      );
    }

    final lockedChunk = _familyLockedChunk(
      memory: memory,
      rankedPhotos: supportingRankedPhotos,
      templateId: lockedTemplateId,
    );
    final familyViable = _isMultiPhotoFamilyViable(
      templateId: lockedTemplateId,
      photos: lockedChunk,
    );
    final secondBestSupporting = supportingRankedPhotos.length > 1
        ? _supportingCombinedScore(supportingRankedPhotos[1])
        : 0.0;
    final canUseExceptionalHero =
        heroPhoto != null &&
        !familyViable &&
        _canUseExceptionalHero(
          heroPhoto,
          secondBestSupporting: secondBestSupporting,
          photoCount: supportingRankedPhotos.length,
        );

    final exceptionalHero = heroPhoto;
    if (forceHero && canUseExceptionalHero && exceptionalHero != null) {
      return _PrimaryMemoryLayoutPlan(
        reserveHeroPage: true,
        reservedHeroPhoto: exceptionalHero,
        firstPagePhotos: [exceptionalHero],
        remainingPhotos: supportingRankedPhotos
            .where((photo) => photo.source.id != exceptionalHero.source.id)
            .toList(growable: true),
        templateId: _pickMemoryTemplate(
          themeId: themeId,
          photos: [exceptionalHero],
          editorial: editorial,
          forceHero: true,
        ),
        debugReason: 'exceptional_hero',
      );
    }

    final selectedIds = lockedChunk.map((photo) => photo.source.id).toSet();
    return _PrimaryMemoryLayoutPlan(
      reserveHeroPage: false,
      reservedHeroPhoto: heroPhoto,
      firstPagePhotos: lockedChunk,
      remainingPhotos: supportingRankedPhotos
          .where((photo) => !selectedIds.contains(photo.source.id))
          .toList(growable: true),
      templateId: lockedTemplateId,
      debugReason: familyViable ? 'family_lock' : 'family_lock_weak',
    );
  }

  TravelBookTemplateId? _selectLockedFamilyTemplate({
    required List<_ResolvedPhoto> rankedPhotos,
  }) {
    if (rankedPhotos.length < 2) {
      return null;
    }
    if (rankedPhotos.length == 2) {
      return TravelBookTemplateId.memoryDuo;
    }
    if (rankedPhotos.length == 3) {
      return TravelBookTemplateId.memoryTrio;
    }
    if (rankedPhotos.length == 4) {
      return TravelBookTemplateId.memoryQuad;
    }

    return TravelBookTemplateId.memoryQuad;
  }

  List<_ResolvedPhoto> _familyLockedChunk({
    required SourceMemory memory,
    required List<_ResolvedPhoto> rankedPhotos,
    required TravelBookTemplateId templateId,
  }) {
    final count = switch (templateId) {
      TravelBookTemplateId.memoryQuad => 4,
      TravelBookTemplateId.memoryTrio => 3,
      TravelBookTemplateId.memoryDuo => 2,
      _ => 1,
    };
    return _selectSupportingPhotos(rankedPhotos, count, memory: memory);
  }

  bool _isMultiPhotoFamilyViable({
    required TravelBookTemplateId templateId,
    required List<_ResolvedPhoto> photos,
  }) {
    switch (templateId) {
      case TravelBookTemplateId.memoryDuo:
        if (photos.length < 2) return false;
        return _supportingCombinedScore(photos[0]) >=
                TravelBookQualityTuning.duoPrimaryMinScore &&
            _supportingCombinedScore(photos[1]) >=
                TravelBookQualityTuning.duoSecondaryMinScore &&
            !_isLowContextPhoto(photos[1]);
      case TravelBookTemplateId.memoryTrio:
        if (photos.length < 3) return false;
        return _supportingCombinedScore(photos[0]) >=
                TravelBookQualityTuning.trioPrimaryMinScore &&
            _supportingCombinedScore(photos[1]) >=
                TravelBookQualityTuning.trioSecondaryMinScore &&
            _supportingCombinedScore(photos[2]) >=
                TravelBookQualityTuning.trioTertiaryMinScore &&
            !_isLowContextPhoto(photos[2]);
      case TravelBookTemplateId.memoryQuad:
        if (photos.length < 4) return false;
        return _supportingCombinedScore(photos[0]) >=
                TravelBookQualityTuning.quadPrimaryMinScore &&
            _supportingCombinedScore(photos[1]) >=
                TravelBookQualityTuning.quadSecondaryMinScore &&
            _supportingCombinedScore(photos[2]) >=
                TravelBookQualityTuning.quadTertiaryMinScore &&
            _supportingCombinedScore(photos[3]) >=
                TravelBookQualityTuning.quadQuaternaryMinScore;
      default:
        return false;
    }
  }

  bool _canUseExceptionalHero(
    _ResolvedPhoto heroPhoto, {
    required double secondBestSupporting,
    required int photoCount,
  }) {
    final heroScore = _heroCombinedScore(heroPhoto);
    if (heroScore < TravelBookQualityTuning.multiPhotoHeroCombinedMinScore) {
      return false;
    }
    if (heroPhoto.relevanceMetrics.finalScore <
        TravelBookQualityTuning.multiPhotoHeroRelevanceMinScore) {
      return false;
    }
    if (heroPhoto.qualityMetrics.finalScore <
        TravelBookQualityTuning.multiPhotoHeroQualityMinScore) {
      return false;
    }
    if (heroPhoto.qualityMetrics.aspectSuitabilityScore <= 6) {
      return false;
    }
    if (secondBestSupporting >
        TravelBookQualityTuning.multiPhotoHeroSecondBestMaxScore) {
      return false;
    }
    if (photoCount >= 3 &&
        heroScore - secondBestSupporting <
            TravelBookQualityTuning.multiPhotoHeroLeadGapMinScore) {
      return false;
    }
    return true;
  }

  bool _isLowContextPhoto(_ResolvedPhoto photo) {
    return photo.relevanceMetrics.isLikelyScreenshot ||
        photo.relevanceMetrics.isLikelyDocument;
  }

  GeneratedTravelBookPage _buildCoverPage({
    required TripSummary trip,
    required TravelBookGenerationPrefs prefs,
    required TravelBookThemePack theme,
    required _GeneratorStrings strings,
    required String localeTag,
    required List<SourceMemory> orderedMemories,
    required Map<String, _ResolvedPhoto> resolvedPhotosById,
  }) {
    final coverPhoto = _selectCoverPhoto(
      coverPhotoId: prefs.coverPhotoId,
      memories: orderedMemories,
      resolvedPhotosById: resolvedPhotosById,
    );
    final dateRange = _formatDateRange(
      trip.startDate ??
          (orderedMemories.isEmpty ? null : orderedMemories.first.date),
      trip.endDate ?? orderedMemories.lastOrNull?.date,
      localeTag,
    );

    return GeneratedTravelBookPage(
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.cover,
        templateId: TravelBookTemplateId.coverHero,
        blocks: [
          _coverBackground(theme),
          if (coverPhoto != null) _photoBlock(coverPhoto, slot: 0),
          TextBlock(field: 'title', generatedValue: trip.title),
          if (prefs.subtitle != null && prefs.subtitle!.trim().isNotEmpty)
            TextBlock(
              field: 'subtitle',
              generatedValue: prefs.subtitle!.trim(),
            ),
          if (dateRange.isNotEmpty)
            TextBlock(field: 'date', generatedValue: dateRange),
        ],
      ),
    );
  }

  GeneratedTravelBookPage _buildSummaryPage({
    required TripSummary trip,
    required List<SourceMemory> memories,
    required Map<String, List<_ResolvedPhoto>> photosByMemory,
    required TravelBookThemePack theme,
    required _GeneratorStrings strings,
    required String localeTag,
  }) {
    final totalPhotos = memories.fold<int>(
      0,
      (sum, memory) => sum + (photosByMemory[memory.id]?.length ?? 0),
    );
    final uniquePlaces = memories
        .map((memory) => memory.placeId)
        .whereType<String>()
        .toSet()
        .length;
    final uniqueCountries = memories
        .map((memory) => memory.countryId)
        .whereType<String>()
        .toSet()
        .length;
    final firstDate = memories.isNotEmpty
        ? memories.first.date
        : trip.startDate;
    final lastDate = memories.isNotEmpty ? memories.last.date : trip.endDate;
    final totalDays = _dayCount(firstDate, lastDate);

    return GeneratedTravelBookPage(
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.summary,
        templateId: TravelBookTemplateId.summaryInfographic,
        blocks: [
          _contentBackground(theme),
          TextBlock(field: 'title', generatedValue: strings.tripSummaryTitle),
          StatRowBlock(
            label: strings.memoriesLabel,
            value: '${memories.length}',
          ),
          StatRowBlock(label: strings.photosLabel, value: '$totalPhotos'),
          StatRowBlock(label: strings.placesLabel, value: '$uniquePlaces'),
          StatRowBlock(
            label: strings.countriesLabel,
            value: '$uniqueCountries',
          ),
          if (totalDays != null)
            StatRowBlock(label: strings.daysLabel, value: '$totalDays'),
          DividerBlock(
            style: theme.decorationPolicy == 'light' ? 'dots' : 'line',
          ),
          if (firstDate != null || lastDate != null)
            BadgeBlock(
              icon: 'calendar',
              label: _formatDateRange(firstDate, lastDate, localeTag),
            ),
        ],
      ),
    );
  }

  GeneratedTravelBookPage? _buildOverviewMapPage({
    required List<SourceMemory> memories,
    required TravelBookThemePack theme,
    required _GeneratorStrings strings,
    required String localeTag,
  }) {
    final pins = _buildMapPins(memories);
    if (pins.length < 2) return null;
    if (!_shouldInsertMapPage(memories, pins)) return null;

    return GeneratedTravelBookPage(
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.map,
        templateId: TravelBookTemplateId.mapSnapshot,
        blocks: [
          _contentBackground(theme),
          TextBlock(field: 'title', generatedValue: strings.journeyMapTitle),
          TextBlock(
            field: 'date',
            generatedValue: _formatDateRange(
              memories.first.date,
              memories.last.date,
              localeTag,
            ),
          ),
          MapBlock(pins: pins),
        ],
      ),
    );
  }

  GeneratedTravelBookPage _buildMemoryQuotePage({
    required SourceMemory memory,
    required TravelBookThemePack theme,
    required _GeneratorStrings strings,
    required String localeTag,
    required EditorialTextAssessment editorial,
  }) {
    final quoteText = editorial.displayNote?.trim().isNotEmpty == true
        ? editorial.displayNote!.trim()
        : editorial.displayTitle;
    return GeneratedTravelBookPage(
      memoryId: memory.id,
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.quote,
        templateId: TravelBookTemplateId.quoteSimple,
        blocks: [
          _contentBackground(theme),
          TextBlock(field: 'title', generatedValue: editorial.displayTitle),
          TextBlock(field: 'quote', generatedValue: _clampText(quoteText, 420)),
          if (memory.locationLabel.isNotEmpty)
            TextBlock(
              field: 'attribution',
              generatedValue: memory.locationLabel,
            ),
          TextBlock(
            field: 'date',
            generatedValue: _formatDate(memory.date, localeTag),
          ),
        ],
      ),
    );
  }

  GeneratedTravelBookPage _buildIntroPage({
    required TripSummary trip,
    required List<SourceMemory> memories,
    required TravelBookThemePack theme,
    required String localeTag,
  }) {
    final uniquePlaces = memories
        .map((m) => m.placeId)
        .whereType<String>()
        .toSet()
        .length;
    final uniqueCountries = memories
        .map((m) => m.countryId)
        .whereType<String>()
        .toSet()
        .length;
    final totalDays =
        _dayCount(
          memories.isNotEmpty ? memories.first.date : trip.startDate,
          memories.isNotEmpty ? memories.last.date : trip.endDate,
        ) ??
        1;

    // Build city list
    final destinationNames = memories
        .map((m) => m.placeName)
        .whereType<String>()
        .where((n) => n.trim().isNotEmpty)
        .toSet()
        .take(8)
        .toList();
    final cityListStr = destinationNames.isNotEmpty
        ? destinationNames.join(' - ')
        : null;

    // Total memories and photo count
    final totalMemories = memories.length;

    final statsLine =
        '$totalDays Days - $uniqueCountries Countries - $uniquePlaces Places - $totalMemories Memories';

    return GeneratedTravelBookPage(
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.intro,
        templateId: TravelBookTemplateId.introWelcome,
        blocks: [
          _contentBackground(theme),
          TextBlock(field: 'title', generatedValue: trip.title),
          if (trip.startDate != null)
            TextBlock(
              field: 'date',
              generatedValue: _formatDateRange(
                trip.startDate,
                trip.endDate,
                localeTag,
              ),
            ),
          TextBlock(field: 'stats', generatedValue: statsLine),
          if (cityListStr != null)
            TextBlock(field: 'subtitle', generatedValue: cityListStr),
        ],
      ),
    );
  }

  /// Builds a chapter opener page with city name, date range, and hero photo.
  GeneratedTravelBookPage _buildChapterOpenerPage({
    required _Chapter chapter,
    required int chapterIndex,
    required TravelBookThemePack theme,
    required String localeTag,
    required TravelBookEditorialFilterService editorialService,
    TravelBookLayoutVariant? layoutVariant,
  }) {
    final dateRange = _formatDateRange(
      chapter.startDate,
      chapter.endDate,
      localeTag,
    );
    final memoryCount = chapter.memories.length;
    final photoCount = chapter.totalPhotos;
    final statsLine = '$memoryCount memories - $photoCount photos';
    final summaryLine = editorialService.buildChapterSummary(
      memories: chapter.memories,
      localeTag: localeTag,
    );

    final blocks = <TravelBookBlockSpec>[
      _contentBackground(theme),
      TextBlock(field: 'chapterTitle', generatedValue: chapter.chapterName),
      TextBlock(field: 'chapterDate', generatedValue: dateRange),
      TextBlock(field: 'chapterStats', generatedValue: statsLine),
      if (summaryLine.isNotEmpty)
        TextBlock(field: 'chapterSummary', generatedValue: summaryLine),
    ];

    // Add hero photo if available
    if (chapter.heroPhoto != null) {
      blocks.add(
        PhotoBlock(
          photoId: chapter.heroPhoto!.source.id,
          localPath: chapter.heroPhoto!.source.localPath,
          thumbnailPath: chapter.heroPhoto!.source.thumbnailPath,
          width: chapter.heroPhoto!.metrics.width,
          height: chapter.heroPhoto!.metrics.height,
          aspectRatio: chapter.heroPhoto!.metrics.aspectRatio,
          slot: 0,
          dominantColorHex: chapter.heroPhoto!.metrics.dominantColorHex,
        ),
      );
    }

    if (chapter.countryName != null) {
      blocks.add(
        TextBlock(field: 'subtitle', generatedValue: chapter.countryName!),
      );
    }

    return GeneratedTravelBookPage(
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.sectionDivider,
        templateId: TravelBookTemplateId.sectionDividerCity,
        layoutVariant: layoutVariant,
        blocks: blocks,
      ),
    );
  }

  /// Prevents monotonous page sequences:
  /// - 3+ consecutive hero/fullBleed → demote middle to heroCaption
  /// - repeated content rhythm → swap to an alternate variant within family
  void _rebalancePageRhythm(List<GeneratedTravelBookPage> pages) {
    if (pages.length < 3) return;

    // Check for consecutive hero pages
    var heroStreak = 0;
    for (var i = 0; i < pages.length; i++) {
      final tid = pages[i].spec.templateId;
      if (tid == TravelBookTemplateId.memoryFullBleed) {
        heroStreak++;
        if (heroStreak >= 3) {
          // Demote middle hero to heroCaption
          final midIndex = i - 1;
          final midPage = pages[midIndex];
          pages[midIndex] = GeneratedTravelBookPage(
            memoryId: midPage.memoryId,
            spec: TravelBookPageSpec(
              pageKind: midPage.spec.pageKind,
              templateId: TravelBookTemplateId.memoryHeroCaption,
              layoutVariant: midPage.spec.layoutVariant,
              blocks: midPage.spec.blocks,
            ),
          );
          heroStreak = 1; // reset after intervention
        }
      } else {
        heroStreak = 0;
      }
    }

    for (var i = 2; i < pages.length; i++) {
      final currentKey = _pageRhythmKey(pages[i]);
      if (currentKey == null) continue;
      final previousKey = _pageRhythmKey(pages[i - 1]);
      final beforePreviousKey = _pageRhythmKey(pages[i - 2]);
      if (currentKey == previousKey && currentKey == beforePreviousKey) {
        final alternated = _alternateRhythmPage(pages[i]);
        if (alternated != null) {
          pages[i] = alternated;
        }
      }
    }
  }

  GeneratedTravelBookPage _buildHighlightsPageFromPlan({
    required _HighlightsPlan highlightsPlan,
    required TravelBookThemePack theme,
  }) {
    return GeneratedTravelBookPage(
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.highlights,
        templateId: TravelBookTemplateId.highlightsMosaic,
        layoutVariant: highlightsPlan.layoutVariant,
        blocks: [
          _contentBackground(theme),
          const TextBlock(
            field: 'title',
            generatedValue: TravelBookEditorialCopy.highlightsTitle,
          ),
          PhotoGridBlock(
            photos: [
              for (var i = 0; i < highlightsPlan.photos.length; i++)
                _photoBlock(highlightsPlan.photos[i], slot: i),
            ],
          ),
        ],
      ),
    );
  }

  GeneratedTravelBookPage _buildClosingSummaryPage({
    required TripSummary trip,
    required List<SourceMemory> memories,
    required Map<String, List<_ResolvedPhoto>> photosByMemory,
    required TravelBookThemePack theme,
    required _GeneratorStrings strings,
    required String localeTag,
    List<_ResolvedPhoto> recapPhotos = const <_ResolvedPhoto>[],
  }) {
    final totalPhotos = photosByMemory.values.fold<int>(
      0,
      (sum, list) => sum + list.length,
    );
    final uniquePlaces = memories
        .map((m) => m.placeId)
        .whereType<String>()
        .toSet()
        .length;
    final totalDays =
        _dayCount(
          memories.isNotEmpty ? memories.first.date : trip.startDate,
          memories.isNotEmpty ? memories.last.date : trip.endDate,
        ) ??
        1;

    // Find most-photographed place
    final photoCountByPlace = <String, int>{};
    for (final memory in memories) {
      final pName = memory.placeName;
      if (pName == null || pName.trim().isEmpty) continue;
      photoCountByPlace[pName] =
          (photoCountByPlace[pName] ?? 0) +
          (photosByMemory[memory.id]?.length ?? 0);
    }
    String? topPlace;
    if (photoCountByPlace.isNotEmpty) {
      topPlace = photoCountByPlace.entries
          .reduce((a, b) => a.value > b.value ? a : b)
          .key;
    }

    final statsRecap =
        '$totalDays days - $uniquePlaces places - ${memories.length} memories - $totalPhotos photos';

    return GeneratedTravelBookPage(
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.closingSummary,
        templateId: TravelBookTemplateId.closingReflection,
        blocks: [
          _contentBackground(theme),
          TextBlock(field: 'title', generatedValue: trip.title),
          TextBlock(field: 'stats', generatedValue: statsRecap),
          if (topPlace != null)
            TextBlock(
              field: 'subtitle',
              generatedValue: 'Most captured: $topPlace',
            ),
          TextBlock(field: 'branding', generatedValue: strings.backMessage),
          if (trip.endDate != null)
            TextBlock(
              field: 'date',
              generatedValue: _formatDate(trip.endDate!, localeTag),
            ),
          if (recapPhotos.isNotEmpty)
            PhotoGridBlock(
              photos: [
                for (var i = 0; i < recapPhotos.length; i++)
                  _photoBlock(recapPhotos[i], slot: i),
              ],
            ),
        ],
      ),
    );
  }

  TravelBookTemplateId _pickMemoryTemplate({
    required TravelBookThemeId themeId,
    required List<_ResolvedPhoto> photos,
    required EditorialTextAssessment editorial,
    bool forceHero = false,
  }) {
    if (photos.length == 4) {
      return TravelBookTemplateId.memoryQuad;
    }
    if (photos.length == 3) {
      return TravelBookTemplateId.memoryTrio;
    }
    if (photos.length == 2) {
      return TravelBookTemplateId.memoryDuo;
    }

    // === TEXT-AWARE TEMPLATE SELECTION ===
    final noteLength = editorial.displayNote?.trim().length ?? 0;
    final photo = photos.first;
    final photoScore = forceHero
        ? _heroCombinedScore(photo)
        : _supportingCombinedScore(photo);
    final aspectScore = photo.qualityMetrics.aspectSuitabilityScore;

    // Force HERO for top-scored memories
    if (forceHero) {
      if (photoScore < TravelBookQualityTuning.heroCaptionMinScore) {
        return TravelBookTemplateId.memoryHeroCaption;
      }
      if (photoScore >= TravelBookQualityTuning.heroMinScore &&
          aspectScore > 6 &&
          (editorial.weakNote || noteLength <= 80)) {
        return TravelBookTemplateId.memoryFullBleed;
      }
      return TravelBookTemplateId.memoryHeroCaption;
    }

    // Non-hero: use text rules
    if (editorial.weakNote && photoScore >= 68 && aspectScore > 6) {
      return TravelBookTemplateId.memoryFullBleed;
    }
    if (noteLength > 220 && !editorial.weakNote) {
      return TravelBookTemplateId.memoryHeroCaption;
    }
    if (noteLength > 80 && !editorial.weakNote) {
      return TravelBookTemplateId.memoryHeroCaption;
    }
    if (photoScore < TravelBookQualityTuning.heroMinScore || aspectScore <= 6) {
      return TravelBookTemplateId.memoryHeroCaption;
    }

    // Default: score-based selection from compatible templates
    final candidates = findCompatibleTemplates(
      kind: TravelBookPageKind.memory,
      themeId: themeId,
      photoCount: 1,
    );
    if (candidates.isEmpty) {
      // Short note → fullBleed, medium → heroCaption
      return noteLength > 80
          ? TravelBookTemplateId.memoryHeroCaption
          : TravelBookTemplateId.memoryFullBleed;
    }

    final orientation = photos.first.metrics.orientation;
    candidates.sort((a, b) {
      final aScore = _singlePhotoTemplateScore(a, orientation, noteLength);
      final bScore = _singlePhotoTemplateScore(b, orientation, noteLength);
      return bScore.compareTo(aScore);
    });
    return candidates.first.templateId;
  }

  int _singlePhotoTemplateScore(
    TravelBookTemplateSchema schema,
    PhotoOrientation orientation,
    int noteLength,
  ) {
    var score = 0;
    // Strong orientation bias (+10) — ensures portrait photos go to portrait-optimized templates
    if (schema.orientationBias == 'portrait' &&
        orientation == PhotoOrientation.portrait) {
      score += 10;
    }
    if (schema.orientationBias == 'landscape' &&
        (orientation == PhotoOrientation.landscape ||
            orientation == PhotoOrientation.panorama ||
            orientation == PhotoOrientation.square)) {
      score += 10;
    }
    // Penalize mismatched orientations
    if (schema.orientationBias == 'portrait' &&
        orientation != PhotoOrientation.portrait) {
      score -= 5;
    }
    if (schema.orientationBias == 'landscape' &&
        orientation == PhotoOrientation.portrait) {
      score -= 5;
    }
    // Note length matching
    if (noteLength > 220 && schema.noteMaxLines >= 6) {
      score += 3;
    }
    if (noteLength <= 220 && schema.noteMaxLines <= 4) {
      score += 1;
    }
    if (noteLength == 0 && schema.noteMaxLines == 0) {
      score += 2;
    }
    return score;
  }

  GeneratedTravelBookPage _buildGeneratedMemoryPage({
    required SourceMemory memory,
    required TravelBookThemePack theme,
    required String localeTag,
    required EditorialTextAssessment editorial,
    required List<_ResolvedPhoto> photos,
    required TravelBookTemplateId templateId,
    required int totalPages,
    required int pageOrdinal,
    required bool includeNote,
    TravelBookLayoutVariant? layoutVariant,
    _InlineChapterHeader? chapterHeader,
  }) {
    final template = getTemplateSchema(templateId);
    final blocks = <TravelBookBlockSpec>[
      _contentBackground(theme),
      if (chapterHeader != null) ...[
        TextBlock(field: 'chapterTitle', generatedValue: chapterHeader.title),
        TextBlock(field: 'chapterDate', generatedValue: chapterHeader.date),
        if (chapterHeader.summary.isNotEmpty)
          TextBlock(
            field: 'chapterSummary',
            generatedValue: chapterHeader.summary,
          ),
        if (chapterHeader.stats.isNotEmpty)
          TextBlock(field: 'chapterStats', generatedValue: chapterHeader.stats),
      ],
      ..._buildPhotoBlocks(photos, templateId),
      TextBlock(field: 'title', generatedValue: editorial.displayTitle),
      if (memory.locationLabel.isNotEmpty)
        TextBlock(field: 'locationLabel', generatedValue: memory.locationLabel),
      TextBlock(
        field: 'date',
        generatedValue: _formatDate(memory.date, localeTag),
      ),
    ];

    if (includeNote) {
      final note = _clampNote(editorial.displayNote, template.noteMaxLines);
      if (note != null && note.isNotEmpty) {
        blocks.add(TextBlock(field: 'note', generatedValue: note));
      }
    }

    if (totalPages > 1) {
      blocks.add(BadgeBlock(icon: 'stack', label: '$pageOrdinal/$totalPages'));
    } else if (memory.poiName != null && memory.poiName!.trim().isNotEmpty) {
      blocks.add(BadgeBlock(icon: 'pin', label: memory.poiName!.trim()));
    }

    return GeneratedTravelBookPage(
      memoryId: memory.id,
      spec: TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: templateId,
        layoutVariant: layoutVariant,
        blocks: blocks,
      ),
    );
  }

  Map<String, EditorialTextAssessment> _resolveEditorialAssessments({
    required List<SourceMemory> memories,
    required Map<String, EditorialTextAssessment> baseAssessments,
    required String localeTag,
  }) {
    final resolved = <String, EditorialTextAssessment>{};
    final fallbackUsageByPlace = <String, int>{};

    for (final memory in memories) {
      final assessment = baseAssessments[memory.id]!;
      if (!assessment.weakTitle) {
        resolved[memory.id] = assessment;
        continue;
      }

      final placeKey =
          memory.placeName?.trim().toLowerCase() ??
          memory.countryName?.trim().toLowerCase() ??
          'global';
      final usageCount = fallbackUsageByPlace.update(
        placeKey,
        (value) => value + 1,
        ifAbsent: () => 1,
      );

      resolved[memory.id] = EditorialTextAssessment(
        displayTitle: _resolveFallbackHeading(
          memory,
          localeTag: localeTag,
          usageCount: usageCount,
        ),
        displayNote: assessment.displayNote,
        weakTitle: true,
        weakNote: assessment.weakNote,
        titleStrength: assessment.titleStrength,
        noteStrength: assessment.noteStrength,
      );
    }

    return resolved;
  }

  String _resolveFallbackHeading(
    SourceMemory memory, {
    required String localeTag,
    required int usageCount,
  }) {
    final poiName = memory.poiName?.trim();
    if (poiName != null && poiName.isNotEmpty) {
      return poiName;
    }

    final placeName = memory.placeName?.trim();
    final countryName = memory.countryName?.trim();
    final date = _formatEditorialFallbackDate(memory.date, localeTag);

    if (placeName != null && placeName.isNotEmpty) {
      return switch (usageCount) {
        1 => '$placeName - $date',
        2 => '$placeName Notes - $date',
        _ => 'Memory from $placeName',
      };
    }

    if (countryName != null && countryName.isNotEmpty) {
      return usageCount == 1
          ? '$countryName - $date'
          : 'Memory from $countryName';
    }

    return usageCount == 1 ? 'Travel Memory - $date' : 'Travel Memory';
  }

  String _formatEditorialFallbackDate(DateTime date, String localeTag) {
    try {
      return DateFormat.yMMMd(localeTag).format(date);
    } catch (_) {
      return DateFormat.yMMMd().format(date);
    }
  }

  List<_ResolvedPhoto> _sortPhotos(
    List<_ResolvedPhoto> photos,
    int Function(_ResolvedPhoto a, _ResolvedPhoto b) comparator,
  ) {
    final sorted = List<_ResolvedPhoto>.from(photos);
    sorted.sort(comparator);
    return sorted;
  }

  int _compareResolvedPhotosByHeroPriority(_ResolvedPhoto a, _ResolvedPhoto b) {
    final byScore = _heroCombinedScore(b).compareTo(_heroCombinedScore(a));
    if (byScore != 0) return byScore;
    final byResolution = b.qualityMetrics.resolutionScore.compareTo(
      a.qualityMetrics.resolutionScore,
    );
    if (byResolution != 0) return byResolution;
    final byCreatedAt = a.source.createdAt.compareTo(b.source.createdAt);
    if (byCreatedAt != 0) return byCreatedAt;
    return a.source.id.compareTo(b.source.id);
  }

  int _compareResolvedPhotosBySupportingPriority(
    _ResolvedPhoto a,
    _ResolvedPhoto b,
  ) {
    final byScore = _supportingCombinedScore(
      b,
    ).compareTo(_supportingCombinedScore(a));
    if (byScore != 0) return byScore;
    final byResolution = b.qualityMetrics.resolutionScore.compareTo(
      a.qualityMetrics.resolutionScore,
    );
    if (byResolution != 0) return byResolution;
    final byCreatedAt = a.source.createdAt.compareTo(b.source.createdAt);
    if (byCreatedAt != 0) return byCreatedAt;
    return a.source.id.compareTo(b.source.id);
  }

  _ResolvedPhoto? _selectBestHeroPhoto(List<_ResolvedPhoto> photos) {
    if (photos.isEmpty) return null;
    return _sortPhotos(photos, _compareResolvedPhotosByHeroPriority).first;
  }

  List<_ResolvedPhoto> _selectSupportingPhotos(
    List<_ResolvedPhoto> candidates,
    int maxCount, {
    required SourceMemory memory,
  }) {
    if (candidates.isEmpty || maxCount <= 0) return const [];

    final sorted = _sortPhotos(
      candidates,
      _compareResolvedPhotosBySupportingPriority,
    );
    if (sorted.length <= maxCount) {
      return sorted;
    }

    final selected = <_ResolvedPhoto>[];
    final skipped = <_ResolvedPhoto>[];
    for (final photo in sorted) {
      final tooSimilar = selected.any((picked) => _isTooSimilar(photo, picked));
      if (tooSimilar) {
        skipped.add(photo);
        if (kDebugMode) {
          debugPrint(
            '[TravelBook] duplicate_skip memory=${memory.id} '
            'photo=${photo.source.id}',
          );
        }
        continue;
      }
      selected.add(photo);
      if (selected.length == maxCount) {
        return selected;
      }
    }

    for (final photo in [...skipped, ...sorted]) {
      if (selected.any((picked) => picked.source.id == photo.source.id)) {
        continue;
      }
      selected.add(photo);
      if (selected.length == maxCount) {
        break;
      }
    }

    return selected.take(maxCount).toList(growable: false);
  }

  bool _isTooSimilar(_ResolvedPhoto a, _ResolvedPhoto b) {
    var matches = 0;
    final timeDiff = a.source.createdAt
        .difference(b.source.createdAt)
        .inSeconds
        .abs();
    if (timeDiff <= TravelBookQualityTuning.duplicateWindowSeconds) {
      matches++;
    }
    if (a.metrics.width == b.metrics.width &&
        a.metrics.height == b.metrics.height) {
      matches++;
    }
    if (a.metrics.orientation == b.metrics.orientation) {
      matches++;
    }
    if (a.source.memoryId == b.source.memoryId) {
      matches++;
    }
    if ((a.relevanceMetrics.isLikelyScreenshot &&
            b.relevanceMetrics.isLikelyScreenshot) ||
        (a.relevanceMetrics.isLikelyDocument &&
            b.relevanceMetrics.isLikelyDocument)) {
      matches++;
    }
    return matches >= 3;
  }

  TravelBookLayoutVariant? _pickLayoutVariant(
    TravelBookTemplateId templateId,
    List<_ResolvedPhoto> photos,
  ) {
    if (photos.isEmpty) return null;

    switch (templateId) {
      case TravelBookTemplateId.memoryDuo:
        if (photos.length < 2) return null;
        final first = photos[0];
        final second = photos[1];
        final scoreGap =
            (_supportingCombinedScore(first) - _supportingCombinedScore(second))
                .abs();
        final firstLandscape = _isLandscapeLike(first.metrics.orientation);
        final secondLandscape = _isLandscapeLike(second.metrics.orientation);
        final firstPortrait =
            first.metrics.orientation == PhotoOrientation.portrait;
        final secondPortrait =
            second.metrics.orientation == PhotoOrientation.portrait;
        final mixedPair =
            (firstLandscape && secondPortrait) ||
            (secondLandscape && firstPortrait);
        if (firstLandscape &&
            secondLandscape &&
            _supportingCombinedScore(first) >= 55 &&
            _supportingCombinedScore(second) >= 55) {
          return TravelBookLayoutVariant.duoStacked;
        }
        if (firstPortrait &&
            secondPortrait &&
            scoreGap <= 14 &&
            _supportingCombinedScore(second) >= 50) {
          return TravelBookLayoutVariant.duoSideBySide;
        }
        if ((mixedPair && scoreGap >= 8 ||
                scoreGap >= TravelBookQualityTuning.asymmetryGap) &&
            _supportingCombinedScore(second) >=
                TravelBookQualityTuning.duoFallbackMinScore) {
          return scoreGap >= 24
              ? TravelBookLayoutVariant.duoAsymmetricStrong
              : TravelBookLayoutVariant.duoAsymmetric;
        }
        return TravelBookLayoutVariant.duoBalanced;
      case TravelBookTemplateId.memoryTrio:
        if (photos.length < 3) {
          return _isLandscapeLike(photos.first.metrics.orientation)
              ? TravelBookLayoutVariant.trioHeroTop
              : TravelBookLayoutVariant.trioHeroLeft;
        }
        final first = photos[0];
        final second = photos[1];
        final third = photos[2];
        final leadGap =
            _supportingCombinedScore(first) - _supportingCombinedScore(second);
        final spread =
            _supportingCombinedScore(first) - _supportingCombinedScore(third);
        if (spread <= 10) {
          return TravelBookLayoutVariant.trioBalanced;
        }
        return first.metrics.orientation == PhotoOrientation.portrait &&
                leadGap >= 8
            ? TravelBookLayoutVariant.trioHeroLeft
            : _isLandscapeLike(first.metrics.orientation) && leadGap >= 8
            ? TravelBookLayoutVariant.trioHeroTop
            : TravelBookLayoutVariant.trioBalanced;
      case TravelBookTemplateId.memoryQuad:
        if (photos.length < 2) return TravelBookLayoutVariant.quadBalanced;
        final topGap =
            _supportingCombinedScore(photos[0]) -
            _supportingCombinedScore(photos[1]);
        final resolutionLead =
            photos[0].qualityMetrics.resolutionScore -
            photos[1].qualityMetrics.resolutionScore;
        final pixelLeadRatio =
            (photos[1].metrics.width * photos[1].metrics.height) == 0
            ? 1.0
            : (photos[0].metrics.width * photos[0].metrics.height) /
                  (photos[1].metrics.width * photos[1].metrics.height);
        final clustered =
            photos.length >= 4 &&
            (_supportingCombinedScore(photos[0]) -
                    _supportingCombinedScore(photos[3])) <=
                12;
        if (photos.length >= 4 &&
            (topGap >= 8 || resolutionLead >= 5 || pixelLeadRatio >= 2.0)) {
          return TravelBookLayoutVariant.quadHeroPlus3;
        }
        if (photos.length >= 4 &&
            clustered &&
            photos.any(
              (photo) => photo.metrics.orientation == PhotoOrientation.portrait,
            )) {
          return TravelBookLayoutVariant.quadDense;
        }
        return TravelBookLayoutVariant.quadBalanced;
      default:
        return null;
    }
  }

  TravelBookLayoutVariant? _pickSinglePhotoLayoutVariant({
    required TravelBookTemplateId templateId,
    required _ResolvedPhoto photo,
    required EditorialTextAssessment editorial,
    required bool forceHero,
    TravelBookPageRole? roleHint,
  }) {
    if (templateId != TravelBookTemplateId.memoryHeroCaption) {
      return null;
    }
    if (roleHint == TravelBookPageRole.chapterStory && !editorial.weakNote) {
      return TravelBookLayoutVariant.heroCaptionEditorial;
    }
    if (roleHint == TravelBookPageRole.chapterTransition) {
      return TravelBookLayoutVariant.heroCaptionCompact;
    }
    if (editorial.prefersMinimalCaption ||
        editorial.weakNote ||
        editorial.noteStrength < 44) {
      return TravelBookLayoutVariant.heroCaptionCompact;
    }
    if ((forceHero && editorial.noteStrength >= 60) ||
        editorial.noteStrength >= 72 ||
        _heroCombinedScore(photo) >= 78) {
      return TravelBookLayoutVariant.heroCaptionEditorial;
    }
    return TravelBookLayoutVariant.heroCaptionCompact;
  }

  TravelBookTemplateId _applyRoleTemplatePreference({
    required TravelBookTemplateId templateId,
    required TravelBookPageRole? roleHint,
    required EditorialTextAssessment editorial,
    required List<_ResolvedPhoto> photos,
  }) {
    if (roleHint == null || photos.length != 1) {
      return templateId;
    }
    if (templateId == TravelBookTemplateId.memoryFullBleed &&
        (roleHint == TravelBookPageRole.chapterStory ||
            roleHint == TravelBookPageRole.chapterTransition ||
            (roleHint == TravelBookPageRole.chapterSupport &&
                editorial.weakNote))) {
      return TravelBookTemplateId.memoryHeroCaption;
    }
    return templateId;
  }

  List<_ResolvedPhoto> _orderPhotosForLayout({
    required List<_ResolvedPhoto> photos,
    required TravelBookTemplateId templateId,
    required TravelBookLayoutVariant? layoutVariant,
  }) {
    final ordered = _sortPhotos(
      photos,
      _compareResolvedPhotosBySupportingPriority,
    );
    if (templateId == TravelBookTemplateId.memoryDuo &&
        layoutVariant == TravelBookLayoutVariant.duoBalanced &&
        ordered.length >= 2) {
      final first = ordered[0];
      final second = ordered[1];
      final firstLandscape = _isLandscapeLike(first.metrics.orientation);
      final secondPortrait =
          second.metrics.orientation == PhotoOrientation.portrait;
      if (firstLandscape && secondPortrait) {
        return [second, first];
      }
    }
    return ordered;
  }

  bool _isLandscapeLike(PhotoOrientation orientation) {
    return orientation == PhotoOrientation.landscape ||
        orientation == PhotoOrientation.panorama;
  }

  String? _pageRhythmKey(GeneratedTravelBookPage page) {
    switch (page.spec.templateId) {
      case TravelBookTemplateId.memoryHeroCaption:
        return page.spec.layoutVariant?.name ??
            TravelBookLayoutVariant.heroCaptionCompact.name;
      case TravelBookTemplateId.memoryDuo:
      case TravelBookTemplateId.memoryTrio:
      case TravelBookTemplateId.memoryQuad:
      case TravelBookTemplateId.sectionDividerCity:
        return page.spec.layoutVariant?.name ?? page.spec.templateId.name;
      default:
        return null;
    }
  }

  GeneratedTravelBookPage? _alternateRhythmPage(GeneratedTravelBookPage page) {
    final current = page.spec.layoutVariant;
    final alternate = switch (current) {
      TravelBookLayoutVariant.heroCaptionCompact =>
        TravelBookLayoutVariant.heroCaptionEditorial,
      TravelBookLayoutVariant.heroCaptionEditorial =>
        TravelBookLayoutVariant.heroCaptionCompact,
      TravelBookLayoutVariant.duoStacked =>
        TravelBookLayoutVariant.duoAsymmetric,
      TravelBookLayoutVariant.duoSideBySide =>
        TravelBookLayoutVariant.duoAsymmetric,
      TravelBookLayoutVariant.duoAsymmetric =>
        TravelBookLayoutVariant.duoBalanced,
      TravelBookLayoutVariant.trioHeroTop =>
        TravelBookLayoutVariant.trioBalanced,
      TravelBookLayoutVariant.trioHeroLeft =>
        TravelBookLayoutVariant.trioBalanced,
      TravelBookLayoutVariant.trioBalanced =>
        TravelBookLayoutVariant.trioHeroTop,
      TravelBookLayoutVariant.quadBalanced => TravelBookLayoutVariant.quadDense,
      TravelBookLayoutVariant.quadDense => TravelBookLayoutVariant.quadBalanced,
      TravelBookLayoutVariant.quadHeroTop =>
        TravelBookLayoutVariant.quadBalanced,
      TravelBookLayoutVariant.quadHeroPlus3 =>
        TravelBookLayoutVariant.quadBalanced,
      TravelBookLayoutVariant.sectionPhotoHeavy =>
        TravelBookLayoutVariant.sectionSummaryHeavy,
      TravelBookLayoutVariant.sectionSummaryHeavy =>
        TravelBookLayoutVariant.sectionPhotoHeavy,
      _ => null,
    };
    if (alternate == null) {
      return null;
    }
    return GeneratedTravelBookPage(
      memoryId: page.memoryId,
      isManual: page.isManual,
      spec: TravelBookPageSpec(
        pageKind: page.spec.pageKind,
        templateId: page.spec.templateId,
        layoutVariant: alternate,
        blocks: page.spec.blocks,
      ),
    );
  }

  List<TravelBookBlockSpec> _buildPhotoBlocks(
    List<_ResolvedPhoto> photos,
    TravelBookTemplateId templateId,
  ) {
    if (templateId == TravelBookTemplateId.memoryQuad ||
        templateId == TravelBookTemplateId.memoryTrio) {
      return [
        PhotoGridBlock(
          photos: [
            for (var index = 0; index < photos.length; index++)
              _photoBlock(photos[index], slot: index),
          ],
        ),
      ];
    }

    return [
      for (var index = 0; index < photos.length; index++)
        _photoBlock(photos[index], slot: index),
    ];
  }

  PhotoBlock _photoBlock(_ResolvedPhoto photo, {required int slot}) {
    return PhotoBlock(
      slot: slot,
      photoId: photo.source.id,
      localPath: photo.source.localPath,
      thumbnailPath: photo.source.thumbnailPath,
      width: photo.metrics.width,
      height: photo.metrics.height,
      aspectRatio: photo.metrics.aspectRatio,
      dominantColorHex: photo.metrics.dominantColorHex,
    );
  }

  BackgroundBlock _coverBackground(TravelBookThemePack theme) {
    return BackgroundBlock(
      colorHex: theme.colors.coverBackground,
      gradientEndHex: theme.backgroundTreatment == 'alternating'
          ? theme.colors.surface
          : null,
      textureAsset: theme.backgroundTreatment == 'paper_texture'
          ? 'paper_texture'
          : null,
    );
  }

  BackgroundBlock _contentBackground(TravelBookThemePack theme) {
    return BackgroundBlock(
      colorHex: theme.colors.background,
      gradientEndHex: theme.backgroundTreatment == 'alternating'
          ? theme.colors.surface
          : null,
      textureAsset: theme.backgroundTreatment == 'paper_texture'
          ? 'paper_texture'
          : null,
    );
  }

  _ResolvedPhoto? _selectCoverPhoto({
    required String? coverPhotoId,
    required List<SourceMemory> memories,
    required Map<String, _ResolvedPhoto> resolvedPhotosById,
  }) {
    if (coverPhotoId != null && resolvedPhotosById.containsKey(coverPhotoId)) {
      return resolvedPhotosById[coverPhotoId];
    }

    for (final memory in memories) {
      final candidates = resolvedPhotosById.values
          .where((photo) => photo.source.memoryId == memory.id)
          .toList(growable: false);
      if (candidates.isNotEmpty) {
        return _sortPhotos(
          candidates,
          _compareResolvedPhotosByHeroPriority,
        ).first;
      }
    }

    return null;
  }

  bool _shouldIncludeIntro({
    required List<SourceMemory> memories,
    required List<_Chapter> chapters,
  }) {
    return memories.length >= 3 || chapters.length >= 2;
  }

  bool _shouldIncludeMapPage({
    required TripDensityProfile densityProfile,
    required List<SourceMemory> memories,
    required int chapterCount,
  }) {
    final dayCount = memories.isEmpty
        ? 0
        : memories.last.date.difference(memories.first.date).inDays + 1;
    return densityProfile != TripDensityProfile.small &&
        memories.length >= 4 &&
        chapterCount >= 2 &&
        dayCount >= 2;
  }

  TripDensityProfile _pickTripDensityProfile({
    required List<SourceMemory> memories,
    required int totalPhotos,
  }) {
    if (memories.length <= 4 || totalPhotos <= 12) {
      return TripDensityProfile.small;
    }
    if (memories.length <= 10) {
      return TripDensityProfile.medium;
    }
    return TripDensityProfile.large;
  }

  List<TravelBookChapterPlannerInput> _buildChapterPlannerInputs({
    required List<_Chapter> chapters,
    required TripDensityProfile densityProfile,
    required Map<String, EditorialTextAssessment> editorialByMemory,
  }) {
    final inputs = <TravelBookChapterPlannerInput>[];
    for (var chapterIndex = 0; chapterIndex < chapters.length; chapterIndex++) {
      final chapter = chapters[chapterIndex];
      inputs.add(
        TravelBookChapterPlannerInput(
          chapterKey: _plannerChapterKey(chapter, chapterIndex),
          chapterIndex: chapterIndex,
          totalChapters: chapters.length,
          chapterName: chapter.chapterName,
          countryName: chapter.countryName,
          startDate: chapter.startDate,
          endDate: chapter.endDate,
          memories: chapter.memories,
          heroMemoryId: chapter.heroMemory.id,
          heroPhotoId: chapter.heroPhoto?.source.id,
          totalPhotos: chapter.totalPhotos,
          photoCountByMemory: {
            for (final memory in chapter.memories)
              memory.id: chapter.photosByMemory[memory.id]?.length ?? 0,
          },
          averageNoteStrength: _averageChapterNoteStrength(
            chapter,
            editorialByMemory,
          ),
          peakPhotoScore: chapter.heroPhoto == null
              ? 0
              : _heroCombinedScore(chapter.heroPhoto!),
          densityProfile: densityProfile,
        ),
      );
    }
    return inputs;
  }

  List<GeneratedTravelBookPage> _buildContentPagesFromV3Plan({
    required List<_Chapter> chapters,
    required TravelBookBookPlan bookPlan,
    required TravelBookThemePack theme,
    required _GeneratorStrings strings,
    required List<TravelBookGenerationWarning> warnings,
    required String localeTag,
    required Map<String, EditorialTextAssessment> editorialByMemory,
    required TripDensityProfile densityProfile,
    required TravelBookLayoutQualityService layoutQualityService,
    required TravelBookEditorialFilterService editorialService,
    required TravelBookTextTreatmentService textTreatmentService,
    required Map<String, TravelBookPageDecision> pageDecisions,
  }) {
    final chapterPlanByKey = {
      for (final chapter in bookPlan.chapters)
        chapter.input.chapterKey: chapter,
    };
    final pages = <GeneratedTravelBookPage>[];

    for (var chapterIndex = 0; chapterIndex < chapters.length; chapterIndex++) {
      final chapter = chapters[chapterIndex];
      final chapterKey = _plannerChapterKey(chapter, chapterIndex);
      final chapterPlan = chapterPlanByKey[chapterKey];
      if (chapterPlan == null) {
        continue;
      }

      final chapterStory = chapterPlan.storyDecision;
      final inlineHeader =
          chapterStory.entryMode == TravelBookChapterEntryMode.inline
          ? _buildInlineChapterHeaderForPlan(
              chapter: chapter,
              localeTag: localeTag,
              editorialService: editorialService,
              storyDecision: chapterStory,
            )
          : null;

      if (kDebugMode) {
        debugPrint(
          '[TravelBook][V3] chapter=${chapter.chapterName} '
          'style=${chapterStory.style.name} '
          'entry=${chapterStory.entryMode.name} '
          'peak=${chapterStory.peakMemoryId}',
        );
      }

      if (chapterStory.entryMode == TravelBookChapterEntryMode.separate) {
        pages.add(
          _buildChapterOpenerPage(
            chapter: chapter,
            chapterIndex: chapterIndex,
            theme: theme,
            localeTag: localeTag,
            editorialService: editorialService,
            layoutVariant: chapterStory.openerVariant,
          ),
        );
      }

      for (
        var memoryIndex = 0;
        memoryIndex < chapter.memories.length;
        memoryIndex++
      ) {
        final memory = chapter.memories[memoryIndex];
        final memoryPlan = chapterPlan.memoryPlans.firstWhere(
          (plan) => plan.memoryId == memory.id,
        );
        final pageDecision = pageDecisions[memory.id];
        if (pageDecision == null) {
          continue;
        }
        final adjustedEditorial = textTreatmentService.applyTreatment(
          base: editorialByMemory[memory.id]!,
          treatment: memoryPlan.textTreatment,
        );
        final photosById = {
          for (final photo in chapter.photosByMemory[memory.id] ?? const [])
            photo.source.id: photo,
        };
        final orderedPhotos = [
          for (final photoId in pageDecision.selectedPhotoIds)
            if (photosById.containsKey(photoId)) photosById[photoId]!,
        ].cast<_ResolvedPhoto>();
        final includeNote =
            memoryPlan.textTreatment.bodyEligible &&
            !adjustedEditorial.weakNote &&
            pageDecision.textMode != TravelBookTextMode.minimal;
        pages.add(
          _buildGeneratedMemoryPage(
            memory: memory,
            theme: theme,
            localeTag: localeTag,
            editorial: adjustedEditorial,
            photos: orderedPhotos,
            templateId: pageDecision.templateId,
            totalPages: 1,
            pageOrdinal: 1,
            includeNote: includeNote,
            layoutVariant: pageDecision.layoutVariant,
            chapterHeader: memoryIndex == 0 ? inlineHeader : null,
          ),
        );
      }
    }

    return pages;
  }

  _V3DecisionBundle _buildV3PageDecisions({
    required List<_Chapter> chapters,
    required TravelBookBookPlan bookPlan,
    required Map<String, EditorialTextAssessment> editorialByMemory,
    required TravelBookVariantOrchestrationService variantOrchestrationService,
    required TravelBookLayoutQualityService layoutQualityService,
  }) {
    final chapterPlanByKey = {
      for (final chapter in bookPlan.chapters)
        chapter.input.chapterKey: chapter,
    };
    final decisions = <String, TravelBookPageDecision>{};
    for (var chapterIndex = 0; chapterIndex < chapters.length; chapterIndex++) {
      final chapter = chapters[chapterIndex];
      final chapterKey = _plannerChapterKey(chapter, chapterIndex);
      final chapterPlan = chapterPlanByKey[chapterKey];
      if (chapterPlan == null) {
        continue;
      }
      for (final memoryPlan in chapterPlan.memoryPlans) {
        final photos = chapter.photosByMemory[memoryPlan.memoryId] ?? const [];
        decisions[memoryPlan.memoryId] = _buildV3PageDecision(
          chapterKey: chapterKey,
          memoryPlan: memoryPlan,
          photos: photos,
          editorial: editorialByMemory[memoryPlan.memoryId]!,
          variantOrchestrationService: variantOrchestrationService,
          layoutQualityService: layoutQualityService,
        );
      }
    }
    final rebalancedDecisions = _rebalanceV3DecisionRhythm(
      outline: bookPlan.pageOutline,
      pageDecisions: decisions,
    );
    return _V3DecisionBundle(
      pageDecisions: rebalancedDecisions,
      plannerChecks: _buildV3PlannerChecks(
        bookPlan: bookPlan,
        pageDecisions: rebalancedDecisions,
      ),
    );
  }

  TravelBookPageDecision _buildV3PageDecision({
    required String chapterKey,
    required TravelBookMemoryPlan memoryPlan,
    required List<_ResolvedPhoto> photos,
    required EditorialTextAssessment editorial,
    required TravelBookVariantOrchestrationService variantOrchestrationService,
    required TravelBookLayoutQualityService layoutQualityService,
  }) {
    final photoCandidates = [
      for (final photo in photos)
        TravelBookPhotoCandidate(
          photoId: photo.source.id,
          orientation: photo.metrics.orientation,
          heroScore: _heroCombinedScore(photo),
          supportingScore: _supportingCombinedScore(photo),
          qualityScore: photo.qualityMetrics.finalScore,
          relevanceScore: photo.relevanceMetrics.finalScore,
          lowContext: _isLowContextPhoto(photo),
        ),
    ];
    var decision = variantOrchestrationService.orchestrate(
      chapterKey: chapterKey,
      memoryPlan: memoryPlan,
      photoCandidates: photoCandidates,
    );
    decision = _applyLayoutQualityFallback(
      decision: decision,
      photos: photos,
      editorial: editorial,
      textTreatment: memoryPlan.textTreatment,
      layoutQualityService: layoutQualityService,
    );
    return decision;
  }

  TravelBookPageDecision _applyLayoutQualityFallback({
    required TravelBookPageDecision decision,
    required List<_ResolvedPhoto> photos,
    required EditorialTextAssessment editorial,
    required TravelBookTextTreatment textTreatment,
    required TravelBookLayoutQualityService layoutQualityService,
  }) {
    final photoById = {for (final photo in photos) photo.source.id: photo};
    final selected = [
      for (final photoId in decision.selectedPhotoIds)
        if (photoById.containsKey(photoId)) photoById[photoId]!,
    ];
    if (selected.isEmpty) {
      return decision;
    }

    final assessment = layoutQualityService.assessMemoryLayout(
      templateId: decision.templateId,
      layoutVariant: decision.layoutVariant,
      photoCount: selected.length,
      primaryScore: selected.isEmpty
          ? 0
          : (selected.length == 1
                ? _heroCombinedScore(selected.first)
                : _supportingCombinedScore(selected.first)),
      secondaryScore: selected.length > 1
          ? _supportingCombinedScore(selected[1])
          : 0,
      titleStrength: editorial.titleStrength,
      noteStrength: editorial.noteStrength,
      weakTitle: editorial.weakTitle,
      weakNote: editorial.weakNote,
    );
    if (!assessment.failed) {
      return decision.copyWith(
        reasonTrail: [
          ...decision.reasonTrail,
          TravelBookDecisionReason(
            stage: TravelBookDecisionStage.layoutFallback,
            ruleId: 'layout_ok',
            before: decision.templateId.name,
            after: decision.templateId.name,
            details:
                'Layout quality guard accepted ${decision.templateId.name} with ${decision.layoutVariant?.name ?? 'legacy'} behavior.',
          ),
        ],
      );
    }

    TravelBookTemplateId templateId = decision.templateId;
    TravelBookLayoutVariant? layoutVariant = decision.layoutVariant;
    var family = decision.family;
    var selectedIds = decision.selectedPhotoIds;
    if (assessment.reason == 'hero_caption_empty_panel') {
      templateId = textTreatment.suppressesHero
          ? TravelBookTemplateId.memoryHeroCaption
          : TravelBookTemplateId.memoryFullBleed;
      layoutVariant = templateId == TravelBookTemplateId.memoryHeroCaption
          ? TravelBookLayoutVariant.heroCaptionCompact
          : null;
      family = TravelBookPageFamily.single;
      selectedIds = [decision.selectedPhotoIds.first];
    } else if (assessment.reason == 'duo_secondary_too_weak' ||
        assessment.reason == 'duo_asymmetric_underfilled') {
      templateId = TravelBookTemplateId.memoryHeroCaption;
      layoutVariant =
          textTreatment.promotesStoryLayout && textTreatment.bodyEligible
          ? TravelBookLayoutVariant.heroCaptionStory
          : TravelBookLayoutVariant.heroCaptionCompact;
      family = TravelBookPageFamily.single;
      selectedIds = [decision.selectedPhotoIds.first];
    } else if (assessment.reason == 'weak_trio_third_photo') {
      templateId = TravelBookTemplateId.memoryDuo;
      layoutVariant = TravelBookLayoutVariant.duoBalanced;
      family = TravelBookPageFamily.duo;
      selectedIds = decision.selectedPhotoIds.take(2).toList(growable: false);
    } else if (assessment.reason == 'weak_quad_fourth_photo') {
      templateId = TravelBookTemplateId.memoryTrio;
      layoutVariant = TravelBookLayoutVariant.trioBalanced;
      family = TravelBookPageFamily.trio;
      selectedIds = decision.selectedPhotoIds.take(3).toList(growable: false);
    }
    return decision.copyWith(
      family: family,
      templateId: templateId,
      layoutVariant: layoutVariant,
      clearLayoutVariant: templateId == TravelBookTemplateId.memoryFullBleed,
      selectedPhotoIds: selectedIds,
      reasonTrail: [
        ...decision.reasonTrail,
        TravelBookDecisionReason(
          stage: TravelBookDecisionStage.layoutFallback,
          ruleId: assessment.reason,
          before:
              '${decision.templateId.name}:${decision.layoutVariant?.name ?? 'legacy'}',
          after: '$templateId:${layoutVariant?.name ?? 'legacy'}',
          details:
              'Layout quality guard adjusted the page to avoid an underfilled or failed composition.',
        ),
      ],
    );
  }

  List<TravelBookPlannedPage> _applyDecisionsToPageOutline({
    required List<TravelBookPlannedPage> outline,
    required Map<String, TravelBookPageDecision> pageDecisions,
  }) {
    return _annotateOutlineWithDecisions(
      outline: outline,
      pageDecisions: pageDecisions,
    );
  }

  List<TravelBookPlannerCheck> _buildV3PlannerChecks({
    required TravelBookBookPlan bookPlan,
    required Map<String, TravelBookPageDecision> pageDecisions,
  }) {
    final outlinedPages = _annotateOutlineWithDecisions(
      outline: bookPlan.pageOutline,
      pageDecisions: pageDecisions,
    );
    final nonStructuralRoles = outlinedPages
        .where(
          (page) =>
              page.role == TravelBookPageRole.chapterEntry ||
              page.role == TravelBookPageRole.chapterInlineEntry ||
              page.role == TravelBookPageRole.chapterPeak ||
              page.role == TravelBookPageRole.chapterSupport ||
              page.role == TravelBookPageRole.chapterStory ||
              page.role == TravelBookPageRole.chapterTransition,
        )
        .map((page) => page.role.name)
        .toSet();
    final entryModes = bookPlan.chapters
        .map((chapter) => chapter.storyDecision.entryMode.name)
        .toSet();
    final storyDecision = pageDecisions.values.where(
      (decision) =>
          decision.role == TravelBookPageRole.chapterStory &&
          decision.templateId == TravelBookTemplateId.memoryHeroCaption &&
          (decision.layoutVariant ==
                  TravelBookLayoutVariant.heroCaptionEditorial ||
              decision.layoutVariant ==
                  TravelBookLayoutVariant.heroCaptionStory),
    );
    final repeatedRhythm = _hasRepeatedRhythm(outlinedPages);
    final familyLocked = pageDecisions.values.every((decision) {
      if (decision.selectedPhotoIds.length >= 4) {
        return decision.family != TravelBookPageFamily.single;
      }
      if (decision.selectedPhotoIds.length == 3) {
        return decision.family != TravelBookPageFamily.single;
      }
      if (decision.selectedPhotoIds.length == 2) {
        return decision.family != TravelBookPageFamily.single;
      }
      return true;
    });
    return [
      TravelBookPlannerCheck(
        id: 'role_diversity_exists',
        resolved: nonStructuralRoles.length >= 4,
        details:
            'Found ${nonStructuralRoles.length} distinct non-structural roles.',
      ),
      TravelBookPlannerCheck(
        id: 'entry_style_diversity_exists',
        resolved:
            entryModes.contains('inline') &&
            (entryModes.contains('separate') || entryModes.contains('none')),
        details: 'Entry modes observed: ${entryModes.join(', ')}',
      ),
      TravelBookPlannerCheck(
        id: 'story_led_editorial_output',
        resolved: storyDecision.isNotEmpty,
        details:
            'Story-led editorial memory pages found: ${storyDecision.length}.',
      ),
      TravelBookPlannerCheck(
        id: 'same_chapter_type_not_same_sequence',
        resolved: _hasChapterSequenceDiversity(bookPlan),
        details:
            'Compared role sequences across chapters with matching styles.',
      ),
      TravelBookPlannerCheck(
        id: 'sequence_repetition_reduced',
        resolved: !repeatedRhythm,
        details: repeatedRhythm
            ? 'Found a repeated three-page rhythm streak.'
            : 'No repeated three-page rhythm streak found.',
      ),
      TravelBookPlannerCheck(
        id: 'family_lock_preserved_in_v3',
        resolved: familyLocked,
        details: familyLocked
            ? 'Multi-photo pages stayed inside non-single families.'
            : 'At least one multi-photo decision collapsed to single unexpectedly.',
      ),
    ];
  }

  List<TravelBookPlannedPage> _annotateOutlineWithDecisions({
    required List<TravelBookPlannedPage> outline,
    required Map<String, TravelBookPageDecision> pageDecisions,
  }) {
    return [
      for (final page in outline)
        if (page.memoryId != null && pageDecisions.containsKey(page.memoryId))
          page.copyWith(
            family: pageDecisions[page.memoryId]!.family,
            layoutVariant: pageDecisions[page.memoryId]!.layoutVariant,
            visualWeight: pageDecisions[page.memoryId]!.visualWeight,
            textMode: pageDecisions[page.memoryId]!.textMode,
            reasonTrail: pageDecisions[page.memoryId]!.reasonTrail,
            debugLabel: pageDecisions[page.memoryId]!.debugLabel,
          )
        else
          page,
    ];
  }

  bool _hasRepeatedRhythm(List<TravelBookPlannedPage> pages) {
    var streak = 1;
    String? previousKey;
    for (final page in pages.where((page) => page.memoryId != null)) {
      final currentKey =
          '${page.family?.name ?? 'none'}:${page.layoutVariant?.name ?? 'legacy'}';
      if (currentKey == previousKey) {
        streak += 1;
      } else {
        streak = 1;
      }
      previousKey = currentKey;
      if (streak >= 3) {
        return true;
      }
    }
    return false;
  }

  Map<String, TravelBookPageDecision> _rebalanceV3DecisionRhythm({
    required List<TravelBookPlannedPage> outline,
    required Map<String, TravelBookPageDecision> pageDecisions,
  }) {
    final adjusted = <String, TravelBookPageDecision>{...pageDecisions};
    String? previousKey;
    String? previousPreviousKey;
    var captionHeavyStreak = 0;
    for (final page in outline.where((page) => page.memoryId != null)) {
      final memoryId = page.memoryId!;
      final decision = adjusted[memoryId];
      if (decision == null) {
        continue;
      }
      var currentDecision = decision;
      final currentKey =
          '${currentDecision.family.name}:${currentDecision.layoutVariant?.name ?? 'legacy'}';
      if (currentKey == previousKey && currentKey == previousPreviousKey) {
        currentDecision = _alternateV3DecisionVariant(currentDecision);
        adjusted[memoryId] = currentDecision;
      }
      if (_isCaptionHeavyDecision(currentDecision)) {
        captionHeavyStreak += 1;
      } else {
        captionHeavyStreak = 0;
      }
      if (captionHeavyStreak >= 3 &&
          currentDecision.role != TravelBookPageRole.chapterPeak) {
        currentDecision = _softenCaptionHeavyDecision(currentDecision);
        adjusted[memoryId] = currentDecision;
        captionHeavyStreak = _isCaptionHeavyDecision(currentDecision) ? 1 : 0;
      }
      previousPreviousKey = previousKey;
      final committed = adjusted[memoryId]!;
      previousKey =
          '${committed.family.name}:${committed.layoutVariant?.name ?? 'legacy'}';
    }
    return adjusted;
  }

  TravelBookPageDecision _alternateV3DecisionVariant(
    TravelBookPageDecision decision,
  ) {
    final alternate = switch (decision.layoutVariant) {
      TravelBookLayoutVariant.heroCaptionEditorial =>
        TravelBookLayoutVariant.heroCaptionStory,
      TravelBookLayoutVariant.heroCaptionStory =>
        TravelBookLayoutVariant.heroCaptionCompact,
      TravelBookLayoutVariant.heroCaptionCompact =>
        TravelBookLayoutVariant.heroCaptionEditorial,
      TravelBookLayoutVariant.duoStacked =>
        TravelBookLayoutVariant.duoAsymmetric,
      TravelBookLayoutVariant.duoSideBySide =>
        TravelBookLayoutVariant.duoPhotoCaption,
      TravelBookLayoutVariant.duoPhotoCaption =>
        TravelBookLayoutVariant.duoBalanced,
      TravelBookLayoutVariant.duoBalanced =>
        TravelBookLayoutVariant.duoAsymmetric,
      TravelBookLayoutVariant.duoAsymmetric =>
        TravelBookLayoutVariant.duoSideBySide,
      TravelBookLayoutVariant.trioHeroTop =>
        TravelBookLayoutVariant.trioBalanced,
      TravelBookLayoutVariant.trioHeroLeft =>
        TravelBookLayoutVariant.trioTextAssist,
      TravelBookLayoutVariant.trioBalanced =>
        TravelBookLayoutVariant.trioHeroTop,
      TravelBookLayoutVariant.trioTextAssist =>
        TravelBookLayoutVariant.trioBalanced,
      TravelBookLayoutVariant.quadHeroPlus3 =>
        TravelBookLayoutVariant.quadBalanced,
      TravelBookLayoutVariant.quadBalanced => TravelBookLayoutVariant.quadDense,
      TravelBookLayoutVariant.quadDense => TravelBookLayoutVariant.quadCurated,
      TravelBookLayoutVariant.quadCurated =>
        TravelBookLayoutVariant.quadBalanced,
      _ => decision.layoutVariant,
    };
    if (alternate == decision.layoutVariant) {
      return decision;
    }
    return decision.copyWith(
      layoutVariant: alternate,
      reasonTrail: [
        ...decision.reasonTrail,
        TravelBookDecisionReason(
          stage: TravelBookDecisionStage.textOverride,
          ruleId: 'sequence_variant_alternate',
          before: decision.layoutVariant?.name ?? 'legacy',
          after: alternate?.name ?? 'legacy',
          details:
              'V3 sequence rhythm alternated the variant to avoid a three-page repeated pattern.',
        ),
      ],
    );
  }

  TravelBookPageDecision _softenCaptionHeavyDecision(
    TravelBookPageDecision decision,
  ) {
    final softenedVariant = switch (decision.layoutVariant) {
      TravelBookLayoutVariant.heroCaptionStory =>
        TravelBookLayoutVariant.heroCaptionCompact,
      TravelBookLayoutVariant.heroCaptionEditorial =>
        TravelBookLayoutVariant.heroCaptionCompact,
      TravelBookLayoutVariant.duoPhotoCaption =>
        TravelBookLayoutVariant.duoBalanced,
      TravelBookLayoutVariant.trioTextAssist =>
        TravelBookLayoutVariant.trioBalanced,
      TravelBookLayoutVariant.quadCurated => TravelBookLayoutVariant.quadDense,
      _ => decision.layoutVariant,
    };
    if (softenedVariant == decision.layoutVariant) {
      return decision;
    }
    return decision.copyWith(
      layoutVariant: softenedVariant,
      reasonTrail: [
        ...decision.reasonTrail,
        TravelBookDecisionReason(
          stage: TravelBookDecisionStage.textOverride,
          ruleId: 'sequence_caption_relief',
          before: decision.layoutVariant?.name ?? 'legacy',
          after: softenedVariant?.name ?? 'legacy',
          details:
              'V3 polish softened a caption-heavy streak by choosing a calmer within-family variant.',
        ),
      ],
    );
  }

  bool _isCaptionHeavyDecision(TravelBookPageDecision decision) {
    return switch (decision.layoutVariant) {
      TravelBookLayoutVariant.heroCaptionEditorial => true,
      TravelBookLayoutVariant.heroCaptionStory => true,
      TravelBookLayoutVariant.duoPhotoCaption => true,
      TravelBookLayoutVariant.trioTextAssist => true,
      TravelBookLayoutVariant.quadCurated => true,
      _ => false,
    };
  }

  bool _hasChapterSequenceDiversity(TravelBookBookPlan bookPlan) {
    final sequencesByStyle = <TravelBookChapterStyle, Set<String>>{};
    for (final chapter in bookPlan.chapters) {
      final sequence = chapter.memoryPlans
          .map((plan) => plan.primaryRole.name)
          .join('>');
      sequencesByStyle
          .putIfAbsent(chapter.storyDecision.style, () => <String>{})
          .add(sequence);
    }
    return sequencesByStyle.values.any((sequences) => sequences.length >= 2);
  }

  _InlineChapterHeader _buildInlineChapterHeaderForPlan({
    required _Chapter chapter,
    required String localeTag,
    required TravelBookEditorialFilterService editorialService,
    required TravelBookChapterStoryDecision storyDecision,
  }) {
    final mode =
        storyDecision.style == TravelBookChapterStyle.storyLed ||
            storyDecision.style == TravelBookChapterStyle.reflective
        ? _InlineChapterHeaderMode.summary
        : _InlineChapterHeaderMode.compact;
    return _buildInlineChapterHeader(
      chapter: chapter,
      localeTag: localeTag,
      editorialService: editorialService,
      mode: mode,
    );
  }

  String _plannerChapterKey(_Chapter chapter, int chapterIndex) {
    return '${chapter.chapterName}:${chapter.startDate.millisecondsSinceEpoch}:$chapterIndex';
  }

  _ChapterPresentation _pickChapterPresentation({
    required _Chapter chapter,
    required int chapterIndex,
    required int totalChapters,
    required TripDensityProfile densityProfile,
    required Map<String, EditorialTextAssessment> editorialByMemory,
    required String localeTag,
    required TravelBookEditorialFilterService editorialService,
  }) {
    final openerScore = chapter.heroPhoto == null
        ? 0.0
        : _heroCombinedScore(chapter.heroPhoto!);
    final averageNoteStrength = _averageChapterNoteStrength(
      chapter,
      editorialByMemory,
    );
    final richChapter =
        chapter.memories.length >= 4 || chapter.totalPhotos >= 6;
    final strongSummary = averageNoteStrength >= 58;

    switch (densityProfile) {
      case TripDensityProfile.small:
        if (totalChapters <= 1) {
          return const _ChapterPresentation.none();
        }
        if (chapterIndex == 0 || strongSummary) {
          return _ChapterPresentation.inline(
            _buildInlineChapterHeader(
              chapter: chapter,
              localeTag: localeTag,
              editorialService: editorialService,
              mode: chapterIndex.isEven
                  ? _InlineChapterHeaderMode.summary
                  : _InlineChapterHeaderMode.compact,
            ),
            debugLabel: chapterIndex.isEven
                ? 'inline_summary'
                : 'inline_compact',
          );
        }
        return chapterIndex.isOdd
            ? const _ChapterPresentation.none(debugLabel: 'compact_transition')
            : _ChapterPresentation.inline(
                _buildInlineChapterHeader(
                  chapter: chapter,
                  localeTag: localeTag,
                  editorialService: editorialService,
                  mode: _InlineChapterHeaderMode.compact,
                ),
                debugLabel: 'inline_compact',
              );
      case TripDensityProfile.medium:
        if (richChapter && openerScore >= 74) {
          final openerVariant = strongSummary && chapterIndex.isOdd
              ? TravelBookLayoutVariant.sectionSummaryHeavy
              : TravelBookLayoutVariant.sectionPhotoHeavy;
          return _ChapterPresentation.separate(
            openerVariant,
            debugLabel:
                openerVariant == TravelBookLayoutVariant.sectionSummaryHeavy
                ? 'separate_summary'
                : 'separate_photo',
          );
        }
        if (strongSummary) {
          final mode = chapterIndex.isEven
              ? _InlineChapterHeaderMode.summary
              : _InlineChapterHeaderMode.compact;
          return _ChapterPresentation.inline(
            _buildInlineChapterHeader(
              chapter: chapter,
              localeTag: localeTag,
              editorialService: editorialService,
              mode: mode,
            ),
            debugLabel: mode == _InlineChapterHeaderMode.summary
                ? 'inline_summary'
                : 'inline_compact',
          );
        }
        return chapterIndex.isOdd
            ? const _ChapterPresentation.none(debugLabel: 'compact_transition')
            : _ChapterPresentation.inline(
                _buildInlineChapterHeader(
                  chapter: chapter,
                  localeTag: localeTag,
                  editorialService: editorialService,
                  mode: _InlineChapterHeaderMode.compact,
                ),
                debugLabel: 'inline_compact',
              );
      case TripDensityProfile.large:
        if (richChapter && openerScore >= 68) {
          final openerVariant = chapterIndex % 3 == 1 || strongSummary
              ? TravelBookLayoutVariant.sectionSummaryHeavy
              : TravelBookLayoutVariant.sectionPhotoHeavy;
          return _ChapterPresentation.separate(
            openerVariant,
            debugLabel:
                openerVariant == TravelBookLayoutVariant.sectionSummaryHeavy
                ? 'separate_summary'
                : 'separate_photo',
          );
        }
        if (strongSummary || chapter.totalPhotos >= 4) {
          final mode = chapterIndex.isEven
              ? _InlineChapterHeaderMode.summary
              : _InlineChapterHeaderMode.compact;
          return _ChapterPresentation.inline(
            _buildInlineChapterHeader(
              chapter: chapter,
              localeTag: localeTag,
              editorialService: editorialService,
              mode: mode,
            ),
            debugLabel: mode == _InlineChapterHeaderMode.summary
                ? 'inline_summary'
                : 'inline_compact',
          );
        }
        return chapterIndex % 3 == 2
            ? const _ChapterPresentation.none(debugLabel: 'compact_transition')
            : _ChapterPresentation.inline(
                _buildInlineChapterHeader(
                  chapter: chapter,
                  localeTag: localeTag,
                  editorialService: editorialService,
                  mode: _InlineChapterHeaderMode.compact,
                ),
                debugLabel: 'inline_compact',
              );
    }
  }

  double _averageChapterNoteStrength(
    _Chapter chapter,
    Map<String, EditorialTextAssessment> editorialByMemory,
  ) {
    if (chapter.memories.isEmpty) return 0;
    final total = chapter.memories.fold<double>(
      0,
      (sum, memory) => sum + (editorialByMemory[memory.id]?.noteStrength ?? 0),
    );
    return total / chapter.memories.length;
  }

  _InlineChapterHeader _buildInlineChapterHeader({
    required _Chapter chapter,
    required String localeTag,
    required TravelBookEditorialFilterService editorialService,
    required _InlineChapterHeaderMode mode,
  }) {
    final summary = editorialService.buildChapterSummary(
      memories: chapter.memories,
      localeTag: localeTag,
    );
    return _InlineChapterHeader(
      title: chapter.chapterName,
      date: _formatDateRange(chapter.startDate, chapter.endDate, localeTag),
      summary: mode == _InlineChapterHeaderMode.summary ? summary : '',
      stats: mode == _InlineChapterHeaderMode.none
          ? ''
          : mode == _InlineChapterHeaderMode.summary
          ? '${chapter.memories.length} memories - ${chapter.totalPhotos} photos'
          : '${chapter.totalPhotos} photos',
    );
  }

  bool _shouldOpenAdditionalMemoryPage({
    required List<_ResolvedPhoto> photos,
    required EditorialTextAssessment editorial,
    required TripDensityProfile densityProfile,
    required bool reserveHeroPage,
  }) {
    if (densityProfile == TripDensityProfile.small) return false;
    if (photos.length < 2) return false;
    final topTwo = _sortPhotos(
      photos,
      _compareResolvedPhotosBySupportingPriority,
    ).take(2).toList(growable: false);
    if (topTwo.length < 2) return false;
    final minSupporting = topTwo.map(_supportingCombinedScore).reduce(math.min);
    final avgSupporting =
        topTwo.map(_supportingCombinedScore).reduce((a, b) => a + b) /
        topTwo.length;
    if (minSupporting < 55) return false;
    if (editorial.noteStrength >= 60 || avgSupporting >= 65) {
      return true;
    }
    return reserveHeroPage ? false : photos.length >= 5 && avgSupporting >= 62;
  }

  _HighlightsPlan? _planHighlightsPage(List<_Chapter> chapters) {
    final selected = <_ResolvedPhoto>[];
    final memoryCount = <String, int>{};
    final chapterCount = <String, int>{};
    final candidates = <({String chapterKey, _ResolvedPhoto photo})>[];
    for (final chapter in chapters) {
      final chapterKey =
          '${chapter.chapterName}:${chapter.startDate.millisecondsSinceEpoch}';
      for (final entry in chapter.photosByMemory.entries) {
        for (final photo in entry.value) {
          candidates.add((chapterKey: chapterKey, photo: photo));
        }
      }
    }
    candidates.sort((a, b) {
      final byScore = _highlightCombinedScore(
        b.photo,
      ).compareTo(_highlightCombinedScore(a.photo));
      if (byScore != 0) return byScore;
      return a.photo.source.createdAt.compareTo(b.photo.source.createdAt);
    });

    for (final candidate in candidates) {
      if (_highlightCombinedScore(candidate.photo) <
          TravelBookQualityTuning.highlightStrictMinScore) {
        continue;
      }
      if ((chapterCount[candidate.chapterKey] ?? 0) >= 2) continue;
      if ((memoryCount[candidate.photo.source.memoryId] ?? 0) >= 1) continue;
      if (selected.any((picked) => _isTooSimilar(candidate.photo, picked))) {
        continue;
      }
      if (_isLowContextPhoto(candidate.photo)) {
        continue;
      }
      selected.add(candidate.photo);
      chapterCount[candidate.chapterKey] =
          (chapterCount[candidate.chapterKey] ?? 0) + 1;
      memoryCount[candidate.photo.source.memoryId] =
          (memoryCount[candidate.photo.source.memoryId] ?? 0) + 1;
      if (selected.length == 6) break;
    }

    if (selected.length < 6) {
      for (final candidate in candidates) {
        if (selected.any(
          (picked) => picked.source.id == candidate.photo.source.id,
        )) {
          continue;
        }
        if (_highlightCombinedScore(candidate.photo) <
            TravelBookQualityTuning.highlightStrictMinScore) {
          continue;
        }
        if (_isLowContextPhoto(candidate.photo)) {
          continue;
        }
        if ((memoryCount[candidate.photo.source.memoryId] ?? 0) >= 1) continue;
        if (selected.any((picked) => _isTooSimilar(candidate.photo, picked))) {
          continue;
        }
        selected.add(candidate.photo);
        memoryCount[candidate.photo.source.memoryId] =
            (memoryCount[candidate.photo.source.memoryId] ?? 0) + 1;
        if (selected.length == 6) break;
      }
    }

    if (selected.length < 3) {
      for (final candidate in candidates) {
        if (selected.any(
          (picked) => picked.source.id == candidate.photo.source.id,
        )) {
          continue;
        }
        if (_isLowContextPhoto(candidate.photo)) {
          continue;
        }
        if (_highlightCombinedScore(candidate.photo) <
            TravelBookQualityTuning.highlightFallbackMinScore) {
          continue;
        }
        selected.add(candidate.photo);
        if (selected.length == 3) break;
      }
    }

    if (selected.length >= 6) {
      return _HighlightsPlan(photos: selected.take(6).toList(growable: false));
    }
    if (selected.length >= 4) {
      return _HighlightsPlan(
        photos: selected.take(4).toList(growable: false),
        layoutVariant: TravelBookLayoutVariant.highlightsFour,
      );
    }
    if (selected.length == 3) {
      return _HighlightsPlan(
        photos: selected.take(3).toList(growable: false),
        layoutVariant: TravelBookLayoutVariant.highlightsThree,
      );
    }
    return const _HighlightsPlan(
      photos: <_ResolvedPhoto>[],
      suppressed: true,
      suppressedReason: 'insufficient_curated_highlights',
    );
  }

  bool _shouldUseClosingStripRecap(List<_Chapter> chapters) {
    final memoryCount = chapters.fold<int>(
      0,
      (sum, chapter) => sum + chapter.memories.length,
    );
    return memoryCount >= 2 && memoryCount <= 4;
  }

  List<_ResolvedPhoto> _planClosingRecapStrip(List<_Chapter> chapters) {
    final candidates =
        <_ResolvedPhoto>[
          for (final chapter in chapters)
            ...chapter.photosByMemory.values.expand((photos) => photos),
        ]..sort((a, b) {
          final byScore = _highlightCombinedScore(
            b,
          ).compareTo(_highlightCombinedScore(a));
          if (byScore != 0) return byScore;
          return _diversityBaseScore(b).compareTo(_diversityBaseScore(a));
        });

    final selected = <_ResolvedPhoto>[];
    final memoryCount = <String, int>{};

    void addCandidates({
      required double minimumScore,
      required bool enforceUniqueMemory,
      int targetCount = 3,
    }) {
      for (final candidate in candidates) {
        if (_isLowContextPhoto(candidate)) continue;
        if (_highlightCombinedScore(candidate) < minimumScore) continue;
        if (enforceUniqueMemory &&
            (memoryCount[candidate.source.memoryId] ?? 0) >= 1) {
          continue;
        }
        if (selected.any((picked) => _isTooSimilar(candidate, picked))) {
          continue;
        }
        if (selected.any((picked) => picked.source.id == candidate.source.id)) {
          continue;
        }
        selected.add(candidate);
        memoryCount[candidate.source.memoryId] =
            (memoryCount[candidate.source.memoryId] ?? 0) + 1;
        if (selected.length >= targetCount) break;
      }
    }

    addCandidates(
      minimumScore: TravelBookQualityTuning.highlightFallbackMinScore,
      enforceUniqueMemory: true,
    );

    if (selected.length < 2) {
      addCandidates(
        minimumScore: TravelBookQualityTuning.highlightFallbackMinScore - 8,
        enforceUniqueMemory: true,
        targetCount: 2,
      );
    }

    if (selected.length < 2) {
      addCandidates(
        minimumScore: TravelBookQualityTuning.highlightFallbackMinScore - 12,
        enforceUniqueMemory: false,
        targetCount: 2,
      );
    }

    return selected.length >= 2
        ? selected.take(3).toList(growable: false)
        : const <_ResolvedPhoto>[];
  }

  double _heroCombinedScore(_ResolvedPhoto photo) {
    return _heroCombinedPhotoScore(photo);
  }

  double _supportingCombinedScore(_ResolvedPhoto photo) {
    return _supportingCombinedPhotoScore(photo);
  }

  double _highlightCombinedScore(_ResolvedPhoto photo) {
    return _supportingCombinedPhotoScore(photo);
  }

  double _diversityBaseScore(_ResolvedPhoto photo) {
    return _diversityBasePhotoScore(photo);
  }

  List<int> _planPhotoChunks(
    int count, {
    int maxPages = _maxAutoPagesPerMemory,
  }) {
    if (count <= 0) return const [];
    final chunks = <int>[];
    var remaining = count;
    while (remaining > 0 && chunks.length < maxPages) {
      if (remaining == 5) {
        chunks.addAll([3, 2]);
        break;
      }
      if (remaining == 6) {
        chunks.addAll([3, 3]);
        break;
      }
      if (remaining == 7) {
        chunks.addAll([4, 3]);
        break;
      }
      if (remaining <= 4) {
        chunks.add(remaining);
        break;
      }
      chunks.add(4);
      remaining -= 4;
    }
    return chunks;
  }

  List<MapPin> _buildMapPins(List<SourceMemory> memories) {
    final pins = <MapPin>[];
    final seenKeys = <String>{};

    for (final memory in memories) {
      if (!memory.hasCoordinates) continue;
      final label = memory.placeName?.trim().isNotEmpty == true
          ? memory.placeName!.trim()
          : memory.poiName?.trim().isNotEmpty == true
          ? memory.poiName!.trim()
          : memory.displayTitle;
      final key =
          '${memory.poiLat!.toStringAsFixed(4)}:${memory.poiLon!.toStringAsFixed(4)}:$label';
      if (!seenKeys.add(key)) continue;
      // Format date for display on the map
      final dateStr =
          '${memory.date.day.toString().padLeft(2, '0')}.${memory.date.month.toString().padLeft(2, '0')}.${memory.date.year}';
      pins.add(
        MapPin(
          lat: memory.poiLat!,
          lon: memory.poiLon!,
          label: label,
          order: pins.length,
          date: dateStr,
        ),
      );
      if (pins.length == 12) break;
    }

    return pins;
  }

  bool _shouldInsertMapPage(List<SourceMemory> memories, List<MapPin> pins) {
    final uniquePlaces = memories
        .map((memory) => memory.placeId)
        .whereType<String>()
        .toSet()
        .length;
    final uniqueCountries = memories
        .map((memory) => memory.countryId)
        .whereType<String>()
        .toSet()
        .length;
    final daySpan = memories.isEmpty
        ? 0
        : memories.last.date.difference(memories.first.date).inDays;
    final routeDistanceKm = pins.length >= 2
        ? _distanceKm(
            pins.first.lat,
            pins.first.lon,
            pins.last.lat,
            pins.last.lon,
          )
        : 0.0;
    return uniquePlaces >= 2 &&
        (uniqueCountries >= 2 || daySpan >= 2 || routeDistanceKm >= 50);
  }

  int? _dayCount(DateTime? start, DateTime? end) {
    if (start == null || end == null) return null;
    return end.difference(start).inDays + 1;
  }

  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _toRadians(double degrees) => degrees * math.pi / 180.0;

  String _formatDate(DateTime date, String localeTag) {
    try {
      return DateFormat.yMMMMd(localeTag).format(date);
    } catch (_) {
      return DateFormat.yMMMMd().format(date);
    }
  }

  String _formatDateRange(DateTime? start, DateTime? end, String localeTag) {
    if (start == null && end == null) return '';
    if (start == null) return _formatDate(end!, localeTag);
    if (end == null) return _formatDate(start, localeTag);
    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return _formatDate(start, localeTag);
    }

    try {
      final sameYear = start.year == end.year;
      final startFormat = sameYear
          ? DateFormat.MMMd(localeTag)
          : DateFormat.yMMMd(localeTag);
      final endFormat = DateFormat.yMMMd(localeTag);
      return '${startFormat.format(start)} - ${endFormat.format(end)}';
    } catch (_) {
      return '${_formatDate(start, localeTag)} - ${_formatDate(end, localeTag)}';
    }
  }

  String? _clampNote(String? note, int maxLines) {
    final trimmed = note?.trim();
    if (trimmed == null || trimmed.isEmpty || maxLines <= 0) return null;
    return _clampText(trimmed, maxLines * 48);
  }

  String _clampText(String text, int maxChars) {
    if (text.length <= maxChars) return text;
    final safeText = text.substring(0, maxChars).trimRight();
    return '$safeText...';
  }
}

class _ResolvedPhoto {
  final SourcePhoto source;
  final PhotoMetrics metrics;
  final PhotoQualityMetrics qualityMetrics;
  final PhotoRelevanceMetrics relevanceMetrics;

  const _ResolvedPhoto({
    required this.source,
    required this.metrics,
    required this.qualityMetrics,
    required this.relevanceMetrics,
  });
}

PhotoQualityMetrics _fallbackQualityMetrics(
  TravelBookPhotoQualityService service,
  PhotoMetrics metrics,
) {
  final resolutionScore = service.computeResolutionScore(
    metrics.width,
    metrics.height,
  );
  final aspectScore = service.computeAspectSuitabilityScore(
    metrics.aspectRatio,
  );
  return PhotoQualityMetrics(
    width: metrics.width,
    height: metrics.height,
    aspectRatio: metrics.aspectRatio,
    isPortrait: metrics.orientation == PhotoOrientation.portrait,
    isLandscape:
        metrics.orientation == PhotoOrientation.landscape ||
        metrics.orientation == PhotoOrientation.panorama,
    resolutionScore: resolutionScore,
    aspectSuitabilityScore: aspectScore,
    timestampUniquenessPenalty: 0,
    burstPenalty: 0,
    duplicatePenalty: 0,
    finalScore: service.computeFinalPhotoQualityScore(
      resolutionScore: resolutionScore,
      aspectSuitabilityScore: aspectScore,
      timestampUniquenessPenalty: 0,
      burstPenalty: 0,
      duplicatePenalty: 0,
    ),
  );
}

PhotoRelevanceMetrics _fallbackRelevanceMetrics() {
  return const PhotoRelevanceMetrics(
    contextScore: 0,
    chapterCohesionScore: 0,
    naturalPhotoBoost: 0,
    screenshotPenalty: 0,
    documentPenalty: 0,
    outlierPenalty: 0,
    finalScore: 50,
    isLikelyScreenshot: false,
    isLikelyDocument: false,
    pixelSignals: PhotoPixelSignals(
      meanSaturation: 0.18,
      brightnessStdDev: 0.12,
      edgeDensity: 0.1,
      flatRegionRatio: 0.34,
      whiteCoverage: 0.12,
      dominantColorShare: 0.18,
    ),
  );
}

double _heroCombinedPhotoScore(_ResolvedPhoto photo) {
  return (photo.qualityMetrics.finalScore * 0.4) +
      (photo.relevanceMetrics.finalScore * 0.6);
}

double _supportingCombinedPhotoScore(_ResolvedPhoto photo) {
  return (photo.qualityMetrics.finalScore * 0.35) +
      (photo.relevanceMetrics.finalScore * 0.45) +
      (_diversityBasePhotoScore(photo) * 0.2);
}

double _diversityBasePhotoScore(_ResolvedPhoto photo) {
  var score = 50.0;
  if (photo.metrics.orientation == PhotoOrientation.portrait) {
    score += 8;
  }
  if (photo.metrics.orientation == PhotoOrientation.landscape ||
      photo.metrics.orientation == PhotoOrientation.panorama) {
    score += 5;
  }
  if (!photo.relevanceMetrics.isLikelyScreenshot &&
      !photo.relevanceMetrics.isLikelyDocument) {
    score += 12;
  }
  return score.clamp(0, 100).toDouble();
}

class _InlineChapterHeader {
  final String title;
  final String date;
  final String summary;
  final String stats;

  const _InlineChapterHeader({
    required this.title,
    required this.date,
    required this.summary,
    required this.stats,
  });
}

enum _InlineChapterHeaderMode { summary, compact, none }

class _ChapterPresentation {
  final bool separateOpener;
  final TravelBookLayoutVariant? openerVariant;
  final _InlineChapterHeader? inlineHeader;
  final String debugLabel;

  const _ChapterPresentation._({
    required this.separateOpener,
    required this.openerVariant,
    required this.inlineHeader,
    required this.debugLabel,
  });

  const _ChapterPresentation.separate(
    TravelBookLayoutVariant variant, {
    required String debugLabel,
  }) : this._(
         separateOpener: true,
         openerVariant: variant,
         inlineHeader: null,
         debugLabel: debugLabel,
       );

  const _ChapterPresentation.inline(
    _InlineChapterHeader header, {
    required String debugLabel,
  }) : this._(
         separateOpener: false,
         openerVariant: null,
         inlineHeader: header,
         debugLabel: debugLabel,
       );

  const _ChapterPresentation.none({String debugLabel = 'none'})
    : this._(
        separateOpener: false,
        openerVariant: null,
        inlineHeader: null,
        debugLabel: debugLabel,
      );
}

class _PrimaryMemoryLayoutPlan {
  final bool reserveHeroPage;
  final _ResolvedPhoto? reservedHeroPhoto;
  final List<_ResolvedPhoto> firstPagePhotos;
  final List<_ResolvedPhoto> remainingPhotos;
  final TravelBookTemplateId templateId;
  final String debugReason;

  const _PrimaryMemoryLayoutPlan({
    required this.reserveHeroPage,
    required this.reservedHeroPhoto,
    required this.firstPagePhotos,
    required this.remainingPhotos,
    required this.templateId,
    required this.debugReason,
  });
}

class _V3DecisionBundle {
  final Map<String, TravelBookPageDecision> pageDecisions;
  final List<TravelBookPlannerCheck> plannerChecks;

  const _V3DecisionBundle({
    required this.pageDecisions,
    required this.plannerChecks,
  });
}

class _HighlightsPlan {
  final List<_ResolvedPhoto> photos;
  final TravelBookLayoutVariant? layoutVariant;
  final bool suppressed;
  final String? suppressedReason;

  const _HighlightsPlan({
    required this.photos,
    this.layoutVariant,
    this.suppressed = false,
    this.suppressedReason,
  });
}

class _GeneratorStrings {
  final String tripSummaryTitle;
  final String memoriesLabel;
  final String photosLabel;
  final String placesLabel;
  final String countriesLabel;
  final String daysLabel;
  final String journeyMapTitle;
  final String quotePageTitle;
  final String backMessage;

  const _GeneratorStrings({
    required this.tripSummaryTitle,
    required this.memoriesLabel,
    required this.photosLabel,
    required this.placesLabel,
    required this.countriesLabel,
    required this.daysLabel,
    required this.journeyMapTitle,
    required this.quotePageTitle,
    required this.backMessage,
  });

  factory _GeneratorStrings.forLocale(String localeTag) {
    final languageCode = localeTag.split(RegExp('[-_]')).first.toLowerCase();
    return _localizedGeneratorStrings[languageCode] ??
        _localizedGeneratorStrings['en']!;
  }
}

const _localizedGeneratorStrings = <String, _GeneratorStrings>{
  'en': _GeneratorStrings(
    tripSummaryTitle: TravelBookEditorialCopy.summaryTripTitle,
    memoriesLabel: 'Memories',
    photosLabel: 'Photos',
    placesLabel: 'Places',
    countriesLabel: TravelBookEditorialCopy.summaryCountriesLabel,
    daysLabel: TravelBookEditorialCopy.summaryDaysLabel,
    journeyMapTitle: TravelBookEditorialCopy.journeyMapTitle,
    quotePageTitle: 'Remembered',
    backMessage: 'Made with Travel Archive',
  ),
  'tr': _GeneratorStrings(
    tripSummaryTitle: 'Seyahat Özeti',
    memoriesLabel: 'Anılar',
    photosLabel: 'Fotoğraflar',
    placesLabel: 'Yerler',
    countriesLabel: 'Ülkeler',
    daysLabel: 'Günler',
    journeyMapTitle: 'Seyahat Haritası',
    quotePageTitle: 'Hatırlanan',
    backMessage: 'Travel Archive ile hazırlandı',
  ),
  'de': _GeneratorStrings(
    tripSummaryTitle: 'Reiseübersicht',
    memoriesLabel: 'Erinnerungen',
    photosLabel: 'Fotos',
    placesLabel: 'Orte',
    countriesLabel: 'Länder',
    daysLabel: 'Tage',
    journeyMapTitle: 'Reisekarte',
    quotePageTitle: 'Erinnert',
    backMessage: 'Erstellt mit Travel Archive',
  ),
  'fr': _GeneratorStrings(
    tripSummaryTitle: 'Résumé du voyage',
    memoriesLabel: 'Souvenirs',
    photosLabel: 'Photos',
    placesLabel: 'Lieux',
    countriesLabel: 'Pays',
    daysLabel: 'Jours',
    journeyMapTitle: 'Carte du voyage',
    quotePageTitle: 'En mémoire',
    backMessage: 'Réalisé avec Travel Archive',
  ),
  'es': _GeneratorStrings(
    tripSummaryTitle: 'Resumen del viaje',
    memoriesLabel: 'Recuerdos',
    photosLabel: 'Fotos',
    placesLabel: 'Lugares',
    countriesLabel: 'Países',
    daysLabel: 'Días',
    journeyMapTitle: 'Mapa del viaje',
    quotePageTitle: 'Recordado',
    backMessage: 'Hecho con Travel Archive',
  ),
  'pt': _GeneratorStrings(
    tripSummaryTitle: 'Resumo da viagem',
    memoriesLabel: 'Memórias',
    photosLabel: 'Fotos',
    placesLabel: 'Lugares',
    countriesLabel: 'Países',
    daysLabel: 'Dias',
    journeyMapTitle: 'Mapa da viagem',
    quotePageTitle: 'Lembrado',
    backMessage: 'Feito com Travel Archive',
  ),
  'ja': _GeneratorStrings(
    tripSummaryTitle: '旅行概要',
    memoriesLabel: '思い出',
    photosLabel: '写真',
    placesLabel: '場所',
    countriesLabel: '国',
    daysLabel: '日数',
    journeyMapTitle: '旅の地図',
    quotePageTitle: '記憶',
    backMessage: 'Travel Archiveで作成',
  ),
  'ko': _GeneratorStrings(
    tripSummaryTitle: '여행 요약',
    memoriesLabel: '추억',
    photosLabel: '사진',
    placesLabel: '장소',
    countriesLabel: '국가',
    daysLabel: '일수',
    journeyMapTitle: '여행 지도',
    quotePageTitle: '기억',
    backMessage: 'Travel Archive으로 제작',
  ),
  'zh': _GeneratorStrings(
    tripSummaryTitle: '旅行摘要',
    memoriesLabel: '回忆',
    photosLabel: '照片',
    placesLabel: '地点',
    countriesLabel: '国家',
    daysLabel: '天数',
    journeyMapTitle: '旅程地图',
    quotePageTitle: '记忆',
    backMessage: '由 Travel Archive 制作',
  ),
};

// =============================================================================
// Chapter-based storytelling model
// =============================================================================

/// A narrative chapter groups memories from the same location into a coherent
/// story arc: opener → hero → supporting → transition.
class _Chapter {
  final String chapterName;
  final String? countryName;
  final DateTime startDate;
  final DateTime endDate;
  final List<SourceMemory> memories;
  final Map<String, List<_ResolvedPhoto>> photosByMemory;

  /// The most important memory in this chapter (by score).
  final SourceMemory heroMemory;

  /// The best single photo across all memories in this chapter.
  final _ResolvedPhoto? heroPhoto;

  const _Chapter({
    required this.chapterName,
    this.countryName,
    required this.startDate,
    required this.endDate,
    required this.memories,
    required this.photosByMemory,
    required this.heroMemory,
    this.heroPhoto,
  });

  int get totalPhotos =>
      photosByMemory.values.fold<int>(0, (sum, list) => sum + list.length);
}

/// Segments ordered memories into narrative chapters using smart split rules:
/// 1. City/country change → new chapter
/// 2. Day boundary within same city → new chapter
/// 3. Long time gap (>4h) within same city → new chapter
List<_Chapter> _segmentIntoChapters(
  List<SourceMemory> orderedMemories,
  Map<String, List<_ResolvedPhoto>> resolvedPhotosByMemory,
  Map<String, int> memoryScores, {
  required Map<String, EditorialTextAssessment> editorialByMemory,
}) {
  if (orderedMemories.isEmpty) return const [];

  const gapThresholdMs = 4 * 60 * 60 * 1000; // 4 hours

  final chapters = <_Chapter>[];
  var currentChunk = <SourceMemory>[orderedMemories.first];

  for (var i = 1; i < orderedMemories.length; i++) {
    final prev = orderedMemories[i - 1];
    final cur = orderedMemories[i];

    final cityChanged = prev.placeId != cur.placeId;
    final countryChanged = prev.countryId != cur.countryId;
    final dayChanged = !_isSameDay(prev.date, cur.date);
    final timeGapMs = cur.date.difference(prev.date).inMilliseconds;
    final longGap = timeGapMs > gapThresholdMs;

    // Split on: different city/country, different day, or long gap
    final shouldSplit = cityChanged || countryChanged || dayChanged || longGap;

    if (shouldSplit) {
      chapters.add(
        _buildChapter(
          currentChunk,
          resolvedPhotosByMemory,
          memoryScores,
          editorialByMemory: editorialByMemory,
        ),
      );
      currentChunk = <SourceMemory>[cur];
    } else {
      currentChunk.add(cur);
    }
  }
  // Don't forget the last chunk
  if (currentChunk.isNotEmpty) {
    chapters.add(
      _buildChapter(
        currentChunk,
        resolvedPhotosByMemory,
        memoryScores,
        editorialByMemory: editorialByMemory,
      ),
    );
  }

  return chapters;
}

_Chapter _buildChapter(
  List<SourceMemory> memories,
  Map<String, List<_ResolvedPhoto>> resolvedPhotosByMemory,
  Map<String, int> memoryScores, {
  required Map<String, EditorialTextAssessment> editorialByMemory,
}) {
  // Chapter name: prefer placeName, fallback to countryName
  final chapterName =
      memories
          .map((m) => m.placeName)
          .whereType<String>()
          .where((n) => n.trim().isNotEmpty)
          .firstOrNull ??
      memories
          .map((m) => m.countryName)
          .whereType<String>()
          .where((n) => n.trim().isNotEmpty)
          .firstOrNull ??
      'Untitled Chapter';

  // Hero memory: highest score in this chapter
  final heroMemory = memories.reduce((best, m) {
    final candidateScore =
        (memoryScores[m.id] ?? 0) +
        ((editorialByMemory[m.id]?.noteStrength ?? 0) / 20).round();
    final bestScore =
        (memoryScores[best.id] ?? 0) +
        ((editorialByMemory[best.id]?.noteStrength ?? 0) / 20).round();
    return candidateScore > bestScore ? m : best;
  });

  // Hero photo: best single photo across all memories in chapter
  // Prioritize: score-aware selection inside the hero memory.
  _ResolvedPhoto? heroPhoto;
  final heroPhotos = resolvedPhotosByMemory[heroMemory.id];
  if (heroPhotos != null && heroPhotos.isNotEmpty) {
    heroPhoto = _selectHeroPhotoForChapter(heroPhotos);
  }

  // Collect photos for this chapter
  final chapterPhotos = <String, List<_ResolvedPhoto>>{};
  for (final m in memories) {
    final photos = resolvedPhotosByMemory[m.id];
    if (photos != null && photos.isNotEmpty) {
      chapterPhotos[m.id] = photos;
    }
  }

  return _Chapter(
    chapterName: chapterName,
    countryName: memories
        .map((m) => m.countryName)
        .whereType<String>()
        .firstOrNull,
    startDate: memories.first.date,
    endDate: memories.last.date,
    memories: memories,
    photosByMemory: chapterPhotos,
    heroMemory: heroMemory,
    heroPhoto: heroPhoto,
  );
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

_ResolvedPhoto? _selectHeroPhotoForChapter(List<_ResolvedPhoto> photos) {
  if (photos.isEmpty) return null;
  final sorted = List<_ResolvedPhoto>.from(photos)
    ..sort((a, b) {
      final byScore = _heroCombinedPhotoScore(
        b,
      ).compareTo(_heroCombinedPhotoScore(a));
      if (byScore != 0) return byScore;
      final byResolution = b.qualityMetrics.resolutionScore.compareTo(
        a.qualityMetrics.resolutionScore,
      );
      if (byResolution != 0) return byResolution;
      final byCreatedAt = a.source.createdAt.compareTo(b.source.createdAt);
      if (byCreatedAt != 0) return byCreatedAt;
      return a.source.id.compareTo(b.source.id);
    });
  final best = sorted.first;
  if (_heroCombinedPhotoScore(best) <
      TravelBookQualityTuning.heroCaptionMinScore) {
    return null;
  }
  return best;
}
