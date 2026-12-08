import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_adaptive_memory_page_validator.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_narrative_layout_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const validator = TravelBookAdaptiveMemoryPageValidator();

  test('accepts a canonical measured no-crop duo page', () {
    final spec = _duoSpec();
    expect(validator.validate(spec, localeTag: 'en'), isEmpty);
  });

  test('rejects an adaptive page whose semantic story title is empty', () {
    final base = _duoSpec();
    final spec = TravelBookPageSpec(
      pageKind: base.pageKind,
      templateId: base.templateId,
      layoutVariant: base.layoutVariant,
      blocks: <TravelBookBlockSpec>[
        for (final block in base.blocks)
          if (block is StoryHeaderBlock)
            const StoryHeaderBlock(
              countryId: 'AL',
              countryName: 'Albania',
              title: '   ',
              locationLabel: 'Tirana · Albania',
            )
          else if (block is TextBlock && block.field == 'title')
            const TextBlock(field: 'title', generatedValue: '   ')
          else
            block,
      ],
    );

    final issues = validator.validate(spec, localeTag: 'en');
    expect(issues, contains('empty_story_header_title'));
    expect(issues, contains('missing_memory_semantic_title'));
  });

  test(
    'hidden continuation still requires a non-empty semantic story identity',
    () {
      const spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryStoryContinuation,
        blocks: <TravelBookBlockSpec>[
          StoryHeaderBlock(title: ' '),
          MemorySurfacePolicyBlock(showMetadata: false),
          TextBlock(
            field: 'note',
            generatedValue: 'Continuation text that is physically valid.',
          ),
        ],
      );

      final issues = validator.validate(spec, localeTag: 'en');
      expect(issues, contains('empty_story_header_title'));
      expect(issues, contains('missing_memory_semantic_title'));
    },
  );

  test(
    'rejects a persisted title override that no longer fits the surface',
    () {
      final base = _duoSpec();
      final hugeTitle = List.filled(
        80,
        'A deliberately oversized editorial heading',
      ).join(' ');
      final spec = _replaceText(base, 'title', hugeTitle);

      expect(
        validator.validate(spec, localeTag: 'en'),
        contains(startsWith('metadata_overflow:')),
      );
    },
  );

  test(
    'single-photo compact validator uses the real narrow side-card budget',
    () {
      final title = _titleThatFitsOpenStoryButNotCompactValidatorContext();
      final compact = _singlePhotoHeroSpec(
        title: title,
        variant: TravelBookLayoutVariant.heroCaptionCompact,
      );
      final openStory = _singlePhotoHeroSpec(
        title: title,
        variant: TravelBookLayoutVariant.heroCaptionStory,
      );

      final compactIssues = validator.validate(compact, localeTag: 'en');
      final storyIssues = validator.validate(openStory, localeTag: 'en');

      expect(
        compactIssues,
        contains('metadata_overflow:heroCaptionCompactMetadata'),
      );
      expect(
        storyIssues,
        isNot(contains('metadata_overflow:heroCaptionStory')),
      );
    },
  );

  test('rejects a persisted narrative override that no longer fits a duo', () {
    final base = _duoSpec();
    final hugeNote = List.filled(
      150,
      'This narrative must continue on another measured page.',
    ).join(' ');
    final spec = _replaceText(base, 'note', hugeNote);

    expect(
      validator.validate(spec, localeTag: 'en'),
      contains('narrative_overflow:duoCaption'),
    );
  });

  test('rejects stale or mutated persisted no-crop geometry', () {
    final base = _duoSpec();
    final oldLayout = base.blocks.whereType<PhotoLayoutBlock>().single;
    final spec = TravelBookPageSpec(
      pageKind: base.pageKind,
      templateId: base.templateId,
      layoutVariant: base.layoutVariant,
      blocks: <TravelBookBlockSpec>[
        for (final block in base.blocks)
          if (block is PhotoLayoutBlock)
            PhotoLayoutBlock(
              solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
              planId: oldLayout.planId,
              stageAspectRatio: oldLayout.stageAspectRatio,
              debugLabel: oldLayout.debugLabel,
              totalCost: oldLayout.totalCost,
              userLocked: oldLayout.userLocked,
              rects: <PhotoLayoutRectSpec>[
                for (var index = 0; index < oldLayout.rects.length; index++)
                  if (index == 0)
                    PhotoLayoutRectSpec(
                      slot: oldLayout.rects[index].slot,
                      left: oldLayout.rects[index].left,
                      top: oldLayout.rects[index].top,
                      width: oldLayout.rects[index].width * 0.8,
                      height: oldLayout.rects[index].height,
                    )
                  else
                    oldLayout.rects[index],
              ],
            )
          else
            block,
      ],
    );

    final issues = validator.validate(spec, localeTag: 'en');
    expect(
      issues.any(
        (issue) =>
            issue.contains('planIdGeometryMismatch') ||
            issue.contains('aspectRatioMismatch'),
      ),
      isTrue,
    );
  });

  test('accepts an intentionally metadata-free photo continuation', () {
    const solver = TravelBookMemoryLayoutSolver();
    final plan = solver.solve(aspectRatios: const <double>[2 / 3]);
    final photo = _photo(0, 'p0', 1200, 1800);
    final spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryHeroCaption,
      layoutVariant: plan.variant,
      blocks: <TravelBookBlockSpec>[
        const StoryHeaderBlock(
          countryId: 'AL',
          countryName: 'Albania',
          title: 'A semantic title retained for identity',
          locationLabel: 'Tirana · Albania',
        ),
        const MemorySurfacePolicyBlock(showMetadata: false),
        photo,
        PhotoLayoutBlock(
          solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
          planId: solver.planIdFor(plan),
          stageAspectRatio: plan.stageAspectRatio,
          debugLabel: plan.debugLabel,
          totalCost: plan.totalCost,
          rects: <PhotoLayoutRectSpec>[
            PhotoLayoutRectSpec(
              slot: 0,
              left: plan.rects.single.left,
              top: plan.rects.single.top,
              width: plan.rects.single.width,
              height: plan.rects.single.height,
            ),
          ],
        ),
      ],
    );

    expect(validator.validate(spec, localeTag: 'en'), isEmpty);
  });

  test('accepts prose continuation with semantic-only StoryHeader metadata', () {
    const note =
        'The next part of the authored story continues without repeating title or location.';
    const spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryContinuation,
      blocks: <TravelBookBlockSpec>[
        StoryHeaderBlock(
          countryId: 'AL',
          countryName: 'Albania',
          title: 'Meclis Parkı',
          locationLabel: 'Tirana · Albania',
        ),
        MemorySurfacePolicyBlock(showMetadata: false),
        TextBlock(field: 'note', generatedValue: note),
      ],
    );

    expect(validator.validate(spec, localeTag: 'en'), isEmpty);
  });

  test('metadata cannot be hidden on a photo-less story opener', () {
    const spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryOpener,
      blocks: <TravelBookBlockSpec>[
        StoryHeaderBlock(title: 'Meclis Parkı'),
        MemorySurfacePolicyBlock(showMetadata: false),
      ],
    );

    expect(
      validator.validate(spec, localeTag: 'en'),
      contains('hidden_metadata_surface_without_photo'),
    );
  });

  test(
    'hidden-metadata policy rejects visible text or step metadata leakage',
    () {
      final base = _duoSpec();
      final spec = TravelBookPageSpec(
        pageKind: base.pageKind,
        templateId: base.templateId,
        layoutVariant: base.layoutVariant,
        blocks: <TravelBookBlockSpec>[
          ...base.blocks,
          const MemorySurfacePolicyBlock(showMetadata: false),
        ],
      );

      final issues = validator.validate(spec, localeTag: 'en');
      expect(issues, contains('hidden_metadata_surface_has_text:title'));
      expect(issues, contains('hidden_metadata_surface_has_step_meta'));
    },
  );

  test('bounded story metadata scale participates in validation', () {
    final scalable = _scalableTitleForBareStory();
    final spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryOpener,
      blocks: <TravelBookBlockSpec>[
        TextBlock(field: 'title', generatedValue: scalable.title),
        StoryHeaderBlock(title: scalable.title),
        MemorySurfacePolicyBlock(metadataScale: scalable.scale),
      ],
    );

    expect(validator.validate(spec, localeTag: 'en'), isEmpty);
  });

  test('rejects unreadable or non-story metadata scale overrides', () {
    final story = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryOpener,
      blocks: const <TravelBookBlockSpec>[
        TextBlock(field: 'title', generatedValue: 'Tirana'),
        StoryHeaderBlock(title: 'Tirana'),
        MemorySurfacePolicyBlock(metadataScale: 0.4),
      ],
    );
    expect(
      validator.validate(story, localeTag: 'en'),
      contains(startsWith('metadata_scale_below_readability_floor:')),
    );

    final duo = _duoSpec();
    final scaledDuo = TravelBookPageSpec(
      pageKind: duo.pageKind,
      templateId: duo.templateId,
      layoutVariant: duo.layoutVariant,
      blocks: <TravelBookBlockSpec>[
        ...duo.blocks,
        const MemorySurfacePolicyBlock(metadataScale: 0.8),
      ],
    );
    expect(
      validator.validate(scaledDuo, localeTag: 'en'),
      contains('metadata_scale_on_non_story_surface'),
    );
  });

  test('continuation can never smuggle a photo into a text-only page', () {
    final photo = _photo(0, 'p0', 1200, 1800);
    final spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryContinuation,
      blocks: <TravelBookBlockSpec>[
        const TextBlock(field: 'title', generatedValue: 'Tirana'),
        const TextBlock(field: 'note', generatedValue: 'Continuation text.'),
        const StoryHeaderBlock(title: 'Tirana'),
        photo,
      ],
    );

    expect(
      validator.validate(spec, localeTag: 'en'),
      contains('continuation_contains_photo'),
    );
  });
}

