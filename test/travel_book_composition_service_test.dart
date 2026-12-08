import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_composition_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_adaptive_memory_composition_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_generation_models.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_relevance_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_pagination_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_media_preflight_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_narrative_layout_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_selection.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editorial_copy.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookCompositionService', () {
    const pagination = TravelBookPaginationService();
    const composition = TravelBookCompositionService(
      structuralPagination: pagination,
      mediaPreflight: TravelBookMediaPreflightService(verifyFileSystem: false),
    );

    test(
      'composition result publishes immutable pages and canonical media snapshot',
      () {
        final result = composition.composeProduction(_request());
        expect(
          () => result.pages.add(result.pages.first),
          throwsUnsupportedError,
        );
        expect(result.preparedMediaByPhotoId, isNotEmpty);
        expect(result.preparedPhotoMetrics, isNotEmpty);
        expect(
          result.preparedMediaByPhotoId.keys.toSet(),
          result.preparedPhotoMetrics.keys.toSet(),
        );
        expect(
          () => result.preparedMediaByPhotoId.clear(),
          throwsUnsupportedError,
        );
        expect(
          () => result.preparedPhotoMetrics.clear(),
          throwsUnsupportedError,
        );
      },
    );

    test('authored interior paper reaches generated page specs', () {
      final base = _request();
      final result = composition.composeProduction(
        TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            settings: base.editorState.settings.copyWith(
              pageBackgroundColorHex: '#E8EEF5',
              textColorHex: '#17324D',
            ),
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: base.photosByMemory,
          photoMetrics: base.photoMetrics,
        ),
      );

      final interior = result.pages.firstWhere(
        (page) => page.spec.pageKind == TravelBookPageKind.memory,
      );
      expect(
        interior.spec.blocks.whereType<BackgroundBlock>().first.colorHex,
        '#E8EEF5',
      );
    });

    test(
      'photo-only mode hides all visible memory copy without mutating authored text',
      () {
        final base = _request();
        final photoOnlyState = base.editorState.copyWith(
          settings: base.editorState.settings.copyWith(showStepText: false),
        );
        final photoOnly = composition.composeProduction(
          TravelBookCompositionRequest(
            trip: base.trip,
            localeTag: base.localeTag,
            editorState: photoOnlyState,
            theme: base.theme,
            memories: base.memories,
            photosByMemory: base.photosByMemory,
            photoMetrics: base.photoMetrics,
          ),
        );

        final memoryPages = photoOnly.pages
            .where((page) => page.spec.pageKind == TravelBookPageKind.memory)
            .toList(growable: false);
        expect(memoryPages, isNotEmpty);
        for (final page in memoryPages) {
          expect(page.spec.blocks.whereType<TextBlock>(), isEmpty);
          expect(page.spec.blocks.whereType<StepMetaBlock>(), isEmpty);
          expect(
            page.spec.blocks.whereType<MemorySurfacePolicyBlock>().any(
              (policy) => !policy.showMetadata,
            ),
            isTrue,
          );
          expect(
            page.spec.blocks.any(
              (block) => block is PhotoBlock || block is PhotoGridBlock,
            ),
            isTrue,
          );
        }
        expect(photoOnly.diagnostics.errors, isEmpty);
        expect(photoOnlyState.steps.single.note, 'A short memory.');

        final restored = composition.composeProduction(base);
        final restoredMemory = restored.pages.firstWhere(
          (page) => page.spec.pageKind == TravelBookPageKind.memory,
        );
        expect(restoredMemory.spec.blocks.whereType<TextBlock>(), isNotEmpty);
        expect(restored.diagnostics.errors, isEmpty);
      },
    );

    test('weather visibility removes only weather fields from every page', () {
      final base = _request();
      final hiddenState = base.editorState.copyWith(
        settings: base.editorState.settings.copyWith(showWeather: false),
        steps: [
          base.editorState.steps.single.copyWith(
            rating: 4,
            stepMeta: const TravelBookStepMetaSnapshot(
              weatherCode: 61,
              weatherLabel: 'Rain',
              temperatureC: 18,
            ),
          ),
        ],
      );
      final hidden = composition.composeProduction(
        TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: hiddenState,
          theme: base.theme,
          memories: base.memories,
          photosByMemory: base.photosByMemory,
          photoMetrics: base.photoMetrics,
        ),
      );

      final meta = hidden.pages
          .expand((page) => page.spec.blocks.whereType<StepMetaBlock>())
          .single;
      expect(meta.dateLabel, 'Jul 27, 2026');
      expect(meta.tripDayLabel, 'DAY 1');
      expect(meta.rating, 4);
      expect(meta.weatherLabel, isNull);
      expect(meta.weatherCode, isNull);
      expect(meta.weatherIconKey, isNull);
      expect(meta.temperatureLabel, isNull);
    });

    test('removed fixed templates stay excluded after regeneration', () {
      final base = _request();
      final result = composition.composeProduction(
        TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            excludedGeneratedTemplateIds: const {
              TravelBookTemplateId.coverHero,
              TravelBookTemplateId.summaryEditorial,
            },
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: base.photosByMemory,
          photoMetrics: base.photoMetrics,
        ),
      );

      final templates = result.pages
          .map((page) => page.spec.templateId)
          .toSet();
      expect(templates, isNot(contains(TravelBookTemplateId.coverHero)));
      expect(templates, isNot(contains(TravelBookTemplateId.summaryEditorial)));
      expect(
        result.pages.any(
          (page) => page.spec.pageKind == TravelBookPageKind.memory,
        ),
        isTrue,
      );
    });

    test(
      'adaptive preparation removes media whose geometry cannot be proven before editor choices',
      () {
        final base = _request();
        final prepared = composition.prepareAdaptiveInputs(
          editorState: base.editorState,
          photosByMemory: base.photosByMemory,
          photoMetrics: const <String, PhotoMetrics>{},
        );

        expect(prepared.availablePhotoIds, isEmpty);
        expect(prepared.photoMetrics, isEmpty);
        expect(
          resolveTravelBookSelectedPhotoIds(prepared.editorState.steps.single),
          isEmpty,
        );
        expect(
          prepared.mediaIssues.any(
            (issue) =>
                issue.code == 'missing_media' &&
                issue.photoId == 'photo-1' &&
                issue.memoryId == 'memory-1',
          ),
          isTrue,
        );
      },
    );

    test(
      'composition persists normalized author intent for changed media geometry',
      () {
        const solver = TravelBookMemoryLayoutSolver();
        final base = _request();
        final secondPhoto = SourcePhoto(
          id: 'photo-2',
          memoryId: 'memory-1',
          localPath: '/tmp/photo-2.jpg',
          thumbnailPath: '/tmp/photo-2-thumb.jpg',
          createdAt: DateTime.utc(2026, 7, 27),
        );
        final originalPlan = solver
            .compatiblePlans(aspectRatios: const <double>[4 / 3, 4 / 3])
            .firstWhere(
              (plan) => plan.variant == TravelBookLayoutVariant.duoSideBySide,
            );
        final step = base.editorState.steps.single.copyWith(
          allPhotoIds: const <String>['photo-1', 'photo-2'],
          photoGroupingIsManual: true,
          pageGroups: <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'group-1',
              photoIds: const <String>['photo-1', 'photo-2'],
              layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
              layoutPlanIdOverride: solver.planIdFor(originalPlan),
            ),
          ],
        );
        final request = TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: <String, List<SourcePhoto>>{
            'memory-1': <SourcePhoto>[
              ...base.photosByMemory['memory-1']!,
              secondPhoto,
            ],
          },
          photoMetrics: const <String, PhotoMetrics>{
            'photo-1': PhotoMetrics(
              photoId: 'photo-1',
              width: 900,
              height: 1500,
              orientation: PhotoOrientation.portrait,
            ),
            'photo-2': PhotoMetrics(
              photoId: 'photo-2',
              width: 1600,
              height: 1000,
              orientation: PhotoOrientation.landscape,
            ),
          },
        );

        final result = composition.composeProduction(request);
        final effectiveGroup =
            result.effectiveEditorState.steps.single.pageGroups.single;

        expect(
          effectiveGroup.layoutVariantOverride,
          TravelBookLayoutVariant.duoSideBySide,
        );
        expect(effectiveGroup.layoutPlanIdOverride, isNull);
        expect(
          result.diagnostics.warnings,
          contains('author_layout_plan_downgraded_to_variant:memory-1:group-1'),
        );
        expect(result.diagnostics.errors, isEmpty);
      },
    );

    test(
      'manual printed location survives source POI and place through final composition',
      () {
        final base = _request();
        final step = base.editorState.steps.single.copyWith(
          locationLabel: 'Author corrected location',
          locationLabelIsManual: true,
        );
        final request = TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: base.photosByMemory,
          photoMetrics: base.photoMetrics,
        );

        final result = composition.composeProduction(request);
        final memoryPages = result.pages.where(
          (page) => page.memoryId == 'memory-1',
        );
        final headers = <StoryHeaderBlock>[
          for (final page in memoryPages)
            ...page.spec.blocks.whereType<StoryHeaderBlock>(),
        ];
        final visibleLocations = <String>[
          for (final page in result.pages.where(
            (page) => page.memoryId == 'memory-1',
          ))
            for (final block in page.spec.blocks.whereType<TextBlock>())
              if (block.field == 'locationLabel') block.displayValue,
        ];

        expect(result.diagnostics.errors, isEmpty);
        expect(headers, isNotEmpty);
        expect(
          headers.every(
            (header) => header.locationLabel == 'Author corrected location',
          ),
          isTrue,
        );
        expect(visibleLocations, contains('Author corrected location'));
        expect(visibleLocations, isNot(contains('Ankara · Turkey')));
      },
    );

    test(
      'manual exact photo layout lock survives adaptive composition byte-for-byte',
      () {
        const solver = TravelBookMemoryLayoutSolver();
        final base = _request();
        final secondPhoto = SourcePhoto(
          id: 'photo-2',
          memoryId: 'memory-1',
          localPath: '/tmp/photo-2.jpg',
          thumbnailPath: '/tmp/photo-2-thumb.jpg',
          createdAt: DateTime.utc(2026, 7, 27),
        );
        const metrics = <String, PhotoMetrics>{
          'photo-1': PhotoMetrics(
            photoId: 'photo-1',
            width: 900,
            height: 1500,
            orientation: PhotoOrientation.portrait,
          ),
          'photo-2': PhotoMetrics(
            photoId: 'photo-2',
            width: 1600,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        };
        final exactPlan = solver
            .compatiblePlans(
              aspectRatios: const <double>[900 / 1500, 1600 / 1000],
            )
            .firstWhere(
              (plan) => plan.variant == TravelBookLayoutVariant.duoAsymmetric,
              orElse: () => solver
                  .compatiblePlans(
                    aspectRatios: const <double>[900 / 1500, 1600 / 1000],
                  )
                  .first,
            );
        final group = TravelBookPhotoPageGroup(
          id: 'locked-group',
          photoIds: const <String>['photo-1', 'photo-2'],
          layoutVariantOverride: exactPlan.variant,
          layoutPlanIdOverride: solver.planIdFor(exactPlan),
        );
        final step = base.editorState.steps.single.copyWith(
          note: '',
          allPhotoIds: const <String>['photo-1', 'photo-2'],
          pageGroups: <TravelBookPhotoPageGroup>[group],
          photoGroupingIsManual: true,
        );
        final request = TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: <String, List<SourcePhoto>>{
            'memory-1': <SourcePhoto>[
              base.photosByMemory['memory-1']!.single,
              secondPhoto,
            ],
          },
          photoMetrics: metrics,
        );

        final result = composition.composeProduction(request);
        final photoPage = result.pages.firstWhere(
          (page) =>
              page.memoryId == 'memory-1' &&
              page.spec.blocks.whereType<PhotoLayoutBlock>().isNotEmpty,
        );
        final resolved = photoPage.spec.blocks
            .whereType<PhotoLayoutBlock>()
            .single;

        expect(result.diagnostics.errors, isEmpty);
        expect(photoPage.spec.layoutVariant, exactPlan.variant);
        expect(resolved.userLocked, isTrue);
        expect(
          resolved.solverVersion,
          TravelBookMemoryLayoutSolver.currentSolverVersion,
        );
        expect(resolved.planId, solver.planIdFor(exactPlan));
        expect(
          result
              .effectiveEditorState
              .steps
              .single
              .pageGroups
              .single
              .layoutPlanIdOverride,
          solver.planIdFor(exactPlan),
        );
      },
    );

    test(
      'composition fails closed when an adaptive renderer drops a manual layout lock',
      () {
        const solver = TravelBookMemoryLayoutSolver();
        final base = _request();
        final secondPhoto = SourcePhoto(
          id: 'photo-2',
          memoryId: 'memory-1',
          localPath: '/tmp/photo-2.jpg',
          thumbnailPath: '/tmp/photo-2-thumb.jpg',
          createdAt: DateTime.utc(2026, 7, 27),
        );
        const metrics = <String, PhotoMetrics>{
          'photo-1': PhotoMetrics(
            photoId: 'photo-1',
            width: 900,
            height: 1500,
            orientation: PhotoOrientation.portrait,
          ),
          'photo-2': PhotoMetrics(
            photoId: 'photo-2',
            width: 1600,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        };
        final exactPlan = solver
            .compatiblePlans(
              aspectRatios: const <double>[900 / 1500, 1600 / 1000],
            )
            .first;
        final step = base.editorState.steps.single.copyWith(
          note: '',
          allPhotoIds: const <String>['photo-1', 'photo-2'],
          pageGroups: <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'locked-group',
              photoIds: const <String>['photo-1', 'photo-2'],
              layoutVariantOverride: exactPlan.variant,
              layoutPlanIdOverride: solver.planIdFor(exactPlan),
            ),
          ],
          photoGroupingIsManual: true,
        );
        final request = TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: <String, List<SourcePhoto>>{
            'memory-1': <SourcePhoto>[
              base.photosByMemory['memory-1']!.single,
              secondPhoto,
            ],
          },
          photoMetrics: metrics,
        );
        final strictComposition = TravelBookCompositionService(
          structuralPagination: pagination,
          mediaPreflight: const TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
          adaptiveMemories: const _UnlockingAdaptiveService(),
        );

        expect(
          () => strictComposition.composeProduction(request),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('manual_layout_lock_not_marked_locked'),
            ),
          ),
        );
      },
    );

    test('single-photo card choice passes the complete diagnostics gate', () {
      final base = _request();
      final step = base.editorState.steps.single.copyWith(
        pageGroups: const <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(
            id: 'group-1',
            photoIds: <String>['photo-1'],
            layoutVariantOverride: TravelBookLayoutVariant.singlePhotoCard,
          ),
        ],
        photoGroupingIsManual: true,
      );
      final request = TravelBookCompositionRequest(
        trip: base.trip,
        localeTag: base.localeTag,
        editorState: base.editorState.copyWith(
          steps: <TravelBookEditorStepState>[step],
        ),
        theme: base.theme,
        memories: base.memories,
        photosByMemory: base.photosByMemory,
        photoMetrics: base.photoMetrics,
      );

      final result = composition.composeProduction(request);
      final page = result.pages.singleWhere(
        (page) => page.memoryId == 'memory-1',
      );

      expect(result.diagnostics.errors, isEmpty);
      expect(page.spec.templateId, TravelBookTemplateId.memoryHeroCaption);
      expect(
        result
            .effectiveEditorState
            .steps
            .single
            .pageGroups
            .single
            .layoutVariantOverride,
        TravelBookLayoutVariant.singlePhotoCard,
      );
    });

    test('single-photo story choice works without narrative text', () {
      final base = _request();
      final step = base.editorState.steps.single.copyWith(
        note: '',
        noteIsManual: true,
        pageGroups: const <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(
            id: 'group-1',
            photoIds: <String>['photo-1'],
            layoutVariantOverride: TravelBookLayoutVariant.singlePhotoStory,
          ),
        ],
        photoGroupingIsManual: true,
      );
      final request = TravelBookCompositionRequest(
        trip: base.trip,
        localeTag: base.localeTag,
        editorState: base.editorState.copyWith(
          steps: <TravelBookEditorStepState>[step],
        ),
        theme: base.theme,
        memories: base.memories,
        photosByMemory: base.photosByMemory,
        photoMetrics: base.photoMetrics,
      );

      final result = composition.composeProduction(request);
      final page = result.pages.singleWhere(
        (page) => page.memoryId == 'memory-1',
      );

      expect(result.diagnostics.errors, isEmpty);
      expect(page.spec.templateId, TravelBookTemplateId.memoryStoryOpener);
      expect(
        page.spec.blocks.whereType<TextBlock>().where(
          (block) => block.field == 'note' && block.displayValue.isNotEmpty,
        ),
        isEmpty,
      );
    });

    test('manual page membership survives a renderer slot-order change', () {
      const solver = TravelBookMemoryLayoutSolver();
      final base = _request();
      final secondPhoto = SourcePhoto(
        id: 'photo-2',
        memoryId: 'memory-1',
        localPath: '/tmp/photo-2.jpg',
        thumbnailPath: '/tmp/photo-2-thumb.jpg',
        createdAt: DateTime.utc(2026, 7, 27),
      );
      const metrics = <String, PhotoMetrics>{
        'photo-1': PhotoMetrics(
          photoId: 'photo-1',
          width: 900,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'photo-2': PhotoMetrics(
          photoId: 'photo-2',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      };
      final plan = solver
          .editorHeroCompatiblePlans(
            aspectRatios: const <double>[1600 / 1000, 900 / 1500],
          )
          .first;
      final step = base.editorState.steps.single.copyWith(
        note: '',
        allPhotoIds: const <String>['photo-1', 'photo-2'],
        pageGroups: <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(
            id: 'locked-group',
            photoIds: const <String>['photo-1', 'photo-2'],
            heroPhotoIdOverride: 'photo-2',
            layoutVariantOverride: plan.variant,
            layoutPlanIdOverride: solver.planIdFor(plan),
          ),
        ],
        photoGroupingIsManual: true,
      );
      final request = TravelBookCompositionRequest(
        trip: base.trip,
        localeTag: base.localeTag,
        editorState: base.editorState.copyWith(
          steps: <TravelBookEditorStepState>[step],
        ),
        theme: base.theme,
        memories: base.memories,
        photosByMemory: <String, List<SourcePhoto>>{
          'memory-1': <SourcePhoto>[
            base.photosByMemory['memory-1']!.single,
            secondPhoto,
          ],
        },
        photoMetrics: metrics,
      );
      final result = composition.composeProduction(request);

      expect(result.diagnostics.errors, isEmpty);
      final renderedIds =
          result.pages
              .firstWhere(
                (page) =>
                    page.memoryId == 'memory-1' &&
                    page.spec.blocks.whereType<PhotoBlock>().length == 2,
              )
              .spec
              .blocks
              .whereType<PhotoBlock>()
              .toList()
            ..sort((a, b) => a.slot.compareTo(b.slot));
      expect(renderedIds.map((photo) => photo.photoId), const <String>[
        'photo-2',
        'photo-1',
      ]);
    });

    test('separate narrative placement is a final composition invariant', () {
      final base = _request();
      final step = base.editorState.steps.single.copyWith(
        narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
      );
      final request = TravelBookCompositionRequest(
        trip: base.trip,
        localeTag: base.localeTag,
        editorState: base.editorState.copyWith(
          steps: <TravelBookEditorStepState>[step],
        ),
        theme: base.theme,
        memories: base.memories,
        photosByMemory: base.photosByMemory,
        photoMetrics: base.photoMetrics,
      );

      final result = composition.composeProduction(request);
      expect(result.diagnostics.errors, isEmpty);
      final narrativePages = result.pages.where(
        (page) =>
            page.memoryId == 'memory-1' &&
            page.spec.blocks.whereType<TextBlock>().any(
              (block) =>
                  block.field == 'note' && block.displayValue.trim().isNotEmpty,
            ),
      );
      expect(narrativePages, isNotEmpty);
      for (final page in narrativePages) {
        expect(
          page.spec.blocks.any(
            (block) => block is PhotoBlock || block is PhotoGridBlock,
          ),
          isFalse,
        );
      }
    });

    test(
      'composition fails closed when adaptive code ignores separate narrative intent',
      () {
        final base = _request();
        final step = base.editorState.steps.single.copyWith(
          narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
        );
        final request = TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: base.photosByMemory,
          photoMetrics: base.photoMetrics,
        );
        final strictComposition = TravelBookCompositionService(
          structuralPagination: pagination,
          mediaPreflight: const TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
          adaptiveMemories: const _ForcingNarrativePlacementAdaptiveService(
            TravelBookNarrativePlacement.automatic,
          ),
        );

        expect(
          () => strictComposition.composeProduction(request),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('manual_narrative_separate_not_preserved:memory-1'),
            ),
          ),
        );
      },
    );

    test(
      'share narrative placement is preserved unless incompatibility is explicit',
      () {
        final base = _request();
        final step = base.editorState.steps.single.copyWith(
          narrativePlacement:
              TravelBookNarrativePlacement.shareWithFirstPhotoPage,
        );
        final request = TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: base.photosByMemory,
          photoMetrics: base.photoMetrics,
        );

        final result = composition.composeProduction(request);
        expect(result.diagnostics.errors, isEmpty);
        expect(
          result.diagnostics.warnings,
          isNot(contains('narrative_share_override_incompatible:memory-1')),
        );
        final firstNarrativePage = result.pages.firstWhere(
          (page) =>
              page.memoryId == 'memory-1' &&
              page.spec.blocks.whereType<TextBlock>().any(
                (block) =>
                    block.field == 'note' &&
                    block.displayValue.trim().isNotEmpty,
              ),
        );
        expect(
          firstNarrativePage.spec.blocks.any(
            (block) => block is PhotoBlock || block is PhotoGridBlock,
          ),
          isTrue,
        );
      },
    );

    test(
      'composition fails closed when share intent is silently separated',
      () {
        final base = _request();
        final step = base.editorState.steps.single.copyWith(
          narrativePlacement:
              TravelBookNarrativePlacement.shareWithFirstPhotoPage,
        );
        final request = TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: base.photosByMemory,
          photoMetrics: base.photoMetrics,
        );
        final strictComposition = TravelBookCompositionService(
          structuralPagination: pagination,
          mediaPreflight: const TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
          adaptiveMemories: const _ForcingNarrativePlacementAdaptiveService(
            TravelBookNarrativePlacement.separateTextPage,
          ),
        );

        expect(
          () => strictComposition.composeProduction(request),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('manual_narrative_share_not_preserved:memory-1'),
            ),
          ),
        );
      },
    );

    test('adaptive memory pages always retain semantic story metadata', () {
      final result = composition.composeProduction(_request());
      final memoryPages = result.pages
          .where((page) => page.spec.pageKind == TravelBookPageKind.memory)
          .toList(growable: false);

      expect(memoryPages, isNotEmpty);
      for (final page in memoryPages) {
        final header = page.spec.blocks.whereType<StoryHeaderBlock>().single;
        expect(header.title, isNotEmpty);
        expect(header.countryId, 'TR');
        expect(header.countryName, 'Turkey');
        expect(header.locationLabel, isNotEmpty);
      }
      expect(result.diagnostics.errors, isEmpty);
    });

    test('source semantics survive when legacy editor snapshot is blank', () {
      final base = _request();
      final legacyStep = base.editorState.steps.single.copyWith(
        title: '',
        countryId: '',
        countryName: '',
        placeName: '',
        poiName: '',
        locationLabel: '',
        dateLabel: '',
      );
      final request = TravelBookCompositionRequest(
        trip: base.trip,
        localeTag: base.localeTag,
        editorState: base.editorState.copyWith(
          steps: <TravelBookEditorStepState>[legacyStep],
        ),
        theme: base.theme,
        memories: base.memories,
        photosByMemory: base.photosByMemory,
        photoMetrics: base.photoMetrics,
      );

      final result = composition.composeProduction(request);
      final memoryPages = result.pages
          .where((page) => page.memoryId == 'memory-1')
          .toList(growable: false);
      expect(memoryPages, isNotEmpty);
      final visible = memoryPages.firstWhere(
        (page) => !page.spec.blocks.whereType<MemorySurfacePolicyBlock>().any(
          (policy) => !policy.showMetadata,
        ),
      );
      final header = visible.spec.blocks.whereType<StoryHeaderBlock>().single;
      expect(header.title, 'Ankara');
      expect(header.locationLabel, 'Turkey');
      expect(header.countryId, 'TR');
      expect(header.countryName, 'Turkey');
      expect(
        visible.spec.blocks.whereType<TextBlock>().any(
          (block) =>
              block.field == 'date' && block.displayValue.trim().isNotEmpty,
        ),
        isTrue,
      );
      expect(result.diagnostics.errors, isEmpty);
    });

    test(
      'source date survives a blank legacy snapshot and fails closed if composition changes it',
      () {
        final base = _request();
        final legacyStep = base.editorState.steps.single.copyWith(
          dateLabel: '',
        );
        final request = TravelBookCompositionRequest(
          trip: base.trip,
          localeTag: base.localeTag,
          editorState: base.editorState.copyWith(
            steps: <TravelBookEditorStepState>[legacyStep],
          ),
          theme: base.theme,
          memories: base.memories,
          photosByMemory: base.photosByMemory,
          photoMetrics: base.photoMetrics,
        );
        final strictComposition = TravelBookCompositionService(
          structuralPagination: pagination,
          mediaPreflight: const TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
          adaptiveMemories: const _WrongDateAdaptiveService(),
        );

        expect(
          () => strictComposition.composeProduction(request),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('memory_date_lost:memory-1'),
            ),
          ),
        );
      },
    );

    test(
      'adaptive composition fails closed when semantic location changes identity',
      () {
        final strictComposition = TravelBookCompositionService(
          structuralPagination: pagination,
          mediaPreflight: const TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
          adaptiveMemories: const _WrongLocationAdaptiveService(),
        );

        expect(
          () => strictComposition.composeProduction(_request()),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('memory_location_identity_lost:memory-1'),
            ),
          ),
        );
      },
    );

    test(
      'adaptive composition fails closed when narrative fit invariant rejects a page',
      () {
        final strictComposition = TravelBookCompositionService(
          structuralPagination: pagination,
          mediaPreflight: const TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
          narrativeLayout: const _RejectAllNarrativeLayoutService(),
        );

        expect(
          () => strictComposition.composeProduction(_request()),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('narrative_overflow'),
            ),
          ),
        );
      },
    );

    test(
      'metadata reflow stays valid through the full composition diagnostics gate',
      () {
        final request = _request();
        final longTitle = List<String>.filled(
          4,
          'Uluslararası Çok Uzun Hatıra Başlığı',
        ).join(' ');
        final longPlace = List<String>.filled(
          4,
          'Tarihî Merkez Bölgesi',
        ).join(' ');
        final step = request.editorState.steps.single.copyWith(
          title: longTitle,
          note: '',
          poiName: null,
          placeName: longPlace,
          locationLabel: null,
          countryName: 'Türkiye',
        );
        final reflowRequest = TravelBookCompositionRequest(
          trip: request.trip,
          localeTag: 'tr-TR',
          editorState: request.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: request.theme,
          memories: request.memories,
          photosByMemory: request.photosByMemory,
          photoMetrics: request.photoMetrics,
          pixelSignalsByPhotoId: request.pixelSignalsByPhotoId,
        );

        final result = composition.composeProduction(reflowRequest);
        final memoryPages = result.pages
            .where((page) => page.memoryId == 'memory-1')
            .toList(growable: false);

        expect(result.diagnostics.errors, isEmpty);
        expect(memoryPages.length, greaterThanOrEqualTo(2));
        expect(
          memoryPages.first.spec.templateId,
          TravelBookTemplateId.memoryStoryOpener,
        );
        final photoContinuation = memoryPages.firstWhere(
          (page) => page.spec.blocks.any(
            (block) => block is PhotoBlock || block is PhotoGridBlock,
          ),
        );
        expect(
          photoContinuation.spec.blocks
              .whereType<MemorySurfacePolicyBlock>()
              .single
              .showMetadata,
          isFalse,
        );
        expect(photoContinuation.spec.blocks.whereType<TextBlock>(), isEmpty);
        expect(
          photoContinuation.spec.blocks.whereType<StepMetaBlock>(),
          isEmpty,
        );
      },
    );

    test(
      'long prose continuations pass diagnostics with exactly one visible metadata surface',
      () {
        final request = _request();
        final longNote = List<String>.generate(
          240,
          (index) =>
              'Authored detail $index must remain lossless across continuation pages.',
        ).join(' ');
        final step = request.editorState.steps.single.copyWith(note: longNote);
        final longRequest = TravelBookCompositionRequest(
          trip: request.trip,
          localeTag: 'en',
          editorState: request.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: request.theme,
          memories: request.memories,
          photosByMemory: request.photosByMemory,
          photoMetrics: request.photoMetrics,
          pixelSignalsByPhotoId: request.pixelSignalsByPhotoId,
        );

        final result = composition.composeProduction(longRequest);
        final memoryPages = result.pages
            .where((page) => page.memoryId == 'memory-1')
            .toList(growable: false);

        expect(result.diagnostics.errors, isEmpty);
        expect(memoryPages.length, greaterThan(1));
        final visibleSurfaces = memoryPages
            .where((page) {
              final policies = page.spec.blocks
                  .whereType<MemorySurfacePolicyBlock>()
                  .toList();
              return policies.isEmpty || policies.single.showMetadata;
            })
            .toList(growable: false);
        expect(visibleSurfaces, hasLength(1));

        final continuations = memoryPages.where(
          (page) =>
              page.spec.templateId ==
              TravelBookTemplateId.memoryStoryContinuation,
        );
        expect(continuations, isNotEmpty);
        for (final page in continuations) {
          expect(
            page.spec.blocks
                .whereType<MemorySurfacePolicyBlock>()
                .single
                .showMetadata,
            isFalse,
          );
          expect(page.spec.blocks.whereType<StoryHeaderBlock>(), hasLength(1));
          expect(
            page.spec.blocks.whereType<TextBlock>().where(
              (block) => const <String>{
                'title',
                'locationLabel',
                'date',
              }.contains(block.field),
            ),
            isEmpty,
          );
        }

        final reconstructed = <String>[
          for (final page in memoryPages)
            for (final block in page.spec.blocks.whereType<TextBlock>())
              if (block.field == 'note' && block.displayValue.trim().isNotEmpty)
                block.displayValue.trim(),
        ].join(' ');
        expect(
          reconstructed.split(RegExp(r'\s+')),
          longNote.split(RegExp(r'\s+')),
        );
      },
    );

    test(
      'bounded story metadata scale survives the complete diagnostics gate',
      () {
        final request = _request();
        final scalable = _scalableCompositionDiagnosticsTitle();
        final step = request.editorState.steps.single.copyWith(
          title: scalable.title,
          note: '',
          poiName: null,
          placeName: 'Ankara',
          locationLabel: null,
          countryName: 'Turkey',
        );
        final scaledRequest = TravelBookCompositionRequest(
          trip: request.trip,
          localeTag: 'en',
          editorState: request.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: request.theme,
          memories: request.memories,
          photosByMemory: request.photosByMemory,
          photoMetrics: request.photoMetrics,
          pixelSignalsByPhotoId: request.pixelSignalsByPhotoId,
        );

        final result = composition.composeProduction(scaledRequest);
        expect(result.diagnostics.errors, isEmpty);
        final scaledStory = result.pages.firstWhere(
          (page) =>
              page.memoryId == 'memory-1' &&
              page.spec.blocks.whereType<MemorySurfacePolicyBlock>().any(
                (policy) => policy.metadataScale < 1.0,
              ),
        );
        final policy = scaledStory.spec.blocks
            .whereType<MemorySurfacePolicyBlock>()
            .single;
        expect(policy.metadataScale, scalable.scale);
        expect(
          scaledStory.spec.blocks
              .whereType<TextBlock>()
              .firstWhere((block) => block.field == 'title')
              .displayValue,
          scalable.title,
        );
      },
    );

    test('adaptive composition validates metadata even when note is empty', () {
      final request = _request();
      final step = request.editorState.steps.single.copyWith(note: '');
      final metadataOnly = TravelBookCompositionRequest(
        trip: request.trip,
        localeTag: request.localeTag,
        editorState: request.editorState.copyWith(
          steps: <TravelBookEditorStepState>[step],
        ),
        theme: request.theme,
        memories: request.memories,
        photosByMemory: request.photosByMemory,
        photoMetrics: request.photoMetrics,
        pixelSignalsByPhotoId: request.pixelSignalsByPhotoId,
      );
      final strictComposition = TravelBookCompositionService(
        structuralPagination: pagination,
        mediaPreflight: const TravelBookMediaPreflightService(
          verifyFileSystem: false,
        ),
        narrativeLayout: const _RejectMetadataLayoutService(),
      );

      expect(
        () => strictComposition.composeProduction(metadataOnly),
        throwsA(
          isA<StateError>().having(
            (error) => error.message.toString(),
            'message',
            contains('metadata_overflow'),
          ),
        ),
      );
    });

    test('adaptive composition never silently drops an included memory', () {
      final request = _request();
      final step = request.editorState.steps.single.copyWith(
        pageGroups: const <TravelBookPhotoPageGroup>[],
        photoGroupingIsManual: true,
      );
      final missingSource = TravelBookCompositionRequest(
        trip: request.trip,
        localeTag: request.localeTag,
        editorState: request.editorState.copyWith(
          steps: <TravelBookEditorStepState>[step],
        ),
        theme: request.theme,
        memories: const <SourceMemory>[],
        photosByMemory: const <String, List<SourcePhoto>>{},
        photoMetrics: const <String, PhotoMetrics>{},
      );

      expect(
        () => composition.composeProduction(missingSource),
        throwsA(
          isA<StateError>().having(
            (error) => error.message.toString(),
            'message',
            contains('included_memory_not_rendered:memory-1'),
          ),
        ),
      );
    });

    test(
      'adaptive structural pages use canonical selection for legacy automatic state',
      () {
        final request = _request();
        final legacyStep = request.editorState.steps.single.copyWith(
          pageGroups: const <TravelBookPhotoPageGroup>[],
          photoGroupingIsManual: false,
        );
        final legacyRequest = TravelBookCompositionRequest(
          trip: request.trip,
          localeTag: request.localeTag,
          editorState: request.editorState.copyWith(
            steps: <TravelBookEditorStepState>[legacyStep],
          ),
          theme: request.theme,
          memories: request.memories,
          photosByMemory: request.photosByMemory,
          photoMetrics: request.photoMetrics,
        );

        final adaptive = composition.composeProduction(legacyRequest);
        final summary = adaptive.pages
            .firstWhere(
              (page) =>
                  page.spec.templateId == TravelBookTemplateId.summaryEditorial,
            )
            .spec
            .blocks
            .whereType<SummaryEditorialBlock>()
            .single;
        expect(
          summary.metrics.singleWhere((metric) => metric.key == 'photos').value,
          '1',
        );
        expect(adaptive.diagnostics.errors, isEmpty);
      },
    );

    test(
      'adaptive composition rejects a photo rendered under the wrong memory',
      () {
        final strictComposition = TravelBookCompositionService(
          structuralPagination: pagination,
          mediaPreflight: const TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
          adaptiveMemories: const _WrongMemoryAdaptiveService(),
        );

        expect(
          () => strictComposition.composeProduction(_request()),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('photo_rendered_on_wrong_memory:photo-1'),
            ),
          ),
        );
      },
    );

    test(
      'adaptive composition fails closed if pagination loses narrative text',
      () {
        final request = _request();
        final strictComposition = TravelBookCompositionService(
          structuralPagination: pagination,
          mediaPreflight: const TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
          adaptiveMemories: const _DroppingNarrativeAdaptiveService(),
        );

        expect(
          () => strictComposition.composeProduction(request),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('memory_narrative_mismatch:memory-1'),
            ),
          ),
        );
      },
    );

    test(
      'adaptive composition allows visible memory metadata on exactly one surface',
      () {
        final strictComposition = TravelBookCompositionService(
          structuralPagination: pagination,
          mediaPreflight: const TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
          adaptiveMemories: const _RepeatingMetadataAdaptiveService(),
        );

        expect(
          () => strictComposition.composeProduction(
            _largeRequest(memoryCount: 6),
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('memory_visible_metadata_surface_count:'),
            ),
          ),
        );
      },
    );

    test(
      'large adaptive book is deterministic and lossless across mixed media',
      () {
        final request = _largeRequest(memoryCount: 120);
        final stopwatch = Stopwatch()..start();
        final first = composition.composeProduction(request);
        final second = composition.composeProduction(request);
        stopwatch.stop();

        expect(first.diagnostics.errors, isEmpty);
        expect(second.diagnostics.errors, isEmpty);
        expect(
          second.pages.map((page) => page.spec.toJsonString()).toList(),
          first.pages.map((page) => page.spec.toJsonString()).toList(),
        );

        final selected = <String>{
          for (final step in request.editorState.steps)
            ...resolveTravelBookSelectedPhotoIds(step),
        };
        final rendered = <String>[
          for (final page in first.pages)
            if (page.spec.pageKind == TravelBookPageKind.memory)
              for (final block in page.spec.blocks)
                if (block is PhotoBlock)
                  block.photoId
                else if (block is PhotoGridBlock)
                  for (final photo in block.photos) photo.photoId,
        ];
        expect(rendered.length, selected.length);
        expect(rendered.toSet(), selected);
        expect(rendered.toSet().length, rendered.length);
        expect(first.diagnostics.adaptiveDecisions, hasLength(120));
        debugPrint(
          'TRAVEL_BOOK_120_MEMORY_COMPOSITION_MS '
          '${stopwatch.elapsedMilliseconds}',
        );
      },
    );

    test(
      'adaptive diagnostics respect an explicitly empty manual photo plan',
      () {
        final request = _request();
        final step = request.editorState.steps.single.copyWith(
          pageGroups: const <TravelBookPhotoPageGroup>[],
          photoGroupingIsManual: true,
        );
        final manualEmpty = TravelBookCompositionRequest(
          trip: request.trip,
          localeTag: request.localeTag,
          editorState: request.editorState.copyWith(
            steps: <TravelBookEditorStepState>[step],
          ),
          theme: request.theme,
          memories: request.memories,
          photosByMemory: request.photosByMemory,
          photoMetrics: request.photoMetrics,
          pixelSignalsByPhotoId: request.pixelSignalsByPhotoId,
        );

        final result = composition.composeProduction(manualEmpty);
        expect(result.diagnostics.errors, isEmpty);
        expect(result.diagnostics.adaptiveDecisions.single.photoCount, 0);
        final renderedMemoryPhotos = result.pages
            .where((page) => page.memoryId == 'memory-1')
            .expand((page) => page.spec.blocks)
            .whereType<PhotoBlock>();
        expect(renderedMemoryPhotos, isEmpty);
      },
    );
  });
}

