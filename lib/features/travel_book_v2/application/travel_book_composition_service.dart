import 'dart:math' as math;

import '../../../core/database/daos/trip_dao.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_template_schema.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_adaptive_memory_page_validator.dart';
import 'travel_book_color_utils.dart';
import 'travel_book_adaptive_author_intent_reconciler.dart';
import 'travel_book_adaptive_memory_composition_service.dart';
import 'travel_book_generation_models.dart';
import 'travel_book_media_preflight_service.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_memory_composition_policy.dart';
import 'travel_book_narrative_layout_service.dart';
import 'travel_book_pagination_service.dart';
import 'travel_book_photo_grouping_service.dart';
import 'travel_book_photo_relevance_service.dart';
import 'travel_book_resolved_photo_layout_validator.dart';
import 'travel_book_source_service.dart';
import 'travel_book_step_text_cleanup_service.dart';
import 'travel_book_memory_selection.dart';
import 'travel_book_memory_semantic_resolver.dart';

/// Immutable input for a complete Travel Book composition pass.
class TravelBookCompositionRequest {
  final TripSummary trip;
  final String localeTag;
  final TravelBookEditorState editorState;
  final TravelBookThemePack theme;
  final List<SourceMemory> memories;
  final Map<String, List<SourcePhoto>> photosByMemory;
  final Map<String, PhotoMetrics> photoMetrics;
  final Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId;

  const TravelBookCompositionRequest({
    required this.trip,
    required this.localeTag,
    required this.editorState,
    required this.theme,
    required this.memories,
    required this.photosByMemory,
    required this.photoMetrics,
    this.pixelSignalsByPhotoId,
  });
}

class TravelBookCompositionDiagnostics {
  final int pageCount;
  final int memoryPageCount;
  final int unavailableMediaCount;
  final int thumbnailFallbackCount;
  final List<String> warnings;
  final List<String> errors;
  final List<TravelBookAdaptiveMemoryDecision> adaptiveDecisions;
  final int rhythmAdjustedPageCount;
  final double rhythmTotalCost;

  const TravelBookCompositionDiagnostics({
    required this.pageCount,
    required this.memoryPageCount,
    this.unavailableMediaCount = 0,
    this.thumbnailFallbackCount = 0,
    this.warnings = const <String>[],
    this.errors = const <String>[],
    this.adaptiveDecisions = const <TravelBookAdaptiveMemoryDecision>[],
    this.rhythmAdjustedPageCount = 0,
    this.rhythmTotalCost = 0,
  });

  bool get hasWarnings => warnings.isNotEmpty;
  bool get hasErrors => errors.isNotEmpty;
}

/// Canonical Adaptive V4 input snapshot after media preflight and durable
/// author-lock normalization.
///
/// Editor-facing composition choices and production generation must consume the
/// same snapshot. Otherwise the editor can advertise a page for a cached photo
/// whose file has disappeared, while the generator later removes that photo and
/// chooses a different split. Keeping preparation on the composition boundary
/// makes media availability, exact no-crop lock validity and page feasibility one
/// coherent contract.
class TravelBookCompositionPreparedInputs {
  final TravelBookMediaPreflightResult media;
  final TravelBookEditorState editorState;
  final List<String> intentDiagnostics;

  const TravelBookCompositionPreparedInputs({
    required this.media,
    required this.editorState,
    this.intentDiagnostics = const <String>[],
  });

  Map<String, List<SourcePhoto>> get photosByMemory => media.photosByMemory;
  Map<String, PhotoMetrics> get photoMetrics => media.photoMetrics;
  Map<String, TravelBookPreparedPhoto> get preparedByPhotoId =>
      media.preparedByPhotoId;
  List<TravelBookMediaPreflightIssue> get mediaIssues => media.issues;
  Set<String> get availablePhotoIds => media.availablePhotoIds;
}

class TravelBookCompositionResult {
  final List<GeneratedTravelBookPage> pages;
  final TravelBookCompositionDiagnostics diagnostics;

  /// Durable editor state that corresponds to this exact composed revision.
  /// Adaptive V4 may remove unavailable media or downgrade an impossible layout
  /// lock during preflight. Persisting the caller's stale input state would make
  /// every later regenerate rediscover the same corruption.
  final TravelBookEditorState effectiveEditorState;

  /// Canonical renderable media snapshot used by Adaptive V4 for this exact
  /// composition pass. Legacy page-level author edits are assimilated into
  /// EditorState before composition; adaptive generated pages are never patched
  /// afterward. Callers still use this snapshot when hydrating preserved legacy
  /// manual pages so stale paths/dimensions cannot bypass media preflight.
  /// Structural-only composition leaves these maps empty.
  final Map<String, TravelBookPreparedPhoto> preparedMediaByPhotoId;
  final Map<String, PhotoMetrics> preparedPhotoMetrics;

  const TravelBookCompositionResult({
    required this.pages,
    required this.diagnostics,
    required this.effectiveEditorState,
    this.preparedMediaByPhotoId = const <String, TravelBookPreparedPhoto>{},
    this.preparedPhotoMetrics = const <String, PhotoMetrics>{},
  });
}

/// Single production page-composition entry point.
///
/// Composes structural pages (cover, summary, atlas, and closing) and
/// delegates memory pagination to the adaptive layout engine.
class TravelBookCompositionService {
  final TravelBookPaginationService _structuralPagination;
  final TravelBookMediaPreflightService _mediaPreflight;
  final TravelBookAdaptiveMemoryCompositionService _adaptiveMemories;
  final TravelBookResolvedPhotoLayoutValidator _photoLayoutValidator;
  final TravelBookAdaptiveMemoryPageValidator _adaptivePageValidator;
  final TravelBookAdaptiveAuthorIntentReconciler _authorIntentReconciler;
  final TravelBookNarrativeLayoutService _narrativeLayout;

