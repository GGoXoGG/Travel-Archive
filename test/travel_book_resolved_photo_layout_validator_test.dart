import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_resolved_photo_layout_validator.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';

void main() {
  const validator = TravelBookResolvedPhotoLayoutValidator();
  const solver = TravelBookMemoryLayoutSolver();

  test('accepts a canonical slot-mapped no-crop layout', () {
    final plan = solver.solve(aspectRatios: const [0.75, 1.6]);
    final layout = PhotoLayoutBlock(
      solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
      planId: solver.planIdFor(plan),
      stageAspectRatio: plan.stageAspectRatio,
      debugLabel: plan.debugLabel,
      rects: [
        PhotoLayoutRectSpec(
          slot: 3,
          left: plan.rects[0].left,
          top: plan.rects[0].top,
          width: plan.rects[0].width,
          height: plan.rects[0].height,
        ),
        PhotoLayoutRectSpec(
          slot: 8,
          left: plan.rects[1].left,
          top: plan.rects[1].top,
          width: plan.rects[1].width,
          height: plan.rects[1].height,
        ),
      ],
    );
    const photos = [
      PhotoBlock(
        slot: 8,
        photoId: 'landscape',
        localPath: '/landscape.jpg',
        width: 1600,
        height: 1000,
        aspectRatio: 1.6,
      ),
      PhotoBlock(
        slot: 3,
        photoId: 'portrait',
        localPath: '/portrait.jpg',
        width: 900,
        height: 1200,
        aspectRatio: 0.75,
      ),
    ];

    final result = validator.validate(layout: layout, photos: photos);

    expect(result.isValid, isTrue);
    expect(result.issues, isEmpty);
    expect(result.placements.map((value) => value.photo.photoId), [
      'portrait',
      'landscape',
    ]);
    expect(result.placements.map((value) => value.rect.slot), [3, 8]);
  });

  test(
    'rejects a current-solver plan id whose persisted geometry is different',
    () {
      final candidates = solver.candidatePlans(aspectRatios: const [0.75, 1.6]);
      expect(candidates.length, greaterThan(1));
      final actualPlan = candidates.first;
      final claimedPlan = candidates.firstWhere(
        (candidate) => candidate.debugLabel != actualPlan.debugLabel,
      );
      final layout = PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        planId: solver.planIdFor(claimedPlan),
        stageAspectRatio: actualPlan.stageAspectRatio,
        debugLabel: actualPlan.debugLabel,
        rects: <PhotoLayoutRectSpec>[
          for (var index = 0; index < actualPlan.rects.length; index++)
            PhotoLayoutRectSpec(
              slot: index,
              left: actualPlan.rects[index].left,
              top: actualPlan.rects[index].top,
              width: actualPlan.rects[index].width,
              height: actualPlan.rects[index].height,
            ),
        ],
      );
      const photos = <PhotoBlock>[
        PhotoBlock(
          slot: 0,
          photoId: 'portrait',
          localPath: '/portrait.jpg',
          width: 750,
          height: 1000,
          aspectRatio: 0.75,
        ),
        PhotoBlock(
          slot: 1,
          photoId: 'landscape',
          localPath: '/landscape.jpg',
          width: 1600,
          height: 1000,
          aspectRatio: 1.6,
        ),
      ];

      final result = validator.validate(layout: layout, photos: photos);

      expect(result.isValid, isFalse);
      expect(
        result.issues.map((issue) => issue.code),
        contains(TravelBookResolvedPhotoLayoutIssueCode.planIdGeometryMismatch),
      );
    },
  );

  test('rejects an unknown current-solver plan id', () {
    final plan = solver.solve(aspectRatios: const [1.0]);
    final validId = solver.planIdFor(plan);
    final unknownButCanonicalId = validId.replaceFirst(
      ':${plan.debugLabel}:',
      ':missing:',
    );
    final layout = PhotoLayoutBlock(
      solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
      planId: unknownButCanonicalId,
      stageAspectRatio: plan.stageAspectRatio,
      debugLabel: plan.debugLabel,
      rects: <PhotoLayoutRectSpec>[
        PhotoLayoutRectSpec(
          slot: 0,
          left: plan.rects.single.left,
          top: plan.rects.single.top,
          width: plan.rects.single.width,
          height: plan.rects.single.height,
        ),
      ],
    );
    const photos = <PhotoBlock>[
      PhotoBlock(
        slot: 0,
        photoId: 'square',
        localPath: '/square.jpg',
        width: 1000,
        height: 1000,
        aspectRatio: 1.0,
      ),
    ];

    final result = validator.validate(layout: layout, photos: photos);

    expect(result.isValid, isFalse);
    expect(
      result.issues.map((issue) => issue.code),
      contains(TravelBookResolvedPhotoLayoutIssueCode.unknownPlanId),
    );
  });

  test(
    'rejects topology-only ids on current solver pages as non-canonical',
    () {
      final plan = solver.solve(aspectRatios: const [0.75, 1.6]);
      final layout = PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        planId: plan.debugLabel,
        stageAspectRatio: plan.stageAspectRatio,
        debugLabel: plan.debugLabel,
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
      const photos = <PhotoBlock>[
        PhotoBlock(
          slot: 0,
          photoId: 'portrait',
          localPath: '/portrait.jpg',
          width: 750,
          height: 1000,
          aspectRatio: 0.75,
        ),
        PhotoBlock(
          slot: 1,
          photoId: 'landscape',
          localPath: '/landscape.jpg',
          width: 1600,
          height: 1000,
          aspectRatio: 1.6,
        ),
      ];

      final result = validator.validate(layout: layout, photos: photos);

      expect(result.isValid, isFalse);
      expect(
        result.issues.map((issue) => issue.code),
        contains(TravelBookResolvedPhotoLayoutIssueCode.nonCanonicalPlanId),
      );
    },
  );

  test('rejects geometry whose physical rectangle would letterbox a photo', () {
    const photos = [
      PhotoBlock(
        slot: 0,
        photoId: 'portrait',
        localPath: '/portrait.jpg',
        width: 900,
        height: 1600,
        aspectRatio: 0.5625,
      ),
    ];
    const layout = PhotoLayoutBlock(
      stageAspectRatio: 1.46,
      debugLabel: 'corrupt_square',
      rects: [
        PhotoLayoutRectSpec(slot: 0, left: 0, top: 0, width: 0.5, height: 0.5),
      ],
    );

    final result = validator.validate(layout: layout, photos: photos);

    expect(result.isValid, isFalse);
    expect(
      result.issues.map((issue) => issue.code),
      contains(TravelBookResolvedPhotoLayoutIssueCode.aspectRatioMismatch),
    );
  });

  test('rejects overlapping and orphaned persisted slots', () {
    const photos = [
      PhotoBlock(
        slot: 0,
        photoId: 'a',
        localPath: '/a.jpg',
        width: 1000,
        height: 1000,
        aspectRatio: 1,
      ),
      PhotoBlock(
        slot: 1,
        photoId: 'b',
        localPath: '/b.jpg',
        width: 1000,
        height: 1000,
        aspectRatio: 1,
      ),
    ];
    const layout = PhotoLayoutBlock(
      stageAspectRatio: 1,
      debugLabel: 'corrupt_overlap',
      rects: [
        PhotoLayoutRectSpec(slot: 0, left: 0, top: 0, width: 0.7, height: 0.7),
        PhotoLayoutRectSpec(
          slot: 9,
          left: 0.3,
          top: 0.3,
          width: 0.7,
          height: 0.7,
        ),
      ],
    );

    final result = validator.validate(layout: layout, photos: photos);
    final codes = result.issues.map((issue) => issue.code).toSet();

    expect(result.isValid, isFalse);
    expect(
      codes,
      contains(TravelBookResolvedPhotoLayoutIssueCode.orphanRectSlot),
    );
    expect(
      codes,
      contains(TravelBookResolvedPhotoLayoutIssueCode.missingRectForPhoto),
    );
    expect(
      codes,
      contains(TravelBookResolvedPhotoLayoutIssueCode.overlappingRects),
    );
  });

  test(
    'stale solver generation is rejected even when its rectangles still fit',
    () {
      final plan = solver.solve(aspectRatios: const <double>[0.75, 1.6]);
      final layout = PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion - 1,
        // Deliberately carry a modern-looking exact id: the generation itself is
        // still stale and must force deterministic recovery.
        planId: solver.planIdFor(plan),
        stageAspectRatio: plan.stageAspectRatio,
        debugLabel: plan.debugLabel,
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
      const photos = <PhotoBlock>[
        PhotoBlock(
          slot: 0,
          photoId: 'portrait',
          localPath: '/portrait.jpg',
          width: 750,
          height: 1000,
          aspectRatio: 0.75,
        ),
        PhotoBlock(
          slot: 1,
          photoId: 'landscape',
          localPath: '/landscape.jpg',
          width: 1600,
          height: 1000,
          aspectRatio: 1.6,
        ),
      ];

      final result = validator.validate(layout: layout, photos: photos);

      expect(result.isValid, isFalse);
      expect(
        result.issues.map((issue) => issue.code),
        contains(
          TravelBookResolvedPhotoLayoutIssueCode.unsupportedSolverVersion,
        ),
      );
    },
  );

  test(
    'current solver geometry requires an exact canonical plan fingerprint',
    () {
      final plan = solver.solve(aspectRatios: const <double>[1.0]);
      final layout = PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        stageAspectRatio: plan.stageAspectRatio,
        debugLabel: plan.debugLabel,
        rects: <PhotoLayoutRectSpec>[
          PhotoLayoutRectSpec(
            slot: 0,
            left: plan.rects.single.left,
            top: plan.rects.single.top,
            width: plan.rects.single.width,
            height: plan.rects.single.height,
          ),
        ],
      );
      const photos = <PhotoBlock>[
        PhotoBlock(
          slot: 0,
          photoId: 'square',
          localPath: '/square.jpg',
          width: 1000,
          height: 1000,
          aspectRatio: 1.0,
        ),
      ];

      final result = validator.validate(layout: layout, photos: photos);

      expect(result.isValid, isFalse);
      expect(
        result.issues.map((issue) => issue.code),
        contains(TravelBookResolvedPhotoLayoutIssueCode.nonCanonicalPlanId),
      );
    },
  );

  test(
    'future solver geometry fails closed instead of being misinterpreted',
    () {
      const photos = [
        PhotoBlock(
          slot: 0,
          photoId: 'a',
          localPath: '/a.jpg',
          width: 1000,
          height: 1000,
          aspectRatio: 1,
        ),
      ];
      const layout = PhotoLayoutBlock(
        solverVersion: 999,
        stageAspectRatio: 1,
        debugLabel: 'future',
        rects: [
          PhotoLayoutRectSpec(slot: 0, left: 0, top: 0, width: 1, height: 1),
        ],
      );

      final result = validator.validate(layout: layout, photos: photos);

      expect(result.isValid, isFalse);
      expect(
        result.issues.map((issue) => issue.code),
        contains(
          TravelBookResolvedPhotoLayoutIssueCode.unsupportedSolverVersion,
        ),
      );
    },
  );
}
