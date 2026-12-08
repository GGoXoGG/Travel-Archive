import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_resolved_photo_layout_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_resolved_photo_layout_validator.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const service = TravelBookResolvedPhotoLayoutService();
  const validator = TravelBookResolvedPhotoLayoutValidator();
  const solver = TravelBookMemoryLayoutSolver();

  test('valid persisted canonical geometry is preserved byte-for-byte', () {
    final plan = solver.solve(aspectRatios: const [0.6, 1.8]);
    final layout = _layoutFromPlan(plan, slots: const [4, 9]);
    const photos = <PhotoBlock>[
      PhotoBlock(
        slot: 9,
        photoId: 'landscape',
        localPath: '/landscape.jpg',
        width: 1800,
        height: 1000,
        aspectRatio: 1.8,
      ),
      PhotoBlock(
        slot: 4,
        photoId: 'portrait',
        localPath: '/portrait.jpg',
        width: 900,
        height: 1500,
        aspectRatio: 0.6,
      ),
    ];

    final result = service.resolve(persistedLayout: layout, photos: photos);

    expect(result.source, TravelBookResolvedPhotoLayoutSource.persisted);
    expect(result.layout, same(layout));
    expect(result.layout.planId, solver.planIdFor(plan));
    expect(result.rejectedPersistedIssues, isEmpty);
    expect(result.placements.map((placement) => placement.rect.slot), [4, 9]);
  });

  test(
    'missing geometry recovers deterministically with non-contiguous slots',
    () {
      const photos = <PhotoBlock>[
        PhotoBlock(
          slot: 12,
          photoId: 'portrait',
          localPath: '/portrait.jpg',
          width: 900,
          height: 1500,
          aspectRatio: 0.6,
        ),
        PhotoBlock(
          slot: 27,
          photoId: 'landscape',
          localPath: '/landscape.jpg',
          width: 1800,
          height: 1000,
          aspectRatio: 1.8,
        ),
      ];

      final first = service.resolve(persistedLayout: null, photos: photos);
      final second = service.resolve(persistedLayout: null, photos: photos);

      expect(
        first.source,
        TravelBookResolvedPhotoLayoutSource.deterministicFallback,
      );
      expect(first.layout.toJson(), second.layout.toJson());
      expect(first.layout.planId, isNotNull);
      expect(first.layout.planId, second.layout.planId);
      expect(first.layout.rects.map((rect) => rect.slot), [12, 27]);
      expect(
        first.rejectedPersistedIssues.map((issue) => issue.code),
        contains(TravelBookResolvedPhotoLayoutIssueCode.missingLayout),
      );
      expect(
        validator.validate(layout: first.layout, photos: photos).isValid,
        isTrue,
      );
    },
  );

  test('renderer recovery selects only editor-compatible no-crop geometry', () {
    const photos = <PhotoBlock>[
      PhotoBlock(
        slot: 0,
        photoId: 'very-tall',
        localPath: '/very-tall.jpg',
        width: 360,
        height: 2000,
        aspectRatio: 0.18,
      ),
      PhotoBlock(
        slot: 1,
        photoId: 'panorama',
        localPath: '/panorama.jpg',
        width: 2600,
        height: 500,
        aspectRatio: 5.2,
      ),
      PhotoBlock(
        slot: 2,
        photoId: 'portrait',
        localPath: '/portrait.jpg',
        width: 660,
        height: 1200,
        aspectRatio: 0.55,
      ),
      PhotoBlock(
        slot: 3,
        photoId: 'wide',
        localPath: '/wide.jpg',
        width: 1960,
        height: 700,
        aspectRatio: 2.8,
      ),
      PhotoBlock(
        slot: 4,
        photoId: 'near-square',
        localPath: '/near-square.jpg',
        width: 900,
        height: 1000,
        aspectRatio: 0.9,
      ),
      PhotoBlock(
        slot: 5,
        photoId: 'landscape',
        localPath: '/landscape.jpg',
        width: 1700,
        height: 1000,
        aspectRatio: 1.7,
      ),
    ];
    const ratios = <double>[0.18, 5.2, 0.55, 2.8, 0.9, 1.7];
    final compatible = solver.compatiblePlans(aspectRatios: ratios);
    expect(compatible, isNotEmpty);

    final result = service.resolve(persistedLayout: null, photos: photos);
    final compatibleIds = <String>{
      for (final plan in compatible) solver.planIdFor(plan),
    };

    expect(
      result.source,
      TravelBookResolvedPhotoLayoutSource.deterministicFallback,
    );
    expect(compatibleIds, contains(result.layout.planId));
    final selected = compatible.firstWhere(
      (plan) => solver.planIdFor(plan) == result.layout.planId,
    );
    if (compatible.any(solver.isPlanEditoriallyUsable)) {
      expect(solver.isPlanEditoriallyUsable(selected), isTrue);
    }
  });

  test(
    'stale solver generation deterministically recovers to current exact geometry',
    () {
      final plan = solver.solve(aspectRatios: const <double>[0.6, 1.8]);
      final stale = PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion - 1,
        planId: solver.planIdFor(plan),
        stageAspectRatio: plan.stageAspectRatio,
        debugLabel: plan.debugLabel,
        userLocked: true,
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
          width: 600,
          height: 1000,
          aspectRatio: 0.6,
        ),
        PhotoBlock(
          slot: 1,
          photoId: 'landscape',
          localPath: '/landscape.jpg',
          width: 1800,
          height: 1000,
          aspectRatio: 1.8,
        ),
      ];

      final result = service.resolve(
        persistedLayout: stale,
        photos: photos,
        preferredVariant: plan.variant,
      );

      expect(result.recoveredInvalidPersistedLayout, isTrue);
      expect(
        result.layout.solverVersion,
        TravelBookMemoryLayoutSolver.currentSolverVersion,
      );
      expect(solver.isCurrentExactPlanId(result.layout.planId), isTrue);
      expect(result.layout.userLocked, isFalse);
      expect(
        result.rejectedPersistedIssues.map((issue) => issue.code),
        contains(
          TravelBookResolvedPhotoLayoutIssueCode.unsupportedSolverVersion,
        ),
      );
      expect(
        validator.validate(layout: result.layout, photos: photos).isValid,
        isTrue,
      );
    },
  );

  test(
    'recovery is invariant to serialized photo block order and follows slots',
    () {
      const photosInSlotOrder = <PhotoBlock>[
        PhotoBlock(
          slot: 0,
          photoId: 'portrait',
          localPath: '/portrait.jpg',
          width: 600,
          height: 1000,
          aspectRatio: 0.6,
        ),
        PhotoBlock(
          slot: 1,
          photoId: 'landscape',
          localPath: '/landscape.jpg',
          width: 1800,
          height: 1000,
          aspectRatio: 1.8,
        ),
      ];
      final reversedSerialization = <PhotoBlock>[
        photosInSlotOrder[1],
        photosInSlotOrder[0],
      ];

      final canonical = service.resolve(
        persistedLayout: null,
        photos: photosInSlotOrder,
      );
      final recovered = service.resolve(
        persistedLayout: null,
        photos: reversedSerialization,
      );

      expect(recovered.layout.planId, canonical.layout.planId);
      expect(
        recovered.layout.stageAspectRatio,
        canonical.layout.stageAspectRatio,
      );
      expect(recovered.layout.rects, canonical.layout.rects);
      expect(
        recovered.placements.map((placement) => placement.photo.photoId),
        <String>['portrait', 'landscape'],
      );
      expect(
        validator
            .validate(layout: recovered.layout, photos: reversedSerialization)
            .isValid,
        isTrue,
      );
    },
  );

  test(
    'invalid persisted user lock is never resurrected by renderer recovery',
    () {
      const photos = <PhotoBlock>[
        PhotoBlock(
          slot: 0,
          photoId: 'portrait',
          localPath: '/portrait.jpg',
          width: 900,
          height: 1500,
          aspectRatio: 0.6,
        ),
        PhotoBlock(
          slot: 1,
          photoId: 'landscape',
          localPath: '/landscape.jpg',
          width: 1800,
          height: 1000,
          aspectRatio: 1.8,
        ),
      ];
      const staleLocked = PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        planId: 'v4:duo_asymmetric',
        stageAspectRatio: 1.46,
        debugLabel: 'legacy-topology-only',
        totalCost: 0,
        userLocked: true,
        rects: <PhotoLayoutRectSpec>[
          PhotoLayoutRectSpec(slot: 0, left: 0, top: 0, width: 0.5, height: 1),
          PhotoLayoutRectSpec(
            slot: 1,
            left: 0.5,
            top: 0,
            width: 0.5,
            height: 1,
          ),
        ],
      );

      final result = service.resolve(
        persistedLayout: staleLocked,
        photos: photos,
        preferredVariant: TravelBookLayoutVariant.duoAsymmetric,
      );

      expect(result.recoveredInvalidPersistedLayout, isTrue);
      expect(result.layout.userLocked, isFalse);
      expect(solver.isCurrentExactPlanId(result.layout.planId), isTrue);
      expect(
        result.rejectedPersistedIssues.map((issue) => issue.code),
        contains(TravelBookResolvedPhotoLayoutIssueCode.nonCanonicalPlanId),
      );
    },
  );

  test(
    'corrupt persisted geometry is rejected and replaced by no-crop geometry',
    () {
      const photos = <PhotoBlock>[
        PhotoBlock(
          slot: 5,
          photoId: 'portrait',
          localPath: '/portrait.jpg',
          width: 900,
          height: 1600,
          aspectRatio: 0.5625,
        ),
      ];
      const corrupt = PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        stageAspectRatio: 1.46,
        debugLabel: 'bad-square',
        rects: <PhotoLayoutRectSpec>[
          PhotoLayoutRectSpec(slot: 5, left: 0, top: 0, width: 1, height: 1),
        ],
      );

      final result = service.resolve(persistedLayout: corrupt, photos: photos);

      expect(result.recoveredInvalidPersistedLayout, isTrue);
      expect(
        result.rejectedPersistedIssues.map((issue) => issue.code),
        contains(TravelBookResolvedPhotoLayoutIssueCode.aspectRatioMismatch),
      );
      expect(result.layout.planId, isNotNull);
      expect(result.layout.stageAspectRatio, closeTo(0.5625, 1e-9));
      expect(result.layout.rects.single.left, closeTo(0, 1e-9));
      expect(result.layout.rects.single.top, closeTo(0, 1e-9));
      expect(result.layout.rects.single.width, closeTo(1, 1e-9));
      expect(result.layout.rects.single.height, closeTo(1, 1e-9));
      expect(
        validator.validate(layout: result.layout, photos: photos).isValid,
        isTrue,
      );
    },
  );
}

PhotoLayoutBlock _layoutFromPlan(
  TravelBookPhotoLayoutPlan plan, {
  required List<int> slots,
}) {
  return PhotoLayoutBlock(
    solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
    planId: const TravelBookMemoryLayoutSolver().planIdFor(plan),
    stageAspectRatio: plan.stageAspectRatio,
    debugLabel: plan.debugLabel,
    totalCost: plan.totalCost,
    rects: <PhotoLayoutRectSpec>[
      for (var index = 0; index < plan.rects.length; index++)
        PhotoLayoutRectSpec(
          slot: slots[index],
          left: plan.rects[index].left,
          top: plan.rects[index].top,
          width: plan.rects[index].width,
          height: plan.rects[index].height,
        ),
    ],
  );
}
