import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_adaptive_author_intent_reconciler.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const reconciler = TravelBookAdaptiveAuthorIntentReconciler();

  test('imports legacy text overrides before adaptive pagination', () {
    final state = _state(
      _step(
        pageGroups: const <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(id: 'g', photoIds: <String>['p1']),
        ],
      ),
    );
    final result = reconciler.reconcile(
      state: state,
      persistedPages: <TravelBookAdaptiveAuthorIntentPage>[
        TravelBookAdaptiveAuthorIntentPage(
          pageNumber: 4,
          memoryId: 'm1',
          isManual: false,
          spec: _spec(
            template: TravelBookTemplateId.memoryStoryOpener,
            blocks: <TravelBookBlockSpec>[
              const TextBlock(
                field: 'title',
                generatedValue: 'Eski başlık',
                userOverride: 'Yeni Başlık',
                source: 'user',
              ),
              const TextBlock(
                field: 'note',
                generatedValue: 'İlk eski parça',
                userOverride: 'Düzenlenmiş ilk parça',
                source: 'user',
              ),
              const StoryHeaderBlock(title: 'Eski başlık'),
            ],
          ),
        ),
        TravelBookAdaptiveAuthorIntentPage(
          pageNumber: 5,
          memoryId: 'm1',
          isManual: false,
          spec: _spec(
            template: TravelBookTemplateId.memoryStoryContinuation,
            blocks: const <TravelBookBlockSpec>[
              TextBlock(field: 'note', generatedValue: 'İkinci parça'),
              StoryHeaderBlock(title: 'Eski başlık'),
            ],
          ),
        ),
      ],
    );

    expect(result.state.steps.single.title, 'Yeni Başlık');
    expect(
      result.state.steps.single.note,
      'Düzenlenmiş ilk parça\n\nİkinci parça',
    );
    expect(result.importedTextOverrideCount, 2);
    expect(
      result.diagnostics.single,
      contains('legacy_author_text_override_imported:m1'),
    );
  });

  test('imports page-level photo replacements as durable manual grouping', () {
    final state = _state(
      _step(
        pageGroups: const <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(id: 'g', photoIds: <String>['p1', 'p2']),
        ],
      ),
    );
    final result = reconciler.reconcile(
      state: state,
      persistedPages: <TravelBookAdaptiveAuthorIntentPage>[
        TravelBookAdaptiveAuthorIntentPage(
          pageNumber: 4,
          memoryId: 'm1',
          isManual: false,
          spec: _spec(
            template: TravelBookTemplateId.memoryHeroCaption,
            blocks: <TravelBookBlockSpec>[
              _photo(slot: 0, id: 'p2', source: 'user'),
              const StoryHeaderBlock(title: 'Anı'),
            ],
          ),
        ),
        TravelBookAdaptiveAuthorIntentPage(
          pageNumber: 5,
          memoryId: 'm1',
          isManual: false,
          spec: _spec(
            template: TravelBookTemplateId.memoryHeroCaption,
            blocks: <TravelBookBlockSpec>[
              _photo(slot: 0, id: 'p1'),
              const StoryHeaderBlock(title: 'Anı'),
            ],
          ),
        ),
      ],
    );

    final step = result.state.steps.single;
    expect(step.photoGroupingIsManual, isTrue);
    expect(
      step.pageGroups.map((group) => group.photoIds).toList(),
      equals(const <List<String>>[
        <String>['p2'],
        <String>['p1'],
      ]),
    );
    expect(result.importedPhotoOverrideCount, 1);
  });

  test(
    'imports a valid page-level layout lock even without a photo replacement',
    () {
      const solver = TravelBookMemoryLayoutSolver();
      final plan = solver
          .compatiblePlans(aspectRatios: const <double>[1.5, 1.5])
          .firstWhere(
            (candidate) =>
                candidate.variant == TravelBookLayoutVariant.duoSideBySide,
          );
      final planId = solver.planIdFor(plan);
      final state = _state(
        _step(
          pageGroups: const <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(id: 'g', photoIds: <String>['p1', 'p2']),
          ],
        ),
      );
      final lockedSpec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryDuo,
        layoutVariant: TravelBookLayoutVariant.duoSideBySide,
        blocks: <TravelBookBlockSpec>[
          _photo(slot: 0, id: 'p1'),
          _photo(slot: 1, id: 'p2'),
          PhotoLayoutBlock(
            solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
            planId: planId,
            stageAspectRatio: plan.stageAspectRatio,
            debugLabel: plan.debugLabel,
            totalCost: plan.totalCost,
            userLocked: true,
            rects: <PhotoLayoutRectSpec>[
              for (var slot = 0; slot < plan.rects.length; slot++)
                PhotoLayoutRectSpec(
                  slot: slot,
                  left: plan.rects[slot].left,
                  top: plan.rects[slot].top,
                  width: plan.rects[slot].width,
                  height: plan.rects[slot].height,
                ),
            ],
          ),
          const StoryHeaderBlock(title: 'Anı'),
        ],
      );

      final result = reconciler.reconcile(
        state: state,
        persistedPages: <TravelBookAdaptiveAuthorIntentPage>[
          TravelBookAdaptiveAuthorIntentPage(
            pageNumber: 4,
            memoryId: 'm1',
            isManual: false,
            spec: lockedSpec,
          ),
        ],
      );

      final group = result.state.steps.single.pageGroups.single;
      expect(result.changed, isTrue);
      expect(result.state.steps.single.photoGroupingIsManual, isTrue);
      expect(
        group.layoutVariantOverride,
        TravelBookLayoutVariant.duoSideBySide,
      );
      expect(group.layoutPlanIdOverride, planId);
      expect(result.importedPhotoOverrideCount, 1);
    },
  );

  test(
    'stale page-level exact lock is ignored instead of becoming durable intent',
    () {
      final state = _state(
        _step(
          pageGroups: const <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(id: 'g', photoIds: <String>['p1', 'p2']),
          ],
        ),
      );
      final staleSpec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryDuo,
        layoutVariant: TravelBookLayoutVariant.duoSideBySide,
        blocks: <TravelBookBlockSpec>[
          _photo(slot: 0, id: 'p1'),
          _photo(slot: 1, id: 'p2'),
          const PhotoLayoutBlock(
            solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
            planId: 'v4:duo_side_by_side',
            stageAspectRatio: 1.46,
            debugLabel: 'duo_side_by_side',
            totalCost: 0.1,
            userLocked: true,
            rects: <PhotoLayoutRectSpec>[
              PhotoLayoutRectSpec(
                slot: 0,
                left: 0,
                top: 0,
                width: 0.49,
                height: 1,
              ),
              PhotoLayoutRectSpec(
                slot: 1,
                left: 0.51,
                top: 0,
                width: 0.49,
                height: 1,
              ),
            ],
          ),
          const StoryHeaderBlock(title: 'Anı'),
        ],
      );

      final result = reconciler.reconcile(
        state: state,
        persistedPages: <TravelBookAdaptiveAuthorIntentPage>[
          TravelBookAdaptiveAuthorIntentPage(
            pageNumber: 4,
            memoryId: 'm1',
            isManual: false,
            spec: staleSpec,
          ),
        ],
      );

      expect(result.changed, isFalse);
      expect(result.state.steps.single.photoGroupingIsManual, isFalse);
      expect(
        result.state.steps.single.pageGroups.single.layoutPlanIdOverride,
        isNull,
      );
      expect(
        result.diagnostics,
        contains('legacy_author_layout_lock_ignored:m1:1'),
      );
    },
  );

  test(
    'manual pages and non-adaptive pages are never imported as memory intent',
    () {
      final state = _state(_step());
      final manual = TravelBookAdaptiveAuthorIntentPage(
        pageNumber: 2,
        memoryId: 'm1',
        isManual: true,
        spec: _spec(
          template: TravelBookTemplateId.memoryHeroCaption,
          blocks: const <TravelBookBlockSpec>[
            TextBlock(
              field: 'title',
              generatedValue: 'Anı',
              userOverride: 'Manual sayfa',
              source: 'user',
            ),
          ],
        ),
      );
      final legacy = TravelBookAdaptiveAuthorIntentPage(
        pageNumber: 3,
        memoryId: 'm1',
        isManual: false,
        spec: TravelBookPageSpec(
          pageKind: TravelBookPageKind.memory,
          templateId: TravelBookTemplateId.memoryGallery1up,
          blocks: const <TravelBookBlockSpec>[
            TextBlock(
              field: 'title',
              generatedValue: 'Anı',
              userOverride: 'Legacy sayfa',
              source: 'user',
            ),
          ],
        ),
      );

      final result = reconciler.reconcile(
        state: state,
        persistedPages: <TravelBookAdaptiveAuthorIntentPage>[manual, legacy],
      );

      expect(result.changed, isFalse);
      expect(result.state.toJsonString(), state.toJsonString());
    },
  );

  test('reconciliation is idempotent after imported state is persisted', () {
    final original = _state(_step());
    final pages = <TravelBookAdaptiveAuthorIntentPage>[
      TravelBookAdaptiveAuthorIntentPage(
        pageNumber: 4,
        memoryId: 'm1',
        isManual: false,
        spec: _spec(
          template: TravelBookTemplateId.memoryStoryOpener,
          blocks: const <TravelBookBlockSpec>[
            TextBlock(
              field: 'note',
              generatedValue: 'Eski',
              userOverride: 'Yeni',
              source: 'user',
            ),
            StoryHeaderBlock(title: 'Anı'),
          ],
        ),
      ),
    ];
    final first = reconciler.reconcile(state: original, persistedPages: pages);
    final second = reconciler.reconcile(
      state: first.state,
      persistedPages: pages,
    );

    expect(second.state.toJsonString(), first.state.toJsonString());
    expect(second.changed, isFalse);
  });

  test(
    'media normalization preserves an exact lock when geometry is unchanged',
    () {
      const solver = TravelBookMemoryLayoutSolver();
      const metrics = <String, PhotoMetrics>{
        'p1': PhotoMetrics(
          photoId: 'p1',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'p2': PhotoMetrics(
          photoId: 'p2',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
      };
      final plan = solver
          .compatiblePlans(aspectRatios: const <double>[2 / 3, 2 / 3])
          .firstWhere(
            (candidate) =>
                candidate.variant == TravelBookLayoutVariant.duoSideBySide,
          );
      final planId = solver.planIdFor(plan);
      final state = _state(
        _step(
          pageGroups: <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'g',
              photoIds: const <String>['p1', 'p2'],
              layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
              layoutPlanIdOverride: planId,
            ),
          ],
        ),
      );

      final normalized = reconciler.normalizeForMedia(
        state: state,
        photoMetrics: metrics,
      );

      expect(normalized.changed, isFalse);
      expect(normalized.diagnostics, isEmpty);
      expect(
        normalized.state.steps.single.pageGroups.single.layoutPlanIdOverride,
        planId,
      );
    },
  );

  test(
    'media normalization downgrades stale exact geometry but keeps valid variant',
    () {
      const solver = TravelBookMemoryLayoutSolver();
      final originalPlan = solver
          .compatiblePlans(aspectRatios: const <double>[2 / 3, 2 / 3])
          .firstWhere(
            (candidate) =>
                candidate.variant == TravelBookLayoutVariant.duoSideBySide,
          );
      final state = _state(
        _step(
          pageGroups: <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'g',
              photoIds: const <String>['p1', 'p2'],
              layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
              layoutPlanIdOverride: solver.planIdFor(originalPlan),
            ),
          ],
        ),
      );
      const changedMetrics = <String, PhotoMetrics>{
        'p1': PhotoMetrics(
          photoId: 'p1',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
        'p2': PhotoMetrics(
          photoId: 'p2',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
      };

      final normalized = reconciler.normalizeForMedia(
        state: state,
        photoMetrics: changedMetrics,
      );
      final group = normalized.state.steps.single.pageGroups.single;

      expect(normalized.changed, isTrue);
      expect(normalized.downgradedPlanLockCount, 1);
      expect(normalized.clearedLayoutLockCount, 0);
      expect(
        group.layoutVariantOverride,
        TravelBookLayoutVariant.duoSideBySide,
      );
      expect(group.layoutPlanIdOverride, isNull);
      expect(
        normalized.diagnostics,
        contains('author_layout_plan_downgraded_to_variant:m1:g'),
      );
    },
  );

  test(
    'media normalization never promotes a topology-only id into an exact lock',
    () {
      const metrics = <String, PhotoMetrics>{
        'p1': PhotoMetrics(
          photoId: 'p1',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'p2': PhotoMetrics(
          photoId: 'p2',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      };
      final state = _state(
        _step(
          pageGroups: const <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'legacy-topology',
              photoIds: <String>['p1', 'p2'],
              layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
              layoutPlanIdOverride: 'duo_side_by_side',
            ),
          ],
        ),
      );

      final normalized = reconciler.normalizeForMedia(
        state: state,
        photoMetrics: metrics,
      );
      final group = normalized.state.steps.single.pageGroups.single;

      expect(normalized.changed, isTrue);
      expect(normalized.downgradedPlanLockCount, 1);
      expect(normalized.clearedLayoutLockCount, 0);
      expect(
        group.layoutVariantOverride,
        TravelBookLayoutVariant.duoSideBySide,
      );
      expect(group.layoutPlanIdOverride, isNull);
      expect(
        normalized.diagnostics,
        contains('author_layout_plan_downgraded_to_variant:m1:legacy-topology'),
      );
    },
  );

  test(
    'media normalization rejects current-version ids without geometry fingerprint',
    () {
      const metrics = <String, PhotoMetrics>{
        'p1': PhotoMetrics(
          photoId: 'p1',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'p2': PhotoMetrics(
          photoId: 'p2',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      };
      final state = _state(
        _step(
          pageGroups: const <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'versioned-topology',
              photoIds: <String>['p1', 'p2'],
              layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
              layoutPlanIdOverride: 'v4:duo_side_by_side',
            ),
          ],
        ),
      );

      final normalized = reconciler.normalizeForMedia(
        state: state,
        photoMetrics: metrics,
      );
      final group = normalized.state.steps.single.pageGroups.single;

      expect(normalized.changed, isTrue);
      expect(normalized.downgradedPlanLockCount, 1);
      expect(
        group.layoutVariantOverride,
        TravelBookLayoutVariant.duoSideBySide,
      );
      expect(group.layoutPlanIdOverride, isNull);
    },
  );

  test('media normalization preserves a single-photo surface choice', () {
    const metrics = <String, PhotoMetrics>{
      'p1': PhotoMetrics(
        photoId: 'p1',
        width: 1600,
        height: 1000,
        orientation: PhotoOrientation.landscape,
      ),
    };
    final state = _state(
      _step(
        pageGroups: const <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(
            id: 'single',
            photoIds: <String>['p1'],
            layoutVariantOverride: TravelBookLayoutVariant.singlePhotoStory,
          ),
        ],
      ),
    );

    final normalized = reconciler.normalizeForMedia(
      state: state,
      photoMetrics: metrics,
    );
    final group = normalized.state.steps.single.pageGroups.single;

    expect(
      group.layoutVariantOverride,
      TravelBookLayoutVariant.singlePhotoStory,
    );
    expect(group.layoutPlanIdOverride, isNull);
  });

  test(
    'legacy location and date overrides persist durable provenance even when text equals source',
    () {
      final state = _state(_step());
      final result = reconciler.reconcile(
        state: state,
        persistedPages: <TravelBookAdaptiveAuthorIntentPage>[
          TravelBookAdaptiveAuthorIntentPage(
            pageNumber: 4,
            memoryId: 'm1',
            isManual: false,
            spec: _spec(
              template: TravelBookTemplateId.memoryStoryOpener,
              blocks: const <TravelBookBlockSpec>[
                TextBlock(
                  field: 'locationLabel',
                  generatedValue: 'Konya · Türkiye',
                  userOverride: 'Konya · Türkiye',
                  source: 'user',
                ),
                TextBlock(
                  field: 'date',
                  generatedValue: '8 Ağu 2026',
                  userOverride: '8 Ağu 2026',
                  source: 'user',
                ),
                StoryHeaderBlock(
                  countryId: 'TR',
                  countryName: 'Türkiye',
                  title: 'Anı',
                  locationLabel: 'Konya · Türkiye',
                ),
              ],
            ),
          ),
        ],
      );

      final step = result.state.steps.single;
      expect(step.locationLabel, 'Konya · Türkiye');
      expect(step.locationLabelIsManual, isTrue);
      expect(step.dateLabel, '8 Ağu 2026');
      expect(step.dateLabelIsManual, isTrue);
      expect(result.importedTextOverrideCount, 2);
    },
  );

  test(
    'legacy explicit empty location/date overrides remain durable author intent',
    () {
      final state = _state(_step());
      final result = reconciler.reconcile(
        state: state,
        persistedPages: <TravelBookAdaptiveAuthorIntentPage>[
          TravelBookAdaptiveAuthorIntentPage(
            pageNumber: 4,
            memoryId: 'm1',
            isManual: false,
            spec: _spec(
              template: TravelBookTemplateId.memoryStoryOpener,
              blocks: const <TravelBookBlockSpec>[
                TextBlock(
                  field: 'locationLabel',
                  generatedValue: 'Konya · Türkiye',
                  userOverride: '',
                  source: 'user',
                ),
                TextBlock(
                  field: 'date',
                  generatedValue: '8 Ağu 2026',
                  userOverride: '',
                  source: 'user',
                ),
                StoryHeaderBlock(
                  countryId: 'TR',
                  countryName: 'Türkiye',
                  title: 'Anı',
                  locationLabel: 'Konya · Türkiye',
                ),
              ],
            ),
          ),
        ],
      );

      final step = result.state.steps.single;
      expect(step.locationLabel, '');
      expect(step.locationLabelIsManual, isTrue);
      expect(step.dateLabel, '');
      expect(step.dateLabelIsManual, isTrue);
      expect(result.importedTextOverrideCount, 2);
    },
  );

  test('imports persisted memory sequence as durable chapter order', () {
    final state = TravelBookEditorState(
      cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
      titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
      settings: const TravelBookBookSettings(),
      steps: <TravelBookEditorStepState>[
        _step(),
        TravelBookEditorStepState(
          memoryId: 'm2',
          title: 'İkinci',
          dateLabel: '9 Ağu 2026',
          allPhotoIds: const <String>[],
          pageGroups: const <TravelBookPhotoPageGroup>[],
        ),
      ],
    );

    final result = reconciler.reconcile(
      state: state,
      persistedPages: <TravelBookAdaptiveAuthorIntentPage>[
        TravelBookAdaptiveAuthorIntentPage(
          pageNumber: 4,
          memoryId: 'm2',
          isManual: false,
          spec: _spec(
            template: TravelBookTemplateId.memoryStoryOpener,
            blocks: const <TravelBookBlockSpec>[
              StoryHeaderBlock(title: 'İkinci'),
            ],
          ),
        ),
        TravelBookAdaptiveAuthorIntentPage(
          pageNumber: 5,
          memoryId: 'm1',
          isManual: false,
          spec: _spec(
            template: TravelBookTemplateId.memoryStoryOpener,
            blocks: const <TravelBookBlockSpec>[StoryHeaderBlock(title: 'Anı')],
          ),
        ),
      ],
    );

    expect(result.importedMemoryOrder, isTrue);
    expect(result.state.memoryOrderIsManual, isTrue);
    expect(result.state.steps.map((step) => step.memoryId), const <String>[
      'm2',
      'm1',
    ]);
    expect(
      result.diagnostics,
      contains('legacy_author_memory_order_imported:m2,m1'),
    );
  });

  test(
    'keeps current manual chapter order instead of reimporting old pages',
    () {
      final state = TravelBookEditorState(
        cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
        settings: const TravelBookBookSettings(),
        memoryOrderIsManual: true,
        steps: <TravelBookEditorStepState>[
          _step(),
          TravelBookEditorStepState(
            memoryId: 'm2',
            title: 'İkinci',
            dateLabel: '9 Ağu 2026',
            allPhotoIds: const <String>[],
            pageGroups: const <TravelBookPhotoPageGroup>[],
          ),
        ],
      );

      final result = reconciler.reconcile(
        state: state,
        persistedPages: <TravelBookAdaptiveAuthorIntentPage>[
          TravelBookAdaptiveAuthorIntentPage(
            pageNumber: 4,
            memoryId: 'm2',
            isManual: false,
            spec: _spec(
              template: TravelBookTemplateId.memoryStoryOpener,
              blocks: const <TravelBookBlockSpec>[
                StoryHeaderBlock(title: 'İkinci'),
              ],
            ),
          ),
          TravelBookAdaptiveAuthorIntentPage(
            pageNumber: 5,
            memoryId: 'm1',
            isManual: false,
            spec: _spec(
              template: TravelBookTemplateId.memoryStoryOpener,
              blocks: const <TravelBookBlockSpec>[
                StoryHeaderBlock(title: 'Anı'),
              ],
            ),
          ),
        ],
      );

      expect(result.importedMemoryOrder, isFalse);
      expect(result.state.memoryOrderIsManual, isTrue);
      expect(result.state.steps.map((step) => step.memoryId), const <String>[
        'm1',
        'm2',
      ]);
      expect(
        result.diagnostics.where(
          (entry) => entry.startsWith('legacy_author_memory_order_imported:'),
        ),
        isEmpty,
      );
    },
  );

  test(
    'keeps current manual photo grouping instead of reimporting old slots',
    () {
      final state = _state(
        _step(
          pageGroups: const <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'current',
              photoIds: <String>['p1', 'p2'],
            ),
          ],
        ).copyWith(photoGroupingIsManual: true),
      );

      final result = reconciler.reconcile(
        state: state,
        persistedPages: <TravelBookAdaptiveAuthorIntentPage>[
          TravelBookAdaptiveAuthorIntentPage(
            pageNumber: 4,
            memoryId: 'm1',
            isManual: false,
            spec: _spec(
              template: TravelBookTemplateId.memoryHeroCaption,
              blocks: <TravelBookBlockSpec>[
                _photo(slot: 0, id: 'p2', source: 'user'),
                _photo(slot: 1, id: 'p1'),
                const StoryHeaderBlock(title: 'Anı'),
              ],
            ),
          ),
        ],
      );

      expect(result.importedPhotoOverrideCount, 0);
      expect(
        result.state.steps.single.pageGroups.single.photoIds,
        const <String>['p1', 'p2'],
      );
      expect(
        result.diagnostics.where(
          (entry) => entry.startsWith('legacy_author_photo_override_imported:'),
        ),
        isEmpty,
      );
    },
  );

  test(
    'same-value legacy title and note overrides still import manual provenance',
    () {
      final state = _state(_step());
      final pages = <TravelBookAdaptiveAuthorIntentPage>[
        TravelBookAdaptiveAuthorIntentPage(
          pageNumber: 4,
          memoryId: 'm1',
          isManual: false,
          spec: _spec(
            template: TravelBookTemplateId.memoryStoryOpener,
            blocks: const <TravelBookBlockSpec>[
              TextBlock(
                field: 'title',
                generatedValue: 'Eski başlık',
                userOverride: 'Anı',
                source: 'user',
              ),
              TextBlock(
                field: 'note',
                generatedValue: 'Önceki kaynak',
                userOverride: 'Eski',
                source: 'user',
              ),
              StoryHeaderBlock(title: 'Anı'),
            ],
          ),
        ),
      ];

      final first = reconciler.reconcile(state: state, persistedPages: pages);
      expect(first.changed, isTrue);
      expect(first.state.steps.single.title, 'Anı');
      expect(first.state.steps.single.titleIsManual, isTrue);
      expect(first.state.steps.single.note, 'Eski');
      expect(first.state.steps.single.noteIsManual, isTrue);
      expect(first.importedTextOverrideCount, 2);

      final second = reconciler.reconcile(
        state: first.state,
        persistedPages: pages,
      );
      expect(second.changed, isFalse);
      expect(second.state.toJsonString(), first.state.toJsonString());
    },
  );

  test(
    'media normalization preserves hero and releases a non-dominant layout lock',
    () {
      const solver = TravelBookMemoryLayoutSolver();
      const metrics = <String, PhotoMetrics>{
        'p1': PhotoMetrics(
          photoId: 'p1',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'p2': PhotoMetrics(
          photoId: 'p2',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
      };
      final sideBySide = solver
          .compatiblePlans(aspectRatios: const <double>[2 / 3, 2 / 3])
          .firstWhere(
            (plan) => plan.variant == TravelBookLayoutVariant.duoSideBySide,
          );
      expect(solver.isLeadSlotDominant(sideBySide), isFalse);
      expect(
        solver.editorHeroCompatiblePlans(
          aspectRatios: const <double>[2 / 3, 2 / 3],
        ),
        isNotEmpty,
        reason: 'hero should remain expressible through another layout',
      );

      final state = _state(
        _step(
          pageGroups: <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'hero-layout-conflict',
              photoIds: const <String>['p1', 'p2'],
              heroPhotoIdOverride: 'p2',
              layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
              layoutPlanIdOverride: solver.planIdFor(sideBySide),
            ),
          ],
        ),
      );

      final normalized = reconciler.normalizeForMedia(
        state: state,
        photoMetrics: metrics,
      );
      final group = normalized.state.steps.single.pageGroups.single;

      expect(normalized.changed, isTrue);
      expect(group.heroPhotoIdOverride, 'p2');
      expect(group.hasLayoutOverride, isFalse);
      expect(normalized.clearedHeroOverrideCount, 0);
      expect(normalized.clearedLayoutLockCount, 1);
      expect(
        normalized.diagnostics,
        contains(
          'author_layout_lock_cleared_hero_incompatible:m1:hero-layout-conflict',
        ),
      );
    },
  );

  test('media normalization clears hero when any page geometry is unproven', () {
    final state = _state(
      _step(
        pageGroups: const <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(
            id: 'incomplete-hero-page',
            photoIds: <String>['p1', 'p2'],
            heroPhotoIdOverride: 'p1',
          ),
        ],
      ),
    );

    final normalized = reconciler.normalizeForMedia(
      state: state,
      photoMetrics: const <String, PhotoMetrics>{
        'p1': PhotoMetrics(
          photoId: 'p1',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      },
    );

    expect(normalized.changed, isTrue);
    expect(normalized.clearedHeroOverrideCount, 1);
    expect(
      normalized.state.steps.single.pageGroups.single.heroPhotoIdOverride,
      isNull,
    );
    expect(
      normalized.diagnostics,
      contains(
        'author_hero_cleared_incomplete_page_geometry:m1:incomplete-hero-page',
      ),
    );
  });

  test(
    'media normalization clears stale hero intent instead of substituting a photo',
    () {
      final state = _state(
        _step(
          pageGroups: const <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'hero',
              photoIds: <String>['p1', 'p2', 'p3'],
              heroPhotoIdOverride: 'p2',
            ),
          ],
        ),
      );

      final normalized = reconciler.normalizeForMedia(
        state: state,
        photoMetrics: const <String, PhotoMetrics>{
          'p1': PhotoMetrics(
            photoId: 'p1',
            width: 1600,
            height: 900,
            orientation: PhotoOrientation.landscape,
          ),
          'p3': PhotoMetrics(
            photoId: 'p3',
            width: 900,
            height: 1400,
            orientation: PhotoOrientation.portrait,
          ),
        },
      );

      expect(normalized.changed, isTrue);
      expect(normalized.clearedHeroOverrideCount, 1);
      expect(
        normalized.state.steps.single.pageGroups.single.heroPhotoIdOverride,
        isNull,
      );
      expect(
        normalized.diagnostics,
        contains('author_hero_cleared_missing_geometry:m1:hero:p2'),
      );
    },
  );

  test(
    'media normalization clears impossible variant or missing geometry fail closed',
    () {
      final incompatible = _state(
        _step(
          pageGroups: const <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'bad',
              photoIds: <String>['p1', 'p2'],
              layoutVariantOverride: TravelBookLayoutVariant.trioHeroTop,
            ),
          ],
        ),
      );
      const completeMetrics = <String, PhotoMetrics>{
        'p1': PhotoMetrics(
          photoId: 'p1',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'p2': PhotoMetrics(
          photoId: 'p2',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      };

      final clearedVariant = reconciler.normalizeForMedia(
        state: incompatible,
        photoMetrics: completeMetrics,
      );
      expect(clearedVariant.clearedLayoutLockCount, 1);
      expect(
        clearedVariant.state.steps.single.pageGroups.single.hasLayoutOverride,
        isFalse,
      );
      expect(
        clearedVariant.diagnostics,
        contains('author_layout_lock_cleared_incompatible:m1:bad'),
      );

      final missingGeometry = reconciler.normalizeForMedia(
        state: incompatible,
        photoMetrics: const <String, PhotoMetrics>{
          'p1': PhotoMetrics(
            photoId: 'p1',
            width: 1000,
            height: 1500,
            orientation: PhotoOrientation.portrait,
          ),
        },
      );
      expect(missingGeometry.clearedLayoutLockCount, 1);
      expect(
        missingGeometry.diagnostics,
        contains('author_layout_lock_cleared_missing_geometry:m1:bad'),
      );
    },
  );
}

