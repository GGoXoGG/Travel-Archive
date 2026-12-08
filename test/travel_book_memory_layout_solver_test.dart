import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const solver = TravelBookMemoryLayoutSolver();

  group('TravelBookMemoryLayoutSolver', () {
    test(
      'produces valid non-overlapping exact-ratio geometry for 1-6 photos',
      () {
        const cases = <List<double>>[
          [4 / 3],
          [3 / 4, 3 / 4],
          [4 / 3, 16 / 9, 3 / 4],
          [3 / 4, 4 / 3, 1, 16 / 9],
          [4 / 3, 3 / 4, 1, 16 / 9, 3 / 4],
          [3 / 4, 4 / 3, 1, 16 / 9, 3 / 4, 4 / 3],
        ];

        for (final ratios in cases) {
          final plan = solver.solve(aspectRatios: ratios);
          expect(plan.rects.length, ratios.length);
          expect(plan.isValid, isTrue, reason: '${ratios.length} photo plan');
          expect(plan.usedAreaRatio, inInclusiveRange(0.0, 1.0));

          for (var i = 0; i < plan.rects.length; i++) {
            final rect = plan.rects[i];
            final physicalRatio =
                (rect.width * plan.stageAspectRatio) / rect.height;
            expect(
              physicalRatio,
              closeTo(ratios[i], 1e-8),
              reason: 'slot $i must preserve source aspect ratio exactly',
            );
          }

          for (var i = 0; i < plan.rects.length; i++) {
            for (var j = i + 1; j < plan.rects.length; j++) {
              expect(
                _overlapArea(plan.rects[i], plan.rects[j]),
                lessThanOrEqualTo(1e-8),
                reason: 'slots $i/$j must not overlap',
              );
            }
          }
        }
      },
    );

    test(
      'all candidate families satisfy no-crop geometry across stress matrix',
      () {
        const ratioPool = <double>[0.33, 0.55, 0.78, 1.0, 1.35, 2.1, 3.5];
        const stageRatios = <double>[1.0, 1.46, 2.0];

        for (final stageRatio in stageRatios) {
          for (var count = 1; count <= 6; count++) {
            for (var seed = 0; seed < ratioPool.length; seed++) {
              final ratios = <double>[
                for (var index = 0; index < count; index++)
                  ratioPool[(seed + (index * 2)) % ratioPool.length],
              ];
              final candidates = solver.candidatePlans(
                aspectRatios: ratios,
                stageAspectRatio: stageRatio,
              );
              expect(
                candidates,
                isNotEmpty,
                reason: 'count=$count seed=$seed stage=$stageRatio',
              );
              for (final candidate in candidates) {
                expect(candidate.isValid, isTrue, reason: candidate.debugLabel);
                expect(candidate.rects.length, ratios.length);
                for (var index = 0; index < candidate.rects.length; index++) {
                  final rect = candidate.rects[index];
                  final physicalRatio =
                      (rect.width * candidate.stageAspectRatio) / rect.height;
                  expect(
                    physicalRatio,
                    closeTo(ratios[index], 1e-7),
                    reason: '${candidate.debugLabel} slot=$index',
                  );
                }
                for (var first = 0; first < candidate.rects.length; first++) {
                  for (
                    var second = first + 1;
                    second < candidate.rects.length;
                    second++
                  ) {
                    expect(
                      _overlapArea(
                        candidate.rects[first],
                        candidate.rects[second],
                      ),
                      lessThanOrEqualTo(1e-8),
                      reason: '${candidate.debugLabel} slots=$first/$second',
                    );
                  }
                }
              }
            }
          }
        }
      },
    );

    test(
      'tightens the persisted stage to occupied bounds without changing ratios',
      () {
        final plan = solver.solve(aspectRatios: const [0.67]);

        expect(plan.stageAspectRatio, closeTo(0.67, 1e-8));
        expect(plan.rects, hasLength(1));
        final rect = plan.rects.single;
        expect(rect.left, closeTo(0, 1e-8));
        expect(rect.top, closeTo(0, 1e-8));
        expect(rect.width, closeTo(1, 1e-8));
        expect(rect.height, closeTo(1, 1e-8));
        expect(
          (rect.width * plan.stageAspectRatio) / rect.height,
          closeTo(0.67, 1e-8),
        );
      },
    );

    test('every candidate has a tight outer envelope after solving', () {
      final candidates = solver.candidatePlans(
        aspectRatios: const [0.72, 1.6, 1.0, 2.2, 0.8],
      );
      for (final candidate in candidates) {
        final minLeft = candidate.rects
            .map((r) => r.left)
            .reduce((a, b) => a < b ? a : b);
        final minTop = candidate.rects
            .map((r) => r.top)
            .reduce((a, b) => a < b ? a : b);
        final maxRight = candidate.rects
            .map((r) => r.right)
            .reduce((a, b) => a > b ? a : b);
        final maxBottom = candidate.rects
            .map((r) => r.bottom)
            .reduce((a, b) => a > b ? a : b);
        expect(minLeft, closeTo(0, 1e-8), reason: candidate.debugLabel);
        expect(minTop, closeTo(0, 1e-8), reason: candidate.debugLabel);
        expect(maxRight, closeTo(1, 1e-8), reason: candidate.debugLabel);
        expect(maxBottom, closeTo(1, 1e-8), reason: candidate.debugLabel);
      }
    });

    test('two portraits prefer side by side', () {
      final plan = solver.solve(aspectRatios: const [0.72, 0.75]);
      expect(plan.variant, TravelBookLayoutVariant.duoSideBySide);
    });

    test('two landscapes prefer stacked', () {
      final plan = solver.solve(aspectRatios: const [1.55, 1.72]);
      expect(plan.variant, TravelBookLayoutVariant.duoStacked);
    });

    test('mixed ratios remain deterministic across repeated solves', () {
      const ratios = [0.71, 1.52, 1.0, 1.82];
      final first = solver.solve(aspectRatios: ratios);
      for (var i = 0; i < 20; i++) {
        final next = solver.solve(aspectRatios: ratios);
        expect(next.variant, first.variant);
        expect(next.debugLabel, first.debugLabel);
        expect(next.totalCost, first.totalCost);
        expect(next.rects.length, first.rects.length);
        for (var j = 0; j < next.rects.length; j++) {
          expect(next.rects[j].left, first.rects[j].left);
          expect(next.rects[j].top, first.rects[j].top);
          expect(next.rects[j].width, first.rects[j].width);
          expect(next.rects[j].height, first.rects[j].height);
        }
      }
    });

    test('preferred compatible variant is honored', () {
      final plan = solver.solve(
        aspectRatios: const [0.7, 1.6, 1.1],
        preferredVariant: TravelBookLayoutVariant.trioTextAssist,
      );
      expect(plan.variant, TravelBookLayoutVariant.trioTextAssist);
    });

    test(
      'invalid source ratios fail closed instead of fabricating square geometry',
      () {
        for (final invalid in <double>[0, -1, double.infinity, double.nan]) {
          expect(
            () => solver.solve(aspectRatios: <double>[1.0, invalid]),
            throwsArgumentError,
          );
          expect(
            () => solver.candidatePlans(aspectRatios: <double>[invalid]),
            throwsArgumentError,
          );
          expect(
            () => solver.compatiblePlans(aspectRatios: <double>[invalid]),
            throwsArgumentError,
          );
          expect(
            () => solver.editorCompatiblePlans(aspectRatios: <double>[invalid]),
            throwsArgumentError,
          );
        }
      },
    );

    test(
      'compatible variants expose only renderable families for the photo count',
      () {
        final duo = solver.compatibleVariants(aspectRatios: const [0.72, 1.55]);

        expect(duo, contains(TravelBookLayoutVariant.duoSideBySide));
        expect(duo, isNot(contains(TravelBookLayoutVariant.duoStacked)));
        expect(duo, contains(TravelBookLayoutVariant.duoBalanced));
        expect(duo, isNot(contains(TravelBookLayoutVariant.trioHeroTop)));
        expect(
          solver.isVariantCompatible(
            aspectRatios: const [0.72, 1.55],
            variant: TravelBookLayoutVariant.duoAsymmetric,
          ),
          isFalse,
        );
        expect(
          solver.isVariantCompatible(
            aspectRatios: const [0.72, 1.55],
            variant: TravelBookLayoutVariant.quadBalanced,
          ),
          isFalse,
        );
      },
    );

    test('only current geometry-fingerprinted ids qualify as exact author locks', () {
      final plan = solver.solve(aspectRatios: const <double>[0.75, 1.6]);
      final exact = solver.planIdFor(plan);

      expect(solver.isCurrentExactPlanId(exact), isTrue);
      expect(solver.isCurrentExactPlanId('  $exact  '), isTrue);
      expect(solver.isCurrentExactPlanId(plan.debugLabel), isFalse);
      expect(
        solver.isCurrentExactPlanId(
          'v${TravelBookMemoryLayoutSolver.currentSolverVersion}:${plan.debugLabel}',
        ),
        isFalse,
      );
      expect(
        solver.isCurrentExactPlanId('v1:${plan.debugLabel}:geometry'),
        isFalse,
      );
      expect(
        solver.isCurrentExactPlanId(
          'v${TravelBookMemoryLayoutSolver.currentSolverVersion}:${plan.debugLabel}:bogus',
        ),
        isFalse,
      );
      expect(
        solver.isCurrentExactPlanId(
          'v${TravelBookMemoryLayoutSolver.currentSolverVersion}:${plan.debugLabel}:1000000;0,0,0,1000000',
        ),
        isFalse,
      );
      expect(
        solver.isCurrentExactPlanId(
          'v${TravelBookMemoryLayoutSolver.currentSolverVersion}:${plan.debugLabel}:1000000;0,0,1000002,1000000',
        ),
        isFalse,
      );
      expect(solver.isCurrentExactPlanId(null), isFalse);
    });

    test(
      'exact plan ids are unique and round-trip through compatible plans',
      () {
        final plans = solver.compatiblePlans(
          aspectRatios: const [0.72, 1.55, 1.0, 2.1, 0.8],
        );
        expect(plans, isNotEmpty);
        final ids = [for (final plan in plans) solver.planIdFor(plan)];
        expect(ids.toSet().length, ids.length);
        for (var index = 0; index < plans.length; index++) {
          expect(solver.matchesPlanId(plans[index], ids[index]), isTrue);
          expect(
            solver.matchesPlanId(plans[index], '  ${ids[index]}  '),
            isTrue,
          );
        }
        expect(solver.matchesPlanId(plans.first, 'missing-plan'), isFalse);
      },
    );

    test('exact plan id fingerprints geometry, not only topology label', () {
      const base = TravelBookPhotoLayoutPlan(
        variant: TravelBookLayoutVariant.duoSideBySide,
        stageAspectRatio: 1.46,
        rects: <TravelBookNormalizedRect>[
          TravelBookNormalizedRect(left: 0, top: 0, width: 0.49, height: 1),
          TravelBookNormalizedRect(left: 0.51, top: 0, width: 0.49, height: 1),
        ],
        usedAreaRatio: 0.98,
        balancePenalty: 0,
        smallPhotoPenalty: 0,
        edgeWastePenalty: 0,
        totalCost: 0,
        debugLabel: 'duo_side_by_side',
      );
      const changed = TravelBookPhotoLayoutPlan(
        variant: TravelBookLayoutVariant.duoSideBySide,
        stageAspectRatio: 1.40,
        rects: <TravelBookNormalizedRect>[
          TravelBookNormalizedRect(left: 0, top: 0, width: 0.48, height: 1),
          TravelBookNormalizedRect(left: 0.52, top: 0, width: 0.48, height: 1),
        ],
        usedAreaRatio: 0.96,
        balancePenalty: 0,
        smallPhotoPenalty: 0,
        edgeWastePenalty: 0,
        totalCost: 0,
        debugLabel: 'duo_side_by_side',
      );

      final baseId = solver.planIdFor(base);
      final changedId = solver.planIdFor(changed);
      expect(baseId, isNot(changedId));
      expect(solver.matchesPlanId(base, baseId), isTrue);
      expect(solver.matchesPlanId(changed, baseId), isFalse);
      expect(
        solver.matchesPlanId(base, 'v3:duo_side_by_side'),
        isFalse,
        reason: 'older topology-only ids are not exact physical locks',
      );
      expect(
        solver.matchesPlanId(base, 'duo_side_by_side'),
        isTrue,
        reason: 'unversioned ids remain a legacy topology migration path',
      );
    });

    test(
      'editor compatibility evaluates extreme stages in printed-frame space',
      () {
        for (final ratios in const <List<double>>[
          <double>[30.0],
          <double>[0.03],
        ]) {
          final runtime = solver.compatiblePlans(aspectRatios: ratios);
          final editor = solver.editorCompatiblePlans(aspectRatios: ratios);

          expect(runtime, hasLength(1));
          expect(editor, isEmpty);
          expect(
            solver.isPlanEditoriallyUsable(runtime.single),
            isFalse,
            reason:
                'runtime may preserve pathological archival media, but the editor '
                'must not advertise a visually tiny strip as a compatible layout',
          );
        }
      },
    );

    test('editor compatibility never exposes the runtime emergency fallback', () {
      const extreme = <double>[0.03, 24.0, 0.04, 18.0, 0.05, 30.0];
      final runtime = solver.compatiblePlans(aspectRatios: extreme);
      final editor = solver.editorCompatiblePlans(aspectRatios: extreme);

      expect(
        runtime,
        isNotEmpty,
        reason: 'runtime recovery keeps one no-crop fallback',
      );
      expect(
        runtime.any(solver.isPlanEditoriallyUsable),
        editor.isNotEmpty,
        reason:
            'strict editor choices are exactly the editorially-usable subset',
      );
      expect(editor.every(solver.isPlanEditoriallyUsable), isTrue);
      if (editor.isEmpty) {
        expect(
          solver.compatibleVariants(aspectRatios: extreme),
          isEmpty,
          reason:
              'raw layout enums must not leak an emergency sliver to the editor',
        );
        final runtimeVariant = runtime.single.variant;
        if (runtimeVariant != null) {
          expect(
            solver.isVariantCompatible(
              aspectRatios: extreme,
              variant: runtimeVariant,
            ),
            isFalse,
            reason:
                'broad author intent must not persist the runtime-only emergency plan',
          );
        }
      }
    });

    test(
      'exhaustive portrait-square-landscape signatures preserve every source ratio',
      () {
        const representatives = <double>[0.72, 1.0, 1.6];
        var exercised = 0;

        for (var count = 1; count <= 6; count++) {
          for (final ratios in _ratioSignatures(representatives, count)) {
            exercised++;
            final plan = solver.solve(aspectRatios: ratios);
            _expectExactNoCropPlan(plan, ratios);

            final planId = solver.planIdFor(plan);
            expect(
              solver.isCurrentExactPlanId(planId),
              isTrue,
              reason:
                  'count=$count ratios=$ratios must produce a durable exact lock',
            );
            expect(
              solver.matchesPlanId(plan, planId),
              isTrue,
              reason: 'count=$count ratios=$ratios exact id must round-trip',
            );

            // Runtime always retains a deterministic no-crop recovery path.
            // The editor may intentionally expose no choice when all physical
            // arrangements are too weak for print, but every choice it does
            // expose must satisfy the stricter editorial contract.
            final runtime = solver.compatiblePlans(aspectRatios: ratios);
            final editor = solver.editorCompatiblePlans(aspectRatios: ratios);
            expect(
              runtime,
              isNotEmpty,
              reason: 'count=$count ratios=$ratios runtime recovery',
            );
            for (final candidate in runtime) {
              _expectExactNoCropPlan(candidate, ratios);
            }
            for (final candidate in editor) {
              _expectExactNoCropPlan(candidate, ratios);
              expect(
                solver.isPlanEditoriallyUsable(candidate),
                isTrue,
                reason: 'count=$count ratios=$ratios editor choice',
              );
            }
          }
        }

        // 3^1 + 3^2 + ... + 3^6. Keep this explicit so accidentally
        // weakening the exhaustive matrix is visible in review.
        expect(exercised, 1092);
      },
    );

    test(
      'valid extreme panoramas and tall photos keep their exact aspect ratio',
      () {
        const ratios = <double>[0.12, 8.0];
        final plan = solver.solve(aspectRatios: ratios);
        expect(plan.rects, hasLength(2));
        for (var index = 0; index < ratios.length; index++) {
          final rect = plan.rects[index];
          final physicalRatio =
              (rect.width * plan.stageAspectRatio) / rect.height;
          expect(physicalRatio, closeTo(ratios[index], 1e-8));
        }
      },
    );

    test('never silently drops a seventh photo', () {
      expect(
        () => solver.solve(aspectRatios: const [1, 1, 1, 1, 1, 1, 1]),
        throwsRangeError,
      );
      expect(
        () => solver.candidatePlans(aspectRatios: const [1, 1, 1, 1, 1, 1, 1]),
        throwsRangeError,
      );
      expect(
        () => solver.compatiblePlans(aspectRatios: const [1, 1, 1, 1, 1, 1, 1]),
        throwsRangeError,
      );
    });

    test('all editor-facing solver APIs reject an invalid stage ratio', () {
      for (final invalid in <double>[0, -1, double.infinity, double.nan]) {
        expect(
          () => solver.candidatePlans(
            aspectRatios: const [0.75, 1.6],
            stageAspectRatio: invalid,
          ),
          throwsArgumentError,
        );
        expect(
          () => solver.compatiblePlans(
            aspectRatios: const [0.75, 1.6],
            stageAspectRatio: invalid,
          ),
          throwsArgumentError,
        );
        expect(
          () => solver.editorCompatiblePlans(
            aspectRatios: const [0.75, 1.6],
            stageAspectRatio: invalid,
          ),
          throwsArgumentError,
        );
      }
    });
  });
}