TravelBookCompositionRequest _largeRequest({required int memoryCount}) {
  final start = DateTime.utc(2026, 1, 1);
  final memories = <SourceMemory>[];
  final photosByMemory = <String, List<SourcePhoto>>{};
  final metrics = <String, PhotoMetrics>{};
  final steps = <TravelBookEditorStepState>[];
  var totalPhotos = 0;

  for (var memoryIndex = 0; memoryIndex < memoryCount; memoryIndex++) {
    final memoryId = 'stress-memory-$memoryIndex';
    final date = start.add(Duration(days: memoryIndex));
    final photoCount = (memoryIndex % 6) + 1;
    final noteRepeat = (memoryIndex % 5) + 1;
    final note = List<String>.filled(
      noteRepeat,
      'A deterministic stress-memory sentence preserves the authored story.',
    ).join(' ');
    final photoIds = <String>[];
    final sourcePhotos = <SourcePhoto>[];
    for (var photoIndex = 0; photoIndex < photoCount; photoIndex++) {
      final photoId = 'stress-photo-$memoryIndex-$photoIndex';
      photoIds.add(photoId);
      sourcePhotos.add(
        SourcePhoto(
          id: photoId,
          memoryId: memoryId,
          localPath: '/tmp/$photoId.jpg',
          createdAt: date,
        ),
      );
      final shape = (memoryIndex + photoIndex) % 4;
      final dimensions = switch (shape) {
        0 => (900, 1200),
        1 => (1600, 900),
        2 => (1000, 1000),
        _ => (2200, 900),
      };
      final orientation = switch (shape) {
        0 => PhotoOrientation.portrait,
        1 => PhotoOrientation.landscape,
        2 => PhotoOrientation.square,
        _ => PhotoOrientation.panorama,
      };
      metrics[photoId] = PhotoMetrics(
        photoId: photoId,
        width: dimensions.$1,
        height: dimensions.$2,
        orientation: orientation,
      );
    }
    totalPhotos += photoCount;
    photosByMemory[memoryId] = sourcePhotos;
    memories.add(
      SourceMemory(
        id: memoryId,
        title: 'Stress memory $memoryIndex',
        note: note,
        date: date,
        poiName: 'Place $memoryIndex',
        poiLat: 35.0 + (memoryIndex * 0.1),
        poiLon: 25.0 + (memoryIndex * 0.1),
        placeId: 'place-$memoryIndex',
        placeName: 'Place $memoryIndex',
        countryId: 'TR',
        countryName: 'Türkiye',
      ),
    );
    steps.add(
      TravelBookEditorStepState(
        memoryId: memoryId,
        title: 'Stress memory $memoryIndex',
        countryId: 'TR',
        countryName: 'Türkiye',
        placeName: 'Place $memoryIndex',
        locationLabel: 'Place $memoryIndex · Türkiye',
        note: note,
        dateLabel: 'Day ${memoryIndex + 1}, 2026',
        tripDayNumber: memoryIndex + 1,
        allPhotoIds: photoIds,
        pageGroups: const <TravelBookPhotoPageGroup>[],
        photoGroupingIsManual: false,
      ),
    );
  }

  final trip = TripSummary(
    id: 'stress-trip',
    title: 'Stress trip',
    coverPhotoPath: null,
    createdAt: start,
    startDate: start,
    endDate: start.add(Duration(days: memoryCount - 1)),
    memoryCount: memoryCount,
    photoCount: totalPhotos,
    placeCount: memoryCount,
    lastMemoryAt: start.add(Duration(days: memoryCount - 1)),
  );
  return TravelBookCompositionRequest(
    trip: trip,
    localeTag: 'en',
    editorState: TravelBookEditorState(
      cover: const TravelBookCoverConfig(
        title: 'Stress trip',
        yearLabel: '2026',
      ),
      titlePage: const TravelBookTitlePageConfig(title: 'Stress trip'),
      settings: const TravelBookBookSettings(
        formatId: TravelBookFormatId.polarstepsLandscape297x210,
      ),
      steps: steps,
    ),
    theme: modernMagazineTheme,
    memories: memories,
    photosByMemory: photosByMemory,
    photoMetrics: metrics,
  );
}