TravelBookEditorState _state(TravelBookEditorStepState step) {
  return TravelBookEditorState(
    cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
    titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
    settings: const TravelBookBookSettings(),
    steps: <TravelBookEditorStepState>[step],
  );
}

TravelBookEditorStepState _step({List<TravelBookPhotoPageGroup>? pageGroups}) {
  return TravelBookEditorStepState(
    memoryId: 'm1',
    title: 'Anı',
    countryId: 'TR',
    countryName: 'Türkiye',
    placeName: 'Konya',
    note: 'Eski',
    dateLabel: '8 Ağu 2026',
    allPhotoIds: const <String>['p1', 'p2', 'p3'],
    pageGroups:
        pageGroups ??
        const <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(id: 'g', photoIds: <String>['p1', 'p2']),
        ],
  );
}

TravelBookPageSpec _spec({
  required TravelBookTemplateId template,
  required List<TravelBookBlockSpec> blocks,
}) {
  return TravelBookPageSpec(
    pageKind: TravelBookPageKind.memory,
    templateId: template,
    blocks: blocks,
  );
}

PhotoBlock _photo({
  required int slot,
  required String id,
  String source = 'generated',
}) {
  return PhotoBlock(
    slot: slot,
    photoId: id,
    localPath: '/tmp/$id.jpg',
    width: 1200,
    height: 800,
    aspectRatio: 1.5,
    source: source,
  );
}
