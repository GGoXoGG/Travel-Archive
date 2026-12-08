import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_adaptive_memory_composition_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_relevance_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_narrative_layout_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editorial_copy.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const service = TravelBookAdaptiveMemoryCompositionService();

  test('short text plus two portrait photos becomes one adaptive duo page', () {
    final fixture = _fixture(
      note: 'A short story from Tirana that belongs with both portraits.',
      orientations: const [
        PhotoOrientation.portrait,
        PhotoOrientation.portrait,
      ],
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages, hasLength(1));
    final page = result.pages.single.spec;
    expect(page.templateId, TravelBookTemplateId.memoryDuo);
    expect(page.layoutVariant, TravelBookLayoutVariant.duoSideBySide);
    expect(_photoIds(page), const ['photo-0', 'photo-1']);
    expect(_text(page, 'note'), contains('Tirana'));
    expect(_text(page, 'title'), 'Meclis Parkı');
    expect(_text(page, 'locationLabel'), 'Tirana · Albania');
    expect(_text(page, 'date'), 'Jul 27, 2025');
    final storyHeader = page.blocks.whereType<StoryHeaderBlock>().single;
    expect(storyHeader.countryId, 'AL');
    expect(storyHeader.countryName, 'Albania');
    expect(storyHeader.title, 'Meclis Parkı');
    expect(storyHeader.locationLabel, 'Tirana · Albania');
    expect(page.blocks.whereType<StepMetaBlock>(), hasLength(1));
    expect(page.blocks.whereType<BadgeBlock>(), isEmpty);
    final layout = page.blocks.whereType<PhotoLayoutBlock>().single;
    expect(layout.debugLabel, 'duo_side_by_side');
    expect(layout.rects, hasLength(2));
    expect(layout.rects.map((rect) => rect.slot), const [0, 1]);
    for (final rect in layout.rects) {
      final photo = page.blocks.whereType<PhotoBlock>().firstWhere(
        (candidate) => candidate.slot == rect.slot,
      );
      final renderedRatio =
          (rect.width * layout.stageAspectRatio) / rect.height;
      expect(renderedRatio, closeTo(photo.aspectRatio, 1e-7));
    }
  });

  test(
    'long semantic metadata reflows to the resolver-selected readable scale without ellipsis',
    () {
      final scalable = _scalableCompositionTitle(requireBodyCapacity: false);
      final fixture = _fixture(
        note: '',
        orientations: const <PhotoOrientation>[],
        title: scalable.title,
        memoryTitle: scalable.title,
        poiName: null,
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.pages, hasLength(1));
      final spec = result.pages.single.spec;
      expect(spec.templateId, TravelBookTemplateId.memoryStoryOpener);
      expect(_text(spec, 'title'), scalable.title);
      final policy = spec.blocks.whereType<MemorySurfacePolicyBlock>().single;
      expect(policy.showMetadata, isTrue);
      expect(policy.metadataScale, scalable.scale);
      expect(policy.metadataScale, lessThan(1.0));
      expect(
        policy.metadataScale,
        greaterThanOrEqualTo(
          TravelBookNarrativeLayoutService.minimumStoryMetadataScale,
        ),
      );
    },
  );

  test(
    'scaled story pagination preserves every word and one typography budget across continuations',
    () {
      final scalable = _scalableCompositionTitle(requireBodyCapacity: true);
      final note = List<String>.generate(
        180,
        (index) => 'Detail $index remains part of this exact authored memory.',
      ).join(' ');
      final fixture = _fixture(
        note: note,
        orientations: const <PhotoOrientation>[],
        title: scalable.title,
        memoryTitle: scalable.title,
        poiName: null,
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.pages.length, greaterThan(1));
      expect(
        result.pages.map((page) => page.spec.templateId).skip(1),
        everyElement(TravelBookTemplateId.memoryStoryContinuation),
      );
      final scales = <double>{
        for (final page in result.pages)
          page.spec.blocks
              .whereType<MemorySurfacePolicyBlock>()
              .single
              .metadataScale,
      };
      expect(scales, {scalable.scale});
      expect(
        result.pages.first.spec.blocks
            .whereType<MemorySurfacePolicyBlock>()
            .single
            .showMetadata,
        isTrue,
      );
      for (final page in result.pages.skip(1)) {
        final spec = page.spec;
        expect(
          spec.blocks.whereType<MemorySurfacePolicyBlock>().single.showMetadata,
          isFalse,
          reason: 'prose continuations must not repeat visible memory metadata',
        );
        expect(spec.blocks.whereType<StoryHeaderBlock>(), hasLength(1));
        expect(
          spec.blocks.whereType<TextBlock>().where(
            (block) => const <String>{
              'title',
              'locationLabel',
              'date',
            }.contains(block.field),
          ),
          isEmpty,
        );
        expect(spec.blocks.whereType<StepMetaBlock>(), isEmpty);
      }
      final rendered = <String>[
        for (final page in result.pages)
          for (final block in page.spec.blocks.whereType<TextBlock>())
            if (block.field == 'note' && block.displayValue.trim().isNotEmpty)
              block.displayValue.trim(),
      ].join(' ');
      expect(rendered.split(RegExp(r'\s+')), note.split(RegExp(r'\s+')));
    },
  );

  test('author can force short prose onto a dedicated text page', () {
    final fixture = _fixture(
      note: 'This short note would normally fit beside two photos.',
      orientations: const [
        PhotoOrientation.portrait,
        PhotoOrientation.portrait,
      ],
      manualGrouping: true,
      narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages, hasLength(2));
    expect(
      result.pages.first.spec.templateId,
      TravelBookTemplateId.memoryStoryOpener,
    );
    expect(_photoIds(result.pages.first.spec), isEmpty);
    expect(_text(result.pages.first.spec, 'note'), isNotEmpty);
    expect(result.pages.last.spec.templateId, TravelBookTemplateId.memoryDuo);
    expect(_photoIds(result.pages.last.spec), const ['photo-0', 'photo-1']);
    expect(_text(result.pages.last.spec, 'note'), isEmpty);
  });

  test(
    'forced-share long duo prose uses measured prefix plus continuation pages',
    () {
      final note = List.filled(
        50,
        'A deliberately long sentence that cannot fit a duo caption.',
      ).join(' ');
      final fixture = _fixture(
        note: note,
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
        ],
        manualGrouping: true,
        narrativePlacement:
            TravelBookNarrativePlacement.shareWithFirstPhotoPage,
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(
        result.warnings,
        isNot(contains('narrative_share_override_incompatible:memory-1')),
      );
      expect(
        result.pages.first.spec.templateId,
        TravelBookTemplateId.memoryDuo,
      );
      expect(_photoIds(result.pages.first.spec), const ['photo-0', 'photo-1']);
      expect(_text(result.pages.first.spec, 'note'), isNotEmpty);
      expect(
        result.pages
            .skip(1)
            .every(
              (page) =>
                  page.spec.templateId ==
                  TravelBookTemplateId.memoryStoryContinuation,
            ),
        isTrue,
      );
      final rendered = <String>[
        for (final page in result.pages)
          if (_text(page.spec, 'note').isNotEmpty) _text(page.spec, 'note'),
      ].join(' ');
      expect(rendered.split(RegExp(r'\s+')), note.split(RegExp(r'\s+')));
    },
  );

  test('manual two-photo group keeps its boundary and can still carry text', () {
    final fixture = _fixture(
      note:
          'Manual layout text must not push these photos to a trailing gallery.',
      orientations: const [
        PhotoOrientation.portrait,
        PhotoOrientation.portrait,
      ],
      manualGrouping: true,
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages, hasLength(1));
    expect(result.pages.single.spec.templateId, TravelBookTemplateId.memoryDuo);
    expect(_photoIds(result.pages.single.spec), const ['photo-0', 'photo-1']);
    expect(_text(result.pages.single.spec, 'note'), isNotEmpty);
    expect(result.decisions.single.manualGroupingPreserved, isTrue);
  });

  test(
    'four photos plus text uses compatible split and renders every photo once',
    () {
      final fixture = _fixture(
        note:
            'A compact story that should share its first page with compatible photos.',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
        ],
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.pages.length, 2);
      expect(
        result.pages.first.spec.templateId,
        TravelBookTemplateId.memoryDuo,
      );
      expect(_text(result.pages.first.spec, 'note'), isNotEmpty);
      final all = result.pages.expand((page) => _photoIds(page.spec)).toList();
      expect(all, const ['photo-0', 'photo-1', 'photo-2', 'photo-3']);
      expect(all.toSet().length, 4);
    },
  );

  test(
    'long narrative preserves all words and never reserves an empty photo slot',
    () {
      final note = List.generate(
        85,
        (index) => 'Memory sentence $index describes one part of the day.',
      ).join(' ');
      final fixture = _fixture(
        note: note,
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.landscape,
        ],
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.pages.length, greaterThanOrEqualTo(3));
      final notes = <String>[
        for (final page in result.pages)
          if (_text(page.spec, 'note').isNotEmpty) _text(page.spec, 'note'),
      ];
      expect(notes.join(' ').split(RegExp(r'\s+')), note.split(RegExp(r'\s+')));
      final all = result.pages.expand((page) => _photoIds(page.spec)).toList();
      expect(all.toSet(), {'photo-0', 'photo-1'});
      for (final page in result.pages) {
        for (final photo in page.spec.blocks.whereType<PhotoBlock>()) {
          expect(photo.localPath, isNotEmpty);
        }
        for (final grid in page.spec.blocks.whereType<PhotoGridBlock>()) {
          for (final photo in grid.photos) {
            expect(photo.localPath, isNotEmpty);
          }
        }
      }
    },
  );

  test(
    'manual duo with long prose keeps authored pair and continues text losslessly',
    () {
      final note = List.generate(
        70,
        (index) => 'Long manual sentence $index belongs to the narrative.',
      ).join(' ');
      final fixture = _fixture(
        note: note,
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
        ],
        manualGrouping: true,
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.pages.length, greaterThanOrEqualTo(2));
      expect(
        result.pages.first.spec.templateId,
        TravelBookTemplateId.memoryDuo,
      );
      expect(_photoIds(result.pages.first.spec), const ['photo-0', 'photo-1']);
      expect(_text(result.pages.first.spec, 'note'), isNotEmpty);
      final rendered = <String>[
        for (final page in result.pages)
          if (_text(page.spec, 'note').isNotEmpty) _text(page.spec, 'note'),
      ].join(' ');
      expect(rendered.split(RegExp(r'\s+')), note.split(RegExp(r'\s+')));
      expect(
        result.decisions.single.resolvedPhotoGroups,
        contains(equals(const ['photo-0', 'photo-1'])),
      );
    },
  );

  test('long single-photo narrative uses story opener plus continuations', () {
    final note = List.generate(
      55,
      (index) => 'Landscape detail $index should remain readable in the book.',
    ).join(' ');
    final fixture = _fixture(
      note: note,
      orientations: const [PhotoOrientation.landscape],
      manualGrouping: true,
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages.length, greaterThanOrEqualTo(2));
    expect(
      result.pages.first.spec.templateId,
      TravelBookTemplateId.memoryStoryOpener,
    );
    expect(_photoIds(result.pages.first.spec), const ['photo-0']);
    expect(_text(result.pages.first.spec, 'note'), isNotEmpty);
    expect(
      result.pages
          .skip(1)
          .every(
            (page) =>
                page.spec.templateId ==
                TravelBookTemplateId.memoryStoryContinuation,
          ),
      isTrue,
    );
    final rendered = <String>[
      for (final page in result.pages)
        if (_text(page.spec, 'note').isNotEmpty) _text(page.spec, 'note'),
    ].join(' ');
    expect(rendered.split(RegExp(r'\s+')), note.split(RegExp(r'\s+')));
  });

  test('automatic single-photo text uses the story opener surface', () {
    final fixture = _fixture(
      note:
          'A short landscape story stays with its photo without forcing a narrow side slot.',
      orientations: const [PhotoOrientation.landscape],
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages, hasLength(1));
    expect(
      result.pages.single.spec.templateId,
      TravelBookTemplateId.memoryStoryOpener,
    );
    expect(_photoIds(result.pages.single.spec), const ['photo-0']);
    expect(_text(result.pages.single.spec, 'note'), isNotEmpty);
  });

  test('ordinary single-photo paragraph stays on its measured story page', () {
    const note =
        'Paris felt impossibly calm right before sunset. We walked up from '
        'the Seine, found a clear view near Pont Alexandre III, and waited '
        'until the tower lights came on. It was classic, crowded, and still '
        'somehow personal.';
    final fixture = _fixture(
      note: note,
      orientations: const [PhotoOrientation.landscape],
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages, hasLength(1));
    expect(
      result.pages.first.spec.templateId,
      TravelBookTemplateId.memoryStoryOpener,
    );
    expect(_photoIds(result.pages.first.spec), const ['photo-0']);
    expect(_text(result.pages.first.spec, 'note'), note);
  });

  test('story opener absorbs a small tail without creating a widow page', () {
    const paragraph =
        'Paris felt impossibly calm right before sunset. We walked up from '
        'the Seine, found a clear view near Pont Alexandre III, and waited '
        'until the tower lights came on. It was classic, crowded, and still '
        'somehow personal.';
    const note = '$paragraph One last quiet moment stayed with us.';
    final fixture = _fixture(
      note: note,
      orientations: const [PhotoOrientation.landscape],
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages, hasLength(1));
    expect(
      result.pages.first.spec.templateId,
      TravelBookTemplateId.memoryStoryOpener,
    );
    expect(_photoIds(result.pages.first.spec), const ['photo-0']);
    expect(
      result.pages.any(
        (page) =>
            page.spec.templateId ==
            TravelBookTemplateId.memoryStoryContinuation,
      ),
      isFalse,
    );
    expect(_text(result.pages.first.spec, 'note'), note);
  });

  test('single-photo card layout keeps short story beside the photo', () {
    const note =
        'A short story remains in the compact card chosen by the user.';
    final fixture = _fixture(
      note: note,
      orientations: const [PhotoOrientation.landscape],
      manualGrouping: true,
      layoutVariantOverride: TravelBookLayoutVariant.singlePhotoCard,
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages, hasLength(1));
    expect(
      result.pages.single.spec.templateId,
      TravelBookTemplateId.memoryHeroCaption,
    );
    expect(
      result.pages.single.spec.layoutVariant,
      TravelBookLayoutVariant.heroCaptionCompact,
    );
    expect(_photoIds(result.pages.single.spec), const ['photo-0']);
    expect(_text(result.pages.single.spec, 'note'), note);
  });

  test('single-photo story layout remains available without story text', () {
    final fixture = _fixture(
      note: '',
      orientations: const [PhotoOrientation.landscape],
      manualGrouping: true,
      layoutVariantOverride: TravelBookLayoutVariant.singlePhotoStory,
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages, hasLength(1));
    expect(
      result.pages.single.spec.templateId,
      TravelBookTemplateId.memoryStoryOpener,
    );
    expect(_photoIds(result.pages.single.spec), const ['photo-0']);
    expect(_text(result.pages.single.spec, 'note'), isEmpty);
  });

  test('single portrait plus text keeps the portrait-friendly story opener', () {
    final fixture = _fixture(
      note:
          'Portrait content belongs beside the narrative rather than inside a landscape hero slot.',
      orientations: const [PhotoOrientation.portrait],
    );
    final result = service.compose(
      localeTag: 'en',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(result.pages, hasLength(1));
    expect(
      result.pages.single.spec.templateId,
      TravelBookTemplateId.memoryStoryOpener,
    );
    expect(_photoIds(result.pages.single.spec), const ['photo-0']);
  });

  test(
    'manual empty grouping is authoritative and never resurrects photos',
    () {
      final fixture = _fixture(
        note: 'The author intentionally removed every photo from this memory.',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.landscape,
        ],
        manualGrouping: true,
        forceEmptyGroups: true,
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.decisions.single.photoCount, 0);
      expect(result.pages.expand((page) => _photoIds(page.spec)), isEmpty);
      expect(
        result.pages.first.spec.templateId,
        TravelBookTemplateId.memoryStoryOpener,
      );
    },
  );

  test(
    'automatic curation moves a screenshot-like image away from lead position',
    () {
      const screenshot = PhotoPixelSignals(
        meanSaturation: 0.03,
        brightnessStdDev: 0.025,
        edgeDensity: 0.035,
        flatRegionRatio: 0.91,
        whiteCoverage: 0.82,
        dominantColorShare: 0.72,
      );
      const natural = PhotoPixelSignals(
        meanSaturation: 0.42,
        brightnessStdDev: 0.24,
        edgeDensity: 0.17,
        flatRegionRatio: 0.18,
        whiteCoverage: 0.04,
        dominantColorShare: 0.14,
      );
      final fixture = _fixture(
        note: '',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.landscape,
        ],
        signalOverrides: const [screenshot, natural],
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(_photoIds(result.pages.single.spec).first, 'photo-1');
    },
  );

  test(
    'manual grouping preserves a screenshot lead because author intent wins',
    () {
      const screenshot = PhotoPixelSignals(
        meanSaturation: 0.03,
        brightnessStdDev: 0.025,
        edgeDensity: 0.035,
        flatRegionRatio: 0.91,
        whiteCoverage: 0.82,
        dominantColorShare: 0.72,
      );
      const natural = PhotoPixelSignals(
        meanSaturation: 0.42,
        brightnessStdDev: 0.24,
        edgeDensity: 0.17,
        flatRegionRatio: 0.18,
        whiteCoverage: 0.04,
        dominantColorShare: 0.14,
      );
      final fixture = _fixture(
        note: '',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
        ],
        manualGrouping: true,
        signalOverrides: const [screenshot, natural],
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(_photoIds(result.pages.single.spec), const ['photo-0', 'photo-1']);
    },
  );

  test(
    'automatic curation avoids a very low-resolution lead when a strong alternative exists',
    () {
      final fixture = _fixture(
        note: '',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
        ],
        dimensionOverrides: const [
          (width: 420, height: 700),
          (width: 1800, height: 3000),
        ],
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(_photoIds(result.pages.single.spec).first, 'photo-1');
      expect(
        result.warnings,
        contains('low_resolution_media:memory-1:photo-0'),
      );
    },
  );

  test(
    'manual compatible layout override survives composition and rhythm pass',
    () {
      final fixture = _fixture(
        note: '',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
        ],
        manualGrouping: true,
        layoutVariantOverride: TravelBookLayoutVariant.duoAsymmetric,
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      final page = result.pages.single.spec;
      expect(page.layoutVariant, TravelBookLayoutVariant.duoAsymmetric);
      final layout = page.blocks.whereType<PhotoLayoutBlock>().single;
      expect(layout.userLocked, isTrue);
      expect(layout.debugLabel, 'duo_asymmetric');
      expect(
        result.warnings.where(
          (warning) => warning.contains('manual_layout_override_incompatible'),
        ),
        isEmpty,
      );
    },
  );

  test(
    'direct composition fails closed when unnormalized hero intent has no dominant layout',
    () {
      final fixture = _fixture(
        note: '',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
        ],
        manualGrouping: true,
        layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
        heroPhotoIdOverride: 'photo-1',
      );
      expect(
        () => service.compose(
          localeTag: 'en',
          editorState: fixture.state,
          theme: modernMagazineTheme,
          memories: [fixture.memory],
          photosByMemory: fixture.photosByMemory,
          photoMetrics: fixture.metrics,
          pixelSignalsByPhotoId: fixture.signals,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message.toString(),
            'message',
            contains('requested hero photo'),
          ),
        ),
      );
    },
  );

  test(
    'manual exact layout plan survives composition and whole-book rhythm',
    () {
      const solver = TravelBookMemoryLayoutSolver();
      final exactPlan = solver
          .editorCompatiblePlans(aspectRatios: const <double>[9 / 16, 9 / 16])
          .firstWhere(
            (plan) => plan.variant == TravelBookLayoutVariant.duoAsymmetric,
          );
      final fixture = _fixture(
        note: '',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
        ],
        manualGrouping: true,
        layoutVariantOverride: TravelBookLayoutVariant.duoAsymmetric,
        layoutPlanIdOverride: solver.planIdFor(exactPlan),
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      final page = result.pages.single.spec;
      final layout = page.blocks.whereType<PhotoLayoutBlock>().single;
      expect(page.layoutVariant, TravelBookLayoutVariant.duoAsymmetric);
      expect(layout.debugLabel, 'duo_asymmetric');
      expect(layout.userLocked, isTrue);
      expect(result.rhythmTrace, isNotEmpty);
      expect(result.rhythmTrace.single.userLocked, isTrue);
    },
  );

  test('generic memory title keeps POI city and country context visible', () {
    final fixture = _fixture(
      note: '',
      orientations: const [],
      title: 'First Morning',
      memoryTitle: 'First Morning',
      poiName: 'Hagia Sophia',
      placeName: 'Istanbul',
      countryName: 'Türkiye',
    );
    final result = service.compose(
      localeTag: 'tr',
      editorState: fixture.state,
      theme: modernMagazineTheme,
      memories: [fixture.memory],
      photosByMemory: fixture.photosByMemory,
      photoMetrics: fixture.metrics,
      pixelSignalsByPhotoId: fixture.signals,
    );

    expect(_text(result.pages.single.spec, 'title'), 'First Morning');
    expect(
      _text(result.pages.single.spec, 'locationLabel'),
      'Hagia Sophia · Istanbul · Türkiye',
    );
  });

  test(
    'empty generic title falls back to localized editorial memory label',
    () {
      final fixture = _fixture(
        note: '',
        orientations: const [],
        title: 'Memory',
        memoryTitle: null,
        poiName: null,
        placeName: null,
        countryName: 'Türkiye',
      );
      final result = service.compose(
        localeTag: 'tr',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(_text(result.pages.single.spec, 'title'), 'Anı');
      expect(_text(result.pages.single.spec, 'date'), 'Jul 27, 2025');
    },
  );

  test(
    'manual three-photo group with prose stays intact but prose moves to narrative opener',
    () {
      final fixture = _fixture(
        note:
            'Three selected photos should remain together while the written story receives its own readable surface.',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.landscape,
          PhotoOrientation.portrait,
        ],
        manualGrouping: true,
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.pages, hasLength(2));
      expect(
        result.pages.first.spec.templateId,
        TravelBookTemplateId.memoryStoryOpener,
      );
      expect(_photoIds(result.pages.first.spec), isEmpty);
      expect(_text(result.pages.first.spec, 'note'), isNotEmpty);
      expect(
        result.pages.last.spec.templateId,
        TravelBookTemplateId.memoryTrio,
      );
      expect(_photoIds(result.pages.last.spec), const [
        'photo-0',
        'photo-1',
        'photo-2',
      ]);
      expect(_text(result.pages.last.spec, 'note'), isEmpty);
      expect(result.decisions.single.manualGroupingPreserved, isTrue);
    },
  );

  test(
    'forced share on a three-photo group fails closed and reports incompatibility',
    () {
      final fixture = _fixture(
        note: 'The requested composition is too photo-dense for prose.',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.landscape,
          PhotoOrientation.portrait,
        ],
        manualGrouping: true,
        narrativePlacement:
            TravelBookNarrativePlacement.shareWithFirstPhotoPage,
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(
        result.warnings,
        contains('narrative_share_override_incompatible:memory-1'),
      );
      expect(
        result.pages.first.spec.templateId,
        TravelBookTemplateId.memoryStoryOpener,
      );
      expect(_photoIds(result.pages.first.spec), isEmpty);
      expect(
        result.pages.last.spec.templateId,
        TravelBookTemplateId.memoryTrio,
      );
      expect(_text(result.pages.last.spec, 'note'), isEmpty);
    },
  );

  test(
    'metadata is not repeated on photo continuations after a story page',
    () {
      final fixture = _fixture(
        note:
            'Bu anının kısa hikâyesi ilk sayfada fotoğrafla birlikte yer alır.',
        orientations: const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
        ],
        manualGrouping: true,
      );
      final step = fixture.state.steps.single.copyWith(
        pageGroups: const <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(
            id: 'first',
            photoIds: <String>['photo-0', 'photo-1'],
          ),
          TravelBookPhotoPageGroup(
            id: 'second',
            photoIds: <String>['photo-2', 'photo-3'],
          ),
        ],
        photoGroupingIsManual: true,
        narrativePlacement:
            TravelBookNarrativePlacement.shareWithFirstPhotoPage,
      );
      final state = fixture.state.copyWith(
        steps: <TravelBookEditorStepState>[step],
      );

      final result = service.compose(
        localeTag: 'tr',
        editorState: state,
        theme: modernMagazineTheme,
        memories: <SourceMemory>[fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.pages.length, greaterThanOrEqualTo(2));
      final continuation = result.pages.last.spec;
      expect(
        _photoIds(continuation),
        containsAll(const ['photo-2', 'photo-3']),
      );
      expect(
        continuation.blocks
            .whereType<MemorySurfacePolicyBlock>()
            .single
            .showMetadata,
        isFalse,
      );
      expect(continuation.blocks.whereType<TextBlock>(), isEmpty);
      expect(continuation.blocks.whereType<StepMetaBlock>(), isEmpty);
    },
  );

  test(
    'single-photo metadata that only fits the open-story width reflows before compact side-card rendering',
    () {
      final title = _titleThatFitsOpenStoryButNotCompact();
      final fixture = _fixture(
        note: '',
        orientations: const [PhotoOrientation.landscape],
        title: title,
        memoryTitle: title,
        poiName: null,
        placeName: 'Historic Waterfront',
        countryName: 'Türkiye',
      );
      final result = service.compose(
        localeTag: 'en',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.pages, hasLength(2));
      expect(
        result.pages.first.spec.templateId,
        TravelBookTemplateId.memoryStoryOpener,
      );
      expect(result.warnings, contains('metadata_reflowed_to_story:memory-1'));
      final photoPage = result.pages.last.spec;
      expect(photoPage.templateId, TravelBookTemplateId.memoryHeroCaption);
      expect(
        photoPage.layoutVariant,
        TravelBookLayoutVariant.heroCaptionCompact,
      );
      expect(_photoIds(photoPage), const ['photo-0']);
      expect(
        photoPage.blocks
            .whereType<MemorySurfacePolicyBlock>()
            .single
            .showMetadata,
        isFalse,
      );
    },
  );

  test(
    'overflowing localized metadata reflows once and following photo surface is intentionally metadata-free',
    () {
      final veryLongTitle = List<String>.filled(
        4,
        'Uluslararası Çok Uzun Hatıra Başlığı',
      ).join(' ');
      final veryLongPlace = List<String>.filled(
        4,
        'Tarihî Merkez Bölgesi',
      ).join(' ');
      final fixture = _fixture(
        note: '',
        orientations: const [PhotoOrientation.portrait],
        title: veryLongTitle,
        memoryTitle: veryLongTitle,
        poiName: null,
        placeName: veryLongPlace,
        countryName: 'Türkiye',
      );
      final result = service.compose(
        localeTag: 'tr',
        editorState: fixture.state,
        theme: modernMagazineTheme,
        memories: [fixture.memory],
        photosByMemory: fixture.photosByMemory,
        photoMetrics: fixture.metrics,
        pixelSignalsByPhotoId: fixture.signals,
      );

      expect(result.pages, hasLength(2));
      expect(
        result.pages.first.spec.templateId,
        TravelBookTemplateId.memoryStoryOpener,
      );
      expect(_photoIds(result.pages.first.spec), isEmpty);
      expect(result.warnings, contains('metadata_reflowed_to_story:memory-1'));

      final photoPage = result.pages.last.spec;
      expect(photoPage.templateId, TravelBookTemplateId.memoryHeroCaption);
      expect(_photoIds(photoPage), const ['photo-0']);
      expect(
        photoPage.blocks
            .whereType<MemorySurfacePolicyBlock>()
            .single
            .showMetadata,
        isFalse,
      );
      expect(photoPage.blocks.whereType<TextBlock>(), isEmpty);
      expect(photoPage.blocks.whereType<StepMetaBlock>(), isEmpty);
      // StoryHeader remains for semantic identity/diagnostics even though the
      // visible caption is suppressed on this photo-led continuation.
      expect(photoPage.blocks.whereType<StoryHeaderBlock>(), hasLength(1));
    },
  );
}