  const TravelBookCompositionService({
    TravelBookPaginationService structuralPagination =
        const TravelBookPaginationService(),
    TravelBookMediaPreflightService mediaPreflight =
        const TravelBookMediaPreflightService(),
    TravelBookAdaptiveMemoryCompositionService adaptiveMemories =
        const TravelBookAdaptiveMemoryCompositionService(),
    TravelBookResolvedPhotoLayoutValidator photoLayoutValidator =
        const TravelBookResolvedPhotoLayoutValidator(),
    TravelBookAdaptiveMemoryPageValidator adaptivePageValidator =
        const TravelBookAdaptiveMemoryPageValidator(),
    TravelBookAdaptiveAuthorIntentReconciler authorIntentReconciler =
        const TravelBookAdaptiveAuthorIntentReconciler(),
    TravelBookNarrativeLayoutService narrativeLayout =
        const TravelBookNarrativeLayoutService(),
  }) : _structuralPagination = structuralPagination,
       _mediaPreflight = mediaPreflight,
       _adaptiveMemories = adaptiveMemories,
       _photoLayoutValidator = photoLayoutValidator,
       _adaptivePageValidator = adaptivePageValidator,
       _authorIntentReconciler = authorIntentReconciler,
       _narrativeLayout = narrativeLayout;

