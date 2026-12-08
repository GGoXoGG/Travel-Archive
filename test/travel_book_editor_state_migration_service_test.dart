import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editor_state_migration_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const migration = TravelBookEditorStateMigrationService();

  TravelBookEditorState stateWithStep(
    TravelBookEditorStepState step, {
    int version = 1,
  }) {
    return TravelBookEditorState(
      version: version,
      cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
      titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
      settings: const TravelBookBookSettings(),
      steps: <TravelBookEditorStepState>[step],
    );
  }

  test(
    'v5 to v6 migration preserves text and defaults semantic provenance to source-owned',
    () {
      final legacy = stateWithStep(
        const TravelBookEditorStepState(
          memoryId: 'v5-semantic',
          title: 'Memory',
          locationLabel: 'Konya · Türkiye',
          dateLabel: 'Aug 1, 2026',
          allPhotoIds: <String>[],
          pageGroups: <TravelBookPhotoPageGroup>[],
        ),
        version: 5,
      );

      // Simulate the real v5 payload: provenance keys did not exist yet.
      final json = legacy.toJson();
      final steps = (json['steps'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      steps.single.remove('locationLabelIsManual');
      steps.single.remove('dateLabelIsManual');
      final decoded = TravelBookEditorState.fromJson(json);
      final migrated = migration.migrate(decoded);

      expect(migrated.version, travelBookEditorStateCurrentVersion);
      expect(migrated.steps.single.locationLabel, 'Konya · Türkiye');
      expect(migrated.steps.single.dateLabel, 'Aug 1, 2026');
      expect(migrated.steps.single.locationLabelIsManual, isFalse);
      expect(migrated.steps.single.dateLabelIsManual, isFalse);
    },
  );

  test(
    'upgrades legacy state and splits impossible groups without photo loss',
    () {
      final sourceIds = <String>[
        for (var index = 1; index <= 8; index++) 'p$index',
      ];
      final migrated = migration.migrate(
        stateWithStep(
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Memory',
            dateLabel: '2026',
            allPhotoIds: sourceIds,
            excludedPhotoIds: const <String>['p8'],
            photoGroupingIsManual: true,
            pageGroups: const <TravelBookPhotoPageGroup>[
              TravelBookPhotoPageGroup(
                id: 'g1',
                photoIds: <String>[
                  'p1',
                  'p2',
                  'p3',
                  'p4',
                  'p5',
                  'p6',
                  'p7',
                  'p8',
                ],
                layoutVariantOverride: TravelBookLayoutVariant.quadDense,
                layoutPlanIdOverride: 'v1:legacy-grid',
              ),
            ],
          ),
        ),
      );

      expect(
        migrated.version,
        TravelBookEditorStateMigrationService.currentVersion,
      );
      final step = migrated.steps.single;
      expect(step.allPhotoIds, sourceIds);
      expect(step.excludedPhotoIds, const <String>['p8']);
      expect(step.pageGroups, hasLength(2));
      expect(step.pageGroups[0].photoIds, const <String>[
        'p1',
        'p2',
        'p3',
        'p4',
        'p5',
        'p6',
      ]);
      expect(step.pageGroups[1].photoIds, const <String>['p7']);
      expect(step.pageGroups[0].layoutVariantOverride, isNull);
      expect(step.pageGroups[0].layoutPlanIdOverride, isNull);
      expect(step.photoGroupingIsManual, isTrue);
    },
  );

  test(
    'manual groups dedupe membership without resurrecting intentionally omitted photos',
    () {
      final migrated = migration.migrate(
        stateWithStep(
          const TravelBookEditorStepState(
            memoryId: 'm2',
            title: 'Memory',
            dateLabel: '2026',
            allPhotoIds: <String>['p1', 'p2', 'p3', 'p4'],
            photoGroupingIsManual: true,
            pageGroups: <TravelBookPhotoPageGroup>[
              TravelBookPhotoPageGroup(id: 'a', photoIds: <String>['p2', 'p1']),
              TravelBookPhotoPageGroup(id: 'b', photoIds: <String>['p1', 'p3']),
            ],
          ),
        ),
      );

      final groups = migrated.steps.single.pageGroups;
      expect(groups, hasLength(2));
      expect(groups[0].photoIds, const <String>['p2', 'p1']);
      expect(groups[1].photoIds, const <String>['p3']);
      expect(
        <String>[for (final group in groups) ...group.photoIds],
        isNot(contains('p4')),
        reason: 'p4 was omitted from the authoritative manual selection',
      );
    },
  );

  test(
    'repairs omitted membership only for legacy non-manual explicit groups',
    () {
      final migrated = migration.migrate(
        stateWithStep(
          const TravelBookEditorStepState(
            memoryId: 'legacy-generated',
            title: 'Memory',
            dateLabel: '2026',
            allPhotoIds: <String>['p1', 'p2', 'p3', 'p4'],
            photoGroupingIsManual: false,
            pageGroups: <TravelBookPhotoPageGroup>[
              TravelBookPhotoPageGroup(id: 'a', photoIds: <String>['p2', 'p1']),
              TravelBookPhotoPageGroup(id: 'b', photoIds: <String>['p1', 'p3']),
            ],
          ),
        ),
      );

      final groups = migrated.steps.single.pageGroups;
      expect(groups, hasLength(3));
      expect(groups[0].photoIds, const <String>['p2', 'p1']);
      expect(groups[1].photoIds, const <String>['p3']);
      expect(groups[2].photoIds, const <String>['p4']);
    },
  );

  test('keeps implicit automatic photo selection implicit', () {
    final migrated = migration.migrate(
      stateWithStep(
        const TravelBookEditorStepState(
          memoryId: 'implicit',
          title: 'Implicit',
          dateLabel: '2026',
          allPhotoIds: <String>['p1', 'p2', 'p3'],
          excludedPhotoIds: <String>['p3'],
          pageGroups: <TravelBookPhotoPageGroup>[],
          photoGroupingIsManual: false,
        ),
      ),
    );

    final step = migrated.steps.single;
    expect(step.pageGroups, isEmpty);
    expect(step.allPhotoIds, const <String>['p1', 'p2', 'p3']);
    expect(step.excludedPhotoIds, const <String>['p3']);
    expect(step.photoGroupingIsManual, isFalse);
  });

  test(
    'keeps current exact plan lock but downgrades stale exact lock to variant',
    () {
      const solver = TravelBookMemoryLayoutSolver();
      final currentPlan = solver
          .compatiblePlans(aspectRatios: const <double>[2 / 3, 2 / 3])
          .firstWhere(
            (plan) => plan.variant == TravelBookLayoutVariant.duoSideBySide,
          );
      final currentPlanId = solver.planIdFor(currentPlan);
      final current = migration.migrate(
        stateWithStep(
          TravelBookEditorStepState(
            memoryId: 'current',
            title: 'Current',
            dateLabel: '2026',
            allPhotoIds: const <String>['p1', 'p2'],
            pageGroups: <TravelBookPhotoPageGroup>[
              TravelBookPhotoPageGroup(
                id: 'g',
                photoIds: const <String>['p1', 'p2'],
                layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
                layoutPlanIdOverride: currentPlanId,
              ),
            ],
          ),
        ),
      );
      expect(
        current.steps.single.pageGroups.single.layoutPlanIdOverride,
        currentPlanId,
      );

      final stale = migration.migrate(
        stateWithStep(
          const TravelBookEditorStepState(
            memoryId: 'stale',
            title: 'Stale',
            dateLabel: '2026',
            allPhotoIds: <String>['p1', 'p2'],
            pageGroups: <TravelBookPhotoPageGroup>[
              TravelBookPhotoPageGroup(
                id: 'g',
                photoIds: <String>['p1', 'p2'],
                layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
                layoutPlanIdOverride: 'v1:duo_side_by_side',
              ),
            ],
          ),
        ),
      );
      final group = stale.steps.single.pageGroups.single;
      expect(
        group.layoutVariantOverride,
        TravelBookLayoutVariant.duoSideBySide,
      );
      expect(group.layoutPlanIdOverride, isNull);
    },
  );

  test('migration is idempotent once current state is normalized', () {
    final first = migration.migrate(
      stateWithStep(
        const TravelBookEditorStepState(
          memoryId: 'idempotent',
          title: 'Memory',
          dateLabel: '2026',
          allPhotoIds: <String>['p1', 'p2', 'p3'],
          excludedPhotoIds: <String>['p3'],
          photoGroupingIsManual: true,
          pageGroups: <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'g',
              photoIds: <String>['p2', 'p1', 'p3'],
            ),
          ],
        ),
      ),
    );
    final second = migration.migrate(first);

    expect(second.toJsonString(), first.toJsonString());
    expect(second.steps.single.pageGroups.single.photoIds, const <String>[
      'p2',
      'p1',
    ]);
    expect(second.steps.single.excludedPhotoIds, const <String>['p3']);
  });

  test(
    'excluded photos are never resurrected into recovered manual groups',
    () {
      final migrated = migration.migrate(
        stateWithStep(
          const TravelBookEditorStepState(
            memoryId: 'excluded',
            title: 'Memory',
            dateLabel: '2026',
            allPhotoIds: <String>['p1', 'p2', 'p3', 'p4'],
            excludedPhotoIds: <String>['p2', 'p4'],
            photoGroupingIsManual: true,
            pageGroups: <TravelBookPhotoPageGroup>[
              TravelBookPhotoPageGroup(id: 'g', photoIds: <String>['p1', 'p2']),
            ],
          ),
        ),
      );

      final ids = <String>[
        for (final group in migrated.steps.single.pageGroups) ...group.photoIds,
      ];
      expect(ids, const <String>['p1']);
      expect(ids, isNot(contains('p2')));
      expect(ids, isNot(contains('p4')));
    },
  );

  test(
    'unchanged current exact layout lock survives migration byte-for-byte',
    () {
      const solver = TravelBookMemoryLayoutSolver();
      final plan = solver
          .compatiblePlans(aspectRatios: const <double>[2 / 3, 2 / 3])
          .firstWhere(
            (candidate) =>
                candidate.variant == TravelBookLayoutVariant.duoSideBySide,
          );
      final planId = solver.planIdFor(plan);
      final state = stateWithStep(
        TravelBookEditorStepState(
          memoryId: 'locked',
          title: 'Locked',
          dateLabel: '2026',
          allPhotoIds: const <String>['p1', 'p2'],
          photoGroupingIsManual: true,
          pageGroups: <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'g',
              photoIds: const <String>['p1', 'p2'],
              layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
              layoutPlanIdOverride: planId,
            ),
          ],
        ),
        version: TravelBookEditorStateMigrationService.currentVersion,
      );

      final migrated = migration.migrate(state);
      expect(migrated.toJsonString(), state.toJsonString());
      expect(
        migrated.steps.single.pageGroups.single.layoutPlanIdOverride,
        planId,
      );
    },
  );

  test('topology-only current-version id is not promoted to exact geometry', () {
    final malformed = migration.migrate(
      stateWithStep(
        const TravelBookEditorStepState(
          memoryId: 'topology-only',
          title: 'Topology only',
          dateLabel: '2026',
          allPhotoIds: <String>['p1', 'p2'],
          pageGroups: <TravelBookPhotoPageGroup>[
            TravelBookPhotoPageGroup(
              id: 'g',
              photoIds: <String>['p1', 'p2'],
              layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
              layoutPlanIdOverride:
                  'v${TravelBookMemoryLayoutSolver.currentSolverVersion}:duo_side_by_side',
            ),
          ],
        ),
      ),
    );

    final group = malformed.steps.single.pageGroups.single;
    expect(group.layoutVariantOverride, TravelBookLayoutVariant.duoSideBySide);
    expect(group.layoutPlanIdOverride, isNull);
  });

  test(
    'changing ordered membership invalidates both exact and broad locks',
    () {
      const group = TravelBookPhotoPageGroup(
        id: 'g',
        photoIds: <String>['p1', 'p2'],
        layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
        layoutPlanIdOverride: 'v3:duo_side_by_side',
      );

      final changed = group.withPhotoIds(const <String>['p2', 'p1']);
      expect(changed.photoIds, const <String>['p2', 'p1']);
      expect(changed.layoutVariantOverride, isNull);
      expect(changed.layoutPlanIdOverride, isNull);

      final unchanged = group.withPhotoIds(const <String>['p1', 'p2']);
      expect(unchanged.layoutVariantOverride, group.layoutVariantOverride);
      expect(unchanged.layoutPlanIdOverride, group.layoutPlanIdOverride);
    },
  );

  for (final legacyVersion in <int>[1, 2, 3, 4, 5]) {
    test(
      'v$legacyVersion persisted state opens and migrates deterministically',
      () {
        final raw = <String, dynamic>{
          'version': legacyVersion,
          'cover': <String, dynamic>{
            'title': 'Legacy $legacyVersion',
            'yearLabel': '2024',
          },
          'titlePage': <String, dynamic>{'title': 'Legacy $legacyVersion'},
          'settings': <String, dynamic>{
            'formatId': 'polarstepsLandscape297x210',
            'themeColorId': 'oceanBlue',
            'showStepText': true,
          },
          'steps': <Map<String, dynamic>>[
            <String, dynamic>{
              'memoryId': 'legacy-$legacyVersion',
              'title': 'Old memory',
              'dateLabel': 'May 11, 2024',
              'allPhotoIds': <String>['p1', 'p2'],
              'pageGroups': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 'g1',
                  'photoIds': <String>['p1', 'p2'],
                },
              ],
            },
          ],
        };

        final decoded = TravelBookEditorState.fromJson(raw);
        final migrated = migration.migrate(decoded);
        final again = migration.migrate(migrated);

        expect(
          migrated.version,
          TravelBookEditorStateMigrationService.currentVersion,
        );
        expect(migrated.steps.single.memoryId, 'legacy-$legacyVersion');
        expect(migrated.steps.single.pageGroups.single.photoIds, const <String>[
          'p1',
          'p2',
        ]);
        expect(
          migrated.steps.single.narrativePlacement,
          TravelBookNarrativePlacement.automatic,
        );
        expect(again.toJsonString(), migrated.toJsonString());
      },
    );
  }

  test('fails closed for a future editor-state version', () {
    const state = TravelBookEditorState(
      version: TravelBookEditorStateMigrationService.currentVersion + 1,
      cover: TravelBookCoverConfig(title: 'Future', yearLabel: '2027'),
      titlePage: TravelBookTitlePageConfig(title: 'Future'),
      settings: TravelBookBookSettings(),
      steps: <TravelBookEditorStepState>[],
    );

    expect(() => migration.migrate(state), throwsUnsupportedError);
  });
}