({String title, double scale}) _scalableTitleForBareStory() {
  const narrative = TravelBookNarrativeLayoutService();
  for (var count = 4; count <= 180; count += 2) {
    final title = List<String>.filled(count, 'Extraordinary').join(' ');
    final context = TravelBookNarrativeContext(title: title);
    final scale = narrative.resolveStoryMetadataScale(
      slot: TravelBookNarrativeSlot.storyTextOnly,
      localeTag: 'en',
      context: context,
    );
    if (scale != null && scale < 1.0) {
      return (title: title, scale: scale);
    }
  }
  throw StateError(
    'Test fixture could not find bounded story metadata scaling.',
  );
}

TravelBookPageSpec _duoSpec() {
  const solver = TravelBookMemoryLayoutSolver();
  const ratios = <double>[2 / 3, 2 / 3];
  final plan = solver.solve(aspectRatios: ratios);
  final photos = <PhotoBlock>[
    _photo(0, 'p0', 1200, 1800),
    _photo(1, 'p1', 1200, 1800),
  ];
  return TravelBookPageSpec(
    pageKind: TravelBookPageKind.memory,
    templateId: TravelBookTemplateId.memoryDuo,
    layoutVariant: plan.variant,
    blocks: <TravelBookBlockSpec>[
      const TextBlock(field: 'title', generatedValue: 'Meclis Parkı'),
      const TextBlock(
        field: 'locationLabel',
        generatedValue: 'Tirana · Albania',
      ),
      const TextBlock(field: 'date', generatedValue: 'Jul 27, 2025'),
      const TextBlock(
        field: 'note',
        generatedValue: 'A short memory that fits beside two portraits.',
      ),
      const StoryHeaderBlock(
        countryId: 'AL',
        countryName: 'Albania',
        title: 'Meclis Parkı',
        locationLabel: 'Tirana · Albania',
      ),
      const StepMetaBlock(dateLabel: 'Jul 27, 2025'),
      ...photos,
      PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        planId: solver.planIdFor(plan),
        stageAspectRatio: plan.stageAspectRatio,
        debugLabel: plan.debugLabel,
        totalCost: plan.totalCost,
        rects: <PhotoLayoutRectSpec>[
          for (var index = 0; index < plan.rects.length; index++)
            PhotoLayoutRectSpec(
              slot: photos[index].slot,
              left: plan.rects[index].left,
              top: plan.rects[index].top,
              width: plan.rects[index].width,
              height: plan.rects[index].height,
            ),
        ],
      ),
    ],
  );
}

