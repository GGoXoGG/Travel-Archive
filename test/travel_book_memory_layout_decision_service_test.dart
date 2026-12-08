import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_decision_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_relevance_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const service = TravelBookMemoryLayoutDecisionService();

  test('never silently truncates a seven-photo page request', () {
    final ids = [for (var i = 0; i < 7; i++) 'p$i'];
    final metrics = <String, PhotoMetrics>{
      for (var i = 0; i < 7; i++)
        'p$i': PhotoMetrics(
          photoId: 'p$i',
          width: 1600,
          height: 1200,
          orientation: PhotoOrientation.landscape,
        ),
    };

    expect(
      () => service.resolve(photoIds: ids, photoMetrics: metrics),
      throwsA(isA<RangeError>()),
    );
  });

  test('manual decision preserves author order exactly', () {
    final result = service.resolve(
      photoIds: const ['portrait', 'wide', 'square'],
      photoMetrics: const {
        'portrait': PhotoMetrics(
          photoId: 'portrait',
          width: 900,
          height: 1600,
          orientation: PhotoOrientation.portrait,
        ),
        'wide': PhotoMetrics(
          photoId: 'wide',
          width: 2200,
          height: 1100,
          orientation: PhotoOrientation.landscape,
        ),
        'square': PhotoMetrics(
          photoId: 'square',
          width: 1400,
          height: 1400,
          orientation: PhotoOrientation.square,
        ),
      },
      preserveOrder: true,
    );

    expect(result.orderedPhotoIds, const ['portrait', 'wide', 'square']);
    expect(result.reordered, isFalse);
    expect(result.plan.isValid, isTrue);
  });

  test(
    'explicit hero is promoted without reordering the remaining authored photos',
    () {
      final result = service.resolve(
        photoIds: const ['p1', 'p2', 'p3', 'p4'],
        photoMetrics: const {
          'p1': PhotoMetrics(
            photoId: 'p1',
            width: 1200,
            height: 1600,
            orientation: PhotoOrientation.portrait,
          ),
          'p2': PhotoMetrics(
            photoId: 'p2',
            width: 1800,
            height: 1200,
            orientation: PhotoOrientation.landscape,
          ),
          'p3': PhotoMetrics(
            photoId: 'p3',
            width: 1400,
            height: 1400,
            orientation: PhotoOrientation.square,
          ),
          'p4': PhotoMetrics(
            photoId: 'p4',
            width: 2100,
            height: 1100,
            orientation: PhotoOrientation.landscape,
          ),
        },
        preserveOrder: true,
        preferredLeadPhotoId: 'p3',
      );

      expect(result.orderedPhotoIds, const ['p3', 'p1', 'p2', 'p4']);
      expect(result.plan.isValid, isTrue);
      expect(
        const TravelBookMemoryLayoutSolver().isLeadSlotDominant(result.plan),
        isTrue,
      );
      // Hero promotion is part of the authored layout order, so `reordered` only
      // reports additional automatic movement beyond that explicit intent.
      expect(result.reordered, isFalse);
    },
  );

  test(
    'explicit hero rejects a page when no dominant geometry is selectable',
    () {
      expect(
        () => service.resolve(
          photoIds: const ['p1', 'p2'],
          photoMetrics: const {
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
          },
          preserveOrder: true,
          preferredLeadPhotoId: 'p2',
          preferredVariant: TravelBookLayoutVariant.duoSideBySide,
          requirePreferredVariant: true,
        ),
        throwsStateError,
      );
    },
  );

  test(
    'automatic decision demotes screenshot-like media from reading-order lead',
    () {
      final result = service.resolve(
        photoIds: const ['screen', 'photo'],
        photoMetrics: const {
          'screen': PhotoMetrics(
            photoId: 'screen',
            width: 1200,
            height: 2000,
            orientation: PhotoOrientation.portrait,
          ),
          'photo': PhotoMetrics(
            photoId: 'photo',
            width: 1200,
            height: 2000,
            orientation: PhotoOrientation.portrait,
          ),
        },
        relevance: {
          'screen': _relevance(score: 20, screenshot: true),
          'photo': _relevance(score: 82),
        },
      );

      expect(result.orderedPhotoIds.first, 'photo');
      expect(result.plan.variant, TravelBookLayoutVariant.duoSideBySide);
    },
  );

  test(
    'rhythm penalty may select a near-quality alternate without invalid geometry',
    () {
      const metrics = {
        'a': PhotoMetrics(
          photoId: 'a',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'b': PhotoMetrics(
          photoId: 'b',
          width: 1000,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
      };
      final normal = service.resolve(
        photoIds: const ['a', 'b'],
        photoMetrics: metrics,
        preserveOrder: true,
      );
      final rhythmAware = service.resolve(
        photoIds: const ['a', 'b'],
        photoMetrics: metrics,
        preserveOrder: true,
        rhythmVariantToAvoid: normal.plan.variant,
        rhythmRepeatCount: 4,
      );

      expect(normal.plan.isValid, isTrue);
      expect(rhythmAware.plan.isValid, isTrue);
      expect(rhythmAware.orderedPhotoIds, const ['a', 'b']);
    },
  );

  test('decision is deterministic across repeated exhaustive searches', () {
    const metrics = {
      'a': PhotoMetrics(
        photoId: 'a',
        width: 900,
        height: 1600,
        orientation: PhotoOrientation.portrait,
      ),
      'b': PhotoMetrics(
        photoId: 'b',
        width: 1800,
        height: 1100,
        orientation: PhotoOrientation.landscape,
      ),
      'c': PhotoMetrics(
        photoId: 'c',
        width: 1300,
        height: 1300,
        orientation: PhotoOrientation.square,
      ),
      'd': PhotoMetrics(
        photoId: 'd',
        width: 2400,
        height: 1000,
        orientation: PhotoOrientation.panorama,
      ),
    };
    final first = service.resolve(
      photoIds: const ['a', 'b', 'c', 'd'],
      photoMetrics: metrics,
    );
    for (var index = 0; index < 10; index++) {
      final next = service.resolve(
        photoIds: const ['a', 'b', 'c', 'd'],
        photoMetrics: metrics,
      );
      expect(next.orderedPhotoIds, first.orderedPhotoIds);
      expect(next.plan.variant, first.plan.variant);
      expect(next.plan.debugLabel, first.plan.debugLabel);
      expect(next.decisionCost, first.decisionCost);
    }
  });

  test('strict preferred variant is honored for explicit author intent', () {
    final result = service.resolve(
      photoIds: const ['a', 'b'],
      photoMetrics: const {
        'a': PhotoMetrics(
          photoId: 'a',
          width: 900,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'b': PhotoMetrics(
          photoId: 'b',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      },
      preserveOrder: true,
      preferredVariant: TravelBookLayoutVariant.duoSideBySide,
      requirePreferredVariant: true,
    );

    expect(result.orderedPhotoIds, const ['a', 'b']);
    expect(result.plan.variant, TravelBookLayoutVariant.duoSideBySide);
    expect(result.plan.isValid, isTrue);
  });

  test('strict exact plan id is honored for durable author intent', () {
    const solver = TravelBookMemoryLayoutSolver();
    final exactPlan = solver
        .editorCompatiblePlans(aspectRatios: const [0.6, 1.6])
        .firstWhere(
          (plan) => plan.variant == TravelBookLayoutVariant.duoSideBySide,
        );
    final exactPlanId = solver.planIdFor(exactPlan);
    final result = service.resolve(
      photoIds: const ['a', 'b'],
      photoMetrics: const {
        'a': PhotoMetrics(
          photoId: 'a',
          width: 900,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'b': PhotoMetrics(
          photoId: 'b',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      },
      preserveOrder: true,
      preferredPlanId: exactPlanId,
      requirePreferredPlanId: true,
    );

    expect(result.orderedPhotoIds, const ['a', 'b']);
    expect(solver.planIdFor(result.plan), exactPlanId);
    expect(result.plan.variant, TravelBookLayoutVariant.duoSideBySide);
  });

  test('strict unknown exact plan id fails closed', () {
    expect(
      () => service.resolve(
        photoIds: const ['a', 'b'],
        photoMetrics: const {
          'a': PhotoMetrics(
            photoId: 'a',
            width: 900,
            height: 1500,
            orientation: PhotoOrientation.portrait,
          ),
          'b': PhotoMetrics(
            photoId: 'b',
            width: 1600,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        },
        preserveOrder: true,
        preferredPlanId: 'removed_solver_plan',
        requirePreferredPlanId: true,
      ),
      throwsArgumentError,
    );
  });

  test('strict incompatible preferred variant fails closed', () {
    expect(
      () => service.resolve(
        photoIds: const ['a', 'b'],
        photoMetrics: const {
          'a': PhotoMetrics(
            photoId: 'a',
            width: 900,
            height: 1500,
            orientation: PhotoOrientation.portrait,
          ),
          'b': PhotoMetrics(
            photoId: 'b',
            width: 900,
            height: 1500,
            orientation: PhotoOrientation.portrait,
          ),
        },
        preserveOrder: true,
        preferredVariant: TravelBookLayoutVariant.trioHeroTop,
        requirePreferredVariant: true,
      ),
      throwsArgumentError,
    );
  });

  test('shared plan scoring penalizes weak media in a dominant slot', () {
    final plans = const TravelBookMemoryLayoutSolver().candidatePlans(
      aspectRatios: const [0.7, 1.8, 1.2],
    );
    final hero = plans.firstWhere(
      (plan) => plan.variant == TravelBookLayoutVariant.trioHeroLeft,
    );
    const metrics = {
      'screen': PhotoMetrics(
        photoId: 'screen',
        width: 900,
        height: 1500,
        orientation: PhotoOrientation.portrait,
      ),
      'good-a': PhotoMetrics(
        photoId: 'good-a',
        width: 2200,
        height: 1200,
        orientation: PhotoOrientation.landscape,
      ),
      'good-b': PhotoMetrics(
        photoId: 'good-b',
        width: 1800,
        height: 1500,
        orientation: PhotoOrientation.landscape,
      ),
    };
    final weakHeroCost = service.scorePlan(
      orderedPhotoIds: const ['screen', 'good-a', 'good-b'],
      plan: hero,
      photoMetrics: metrics,
      relevance: {
        'screen': _relevance(score: 18, screenshot: true),
        'good-a': _relevance(score: 88),
        'good-b': _relevance(score: 82),
      },
    );
    final strongHeroCost = service.scorePlan(
      orderedPhotoIds: const ['good-a', 'screen', 'good-b'],
      plan: hero,
      photoMetrics: {
        'good-a': metrics['good-a']!,
        'screen': metrics['screen']!,
        'good-b': metrics['good-b']!,
      },
      relevance: {
        'screen': _relevance(score: 18, screenshot: true),
        'good-a': _relevance(score: 88),
        'good-b': _relevance(score: 82),
      },
    );

    expect(weakHeroCost, greaterThan(strongHeroCost));
  });
}

PhotoRelevanceMetrics _relevance({
  required double score,
  bool screenshot = false,
  bool document = false,
}) {
  return PhotoRelevanceMetrics(
    contextScore: 50,
    chapterCohesionScore: 50,
    naturalPhotoBoost: 0,
    screenshotPenalty: screenshot ? 35 : 0,
    documentPenalty: document ? 35 : 0,
    outlierPenalty: 0,
    finalScore: score,
    isLikelyScreenshot: screenshot,
    isLikelyDocument: document,
    pixelSignals: const PhotoPixelSignals(
      meanSaturation: 0.35,
      brightnessStdDev: 0.2,
      edgeDensity: 0.15,
      flatRegionRatio: 0.2,
      whiteCoverage: 0.08,
      dominantColorShare: 0.2,
    ),
  );
}
