import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_generation_models.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_page_rhythm_optimizer.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const solver = _EqualQualityRhythmSolver();
  const optimizer = TravelBookPageRhythmOptimizer(layoutSolver: solver);
  const metrics = <String, PhotoMetrics>{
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

  test('whole-book beam search breaks repeated equal-quality photo rhythm', () {
    final pages = <GeneratedTravelBookPage>[
      for (var index = 0; index < 6; index++) _duoPage(memoryId: 'm$index'),
    ];

    final result = optimizer.optimize(pages: pages, photoMetrics: metrics);

    expect(result.pages, hasLength(pages.length));
    expect(result.adjustedPageCount, greaterThan(0));
    expect(result.trace, hasLength(pages.length));
    final signatures = <String>[
      for (final page in result.pages)
        '${page.spec.layoutVariant?.name}:${_layout(page).debugLabel}',
    ];
    var longestRun = 1;
    var run = 1;
    for (var index = 1; index < signatures.length; index++) {
      if (signatures[index] == signatures[index - 1]) {
        run += 1;
        if (run > longestRun) longestRun = run;
      } else {
        run = 1;
      }
    }
    expect(longestRun, lessThan(3));
  });

  test(
    'locked author layout remains byte-for-byte selected by rhythm pass',
    () {
      final locked = _duoPage(memoryId: 'locked', userLocked: true);
      final result = optimizer.optimize(
        pages: <GeneratedTravelBookPage>[
          _duoPage(memoryId: 'before'),
          locked,
          _duoPage(memoryId: 'after'),
        ],
        photoMetrics: metrics,
      );

      final middle = result.pages[1];
      expect(middle.spec.layoutVariant, locked.spec.layoutVariant);
      expect(_layout(middle).debugLabel, _layout(locked).debugLabel);
      expect(_layout(middle).userLocked, isTrue);
      expect(result.trace[1].userLocked, isTrue);
    },
  );

  test('long-book optimization is deterministic and preserves page count', () {
    final pages = <GeneratedTravelBookPage>[
      for (var index = 0; index < 120; index++)
        _duoPage(memoryId: 'long_$index', userLocked: index % 17 == 0),
    ];

    final first = optimizer.optimize(pages: pages, photoMetrics: metrics);
    final second = optimizer.optimize(pages: pages, photoMetrics: metrics);

    expect(first.pages, hasLength(120));
    expect(first.trace, hasLength(120));
    expect(second.pages, hasLength(120));
    expect(second.trace, hasLength(120));
    expect(first.totalCost, second.totalCost);
    for (var index = 0; index < pages.length; index++) {
      expect(
        '${first.pages[index].spec.layoutVariant?.name}:${_layout(first.pages[index]).debugLabel}',
        '${second.pages[index].spec.layoutVariant?.name}:${_layout(second.pages[index]).debugLabel}',
      );
      if (index % 17 == 0) {
        expect(_layout(first.pages[index]).userLocked, isTrue);
        expect(
          _layout(first.pages[index]).debugLabel,
          _layout(pages[index]).debugLabel,
        );
      }
    }
  });

  test('300+ page rhythm optimization remains deterministic', () {
    final pages = <GeneratedTravelBookPage>[
      for (var index = 0; index < 360; index++)
        _duoPage(memoryId: 'stress_$index', userLocked: index % 29 == 0),
    ];

    final first = optimizer.optimize(pages: pages, photoMetrics: metrics);
    final second = optimizer.optimize(pages: pages, photoMetrics: metrics);

    expect(first.pages, hasLength(360));
    expect(first.trace, hasLength(360));
    expect(second.pages, hasLength(360));
    expect(second.trace, hasLength(360));
    expect(first.totalCost, second.totalCost);
    for (var index = 0; index < pages.length; index++) {
      expect(
        '${first.pages[index].spec.layoutVariant?.name}:${_layout(first.pages[index]).debugLabel}',
        '${second.pages[index].spec.layoutVariant?.name}:${_layout(second.pages[index]).debugLabel}',
      );
      if (index % 29 == 0) {
        expect(_layout(first.pages[index]).userLocked, isTrue);
      }
    }
  });

  test(
    'rhythm rewrite preserves semantic and hidden-metadata policy blocks',
    () {
      final source = _duoPage(memoryId: 'hidden');
      final guarded = GeneratedTravelBookPage(
        memoryId: source.memoryId,
        spec: TravelBookPageSpec(
          pageKind: source.spec.pageKind,
          templateId: source.spec.templateId,
          layoutVariant: source.spec.layoutVariant,
          blocks: <TravelBookBlockSpec>[
            ...source.spec.blocks,
            const StoryHeaderBlock(
              countryId: 'TR',
              countryName: 'Türkiye',
              title: 'Konya',
              locationLabel: 'Alaaddin Tepesi',
            ),
            const MemorySurfacePolicyBlock(showMetadata: false),
          ],
        ),
      );

      final result = optimizer.optimize(
        pages: <GeneratedTravelBookPage>[
          _duoPage(memoryId: 'before'),
          guarded,
          _duoPage(memoryId: 'after'),
        ],
        photoMetrics: metrics,
      );

      final rewritten = result.pages[1].spec;
      expect(
        rewritten.blocks
            .whereType<MemorySurfacePolicyBlock>()
            .single
            .showMetadata,
        isFalse,
      );
      expect(
        rewritten.blocks.whereType<StoryHeaderBlock>().single.title,
        'Konya',
      );
      expect(rewritten.blocks.whereType<StepMetaBlock>(), isEmpty);
      expect(rewritten.blocks.whereType<PhotoLayoutBlock>(), hasLength(1));
    },
  );

  test('narrative page resets dense/hero streak without being rewritten', () {
    final narrative = GeneratedTravelBookPage(
      memoryId: 'story',
      spec: const TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryStoryContinuation,
        blocks: <TravelBookBlockSpec>[
          BackgroundBlock(colorHex: '#FFFFFF'),
          TextBlock(field: 'title', generatedValue: 'Story'),
          TextBlock(field: 'note', generatedValue: 'Narrative breathing page.'),
        ],
      ),
    );
    final pages = <GeneratedTravelBookPage>[
      _duoPage(memoryId: 'm0'),
      _duoPage(memoryId: 'm1'),
      narrative,
      _duoPage(memoryId: 'm2'),
      _duoPage(memoryId: 'm3'),
    ];

    final result = optimizer.optimize(pages: pages, photoMetrics: metrics);

    expect(result.pages[2].spec, narrative.spec);
    expect(result.trace[2].beforeSignature, result.trace[2].afterSignature);
  });
}