String _titleThatFitsOpenStoryButNotCompact() {
  const layout = TravelBookNarrativeLayoutService();
  for (var words = 4; words <= 40; words++) {
    final title = List<String>.filled(words, 'Heritage').join(' ');
    final context = TravelBookNarrativeContext(title: title);
    if (layout.metadataFits(
          slot: TravelBookNarrativeSlot.heroCaptionStory,
          localeTag: 'en',
          context: context,
        ) &&
        !layout.metadataFits(
          slot: TravelBookNarrativeSlot.heroCaptionCompactMetadata,
          localeTag: 'en',
          context: context,
        )) {
      return title;
    }
  }
  throw StateError(
    'Could not build a differential compact-caption metadata fixture.',
  );
}

class _Fixture {
  final TravelBookEditorState state;
  final SourceMemory memory;
  final Map<String, List<SourcePhoto>> photosByMemory;
  final Map<String, PhotoMetrics> metrics;
  final Map<String, PhotoPixelSignals> signals;

  const _Fixture({
    required this.state,
    required this.memory,
    required this.photosByMemory,
    required this.metrics,
    required this.signals,
  });
}

_Fixture _fixture({
  required String note,
  required List<PhotoOrientation> orientations,
  bool manualGrouping = false,
  bool forceEmptyGroups = false,
  TravelBookNarrativePlacement narrativePlacement =
      TravelBookNarrativePlacement.automatic,
  TravelBookLayoutVariant? layoutVariantOverride,
  String? layoutPlanIdOverride,
  String? heroPhotoIdOverride,
  List<({int width, int height})>? dimensionOverrides,
  List<PhotoPixelSignals>? signalOverrides,
  String title = 'Meclis Parkı',
  String? memoryTitle = 'Meclis Parkı',
  String? poiName = 'Meclis Parkı',
  String? placeName = 'Tirana',
  String? countryName = 'Albania',
}) {
  const memoryId = 'memory-1';
  final date = DateTime.utc(2025, 7, 27);
  final ids = List.generate(orientations.length, (index) => 'photo-$index');
  final photos = <SourcePhoto>[
    for (var index = 0; index < ids.length; index++)
      SourcePhoto(
        id: ids[index],
        memoryId: memoryId,
        localPath: '/virtual/${ids[index]}.jpg',
        thumbnailPath: '/virtual/${ids[index]}-thumb.jpg',
        createdAt: date.add(Duration(minutes: index)),
      ),
  ];
  final metrics = <String, PhotoMetrics>{
    for (var index = 0; index < ids.length; index++)
      ids[index]: PhotoMetrics(
        photoId: ids[index],
        width: dimensionOverrides != null
            ? dimensionOverrides[index].width
            : (orientations[index] == PhotoOrientation.portrait ? 900 : 1600),
        height: dimensionOverrides != null
            ? dimensionOverrides[index].height
            : (orientations[index] == PhotoOrientation.portrait ? 1600 : 1000),
        orientation: orientations[index],
        dominantColorHex: '#887766',
      ),
  };
  const signal = PhotoPixelSignals(
    meanSaturation: 0.35,
    brightnessStdDev: 0.22,
    edgeDensity: 0.18,
    flatRegionRatio: 0.2,
    whiteCoverage: 0.08,
    dominantColorShare: 0.2,
  );
  final groups = orientations.isEmpty || forceEmptyGroups
      ? const <TravelBookPhotoPageGroup>[]
      : <TravelBookPhotoPageGroup>[
          TravelBookPhotoPageGroup(
            id: 'group-1',
            photoIds: ids,
            layoutVariantOverride: layoutVariantOverride,
            layoutPlanIdOverride: layoutPlanIdOverride,
            heroPhotoIdOverride: heroPhotoIdOverride,
          ),
        ];
  final memory = SourceMemory(
    id: memoryId,
    title: memoryTitle,
    note: note,
    rating: 4,
    date: date,
    poiName: poiName,
    poiLat: 41.3275,
    poiLon: 19.8187,
    placeId: placeName == null ? null : 'tirana',
    placeName: placeName,
    countryId: 'AL',
    countryName: countryName,
  );
  final state = TravelBookEditorState(
    cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2025'),
    titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
    settings: const TravelBookBookSettings(),
    steps: [
      TravelBookEditorStepState(
        memoryId: memoryId,
        title: title,
        countryId: 'AL',
        countryName: countryName,
        placeName: placeName,
        poiName: poiName,
        locationLabel: placeName,
        note: note,
        rating: 4,
        dateLabel: 'Jul 27, 2025',
        tripDayNumber: 1,
        allPhotoIds: ids,
        pageGroups: groups,
        photoGroupingIsManual: manualGrouping,
        narrativePlacement: narrativePlacement,
      ),
    ],
  );
  return _Fixture(
    state: state,
    memory: memory,
    photosByMemory: {memoryId: photos},
    metrics: metrics,
    signals: {
      for (var index = 0; index < ids.length; index++)
        ids[index]: signalOverrides == null ? signal : signalOverrides[index],
    },
  );
}