TravelBookPageSpec _singlePhotoHeroSpec({
  required String title,
  required TravelBookLayoutVariant variant,
}) {
  const solver = TravelBookMemoryLayoutSolver();
  const ratio = 2 / 3;
  final plan = solver.solve(aspectRatios: const <double>[ratio]);
  final photo = _photo(0, 'hero-p0', 1200, 1800);
  return TravelBookPageSpec(
    pageKind: TravelBookPageKind.memory,
    templateId: TravelBookTemplateId.memoryHeroCaption,
    layoutVariant: variant,
    blocks: <TravelBookBlockSpec>[
      TextBlock(field: 'title', generatedValue: title),
      const TextBlock(
        field: 'locationLabel',
        generatedValue: 'Tirana · Albania',
      ),
      const TextBlock(field: 'date', generatedValue: 'Jul 27, 2025'),
      StoryHeaderBlock(
        countryId: 'AL',
        countryName: 'Albania',
        title: title,
        locationLabel: 'Tirana · Albania',
      ),
      const StepMetaBlock(dateLabel: 'Jul 27, 2025'),
      photo,
      PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        planId: solver.planIdFor(plan),
        stageAspectRatio: plan.stageAspectRatio,
        debugLabel: plan.debugLabel,
        totalCost: plan.totalCost,
        rects: <PhotoLayoutRectSpec>[
          PhotoLayoutRectSpec(
            slot: photo.slot,
            left: plan.rects.single.left,
            top: plan.rects.single.top,
            width: plan.rects.single.width,
            height: plan.rects.single.height,
          ),
        ],
      ),
    ],
  );
}

