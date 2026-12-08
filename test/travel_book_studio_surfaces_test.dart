import 'package:travel_archive/features/travel_book_v2/application/travel_book_rendered_layout_target.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editor_state_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_composition_options_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_book_settings_panel.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_memory_pages_sheet.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_editor_support.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_storyboard_sheet.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_studio_body.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  test(
    'layout targets visible splits and preserves sibling intent and exclusions',
    () {
      const sibling = TravelBookPhotoPageGroup(
        id: 'authored',
        photoIds: ['e', 'f'],
        layoutVariantOverride: TravelBookLayoutVariant.duoStacked,
      );
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Book'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory',
            title: 'Story',
            dateLabel: '',
            allPhotoIds: ['a', 'b', 'c', 'd', 'e', 'f', 'excluded'],
            excludedPhotoIds: ['excluded'],
            pageGroups: [
              TravelBookPhotoPageGroup(
                id: 'seed',
                photoIds: ['a', 'b', 'c', 'd'],
              ),
              sibling,
            ],
          ),
        ],
      );
      final pages = [
        _selectionPage(id: 'one', index: 0, memoryId: 'memory', photos: ['a']),
        _selectionPage(
          id: 'three',
          index: 1,
          memoryId: 'memory',
          photos: ['b', 'c', 'd'],
        ),
        _selectionPage(
          id: 'two',
          index: 2,
          memoryId: 'memory',
          photos: ['e', 'f'],
        ),
      ];
      final context = resolveTravelBookEditorPageContext(
        page: pages[1],
        state: state,
        bookPages: pages,
      );
      expect(context.photoGroup, isNull);
      expect(context.canChooseLayout, isTrue);
      final target = TravelBookRenderedLayoutTarget.resolve(
        state: state,
        pages: pages,
        pageId: 'three',
        expectedSpecJson: pages[1].specJson,
      );
      expect(target.group.photoIds, ['b', 'c', 'd']);
      expect(target.state.steps.single.pageGroups.map((g) => g.photoIds), [
        ['a'],
        ['b', 'c', 'd'],
        ['e', 'f'],
      ]);
      expect(target.state.steps.single.pageGroups.last, same(sibling));
      expect(target.state.steps.single.excludedPhotoIds, ['excluded']);
      expect(target.state.steps.single.photoGroupingIsManual, isTrue);
      expect(state.steps.single.pageGroups.length, 2);
      expect(
        () => TravelBookRenderedLayoutTarget.resolve(
          state: state,
          pages: pages.take(2).toList(),
          pageId: 'three',
          expectedSpecJson: pages[1].specJson,
        ),
        throwsStateError,
      );
      expect(
        () => TravelBookRenderedLayoutTarget.resolve(
          state: state,
          pages: pages,
          pageId: 'three',
          expectedSpecJson: '{}',
        ),
        throwsStateError,
      );
    },
  );

  test(
    'studio layout gives short landscape phones their own preview-first mode',
    () {
      expect(
        resolveTravelBookStudioLayoutMode(const Size(524, 252)),
        TravelBookStudioLayoutMode.compactLandscape,
      );
      expect(
        resolveTravelBookStudioLayoutMode(const Size(360, 800)),
        TravelBookStudioLayoutMode.compact,
      );
      expect(
        resolveTravelBookStudioLayoutMode(const Size(900, 600)),
        TravelBookStudioLayoutMode.wide,
      );
      expect(
        resolveTravelBookStudioLayoutMode(const Size(1000, 400)),
        TravelBookStudioLayoutMode.compactLandscape,
      );
    },
  );

  test('selection follows the same photo when a memory page is split', () {
    final before = [
      _selectionPage(
        id: 'cover-old',
        index: 0,
        kind: TravelBookPageKind.cover,
        template: TravelBookTemplateId.coverHero,
      ),
      _selectionPage(
        id: 'duo-old',
        index: 1,
        memoryId: 'memory',
        photos: const ['a', 'b'],
      ),
      _selectionPage(
        id: 'ending-old',
        index: 2,
        kind: TravelBookPageKind.back,
        template: TravelBookTemplateId.closingReflection,
      ),
    ];
    final anchor = captureTravelBookPageSelection(before, 'duo-old');
    final after = [
      before.first,
      _selectionPage(
        id: 'photo-a-new',
        index: 1,
        memoryId: 'memory',
        photos: const ['a'],
      ),
      _selectionPage(
        id: 'photo-b-new',
        index: 2,
        memoryId: 'memory',
        photos: const ['b'],
      ),
      before.last.copyWith(pageNumber: 3),
    ];

    expect(resolveTravelBookPageSelection(after, anchor), 'photo-a-new');
  });

  test(
    'selection follows the focused photo even when the old page id survives',
    () {
      final before = [
        _selectionPage(
          id: 'memory-page-0',
          index: 0,
          memoryId: 'memory',
          photos: const ['a', 'b'],
        ),
        _selectionPage(
          id: 'memory-page-1',
          index: 1,
          memoryId: 'memory',
          photos: const ['c'],
        ),
      ];
      final anchor = captureTravelBookPageSelection(
        before,
        'memory-page-0',
        focusedPhotoId: 'b',
      );
      final after = [
        _selectionPage(
          id: 'memory-page-0',
          index: 0,
          memoryId: 'memory',
          photos: const ['a'],
        ),
        _selectionPage(
          id: 'memory-page-1',
          index: 1,
          memoryId: 'memory',
          photos: const ['b', 'c'],
        ),
      ];

      expect(resolveTravelBookPageSelection(after, anchor), 'memory-page-1');
      expect(travelBookPageContainsPhoto(after[1], 'b'), isTrue);
      expect(travelBookPageContainsPhoto(after[0], 'b'), isFalse);
    },
  );

  test('removed page selection falls to nearest page instead of cover', () {
    final before = [
      _selectionPage(id: 'cover', index: 0),
      _selectionPage(
        id: 'summary',
        index: 1,
        kind: TravelBookPageKind.summary,
        template: TravelBookTemplateId.summaryEditorial,
      ),
      _selectionPage(
        id: 'memory',
        index: 2,
        memoryId: 'memory',
        photos: const ['a'],
      ),
    ];
    final anchor = captureTravelBookPageSelection(before, 'summary');
    final after = [before.first, before.last.copyWith(pageNumber: 1)];

    expect(resolveTravelBookPageSelection(after, anchor), 'memory');
  });

  test('page photo rail follows rendered slot order, not source order', () {
    final first = SourcePhoto(
      id: 'first',
      memoryId: 'memory',
      localPath: '/first.jpg',
      createdAt: DateTime(2026),
    );
    final second = SourcePhoto(
      id: 'second',
      memoryId: 'memory',
      localPath: '/second.jpg',
      createdAt: DateTime(2026),
    );
    const spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryDuo,
      blocks: [
        PhotoGridBlock(
          photos: [
            PhotoBlock(
              slot: 0,
              photoId: 'second',
              localPath: '/second.jpg',
              width: 100,
              height: 100,
              aspectRatio: 1,
            ),
            PhotoBlock(
              slot: 1,
              photoId: 'first',
              localPath: '/first.jpg',
              width: 100,
              height: 100,
              aspectRatio: 1,
            ),
          ],
        ),
      ],
    );

    expect(
      orderedTravelBookPagePhotos(
        spec: spec,
        photos: [first, second],
      ).map((photo) => photo.id),
      orderedEquals(const ['second', 'first']),
    );
  });

  test('visible chapter order preserves excluded memories for persistence', () {
    const state = TravelBookEditorState(
      cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
      titlePage: TravelBookTitlePageConfig(title: 'Book'),
      settings: TravelBookBookSettings(),
      steps: [
        TravelBookEditorStepState(
          memoryId: 'visible-1',
          title: 'First',
          dateLabel: '2026',
          allPhotoIds: [],
          pageGroups: [],
        ),
        TravelBookEditorStepState(
          memoryId: 'excluded',
          title: 'Hidden',
          dateLabel: '2026',
          included: false,
          allPhotoIds: [],
          pageGroups: [],
        ),
        TravelBookEditorStepState(
          memoryId: 'visible-2',
          title: 'Second',
          dateLabel: '2026',
          allPhotoIds: [],
          pageGroups: [],
        ),
      ],
    );

    expect(
      completeTravelBookMemoryOrderForPersistence(
        state: state,
        includedMemoryIdsInOrder: const ['visible-2', 'visible-1'],
      ),
      const ['visible-2', 'excluded', 'visible-1'],
    );
  });

  test('photo actions expose only commands valid for the selected group', () {
    const step = TravelBookEditorStepState(
      memoryId: 'memory-1',
      title: 'Day',
      dateLabel: '13 Aug 2026',
      allPhotoIds: ['a', 'b', 'c'],
      pageGroups: [
        TravelBookPhotoPageGroup(id: 'first', photoIds: ['a', 'b']),
        TravelBookPhotoPageGroup(id: 'second', photoIds: ['c']),
      ],
    );

    final first = travelBookPhotoActionAvailability(
      step,
      'a',
      heroAvailable: true,
    );
    expect(first.earlier, isFalse);
    expect(first.later, isTrue);
    expect(first.previousPage, isFalse);
    expect(first.nextPage, isTrue);
    expect(first.newPage, isTrue);
    expect(first.hero, isTrue);
    expect(first.exclude, isTrue);

    final only = travelBookPhotoActionAvailability(
      const TravelBookEditorStepState(
        memoryId: 'memory-2',
        title: 'Solo',
        dateLabel: '13 Aug 2026',
        allPhotoIds: ['solo'],
        pageGroups: [
          TravelBookPhotoPageGroup(id: 'solo-page', photoIds: ['solo']),
        ],
      ),
      'solo',
    );
    expect(only.earlier, isFalse);
    expect(only.later, isFalse);
    expect(only.newPage, isFalse);
    expect(only.hero, isFalse);
    expect(only.exclude, isTrue);

    const separateNarrative = TravelBookEditorStepState(
      memoryId: 'memory-3',
      title: 'Narrative first',
      dateLabel: '13 Aug 2026',
      note: 'Story',
      allPhotoIds: ['a', 'b'],
      pageGroups: [
        TravelBookPhotoPageGroup(id: 'photos', photoIds: ['a', 'b']),
      ],
      photoGroupingIsManual: true,
      narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
    );
    final intoNarrative = travelBookPhotoActionAvailability(
      separateNarrative,
      'a',
    );
    expect(intoNarrative.previousPage, isTrue);
    final plan = planTravelBookPhotoMove(
      separateNarrative,
      'a',
      TravelBookPhotoMove.previousPage,
    );
    expect(plan, isNotNull);
    expect(plan!.pagePhotoIds, const <List<String>>[
      <String>['a'],
      <String>['b'],
    ]);
    expect(
      plan.narrativePlacement,
      TravelBookNarrativePlacement.shareWithFirstPhotoPage,
    );
  });

  test('single shared story photo can move to its own following page', () {
    const step = TravelBookEditorStepState(
      memoryId: 'memory-solo-story',
      title: 'Story',
      dateLabel: '13 Aug 2026',
      note: 'A visible story',
      allPhotoIds: ['solo'],
      pageGroups: [
        TravelBookPhotoPageGroup(id: 'solo-page', photoIds: ['solo']),
      ],
      narrativePlacement: TravelBookNarrativePlacement.automatic,
    );

    final actions = travelBookPhotoActionAvailability(
      step,
      'solo',
      singlePhotoSharesNarrative: true,
    );
    expect(actions.nextPage, isTrue);

    final plan = planTravelBookPhotoMove(
      step,
      'solo',
      TravelBookPhotoMove.nextPage,
      singlePhotoSharesNarrative: true,
    );
    expect(plan, isNotNull);
    expect(plan!.pagePhotoIds, const <List<String>>[
      <String>['solo'],
    ]);
    expect(
      plan.narrativePlacement,
      TravelBookNarrativePlacement.separateTextPage,
    );
  });

  test('horizontal photo movement follows rendered order', () {
    const step = TravelBookEditorStepState(
      memoryId: 'memory-rendered-order',
      title: 'Story',
      dateLabel: '13 Aug 2026',
      allPhotoIds: ['a', 'b'],
      pageGroups: [
        TravelBookPhotoPageGroup(id: 'duo', photoIds: ['a', 'b']),
      ],
    );

    final actions = travelBookPhotoActionAvailability(
      step,
      'a',
      renderedPhotoIds: const ['b', 'a'],
    );
    expect(actions.earlier, isTrue);
    expect(actions.later, isFalse);

    final plan = planTravelBookPhotoMove(
      step,
      'a',
      TravelBookPhotoMove.earlier,
      renderedPhotoIds: const ['b', 'a'],
    );
    expect(plan!.pagePhotoIds.single, const ['a', 'b']);
  });

  test('photo movement materializes the complete rendered page plan', () {
    const step = TravelBookEditorStepState(
      memoryId: 'memory-automatic-seed',
      title: 'Story',
      dateLabel: '13 Aug 2026',
      allPhotoIds: ['a', 'b', 'c', 'd', 'e', 'f'],
      pageGroups: [
        TravelBookPhotoPageGroup(
          id: 'stale-four',
          photoIds: ['c', 'd', 'e', 'f'],
        ),
        TravelBookPhotoPageGroup(id: 'stale-two', photoIds: ['a', 'b']),
      ],
      narrativePlacement: TravelBookNarrativePlacement.automatic,
    );

    final actions = travelBookPhotoActionAvailability(
      step,
      'a',
      renderedPhotoIds: const ['a', 'b'],
      renderedPagePhotoIds: const [
        ['a', 'b'],
        ['c', 'd', 'e', 'f'],
      ],
      renderedNarrativePlacement:
          TravelBookNarrativePlacement.shareWithFirstPhotoPage,
    );
    expect(actions.previousPage, isFalse);
    expect(actions.nextPage, isTrue);

    final plan = planTravelBookPhotoMove(
      step,
      'a',
      TravelBookPhotoMove.later,
      renderedPhotoIds: const ['a', 'b'],
      renderedPagePhotoIds: const [
        ['a', 'b'],
        ['c', 'd', 'e', 'f'],
      ],
      renderedNarrativePlacement:
          TravelBookNarrativePlacement.shareWithFirstPhotoPage,
    );

    expect(plan, isNotNull);
    expect(plan!.pagePhotoIds, const [
      ['b', 'a'],
      ['c', 'd', 'e', 'f'],
    ]);
    expect(
      plan.narrativePlacement,
      TravelBookNarrativePlacement.shareWithFirstPhotoPage,
    );
  });

  test('page context collects every rendered group in book order', () {
    const state = TravelBookEditorState(
      cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
      titlePage: TravelBookTitlePageConfig(title: 'Book'),
      settings: TravelBookBookSettings(),
      steps: [
        TravelBookEditorStepState(
          memoryId: 'memory-visible-plan',
          title: 'Story',
          dateLabel: '13 Aug 2026',
          note: 'Visible narrative',
          allPhotoIds: ['a', 'b', 'c', 'd', 'e', 'f'],
          pageGroups: [
            TravelBookPhotoPageGroup(
              id: 'stale-four',
              photoIds: ['c', 'd', 'e', 'f'],
            ),
            TravelBookPhotoPageGroup(id: 'stale-two', photoIds: ['a', 'b']),
          ],
        ),
      ],
    );

    TravelBookPage page(String id, List<String> photoIds, {bool note = false}) {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryDuo,
        blocks: [
          PhotoGridBlock(
            photos: [
              for (var index = 0; index < photoIds.length; index++)
                PhotoBlock(
                  slot: index,
                  photoId: photoIds[index],
                  localPath: '/${photoIds[index]}.jpg',
                  width: 100,
                  height: 100,
                  aspectRatio: 1,
                ),
            ],
          ),
          if (note)
            const TextBlock(field: 'note', generatedValue: 'Visible narrative'),
        ],
      );
      return TravelBookPage(
        id: id,
        projectId: 'book',
        memoryId: 'memory-visible-plan',
        pageNumber: id == 'two' ? 1 : 2,
        pageKind: TravelBookPageKind.memory.name,
        templateId: TravelBookTemplateId.memoryDuo.name,
        isManual: false,
        specJson: spec.toJsonString(),
        createdAt: 1,
        updatedAt: 1,
      );
    }

    final pages = <TravelBookPage>[
      page('two', const ['a', 'b'], note: true),
      page('four', const ['c', 'd', 'e', 'f']),
    ];
    final context = resolveTravelBookEditorPageContext(
      page: pages.first,
      state: state,
      bookPages: pages,
    );

    expect(context.renderedPagePhotoIds, const [
      ['a', 'b'],
      ['c', 'd', 'e', 'f'],
    ]);
    expect(
      context.renderedNarrativePlacement,
      TravelBookNarrativePlacement.shareWithFirstPhotoPage,
    );
  });

  test('incomplete rendered grouping cannot replace the authored plan', () {
    const step = TravelBookEditorStepState(
      memoryId: 'memory-partial-render',
      title: 'Story',
      dateLabel: '13 Aug 2026',
      allPhotoIds: ['a', 'b', 'c'],
      pageGroups: [
        TravelBookPhotoPageGroup(id: 'first', photoIds: ['a', 'b']),
        TravelBookPhotoPageGroup(id: 'second', photoIds: ['c']),
      ],
    );

    final plan = planTravelBookPhotoMove(
      step,
      'a',
      TravelBookPhotoMove.later,
      renderedPhotoIds: const ['a', 'b'],
      renderedPagePhotoIds: const [
        ['a', 'b'],
      ],
    );

    expect(plan!.pagePhotoIds, const [
      ['b', 'a'],
      ['c'],
    ]);
  });

  test(
    'photo commands reject a stale selection from another rendered page',
    () {
      const step = TravelBookEditorStepState(
        memoryId: 'memory-stale-selection',
        title: 'Story',
        dateLabel: '13 Aug 2026',
        allPhotoIds: ['a', 'b', 'c'],
        pageGroups: [
          TravelBookPhotoPageGroup(id: 'first', photoIds: ['a', 'b']),
          TravelBookPhotoPageGroup(id: 'second', photoIds: ['c']),
        ],
      );

      final actions = travelBookPhotoActionAvailability(
        step,
        'c',
        renderedPhotoIds: const ['a', 'b'],
      );
      expect(actions.earlier, isFalse);
      expect(actions.later, isFalse);
      expect(actions.previousPage, isFalse);
      expect(actions.nextPage, isFalse);
      expect(actions.newPage, isFalse);

      expect(
        planTravelBookPhotoMove(
          step,
          'c',
          TravelBookPhotoMove.previousPage,
          renderedPhotoIds: const ['a', 'b'],
        ),
        isNull,
      );
    },
  );

  test('hero action requires a real visual promotion', () {
    const group = TravelBookPhotoPageGroup(id: 'duo', photoIds: ['a', 'b']);
    const step = TravelBookEditorStepState(
      memoryId: 'memory',
      title: 'Day',
      dateLabel: '2026',
      allPhotoIds: ['a', 'b'],
      pageGroups: [group],
    );

    TravelBookEditorPageContext contextWithRects(
      List<PhotoLayoutRectSpec> rects,
    ) {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryDuo,
        blocks: [
          const PhotoGridBlock(
            photos: [
              PhotoBlock(
                slot: 0,
                photoId: 'a',
                localPath: '/a.jpg',
                width: 100,
                height: 100,
                aspectRatio: 1,
              ),
              PhotoBlock(
                slot: 1,
                photoId: 'b',
                localPath: '/b.jpg',
                width: 100,
                height: 100,
                aspectRatio: 1,
              ),
            ],
          ),
          PhotoLayoutBlock(
            stageAspectRatio: 1.46,
            debugLabel: 'test',
            rects: rects,
          ),
        ],
      );
      return TravelBookEditorPageContext(
        page: TravelBookPage(
          id: 'page',
          projectId: 'book',
          memoryId: 'memory',
          pageNumber: 1,
          pageKind: TravelBookPageKind.memory.name,
          templateId: TravelBookTemplateId.memoryDuo.name,
          isManual: false,
          specJson: spec.toJsonString(),
          createdAt: 1,
          updatedAt: 1,
        ),
        spec: spec,
        step: step,
        photoGroup: group,
      );
    }

    final balanced = contextWithRects(const [
      PhotoLayoutRectSpec(slot: 0, left: 0, top: 0, width: .49, height: 1),
      PhotoLayoutRectSpec(slot: 1, left: .51, top: 0, width: .49, height: 1),
    ]);
    expect(canTravelBookPhotoBecomeHero(balanced, 'a'), isTrue);

    final alreadyDominant = contextWithRects(const [
      PhotoLayoutRectSpec(slot: 0, left: 0, top: 0, width: .65, height: 1),
      PhotoLayoutRectSpec(slot: 1, left: .67, top: 0, width: .33, height: 1),
    ]);
    expect(canTravelBookPhotoBecomeHero(alreadyDominant, 'a'), isFalse);
    expect(canTravelBookPhotoBecomeHero(balanced, null), isFalse);
  });

  test('single-photo page exposes layout selection without story text', () {
    const group = TravelBookPhotoPageGroup(id: 'single', photoIds: ['a']);
    const step = TravelBookEditorStepState(
      memoryId: 'memory',
      title: 'Day',
      dateLabel: '2026',
      allPhotoIds: ['a'],
      pageGroups: [group],
    );
    const spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryHeroCaption,
      blocks: [
        PhotoBlock(
          slot: 0,
          photoId: 'a',
          localPath: '/a.jpg',
          width: 1600,
          height: 1000,
          aspectRatio: 1.6,
        ),
      ],
    );
    final pageContext = TravelBookEditorPageContext(
      page: TravelBookPage(
        id: 'page',
        projectId: 'book',
        memoryId: 'memory',
        pageNumber: 1,
        pageKind: TravelBookPageKind.memory.name,
        templateId: TravelBookTemplateId.memoryHeroCaption.name,
        isManual: false,
        specJson: spec.toJsonString(),
        createdAt: 1,
        updatedAt: 1,
      ),
      spec: spec,
      step: step,
      photoGroup: group,
    );

    expect(pageContext.canChooseLayout, isTrue);
    expect(pageContext.canChoosePageDistribution, isTrue);

    final photoOnlyContext = TravelBookEditorPageContext(
      page: pageContext.page,
      spec: spec,
      step: step,
      photoGroup: group,
      photosOnlyMode: true,
    );
    expect(photoOnlyContext.canChooseLayout, isFalse);
    expect(photoOnlyContext.canChoosePageDistribution, isFalse);

    const multiGroup = TravelBookPhotoPageGroup(
      id: 'multi',
      photoIds: ['a', 'b'],
    );
    const multiStep = TravelBookEditorStepState(
      memoryId: 'memory',
      title: 'Day',
      dateLabel: '2026',
      allPhotoIds: ['a', 'b'],
      pageGroups: [multiGroup],
    );
    final multiPhotoOnlyContext = TravelBookEditorPageContext(
      page: pageContext.page,
      spec: spec,
      step: multiStep,
      photoGroup: multiGroup,
      photosOnlyMode: true,
    );
    expect(multiPhotoOnlyContext.canChooseLayout, isTrue);
    expect(multiPhotoOnlyContext.canChoosePageDistribution, isTrue);
  });

  testWidgets('storyboard exposes non-drag reordering at 200 percent text', (
    tester,
  ) async {
    final pages = _pages();
    var reordered = false;
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(
        textScaler: const TextScaler.linear(2),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => showTravelBookStoryboard(
                  context: context,
                  pages: pages,
                  theme: getThemePack(TravelBookThemeId.minimal),
                  selectedPageId: 'page-2',
                  onReorder: (oldIndex, newIndex, _) async {
                    reordered = oldIndex == 1 && newIndex == 2;
                  },
                  onAddPage: () async {},
                  onDuplicatePage: (_) async {},
                  onRemovePage: (_) async => true,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Book structure'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Page actions').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move down'));
    await tester.pumpAndSettle();
    expect(reordered, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'organizer drag keeps Material and memory removal always confirms',
    (tester) async {
      String? removedMemoryId;
      final reorderedMemoryIds = <List<String>>[];
      final reorderGate = Completer<void>();
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Book'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'First memory',
            dateLabel: '2026',
            allPhotoIds: [],
            pageGroups: [],
          ),
          TravelBookEditorStepState(
            memoryId: 'memory-2',
            title: 'Second memory',
            dateLabel: '2026',
            allPhotoIds: [],
            pageGroups: [],
          ),
        ],
      );
      await tester.pumpWidget(
        _app(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showTravelBookOrganizer(
                  context: context,
                  pages: _organizerPages(),
                  state: state,
                  theme: getThemePack(TravelBookThemeId.minimal),
                  selectedPageId: null,
                  onReorderMemories: (ids) async {
                    reorderedMemoryIds.add(List<String>.from(ids));
                    await reorderGate.future;
                  },
                  onRemoveMemory: (memoryId) async {
                    removedMemoryId = memoryId;
                  },
                  onReloadPages: () async => _organizerPages(),
                  onReloadState: () async => state,
                  onReorderPage: (_, _, _) async {},
                  onAddPage: () async => null,
                  onDuplicatePage: (_) async {},
                  onRemovePage: (_) async => true,
                ),
                child: const Text('Open organizer'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open organizer'));
      await tester.pumpAndSettle();
      expect(find.text('Fixed book section'), findsNothing);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Book structure'), findsOneWidget);

      final reorderable = tester.widget<SliverReorderableList>(
        find.byType(SliverReorderableList),
      );
      reorderable.onReorderItem!(0, 1);
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(SliverReorderableList),
          matching: find.byType(ReorderableDragStartListener),
        ),
        findsNWidgets(2),
      );
      expect(reorderedMemoryIds, const <List<String>>[
        <String>['memory-2', 'memory-1'],
      ]);

      final addButton = tester.widget<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
      expect(addButton.onPressed, isNotNull);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();

      await tester.tap(find.byTooltip('Remove from book').at(1));
      await tester.pumpAndSettle();
      expect(find.text('Remove this memory?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Remove from book').at(1));
      await tester.pumpAndSettle();
      expect(find.text('Remove this memory?'), findsOneWidget);
      expect(removedMemoryId, isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Remove from book').at(1));
      await tester.pumpAndSettle();
      expect(find.text('Remove this memory?'), findsOneWidget);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(removedMemoryId, 'memory-2');
      expect(find.text('Second memory'), findsNothing);

      reorderGate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Second memory'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(SliverReorderableList),
          matching: find.byType(ReorderableDragStartListener),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('organizer queues a second chapter drag without reopening', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const state = TravelBookEditorState(
      cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
      titlePage: TravelBookTitlePageConfig(title: 'Book'),
      settings: TravelBookBookSettings(),
      steps: [
        TravelBookEditorStepState(
          memoryId: 'memory-1',
          title: 'First memory',
          dateLabel: '2026',
          allPhotoIds: [],
          pageGroups: [],
        ),
        TravelBookEditorStepState(
          memoryId: 'memory-2',
          title: 'Second memory',
          dateLabel: '2026',
          allPhotoIds: [],
          pageGroups: [],
        ),
      ],
    );
    final firstSaveGate = Completer<void>();
    final savedOrders = <List<String>>[];
    var pages = _organizerPages();

    await tester.pumpWidget(
      _app(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => showTravelBookOrganizer(
                context: context,
                pages: pages,
                state: state,
                theme: getThemePack(TravelBookThemeId.minimal),
                selectedPageId: null,
                onReorderMemories: (ids) async {
                  savedOrders.add(List<String>.from(ids));
                  if (savedOrders.length == 1) await firstSaveGate.future;
                  final byMemory = <String, TravelBookPage>{
                    for (final page in pages)
                      if (page.memoryId != null) page.memoryId!: page,
                  };
                  pages = [
                    pages.firstWhere((page) => page.memoryId == null),
                    for (final id in ids) byMemory[id]!,
                  ];
                },
                onRemoveMemory: (_) async {},
                onReloadPages: () async => pages,
                onReloadState: () async => state,
                onReorderPage: (_, _, _) async {},
                onAddPage: () async => null,
                onDuplicatePage: (_) async {},
                onRemovePage: (_) async => true,
              ),
              child: const Text('Open organizer'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open organizer'));
    await tester.pumpAndSettle();
    var reorderable = tester.widget<SliverReorderableList>(
      find.byType(SliverReorderableList),
    );
    reorderable.onReorderItem!(0, 1);
    await tester.pump();
    reorderable = tester.widget<SliverReorderableList>(
      find.byType(SliverReorderableList),
    );
    reorderable.onReorderItem!(0, 1);
    await tester.pump();

    expect(savedOrders, const <List<String>>[
      <String>['memory-2', 'memory-1'],
    ]);
    firstSaveGate.complete();
    await tester.pumpAndSettle();
    expect(savedOrders, const <List<String>>[
      <String>['memory-2', 'memory-1'],
      <String>['memory-1', 'memory-2'],
    ]);
    expect(find.text('Book structure'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adding a page refreshes and keeps the organizer open', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const state = TravelBookEditorState(
      cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
      titlePage: TravelBookTitlePageConfig(title: 'Book'),
      settings: TravelBookBookSettings(),
      steps: [],
    );
    var pages = _organizerPages();
    await tester.pumpWidget(
      _app(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => showTravelBookOrganizer(
                context: context,
                pages: pages,
                state: state,
                theme: getThemePack(TravelBookThemeId.minimal),
                selectedPageId: null,
                onReorderMemories: (_) async {},
                onRemoveMemory: (_) async {},
                onReloadPages: () async => pages,
                onReloadState: () async => state,
                onReorderPage: (_, _, _) async {},
                onAddPage: () async {
                  final textPage = TravelBookPage(
                    id: 'manual-text',
                    projectId: 'book-1',
                    pageNumber: pages.length,
                    pageKind: TravelBookPageKind.quote.name,
                    templateId: TravelBookTemplateId.quoteSimple.name,
                    isManual: true,
                    specJson: const TravelBookPageSpec(
                      pageKind: TravelBookPageKind.quote,
                      templateId: TravelBookTemplateId.quoteSimple,
                      blocks: [
                        TextBlock(field: 'body', generatedValue: 'A note'),
                      ],
                    ).toJsonString(),
                    createdAt: 1,
                    updatedAt: 1,
                  );
                  pages = [...pages, textPage];
                  return textPage.id;
                },
                onDuplicatePage: (_) async {},
                onRemovePage: (_) async => true,
              ),
              child: const Text('Open organizer'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open organizer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Book structure'), findsOneWidget);
    expect(find.text('Text'), findsOneWidget);
    expect(find.byType(LongPressDraggable<String>), findsNothing);
    expect(
      find.descendant(
        of: find.byType(SliverReorderableList),
        matching: find.byType(ReorderableDragStartListener),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('manual text page reorders through the book structure list', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const state = TravelBookEditorState(
      cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
      titlePage: TravelBookTitlePageConfig(title: 'Book'),
      settings: TravelBookBookSettings(),
      steps: [
        TravelBookEditorStepState(
          memoryId: 'memory-1',
          title: 'First memory',
          dateLabel: '2026',
          allPhotoIds: [],
          pageGroups: [],
        ),
        TravelBookEditorStepState(
          memoryId: 'memory-2',
          title: 'Second memory',
          dateLabel: '2026',
          allPhotoIds: [],
          pageGroups: [],
        ),
      ],
    );
    final generated = _organizerPages();
    final manual = TravelBookPage(
      id: 'manual-text',
      projectId: 'book-1',
      pageNumber: 2,
      pageKind: TravelBookPageKind.quote.name,
      templateId: TravelBookTemplateId.quoteSimple.name,
      isManual: true,
      specJson: const TravelBookPageSpec(
        pageKind: TravelBookPageKind.quote,
        templateId: TravelBookTemplateId.quoteSimple,
        blocks: [TextBlock(field: 'body', generatedValue: 'A note')],
      ).toJsonString(),
      createdAt: 1,
      updatedAt: 1,
    );
    var pages = [generated[0], generated[1], manual, generated[2]];
    int? oldPageIndex;
    int? newPageIndex;

    await tester.pumpWidget(
      _app(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => showTravelBookOrganizer(
                context: context,
                pages: pages,
                state: state,
                theme: getThemePack(TravelBookThemeId.minimal),
                selectedPageId: null,
                onReorderMemories: (_) async {},
                onRemoveMemory: (_) async {},
                onReloadPages: () async => pages,
                onReloadState: () async => state,
                onReorderPage: (oldIndex, newIndex, before) async {
                  oldPageIndex = oldIndex;
                  newPageIndex = newIndex;
                  final reordered = List<TravelBookPage>.from(before);
                  final moved = reordered.removeAt(oldIndex);
                  reordered.insert(newIndex, moved);
                  pages = reordered;
                },
                onAddPage: () async => null,
                onDuplicatePage: (_) async {},
                onRemovePage: (_) async => true,
              ),
              child: const Text('Open organizer'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open organizer'));
    await tester.pumpAndSettle();
    final manualHandle = find.byWidgetPredicate(
      (widget) => widget is ReorderableDragStartListener && widget.index == 1,
    );
    expect(manualHandle, findsOneWidget);
    expect(
      find.ancestor(of: manualHandle, matching: find.byType(Material)),
      findsWidgets,
    );
    final reorderable = tester.widget<SliverReorderableList>(
      find.byType(SliverReorderableList),
    );
    reorderable.onReorderItem!(1, 2);
    await tester.pumpAndSettle();

    expect(oldPageIndex, 2);
    expect(newPageIndex, 3);
    expect(pages.last.id, 'manual-text');
    expect(tester.takeException(), isNull);
  });

  testWidgets('manual page move waits for an active chapter reorder', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const state = TravelBookEditorState(
      cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
      titlePage: TravelBookTitlePageConfig(title: 'Book'),
      settings: TravelBookBookSettings(),
      steps: [
        TravelBookEditorStepState(
          memoryId: 'memory-1',
          title: 'First memory',
          dateLabel: '2026',
          allPhotoIds: [],
          pageGroups: [],
        ),
        TravelBookEditorStepState(
          memoryId: 'memory-2',
          title: 'Second memory',
          dateLabel: '2026',
          allPhotoIds: [],
          pageGroups: [],
        ),
      ],
    );
    final generated = _organizerPages();
    final manual = TravelBookPage(
      id: 'manual-text',
      projectId: 'book-1',
      pageNumber: 2,
      pageKind: TravelBookPageKind.quote.name,
      templateId: TravelBookTemplateId.quoteSimple.name,
      isManual: true,
      specJson: const TravelBookPageSpec(
        pageKind: TravelBookPageKind.quote,
        templateId: TravelBookTemplateId.quoteSimple,
        blocks: [TextBlock(field: 'body', generatedValue: 'A note')],
      ).toJsonString(),
      createdAt: 1,
      updatedAt: 1,
    );
    var pages = [generated[0], generated[1], manual, generated[2]];
    final chapterGate = Completer<void>();
    final pageMoves = <(int, int)>[];

    await tester.pumpWidget(
      _app(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => showTravelBookOrganizer(
                context: context,
                pages: pages,
                state: state,
                theme: getThemePack(TravelBookThemeId.minimal),
                selectedPageId: null,
                onReorderMemories: (_) => chapterGate.future,
                onRemoveMemory: (_) async {},
                onReloadPages: () async => pages,
                onReloadState: () async => state,
                onReorderPage: (oldIndex, newIndex, before) async {
                  pageMoves.add((oldIndex, newIndex));
                  final reordered = List<TravelBookPage>.from(before);
                  final moved = reordered.removeAt(oldIndex);
                  reordered.insert(newIndex, moved);
                  pages = reordered;
                },
                onAddPage: () async => null,
                onDuplicatePage: (_) async {},
                onRemovePage: (_) async => true,
              ),
              child: const Text('Open organizer'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open organizer'));
    await tester.pumpAndSettle();
    var reorderable = tester.widget<SliverReorderableList>(
      find.byType(SliverReorderableList),
    );
    reorderable.onReorderItem!(0, 2);
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(SliverReorderableList),
        matching: find.byType(ReorderableDragStartListener),
      ),
      findsNWidgets(3),
    );
    reorderable = tester.widget<SliverReorderableList>(
      find.byType(SliverReorderableList),
    );
    reorderable.onReorderItem!(0, 1);
    await tester.pump();
    expect(pageMoves, isEmpty);

    chapterGate.complete();
    await tester.pumpAndSettle();
    expect(pageMoves, const [(2, 1)]);
    expect(pages[1].id, 'manual-text');
    expect(tester.takeException(), isNull);
  });

  testWidgets('memory arranger applies an exact two plus one page split', (
    tester,
  ) async {
    TravelBookMemoryPagePlan? result;
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const step = TravelBookEditorStepState(
      memoryId: 'memory-1',
      title: 'Cappadocia sunset',
      dateLabel: 'Jul 27, 2026',
      allPhotoIds: ['p1', 'p2', 'p3'],
      pageGroups: [
        TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1', 'p2', 'p3']),
      ],
    );
    final photos = [
      for (var index = 1; index <= 3; index++)
        SourcePhoto(
          id: 'p$index',
          memoryId: 'memory-1',
          localPath: '/missing/photo-$index.jpg',
          createdAt: DateTime(2026, 7, 27),
        ),
    ];
    await tester.pumpWidget(
      _app(
        textScaler: const TextScaler.linear(2),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async {
                  result = await showTravelBookMemoryPagesSheet(
                    context: context,
                    step: step,
                    photos: photos,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('2 + 1'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2 + 1'), findsOneWidget);
    expect(find.text('1 + 2'), findsOneWidget);
    expect(find.text('1 + 3'), findsNothing);

    await tester.tap(find.text('2 + 1'));
    await tester.pump();
    await tester.ensureVisible(find.text('Apply and update pages'));
    await tester.tap(find.text('Apply and update pages'));
    await tester.pumpAndSettle();

    expect(result?.pagePhotoIds, [
      ['p1', 'p2'],
      ['p3'],
    ]);
    expect(result?.excludedPhotoIds, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'composition picker selects the applied option instead of the recommendation',
    (tester) async {
      TravelBookMemoryCompositionOption? result;
      var activeId = 'current';
      const photoPage = TravelBookMemoryCompositionPageOption(
        role: TravelBookMemoryCompositionPageRole.photosOnly,
        photoIds: ['p1'],
        slotPhotoIds: ['p1'],
      );
      const options = <TravelBookMemoryCompositionOption>[
        TravelBookMemoryCompositionOption(
          id: 'recommended',
          memoryId: 'memory-1',
          sourcePhotoIds: ['p1'],
          sourceRevision: 'r1',
          mediaGeometryRevision: 'g1',
          pages: [photoPage],
          narrativePlacement:
              TravelBookNarrativePlacement.shareWithFirstPhotoPage,
          score: 1,
          preservesCurrentGrouping: true,
        ),
        TravelBookMemoryCompositionOption(
          id: 'current',
          memoryId: 'memory-1',
          sourcePhotoIds: ['p1'],
          sourceRevision: 'r1',
          mediaGeometryRevision: 'g1',
          pages: [photoPage],
          narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
          score: 2,
          preservesCurrentGrouping: true,
        ),
      ];
      final photos = [
        SourcePhoto(
          id: 'p1',
          memoryId: 'memory-1',
          localPath: '/missing/p1.jpg',
          createdAt: DateTime(2026),
        ),
      ];
      await tester.pumpWidget(
        _app(
          home: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                result = await showTravelBookCompositionPicker(
                  context: context,
                  title: 'Memory',
                  options: options,
                  photos: photos,
                  selectedOptionId: activeId,
                );
              },
              child: const Text('Open composition'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open composition'));
      await tester.pumpAndSettle();
      expect(find.text('Currently used'), findsOneWidget);
      expect(find.text('Recommended'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Currently used')).dy,
        lessThan(tester.getTopLeft(find.text('Recommended')).dy),
      );
      await tester.tap(find.text('Apply and update pages'));
      await tester.pumpAndSettle();

      expect(result?.id, 'current');

      activeId = 'recommended';
      result = null;
      await tester.tap(find.text('Open composition'));
      await tester.pumpAndSettle();
      expect(find.text('Currently used'), findsOneWidget);
      expect(find.text('Recommended'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(result, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('distribution fits two whole pages on a narrow phone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(384, 832));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const page = TravelBookMemoryCompositionPageOption(
      role: TravelBookMemoryCompositionPageRole.narrativeTextOnly,
      photoIds: [],
      slotPhotoIds: [],
    );
    const option = TravelBookMemoryCompositionOption(
      id: 'three',
      memoryId: 'memory',
      sourcePhotoIds: [],
      sourceRevision: 'r',
      mediaGeometryRevision: 'g',
      pages: [page, page, page],
      narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
      score: 1,
      preservesCurrentGrouping: true,
    );
    await tester.pumpWidget(
      _app(
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () => showTravelBookCompositionPicker(
              context: context,
              title: 'Memory',
              options: [option],
              photos: [],
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final strip = find.byWidgetPredicate(
      (w) => w is ListView && w.scrollDirection == Axis.horizontal,
    );
    final pages = find.descendant(
      of: strip,
      matching: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_TextPageMiniature',
      ),
    );
    final viewport = tester.getRect(strip);
    final first = tester.getRect(pages.at(0));
    final second = tester.getRect(pages.at(1));
    expect(first.left, greaterThanOrEqualTo(viewport.left));
    expect(second.right, lessThanOrEqualTo(viewport.right));
    expect(first.width, closeTo(second.width, 0.01));
    expect(find.byTooltip('Previous page'), findsNothing);
    expect(
      tester.getCenter(find.byTooltip('Next page')).dy,
      closeTo(viewport.center.dy, 0.1),
    );
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    final last = tester.getRect(pages.last);
    expect(last.right, lessThanOrEqualTo(viewport.right));
    expect(find.byTooltip('Next page'), findsNothing);
    expect(find.byTooltip('Previous page'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous page'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Previous page'), findsNothing);
    await tester.drag(strip, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Previous page'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('four-page distribution reaches the end with one arrow tap', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(384, 832));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const page = TravelBookMemoryCompositionPageOption(
      role: TravelBookMemoryCompositionPageRole.narrativeTextOnly,
      photoIds: [],
      slotPhotoIds: [],
    );
    const option = TravelBookMemoryCompositionOption(
      id: 'four',
      memoryId: 'memory',
      sourcePhotoIds: [],
      sourceRevision: 'r',
      mediaGeometryRevision: 'g',
      pages: [page, page, page, page],
      narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
      score: 1,
      preservesCurrentGrouping: true,
    );
    await tester.pumpWidget(
      _app(
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () => showTravelBookCompositionPicker(
              context: context,
              title: 'Memory',
              options: [option],
              photos: [],
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final strip = find.byWidgetPredicate(
      (w) => w is ListView && w.scrollDirection == Axis.horizontal,
    );
    final pages = find.descendant(
      of: strip,
      matching: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_TextPageMiniature',
      ),
    );
    final viewport = tester.getRect(strip);
    final first = tester.getRect(pages.at(0));
    final second = tester.getRect(pages.at(1));
    expect(first.left, greaterThanOrEqualTo(viewport.left));
    expect(second.right, lessThanOrEqualTo(viewport.right));
    expect(first.width, closeTo(second.width, 0.01));
    expect(find.byTooltip('Previous page'), findsNothing);
    expect(
      tester.getCenter(find.byTooltip('Next page')).dy,
      closeTo(viewport.center.dy, 0.1),
    );
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    final last = tester.getRect(pages.last);
    expect(last.right, lessThanOrEqualTo(viewport.right));
    expect(find.byTooltip('Next page'), findsNothing);
    expect(find.byTooltip('Previous page'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous page'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Previous page'), findsNothing);
    await tester.drag(strip, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Previous page'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('layout picker renders only supplied compatible geometries', (
    tester,
  ) async {
    TravelBookCompatiblePhotoLayoutOption? result;
    final photos = [
      SourcePhoto(
        id: 'p1',
        memoryId: 'memory-1',
        localPath: '/missing/p1.jpg',
        createdAt: DateTime(2026),
      ),
      SourcePhoto(
        id: 'p2',
        memoryId: 'memory-1',
        localPath: '/missing/p2.jpg',
        createdAt: DateTime(2026),
      ),
    ];
    const options = [
      TravelBookCompatiblePhotoLayoutOption(
        planId: 'side-by-side',
        variant: TravelBookLayoutVariant.duoSideBySide,
        slotPhotoIds: ['p1', 'p2'],
        rects: [
          TravelBookNormalizedRect(left: 0, top: 0, width: .48, height: 1),
          TravelBookNormalizedRect(left: .52, top: 0, width: .48, height: 1),
        ],
        stageAspectRatio: 1.46,
        usedAreaRatio: .96,
        totalCost: 1,
      ),
      TravelBookCompatiblePhotoLayoutOption(
        planId: 'stacked',
        variant: TravelBookLayoutVariant.duoStacked,
        slotPhotoIds: ['p1', 'p2'],
        rects: [
          TravelBookNormalizedRect(left: 0, top: 0, width: 1, height: .48),
          TravelBookNormalizedRect(left: 0, top: .52, width: 1, height: .48),
        ],
        stageAspectRatio: 1.46,
        usedAreaRatio: .96,
        totalCost: 2,
      ),
    ];
    await tester.pumpWidget(
      _app(
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () async {
              result = await showTravelBookLayoutPicker(
                context: context,
                options: options,
                photos: photos,
                selectedPlanId: options.first.planId,
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Recommended'), findsWidgets);
    expect(find.text('Layout 2'), findsWidgets);
    expect(find.text('Layout 3'), findsNothing);
    await tester.tap(find.text('Layout 2').first);
    await tester.pump();
    await tester.tap(find.text('Use layout'));
    await tester.pumpAndSettle();
    expect(result?.planId, 'stacked');
    expect(tester.takeException(), isNull);
  });

  testWidgets('book appearance does not repeat cover title or author fields', (
    tester,
  ) async {
    final project = TravelBookProject(
      id: 'book-1',
      sourceState: 'snapshot',
      title: 'Old title',
      themeId: TravelBookThemeId.minimal.name,
      formatId: TravelBookFormatId.polarstepsLandscape297x210.name,
      themeColorId: TravelBookThemeColorId.oceanBlue.name,
      coverStyle: 'photo',
      titleAlignment: 'left',
      coverTitlePosition: TravelBookCoverTitlePosition.leftBottom.name,
      localeTag: 'en',
      mapPagesEnabled: true,
      showStepText: true,
      editorStateVersion: 3,
      generatorVersion: 1,
      layoutEngineVersion: 1,
      draftRevision: 1,
      generatedRevision: 1,
      exportedRevision: 0,
      previewState: TravelBookPreviewState.ready.name,
      status: TravelBookStatus.ready.name,
      createdAt: 1,
      updatedAt: 1,
    );
    const state = TravelBookEditorState(
      cover: TravelBookCoverConfig(title: 'Old title', yearLabel: '2026'),
      titlePage: TravelBookTitlePageConfig(title: 'Old title'),
      settings: TravelBookBookSettings(
        formatId: TravelBookFormatId.polarstepsLandscape297x210,
        showWeather: true,
      ),
      steps: [],
    );
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TravelBookBookSettingsPanel(
              project: project,
              state: state,
              onSettingsChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Page style'), findsNothing);
    expect(find.text('Minimal'), findsNothing);
    expect(find.text('Vintage'), findsNothing);
    expect(find.text('Modern Magazine'), findsNothing);
    expect(find.text('Background color'), findsOneWidget);
    expect(find.text('Show photos only'), findsOneWidget);
    expect(find.text('Show weather'), findsOneWidget);
    expect(
      tester
          .widgetList<SwitchListTile>(find.byType(SwitchListTile))
          .map((tile) => tile.value),
      [isFalse, isTrue],
    );
    expect(find.text('Journey maps'), findsNothing);
    expect(find.text('Author'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

TravelBookPage _selectionPage({
  required String id,
  required int index,
  String? memoryId,
  TravelBookPageKind kind = TravelBookPageKind.memory,
  TravelBookTemplateId template = TravelBookTemplateId.memoryDuo,
  List<String> photos = const [],
}) {
  return TravelBookPage(
    id: id,
    projectId: 'book',
    pageNumber: index,
    pageKind: kind.name,
    templateId: template.name,
    memoryId: memoryId,
    isManual: false,
    specJson: TravelBookPageSpec(
      pageKind: kind,
      templateId: template,
      blocks: [
        if (photos.isNotEmpty)
          PhotoGridBlock(
            photos: [
              for (var slot = 0; slot < photos.length; slot++)
                PhotoBlock(
                  slot: slot,
                  photoId: photos[slot],
                  localPath: '/${photos[slot]}.jpg',
                  width: 100,
                  height: 100,
                  aspectRatio: 1,
                ),
            ],
          ),
      ],
    ).toJsonString(),
    createdAt: 1,
    updatedAt: 1,
  );
}

Widget _app({
  required Widget home,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    home: MediaQuery(
      data: MediaQueryData(textScaler: textScaler),
      child: home,
    ),
  );
}

List<TravelBookPage> _pages() {
  const kinds = [
    (TravelBookPageKind.cover, TravelBookTemplateId.coverHero),
    (TravelBookPageKind.memory, TravelBookTemplateId.memoryNarrative),
    (TravelBookPageKind.quote, TravelBookTemplateId.quoteSimple),
    (TravelBookPageKind.back, TravelBookTemplateId.closingReflection),
  ];
  return [
    for (var index = 0; index < kinds.length; index++)
      TravelBookPage(
        id: 'page-${index + 1}',
        projectId: 'book-1',
        pageNumber: index,
        pageKind: kinds[index].$1.name,
        templateId: kinds[index].$2.name,
        isManual: index > 0,
        specJson: TravelBookPageSpec(
          pageKind: kinds[index].$1,
          templateId: kinds[index].$2,
          blocks: [
            TextBlock(
              field: 'title',
              generatedValue: 'Story page ${index + 1}',
            ),
          ],
        ).toJsonString(),
        createdAt: 1,
        updatedAt: 1,
      ),
  ];
}

List<TravelBookPage> _organizerPages() {
  const data = [
    ('cover', null, TravelBookPageKind.cover, TravelBookTemplateId.coverHero),
    (
      'memory-page-1',
      'memory-1',
      TravelBookPageKind.memory,
      TravelBookTemplateId.memoryNarrative,
    ),
    (
      'memory-page-2',
      'memory-2',
      TravelBookPageKind.memory,
      TravelBookTemplateId.memoryNarrative,
    ),
  ];
  return [
    for (var index = 0; index < data.length; index++)
      TravelBookPage(
        id: data[index].$1,
        projectId: 'book-1',
        memoryId: data[index].$2,
        pageNumber: index,
        pageKind: data[index].$3.name,
        templateId: data[index].$4.name,
        isManual: false,
        specJson: TravelBookPageSpec(
          pageKind: data[index].$3,
          templateId: data[index].$4,
          blocks: [TextBlock(field: 'title', generatedValue: data[index].$1)],
        ).toJsonString(),
        createdAt: 1,
        updatedAt: 1,
      ),
  ];
}
