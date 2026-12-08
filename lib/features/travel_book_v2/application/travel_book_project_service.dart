import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/travel_book_dao.dart';
import '../../../core/media/media_work_scheduler.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/services/provider_log_sanitizer.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_source_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_adaptive_author_intent_reconciler.dart';
import 'travel_book_adaptive_memory_page_validator.dart';
import 'travel_book_composition_service.dart';
import 'travel_book_color_utils.dart';
import 'travel_book_editor_state_service.dart';
import 'travel_book_editor_state_migration_service.dart';
import 'travel_book_editor_history.dart';
import 'travel_book_generation_models.dart';
import 'travel_book_media_reference_service.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_memory_composition_options_service.dart';
import 'travel_book_pagination_service.dart';
import 'travel_book_photo_metrics_service.dart';
import 'travel_book_photo_relevance_service.dart';
import 'travel_book_render_service.dart';
import 'travel_book_rendered_layout_target.dart';
import 'travel_book_source_service.dart';
import 'travel_book_step_enrichment_service.dart';
import 'travel_book_step_text_cleanup_service.dart';

/// Deterministic test seam; production callers do not provide an observer.
enum TravelBookPublishPhase { beforeTransaction }

class TravelBookProjectService {
  static const int polarstepsMaxPages = 398;
  static const int currentEditorStateVersion =
      TravelBookEditorStateMigrationService.currentVersion;
  static const int currentGeneratorVersion = 4;
  static const int currentLayoutEngineVersion = 6;

  final _photoSignalCache =
      <String, ({String stamp, PhotoPixelSignals signals})>{};

  ResolvedTravelBookSource _memorySource(
    ResolvedTravelBookSource source,
    String id,
  ) => ResolvedTravelBookSource(
    spec: source.spec,
    summary: source.summary,
    memories: source.memories.where((m) => m.id == id).toList(),
    photosByMemory: {id: source.photosByMemory[id] ?? const []},
  );

  final TravelBookDao _dao;
  final TravelBookSourceService _sourceService;
  final TravelBookPhotoMetricsService _photoMetricsService;
  final TravelBookEditorStateService _editorStateService;
  final TravelBookEditorStateMigrationService _editorStateMigrationService;
  final TravelBookCompositionService _compositionService;
  final TravelBookRenderService _renderService;
  final TravelBookAdaptiveAuthorIntentReconciler
  _adaptiveAuthorIntentReconciler;
  final TravelBookAdaptiveMemoryPageValidator _adaptiveMemoryPageValidator;
  final TravelBookStepEnrichmentService _stepEnrichmentService;
  final TravelBookStepTextCleanupService _stepTextCleanupService;
  final TravelBookMediaReferences? _mediaReferences;
  final MediaWorkExecutor? _mediaWorkExecutor;
  final Duration _autosaveDelay;
  final Duration _autosaveRetryDelay;
  final Future<void> Function(TravelBookPublishPhase phase)? _publishObserver;
  final OperationCoordinator? _operationCoordinator;

  final Map<String, _PendingProjectSave> _pendingProjectSaves =
      <String, _PendingProjectSave>{};
  final Map<String, _PendingPageSave> _pendingPageSaves =
      <String, _PendingPageSave>{};
  final Map<String, Future<void>> _editorMutationTails =
      <String, Future<void>>{};
  final Map<String, Future<void>> _projectWriteTails = <String, Future<void>>{};
  bool _dataPlaneQuiesced = false;
  bool _allowQuiesceWrites = false;
  bool _disposed = false;
  bool _disposing = false;
  Future<void>? _disposeFuture;
  final Map<String, TravelBookEditorHistory<TravelBookEditorState>>
  _editorHistories = <String, TravelBookEditorHistory<TravelBookEditorState>>{};

  TravelBookProjectService({
    required TravelBookDao dao,
    required TravelBookSourceService sourceService,
    required TravelBookPhotoMetricsService photoMetricsService,
    TravelBookEditorStateService editorStateService =
        const TravelBookEditorStateService(),
    TravelBookEditorStateMigrationService editorStateMigrationService =
        const TravelBookEditorStateMigrationService(),
    TravelBookPaginationService paginationService =
        const TravelBookPaginationService(),
    TravelBookCompositionService? compositionService,
    TravelBookRenderService renderService = const TravelBookRenderService(),
    TravelBookAdaptiveAuthorIntentReconciler adaptiveAuthorIntentReconciler =
        const TravelBookAdaptiveAuthorIntentReconciler(),
    TravelBookAdaptiveMemoryPageValidator adaptiveMemoryPageValidator =
        const TravelBookAdaptiveMemoryPageValidator(),
    TravelBookStepEnrichmentService? stepEnrichmentService,
    TravelBookStepTextCleanupService stepTextCleanupService =
        const TravelBookStepTextCleanupService(),
    TravelBookMediaReferences? mediaReferences,
    MediaWorkExecutor? mediaWorkExecutor,
    Duration autosaveDelay = const Duration(seconds: 2),
    Duration autosaveRetryDelay = const Duration(seconds: 1),
    Future<void> Function(TravelBookPublishPhase phase)? publishObserver,
    OperationCoordinator? operationCoordinator,
  }) : _dao = dao,
       _sourceService = sourceService,
       _photoMetricsService = photoMetricsService,
       _editorStateService = editorStateService,
       _editorStateMigrationService = editorStateMigrationService,
       _compositionService =
           compositionService ??
           TravelBookCompositionService(
             structuralPagination: paginationService,
           ),
       _renderService = renderService,
       _adaptiveAuthorIntentReconciler = adaptiveAuthorIntentReconciler,
       _adaptiveMemoryPageValidator = adaptiveMemoryPageValidator,
       _stepEnrichmentService =
           stepEnrichmentService ??
           TravelBookStepEnrichmentService(
             resolveDestination: sourceService.resolveWeatherDestination,
           ),
       _stepTextCleanupService = stepTextCleanupService,
       _mediaReferences = mediaReferences,
       _mediaWorkExecutor = mediaWorkExecutor,
       _autosaveDelay = autosaveDelay,
       _autosaveRetryDelay = autosaveRetryDelay,
       _publishObserver = publishObserver,
       _operationCoordinator = operationCoordinator;

  Stream<TravelBookProject?> watchProject(String projectId) =>
      _dao.watchProject(projectId);

  Stream<List<TravelBookPage>> watchPages(String projectId) =>
      _dao.watchPagesByProject(projectId);

  Future<TravelBookProject?> getProject(String projectId) =>
      _dao.getProject(projectId);

  Future<List<TravelBookPage>> getPages(String projectId) =>
      _dao.getPagesByProject(projectId);

  Future<void> reorderProjectPages(
    String projectId,
    List<String> pageIdsInOrder,
  ) {
    return _runProjectWrite(projectId, () async {
      await _dao.transaction(() async {
        await _requireProject(projectId);
        final existingPages = await _dao.getPagesByProject(projectId);
        if (existingPages.length != pageIdsInOrder.length) {
          throw StateError('Cannot reorder pages with a mismatched page list.');
        }

        final existingIds = existingPages.map((page) => page.id).toSet();
        final reorderedIds = pageIdsInOrder.toSet();
        if (existingIds.length != reorderedIds.length ||
            !existingIds.containsAll(reorderedIds)) {
          throw StateError('Cannot reorder pages with unknown page IDs.');
        }

        final coverPages = existingPages.where(
          (page) => page.pageKind == TravelBookPageKind.cover.name,
        );
        final endingPages = existingPages.where(
          (page) =>
              page.pageKind == TravelBookPageKind.back.name ||
              page.pageKind == TravelBookPageKind.closingSummary.name,
        );
        if ((coverPages.isNotEmpty &&
                pageIdsInOrder.first != coverPages.first.id) ||
            (endingPages.isNotEmpty &&
                pageIdsInOrder.last != endingPages.last.id)) {
          throw StateError(
            'Present cover and ending pages must keep their positions.',
          );
        }

        // Adaptive generated pages are a projection of canonical EditorState;
        // they are not independent editor objects. Allowing page-level drag to
        // reorder them would create a second source of author intent and could
        // split a multi-page memory chapter. Manual pages may still move around
        // the generated sequence. Chapter order itself is changed through
        // reorderMemorySteps(), where the intent is versioned and survives
        // source refresh/regeneration.
        final byId = <String, TravelBookPage>{
          for (final page in existingPages) page.id: page,
        };
        final existingGeneratedOrder = <String>[
          for (final page in existingPages)
            if (!page.isManual) page.id,
        ];
        final requestedGeneratedOrder = <String>[
          for (final id in pageIdsInOrder)
            if (byId[id] != null && !byId[id]!.isManual) id,
        ];
        if (!_sameIdsInOrder(existingGeneratedOrder, requestedGeneratedOrder)) {
          throw StateError(
            'Generated Adaptive Travel Book pages cannot be reordered '
            'individually. Reorder memory chapters through the canonical '
            'Travel Book editor instead.',
          );
        }

        await _dao.reorderPages(pageIdsInOrder);
        await _markProjectDraftChanged(projectId);
      });
    });
  }