Iterable<List<double>> _ratioSignatures(
  List<double> representatives,
  int count,
) sync* {
  if (count <= 0) {
    yield const <double>[];
    return;
  }

  for (final head in representatives) {
    for (final tail in _ratioSignatures(representatives, count - 1)) {
      yield <double>[head, ...tail];
    }
  }
}

void _expectExactNoCropPlan(
  TravelBookPhotoLayoutPlan plan,
  List<double> ratios,
) {
  expect(plan.isValid, isTrue, reason: plan.debugLabel);
  expect(plan.rects, hasLength(ratios.length), reason: plan.debugLabel);
  expect(plan.stageAspectRatio.isFinite, isTrue, reason: plan.debugLabel);
  expect(plan.stageAspectRatio, greaterThan(0), reason: plan.debugLabel);

  for (var index = 0; index < ratios.length; index++) {
    final rect = plan.rects[index];
    final physicalRatio = (rect.width * plan.stageAspectRatio) / rect.height;
    expect(
      physicalRatio,
      closeTo(ratios[index], 1e-7),
      reason: '${plan.debugLabel} slot=$index source=${ratios[index]}',
    );
  }

  for (var first = 0; first < plan.rects.length; first++) {
    for (var second = first + 1; second < plan.rects.length; second++) {
      expect(
        _overlapArea(plan.rects[first], plan.rects[second]),
        lessThanOrEqualTo(1e-8),
        reason: '${plan.debugLabel} slots=$first/$second must not overlap',
      );
    }
  }
}

double _overlapArea(TravelBookNormalizedRect a, TravelBookNormalizedRect b) {
  final left = a.left > b.left ? a.left : b.left;
  final top = a.top > b.top ? a.top : b.top;
  final right = a.right < b.right ? a.right : b.right;
  final bottom = a.bottom < b.bottom ? a.bottom : b.bottom;
  final width = right - left;
  final height = bottom - top;
  if (width <= 0 || height <= 0) return 0;
  return width * height;
}