GeneratedTravelBookPage _duoPage({
  required String memoryId,
  bool userLocked = false,
}) {
  return GeneratedTravelBookPage(
    memoryId: memoryId,
    spec: TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryDuo,
      layoutVariant: TravelBookLayoutVariant.duoBalanced,
      blocks: <TravelBookBlockSpec>[
        const BackgroundBlock(colorHex: '#FFFFFF'),
        const TextBlock(field: 'title', generatedValue: 'Memory'),
        const PhotoBlock(
          slot: 0,
          photoId: 'a',
          localPath: '/a.jpg',
          width: 1000,
          height: 1500,
          aspectRatio: 2 / 3,
        ),
        const PhotoBlock(
          slot: 1,
          photoId: 'b',
          localPath: '/b.jpg',
          width: 1000,
          height: 1500,
          aspectRatio: 2 / 3,
        ),
        PhotoLayoutBlock(
          stageAspectRatio:
              TravelBookMemoryLayoutSolver.defaultStageAspectRatio,
          debugLabel: 'balanced',
          totalCost: 1,
          userLocked: userLocked,
          rects: const <PhotoLayoutRectSpec>[
            PhotoLayoutRectSpec(
              slot: 0,
              left: 0.10,
              top: 0.15,
              width: 0.22,
              height: 0.48,
            ),
            PhotoLayoutRectSpec(
              slot: 1,
              left: 0.68,
              top: 0.15,
              width: 0.22,
              height: 0.48,
            ),
          ],
        ),
      ],
    ),
  );
}

PhotoLayoutBlock _layout(GeneratedTravelBookPage page) =>
    page.spec.blocks.whereType<PhotoLayoutBlock>().single;

class _EqualQualityRhythmSolver extends TravelBookMemoryLayoutSolver {
  const _EqualQualityRhythmSolver();

  @override
  List<TravelBookPhotoLayoutPlan> candidatePlans({
    required List<double> aspectRatios,
    double stageAspectRatio =
        TravelBookMemoryLayoutSolver.defaultStageAspectRatio,
  }) {
    const rects = <TravelBookNormalizedRect>[
      TravelBookNormalizedRect(
        left: 0.10,
        top: 0.15,
        width: 0.22,
        height: 0.48,
      ),
      TravelBookNormalizedRect(
        left: 0.68,
        top: 0.15,
        width: 0.22,
        height: 0.48,
      ),
    ];
    return const <TravelBookPhotoLayoutPlan>[
      TravelBookPhotoLayoutPlan(
        variant: TravelBookLayoutVariant.duoBalanced,
        stageAspectRatio: TravelBookMemoryLayoutSolver.defaultStageAspectRatio,
        rects: rects,
        usedAreaRatio: 0.8,
        balancePenalty: 0,
        smallPhotoPenalty: 0,
        edgeWastePenalty: 0,
        totalCost: 1,
        debugLabel: 'balanced',
      ),
      TravelBookPhotoLayoutPlan(
        variant: TravelBookLayoutVariant.duoAsymmetric,
        stageAspectRatio: TravelBookMemoryLayoutSolver.defaultStageAspectRatio,
        rects: rects,
        usedAreaRatio: 0.8,
        balancePenalty: 0,
        smallPhotoPenalty: 0,
        edgeWastePenalty: 0,
        totalCost: 1,
        debugLabel: 'asymmetric',
      ),
    ];
  }
}