  Future<TravelBookPage> addManualPage({
    required String projectId,
    required TravelBookPageSpec spec,
    String? memoryId,
    int? insertIndex,
  }) {
    return _runProjectWrite(projectId, () async {
      final project = await _requireProject(projectId);
      if (_adaptiveMemoryPageValidator.isAdaptiveMemorySpec(spec)) {
        final issues = _adaptiveMemoryPageValidator.validate(
          spec,
          localeTag: project.localeTag,
        );
        if (issues.isNotEmpty) {
          throw StateError(
            'Manual Adaptive Travel Book page violates the canonical page '
            'contract: ${issues.join(', ')}',
          );
        }
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final pageId = IdGenerator.uuid();
      await _dao.transaction(() async {
        final existingPages = await _dao.getPagesByProject(projectId);
        final normalizedMemoryId = memoryId?.trim();
        if (normalizedMemoryId != null &&
            normalizedMemoryId.isNotEmpty &&
            existingPages.any(
              (page) => page.memoryId?.trim() == normalizedMemoryId,
            )) {
          throw StateError('This memory is already included in the book.');
        }
        final boundedInsertIndex = insertIndex == null
            ? _defaultManualInsertIndex(existingPages)
            : insertIndex.clamp(0, existingPages.length);
        await _dao.insertPages([
          TravelBookPagesCompanion.insert(
            id: pageId,
            projectId: projectId,
            pageNumber: boundedInsertIndex,
            pageKind: spec.pageKind.name,
            templateId: spec.templateId.name,
            memoryId: Value(memoryId),
            isManual: const Value(true),
            specJson: spec.toJsonString(),
            createdAt: now,
            updatedAt: now,
          ),
        ]);

        final reorderedIds = [
          for (final page in existingPages.take(boundedInsertIndex)) page.id,
          pageId,
          for (final page in existingPages.skip(boundedInsertIndex)) page.id,
        ];
        await _dao.reorderPages(reorderedIds);
        await _markProjectDraftChanged(projectId);
      });

      final inserted = await _dao.getPage(pageId);
      if (inserted == null) {
        throw StateError('Manual page insertion failed for $pageId.');
      }
      return inserted;
    });
  }

  /// Creates an independent, manually-owned copy immediately after [pageId].
  ///
  /// The duplicate is deliberately marked manual so a later source refresh
  /// cannot silently remove it. Structural cover/closing pages remain unique.
  Future<TravelBookPage> duplicatePage(String pageId) async {
    final initial = await _dao.getPage(pageId);
    if (initial == null) {
      throw StateError('Travel book page not found: $pageId');
    }
    return _runProjectWrite(initial.projectId, () async {
      final duplicatedPageId = IdGenerator.uuid();
      await _dao.transaction(() async {
        final source = await _dao.getPage(pageId);
        if (source == null || source.projectId != initial.projectId) {
          throw StateError(
            'Travel book page changed while duplicating: $pageId',
          );
        }
        final kind = TravelBookPageKind.values.byName(source.pageKind);
        if (kind.isStructural) {
          throw StateError('Structural pages cannot be duplicated.');
        }

        final pages = await _dao.getPagesByProject(source.projectId);
        final sourceIndex = pages.indexWhere((page) => page.id == pageId);
        if (sourceIndex < 0) {
          throw StateError('Travel book page is outside its project.');
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        await _dao.insertPages([
          TravelBookPagesCompanion.insert(
            id: duplicatedPageId,
            projectId: source.projectId,
            pageNumber: sourceIndex + 1,
            pageKind: source.pageKind,
            templateId: source.templateId,
            memoryId: Value(source.memoryId),
            isManual: const Value(true),
            specJson: source.specJson,
            createdAt: now,
            updatedAt: now,
          ),
        ]);
        await _dao.reorderPages([
          for (final page in pages.take(sourceIndex + 1)) page.id,
          duplicatedPageId,
          for (final page in pages.skip(sourceIndex + 1)) page.id,
        ]);
        await _markProjectDraftChanged(source.projectId);
      });

      final duplicate = await _dao.getPage(duplicatedPageId);
      if (duplicate == null) {
        throw StateError('Travel book page duplication failed.');
      }
      return duplicate;
    });
  }

  /// Duplicates a complete book snapshot without re-running generation.
  /// Existing source provenance, selections, overrides and rendered page specs
  /// remain readable even if the originating Trip later changes or disappears.
  Future<TravelBookProject> duplicateProject({
    required String projectId,
    required String title,
  }) async {
    final newProjectId = IdGenerator.uuid();
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Book title cannot be empty.');
    }

    await flushPendingAutosaves();
    await _dao.transaction(() async {
      final source = await _dao.getProject(projectId);
      if (source == null) {
        throw StateError('Travel book project not found: $projectId');
      }
      final selections = await _dao.getMemorySelections(projectId);
      final pages = await _dao.getPagesByProject(projectId);
      final now = DateTime.now().millisecondsSinceEpoch;
      String? editorStateJson = source.editorStateJson;
      if (editorStateJson != null && editorStateJson.trim().isNotEmpty) {
        final state = TravelBookEditorState.fromJsonString(editorStateJson);
        editorStateJson = state
            .copyWith(cover: state.cover.copyWith(title: normalizedTitle))
            .toJsonString();
      }

      await _dao.insertProject(
        source
            .toCompanion(false)
            .copyWith(
              id: Value(newProjectId),
              title: Value(normalizedTitle),
              editorStateJson: Value(editorStateJson),
              status: Value(TravelBookStatus.ready.name),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
      );
      await _dao.insertMemorySelections([
        for (final selection in selections)
          TravelBookMemorySelectionsCompanion.insert(
            projectId: newProjectId,
            memoryId: selection.memoryId,
            sortOrder: selection.sortOrder,
            isIncluded: Value(selection.isIncluded),
          ),
      ]);
      await _dao.insertPages([
        for (final page in pages)
          TravelBookPagesCompanion.insert(
            id: IdGenerator.uuid(),
            projectId: newProjectId,
            pageNumber: page.pageNumber,
            pageKind: page.pageKind,
            templateId: page.templateId,
            memoryId: Value(page.memoryId),
            isManual: Value(page.isManual),
            specJson: page.specJson,
            createdAt: now,
            updatedAt: now,
          ),
      ]);
      await _mediaReferences?.synchronizeProject(
        newProjectId,
        requireComplete: true,
      );
    });

    final duplicate = await _dao.getProject(newProjectId);
    if (duplicate == null) {
      throw StateError('Travel book project duplication failed.');
    }
    return duplicate;
  }

  Future<void> deletePage(String pageId) async {
    final initial = await _dao.getPage(pageId);
    if (initial == null) return;
    await _runProjectWrite(initial.projectId, () async {
      await _dao.transaction(() async {
        final page = await _dao.getPage(pageId);
        if (page == null) return;
        if (page.projectId != initial.projectId) {
          throw StateError('Travel book page changed while deleting: $pageId');
        }

        final kind = TravelBookPageKind.values.byName(page.pageKind);
        if (kind.isStructural) {
          throw StateError('Structural pages cannot be deleted.');
        }
        await _requireProject(page.projectId);
        if (!page.isManual && kind == TravelBookPageKind.memory) {
          throw StateError(
            'Generated Adaptive Travel Book memory pages are derived from '
            'EditorState and cannot be deleted directly. Exclude the memory '
            'or change its canonical composition instead.',
          );
        }

        await _dao.deletePage(pageId);
        await _mediaReferences?.removePageReferences(
          projectId: page.projectId,
          pageId: page.id,
        );
        final remaining = await _dao.getPagesByProject(page.projectId);
        await _dao.reorderPages(remaining.map((item) => item.id).toList());
        await _markProjectDraftChanged(page.projectId);
      });
    });
  }

  Future<TravelBookProject> createPolarstepsProject({
    required BookSourceScope sourceScope,
    required TravelBookGenerationPrefs prefs,
  }) async {
    final source = await _sourceService.resolveSource(
      sourceScope.sourceSpec,
      selectedMemoryIds: sourceScope.selectedMemoryIds,
      localeTag: prefs.localeTag,
    );
    final trip = source.summary;
    final selectedMemories = source.memories;
    if (selectedMemories.isEmpty) {
      throw StateError(
        'Cannot create a Polarsteps-style travel book without memories.',
      );
    }

    final filteredPhotosByMemory = source.photosByMemory;
    final metrics = await _ensureMetricsForPhotos(filteredPhotosByMemory);
    final resolvedPrefs = TravelBookGenerationPrefs(
      themeId: prefs.themeId,
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
      themeColorId: prefs.themeColorId,
      pageBackgroundColorHex: prefs.pageBackgroundColorHex,
      textColorHex: prefs.textColorHex,
      allowLowContrastText: prefs.allowLowContrastText,
      coverPhotoId: prefs.coverPhotoId,
      coverBackgroundColorHex: prefs.coverBackgroundColorHex,
      coverBackgroundColorIsManual: prefs.coverBackgroundColorIsManual,
      subtitle: prefs.subtitle,
      mapPagesEnabled: true,
      showStepText: prefs.showStepText,
      // Weather is enabled explicitly from Appearance after book creation.
      showWeather: false,
      bookAuthor: prefs.bookAuthor,
      titlePagePhotoId: prefs.titlePagePhotoId,
      coverTitlePosition: prefs.coverTitlePosition,
      localeTag: prefs.localeTag,
    );

    final seededState = _editorStateService.createInitialState(
      trip: trip,
      prefs: resolvedPrefs,
      memories: selectedMemories,
      photosByMemory: filteredPhotosByMemory,
      photoMetrics: metrics,
    );
    final editorState = _editorStateService.normalizeClosingDefaults(
      _cleanInteriorState(seededState),
      localeTag: resolvedPrefs.localeTag,
    );
    final theme = resolveTravelBookThemePack(
      baseThemeId: resolvedPrefs.themeId,
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
      themeColorId: resolvedPrefs.themeColorId,
    );
    final pixelSignalsByPhotoId = await _loadPhotoPixelSignals(
      filteredPhotosByMemory,
    );
    await _renderService.prepareTypography();
    final composition = _compositionService.composeProduction(
      TravelBookCompositionRequest(
        trip: trip,
        localeTag: resolvedPrefs.localeTag,
        editorState: editorState,
        theme: theme,
        memories: selectedMemories,
        photosByMemory: filteredPhotosByMemory,
        photoMetrics: metrics,
        pixelSignalsByPhotoId: pixelSignalsByPhotoId,
      ),
    );
    final generatedPages = composition.pages;
    final persistedEditorState = composition.effectiveEditorState;
    if (!_hasRenderableMemory(generatedPages)) {
      throw StateError(
        'A travel book needs at least one memory that can be rendered.',
      );
    }
    _assertPolarstepsPageBudget(generatedPages.length);

    final persistedSource = _sourceWithTitle(source.spec, trip.title);
    final now = DateTime.now().millisecondsSinceEpoch;
    final projectId = IdGenerator.uuid();
    final specs = generatedPages
        .map((page) => page.spec)
        .toList(growable: false);
    await _dao.transaction(() async {
      await _dao.insertProject(
        TravelBookProjectsCompanion.insert(
          id: projectId,
          sourceTripId: Value(persistedSource.tripId),
          sourceState: Value(persistedSource.isTrip ? 'linked' : 'snapshot'),
          sourceSnapshotJson: Value(persistedSource.toJsonString()),
          title: persistedEditorState.cover.title,
          subtitle: Value(persistedEditorState.cover.subtitle),
          themeId: resolvedPrefs.themeId.name,
          formatId: Value(TravelBookFormatId.polarstepsLandscape297x210.name),
          themeColorId: Value(resolvedPrefs.themeColorId.name),
          coverPhotoId: Value(persistedEditorState.cover.coverPhotoId),
          titleAlignment: const Value('left'),
          coverTitlePosition: Value(
            persistedEditorState.cover.titlePosition.name,
          ),
          bookAuthor: Value(persistedEditorState.titlePage.author),
          titlePagePhotoId: Value(
            persistedEditorState.titlePage.profilePhotoId,
          ),
          localeTag: resolvedPrefs.localeTag,
          mapPagesEnabled: const Value(true),
          showStepText: Value(persistedEditorState.settings.showStepText),
          editorStateJson: Value(persistedEditorState.toJsonString()),
          editorStateVersion: const Value(currentEditorStateVersion),
          generatorVersion: const Value(currentGeneratorVersion),
          layoutEngineVersion: const Value(currentLayoutEngineVersion),
          draftRevision: const Value(1),
          generatedRevision: const Value(1),
          exportedRevision: const Value(0),
          lastGeneratedSpecJsonHash: Value(_hashSpecs(specs)),
          previewState: Value(TravelBookPreviewState.ready.name),
          status: Value(TravelBookStatus.ready.name),
          createdAt: now,
          updatedAt: now,
          lastGeneratedAt: Value(now),
        ),
      );

      await _syncSelectionsFromState(projectId, persistedEditorState);
      await _replaceProjectPages(
        projectId,
        _buildFreshPageDrafts(generatedPages),
      );
      await _mediaReferences?.synchronizeProject(
        projectId,
        requireComplete: true,
      );
    });

    final created = await _dao.getProject(projectId);
    if (created == null) {
      throw StateError('Travel book project creation failed for $projectId.');
    }
    return created;
  }

  Future<TravelBookGenerationResult> generateProject(String projectId) =>
      saveAndGenerate(projectId);

  Future<TravelBookGenerationResult> regenerateProject(String projectId) =>
      saveAndGenerate(projectId);

  Future<TravelBookEditorState> getEditorState(String projectId) async {
    final project = await _requireProject(projectId);
    final state = await _loadPolarstepsEditorState(project);
    return state;
  }

  Future<TravelBookEditorState> saveEditorStateDraft(
    String projectId,
    TravelBookEditorState state, {
    bool recordHistory = true,
  }) => _runProjectWrite(
    projectId,
    () => _saveEditorStateDraft(projectId, state, recordHistory: recordHistory),
  );

  Future<TravelBookEditorState> _saveEditorStateDraft(
    String projectId,
    TravelBookEditorState state, {
    required bool recordHistory,
  }) async {
    final project = await _requireProject(projectId);
    final current = await _loadPolarstepsEditorState(project);
    final migratedState = _editorStateMigrationService.migrate(state);
    if (recordHistory) {
      _historyFor(projectId).record(
        before: current,
        after: migratedState,
        equals: current.toJsonString() == migratedState.toJsonString(),
      );
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final nextDraftRevision =
        math.max(project.draftRevision, project.generatedRevision) + 1;
    await _observePublishPhase();
    await _dao.transaction(() async {
      await _requireExpectedRevision(projectId, project);
      await _syncSelectionsFromState(projectId, migratedState);
      await _dao.updateProject(
        projectId,
        TravelBookProjectsCompanion(
          title: Value(migratedState.cover.title),
          subtitle: Value(migratedState.cover.subtitle),
          themeColorId: Value(migratedState.settings.themeColorId.name),
          coverPhotoId: Value(migratedState.cover.coverPhotoId),
          coverTitlePosition: Value(migratedState.cover.titlePosition.name),
          bookAuthor: Value(migratedState.titlePage.author),
          titlePagePhotoId: Value(migratedState.titlePage.profilePhotoId),
          showStepText: Value(migratedState.settings.showStepText),
          editorStateJson: Value(migratedState.toJsonString()),
          editorStateVersion: Value(migratedState.version),
          draftRevision: Value(nextDraftRevision),
          previewState: Value(
            nextDraftRevision == project.generatedRevision
                ? TravelBookPreviewState.ready.name
                : TravelBookPreviewState.stale.name,
          ),
          updatedAt: Value(now),
        ),
      );
      await _mediaReferences?.synchronizeProject(
        projectId,
        requireComplete: true,
      );
    });
    final saved = await _dao.getProject(projectId);
    if (saved == null) {
      throw StateError('Travel book project not found after draft save.');
    }
    return _loadPolarstepsEditorState(saved);
  }

  bool canUndoEditor(String projectId) => _historyFor(projectId).canUndo;

  bool canRedoEditor(String projectId) => _historyFor(projectId).canRedo;

  Future<TravelBookEditorState?> undoEditor(String projectId) async {
    final current = await getEditorState(projectId);
    final previous = _historyFor(projectId).undo(current);
    if (previous == null) return null;
    return saveEditorStateDraft(projectId, previous, recordHistory: false);
  }

  Future<TravelBookEditorState?> redoEditor(String projectId) async {
    final current = await getEditorState(projectId);
    final next = _historyFor(projectId).redo(current);
    if (next == null) return null;
    return saveEditorStateDraft(projectId, next, recordHistory: false);
  }

  void clearEditorHistory(String projectId) =>
      _editorHistories.remove(projectId);

  TravelBookEditorHistory<TravelBookEditorState> _historyFor(
    String projectId,
  ) => _editorHistories.putIfAbsent(projectId, TravelBookEditorHistory.new);

  Future<TravelBookGenerationResult> saveAndGenerate(String projectId) async {
    final project = await _requireProject(projectId);

    debugPrint(
      '[TravelBook][generation.start] project=$projectId '
      'draftRevision=${project.draftRevision} '
      'generatedRevision=${project.generatedRevision}',
    );

    await _dao.updateProject(
      projectId,
      TravelBookProjectsCompanion(
        status: Value(TravelBookStatus.generating.name),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );

    try {
      final selectedMemoryIds = await _loadProjectMemoryIds(projectId);
      final source = await _loadProjectSource(
        project,
        selectedMemoryIds: selectedMemoryIds,
      );
      final trip = source.summary;
      final selectedMemories = source.memories;
      final filteredPhotosByMemory = source.photosByMemory;
      final metrics = await _ensureMetricsForPhotos(filteredPhotosByMemory);
      final rawState = await _loadPolarstepsEditorState(project);
      final syncedState = _editorStateService.syncWithSource(
        state: rawState,
        trip: trip,
        prefs: _prefsFromProject(project),
        memories: selectedMemories,
        photosByMemory: filteredPhotosByMemory,
        photoMetrics: metrics,
      );
      final cleanedState = _cleanInteriorState(syncedState);
      final enrichedState = _editorStateService.normalizeClosingDefaults(
        cleanedState,
        localeTag: project.localeTag,
      );

      // Adaptive V4 has one durable author-intent source: EditorState. Older
      // builds could store text/photo edits directly in generated page specs.
      // Import those edits *before* pagination so longer prose can reflow and
      // changed media can be solved again instead of bypassing the engine as a
      // post-compose overlay.
      final existingPagesForIntent = await _dao.getPagesByProject(projectId);
      final persistedIntentPages = <TravelBookAdaptiveAuthorIntentPage>[];
      for (final page in existingPagesForIntent) {
        final spec = _tryParseSpec(page.specJson);
        if (spec == null) continue;
        persistedIntentPages.add(
          TravelBookAdaptiveAuthorIntentPage(
            pageNumber: page.pageNumber,
            memoryId: page.memoryId,
            isManual: page.isManual,
            spec: spec,
          ),
        );
      }
      final authorIntent = _adaptiveAuthorIntentReconciler.reconcile(
        state: enrichedState,
        persistedPages: persistedIntentPages,
      );
      final effectiveState = authorIntent.state;
      if (!effectiveState.steps.any((step) => step.included)) {
        throw StateError('A travel book needs at least one included memory.');
      }

      final theme = _resolveProjectTheme(project, effectiveState);
      final pixelSignalsByPhotoId = await _loadPhotoPixelSignals(
        filteredPhotosByMemory,
      );
      await _renderService.prepareTypography();
      final composition = _compositionService.composeProduction(
        TravelBookCompositionRequest(
          trip: trip,
          localeTag: project.localeTag,
          editorState: effectiveState,
          theme: theme,
          memories: selectedMemories,
          photosByMemory: filteredPhotosByMemory,
          photoMetrics: metrics,
          pixelSignalsByPhotoId: pixelSignalsByPhotoId,
        ),
      );
      final generatedPages = composition.pages;
      final composedState = composition.effectiveEditorState;
      if (!_hasRenderableMemory(generatedPages)) {
        throw StateError(
          'A travel book needs at least one memory that can be rendered.',
        );
      }
      final preparedPhotoBlocksByMemory = _preparedPhotoBlocksByMemory(
        composition,
      );
      _assertPolarstepsPageBudget(generatedPages.length);
      final syncedChanged =
          composedState.toJsonString() != rawState.toJsonString();
      final nextRevision = syncedChanged
          ? math.max(project.draftRevision, project.generatedRevision) + 1
          : math.max(project.draftRevision, 1);
      final now = DateTime.now().millisecondsSinceEpoch;
      late List<_PersistedPageDraft> publishedDrafts;
      await _observePublishPhase();
      await _dao.transaction(() async {
        await _requireExpectedRevision(projectId, project);
        // Pages, source selections, revision/status and catalogue ownership
        // describe one published Book revision. No external preparation is
        // performed in this transaction.
        publishedDrafts = _mergeWithExistingPages(
          projectId: projectId,
          generatedPages: generatedPages,
          existingPages: existingPagesForIntent,
          adaptiveLocaleTag: project.localeTag,
          renderablePhotoIdsByMemory: <String, Set<String>>{
            for (final entry in preparedPhotoBlocksByMemory.entries)
              entry.key: entry.value.keys.toSet(),
          },
          preparedPhotoBlocksByMemory: preparedPhotoBlocksByMemory,
        );
        // The persisted book is the canonical generated revision. Manual pages
        // and hydrated page-level author overrides are part of that revision,
        // so page budget, freshness hash and the method result must describe
        // this exact merged snapshot rather than the pre-merge engine draft.
        _assertPolarstepsPageBudget(publishedDrafts.length);
        await _replaceProjectPages(projectId, publishedDrafts);
        await _syncSelectionsFromState(projectId, composedState);
        await _dao.updateProject(
          projectId,
          TravelBookProjectsCompanion(
            title: Value(composedState.cover.title),
            subtitle: Value(composedState.cover.subtitle),
            themeColorId: Value(composedState.settings.themeColorId.name),
            coverPhotoId: Value(composedState.cover.coverPhotoId),
            coverTitlePosition: Value(composedState.cover.titlePosition.name),
            bookAuthor: Value(composedState.titlePage.author),
            titlePagePhotoId: Value(composedState.titlePage.profilePhotoId),
            showStepText: Value(composedState.settings.showStepText),
            editorStateJson: Value(composedState.toJsonString()),
            editorStateVersion: Value(composedState.version),
            generatorVersion: const Value(currentGeneratorVersion),
            layoutEngineVersion: const Value(currentLayoutEngineVersion),
            draftRevision: Value(nextRevision),
            generatedRevision: Value(nextRevision),
            lastGeneratedSpecJsonHash: Value(
              _hashSpecs([for (final page in publishedDrafts) page.spec]),
            ),
            previewState: Value(TravelBookPreviewState.ready.name),
            status: Value(TravelBookStatus.ready.name),
            updatedAt: Value(now),
            lastGeneratedAt: Value(now),
          ),
        );
        await _mediaReferences?.synchronizeProject(
          projectId,
          requireComplete: true,
        );
      });
      final result = TravelBookGenerationResult(
        pages: _generatedPagesFromDrafts(publishedDrafts),
        warnings: _generationWarningsFromComposition(
          composition,
          additionalWarnings: authorIntent.diagnostics,
        ),
      );
      _logGenerationResult(projectId, result);
      return result;
    } on _TravelBookStaleRevisionError catch (error, stackTrace) {
      // A newer coherent revision already won. The stale operation must not
      // mutate that revision's status/preview while reporting its own conflict.
      _logGenerationFailure(
        projectId,
        error,
        stackTrace,
        phase: 'stale-revision',
      );
      rethrow;
    } catch (error, stackTrace) {
      _logGenerationFailure(
        projectId,
        error,
        stackTrace,
        phase: 'compose-publish',
      );
      await _markFailedIfRevisionStillCurrent(
        projectId,
        project,
        markPreviewStale: true,
      );
      rethrow;
    }
  }

  void _logGenerationResult(
    String projectId,
    TravelBookGenerationResult result,
  ) {
    debugPrint(
      '[TravelBook][generation.completed] project=$projectId '
      'pages=${result.pages.length} warnings=${result.warnings.length}',
    );
    PrivacyDiagnostics.event(
      'travel_book_generation_completed',
      count: result.warnings.length,
    );
    for (var index = 0; index < result.warnings.length; index++) {
      final warning = result.warnings[index];
      debugPrint(
        '[TravelBook][generation.warning] project=$projectId '
        'index=${index + 1}/${result.warnings.length} '
        'code=${warning.code} '
        'detail=${ProviderLogSanitizer.redact(warning.message)}',
      );
    }
  }

  void _logGenerationFailure(
    String projectId,
    Object error,
    StackTrace stackTrace, {
    required String phase,
  }) {
    debugPrint(
      '[TravelBook][generation.failed] project=$projectId phase=$phase '
      'type=${error.runtimeType} '
      'detail=${ProviderLogSanitizer.boundedErrorDetail(error)}',
    );
    PrivacyDiagnostics.error(
      'travel_book_generation_failed',
      error,
      stackTrace,
      operationId: projectId,
      lifecyclePhase: phase,
    );
  }

  Future<TravelBookEditorState> updateCoverConfig(
    String projectId,
    TravelBookCoverConfig cover,
  ) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.updateCover(current, cover),
    );
  });

  /// Persists the editor's title field as it changes. The key-scoped tail
  /// keeps rapid keystrokes ordered, so an older database completion cannot
  /// restore a previous title over the latest text.
  Future<TravelBookEditorState> updateCoverTitle(
    String projectId,
    String rawTitle,
  ) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    final title = rawTitle.trim();
    if (title.isEmpty || title == current.cover.title) return current;
    return saveEditorStateDraft(
      projectId,
      _editorStateService.updateCover(
        current,
        current.cover.copyWith(title: title),
      ),
    );
  });

  Future<TravelBookEditorState> _enqueueEditorMutation(
    String projectId,
    Future<TravelBookEditorState> Function() mutation,
  ) {
    final previous = _editorMutationTails[projectId] ?? Future<void>.value();
    late final Future<void> tail;
    final queued = previous.then((_) => mutation());
    tail = queued.then<void>((_) {}, onError: (_, _) {});
    _editorMutationTails[projectId] = tail;
    unawaited(
      tail.then((_) {
        if (identical(_editorMutationTails[projectId], tail)) {
          _editorMutationTails.remove(projectId);
        }
      }),
    );
    return queued;
  }

  Future<TravelBookEditorState> updateTitlePageConfig(
    String projectId,
    TravelBookTitlePageConfig titlePage,
  ) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.updateTitlePage(current, titlePage),
    );
  });

  Future<TravelBookEditorState> updateBookSettings(
    String projectId,
    TravelBookBookSettings settings,
  ) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    var next = _editorStateService.updateSettings(current, settings);
    if (!current.settings.showWeather && settings.showWeather) {
      final project = await _requireProject(projectId);
      try {
        final source = await _loadProjectSource(
          project,
          selectedMemoryIds: await _loadProjectMemoryIds(projectId),
        );
        next = await _stepEnrichmentService.enrichState(
          state: next,
          memories: source.memories,
          localeTag: project.localeTag,
        );
      } catch (_) {
        // Weather and its local source lookup are optional. Keep the user's
        // setting and book editable when enrichment cannot be completed.
      }
    }
    return saveEditorStateDraft(projectId, next);
  });

  /// Persists removal of a generated fixed page so regeneration cannot bring
  /// it back. Memory pages remain governed by chapter inclusion/composition.
  Future<TravelBookEditorState> excludeGeneratedTemplate(
    String projectId,
    TravelBookTemplateId templateId,
  ) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.excludeGeneratedTemplate(current, templateId),
    );
  });

  /// Restores a previously removed generated fixed page without changing any
  /// other editor intent or rebuilding the generation pipeline.
  Future<TravelBookEditorState> includeGeneratedTemplate(
    String projectId,
    TravelBookTemplateId templateId,
  ) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.includeGeneratedTemplate(current, templateId),
    );
  });

  // -----------------------------------------------------------------------
  // Canonical memory-author-intent API
  // -----------------------------------------------------------------------
  // Presentation code should persist memory semantics and chapter/photo-page
  // intent through these methods instead of mutating generated TextBlock /
  // PhotoBlock page specs. Adaptive V4 can then reflow safely before rendering.

  Future<TravelBookEditorState> updateMemoryTitle(
    String projectId, {
    required String memoryId,
    required String title,
  }) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.updateMemoryTitle(
        current,
        memoryId: memoryId,
        title: title,
      ),
    );
  });

  Future<TravelBookEditorState> updateMemoryNote(
    String projectId, {
    required String memoryId,
    String? note,
  }) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.updateMemoryNote(
        current,
        memoryId: memoryId,
        note: note,
      ),
    );
  });

  Future<TravelBookEditorState> updateMemoryLocationLabel(
    String projectId, {
    required String memoryId,
    String? locationLabel,
  }) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.updateMemoryLocationLabel(
        current,
        memoryId: memoryId,
        locationLabel: locationLabel,
      ),
    );
  });

  Future<TravelBookEditorState> updateMemoryDateLabel(
    String projectId, {
    required String memoryId,
    String? dateLabel,
  }) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.updateMemoryDateLabel(
        current,
        memoryId: memoryId,
        dateLabel: dateLabel,
      ),
    );
  });

  Future<TravelBookEditorState> resetMemoryTitleToSource(
    String projectId, {
    required String memoryId,
  }) => _resetMemorySemanticToSource(
    projectId,
    (state) =>
        _editorStateService.resetMemoryTitleToSource(state, memoryId: memoryId),
  );

  Future<TravelBookEditorState> resetMemoryNoteToSource(
    String projectId, {
    required String memoryId,
  }) => _resetMemorySemanticToSource(
    projectId,
    (state) =>
        _editorStateService.resetMemoryNoteToSource(state, memoryId: memoryId),
  );

  Future<TravelBookEditorState> resetMemoryLocationToSource(
    String projectId, {
    required String memoryId,
  }) => _resetMemorySemanticToSource(
    projectId,
    (state) => _editorStateService.resetMemoryLocationToSource(
      state,
      memoryId: memoryId,
    ),
  );

  Future<TravelBookEditorState> resetMemoryDateToSource(
    String projectId, {
    required String memoryId,
  }) => _resetMemorySemanticToSource(
    projectId,
    (state) =>
        _editorStateService.resetMemoryDateToSource(state, memoryId: memoryId),
  );

  Future<TravelBookEditorState> reorderMemorySteps(
    String projectId,
    List<String> memoryIdsInOrder,
  ) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.reorderMemories(current, memoryIdsInOrder),
    );
  });

  Future<TravelBookEditorState> resetMemoryOrderToSource(String projectId) =>
      _enqueueEditorMutation(projectId, () async {
        final project = await _requireProject(projectId);
        final current = _editorStateService.resetMemoryOrderToSource(
          await _loadPolarstepsEditorState(project),
        );
        final synced = await _syncEditorStateFromCurrentSource(
          project,
          current,
        );
        return saveEditorStateDraft(projectId, synced);
      });

  Future<TravelBookEditorState> setPhotoGroupHero(
    String projectId, {
    required String memoryId,
    required String groupId,
    String? photoId,
  }) => _enqueueEditorMutation(projectId, () async {
    final project = await _requireProject(projectId);
    final current = await _loadPolarstepsEditorState(project);
    final selectedMemoryIds = await _loadProjectMemoryIds(projectId);
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedMemoryIds,
    );
    final metrics = await _ensureMetricsForPhotos(source.photosByMemory);
    final prepared = _compositionService.prepareAdaptiveInputs(
      editorState: current,
      photosByMemory: source.photosByMemory,
      photoMetrics: metrics,
    );
    return saveEditorStateDraft(
      projectId,
      _editorStateService.setPhotoGroupHero(
        prepared.editorState,
        memoryId: memoryId,
        groupId: groupId,
        photoMetrics: prepared.photoMetrics,
        photoId: photoId,
      ),
    );
  });

  /// Returns exact, strict editor-compatible layouts for one canonical photo
  /// page. Source lookup and media metrics stay inside the project boundary so
  /// presentation code cannot accidentally advertise geometry the renderer
  /// would reject.
  Future<List<TravelBookCompatiblePhotoLayoutOption>>
  compatiblePhotoPageLayoutOptions(
    String projectId, {
    required String memoryId,
    required String groupId,
  }) async {
    final project = await _requireProject(projectId);
    final current = await _loadPolarstepsEditorState(project);
    final selectedMemoryIds = await _loadProjectMemoryIds(projectId);
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedMemoryIds,
    );
    final metrics = await _ensureMetricsForPhotos(source.photosByMemory);
    final prepared = _compositionService.prepareAdaptiveInputs(
      editorState: current,
      photosByMemory: source.photosByMemory,
      photoMetrics: metrics,
    );
    return _editorStateService.compatiblePhotoPageLayoutOptions(
      prepared.editorState,
      memoryId: memoryId,
      groupId: groupId,
      photoMetrics: prepared.photoMetrics,
    );
  }

  /// Resolve choices from persisted visible pages, without changing the draft.
  Future<
    ({
      List<TravelBookCompatiblePhotoLayoutOption> options,
      String? selectedPlanId,
      int revision,
    })
  >
  renderedPageLayoutOptions(
    String projectId, {
    required String pageId,
    required String expectedSpecJson,
  }) async {
    final project = await _requireProject(projectId);
    if (project.draftRevision != project.generatedRevision) {
      throw StateError(
        'Regenerate the current draft before choosing a layout.',
      );
    }
    final current = await _loadPolarstepsEditorState(project);
    final target = TravelBookRenderedLayoutTarget.resolve(
      state: current,
      pages: await _dao.getPagesByProject(projectId),
      pageId: pageId,
      expectedSpecJson: expectedSpecJson,
    );
    final fullSource = await _loadProjectSource(
      project,
      selectedMemoryIds: await _loadProjectMemoryIds(projectId),
    );
    final source = _memorySource(fullSource, target.memoryId);
    final metrics = await _ensureMetricsForPhotos(source.photosByMemory);
    final options = _editorStateService.compatiblePhotoPageLayoutOptions(
      target.state,
      memoryId: target.memoryId,
      groupId: target.group.id,
      photoMetrics: metrics,
    );
    final pages = await _dao.getPagesByProject(projectId);
    await _renderService.prepareTypography();
    final pixelSignals = await _loadPhotoPixelSignals(source.photosByMemory);
    final safeOptions = <TravelBookCompatiblePhotoLayoutOption>[];
    for (final option in options) {
      final next = _editorStateService.setPhotoGroupLayoutPlan(
        target.state,
        memoryId: target.memoryId,
        groupId: target.group.id,
        planId: option.planId,
        photoMetrics: metrics,
      );
      TravelBookPageSpec? previewSpec;
      if (_layoutPreservesPageContents(
        pageId: pageId,
        onValidatedPage: (spec) => previewSpec = spec,
        project: project,
        state: next.copyWith(
          steps: next.steps
              .where((s) => s.memoryId == target.memoryId)
              .toList(),
        ),
        source: source,
        metrics: metrics,
        pages: pages.where((p) => p.memoryId == target.memoryId).toList(),
        pixelSignals: pixelSignals,
      )) {
        safeOptions.add(
          previewSpec != null
              ? TravelBookCompatiblePhotoLayoutOption(
                  planId: option.planId,
                  variant: option.variant,
                  slotPhotoIds: option.slotPhotoIds,
                  rects: option.rects,
                  stageAspectRatio: option.stageAspectRatio,
                  usedAreaRatio: option.usedAreaRatio,
                  totalCost: option.totalCost,
                  previewSpec: previewSpec,
                  previewTheme: _resolveProjectTheme(project, next),
                )
              : option,
        );
      }
    }
    return (
      options: safeOptions,
      selectedPlanId:
          target.group.layoutPlanIdOverride ??
          TravelBookCompatiblePhotoLayoutOption.planIdForSingleVariant(
            target.group.layoutVariantOverride,
          ),
      revision: project.draftRevision,
    );
  }

  Future<TravelBookEditorState> setRenderedPageLayoutPlan(
    String projectId, {
    required String pageId,
    required String expectedSpecJson,
    required int expectedRevision,
    required String planId,
  }) => _enqueueEditorMutation(projectId, () async {
    final project = await _requireProject(projectId);
    if (project.draftRevision != expectedRevision ||
        project.generatedRevision != expectedRevision) {
      throw StateError('The draft changed. Reload layout choices.');
    }
    final target = TravelBookRenderedLayoutTarget.resolve(
      state: await _loadPolarstepsEditorState(project),
      pages: await _dao.getPagesByProject(projectId),
      pageId: pageId,
      expectedSpecJson: expectedSpecJson,
    );
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: await _loadProjectMemoryIds(projectId),
    );
    final metrics = await _ensureMetricsForPhotos(source.photosByMemory);
    final next = _editorStateService.setPhotoGroupLayoutPlan(
      target.state,
      memoryId: target.memoryId,
      groupId: target.group.id,
      planId: planId,
      photoMetrics: metrics,
    );
    await _renderService.prepareTypography();
    if (!_layoutPreservesPageContents(
      pageId: pageId,
      project: project,
      state: next,
      source: source,
      metrics: metrics,
      pages: await _dao.getPagesByProject(projectId),
      pixelSignals: await _loadPhotoPixelSignals(source.photosByMemory),
    )) {
      throw StateError('Layout would move content between pages.');
    }
    return saveEditorStateDraft(projectId, next);
  });

  // Layout choices must obey the same measured pagination as production.
  // Compare every memory page, including exact narrative chunks and metadata;
  // a geometrically valid photo plan alone is not a page-local layout.
  bool _layoutPreservesPageContents({
    void Function(TravelBookPageSpec)? onValidatedPage,
    required String pageId,
    required TravelBookProject project,
    required TravelBookEditorState state,
    required ResolvedTravelBookSource source,
    required Map<String, PhotoMetrics> metrics,
    required List<TravelBookPage> pages,
    required Map<String, PhotoPixelSignals> pixelSignals,
  }) {
    try {
      final result = _compositionService.composeProduction(
        TravelBookCompositionRequest(
          trip: source.summary,
          localeTag: project.localeTag,
          editorState: state,
          theme: _resolveProjectTheme(project, state),
          memories: source.memories,
          photosByMemory: source.photosByMemory,
          photoMetrics: metrics,
          pixelSignalsByPhotoId: pixelSignals,
        ),
      );
      if (result.diagnostics.hasErrors) return false;
      final before = pages
          .where((p) => !p.isManual && p.memoryId != null)
          .toList();
      final after = result.pages.where((p) => p.memoryId != null).toList();
      if (before.length != after.length) return false;
      for (var i = 0; i < before.length; i++) {
        final original = TravelBookPageSpec.fromJsonString(before[i].specJson);
        if (_pageContentSignature(before[i].memoryId, original) !=
            _pageContentSignature(after[i].memoryId, after[i].spec)) {
          return false;
        }
        // Only the selected page may change geometry or template.
        if (before[i].id != pageId &&
            _pageGeometrySignature(original) !=
                _pageGeometrySignature(after[i].spec)) {
          return false;
        }
      }
      final selectedIndex = before.indexWhere((p) => p.id == pageId);
      if (selectedIndex >= 0) onValidatedPage?.call(after[selectedIndex].spec);
      return true;
    } on StateError {
      return false;
    } on ArgumentError {
      return false;
    }
  }

  String _pageGeometrySignature(TravelBookPageSpec spec) => jsonEncode([
    spec.templateId.name,
    spec.layoutVariant?.name,
    for (final block in spec.blocks)
      if (block is PhotoLayoutBlock)
        (Map<String, dynamic>.from(block.toJson())..remove('userLocked'))
      else if (block is MemorySurfacePolicyBlock)
        block.toJson()
      else if (block is PhotoBlock)
        [block.slot, block.photoId]
      else if (block is PhotoGridBlock)
        [
          for (final photo in block.photos) [photo.slot, photo.photoId],
        ],
  ]);

  String _pageContentSignature(String? memoryId, TravelBookPageSpec spec) {
    final content = <String>[];
    for (final block in spec.blocks) {
      if (block is PhotoLayoutBlock) continue;
      if (block is MemorySurfacePolicyBlock) {
        content.add(jsonEncode({'showMetadata': block.showMetadata}));
      } else if (block is PhotoBlock) {
        content.add(
          jsonEncode(
            Map<String, dynamic>.from(block.toJson())
              ..remove('slot')
              ..remove('source'),
          ),
        );
      } else if (block is PhotoGridBlock) {
        for (final photo in block.photos) {
          content.add(
            jsonEncode(
              Map<String, dynamic>.from(photo.toJson())
                ..remove('slot')
                ..remove('source'),
            ),
          );
        }
      } else {
        content.add(jsonEncode(block.toJson()));
      }
    }
    content.sort();
    return jsonEncode([memoryId, spec.pageKind.name, content]);
  }

  /// Persists one exact solver plan after revalidating it against current
  /// source media. This is a narrow facade over the existing author-intent
  /// fields; it does not introduce another layout state model.
  Future<TravelBookEditorState> setPhotoGroupLayoutPlan(
    String projectId, {
    required String memoryId,
    required String groupId,
    required String planId,
  }) => _enqueueEditorMutation(projectId, () async {
    final project = await _requireProject(projectId);
    final current = await _loadPolarstepsEditorState(project);
    final selectedMemoryIds = await _loadProjectMemoryIds(projectId);
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedMemoryIds,
    );
    final metrics = await _ensureMetricsForPhotos(source.photosByMemory);
    final prepared = _compositionService.prepareAdaptiveInputs(
      editorState: current,
      photosByMemory: source.photosByMemory,
      photoMetrics: metrics,
    );
    final next = _editorStateService.setPhotoGroupLayoutPlan(
      prepared.editorState,
      memoryId: memoryId,
      groupId: groupId,
      planId: planId,
      photoMetrics: prepared.photoMetrics,
    );
    return saveEditorStateDraft(projectId, next);
  });

  Future<TravelBookEditorState> clearPhotoGroupLayoutPlan(
    String projectId, {
    required String memoryId,
    required String groupId,
  }) => _enqueueEditorMutation(projectId, () async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.clearPhotoGroupLayoutVariant(
        current,
        memoryId: memoryId,
        groupId: groupId,
      ),
    );
  });

  Future<TravelBookEditorState> _resetMemorySemanticToSource(
    String projectId,
    TravelBookEditorState Function(TravelBookEditorState state) release,
  ) => _enqueueEditorMutation(projectId, () async {
    final project = await _requireProject(projectId);
    final released = release(await _loadPolarstepsEditorState(project));
    // Reset is immediate from the editor's point of view: once source owns the
    // field again, refresh the source snapshot now instead of leaving stale
    // authored text visible until the next regenerate.
    final synced = await _syncEditorStateFromCurrentSource(project, released);
    return saveEditorStateDraft(projectId, synced);
  });

  Future<TravelBookEditorState> _syncEditorStateFromCurrentSource(
    TravelBookProject project,
    TravelBookEditorState state,
  ) async {
    final selectedMemoryIds = await _loadProjectMemoryIds(project.id);
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedMemoryIds,
    );
    final metrics = await _ensureMetricsForPhotos(source.photosByMemory);
    return _editorStateService.syncWithSource(
      state: state,
      trip: source.summary,
      prefs: _prefsFromProject(project),
      memories: source.memories,
      photosByMemory: source.photosByMemory,
      photoMetrics: metrics,
    );
  }

  /// Changes the complete editorial system, not merely its accent colour.
  /// The current pages remain visible until the user explicitly refreshes the
  /// preview, making this reversible and preventing a surprise reflow while
  /// they are editing a chapter.
  Future<void> updateEditorialTheme(
    String projectId,
    TravelBookThemeId themeId,
  ) async {
    await _runProjectWrite(projectId, () async {
      final project = await _requireProject(projectId);
      if (project.themeId == themeId.name) return;
      final nextRevision =
          math.max(project.draftRevision, project.generatedRevision) + 1;
      await _dao.updateProject(
        projectId,
        TravelBookProjectsCompanion(
          themeId: Value(themeId.name),
          draftRevision: Value(nextRevision),
          previewState: Value(TravelBookPreviewState.stale.name),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );
    });
  }

  /// Updates the existing summary-map generation preference through the same
  /// revision lane used by other book-wide appearance choices.
  Future<void> updateMapPagesEnabled(String projectId, bool enabled) async {
    await _runProjectWrite(projectId, () async {
      final project = await _requireProject(projectId);
      if (project.mapPagesEnabled != enabled) {
        final nextRevision =
            math.max(project.draftRevision, project.generatedRevision) + 1;
        await _dao.updateProject(
          projectId,
          TravelBookProjectsCompanion(
            mapPagesEnabled: Value(enabled),
            draftRevision: Value(nextRevision),
            previewState: Value(TravelBookPreviewState.stale.name),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ),
        );
      }
    });
    // Adaptive composition consumes fixed-page inclusion from EditorState.
    // Keep that canonical author-intent source synchronized with the project
    // preference so the switch changes the regenerated PDF, not only the UI.
    await _enqueueEditorMutation(projectId, () async {
      final current = await getEditorState(projectId);
      final next = enabled
          ? _editorStateService.includeGeneratedTemplate(
              current,
              TravelBookTemplateId.summaryWorldMap,
            )
          : _editorStateService.excludeGeneratedTemplate(
              current,
              TravelBookTemplateId.summaryWorldMap,
            );
      if (next.toJsonString() == current.toJsonString()) return current;
      return saveEditorStateDraft(projectId, next);
    });
  }

  Future<TravelBookEditorState> toggleStepIncluded(
    String projectId, {
    required String memoryId,
    required bool included,
  }) async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.toggleStepIncluded(
        current,
        memoryId: memoryId,
        included: included,
      ),
    );
  }

  /// Adds a memory as a canonical generated chapter while retaining the
  /// project's original Trip/date/place source as provenance.
  Future<TravelBookEditorState> addMemoryToBook(
    String projectId, {
    required String memoryId,
  }) => _enqueueEditorMutation(projectId, () async {
    final normalizedId = memoryId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(memoryId, 'memoryId');
    }
    final project = await _requireProject(projectId);
    final current = await _loadPolarstepsEditorState(project);
    for (final step in current.steps) {
      if (step.memoryId != normalizedId) continue;
      if (step.included) {
        throw StateError('This memory is already included in the book.');
      }
      return saveEditorStateDraft(
        projectId,
        _editorStateService.toggleStepIncluded(
          current,
          memoryId: normalizedId,
          included: true,
        ),
      );
    }

    final selectedIds = <String>{
      ...?await _loadProjectMemoryIds(projectId),
      normalizedId,
    };
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedIds,
    );
    if (!source.memories.any((memory) => memory.id == normalizedId)) {
      throw StateError('Memory is unavailable: $normalizedId');
    }
    final metrics = await _ensureMetricsForPhotos(source.photosByMemory);
    final synced = _editorStateService.syncWithSource(
      state: current,
      trip: source.summary,
      prefs: _prefsFromProject(project),
      memories: source.memories,
      photosByMemory: source.photosByMemory,
      photoMetrics: metrics,
    );
    return saveEditorStateDraft(projectId, synced);
  });

  Future<TravelBookEditorState> togglePhotoIncluded(
    String projectId, {
    required String memoryId,
    required String photoId,
    required bool included,
  }) async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.togglePhotoIncluded(
        current,
        memoryId: memoryId,
        photoId: photoId,
        included: included,
      ),
    );
  }

  Future<TravelBookEditorState> movePhotoWithinStep(
    String projectId, {
    required String memoryId,
    required String photoId,
    required int delta,
  }) async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.movePhotoWithinStep(
        current,
        memoryId: memoryId,
        photoId: photoId,
        delta: delta,
      ),
    );
  }

  Future<TravelBookEditorState> movePhotoBetweenGroups(
    String projectId, {
    required String memoryId,
    required String photoId,
    required String targetGroupId,
    int? targetIndex,
  }) async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.movePhotoBetweenGroups(
        current,
        memoryId: memoryId,
        photoId: photoId,
        targetGroupId: targetGroupId,
        targetIndex: targetIndex,
      ),
    );
  }

  Future<TravelBookEditorState> createEmptyPhotoGroup(
    String projectId, {
    required String memoryId,
  }) async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.createEmptyPhotoGroup(current, memoryId: memoryId),
    );
  }

  Future<TravelBookEditorState> applyPhotoGroupingPreset(
    String projectId, {
    required String memoryId,
    required TravelBookPhotoGroupingPreset preset,
  }) async {
    final project = await _requireProject(projectId);
    final current = await _loadPolarstepsEditorState(project);
    final selectedMemoryIds = await _loadProjectMemoryIds(projectId);
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedMemoryIds,
    );
    final filteredPhotosByMemory = source.photosByMemory;
    final metrics = await _ensureMetricsForPhotos(filteredPhotosByMemory);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.applyGroupingPreset(
        current,
        memoryId: memoryId,
        preset: preset,
        photoMetrics: metrics,
      ),
    );
  }

  /// Resolves complete, physically compatible memory-page compositions using
  /// the same source semantics and media metrics production generation will
  /// consume. This is intentionally a project-level API: presentation code
  /// must not reconstruct source-memory fallbacks or photo geometry on its own.
  Future<List<TravelBookMemoryCompositionOption>> compatibleMemoryCompositions(
    String projectId, {
    required String memoryId,
    int maxOptions = 18,
  }) async {
    final project = await _requireProject(projectId);
    final current = await _loadPolarstepsEditorState(project);
    final selectedMemoryIds = await _loadProjectMemoryIds(projectId);
    final fullSource = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedMemoryIds,
    );
    final source = _memorySource(fullSource, memoryId);
    SourceMemory? memory;
    for (final candidate in source.memories) {
      if (candidate.id == memoryId) {
        memory = candidate;
        break;
      }
    }
    if (memory == null) {
      return const <TravelBookMemoryCompositionOption>[];
    }
    final metrics = await _ensureMetricsForPhotos(source.photosByMemory);
    final prepared = _compositionService.prepareAdaptiveInputs(
      editorState: current.copyWith(
        steps: current.steps.where((s) => s.memoryId == memoryId).toList(),
      ),
      photosByMemory: source.photosByMemory,
      photoMetrics: metrics,
    );
    final candidates = _editorStateService.compatibleMemoryCompositions(
      prepared.editorState,
      memoryId: memoryId,
      photoMetrics: prepared.photoMetrics,
      localeTag: project.localeTag,
      memory: memory,
      maxOptions: maxOptions,
    );
    await _renderService.prepareTypography();
    final pixelSignals = await _loadPhotoPixelSignals(source.photosByMemory);
    final persisted = (await _dao.getPagesByProject(projectId))
        .where((p) => p.memoryId == memoryId && !p.isManual)
        .map((p) => TravelBookPageSpec.fromJsonString(p.specJson))
        .toList();
    final options = <TravelBookMemoryCompositionOption>[];
    for (final candidate in candidates) {
      final next = _editorStateService.applyMemoryComposition(
        prepared.editorState,
        memoryId: memoryId,
        option: candidate,
        photoMetrics: prepared.photoMetrics,
        localeTag: project.localeTag,
        memory: memory,
      );
      final theme = _resolveProjectTheme(project, next);
      final result = _compositionService.composeProduction(
        TravelBookCompositionRequest(
          trip: source.summary,
          localeTag: project.localeTag,
          editorState: next,
          theme: theme,
          memories: source.memories,
          photosByMemory: prepared.photosByMemory,
          photoMetrics: prepared.photoMetrics,
          pixelSignalsByPhotoId: pixelSignals,
        ),
      );
      if (result.diagnostics.hasErrors) continue;
      final specs = result.pages
          .where((p) => p.memoryId == memoryId)
          .map((p) => p.spec)
          .toList(growable: false);
      final matches =
          specs.length == persisted.length &&
          List.generate(
            specs.length,
            (i) =>
                _pageContentSignature(memoryId, specs[i]) ==
                    _pageContentSignature(memoryId, persisted[i]) &&
                _pageGeometrySignature(specs[i]) ==
                    _pageGeometrySignature(persisted[i]),
          ).every((same) => same);
      options.add(
        TravelBookMemoryCompositionOption(
          id: candidate.id,
          memoryId: candidate.memoryId,
          sourcePhotoIds: candidate.sourcePhotoIds,
          sourceRevision: candidate.sourceRevision,
          mediaGeometryRevision: candidate.mediaGeometryRevision,
          pages: candidate.pages,
          narrativePlacement: candidate.narrativePlacement,
          score: candidate.score,
          preservesCurrentGrouping: candidate.preservesCurrentGrouping,
          previewSpecs: specs,
          previewTheme: theme,
          matchesRenderedPages: matches,
        ),
      );
    }
    // A candidate search is not an inventory of the currently published pages.
    // Preserve the actual rendered composition even when no candidate reproduces
    // its authored template, photo order, or geometry.
    if (persisted.isNotEmpty && !options.any((o) => o.matchesRenderedPages)) {
      final snapshotPages = persisted
          .map((spec) {
            final ids = <String>[
              for (final block in spec.blocks)
                if (block is PhotoBlock)
                  block.photoId
                else if (block is PhotoGridBlock)
                  ...block.photos.map((p) => p.photoId),
            ];
            final hasNote = spec.blocks.whereType<TextBlock>().any(
              (b) => b.field == 'note' && b.displayValue.trim().isNotEmpty,
            );
            return TravelBookMemoryCompositionPageOption(
              role: ids.isEmpty
                  ? TravelBookMemoryCompositionPageRole.narrativeTextOnly
                  : hasNote
                  ? TravelBookMemoryCompositionPageRole.narrativeWithPhotos
                  : TravelBookMemoryCompositionPageRole.photosOnly,
              photoIds: ids,
              slotPhotoIds: ids,
            );
          })
          .toList(growable: false);
      options.add(
        TravelBookMemoryCompositionOption(
          id: 'rendered:$memoryId:${project.generatedRevision}',
          memoryId: memoryId,
          sourcePhotoIds: snapshotPages.expand((p) => p.photoIds).toList(),
          sourceRevision: current.toJsonString(),
          mediaGeometryRevision: '',
          pages: snapshotPages,
          narrativePlacement: current.steps
              .firstWhere((s) => s.memoryId == memoryId)
              .narrativePlacement,
          score: double.infinity,
          preservesCurrentGrouping: true,
          previewSpecs: persisted,
          previewTheme: _resolveProjectTheme(project, current),
          matchesRenderedPages: true,
        ),
      );
    }
    return options;
  }

  /// Applies one complete memory composition through the serialized editor
  /// mutation lane. [TravelBookEditorStateService.applyMemoryComposition]
  /// revalidates content and exact media-geometry revisions, so a stale option
  /// can never silently mutate a newer source/editor state.
  Future<TravelBookEditorState> applyMemoryComposition(
    String projectId, {
    required String memoryId,
    required TravelBookMemoryCompositionOption option,
  }) => _enqueueEditorMutation(projectId, () async {
    final project = await _requireProject(projectId);
    final current = await _loadPolarstepsEditorState(project);
    if (option.matchesRenderedPages) {
      // Choosing the current card is a no-op, never an application of a
      // reconstructed grouping. Reject a stale card instead of mutating it.
      final saved = (await _dao.getPagesByProject(projectId))
          .where((p) => p.memoryId == memoryId && !p.isManual)
          .map((p) => TravelBookPageSpec.fromJsonString(p.specJson))
          .toList();
      final shown = option.previewSpecs;
      if (option.memoryId != memoryId ||
          shown == null ||
          shown.length != saved.length ||
          List.generate(
            saved.length,
            (i) =>
                _pageContentSignature(memoryId, saved[i]) !=
                    _pageContentSignature(memoryId, shown[i]) ||
                _pageGeometrySignature(saved[i]) !=
                    _pageGeometrySignature(shown[i]),
          ).any((different) => different)) {
        throw StateError('The current composition has changed.');
      }
      return current;
    }
    final selectedMemoryIds = await _loadProjectMemoryIds(projectId);
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedMemoryIds,
    );
    SourceMemory? memory;
    for (final candidate in source.memories) {
      if (candidate.id == memoryId) {
        memory = candidate;
        break;
      }
    }
    if (memory == null) {
      throw StateError('Memory is no longer part of this Travel Book source.');
    }
    final metrics = await _ensureMetricsForPhotos(source.photosByMemory);
    final prepared = _compositionService.prepareAdaptiveInputs(
      editorState: current,
      photosByMemory: source.photosByMemory,
      photoMetrics: metrics,
    );
    final next = _editorStateService.applyMemoryComposition(
      prepared.editorState,
      memoryId: memoryId,
      option: option,
      photoMetrics: prepared.photoMetrics,
      localeTag: project.localeTag,
      memory: memory,
    );
    return saveEditorStateDraft(projectId, next);
  });

  /// Atomically persists a complete photo-to-page plan for one memory.
  Future<TravelBookEditorState> replaceStepPhotoPlan(
    String projectId, {
    required String memoryId,
    required List<List<String>> pagePhotoIds,
    required List<String> excludedPhotoIds,
    TravelBookNarrativePlacement? narrativePlacement,
    bool clearHeroOverrides = false,
  }) {
    return _runProjectWrite(projectId, () async {
      final project = await _requireProject(projectId);
      final current = await _loadPolarstepsEditorState(project);
      final next = _editorStateService.replaceStepPhotoPlan(
        current,
        memoryId: memoryId,
        pagePhotoIds: pagePhotoIds,
        excludedPhotoIds: excludedPhotoIds,
        narrativePlacement: narrativePlacement,
        clearHeroOverrides: clearHeroOverrides,
      );
      return _saveEditorStateDraft(projectId, next, recordHistory: true);
    });
  }

  Future<TravelBookEditorState> deleteEmptyPhotoGroup(
    String projectId, {
    required String memoryId,
    required String groupId,
  }) async {
    final current = await getEditorState(projectId);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.deleteEmptyPhotoGroup(
        current,
        memoryId: memoryId,
        groupId: groupId,
      ),
    );
  }

  Future<TravelBookEditorState> resetStepGrouping(
    String projectId, {
    required String memoryId,
  }) async {
    final project = await _requireProject(projectId);
    final current = await _loadPolarstepsEditorState(project);
    final selectedMemoryIds = await _loadProjectMemoryIds(projectId);
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedMemoryIds,
    );
    final filteredPhotosByMemory = source.photosByMemory;
    final metrics = await _ensureMetricsForPhotos(filteredPhotosByMemory);
    return saveEditorStateDraft(
      projectId,
      _editorStateService.resetStepGrouping(
        current,
        memoryId: memoryId,
        photoMetrics: metrics,
      ),
    );
  }

  Future<void> savePageSpec({
    required String pageId,
    required TravelBookPageSpec spec,
    String? memoryId,
  }) async {
    final existingPage = await _dao.getPage(pageId);
    final existingProject = existingPage == null
        ? null
        : await _dao.getProject(existingPage.projectId);
    await _dao.updatePage(
      pageId,
      TravelBookPagesCompanion(
        pageKind: Value(spec.pageKind.name),
        templateId: Value(spec.templateId.name),
        memoryId: Value(memoryId),
        specJson: Value(spec.toJsonString()),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    if (existingPage != null && existingProject != null) {
      await _dao.updateProject(
        existingPage.projectId,
        TravelBookProjectsCompanion(
          draftRevision: Value(existingProject.draftRevision + 1),
          previewState: Value(TravelBookPreviewState.stale.name),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );
    } else if (existingPage != null) {
      await _touchProjectUpdatedAt(existingPage.projectId);
    }
  }

  void scheduleProjectSave(
    String projectId,
    TravelBookProjectsCompanion update,
  ) {
    if (_disposed || _disposing || _dataPlaneQuiesced) return;
    final normalized = _normalizeProjectUpdate(update);
    final existing = _pendingProjectSaves.remove(projectId);
    existing?.timer?.cancel();
    final merged = existing == null
        ? normalized
        : _mergeProjectUpdate(existing.update, normalized);
    final timer = _projectAutosaveTimer(projectId);
    _pendingProjectSaves[projectId] = _PendingProjectSave(
      update: merged,
      timer: timer,
      retryCount: existing?.retryCount ?? 0,
    );
  }

  void schedulePageSave(String pageId, TravelBookPagesCompanion update) {
    if (_disposed || _disposing || _dataPlaneQuiesced) return;
    final normalized = _normalizePageUpdate(update);
    final existing = _pendingPageSaves.remove(pageId);
    existing?.timer?.cancel();
    final merged = existing == null
        ? normalized
        : _mergePageUpdate(existing.update, normalized);
    final timer = _pageAutosaveTimer(pageId);
    _pendingPageSaves[pageId] = _PendingPageSave(
      update: merged,
      timer: timer,
      retryCount: existing?.retryCount ?? 0,
    );
  }

  void schedulePageSpecSave({
    required String pageId,
    required TravelBookPageSpec spec,
    String? memoryId,
  }) {
    schedulePageSave(
      pageId,
      TravelBookPagesCompanion(
        pageKind: Value(spec.pageKind.name),
        templateId: Value(spec.templateId.name),
        memoryId: Value(memoryId),
        specJson: Value(spec.toJsonString()),
      ),
    );
  }

  Future<void> flushPendingAutosaves({
    bool scheduleRetry = false,
    bool bypassDataPlaneLease = false,
  }) async {
    (Object, StackTrace)? firstFailure;
    final projectIds = _pendingProjectSaves.keys.toList(growable: false);
    for (final projectId in projectIds) {
      try {
        await _flushProjectSave(
          projectId,
          scheduleRetry: scheduleRetry,
          bypassDataPlaneLease: bypassDataPlaneLease,
        );
      } catch (error, stackTrace) {
        firstFailure ??= (error, stackTrace);
      }
    }

    final pageIds = _pendingPageSaves.keys.toList(growable: false);
    for (final pageId in pageIds) {
      try {
        await _flushPageSave(
          pageId,
          scheduleRetry: scheduleRetry,
          bypassDataPlaneLease: bypassDataPlaneLease,
        );
      } catch (error, stackTrace) {
        firstFailure ??= (error, stackTrace);
      }
    }
    final failure = firstFailure;
    if (failure != null) {
      Error.throwWithStackTrace(failure.$1, failure.$2);
    }
  }

  Future<void> _flushAutosavesForDispose() async {
    (Object, StackTrace)? lastFailure;
    for (var attempt = 0; attempt < 4; attempt += 1) {
      try {
        await _awaitEditorMutations();
        await _awaitProjectWrites();
        await flushPendingAutosaves(scheduleRetry: false);
        return;
      } catch (error, stackTrace) {
        lastFailure = (error, stackTrace);
        if (attempt < 3) {
          await Future<void>.delayed(_autosaveRetryDelay * (attempt + 1));
        }
      }
    }
    final failure = lastFailure;
    if (failure != null) {
      Error.throwWithStackTrace(failure.$1, failure.$2);
    }
  }

  Future<int> cleanupAbandonedDrafts() {
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    return _dao.cleanupAbandonedDrafts(cutoff);
  }

  Future<void> dispose() {
    return _disposeFuture ??= _disposeInternal();
  }

  Future<void> _disposeInternal() async {
    if (_disposed) return;
    _disposing = true;
    for (final pending in _pendingProjectSaves.values) {
      pending.timer?.cancel();
    }
    for (final pending in _pendingPageSaves.values) {
      pending.timer?.cancel();
    }
    try {
      await _flushAutosavesForDispose();
      _disposed = true;
      _disposing = false;
      _stepEnrichmentService.dispose();
      _photoSignalCache.clear();
    } catch (_) {
      // Keep the latest unsaved companions in memory and make disposal
      // retryable. The provider reports the failure through the diagnostic
      // pipeline instead of silently dropping the canonical draft update.
      _disposing = false;
      _disposeFuture = null;
      _reschedulePendingAutosaves();
      rethrow;
    }
  }

  /// Called by restore before it acquires the exclusive data-plane lease.
  /// Pending debounced edits are committed before import begins; after this
  /// point no stale editor task may start and overwrite restored data.
  Future<void> quiesceForDataPlaneRestore() async {
    _dataPlaneQuiesced = true;
    _allowQuiesceWrites = true;
    for (final pending in _pendingProjectSaves.values) {
      pending.timer?.cancel();
    }
    for (final pending in _pendingPageSaves.values) {
      pending.timer?.cancel();
    }
    try {
      await _awaitEditorMutations();
      await _awaitProjectWrites();
      await flushPendingAutosaves(
        scheduleRetry: false,
        bypassDataPlaneLease: true,
      );
    } finally {
      _allowQuiesceWrites = false;
    }
  }

  /// Restore has completed or failed. There are deliberately no retained
  /// pre-restore autosaves to resume: they were flushed before restore or
  /// invalidated with the replaced database.
  void resumeAfterDataPlaneRestore() {
    if (!_disposed) _dataPlaneQuiesced = false;
  }

  void _reschedulePendingAutosaves() {
    if (_disposed || _disposing) return;
    for (final entry in _pendingProjectSaves.entries.toList(growable: false)) {
      final pending = entry.value;
      pending.timer?.cancel();
      _pendingProjectSaves[entry.key] = _PendingProjectSave(
        update: pending.update,
        retryCount: pending.retryCount,
        timer: _projectAutosaveTimer(entry.key),
      );
    }
    for (final entry in _pendingPageSaves.entries.toList(growable: false)) {
      final pending = entry.value;
      pending.timer?.cancel();
      _pendingPageSaves[entry.key] = _PendingPageSave(
        update: pending.update,
        retryCount: pending.retryCount,
        timer: _pageAutosaveTimer(entry.key),
      );
    }
  }

  Future<ResolvedTravelBookSource> _loadProjectSource(
    TravelBookProject project, {
    Set<String>? selectedMemoryIds,
  }) {
    return _sourceService.resolveSource(
      _sourceSpecFromProject(project),
      selectedMemoryIds: selectedMemoryIds,
      localeTag: project.localeTag,
    );
  }

  TravelBookSourceSpec _sourceSpecFromProject(TravelBookProject project) {
    final raw = project.sourceSnapshotJson?.trim();
    if (raw != null && raw.isNotEmpty) {
      try {
        return TravelBookSourceSpec.fromJsonString(raw);
      } on FormatException {
        // Legacy source-deletion snapshots did not contain a source kind.
      }
    }
    final tripId = project.sourceTripId?.trim();
    if (tripId == null || tripId.isEmpty) {
      throw StateError(
        'This standalone Travel Book has no recoverable source selection. '
        'Its existing pages can still be viewed and exported.',
      );
    }
    return TravelBookSourceSpec.trip(tripId: tripId, title: project.title);
  }

  TravelBookSourceSpec _sourceWithTitle(
    TravelBookSourceSpec raw,
    String title,
  ) {
    final spec = raw.normalized();
    final resolvedTitle = title.trim().isEmpty ? spec.title : title.trim();
    return switch (spec.kind) {
      TravelBookSourceKind.trip => TravelBookSourceSpec.trip(
        tripId: spec.tripId!,
        title: resolvedTitle,
      ),
      TravelBookSourceKind.dateRange => TravelBookSourceSpec.dateRange(
        startDate: spec.startDate!,
        endDate: spec.endDate!,
        title: resolvedTitle,
      ),
      TravelBookSourceKind.place => TravelBookSourceSpec.place(
        title: resolvedTitle,
        countryId: spec.countryId,
        placeId: spec.placeId,
      ),
      TravelBookSourceKind.selectedMemories =>
        TravelBookSourceSpec.selectedMemories(
          memoryIds: spec.memoryIds,
          title: resolvedTitle,
        ),
    };
  }

  Future<Set<String>?> _loadProjectMemoryIds(String projectId) async {
    final selections = await _dao.getMemorySelections(projectId);
    if (selections.isEmpty) return null;
    return selections.map((selection) => selection.memoryId).toSet();
  }

  List<_PersistedPageDraft> _buildFreshPageDrafts(
    List<GeneratedTravelBookPage> generatedPages,
  ) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      for (var index = 0; index < generatedPages.length; index++)
        _PersistedPageDraft(
          id: IdGenerator.uuid(),
          pageNumber: index,
          memoryId: generatedPages[index].memoryId,
          isManual: generatedPages[index].isManual,
          spec: generatedPages[index].spec,
          createdAt: now,
          updatedAt: now,
        ),
    ];
  }

  List<_PersistedPageDraft> _mergeWithExistingPages({
    required String projectId,
    required List<GeneratedTravelBookPage> generatedPages,
    required List<TravelBookPage> existingPages,
    String? adaptiveLocaleTag,
    Map<String, Set<String>>? renderablePhotoIdsByMemory,
    Map<String, Map<String, PhotoBlock>>? preparedPhotoBlocksByMemory,
  }) {
    final autoBuckets = <String, List<_ExistingPageSnapshot>>{};
    final manualPages = <_ExistingPageSnapshot>[];

    for (final page in existingPages) {
      final parsedSpec = _tryParseSpec(page.specJson);
      if (parsedSpec == null) continue;
      final snapshot = _ExistingPageSnapshot(row: page, spec: parsedSpec);
      if (page.isManual) {
        manualPages.add(snapshot);
        continue;
      }
      autoBuckets
          .putIfAbsent(_bucketKey(page.memoryId, parsedSpec), () {
            return <_ExistingPageSnapshot>[];
          })
          .add(snapshot);
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final generatedAutoDrafts = <_PersistedPageDraft>[];
    final survivingAutoIds = <String>{};
    for (final generated in generatedPages) {
      final bucket =
          autoBuckets[_bucketKey(generated.memoryId, generated.spec)];
      final matched = bucket != null && bucket.isNotEmpty
          ? bucket.removeAt(0)
          : null;
      final renderablePhotoIds = generated.memoryId == null
          ? null
          : renderablePhotoIdsByMemory?[generated.memoryId!];
      final preparedPhotoBlocks = generated.memoryId == null
          ? null
          : preparedPhotoBlocksByMemory?[generated.memoryId!];
      final isAdaptiveGeneratedPage =
          adaptiveLocaleTag != null &&
          _adaptiveMemoryPageValidator.isAdaptiveMemorySpec(generated.spec);
      final spec = matched == null || isAdaptiveGeneratedPage
          ? generated.spec
          : _applyOverrides(
              generated.spec,
              matched.spec,
              allowedPhotoIds: renderablePhotoIds,
              preparedPhotoBlocks: preparedPhotoBlocks,
            );
      if (adaptiveLocaleTag != null &&
          _adaptiveMemoryPageValidator.isAdaptiveMemorySpec(spec)) {
        final issues = _adaptiveMemoryPageValidator.validate(
          spec,
          localeTag: adaptiveLocaleTag,
        );
        if (issues.isNotEmpty) {
          throw StateError(
            'Persisted Travel Book memory override violates the Adaptive V4 '
            'page contract: ${issues.join(', ')}',
          );
        }
      }
      final draft = _PersistedPageDraft(
        id: matched?.row.id ?? IdGenerator.uuid(),
        memoryId: generated.memoryId,
        isManual: false,
        spec: spec,
        createdAt: matched?.row.createdAt ?? now,
        updatedAt: now,
      );
      generatedAutoDrafts.add(draft);
      if (matched != null) survivingAutoIds.add(matched.row.id);
    }

    // Generated pages follow the engine's canonical order. The previous merge
    // replayed the *old* auto-page order and appended every newly-created page
    // just before the closing page. Any reflow (for example one new narrative
    // continuation) could therefore send a memory's new page to the end of the
    // book -- the exact class of "moved photo/page appears last" corruption
    // this refactor is meant to eliminate.
    //
    // Manual pages are different: their relative placement is author intent.
    // Anchor each one to the nearest surviving generated neighbour from the old
    // book, then weave it into the new canonical auto sequence. This preserves
    // manual insertions without allowing stale auto ordering to tear a memory
    // chapter apart after pagination changes.
    final sortedExisting = existingPages.toList()
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    final manualById = {
      for (final snapshot in manualPages) snapshot.row.id: snapshot,
    };
    final beforeAnchor = <String, List<_PersistedPageDraft>>{};
    final afterAnchor = <String, List<_PersistedPageDraft>>{};
    final unanchoredManual = <_PersistedPageDraft>[];

    String? previousSurviving;
    final previousAnchorAt = <int, String?>{};
    for (var index = 0; index < sortedExisting.length; index++) {
      previousAnchorAt[index] = previousSurviving;
      final id = sortedExisting[index].id;
      if (survivingAutoIds.contains(id)) previousSurviving = id;
    }
    String? nextSurviving;
    final nextAnchorAt = <int, String?>{};
    for (var index = sortedExisting.length - 1; index >= 0; index--) {
      nextAnchorAt[index] = nextSurviving;
      final id = sortedExisting[index].id;
      if (survivingAutoIds.contains(id)) nextSurviving = id;
    }

    for (var index = 0; index < sortedExisting.length; index++) {
      final existing = sortedExisting[index];
      final manual = manualById[existing.id];
      if (manual == null) continue;
      final manualSpec =
          adaptiveLocaleTag != null &&
              _adaptiveMemoryPageValidator.isAdaptiveMemorySpec(manual.spec)
          ? _prepareManualAdaptivePageForPublish(
              spec: manual.spec,
              memoryId: manual.row.memoryId,
              localeTag: adaptiveLocaleTag,
              renderablePhotoIdsByMemory: renderablePhotoIdsByMemory,
              preparedPhotoBlocksByMemory: preparedPhotoBlocksByMemory,
            )
          : manual.spec;
      final draft = _PersistedPageDraft(
        id: manual.row.id,
        memoryId: manual.row.memoryId,
        isManual: true,
        spec: manualSpec,
        createdAt: manual.row.createdAt,
        updatedAt: now,
      );
      final next = nextAnchorAt[index];
      if (next != null) {
        beforeAnchor
            .putIfAbsent(next, () => <_PersistedPageDraft>[])
            .add(draft);
        continue;
      }
      final previous = previousAnchorAt[index];
      if (previous != null) {
        afterAnchor
            .putIfAbsent(previous, () => <_PersistedPageDraft>[])
            .add(draft);
        continue;
      }
      unanchoredManual.add(draft);
    }

    final combined = <_PersistedPageDraft>[];
    for (final auto in generatedAutoDrafts) {
      combined.addAll(beforeAnchor[auto.id] ?? const <_PersistedPageDraft>[]);
      combined.add(auto);
      combined.addAll(afterAnchor[auto.id] ?? const <_PersistedPageDraft>[]);
    }
    if (unanchoredManual.isNotEmpty) {
      final terminalIndex = combined.indexWhere(
        (draft) =>
            draft.spec.pageKind == TravelBookPageKind.back ||
            draft.spec.pageKind == TravelBookPageKind.closingSummary,
      );
      combined.insertAll(
        terminalIndex == -1 ? combined.length : terminalIndex,
        unanchoredManual,
      );
    }
    final numbered = <_PersistedPageDraft>[
      for (var index = 0; index < combined.length; index++)
        combined[index].copyWith(pageNumber: index),
    ];
    if (renderablePhotoIdsByMemory != null) {
      _validateMergedAdaptivePhotoOwnership(
        numbered,
        renderablePhotoIdsByMemory: renderablePhotoIdsByMemory,
      );
    }
    return numbered;
  }

  List<TravelBookGenerationWarning> _generationWarningsFromComposition(
    TravelBookCompositionResult composition, {
    List<String> additionalWarnings = const <String>[],
  }) {
    final warnings = <TravelBookGenerationWarning>[
      for (final raw in <String>[
        ...composition.diagnostics.warnings,
        ...additionalWarnings,
      ])
        TravelBookGenerationWarning(code: raw.split(':').first, message: raw),
    ];
    return List<TravelBookGenerationWarning>.unmodifiable(warnings);
  }

  List<GeneratedTravelBookPage> _generatedPagesFromDrafts(
    List<_PersistedPageDraft> drafts,
  ) {
    return List<GeneratedTravelBookPage>.unmodifiable(<GeneratedTravelBookPage>[
      for (final draft in drafts)
        GeneratedTravelBookPage(
          spec: draft.spec,
          memoryId: draft.memoryId,
          isManual: draft.isManual,
        ),
    ]);
  }

  TravelBookPageSpec _applyOverrides(
    TravelBookPageSpec generated,
    TravelBookPageSpec existing, {
    Set<String>? allowedPhotoIds,
    Map<String, PhotoBlock>? preparedPhotoBlocks,
  }) {
    final textOverrides = <String, TextBlock>{};
    final photoOverrides = <int, PhotoBlock>{};

    for (final block in existing.blocks) {
      if (block is TextBlock && block.userOverride != null) {
        textOverrides[block.field] = block;
      } else if (block is PhotoBlock && block.source == 'user') {
        final hydrated = _hydratePersistedPhotoOverride(
          block,
          allowedPhotoIds: allowedPhotoIds,
          preparedPhotoBlocks: preparedPhotoBlocks,
        );
        if (hydrated != null) photoOverrides[block.slot] = hydrated;
      } else if (block is PhotoGridBlock) {
        for (final photo in block.photos) {
          if (photo.source != 'user') continue;
          final hydrated = _hydratePersistedPhotoOverride(
            photo,
            allowedPhotoIds: allowedPhotoIds,
            preparedPhotoBlocks: preparedPhotoBlocks,
          );
          if (hydrated != null) photoOverrides[photo.slot] = hydrated;
        }
      }
    }

    if (textOverrides.isEmpty && photoOverrides.isEmpty) {
      return generated;
    }

    final blocks = <TravelBookBlockSpec>[];
    for (final block in generated.blocks) {
      if (block is TextBlock) {
        final override = textOverrides[block.field];
        if (override != null) {
          blocks.add(
            TextBlock(
              field: block.field,
              generatedValue: block.generatedValue,
              userOverride: override.userOverride,
              source: 'user',
            ),
          );
          continue;
        }
      }

      if (block is PhotoBlock) {
        final override = photoOverrides[block.slot];
        if (override != null) {
          blocks.add(override);
          continue;
        }
      }

      if (block is PhotoGridBlock) {
        blocks.add(
          PhotoGridBlock(
            photos: [
              for (final photo in block.photos)
                photoOverrides[photo.slot] ?? photo,
            ],
          ),
        );
        continue;
      }

      blocks.add(block);
    }

    final reconciledBlocks = _reconcileResolvedPhotoLayout(
      blocks,
      preferredVariant: generated.layoutVariant,
    );
    return TravelBookPageSpec(
      pageKind: generated.pageKind,
      templateId: generated.templateId,
      layoutVariant: generated.layoutVariant,
      blocks: reconciledBlocks,
    );
  }

  PhotoBlock? _hydratePersistedPhotoOverride(
    PhotoBlock persisted, {
    Set<String>? allowedPhotoIds,
    Map<String, PhotoBlock>? preparedPhotoBlocks,
  }) {
    if (allowedPhotoIds != null &&
        !allowedPhotoIds.contains(persisted.photoId)) {
      return null;
    }
    if (preparedPhotoBlocks == null) {
      // Legacy/non-adaptive regeneration has no composition media snapshot.
      return persisted;
    }
    final prepared = preparedPhotoBlocks[persisted.photoId];
    if (prepared == null) return null;

    // Persist only author intent (photo id + target slot). Paths, dimensions,
    // aspect ratio and dominant colour are runtime media facts and must come
    // from the same preflight snapshot that the layout solver used. Reusing an
    // old PhotoBlock wholesale could resurrect a deleted original or stale
    // geometry after export had switched to a thumbnail fallback.
    return PhotoBlock(
      slot: persisted.slot,
      photoId: prepared.photoId,
      localPath: prepared.localPath,
      thumbnailPath: prepared.thumbnailPath,
      width: prepared.width,
      height: prepared.height,
      aspectRatio: prepared.aspectRatio,
      source: 'user',
      dominantColorHex: prepared.dominantColorHex,
    );
  }

  bool _hasRenderableMemory(List<GeneratedTravelBookPage> pages) {
    return pages.any(
      (page) =>
          page.spec.pageKind == TravelBookPageKind.memory &&
          page.spec.blocks.isNotEmpty,
    );
  }

  Map<String, Map<String, PhotoBlock>> _preparedPhotoBlocksByMemory(
    TravelBookCompositionResult composition,
  ) {
    final result = <String, Map<String, PhotoBlock>>{};
    for (final entry in composition.preparedMediaByPhotoId.entries) {
      final metrics = composition.preparedPhotoMetrics[entry.key];
      if (metrics == null ||
          metrics.width <= 0 ||
          metrics.height <= 0 ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        continue;
      }
      final prepared = entry.value;
      final memoryId = prepared.source.memoryId;
      result.putIfAbsent(
        memoryId,
        () => <String, PhotoBlock>{},
      )[entry.key] = PhotoBlock(
        slot: 0,
        photoId: entry.key,
        localPath: prepared.exportPath,
        thumbnailPath: prepared.previewPath,
        width: metrics.width,
        height: metrics.height,
        aspectRatio: metrics.aspectRatio,
        dominantColorHex: metrics.dominantColorHex,
      );
    }
    return <String, Map<String, PhotoBlock>>{
      for (final entry in result.entries)
        entry.key: Map<String, PhotoBlock>.unmodifiable(entry.value),
    };
  }

  /// Revalidates a preserved manual Adaptive V4 page against the exact media
  /// snapshot used by the current composition pass.
  ///
  /// A manual page is author intent, not permission to persist stale runtime
  /// facts. Its photo ids/slots are preserved, while path, dimensions, aspect
  /// ratio and dominant colour are rehydrated from media preflight. If source
  /// media disappeared, changed ownership or cannot be decoded, publishing
  /// fails closed instead of emitting a phantom white slot. Missing/stale
  /// no-crop geometry is deterministically regenerated from the current solver.
  TravelBookPageSpec _prepareManualAdaptivePageForPublish({
    required TravelBookPageSpec spec,
    required String? memoryId,
    required String localeTag,
    required Map<String, Set<String>>? renderablePhotoIdsByMemory,
    required Map<String, Map<String, PhotoBlock>>? preparedPhotoBlocksByMemory,
  }) {
    final resolvedMemoryId = memoryId?.trim();
    if (resolvedMemoryId == null || resolvedMemoryId.isEmpty) {
      throw StateError(
        'Manual Adaptive V4 memory page is missing its memory owner.',
      );
    }
    // A manual narrative-only continuation has no media to hydrate and remains
    // valid even when this memory currently has no renderable photo. Photo-led
    // manual pages, however, must resolve every referenced id through the exact
    // preflight snapshot below.
    final allowed =
        renderablePhotoIdsByMemory?[resolvedMemoryId] ?? const <String>{};
    final prepared =
        preparedPhotoBlocksByMemory?[resolvedMemoryId] ??
        const <String, PhotoBlock>{};

    PhotoBlock hydrate(PhotoBlock persisted) {
      if (!allowed.contains(persisted.photoId)) {
        throw StateError(
          'Manual Adaptive V4 page for $resolvedMemoryId references unavailable '
          'or foreign photo ${persisted.photoId}.',
        );
      }
      final current = prepared[persisted.photoId];
      if (current == null) {
        throw StateError(
          'Manual Adaptive V4 photo ${persisted.photoId} is not renderable in '
          'the current media snapshot.',
        );
      }
      return PhotoBlock(
        slot: persisted.slot,
        photoId: current.photoId,
        localPath: current.localPath,
        thumbnailPath: current.thumbnailPath,
        width: current.width,
        height: current.height,
        aspectRatio: current.aspectRatio,
        source: 'user',
        dominantColorHex: current.dominantColorHex,
      );
    }

    final hydratedBlocks = <TravelBookBlockSpec>[];
    var photoCount = 0;
    for (final block in spec.blocks) {
      if (block is PhotoBlock) {
        hydratedBlocks.add(hydrate(block));
        photoCount += 1;
      } else if (block is PhotoGridBlock) {
        final photos = <PhotoBlock>[
          for (final photo in block.photos) hydrate(photo),
        ];
        hydratedBlocks.add(PhotoGridBlock(photos: photos));
        photoCount += photos.length;
      } else {
        hydratedBlocks.add(block);
      }
    }

    final requiresResolvedPhotoLayout =
        photoCount > 0 &&
        spec.templateId != TravelBookTemplateId.memoryStoryOpener;
    final reconciledBlocks = requiresResolvedPhotoLayout
        ? _reconcileResolvedPhotoLayout(
            hydratedBlocks,
            preferredVariant: spec.layoutVariant,
            createWhenMissing: true,
            userLockedWhenCreated: true,
          )
        : hydratedBlocks;
    final candidate = TravelBookPageSpec(
      pageKind: spec.pageKind,
      templateId: spec.templateId,
      layoutVariant: spec.layoutVariant,
      blocks: reconciledBlocks,
    );
    final issues = _adaptiveMemoryPageValidator.validate(
      candidate,
      localeTag: localeTag,
    );
    if (issues.isNotEmpty) {
      throw StateError(
        'Manual Adaptive V4 page for $resolvedMemoryId violates the canonical '
        'page contract after media rehydration: ${issues.join(', ')}',
      );
    }
    return candidate;
  }

  void _validateMergedAdaptivePhotoOwnership(
    List<_PersistedPageDraft> pages, {
    required Map<String, Set<String>> renderablePhotoIdsByMemory,
  }) {
    final ownerByPhotoId = <String, String>{};
    for (final page in pages) {
      // Explicitly duplicated/manual pages may intentionally reuse a photo.
      // Their media ownership/availability is validated separately by
      // _prepareManualAdaptivePageForPublish; this global uniqueness rule is
      // only for engine-owned automatic pages where duplication is corruption.
      if (page.isManual ||
          page.memoryId == null ||
          !_adaptiveMemoryPageValidator.isAdaptiveMemorySpec(page.spec)) {
        continue;
      }
      final memoryId = page.memoryId!;
      final allowed = renderablePhotoIdsByMemory[memoryId] ?? const <String>{};
      final photos = <PhotoBlock>[];
      for (final block in page.spec.blocks) {
        if (block is PhotoBlock) {
          photos.add(block);
        } else if (block is PhotoGridBlock) {
          photos.addAll(block.photos);
        }
      }
      for (final photo in photos) {
        if (!allowed.contains(photo.photoId)) {
          throw StateError(
            'Adaptive Travel Book page for $memoryId references unavailable '
            'or foreign photo ${photo.photoId}.',
          );
        }
        final previousOwner = ownerByPhotoId[photo.photoId];
        if (previousOwner != null) {
          throw StateError(
            'Adaptive Travel Book photo ${photo.photoId} is rendered more '
            'than once ($previousOwner, $memoryId).',
          );
        }
        ownerByPhotoId[photo.photoId] = memoryId;
      }
    }
  }

  List<TravelBookBlockSpec> _reconcileResolvedPhotoLayout(
    List<TravelBookBlockSpec> blocks, {
    required TravelBookLayoutVariant? preferredVariant,
    bool createWhenMissing = false,
    bool userLockedWhenCreated = false,
  }) {
    PhotoLayoutBlock? existingLayout;
    for (final block in blocks) {
      if (block is PhotoLayoutBlock) {
        existingLayout = block;
        break;
      }
    }
    if (existingLayout == null && !createWhenMissing) return blocks;

    final photos = <PhotoBlock>[];
    for (final block in blocks) {
      if (block is PhotoBlock) {
        photos.add(block);
      } else if (block is PhotoGridBlock) {
        photos.addAll(block.photos);
      }
    }
    photos.sort((a, b) => a.slot.compareTo(b.slot));
    if (photos.isEmpty || photos.length > 6) {
      return <TravelBookBlockSpec>[
        for (final block in blocks)
          if (block is! PhotoLayoutBlock) block,
      ];
    }

    const solver = TravelBookMemoryLayoutSolver();
    final aspectRatios = <double>[
      for (final photo in photos) photo.aspectRatio,
    ];

    // Preserve the exact persisted arrangement when it is still a valid plan
    // for the replacement media. A text/photo override must not silently undo
    // a user lock or a rhythm-selected topology just because multiple physical
    // arrangements share the same public enum variant. Only fall back to a
    // fresh preferred-variant solve when the exact plan id belongs to an older
    // solver version or is no longer compatible with the current photo ratios.
    TravelBookPhotoLayoutPlan? plan;
    final persistedPlanId = existingLayout?.planId?.trim();
    if (persistedPlanId != null && persistedPlanId.isNotEmpty) {
      for (final candidate in solver.candidatePlans(
        aspectRatios: aspectRatios,
      )) {
        if (solver.matchesPlanId(candidate, persistedPlanId)) {
          plan = candidate;
          break;
        }
      }
    }
    final resolvedPlan =
        plan ??
        solver.solve(
          aspectRatios: aspectRatios,
          preferredVariant: preferredVariant,
        );
    final layout = PhotoLayoutBlock(
      solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
      planId: solver.planIdFor(resolvedPlan),
      stageAspectRatio: resolvedPlan.stageAspectRatio,
      debugLabel: resolvedPlan.debugLabel,
      totalCost: resolvedPlan.totalCost,
      userLocked: existingLayout?.userLocked ?? userLockedWhenCreated,
      rects: <PhotoLayoutRectSpec>[
        for (var index = 0; index < resolvedPlan.rects.length; index++)
          PhotoLayoutRectSpec(
            slot: photos[index].slot,
            left: resolvedPlan.rects[index].left,
            top: resolvedPlan.rects[index].top,
            width: resolvedPlan.rects[index].width,
            height: resolvedPlan.rects[index].height,
          ),
      ],
    );
    return <TravelBookBlockSpec>[
      for (final block in blocks)
        if (block is! PhotoLayoutBlock) block,
      layout,
    ];
  }

  Future<void> _replaceProjectPages(
    String projectId,
    List<_PersistedPageDraft> pages,
  ) async {
    await _dao.transaction(() async {
      await _dao.deletePagesByProject(projectId);
      if (pages.isEmpty) return;

      await _dao.insertPages([
        for (final page in pages)
          TravelBookPagesCompanion.insert(
            id: page.id,
            projectId: projectId,
            pageNumber: page.pageNumber,
            pageKind: page.spec.pageKind.name,
            templateId: page.spec.templateId.name,
            memoryId: Value(page.memoryId),
            isManual: Value(page.isManual),
            specJson: page.spec.toJsonString(),
            createdAt: page.createdAt,
            updatedAt: page.updatedAt,
          ),
      ]);
    });
  }

  int _defaultManualInsertIndex(List<TravelBookPage> existingPages) {
    if (existingPages.isEmpty) return 0;
    final backIndex = existingPages.indexWhere(
      (page) => page.pageKind == TravelBookPageKind.back.name,
    );
    if (backIndex != -1) return backIndex;
    final closingIndex = existingPages.indexWhere(
      (page) => page.pageKind == TravelBookPageKind.closingSummary.name,
    );
    if (closingIndex != -1) return closingIndex;
    return existingPages.length;
  }

  Future<void> _touchProjectUpdatedAt(String projectId) {
    return _dao.updateProject(
      projectId,
      TravelBookProjectsCompanion(
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// One shared invalidation path for every visible manual page mutation.
  /// A timestamp alone is not sufficient: preview/export freshness compares
  /// the draft revision with the generated revision.
  Future<void> _markProjectDraftChanged(String projectId) async {
    final project = await _dao.getProject(projectId);
    if (project == null) return;
    await _dao.updateProject(
      projectId,
      TravelBookProjectsCompanion(
        draftRevision: Value(
          math.max(project.draftRevision, project.generatedRevision) + 1,
        ),
        previewState: Value(TravelBookPreviewState.stale.name),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Duration _autosaveBackoff(int retryCount) {
    final multiplier = retryCount.clamp(1, 8).toInt();
    return _autosaveRetryDelay * multiplier;
  }

  Timer _projectAutosaveTimer(String projectId, {Duration? delay}) {
    return Timer(delay ?? _autosaveDelay, () {
      unawaited(
        _flushProjectSave(projectId, scheduleRetry: true).catchError(
          (Object error, StackTrace stackTrace) => PrivacyDiagnostics.error(
            'travel_book_project_autosave_failed',
            error,
            stackTrace,
            lifecyclePhase: 'autosave-timer',
          ),
        ),
      );
    });
  }

  Timer _pageAutosaveTimer(String pageId, {Duration? delay}) {
    return Timer(delay ?? _autosaveDelay, () {
      unawaited(
        _flushPageSave(pageId, scheduleRetry: true).catchError(
          (Object error, StackTrace stackTrace) => PrivacyDiagnostics.error(
            'travel_book_page_autosave_failed',
            error,
            stackTrace,
            lifecyclePhase: 'autosave-timer',
          ),
        ),
      );
    });
  }

  Future<void> _flushProjectSave(
    String projectId, {
    required bool scheduleRetry,
    bool bypassDataPlaneLease = false,
  }) async {
    final pending = _pendingProjectSaves.remove(projectId);
    if (pending == null) return;
    pending.timer?.cancel();
    try {
      await _runProjectWrite(
        projectId,
        () => _dao.updateProject(projectId, pending.update),
        bypassDataPlaneLease: bypassDataPlaneLease,
      );
    } catch (error) {
      debugPrint(
        'TravelBookProjectService project autosave failed '
        '(${error.runtimeType}).',
      );
      // A newer edit may have arrived while this older SQLite write awaited.
      // Merge it back with newer fields winning instead of overwriting it.
      final newer = _pendingProjectSaves.remove(projectId);
      newer?.timer?.cancel();
      final update = newer == null
          ? pending.update
          : _mergeProjectUpdate(pending.update, newer.update);
      final nextRetryCount =
          math.max(pending.retryCount, newer?.retryCount ?? 0) + 1;
      final canSchedule = scheduleRetry && !_disposed && !_disposing;
      _pendingProjectSaves[projectId] = _PendingProjectSave(
        update: update,
        retryCount: nextRetryCount,
        timer: canSchedule
            ? _projectAutosaveTimer(
                projectId,
                delay: _autosaveBackoff(nextRetryCount),
              )
            : null,
      );
      if (!canSchedule) rethrow;
    }
  }

  Future<void> _flushPageSave(
    String pageId, {
    required bool scheduleRetry,
    bool bypassDataPlaneLease = false,
  }) async {
    final pending = _pendingPageSaves.remove(pageId);
    if (pending == null) return;
    pending.timer?.cancel();
    try {
      final page = await _dao.getPage(pageId);
      if (page == null) return;
      await _runProjectWrite(
        page.projectId,
        () => _dao.updatePage(pageId, pending.update),
        bypassDataPlaneLease: bypassDataPlaneLease,
      );
    } catch (error) {
      debugPrint(
        'TravelBookProjectService page autosave failed '
        '(${error.runtimeType}).',
      );
      final newer = _pendingPageSaves.remove(pageId);
      newer?.timer?.cancel();
      final update = newer == null
          ? pending.update
          : _mergePageUpdate(pending.update, newer.update);
      final nextRetryCount =
          math.max(pending.retryCount, newer?.retryCount ?? 0) + 1;
      final canSchedule = scheduleRetry && !_disposed && !_disposing;
      _pendingPageSaves[pageId] = _PendingPageSave(
        update: update,
        retryCount: nextRetryCount,
        timer: canSchedule
            ? _pageAutosaveTimer(
                pageId,
                delay: _autosaveBackoff(nextRetryCount),
              )
            : null,
      );
      if (!canSchedule) rethrow;
    }
  }

  Future<T> _runProjectWrite<T>(
    String projectId,
    Future<T> Function() action, {
    bool bypassDataPlaneLease = false,
  }) {
    final previous = _projectWriteTails[projectId] ?? Future<void>.value();
    late final Future<void> tail;
    final queued = previous.then((_) async {
      if (_dataPlaneQuiesced && !bypassDataPlaneLease && !_allowQuiesceWrites) {
        throw StateError('Travel Book writes are paused for restore.');
      }
      final coordinator = _operationCoordinator;
      if (coordinator == null || bypassDataPlaneLease || _allowQuiesceWrites) {
        return action();
      }
      final operationId = IdGenerator.uuid();
      final result = await coordinator.run<T>(
        key: 'travel-book-write:$projectId',
        operationId: operationId,
        resources: <String>[OperationResource.travelBook(projectId).canonical],
        action: () async => OperationSuccess<T>(
          operationId: operationId,
          value: await action(),
        ),
      );
      return switch (result) {
        OperationSuccess<T>(:final value) => value,
        OperationRejected<T>() => throw StateError(
          'Travel Book write is waiting for another data operation.',
        ),
        OperationCancelled<T>() => throw const OperationCancelledException(),
        OperationFailed<T>(:final safeMessage) => throw StateError(safeMessage),
      };
    });
    tail = queued.then<void>((_) {}, onError: (_, _) {});
    _projectWriteTails[projectId] = tail;
    unawaited(
      tail.then((_) {
        if (identical(_projectWriteTails[projectId], tail)) {
          _projectWriteTails.remove(projectId);
        }
      }),
    );
    return queued;
  }

  Future<void> _awaitProjectWrites() async {
    final tails = _projectWriteTails.values.toList(growable: false);
    if (tails.isEmpty) return;
    await Future.wait(tails);
  }

  Future<void> _awaitEditorMutations() async {
    final tails = _editorMutationTails.values.toList(growable: false);
    if (tails.isEmpty) return;
    await Future.wait(tails);
  }

  TravelBookProjectsCompanion _normalizeProjectUpdate(
    TravelBookProjectsCompanion update,
  ) {
    return TravelBookProjectsCompanion(
      title: update.title,
      subtitle: update.subtitle,
      themeId: update.themeId,
      formatId: update.formatId,
      themeColorId: update.themeColorId,
      coverPhotoId: update.coverPhotoId,
      coverStyle: update.coverStyle,
      titleAlignment: update.titleAlignment,
      coverTitlePosition: update.coverTitlePosition,
      bookAuthor: update.bookAuthor,
      titlePagePhotoId: update.titlePagePhotoId,
      localeTag: update.localeTag,
      mapPagesEnabled: update.mapPagesEnabled,
      showStepText: update.showStepText,
      editorStateJson: update.editorStateJson,
      editorStateVersion: update.editorStateVersion,
      generatorVersion: update.generatorVersion,
      layoutEngineVersion: update.layoutEngineVersion,
      draftRevision: update.draftRevision,
      generatedRevision: update.generatedRevision,
      exportedRevision: update.exportedRevision,
      lastGeneratedSpecJsonHash: update.lastGeneratedSpecJsonHash,
      previewState: update.previewState,
      status: update.status,
      updatedAt: update.updatedAt.present
          ? update.updatedAt
          : Value(DateTime.now().millisecondsSinceEpoch),
      lastGeneratedAt: update.lastGeneratedAt,
    );
  }

  TravelBookProjectsCompanion _mergeProjectUpdate(
    TravelBookProjectsCompanion base,
    TravelBookProjectsCompanion next,
  ) {
    return TravelBookProjectsCompanion(
      title: _presentOr(next.title, base.title),
      subtitle: _presentOr(next.subtitle, base.subtitle),
      themeId: _presentOr(next.themeId, base.themeId),
      formatId: _presentOr(next.formatId, base.formatId),
      themeColorId: _presentOr(next.themeColorId, base.themeColorId),
      coverPhotoId: _presentOr(next.coverPhotoId, base.coverPhotoId),
      coverStyle: _presentOr(next.coverStyle, base.coverStyle),
      titleAlignment: _presentOr(next.titleAlignment, base.titleAlignment),
      coverTitlePosition: _presentOr(
        next.coverTitlePosition,
        base.coverTitlePosition,
      ),
      bookAuthor: _presentOr(next.bookAuthor, base.bookAuthor),
      titlePagePhotoId: _presentOr(
        next.titlePagePhotoId,
        base.titlePagePhotoId,
      ),
      localeTag: _presentOr(next.localeTag, base.localeTag),
      mapPagesEnabled: _presentOr(next.mapPagesEnabled, base.mapPagesEnabled),
      showStepText: _presentOr(next.showStepText, base.showStepText),
      editorStateJson: _presentOr(next.editorStateJson, base.editorStateJson),
      editorStateVersion: _presentOr(
        next.editorStateVersion,
        base.editorStateVersion,
      ),
      generatorVersion: _presentOr(
        next.generatorVersion,
        base.generatorVersion,
      ),
      layoutEngineVersion: _presentOr(
        next.layoutEngineVersion,
        base.layoutEngineVersion,
      ),
      draftRevision: _presentOr(next.draftRevision, base.draftRevision),
      generatedRevision: _presentOr(
        next.generatedRevision,
        base.generatedRevision,
      ),
      exportedRevision: _presentOr(
        next.exportedRevision,
        base.exportedRevision,
      ),
      lastGeneratedSpecJsonHash: _presentOr(
        next.lastGeneratedSpecJsonHash,
        base.lastGeneratedSpecJsonHash,
      ),
      previewState: _presentOr(next.previewState, base.previewState),
      status: _presentOr(next.status, base.status),
      updatedAt: _presentOr(next.updatedAt, base.updatedAt),
      lastGeneratedAt: _presentOr(next.lastGeneratedAt, base.lastGeneratedAt),
    );
  }

  TravelBookPagesCompanion _normalizePageUpdate(
    TravelBookPagesCompanion update,
  ) {
    return TravelBookPagesCompanion(
      projectId: update.projectId,
      pageNumber: update.pageNumber,
      pageKind: update.pageKind,
      templateId: update.templateId,
      memoryId: update.memoryId,
      isManual: update.isManual,
      specJson: update.specJson,
      createdAt: update.createdAt,
      updatedAt: update.updatedAt.present
          ? update.updatedAt
          : Value(DateTime.now().millisecondsSinceEpoch),
    );
  }

  TravelBookPagesCompanion _mergePageUpdate(
    TravelBookPagesCompanion base,
    TravelBookPagesCompanion next,
  ) {
    return TravelBookPagesCompanion(
      projectId: _presentOr(next.projectId, base.projectId),
      pageNumber: _presentOr(next.pageNumber, base.pageNumber),
      pageKind: _presentOr(next.pageKind, base.pageKind),
      templateId: _presentOr(next.templateId, base.templateId),
      memoryId: _presentOr(next.memoryId, base.memoryId),
      isManual: _presentOr(next.isManual, base.isManual),
      specJson: _presentOr(next.specJson, base.specJson),
      createdAt: _presentOr(next.createdAt, base.createdAt),
      updatedAt: _presentOr(next.updatedAt, base.updatedAt),
    );
  }

  Value<T> _presentOr<T>(Value<T> next, Value<T> current) {
    return next.present ? next : current;
  }

  TravelBookPageSpec? _tryParseSpec(String raw) {
    try {
      return TravelBookPageSpec.fromJsonString(raw);
    } catch (_) {
      return null;
    }
  }

  String _bucketKey(String? memoryId, TravelBookPageSpec spec) {
    // Page kind alone is not a stable regeneration identity: every adaptive
    // Memory page has kind=memory, so a reflow could previously carry a user
    // override from an old story/duo page onto an unrelated continuation or
    // gallery page simply because both occupied the next memory slot. Matching
    // by semantic template keeps legacy overrides attached only to a compatible
    // physical surface. Multiple continuations of the same template still use
    // deterministic page order inside their narrow bucket.
    final semanticSurface = '${spec.pageKind.name}:${spec.templateId.name}';
    if (memoryId != null && memoryId.isNotEmpty) {
      return 'memory:$memoryId:$semanticSurface';
    }
    return 'kind:$semanticSurface';
  }

  Future<TravelBookProject> _requireProject(String projectId) async {
    final project = await _dao.getProject(projectId);
    if (project == null) {
      throw StateError('Travel book project not found: $projectId');
    }
    return project;
  }

  Future<Map<String, PhotoPixelSignals>> _loadPhotoPixelSignals(
    Map<String, List<SourcePhoto>> photosByMemory,
  ) async {
    final executor = _mediaWorkExecutor;
    if (executor == null) return const <String, PhotoPixelSignals>{};
    final pathByPhotoId = <String, String>{
      for (final photos in photosByMemory.values)
        for (final photo in photos)
          photo.id: photo.thumbnailPath ?? photo.localPath,
    };
    if (pathByPhotoId.isEmpty) {
      return const <String, PhotoPixelSignals>{};
    }
    final result = <String, PhotoPixelSignals>{};
    final missing = <String, String>{};
    final stamps = <String, String>{};
    for (final entry in pathByPhotoId.entries) {
      FileStat stat;
      try {
        stat = await File(entry.value).stat();
      } on FileSystemException {
        // Let the existing analysis worker handle unavailable media.
        missing[entry.key] = entry.value;
        stamps[entry.key] = 'unavailable:${entry.value}';
        _photoSignalCache.remove(entry.key);
        continue;
      }
      final stamp =
          '${entry.value}:${stat.type}:${stat.size}:${stat.modified.microsecondsSinceEpoch}:${stat.changed.microsecondsSinceEpoch}';
      stamps[entry.key] = stamp;
      final cached = _photoSignalCache[entry.key];
      if (cached != null && cached.stamp == stamp) {
        result[entry.key] = cached.signals;
      } else {
        missing[entry.key] = entry.value;
      }
    }
    if (missing.isNotEmpty) {
      final fresh = await executor.run<Map<String, PhotoPixelSignals>>(
        'travel-book-photo-signals:${missing.length}',
        MediaWorkRequest<Map<String, PhotoPixelSignals>>(
          message: missing,
          worker: TravelBookPhotoRelevanceService.extractSignalsWorker,
          decode: TravelBookPhotoRelevanceService.decodeSignalsWorkerResult,
          estimatedBytes: (missing.length * 512 * 1024)
              .clamp(1, 64 * 1024 * 1024)
              .toInt(),
        ),
      );
      result.addAll(fresh);
      for (final entry in fresh.entries) {
        _photoSignalCache.remove(entry.key);
        _photoSignalCache[entry.key] = (
          stamp: stamps[entry.key]!,
          signals: entry.value,
        );
      }
      while (_photoSignalCache.length > 256) {
        _photoSignalCache.remove(_photoSignalCache.keys.first);
      }
    }
    return result;
  }

  Future<Map<String, PhotoMetrics>> _ensureMetricsForPhotos(
    Map<String, List<SourcePhoto>> photosByMemory,
  ) {
    return _photoMetricsService.ensureMetrics([
      for (final photos in photosByMemory.values)
        for (final photo in photos)
          (
            photoId: photo.id,
            localPath: photo.localPath,
            thumbnailPath: photo.thumbnailPath,
          ),
    ]);
  }

  TravelBookThemeId _themeIdFromProject(TravelBookProject project) {
    try {
      return TravelBookThemeId.values.byName(project.themeId);
    } catch (_) {
      // A persisted theme name is presentation metadata, not a reason to make
      // an otherwise valid authored book impossible to open or regenerate.
      return TravelBookThemeId.minimal;
    }
  }

  TravelBookThemeColorId _themeColorIdFromProject(TravelBookProject project) {
    try {
      return TravelBookThemeColorId.values.byName(project.themeColorId);
    } catch (_) {
      return TravelBookThemeColorId.oceanBlue;
    }
  }

  TravelBookCoverTitlePosition _coverTitlePositionFromProject(
    TravelBookProject project,
  ) {
    try {
      return TravelBookCoverTitlePosition.values.byName(
        project.coverTitlePosition,
      );
    } catch (_) {
      return TravelBookCoverTitlePosition.centerBottom;
    }
  }

  TravelBookEditorState _cleanInteriorState(TravelBookEditorState state) {
    return state.copyWith(
      version: currentEditorStateVersion,
      steps: [
        for (final step in state.steps)
          step.copyWith(note: _stepTextCleanupService.clean(step.note) ?? ''),
      ],
    );
  }

  TravelBookGenerationPrefs _prefsFromProject(TravelBookProject project) {
    return TravelBookGenerationPrefs(
      themeId: _themeIdFromProject(project),
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
      themeColorId: _themeColorIdFromProject(project),
      coverPhotoId: project.coverPhotoId,
      subtitle: project.subtitle,
      titleAlignment: project.titleAlignment,
      mapPagesEnabled: project.mapPagesEnabled,
      showStepText: project.showStepText,
      showWeather: false,
      bookAuthor: project.bookAuthor,
      titlePagePhotoId: project.titlePagePhotoId,
      coverTitlePosition: _coverTitlePositionFromProject(project),
      localeTag: project.localeTag,
    );
  }

  Future<TravelBookEditorState> _loadPolarstepsEditorState(
    TravelBookProject project,
  ) async {
    final raw = project.editorStateJson;
    if (raw != null && raw.trim().isNotEmpty) {
      return _editorStateMigrationService.migrate(
        TravelBookEditorState.fromJsonString(raw),
      );
    }

    final selectedMemoryIds = await _loadProjectMemoryIds(project.id);
    final source = await _loadProjectSource(
      project,
      selectedMemoryIds: selectedMemoryIds,
    );
    final trip = source.summary;
    final selectedMemories = source.memories;
    final filteredPhotosByMemory = source.photosByMemory;
    final metrics = await _ensureMetricsForPhotos(filteredPhotosByMemory);
    return _editorStateMigrationService.migrate(
      _editorStateService.createInitialState(
        trip: trip,
        prefs: _prefsFromProject(project),
        memories: selectedMemories,
        photosByMemory: filteredPhotosByMemory,
        photoMetrics: metrics,
      ),
    );
  }

  TravelBookThemePack _resolveProjectTheme(
    TravelBookProject project,
    TravelBookEditorState state,
  ) {
    return withTravelBookPageColors(
      resolveTravelBookThemePack(
        baseThemeId: _themeIdFromProject(project),
        formatId: state.settings.formatId,
        themeColorId: state.settings.themeColorId,
      ),
      pageBackgroundColorHex: state.settings.pageBackgroundColorHex,
      textColorHex: state.settings.textColorHex,
      allowLowContrastText: state.settings.allowLowContrastText,
    );
  }

  String _hashSpecs(List<TravelBookPageSpec> specs) {
    final raw = specs.map((spec) => spec.toJsonString()).join('\n');
    return sha1.convert(raw.codeUnits).toString();
  }

  void _assertPolarstepsPageBudget(int pageCount) {
    if (pageCount > polarstepsMaxPages) {
      throw StateError(
        'Travel book exceeds the $polarstepsMaxPages page limit. Reduce steps or photos before generating.',
      );
    }
  }

  Future<void> _syncSelectionsFromState(
    String projectId,
    TravelBookEditorState state,
  ) async {
    await _dao.replaceMemorySelections(projectId, [
      for (var index = 0; index < state.steps.length; index++)
        TravelBookMemorySelectionsCompanion.insert(
          projectId: projectId,
          memoryId: state.steps[index].memoryId,
          sortOrder: index,
          isIncluded: Value(state.steps[index].included),
        ),
    ]);
  }

  Future<void> _requireExpectedRevision(
    String projectId,
    TravelBookProject expected,
  ) async {
    final current = await _dao.getProject(projectId);
    if (current == null ||
        current.draftRevision != expected.draftRevision ||
        current.generatedRevision != expected.generatedRevision) {
      throw _TravelBookStaleRevisionError();
    }
  }

  Future<void> _markFailedIfRevisionStillCurrent(
    String projectId,
    TravelBookProject expected, {
    bool markPreviewStale = false,
  }) async {
    try {
      await _dao.transaction(() async {
        final current = await _dao.getProject(projectId);
        if (current == null ||
            current.draftRevision != expected.draftRevision ||
            current.generatedRevision != expected.generatedRevision) {
          return;
        }
        await _dao.updateProject(
          projectId,
          TravelBookProjectsCompanion(
            status: Value(TravelBookStatus.failed.name),
            previewState: markPreviewStale
                ? Value(TravelBookPreviewState.stale.name)
                : const Value.absent(),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ),
        );
      });
    } catch (_) {
      // Preserve the original generation error. Failure-state publication is
      // diagnostic UI state and must never overwrite a newer revision or mask
      // the root failure.
    }
  }

  Future<void> _observePublishPhase() async {
    await _publishObserver?.call(TravelBookPublishPhase.beforeTransaction);
  }

  bool _sameIdsInOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }
}

class _TravelBookStaleRevisionError extends StateError {
  _TravelBookStaleRevisionError()
    : super('Travel Book revision changed before publication.');
}

class _PendingProjectSave {
  final TravelBookProjectsCompanion update;
  final Timer? timer;
  final int retryCount;

  const _PendingProjectSave({
    required this.update,
    required this.timer,
    this.retryCount = 0,
  });
}

class _PendingPageSave {
  final TravelBookPagesCompanion update;
  final Timer? timer;
  final int retryCount;

  const _PendingPageSave({
    required this.update,
    required this.timer,
    this.retryCount = 0,
  });
}

class _ExistingPageSnapshot {
  final TravelBookPage row;
  final TravelBookPageSpec spec;

  const _ExistingPageSnapshot({required this.row, required this.spec});
}

class _PersistedPageDraft {
  final String id;
  final int pageNumber;
  final String? memoryId;
  final bool isManual;
  final TravelBookPageSpec spec;
  final int createdAt;
  final int updatedAt;

  const _PersistedPageDraft({
    required this.id,
    this.pageNumber = 0,
    this.memoryId,
    required this.isManual,
    required this.spec,
    required this.createdAt,
    required this.updatedAt,
  });

  _PersistedPageDraft copyWith({int? pageNumber}) {
    return _PersistedPageDraft(
      id: id,
      pageNumber: pageNumber ?? this.pageNumber,
      memoryId: memoryId,
      isManual: isManual,
      spec: spec,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