({String title, double scale}) _scalableCompositionDiagnosticsTitle() {
  const narrative = TravelBookNarrativeLayoutService();
  final copy = TravelBookEditorialCopy.forLocale('en');
  for (var count = 4; count <= 180; count += 2) {
    final title = List<String>.filled(count, 'Extraordinary').join(' ');
    final context = TravelBookNarrativeContext(
      title: title,
      locationLabel: 'Ankara · Turkey',
      dateLabel: 'Jul 27, 2026',
      countryLabel: 'Turkey',
      hasCountryLabel: true,
      hasSupplementalMetadata: true,
      tripDayLabel: copy.tripDayLabel(1),
    );
    final scale = narrative.resolveStoryMetadataScale(
      slot: TravelBookNarrativeSlot.storyTextOnly,
      localeTag: 'en',
      context: context,
    );
    if (scale != null && scale < 1.0) {
      return (title: title, scale: scale);
    }
  }
  throw StateError('Test fixture could not find bounded metadata scaling.');
}

TravelBookCompositionRequest _request() {
  final now = DateTime.utc(2026, 7, 27);
  const photoId = 'photo-1';
  const memoryId = 'memory-1';
  final trip = TripSummary(
    id: 'trip-1',
    title: 'Ankara',
    coverPhotoPath: null,
    createdAt: now,
    startDate: now,
    endDate: now,
    memoryCount: 1,
    photoCount: 1,
    placeCount: 1,
    lastMemoryAt: now,
  );
  final memory = SourceMemory(
    id: memoryId,
    title: 'Ankara',
    note: 'A short memory.',
    date: now,
    poiName: 'Ankara',
    poiLat: 39.9334,
    poiLon: 32.8597,
    placeId: 'ankara',
    placeName: 'Ankara',
    countryId: 'TR',
    countryName: 'Turkey',
  );
  final photo = SourcePhoto(
    id: photoId,
    memoryId: memoryId,
    localPath: '/tmp/photo-1.jpg',
    thumbnailPath: '/tmp/photo-1-thumb.jpg',
    createdAt: now,
  );
  final metrics = PhotoMetrics(
    photoId: photoId,
    width: 1600,
    height: 1200,
    orientation: PhotoOrientation.landscape,
  );
  final editorState = TravelBookEditorState(
    cover: const TravelBookCoverConfig(title: 'Ankara', yearLabel: '2026'),
    titlePage: const TravelBookTitlePageConfig(title: 'Ankara'),
    settings: const TravelBookBookSettings(
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
    ),
    steps: const [
      TravelBookEditorStepState(
        memoryId: memoryId,
        title: 'Ankara',
        countryId: 'TR',
        countryName: 'Turkey',
        placeName: 'Ankara',
        locationLabel: 'Ankara, Turkey',
        note: 'A short memory.',
        dateLabel: 'Jul 27, 2026',
        tripDayNumber: 1,
        allPhotoIds: [photoId],
        pageGroups: [
          TravelBookPhotoPageGroup(id: 'group-1', photoIds: [photoId]),
        ],
      ),
    ],
  );

  return TravelBookCompositionRequest(
    trip: trip,
    localeTag: 'en',
    editorState: editorState,
    theme: modernMagazineTheme,
    memories: [memory],
    photosByMemory: {
      memoryId: [photo],
    },
    photoMetrics: {photoId: metrics},
  );
}

