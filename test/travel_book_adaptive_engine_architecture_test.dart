import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const application = 'lib/features/travel_book_v2/application';
  const rendering = '$application/rendering';

  test('project service has one Polarsteps composition boundary', () {
    final source = File(
      '$application/travel_book_project_service.dart',
    ).readAsStringSync();

    expect(
      source,
      contains('TravelBookCompositionService _compositionService'),
    );
    expect(source, contains('_compositionService'));
    expect(source, isNot(contains('_paginationService.buildPages')));
    expect(source, isNot(contains('_pagination.buildPages')));
  });

  test(
    'persisted editor state is migrated at both read and write boundaries',
    () {
      final project = File(
        '$application/travel_book_project_service.dart',
      ).readAsStringSync();
      final migration = File(
        '$application/travel_book_editor_state_migration_service.dart',
      ).readAsStringSync();

      expect(
        project,
        contains(
          'TravelBookEditorStateMigrationService _editorStateMigrationService',
        ),
      );
      expect(
        project,
        contains(
          'final migratedState = _editorStateMigrationService.migrate(state);',
        ),
      );
      expect(project, contains('TravelBookEditorState.fromJsonString(raw)'));
      expect(project, contains('_editorStateMigrationService.migrate('));
      expect(
        migration,
        contains('currentVersion = travelBookEditorStateCurrentVersion'),
      );
      expect(migration, contains('throw UnsupportedError('));
      expect(migration, contains('TravelBookPhotoPageGroup.maxPhotosPerPage'));
    },
  );

  test(
    'adaptive composition uses measured narrative and shared geometry decision services',
    () {
      final source = File(
        '$application/travel_book_adaptive_memory_composition_service.dart',
      ).readAsStringSync();

      expect(source, contains('TravelBookNarrativeLayoutService _narrative'));
      expect(
        source,
        contains('TravelBookMemoryLayoutDecisionService _layoutDecision'),
      );
      expect(source, contains('_narrative.metadataFits('));
      expect(source, contains('_narrative.hasBodyCapacity('));
      expect(source, contains('_narrative.paginate('));
      expect(source, contains('_layoutDecision.resolve('));
      expect(
        source,
        contains('TravelBookPageRhythmOptimizer _rhythmOptimizer'),
      );
      expect(source, contains('_rhythmOptimizer.optimize('));
      expect(source, isNot(contains('_applyRhythmVariants(')));
      expect(source, isNot(contains('memoryGallery1up')));
      expect(source, isNot(contains('memoryGallery2up')));
    },
  );

  test(
    'preview and PDF consume persisted no-crop geometry with solver fallback',
    () {
      final preview = File(
        '$rendering/travel_book_preview_renderer.dart',
      ).readAsStringSync();
      final pdf = File(
        '$rendering/travel_book_pdf_renderer.dart',
      ).readAsStringSync();

      expect(preview, contains('data.photoLayout'));
      expect(pdf, contains('data.photoLayout'));
      expect(
        preview,
        contains('TravelBookResolvedPhotoLayoutService().resolve('),
      );
      expect(pdf, contains('TravelBookResolvedPhotoLayoutService().resolve('));
      expect(preview, contains('resolution.layout.stageAspectRatio'));
      expect(pdf, contains('resolution.layout.stageAspectRatio'));
      expect(preview, contains('preserveFullImageBounds: true'));
      expect(pdf, contains('preserveFullImageBounds: true'));
    },
  );

  test(
    'single-photo story preview and raster export share adaptive story geometry',
    () {
      final preview = File(
        '$rendering/travel_book_preview_renderer.dart',
      ).readAsStringSync();

      expect(
        'TravelBookStoryLayoutGeometryService().resolve'
            .allMatches(preview)
            .length,
        greaterThanOrEqualTo(2),
      );
      expect(preview, contains('photoAspectRatio: photo.aspectRatio'));
      expect(preview, contains('photoAspectRatio: sourcePhoto.aspectRatio'));
    },
  );

  test(
    'adaptive memory preview, PDF and pagination share one physical surface contract',
    () {
      final contract = File(
        '$application/travel_book_adaptive_memory_surface_contract.dart',
      ).readAsStringSync();
      final narrative = File(
        '$application/travel_book_narrative_layout_service.dart',
      ).readAsStringSync();
      final preview = File(
        '$rendering/travel_book_preview_renderer.dart',
      ).readAsStringSync();
      final pdf = File(
        '$rendering/travel_book_pdf_renderer.dart',
      ).readAsStringSync();

      expect(contract, contains('captionTextBaseWidth = 500.0'));
      expect(contract, contains('pagePadding = 32.0'));
      expect(
        narrative,
        contains('TravelBookAdaptiveMemorySurfaceContract.openStoryTextWidth'),
      );
      expect(
        narrative,
        contains('TravelBookAdaptiveMemorySurfaceContract.gridMeasureWidth'),
      );
      expect(
        preview,
        contains('TravelBookAdaptiveMemorySurfaceContract.pagePadding'),
      );
      expect(preview, contains('captionTextBaseWidth'));
      expect(
        pdf,
        contains('TravelBookAdaptiveMemorySurfaceContract.pagePadding'),
      );
      expect(
        pdf,
        contains(
          'TravelBookAdaptiveMemorySurfaceContract.captionTextBaseWidth',
        ),
      );
    },
  );

  test('adaptive renderer never switches memory photos to cover fit', () {
    final preview = File(
      '$rendering/travel_book_preview_renderer.dart',
    ).readAsStringSync();
    final pdf = File(
      '$rendering/travel_book_pdf_renderer.dart',
    ).readAsStringSync();

    final previewStage = _slice(
      preview,
      'class _PreviewAdaptivePhotoStage',
      'class _PreviewMemoryScaffold',
    );
    final pdfStage = _slice(
      pdf,
      'pw.Widget _buildPdfAdaptivePhotoStage',
      'Future<pw.Widget> _buildPdfMemoryScaffold',
    );
    expect(previewStage, isNot(contains('BoxFit.cover')));
    expect(pdfStage, isNot(contains('pw.BoxFit.cover')));
  });

  test(
    'memory prose/photo density policy is centralized and enforced by composer and editor options',
    () {
      final policy = File(
        '$application/travel_book_memory_composition_policy.dart',
      ).readAsStringSync();
      final composer = File(
        '$application/travel_book_adaptive_memory_composition_service.dart',
      ).readAsStringSync();
      final options = File(
        '$application/travel_book_memory_composition_options_service.dart',
      ).readAsStringSync();

      expect(policy, contains('maxNarrativePhotosPerPage = 2'));
      expect(policy, contains('travelBookMaxPhotosPerMemoryPage'));
      expect(
        composer,
        contains('TravelBookMemoryCompositionPolicy.maxNarrativePhotosPerPage'),
      );
      expect(
        options,
        contains(
          'TravelBookMemoryCompositionPolicy.canShareNarrativeWithPhotoCount',
        ),
      );

      final grouping = File(
        '$application/travel_book_photo_grouping_service.dart',
      ).readAsStringSync();
      final solver = File(
        '$application/travel_book_memory_layout_solver.dart',
      ).readAsStringSync();
      expect(
        grouping,
        contains('TravelBookMemoryCompositionPolicy.maxPhotosPerPage'),
      );
      expect(
        solver,
        contains('TravelBookMemoryCompositionPolicy.maxPhotosPerPage'),
      );
    },
  );

  test(
    'persisted overrides are revalidated after composition before publish',
    () {
      final project = File(
        '$application/travel_book_project_service.dart',
      ).readAsStringSync();
      final validator = File(
        '$application/travel_book_adaptive_memory_page_validator.dart',
      ).readAsStringSync();

      expect(
        project,
        contains(
          'TravelBookAdaptiveMemoryPageValidator _adaptiveMemoryPageValidator',
        ),
      );
      expect(project, contains('_adaptiveMemoryPageValidator.validate('));
      expect(project, contains('_validateMergedAdaptivePhotoOwnership('));
      expect(project, contains('renderablePhotoIdsByMemory'));
      expect(validator, contains('metadata_overflow:'));
      expect(validator, contains('narrative_overflow:'));
      expect(validator, contains('_photoLayoutValidator.validate('));
    },
  );

  test(
    'legacy auto-page overrides match a semantic template, not memory kind alone',
    () {
      final project = File(
        '$application/travel_book_project_service.dart',
      ).readAsStringSync();

      expect(
        project,
        contains(
          "final semanticSurface = '\${spec.pageKind.name}:\${spec.templateId.name}'",
        ),
      );
      expect(
        project,
        contains('Page kind alone is not a stable regeneration identity'),
      );
      expect(
        project,
        isNot(contains("return 'memory:\$memoryId:\${pageKind.name}'")),
      );
    },
  );

  test(
    'adaptive regeneration imports legacy author intent before composition and never replays page overrides afterward',
    () {
      final project = File(
        '$application/travel_book_project_service.dart',
      ).readAsStringSync();

      expect(project, contains('TravelBookAdaptiveAuthorIntentReconciler'));
      expect(project, contains('_adaptiveAuthorIntentReconciler.reconcile('));
      expect(project, contains('final effectiveState = authorIntent.state;'));
      expect(project, contains('final isAdaptiveGeneratedPage ='));
      expect(
        project,
        contains('final spec = matched == null || isAdaptiveGeneratedPage'),
      );
      expect(
        project,
        contains("? generated.spec\n          : _applyOverrides("),
        reason:
            'adaptive pages must reflow imported author intent through the solver instead of receiving unsafe post-compose block overrides',
      );
    },
  );

  test(
    'editor composition feasibility and production diagnostics consume the same metadata scale contract',
    () {
      final options = File(
        '$application/travel_book_memory_composition_options_service.dart',
      ).readAsStringSync();
      final composition = File(
        '$application/travel_book_composition_service.dart',
      ).readAsStringSync();
      final validator = File(
        '$application/travel_book_adaptive_memory_page_validator.dart',
      ).readAsStringSync();

      expect(options, contains('_narrative.resolveStoryMetadataScale('));
      expect(options, contains('metadataScale: metadataScale'));
      expect(options, contains('final double metadataScale;'));
      expect(composition, contains('surfacePolicy?.metadataScale ?? 1.0'));
      expect(composition, contains('metadataScale: metadataScale'));
      expect(validator, contains('surfacePolicy?.metadataScale ?? 1.0'));
      expect(validator, contains('metadata_scale_below_readability_floor'));
    },
  );

  test(
    'removed generator and planner cannot bypass the canonical adaptive boundary',
    () {
      final project = File(
        '$application/travel_book_project_service.dart',
      ).readAsStringSync();
      final composition = File(
        '$application/travel_book_composition_service.dart',
      ).readAsStringSync();

      expect(
        'saveAndGenerate(projectId)'.allMatches(project).length,
        greaterThanOrEqualTo(2),
      );
      expect(project, contains('_compositionService.composeProduction('));
      expect(project, isNot(contains('TravelBookGenerator')));
      expect(composition, isNot(contains('TravelBookCompositionMode')));
      expect(
        composition,
        contains('useCanonicalPhotoSelection: true'),
        reason:
            'structural pages must consume the same canonical photo selection as Adaptive V4',
      );
      expect(
        composition,
        contains('includeMemoryPages: false'),
        reason: 'structural paginator must never author memory pages',
      );
    },
  );

  test(
    'editor composition choices use the same adaptive media preparation as production',
    () {
      final project = File(
        '$application/travel_book_project_service.dart',
      ).readAsStringSync();
      final composition = File(
        '$application/travel_book_composition_service.dart',
      ).readAsStringSync();

      expect(composition, contains('TravelBookCompositionPreparedInputs'));
      expect(composition, contains('prepareAdaptiveInputs({'));
      expect(
        composition,
        contains('final preflight = _mediaPreflight.prepare('),
      );
      expect(
        'prepareAdaptiveInputs('.allMatches(project).length,
        greaterThanOrEqualTo(2),
        reason:
            'both compatible-option generation and stale-option application must preflight exactly like production',
      );
      expect(project, contains('photoMetrics: prepared.photoMetrics'));
      expect(project, contains('prepared.editorState,'));
    },
  );

  test('long-book rhythm beam uses persistent O(1) expansion nodes', () {
    final rhythm = File(
      '$application/travel_book_page_rhythm_optimizer.dart',
    ).readAsStringSync();

    expect(rhythm, contains('class _RhythmPath'));
    expect(rhythm, contains('final _RhythmPath? parent;'));
    expect(rhythm, contains('List<_RhythmChoice> materialize()'));
    expect(rhythm, isNot(contains('final List<_RhythmOption> options;')));
    expect(rhythm, isNot(contains('final String pathKey;')));
  });

  test(
    'hidden memory metadata policy is resolved once and honored by preview and PDF',
    () {
      final resolver = File(
        '$rendering/travel_book_page_resolver.dart',
      ).readAsStringSync();
      final preview = File(
        '$rendering/travel_book_preview_renderer.dart',
      ).readAsStringSync();
      final pdf = File(
        '$rendering/travel_book_pdf_renderer.dart',
      ).readAsStringSync();

      expect(
        resolver,
        contains('MemorySurfacePolicyBlock? memorySurfacePolicy'),
      );
      expect(
        resolver,
        contains(
          'bool get showMemoryMetadata => memorySurfacePolicy?.showMetadata ?? true;',
        ),
      );
      expect(preview, contains('if (!data.showMemoryMetadata)'));
      expect(preview, contains('if (data.showMemoryMetadata) ...['));
      expect(pdf, contains('if (!data.showMemoryMetadata)'));
      expect(pdf, contains('if (data.showMemoryMetadata) ...['));
    },
  );

  test(
    'PDF single-photo story fallback derives geometry from the real photo aspect ratio',
    () {
      final pdf = File(
        '$rendering/travel_book_pdf_renderer.dart',
      ).readAsStringSync();
      final storyEntry = _slice(
        pdf,
        'Future<pw.Widget> _buildPdfMemoryStoryOpenerTemplate',
        'Future<pw.Widget> _buildPdfMemoryStoryContinuationTemplate',
      );
      final storyRaster = _slice(
        pdf,
        'Future<_PdfRasterTextLayer> _renderStoryEditorialPageImage',
        'Future<pw.MemoryImage?> _renderGalleryEditorialPageImage',
      );
      final preview = File(
        '$rendering/travel_book_preview_renderer.dart',
      ).readAsStringSync();
      final painter = _slice(
        preview,
        'class _StoryEditorialPainter',
        'class _GalleryEditorialPainter',
      );

      expect(storyEntry, contains('_renderStoryEditorialPageImage('));
      expect(storyEntry, contains('_pdfRasterTextStack(layer, fontBundle)'));
      expect(storyRaster, contains('_StoryEditorialPainter('));
      expect(storyRaster, contains('paintTypography: false'));
      expect(
        painter,
        contains('TravelBookStoryLayoutGeometryService().resolve'),
      );
      expect(painter, contains('photoAspectRatio: sourcePhoto.aspectRatio'));
      expect(painter, isNot(contains('slotAspectRatio: 0.98')));
    },
  );

  test(
    'adaptive memory preview is a finite print surface, not a scroll container',
    () {
      final preview = File(
        '$rendering/travel_book_preview_renderer.dart',
      ).readAsStringSync();

      final hero = _slice(
        preview,
        'class _PreviewMemoryHeroCaptionTemplate',
        'class _PreviewMemoryDuoTemplate',
      );
      final caption = _slice(
        preview,
        'class _PreviewCaptionCard',
        'Color _previewBlend',
      );
      expect(hero, isNot(contains('SingleChildScrollView')));
      expect(caption, isNot(contains('SingleChildScrollView')));
    },
  );

  test('project service cannot bypass the canonical composition boundary', () {
    final project = File(
      '$application/travel_book_project_service.dart',
    ).readAsStringSync();
    final composition = File(
      '$application/travel_book_composition_service.dart',
    ).readAsStringSync();

    expect('.buildPages('.allMatches(project), isEmpty);
    expect(
      'TravelBookAdaptiveMemoryCompositionService'.allMatches(project),
      isEmpty,
      reason:
          'ProjectService may inject legacy seams but must not own adaptive pagination.',
    );
    expect(composition, contains('_structuralPagination.buildPages('));
    expect(composition, contains('_adaptiveMemories.compose('));
  });

  test('exact author layout locks fingerprint physical geometry', () {
    final solver = File(
      '$application/travel_book_memory_layout_solver.dart',
    ).readAsStringSync();
    final migration = File(
      '$application/travel_book_editor_state_migration_service.dart',
    ).readAsStringSync();

    expect(solver, contains('currentSolverVersion = 4'));
    expect(
      solver,
      contains(
        r"return 'v$currentSolverVersion:${plan.debugLabel}:$geometry';",
      ),
    );
    expect(solver, contains('return planIdFor(plan) == normalized;'));
    expect(migration, contains('isCurrentExactPlanId(value)'));
  });
}

String _slice(String source, String start, String end) {
  final from = source.indexOf(start);
  final to = source.indexOf(end, from + start.length);
  expect(from, greaterThanOrEqualTo(0), reason: start);
  expect(to, greaterThan(from), reason: end);
  return source.substring(from, to);
}