  /// Runs the exact Adaptive V4 preparation stage without composing pages.
  ///
  /// This is intentionally public on the composition boundary so editor/project
  /// APIs can ask which layouts are compatible *after* the same file-system
  /// media checks and author-lock normalization production generation will use.
  TravelBookCompositionPreparedInputs prepareAdaptiveInputs({
    required TravelBookEditorState editorState,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final preflight = _mediaPreflight.prepare(
      editorState: editorState,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
    );
    final normalizedIntent = _authorIntentReconciler.normalizeForMedia(
      state: preflight.editorState,
      photoMetrics: preflight.photoMetrics,
    );
    return TravelBookCompositionPreparedInputs(
      media: preflight,
      editorState: normalizedIntent.state,
      intentDiagnostics: List<String>.unmodifiable(
        normalizedIntent.diagnostics,
      ),
    );
  }

  /// The only production composition entry point.
  ///
  /// Every book passes media preflight, author-intent reconciliation, measured
  /// narrative pagination and the canonical no-crop layout solver. There is no
  /// runtime engine switch and therefore no entry point that can bypass these
  /// invariants.
  TravelBookCompositionResult composeProduction(
    TravelBookCompositionRequest request,
  ) {
    final prepared = prepareAdaptiveInputs(
      editorState: request.editorState,
      photosByMemory: request.photosByMemory,
      photoMetrics: request.photoMetrics,
    );
    final preflight = prepared.media;
    final effectiveEditorState = prepared.editorState;
    final renderTheme = withTravelBookPageColors(
      request.theme,
      pageBackgroundColorHex:
          effectiveEditorState.settings.pageBackgroundColorHex,
      textColorHex: effectiveEditorState.settings.textColorHex,
      allowLowContrastText: effectiveEditorState.settings.allowLowContrastText,
    );

    // Structural pages come from the established structural paginator.
    // It receives the preflight snapshot so cover/summary cannot point at media
    // the memory engine has already rejected.
    final structuralPages = _structuralPagination.buildPages(
      trip: request.trip,
      localeTag: request.localeTag,
      editorState: effectiveEditorState,
      theme: renderTheme,
      memories: request.memories,
      photosByMemory: preflight.photosByMemory,
      photoMetrics: preflight.photoMetrics,
      pixelSignalsByPhotoId: request.pixelSignalsByPhotoId,
      includeMemoryPages: false,
      useCanonicalPhotoSelection: true,
    );
    final adaptive = _adaptiveMemories.compose(
      localeTag: request.localeTag,
      editorState: effectiveEditorState,
      theme: renderTheme,
      memories: request.memories,
      photosByMemory: preflight.photosByMemory,
      photoMetrics: preflight.photoMetrics,
      pixelSignalsByPhotoId: request.pixelSignalsByPhotoId,
    );
    final composedPages = _spliceAdaptiveMemoryPages(
      structuralPages: structuralPages,
      adaptiveMemories: adaptive.pages,
    );
    final pages = <GeneratedTravelBookPage>[
      for (final page in composedPages)
        if (page.spec.pageKind == TravelBookPageKind.memory ||
            !effectiveEditorState.excludedGeneratedTemplateIds.contains(
              page.spec.templateId,
            ))
          _applyWeatherVisibility(
            page,
            showWeather: effectiveEditorState.settings.showWeather,
          ),
    ];
    final immutable = List<GeneratedTravelBookPage>.unmodifiable(pages);

    final preflightWarnings = <String>[
      for (final issue in preflight.issues)
        '${issue.code}:${issue.memoryId}:${issue.photoId}',
      ...prepared.intentDiagnostics,
      ...adaptive.warnings,
    ];
    final diagnostics = _diagnose(
      immutable,
      localeTag: request.localeTag,
      editorState: effectiveEditorState,
      availablePhotoIds: preflight.availablePhotoIds,
      memories: request.memories,
      extraWarnings: preflightWarnings,
      adaptiveDecisions: adaptive.decisions,
      unavailableMediaCount: preflight.issues
          .where((issue) => issue.code == 'missing_media')
          .length,
      thumbnailFallbackCount: preflight.issues
          .where((issue) => issue.code == 'thumbnail_fallback')
          .length,
      rhythmAdjustedPageCount: adaptive.rhythmAdjustedPageCount,
      rhythmTotalCost: adaptive.rhythmTotalCost,
    );

    if (diagnostics.hasErrors) {
      throw StateError(
        'Adaptive Travel Book composition invariant failed: '
        '${diagnostics.errors.join(', ')}',
      );
    }
    return TravelBookCompositionResult(
      pages: immutable,
      diagnostics: diagnostics,
      effectiveEditorState: effectiveEditorState,
      preparedMediaByPhotoId: Map<String, TravelBookPreparedPhoto>.unmodifiable(
        preflight.preparedByPhotoId,
      ),
      preparedPhotoMetrics: Map<String, PhotoMetrics>.unmodifiable(
        preflight.photoMetrics,
      ),
    );
  }

  GeneratedTravelBookPage _applyWeatherVisibility(
    GeneratedTravelBookPage page, {
    required bool showWeather,
  }) {
    if (showWeather ||
        !page.spec.blocks.any((block) => block is StepMetaBlock)) {
      return page;
    }
    return GeneratedTravelBookPage(
      memoryId: page.memoryId,
      isManual: page.isManual,
      spec: TravelBookPageSpec(
        pageKind: page.spec.pageKind,
        templateId: page.spec.templateId,
        layoutVariant: page.spec.layoutVariant,
        blocks: [
          for (final block in page.spec.blocks)
            if (block case final StepMetaBlock meta)
              StepMetaBlock(
                dateLabel: meta.dateLabel,
                tripDayLabel: meta.tripDayLabel,
                rating: meta.rating,
                altitudeLabel: meta.altitudeLabel,
              )
            else
              block,
        ],
      ),
    );
  }

  List<GeneratedTravelBookPage> _spliceAdaptiveMemoryPages({
    required List<GeneratedTravelBookPage> structuralPages,
    required List<GeneratedTravelBookPage> adaptiveMemories,
  }) {
    final firstMemory = structuralPages.indexWhere(
      (page) => page.spec.pageKind == TravelBookPageKind.memory,
    );
    final lastMemory = structuralPages.lastIndexWhere(
      (page) => page.spec.pageKind == TravelBookPageKind.memory,
    );
    if (firstMemory >= 0 && lastMemory >= firstMemory) {
      return <GeneratedTravelBookPage>[
        ...structuralPages.take(firstMemory),
        ...adaptiveMemories,
        ...structuralPages.skip(lastMemory + 1),
      ];
    }

    final closingIndex = structuralPages.indexWhere(
      (page) =>
          page.spec.pageKind == TravelBookPageKind.closingSummary ||
          page.spec.pageKind == TravelBookPageKind.back,
    );
    final insertAt = closingIndex < 0 ? structuralPages.length : closingIndex;
    return <GeneratedTravelBookPage>[
      ...structuralPages.take(insertAt),
      ...adaptiveMemories,
      ...structuralPages.skip(insertAt),
    ];
  }

  TravelBookCompositionDiagnostics _diagnose(
    List<GeneratedTravelBookPage> pages, {
    required String localeTag,
    required TravelBookEditorState editorState,
    required Set<String> availablePhotoIds,
    List<SourceMemory> memories = const <SourceMemory>[],
    List<String> extraWarnings = const <String>[],
    List<TravelBookAdaptiveMemoryDecision> adaptiveDecisions =
        const <TravelBookAdaptiveMemoryDecision>[],
    int unavailableMediaCount = 0,
    int thumbnailFallbackCount = 0,
    int rhythmAdjustedPageCount = 0,
    double rhythmTotalCost = 0,
  }) {
    final warnings = <String>[...extraWarnings];
    final errors = <String>[];
    if (pages.isEmpty) errors.add('empty_book');
    if (pages.isNotEmpty &&
        !editorState.excludedGeneratedTemplateIds.contains(
          TravelBookTemplateId.coverHero,
        ) &&
        pages.first.spec.pageKind != TravelBookPageKind.cover) {
      errors.add('first_page_is_not_cover');
    }

    final editorStepByMemoryId = <String, TravelBookEditorStepState>{
      for (final step in editorState.steps) step.memoryId: step,
    };
    final sourceMemoryById = <String, SourceMemory>{
      for (final memory in memories) memory.id: memory,
    };
    final memoryPhotoUsage = <String, int>{};
    final memoryPhotoUsageByMemory = <String, Map<String, int>>{};
    final memoryRenderedPhotoGroups = <String, List<List<String>>>{};
    final memoryRenderedPhotoLayouts =
        <
          String,
          List<
            ({
              List<String> photoIds,
              TravelBookTemplateId templateId,
              TravelBookLayoutVariant? variant,
              PhotoLayoutBlock? layout,
            })
          >
        >{};
    final renderedMemoryIds = <String>{};
    final memoryPageCounts = <String, int>{};
    final memoryNarrativeChunks = <String, List<String>>{};
    final memoryStepMetaCounts = <String, int>{};
    final memoryStoryHeaderCounts = <String, int>{};
    final memoryTitleValues = <String, Set<String>>{};
    final memoryLocationValues = <String, Set<String>>{};
    final memoryDateValues = <String, Set<String>>{};
    final memoryVisibleTitleValues = <String, Set<String>>{};
    final memoryVisibleLocationValues = <String, Set<String>>{};
    final memoryVisibleDateValues = <String, Set<String>>{};
    final memoryVisibleMetadataSurfaceCounts = <String, int>{};
    final memoryNarrativePageHasPhoto = <String, List<bool>>{};
    for (var index = 0; index < pages.length; index++) {
      final page = pages[index];
      final spec = page.spec;
      if (spec.blocks.isEmpty) {
        errors.add('page_$index:${spec.templateId.name}:has_no_blocks');
      }
      final seenOnPage = <String>{};
      final photoBySlot = <int, PhotoBlock>{};
      PhotoLayoutBlock? photoLayout;
      StoryHeaderBlock? storyHeader;
      MemorySurfacePolicyBlock? surfacePolicy;
      StepMetaBlock? stepMeta;
      String? titleText;
      String? locationText;
      String? dateText;
      final textFieldCounts = <String, int>{};
      var storyHeaderCount = 0;
      var surfacePolicyCount = 0;
      var stepMetaCount = 0;
      var hasTitle = false;
      var photoCount = 0;
      final pagePhotoIds = <String>[];
      for (final block in spec.blocks) {
        switch (block) {
          case TextBlock():
            textFieldCounts.update(
              block.field,
              (value) => value + 1,
              ifAbsent: () => 1,
            );
            final value = block.displayValue.trim();
            if (value.isNotEmpty) {
              switch (block.field) {
                case 'title':
                  titleText ??= value;
                  hasTitle = true;
                case 'locationLabel':
                  locationText ??= value;
                case 'date':
                  dateText ??= value;
              }
            }
          case StoryHeaderBlock():
            storyHeaderCount += 1;
            storyHeader ??= block;
            if (block.title.trim().isNotEmpty) hasTitle = true;
          case MemorySurfacePolicyBlock():
            surfacePolicyCount += 1;
            surfacePolicy ??= block;
          case StepMetaBlock():
            stepMetaCount += 1;
            stepMeta ??= block;
          case PhotoBlock():
            photoCount += 1;
            pagePhotoIds.add(block.photoId);
            photoBySlot[block.slot] = block;
            _diagnosePhoto(
              block,
              pageIndex: index,
              seenOnPage: seenOnPage,
              errors: errors,
            );
            if (spec.pageKind == TravelBookPageKind.memory) {
              memoryPhotoUsage.update(
                block.photoId,
                (value) => value + 1,
                ifAbsent: () => 1,
              );
            }
          case PhotoGridBlock():
            photoCount += block.photos.length;
            for (final photo in block.photos) {
              pagePhotoIds.add(photo.photoId);
              photoBySlot[photo.slot] = photo;
              _diagnosePhoto(
                photo,
                pageIndex: index,
                seenOnPage: seenOnPage,
                errors: errors,
              );
              if (spec.pageKind == TravelBookPageKind.memory) {
                memoryPhotoUsage.update(
                  photo.photoId,
                  (value) => value + 1,
                  ifAbsent: () => 1,
                );
              }
            }
          case PhotoLayoutBlock():
            photoLayout = block;
          case BadgeBlock():
            if (spec.pageKind == TravelBookPageKind.memory &&
                block.icon == 'stack') {
              errors.add('page_$index:legacy_memory_page_number_badge');
            }
          default:
            break;
        }
      }
      if (spec.pageKind == TravelBookPageKind.memory) {
        final showMetadata = surfacePolicy?.showMetadata ?? true;
        final metadataScale = surfacePolicy?.metadataScale ?? 1.0;
        for (final issue in _adaptivePageValidator.validate(
          spec,
          localeTag: localeTag,
        )) {
          errors.add('page_$index:$issue');
        }
        const adaptiveTemplates = <TravelBookTemplateId>{
          TravelBookTemplateId.memoryStoryOpener,
          TravelBookTemplateId.memoryStoryContinuation,
          TravelBookTemplateId.memoryHeroCaption,
          TravelBookTemplateId.memoryDuo,
          TravelBookTemplateId.memoryTrio,
          TravelBookTemplateId.memoryQuad,
        };
        if (!adaptiveTemplates.contains(spec.templateId)) {
          errors.add(
            'page_$index:legacy_or_unknown_adaptive_memory_template:'
            '${spec.templateId.name}',
          );
        }
        final memoryId = page.memoryId?.trim();
        if (memoryId == null || memoryId.isEmpty) {
          errors.add('page_$index:memory_page_missing_memory_id');
        } else {
          renderedMemoryIds.add(memoryId);
        }
        if (storyHeaderCount > 1) {
          errors.add('page_$index:duplicate_story_header:$storyHeaderCount');
        }
        if (surfacePolicyCount > 1) {
          errors.add(
            'page_$index:duplicate_memory_surface_policy:$surfacePolicyCount',
          );
        }
        if (stepMetaCount > 1) {
          errors.add('page_$index:duplicate_step_meta:$stepMetaCount');
        }
        for (final field in const <String>{
          'title',
          'locationLabel',
          'date',
          'note',
        }) {
          final count = textFieldCounts[field] ?? 0;
          if (count > 1) {
            errors.add('page_$index:duplicate_text_field:$field:$count');
          }
        }
        if (photoCount > TravelBookPhotoGroupingService.maxPhotosPerPage) {
          errors.add('page_$index:too_many_memory_photos:$photoCount');
        }
        final noteText = spec.blocks
            .whereType<TextBlock>()
            .where((block) => block.field == 'note')
            .map((block) => block.displayValue.trim())
            .where((value) => value.isNotEmpty)
            .join(' ');
        if (memoryId != null && memoryId.isNotEmpty) {
          if (showMetadata) {
            memoryVisibleMetadataSurfaceCounts.update(
              memoryId,
              (value) => value + 1,
              ifAbsent: () => 1,
            );
          }
          memoryPageCounts.update(
            memoryId,
            (value) => value + 1,
            ifAbsent: () => 1,
          );
          memoryStepMetaCounts.update(
            memoryId,
            (value) => value + stepMetaCount,
            ifAbsent: () => stepMetaCount,
          );
          memoryStoryHeaderCounts.update(
            memoryId,
            (value) => value + storyHeaderCount,
            ifAbsent: () => storyHeaderCount,
          );
          if (noteText.isNotEmpty) {
            memoryNarrativeChunks
                .putIfAbsent(memoryId, () => <String>[])
                .add(noteText);
            memoryNarrativePageHasPhoto
                .putIfAbsent(memoryId, () => <bool>[])
                .add(photoCount > 0);
          }
          final perMemoryPhotos = memoryPhotoUsageByMemory.putIfAbsent(
            memoryId,
            () => <String, int>{},
          );
          for (final photoId in pagePhotoIds) {
            perMemoryPhotos.update(
              photoId,
              (value) => value + 1,
              ifAbsent: () => 1,
            );
          }
          if (photoBySlot.isNotEmpty) {
            final orderedSlots = photoBySlot.keys.toList(growable: false)
              ..sort();
            final orderedPhotoIds = List<String>.unmodifiable([
              for (final slot in orderedSlots) photoBySlot[slot]!.photoId,
            ]);
            memoryRenderedPhotoGroups
                .putIfAbsent(memoryId, () => <List<String>>[])
                .add(orderedPhotoIds);
            memoryRenderedPhotoLayouts
                .putIfAbsent(
                  memoryId,
                  () =>
                      <
                        ({
                          List<String> photoIds,
                          TravelBookTemplateId templateId,
                          TravelBookLayoutVariant? variant,
                          PhotoLayoutBlock? layout,
                        })
                      >[],
                )
                .add((
                  photoIds: orderedPhotoIds,
                  templateId: spec.templateId,
                  variant: spec.layoutVariant,
                  layout: photoLayout,
                ));
          }
          final resolvedTitle = (titleText ?? storyHeader?.title)?.trim();
          if (resolvedTitle != null && resolvedTitle.isNotEmpty) {
            memoryTitleValues
                .putIfAbsent(memoryId, () => <String>{})
                .add(resolvedTitle);
            if (showMetadata) {
              memoryVisibleTitleValues
                  .putIfAbsent(memoryId, () => <String>{})
                  .add(resolvedTitle);
            }
          }
          final resolvedLocation = (locationText ?? storyHeader?.locationLabel)
              ?.trim();
          if (resolvedLocation != null && resolvedLocation.isNotEmpty) {
            memoryLocationValues
                .putIfAbsent(memoryId, () => <String>{})
                .add(resolvedLocation);
            if (showMetadata) {
              memoryVisibleLocationValues
                  .putIfAbsent(memoryId, () => <String>{})
                  .add(resolvedLocation);
            }
          }
          final resolvedDate = (dateText ?? stepMeta?.dateLabel)?.trim();
          if (resolvedDate != null && resolvedDate.isNotEmpty) {
            memoryDateValues
                .putIfAbsent(memoryId, () => <String>{})
                .add(resolvedDate);
            if (showMetadata) {
              memoryVisibleDateValues
                  .putIfAbsent(memoryId, () => <String>{})
                  .add(resolvedDate);
            }
          }

          final expectedStep = editorStepByMemoryId[memoryId];
          if (expectedStep != null) {
            final expectedLabels = const TravelBookMemorySemanticResolver()
                .resolve(
                  step: expectedStep,
                  memory: sourceMemoryById[memoryId],
                  copy: TravelBookEditorialCopy.forLocale(localeTag),
                  localeTag: localeTag,
                );
            final expectedTitle = expectedLabels.title.trim();
            if (resolvedTitle != expectedTitle) {
              errors.add('page_$index:memory_title_identity_lost:$memoryId');
            }
            final expectedLocation = expectedLabels.locationLabel?.trim();
            final normalizedExpectedLocation =
                expectedLocation?.isNotEmpty == true ? expectedLocation : null;
            final normalizedResolvedLocation =
                resolvedLocation?.isNotEmpty == true ? resolvedLocation : null;
            if (normalizedResolvedLocation != normalizedExpectedLocation) {
              errors.add('page_$index:memory_location_identity_lost:$memoryId');
            }
            if (showMetadata &&
                normalizedExpectedLocation != null &&
                normalizedResolvedLocation == null) {
              errors.add('page_$index:memory_location_lost:$memoryId');
            }
            final expectedDate = expectedLabels.dateLabel?.trim();
            if (showMetadata &&
                expectedDate?.isNotEmpty == true &&
                resolvedDate != expectedDate) {
              errors.add('page_$index:memory_date_lost:$memoryId');
            }
            final expectedCountryId = expectedLabels.countryId?.trim();
            if (expectedCountryId?.isNotEmpty == true &&
                storyHeader?.countryId?.trim().toUpperCase() !=
                    expectedCountryId!.toUpperCase()) {
              errors.add('page_$index:memory_country_id_lost:$memoryId');
            }
            final expectedCountryName = expectedLabels.countryName?.trim();
            if (expectedCountryName?.isNotEmpty == true &&
                storyHeader?.countryName?.trim() != expectedCountryName) {
              errors.add('page_$index:memory_country_name_lost:$memoryId');
            }
          }
        }
        if (spec.templateId == TravelBookTemplateId.memoryStoryContinuation) {
          if (photoCount != 0) {
            errors.add('page_$index:continuation_contains_photo');
          }
          if (noteText.isEmpty) {
            errors.add('page_$index:empty_story_continuation');
          }
        }
        if (spec.templateId == TravelBookTemplateId.memoryStoryOpener &&
            photoCount > 1) {
          errors.add('page_$index:story_opener_has_multiple_photos');
        }
        if (storyHeader == null) {
          errors.add('page_$index:memory_missing_story_header');
        }
        final narrativeSlot = switch (spec.templateId) {
          TravelBookTemplateId.memoryStoryOpener =>
            photoCount == 0
                ? TravelBookNarrativeSlot.storyTextOnly
                : TravelBookNarrativeSlot.storyWithPhoto,
          TravelBookTemplateId.memoryStoryContinuation =>
            TravelBookNarrativeSlot.continuation,
          TravelBookTemplateId.memoryHeroCaption =>
            spec.layoutVariant == TravelBookLayoutVariant.heroCaptionStory
                ? TravelBookNarrativeSlot.heroCaptionStory
                : TravelBookNarrativeSlot.heroCaptionCompactMetadata,
          TravelBookTemplateId.memoryDuo => TravelBookNarrativeSlot.duoCaption,
          TravelBookTemplateId.memoryTrio =>
            TravelBookNarrativeSlot.trioCaption,
          // Four-photo pages may carry a measured narrative prefix. Five/six
          // remain metadata-only photo-led grids. Diagnostics must validate
          // against the exact same physical budget chosen by the composer.
          TravelBookTemplateId.memoryQuad =>
            photoCount <= 4
                ? TravelBookNarrativeSlot.quadCaption
                : TravelBookNarrativeSlot.denseGridMetadata,
          _ => null,
        };
        if (narrativeSlot == null) {
          if (noteText.isNotEmpty) {
            errors.add('page_$index:narrative_on_unsupported_memory_template');
          }
        } else {
          final firstPhoto = photoBySlot.values.isEmpty
              ? null
              : (photoBySlot.values.toList(
                  growable: false,
                )..sort((a, b) => a.slot.compareTo(b.slot))).first;
          final resolvedCountryLabel = storyHeader?.countryName?.trim();
          final context = TravelBookNarrativeContext(
            title: titleText ?? storyHeader?.title ?? '',
            locationLabel: locationText ?? storyHeader?.locationLabel,
            dateLabel: dateText ?? stepMeta?.dateLabel,
            countryLabel:
                resolvedCountryLabel == null || resolvedCountryLabel.isEmpty
                ? null
                : resolvedCountryLabel,
            hasCountryLabel:
                storyHeader?.countryId?.trim().isNotEmpty == true ||
                resolvedCountryLabel?.isNotEmpty == true,
            hasSupplementalMetadata:
                stepMeta?.tripDayLabel?.trim().isNotEmpty == true ||
                stepMeta?.temperatureLabel?.trim().isNotEmpty == true ||
                stepMeta?.rating != null,
            tripDayLabel: stepMeta?.tripDayLabel,
            temperatureLabel: stepMeta?.temperatureLabel,
            weatherIconKey: stepMeta?.weatherIconKey,
            rating: stepMeta?.rating,
            photoAspectRatio:
                narrativeSlot == TravelBookNarrativeSlot.storyWithPhoto
                ? firstPhoto?.aspectRatio
                : null,
          );
          // Metadata is part of the physical page contract even when the note
          // is empty. Previously `fits('') == true` let long titles/locations
          // reach renderers that then ellipsized or painted through the footer.
          if (showMetadata &&
              !_narrativeLayout.metadataFits(
                slot: narrativeSlot,
                localeTag: localeTag,
                context: context,
                metadataScale: metadataScale,
              )) {
            errors.add('page_$index:metadata_overflow:${narrativeSlot.name}');
          }
          if (noteText.isNotEmpty &&
              !TravelBookMemoryCompositionPolicy.canShareNarrativeWithPhotoCount(
                photoCount,
              ) &&
              spec.templateId != TravelBookTemplateId.memoryStoryOpener &&
              spec.templateId != TravelBookTemplateId.memoryStoryContinuation) {
            errors.add('page_$index:narrative_on_photo_dense_memory_surface');
          } else if (noteText.isNotEmpty &&
              !_narrativeLayout.fits(
                noteText,
                slot: narrativeSlot,
                localeTag: localeTag,
                context: context,
                metadataScale: metadataScale,
              )) {
            errors.add('page_$index:narrative_overflow:${narrativeSlot.name}');
          }
        }
        final requiresResolvedPhotoLayout =
            photoCount > 0 &&
            spec.templateId != TravelBookTemplateId.memoryStoryOpener;
        if (requiresResolvedPhotoLayout) {
          if (photoLayout == null) {
            errors.add('page_$index:missing_resolved_photo_layout');
          } else {
            if (photoLayout.solverVersion !=
                TravelBookMemoryLayoutSolver.currentSolverVersion) {
              errors.add(
                'page_$index:stale_resolved_photo_layout_version:'
                '${photoLayout.solverVersion}',
              );
            }
            if (photoLayout.planId?.trim().isNotEmpty != true) {
              errors.add('page_$index:missing_resolved_photo_layout_plan_id');
            }
            final validation = _photoLayoutValidator.validate(
              layout: photoLayout,
              photos: photoBySlot.values.toList(growable: false),
            );
            for (final issue in validation.issues) {
              errors.add('page_$index:photo_layout_${issue.diagnosticKey}');
            }
          }
        } else if (photoLayout != null && photoCount == 0) {
          errors.add('page_$index:photo_layout_without_photos');
        }
        final schema = getTemplateSchema(spec.templateId);
        if (schema.supportedKind != spec.pageKind) {
          errors.add(
            'page_$index:template_kind_mismatch:${spec.templateId.name}',
          );
        }
        if (!schema.acceptsPhotoCount(photoCount)) {
          errors.add(
            'page_$index:template_photo_count_mismatch:'
            '${spec.templateId.name}:$photoCount',
          );
        }
      }
      if (spec.pageKind == TravelBookPageKind.memory && !hasTitle) {
        errors.add('page_$index:memory_missing_title');
      }
    }

    {
      final includedSteps = <String, TravelBookEditorStepState>{
        for (final step in editorState.steps.where((value) => value.included))
          step.memoryId: step,
      };
      final includedMemoryIds = includedSteps.keys.toSet();
      for (final memoryId in includedMemoryIds) {
        final hasAvailablePhoto = resolveTravelBookSelectedPhotoIds(
          includedSteps[memoryId]!,
        ).any(availablePhotoIds.contains);
        final photosOnly =
            !editorState.settings.showStepText && hasAvailablePhoto;
        if (!renderedMemoryIds.contains(memoryId)) {
          errors.add('included_memory_not_rendered:$memoryId');
          continue;
        }

        final pageCount = memoryPageCounts[memoryId] ?? 0;
        final headerCount = memoryStoryHeaderCounts[memoryId] ?? 0;
        if (headerCount != pageCount) {
          errors.add(
            'memory_story_header_count:$memoryId:$headerCount:pages_$pageCount',
          );
        }
        final stepMetaCount = memoryStepMetaCounts[memoryId] ?? 0;
        final expectedStepMetaCount = photosOnly ? 0 : 1;
        if (stepMetaCount != expectedStepMetaCount) {
          errors.add('memory_step_meta_count:$memoryId:$stepMetaCount');
        }
        final visibleMetadataSurfaceCount =
            memoryVisibleMetadataSurfaceCounts[memoryId] ?? 0;
        final expectedVisibleMetadataSurfaceCount = photosOnly ? 0 : 1;
        if (visibleMetadataSurfaceCount !=
            expectedVisibleMetadataSurfaceCount) {
          errors.add(
            'memory_visible_metadata_surface_count:$memoryId:'
            '$visibleMetadataSurfaceCount',
          );
        }

        final step = includedSteps[memoryId]!;
        final expectedNarrative = editorState.settings.showStepText
            ? _canonicalNarrative(
                const TravelBookStepTextCleanupService().clean(step.note) ?? '',
              )
            : '';
        final actualNarrative = _canonicalNarrative(
          (memoryNarrativeChunks[memoryId] ?? const <String>[]).join(' '),
        );
        if (expectedNarrative != actualNarrative) {
          errors.add(
            'memory_narrative_mismatch:$memoryId:'
            'expected_${expectedNarrative.length}:actual_${actualNarrative.length}',
          );
        }
        _diagnoseNarrativePlacementIntent(
          step,
          expectedNarrative: expectedNarrative,
          narrativePageHasPhoto:
              memoryNarrativePageHasPhoto[memoryId] ?? const <bool>[],
          warnings: warnings,
          errors: errors,
        );

        if (step.photoGroupingIsManual) {
          final expectedGroups = _expectedManualRenderedPhotoGroups(
            step,
            availablePhotoIds: availablePhotoIds,
          );
          final actualGroups =
              memoryRenderedPhotoGroups[memoryId] ?? const <List<String>>[];
          if (!_samePhotoPageGroups(expectedGroups, actualGroups)) {
            errors.add(
              'manual_photo_grouping_not_preserved:$memoryId:'
              'expected_${_groupSignature(expectedGroups)}:'
              'actual_${_groupSignature(actualGroups)}',
            );
          } else {
            _diagnoseManualLayoutLocks(
              step,
              renderedLayouts:
                  memoryRenderedPhotoLayouts[memoryId] ??
                  const <
                    ({
                      List<String> photoIds,
                      TravelBookTemplateId templateId,
                      TravelBookLayoutVariant? variant,
                      PhotoLayoutBlock? layout,
                    })
                  >[],
              availablePhotoIds: availablePhotoIds,
              errors: errors,
            );
          }
        }

        if ((memoryTitleValues[memoryId]?.length ?? 0) > 1) {
          errors.add('memory_title_inconsistent:$memoryId');
        }
        if ((memoryLocationValues[memoryId]?.length ?? 0) > 1) {
          errors.add('memory_location_inconsistent:$memoryId');
        }
        if ((memoryDateValues[memoryId]?.length ?? 0) > 1) {
          errors.add('memory_date_inconsistent:$memoryId');
        }

        final expectedLabels = const TravelBookMemorySemanticResolver().resolve(
          step: step,
          memory: sourceMemoryById[memoryId],
          copy: TravelBookEditorialCopy.forLocale(localeTag),
          localeTag: localeTag,
        );
        if (!photosOnly) {
          if (!(memoryVisibleTitleValues[memoryId] ?? const <String>{})
              .contains(expectedLabels.title.trim())) {
            errors.add('memory_visible_title_missing:$memoryId');
          }
          final expectedLocation = expectedLabels.locationLabel?.trim();
          if (expectedLocation?.isNotEmpty == true &&
              !(memoryVisibleLocationValues[memoryId] ?? const <String>{})
                  .contains(expectedLocation)) {
            errors.add('memory_visible_location_missing:$memoryId');
          }
          final expectedDate = expectedLabels.dateLabel?.trim();
          if (expectedDate?.isNotEmpty == true &&
              !(memoryVisibleDateValues[memoryId] ?? const <String>{}).contains(
                expectedDate,
              )) {
            errors.add('memory_visible_date_missing:$memoryId');
          }
        }
      }
      for (final memoryId in renderedMemoryIds) {
        if (!includedMemoryIds.contains(memoryId)) {
          errors.add('unselected_memory_rendered:$memoryId');
        }
      }

      final selected = <String>{};
      final selectedOwners = <String, Set<String>>{};
      for (final step in includedSteps.values) {
        final intendedIds = resolveTravelBookSelectedPhotoIds(step);
        for (final photoId in intendedIds) {
          if (!availablePhotoIds.contains(photoId)) continue;
          selected.add(photoId);
          selectedOwners
              .putIfAbsent(photoId, () => <String>{})
              .add(step.memoryId);
        }
      }
      for (final entry in selectedOwners.entries) {
        if (entry.value.length > 1) {
          errors.add(
            'selected_photo_has_multiple_memory_owners:${entry.key}:'
            '${entry.value.toList()..sort()}',
          );
        }
      }
      for (final memoryEntry in memoryPhotoUsageByMemory.entries) {
        final renderedMemoryId = memoryEntry.key;
        for (final photoId in memoryEntry.value.keys) {
          final owners = selectedOwners[photoId];
          if (owners != null && !owners.contains(renderedMemoryId)) {
            errors.add(
              'photo_rendered_on_wrong_memory:$photoId:'
              '$renderedMemoryId:expected_${owners.toList()..sort()}',
            );
          }
        }
      }
      for (final photoId in selected) {
        final count = memoryPhotoUsage[photoId] ?? 0;
        if (count == 0) {
          errors.add('selected_photo_not_rendered:$photoId');
        } else if (count > 1) {
          errors.add('selected_photo_rendered_${count}x:$photoId');
        }
      }
      for (final entry in memoryPhotoUsage.entries) {
        if (!selected.contains(entry.key)) {
          errors.add('unselected_photo_rendered:${entry.key}');
        }
      }
    }

    return TravelBookCompositionDiagnostics(
      pageCount: pages.length,
      memoryPageCount: pages
          .where((page) => page.spec.pageKind == TravelBookPageKind.memory)
          .length,
      unavailableMediaCount: unavailableMediaCount,
      thumbnailFallbackCount: thumbnailFallbackCount,
      warnings: List<String>.unmodifiable(warnings),
      errors: List<String>.unmodifiable(errors),
      adaptiveDecisions: List<TravelBookAdaptiveMemoryDecision>.unmodifiable(
        adaptiveDecisions,
      ),
      rhythmAdjustedPageCount: rhythmAdjustedPageCount,
      rhythmTotalCost: rhythmTotalCost,
    );
  }

  List<List<String>> _expectedManualRenderedPhotoGroups(
    TravelBookEditorStepState step, {
    required Set<String> availablePhotoIds,
  }) {
    if (!step.photoGroupingIsManual) return const <List<String>>[];
    final selected = resolveTravelBookSelectedPhotoIds(
      step,
    ).where(availablePhotoIds.contains).toList(growable: false);
    final allowed = selected.toSet();
    final seen = <String>{};
    final groups = <List<String>>[];
    for (final sourceGroup in step.pageGroups) {
      final ids = <String>[
        for (final rawId in sourceGroup.photoIds)
          if (allowed.contains(rawId.trim()) && seen.add(rawId.trim()))
            rawId.trim(),
      ];
      for (
        var cursor = 0;
        cursor < ids.length;
        cursor += TravelBookPhotoGroupingService.maxPhotosPerPage
      ) {
        final end = math.min(
          cursor + TravelBookPhotoGroupingService.maxPhotosPerPage,
          ids.length,
        );
        groups.add(List<String>.unmodifiable(ids.sublist(cursor, end)));
      }
    }
    final omitted = <String>[
      for (final id in selected)
        if (seen.add(id)) id,
    ];
    for (
      var cursor = 0;
      cursor < omitted.length;
      cursor += TravelBookPhotoGroupingService.maxPhotosPerPage
    ) {
      final end = math.min(
        cursor + TravelBookPhotoGroupingService.maxPhotosPerPage,
        omitted.length,
      );
      groups.add(List<String>.unmodifiable(omitted.sublist(cursor, end)));
    }
    return List<List<String>>.unmodifiable(groups);
  }

  void _diagnoseNarrativePlacementIntent(
    TravelBookEditorStepState step, {
    required String expectedNarrative,
    required List<bool> narrativePageHasPhoto,
    required List<String> warnings,
    required List<String> errors,
  }) {
    if (expectedNarrative.isEmpty) return;

    switch (step.narrativePlacement) {
      case TravelBookNarrativePlacement.automatic:
        return;
      case TravelBookNarrativePlacement.separateTextPage:
        if (narrativePageHasPhoto.any((hasPhoto) => hasPhoto)) {
          errors.add(
            'manual_narrative_separate_not_preserved:${step.memoryId}',
          );
        }
        return;
      case TravelBookNarrativePlacement.shareWithFirstPhotoPage:
        final incompatibilityKey =
            'narrative_share_override_incompatible:${step.memoryId}';
        final explicitlyReflowed = warnings.contains(incompatibilityKey);
        if (!explicitlyReflowed &&
            (narrativePageHasPhoto.isEmpty ||
                narrativePageHasPhoto.first != true)) {
          errors.add('manual_narrative_share_not_preserved:${step.memoryId}');
        }
        return;
    }
  }

  void _diagnoseManualLayoutLocks(
    TravelBookEditorStepState step, {
    required List<
      ({
        List<String> photoIds,
        TravelBookTemplateId templateId,
        TravelBookLayoutVariant? variant,
        PhotoLayoutBlock? layout,
      })
    >
    renderedLayouts,
    required Set<String> availablePhotoIds,
    required List<String> errors,
  }) {
    if (!step.photoGroupingIsManual) return;

    final renderedBySignature =
        <
          String,
          ({
            List<String> photoIds,
            TravelBookTemplateId templateId,
            TravelBookLayoutVariant? variant,
            PhotoLayoutBlock? layout,
          })
        >{
          for (final rendered in renderedLayouts)
            _photoMembershipSignature(rendered.photoIds): rendered,
        };

    for (final group in step.pageGroups) {
      if (!group.hasLayoutOverride) continue;
      final ids = <String>[
        for (final rawId in group.photoIds)
          if (availablePhotoIds.contains(rawId.trim())) rawId.trim(),
      ];
      if (ids.isEmpty) continue;
      // Oversized legacy/corrupt groups are split by pagination. An exact
      // physical lock cannot span multiple print pages and should already have
      // been cleared by state normalization. Fail closed if one survives.
      if (ids.length > TravelBookPhotoGroupingService.maxPhotosPerPage) {
        errors.add(
          'manual_layout_lock_spans_multiple_pages:${step.memoryId}:${group.id}',
        );
        continue;
      }

      final rendered = renderedBySignature[_photoMembershipSignature(ids)];
      if (rendered == null) {
        errors.add(
          'manual_layout_lock_page_missing:${step.memoryId}:${group.id}',
        );
        continue;
      }
      final layout = rendered.layout;
      final requestedVariant = group.layoutVariantOverride;
      final requestedSinglePhotoTemplate = switch (requestedVariant) {
        TravelBookLayoutVariant.singlePhotoCard =>
          TravelBookTemplateId.memoryHeroCaption,
        TravelBookLayoutVariant.singlePhotoStory ||
        TravelBookLayoutVariant.singlePhotoStoryReversed =>
          TravelBookTemplateId.memoryStoryOpener,
        _ => null,
      };
      if (ids.length == 1 && requestedSinglePhotoTemplate != null) {
        if (rendered.templateId != requestedSinglePhotoTemplate) {
          errors.add(
            'manual_single_photo_template_not_preserved:${step.memoryId}:${group.id}:'
            'expected_${requestedSinglePhotoTemplate.name}:'
            'actual_${rendered.templateId.name}',
          );
        }
        continue;
      }
      if (layout == null) {
        errors.add(
          'manual_layout_lock_missing_resolved_layout:${step.memoryId}:${group.id}',
        );
        continue;
      }
      if (!layout.userLocked) {
        errors.add(
          'manual_layout_lock_not_marked_locked:${step.memoryId}:${group.id}',
        );
      }
      if (requestedVariant != null && rendered.variant != requestedVariant) {
        errors.add(
          'manual_layout_variant_not_preserved:${step.memoryId}:${group.id}:'
          'expected_${requestedVariant.name}:actual_${rendered.variant?.name ?? 'none'}',
        );
      }
      final requestedPlanId = group.layoutPlanIdOverride?.trim();
      if (requestedPlanId != null &&
          requestedPlanId.isNotEmpty &&
          layout.planId?.trim() != requestedPlanId) {
        errors.add(
          'manual_layout_plan_not_preserved:${step.memoryId}:${group.id}',
        );
      }
    }
  }

  bool _samePhotoPageGroups(List<List<String>> a, List<List<String>> b) {
    if (a.length != b.length) return false;
    for (var page = 0; page < a.length; page++) {
      if (a[page].length != b[page].length) return false;
      if (_photoMembershipSignature(a[page]) !=
          _photoMembershipSignature(b[page])) {
        return false;
      }
    }
    return true;
  }

  String _photoMembershipSignature(List<String> photoIds) {
    final sorted = List<String>.from(photoIds)..sort();
    return sorted.join('\u001f');
  }

  String _groupSignature(List<List<String>> groups) =>
      groups.map((group) => group.join(',')).join('|');

  String _canonicalNarrative(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  void _diagnosePhoto(
    PhotoBlock block, {
    required int pageIndex,
    required Set<String> seenOnPage,
    required List<String> errors,
  }) {
    if (block.photoId.trim().isEmpty) {
      errors.add('page_$pageIndex:empty_photo_id');
    } else if (!seenOnPage.add(block.photoId)) {
      errors.add('page_$pageIndex:duplicate_photo:${block.photoId}');
    }
    if (block.localPath.trim().isEmpty) {
      errors.add('page_$pageIndex:empty_photo_path:${block.photoId}');
    }
    if (block.width <= 0 || block.height <= 0 || block.aspectRatio <= 0) {
      errors.add('page_$pageIndex:invalid_photo_metrics:${block.photoId}');
    }
  }
}