({String title, double scale}) _scalableCompositionTitle({
  required bool requireBodyCapacity,
}) {
  const narrative = TravelBookNarrativeLayoutService();
  final copy = TravelBookEditorialCopy.forLocale('en');
  for (var count = 4; count <= 160; count += 2) {
    final title = List<String>.filled(count, 'Extraordinary').join(' ');
    final context = TravelBookNarrativeContext(
      title: title,
      locationLabel: 'Tirana · Albania',
      dateLabel: 'Jul 27, 2025',
      countryLabel: 'Albania',
      hasCountryLabel: true,
      hasSupplementalMetadata: true,
      tripDayLabel: copy.tripDayLabel(1),
      rating: 4,
    );
    final scale = narrative.resolveStoryMetadataScale(
      slot: TravelBookNarrativeSlot.storyTextOnly,
      localeTag: 'en',
      context: context,
      requireBodyCapacity: requireBodyCapacity,
    );
    if (scale != null && scale < 1.0) {
      return (title: title, scale: scale);
    }
  }
  throw StateError(
    'Test fixture could not find metadata that requires bounded story scaling.',
  );
}

List<String> _photoIds(TravelBookPageSpec spec) {
  final ids = <String>[];
  for (final block in spec.blocks) {
    if (block is PhotoBlock) ids.add(block.photoId);
    if (block is PhotoGridBlock) {
      ids.addAll(block.photos.map((photo) => photo.photoId));
    }
  }
  return ids;
}

String _text(TravelBookPageSpec spec, String field) {
  for (final block in spec.blocks.whereType<TextBlock>()) {
    if (block.field == field) return block.displayValue;
  }
  return '';
}