String _titleThatFitsOpenStoryButNotCompactValidatorContext() {
  const narrative = TravelBookNarrativeLayoutService();
  for (var count = 2; count <= 160; count += 2) {
    final title = List<String>.filled(count, 'Extraordinary').join(' ');
    final context = TravelBookNarrativeContext(
      title: title,
      locationLabel: 'Tirana · Albania',
      dateLabel: 'Jul 27, 2025',
      countryLabel: 'Albania',
      hasCountryLabel: true,
    );
    final openFits = narrative.metadataFits(
      slot: TravelBookNarrativeSlot.heroCaptionStory,
      localeTag: 'en',
      context: context,
    );
    final compactFits = narrative.metadataFits(
      slot: TravelBookNarrativeSlot.heroCaptionCompactMetadata,
      localeTag: 'en',
      context: context,
    );
    if (openFits && !compactFits) return title;
  }
  throw StateError(
    'Test fixture could not find metadata that distinguishes open-story '
    'from the compact side card.',
  );
}

PhotoBlock _photo(int slot, String id, int width, int height) => PhotoBlock(
  slot: slot,
  photoId: id,
  localPath: '/tmp/$id.jpg',
  width: width,
  height: height,
  aspectRatio: width / height,
);

TravelBookPageSpec _replaceText(
  TravelBookPageSpec spec,
  String field,
  String value,
) {
  return TravelBookPageSpec(
    pageKind: spec.pageKind,
    templateId: spec.templateId,
    layoutVariant: spec.layoutVariant,
    blocks: <TravelBookBlockSpec>[
      for (final block in spec.blocks)
        if (block is TextBlock && block.field == field)
          TextBlock(
            field: block.field,
            generatedValue: block.generatedValue,
            userOverride: value,
            source: 'user',
          )
        else
          block,
    ],
  );
}