class _RepeatingMetadataAdaptiveService
    extends TravelBookAdaptiveMemoryCompositionService {
  const _RepeatingMetadataAdaptiveService();

  @override
  TravelBookAdaptiveMemoryCompositionResult compose({
    required String localeTag,
    required TravelBookEditorState editorState,
    required TravelBookThemePack theme,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    final result = super.compose(
      localeTag: localeTag,
      editorState: editorState,
      theme: theme,
      memories: memories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );
    final pages = <GeneratedTravelBookPage>[
      for (final page in result.pages)
        GeneratedTravelBookPage(
          memoryId: page.memoryId,
          isManual: page.isManual,
          spec: TravelBookPageSpec(
            pageKind: page.spec.pageKind,
            templateId: page.spec.templateId,
            layoutVariant: page.spec.layoutVariant,
            blocks: <TravelBookBlockSpec>[
              for (final block in page.spec.blocks)
                if (block is MemorySurfacePolicyBlock)
                  const MemorySurfacePolicyBlock(showMetadata: true)
                else
                  block,
            ],
          ),
        ),
    ];
    return TravelBookAdaptiveMemoryCompositionResult(
      pages: pages,
      decisions: result.decisions,
      warnings: result.warnings,
      rhythmAdjustedPageCount: result.rhythmAdjustedPageCount,
      rhythmTotalCost: result.rhythmTotalCost,
      rhythmTrace: result.rhythmTrace,
    );
  }
}

class _WrongDateAdaptiveService
    extends TravelBookAdaptiveMemoryCompositionService {
  const _WrongDateAdaptiveService();

  @override
  TravelBookAdaptiveMemoryCompositionResult compose({
    required String localeTag,
    required TravelBookEditorState editorState,
    required TravelBookThemePack theme,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    final result = super.compose(
      localeTag: localeTag,
      editorState: editorState,
      theme: theme,
      memories: memories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );
    var changed = false;
    final pages = <GeneratedTravelBookPage>[
      for (final page in result.pages)
        if (!changed && page.memoryId != null)
          _replaceDate(page, () => changed = true)
        else
          page,
    ];
    return TravelBookAdaptiveMemoryCompositionResult(
      pages: pages,
      decisions: result.decisions,
      warnings: result.warnings,
      rhythmAdjustedPageCount: result.rhythmAdjustedPageCount,
      rhythmTotalCost: result.rhythmTotalCost,
      rhythmTrace: result.rhythmTrace,
    );
  }

  GeneratedTravelBookPage _replaceDate(
    GeneratedTravelBookPage page,
    void Function() markChanged,
  ) {
    markChanged();
    return GeneratedTravelBookPage(
      memoryId: page.memoryId,
      isManual: page.isManual,
      spec: TravelBookPageSpec(
        pageKind: page.spec.pageKind,
        templateId: page.spec.templateId,
        layoutVariant: page.spec.layoutVariant,
        blocks: <TravelBookBlockSpec>[
          for (final block in page.spec.blocks)
            if (block is TextBlock && block.field == 'date')
              TextBlock(
                field: block.field,
                generatedValue: 'Wrong semantic date',
                source: block.source,
              )
            else if (block is StepMetaBlock)
              StepMetaBlock(
                dateLabel: 'Wrong semantic date',
                tripDayLabel: block.tripDayLabel,
                weatherLabel: block.weatherLabel,
                weatherCode: block.weatherCode,
                weatherIconKey: block.weatherIconKey,
                temperatureLabel: block.temperatureLabel,
                rating: block.rating,
                altitudeLabel: block.altitudeLabel,
              )
            else
              block,
        ],
      ),
    );
  }
}

class _WrongLocationAdaptiveService
    extends TravelBookAdaptiveMemoryCompositionService {
  const _WrongLocationAdaptiveService();

  @override
  TravelBookAdaptiveMemoryCompositionResult compose({
    required String localeTag,
    required TravelBookEditorState editorState,
    required TravelBookThemePack theme,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    final result = super.compose(
      localeTag: localeTag,
      editorState: editorState,
      theme: theme,
      memories: memories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );
    var changed = false;
    final pages = <GeneratedTravelBookPage>[
      for (final page in result.pages)
        if (!changed && page.memoryId != null)
          _replaceLocation(page, () => changed = true)
        else
          page,
    ];
    return TravelBookAdaptiveMemoryCompositionResult(
      pages: pages,
      decisions: result.decisions,
      warnings: result.warnings,
      rhythmAdjustedPageCount: result.rhythmAdjustedPageCount,
      rhythmTotalCost: result.rhythmTotalCost,
      rhythmTrace: result.rhythmTrace,
    );
  }

  GeneratedTravelBookPage _replaceLocation(
    GeneratedTravelBookPage page,
    void Function() markChanged,
  ) {
    markChanged();
    return GeneratedTravelBookPage(
      memoryId: page.memoryId,
      isManual: page.isManual,
      spec: TravelBookPageSpec(
        pageKind: page.spec.pageKind,
        templateId: page.spec.templateId,
        layoutVariant: page.spec.layoutVariant,
        blocks: <TravelBookBlockSpec>[
          for (final block in page.spec.blocks)
            if (block is TextBlock && block.field == 'locationLabel')
              TextBlock(
                field: block.field,
                generatedValue: 'Wrong semantic location',
                source: block.source,
              )
            else if (block is StoryHeaderBlock)
              StoryHeaderBlock(
                countryId: block.countryId,
                countryName: block.countryName,
                title: block.title,
                locationLabel: 'Wrong semantic location',
              )
            else
              block,
        ],
      ),
    );
  }
}

class _WrongMemoryAdaptiveService
    extends TravelBookAdaptiveMemoryCompositionService {
  const _WrongMemoryAdaptiveService();

  @override
  TravelBookAdaptiveMemoryCompositionResult compose({
    required String localeTag,
    required TravelBookEditorState editorState,
    required TravelBookThemePack theme,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    final result = super.compose(
      localeTag: localeTag,
      editorState: editorState,
      theme: theme,
      memories: memories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );
    var changed = false;
    final pages = <GeneratedTravelBookPage>[
      for (final page in result.pages)
        if (!changed && page.memoryId != null)
          _moveToWrongMemory(page, () => changed = true)
        else
          page,
    ];
    return TravelBookAdaptiveMemoryCompositionResult(
      pages: pages,
      decisions: result.decisions,
      warnings: result.warnings,
      rhythmAdjustedPageCount: result.rhythmAdjustedPageCount,
      rhythmTotalCost: result.rhythmTotalCost,
      rhythmTrace: result.rhythmTrace,
    );
  }

  GeneratedTravelBookPage _moveToWrongMemory(
    GeneratedTravelBookPage page,
    void Function() markChanged,
  ) {
    markChanged();
    return GeneratedTravelBookPage(
      memoryId: 'wrong-memory',
      isManual: page.isManual,
      spec: page.spec,
    );
  }
}

class _ForcingNarrativePlacementAdaptiveService
    extends TravelBookAdaptiveMemoryCompositionService {
  final TravelBookNarrativePlacement forcedPlacement;

  const _ForcingNarrativePlacementAdaptiveService(this.forcedPlacement);

  @override
  TravelBookAdaptiveMemoryCompositionResult compose({
    required String localeTag,
    required TravelBookEditorState editorState,
    required TravelBookThemePack theme,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    final alteredState = editorState.copyWith(
      steps: <TravelBookEditorStepState>[
        for (final step in editorState.steps)
          step.copyWith(narrativePlacement: forcedPlacement),
      ],
    );
    return super.compose(
      localeTag: localeTag,
      editorState: alteredState,
      theme: theme,
      memories: memories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );
  }
}

class _UnlockingAdaptiveService
    extends TravelBookAdaptiveMemoryCompositionService {
  const _UnlockingAdaptiveService();

  @override
  TravelBookAdaptiveMemoryCompositionResult compose({
    required String localeTag,
    required TravelBookEditorState editorState,
    required TravelBookThemePack theme,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    final result = super.compose(
      localeTag: localeTag,
      editorState: editorState,
      theme: theme,
      memories: memories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );
    var changed = false;
    final pages = <GeneratedTravelBookPage>[
      for (final page in result.pages)
        if (!changed &&
            page.spec.blocks.whereType<PhotoLayoutBlock>().any(
              (layout) => layout.userLocked,
            ))
          _removeLayoutLock(page, () => changed = true)
        else
          page,
    ];
    return TravelBookAdaptiveMemoryCompositionResult(
      pages: pages,
      decisions: result.decisions,
      warnings: result.warnings,
      rhythmAdjustedPageCount: result.rhythmAdjustedPageCount,
      rhythmTotalCost: result.rhythmTotalCost,
      rhythmTrace: result.rhythmTrace,
    );
  }

  GeneratedTravelBookPage _removeLayoutLock(
    GeneratedTravelBookPage page,
    void Function() markChanged,
  ) {
    markChanged();
    return GeneratedTravelBookPage(
      memoryId: page.memoryId,
      isManual: page.isManual,
      spec: TravelBookPageSpec(
        pageKind: page.spec.pageKind,
        templateId: page.spec.templateId,
        layoutVariant: page.spec.layoutVariant,
        blocks: <TravelBookBlockSpec>[
          for (final block in page.spec.blocks)
            if (block is PhotoLayoutBlock)
              PhotoLayoutBlock(
                solverVersion: block.solverVersion,
                planId: block.planId,
                stageAspectRatio: block.stageAspectRatio,
                debugLabel: block.debugLabel,
                totalCost: block.totalCost,
                userLocked: false,
                rects: block.rects,
              )
            else
              block,
        ],
      ),
    );
  }
}

class _DroppingNarrativeAdaptiveService
    extends TravelBookAdaptiveMemoryCompositionService {
  const _DroppingNarrativeAdaptiveService();

  @override
  TravelBookAdaptiveMemoryCompositionResult compose({
    required String localeTag,
    required TravelBookEditorState editorState,
    required TravelBookThemePack theme,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    final result = super.compose(
      localeTag: localeTag,
      editorState: editorState,
      theme: theme,
      memories: memories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );
    var dropped = false;
    final pages = <GeneratedTravelBookPage>[
      for (final page in result.pages)
        if (!dropped &&
            page.spec.blocks.any(
              (block) => block is TextBlock && block.field == 'note',
            ))
          _dropNarrative(page, () => dropped = true)
        else
          page,
    ];
    return TravelBookAdaptiveMemoryCompositionResult(
      pages: pages,
      decisions: result.decisions,
      warnings: result.warnings,
      rhythmAdjustedPageCount: result.rhythmAdjustedPageCount,
      rhythmTotalCost: result.rhythmTotalCost,
      rhythmTrace: result.rhythmTrace,
    );
  }

  GeneratedTravelBookPage _dropNarrative(
    GeneratedTravelBookPage page,
    void Function() markDropped,
  ) {
    markDropped();
    return GeneratedTravelBookPage(
      memoryId: page.memoryId,
      isManual: page.isManual,
      spec: TravelBookPageSpec(
        pageKind: page.spec.pageKind,
        templateId: page.spec.templateId,
        layoutVariant: page.spec.layoutVariant,
        blocks: <TravelBookBlockSpec>[
          for (final block in page.spec.blocks)
            if (!(block is TextBlock && block.field == 'note')) block,
        ],
      ),
    );
  }
}

class _RejectAllNarrativeLayoutService
    extends TravelBookNarrativeLayoutService {
  const _RejectAllNarrativeLayoutService();

  @override
  bool fits(
    String? rawText, {
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    double metadataScale = 1.0,
  }) => false;
}

class _RejectMetadataLayoutService extends TravelBookNarrativeLayoutService {
  const _RejectMetadataLayoutService();

  @override
  bool metadataFits({
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    double metadataScale = 1.0,
  }) => false;
}
