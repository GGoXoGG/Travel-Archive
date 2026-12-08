import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editor_state_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_composition_options_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_narrative_layout_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const service = TravelBookMemoryCompositionOptionsService();

  test('one-photo story recommends the globally best one-page composition', () {
    final step = _step(
      note: 'Akşamüstü birlikte sofraya oturduk.',
      ids: const ['p1'],
    );
    final options = service.compatibleOptions(
      step: step,
      photoMetrics: _metrics,
      localeTag: 'tr-TR',
    );

    expect(options, isNotEmpty);
    expect(options.first.pageCount, 1);
    expect(
      options.first.narrativePlacement,
      TravelBookNarrativePlacement.shareWithFirstPhotoPage,
    );
    expect(
      options.first.score,
      options.map((option) => option.score).reduce((a, b) => a < b ? a : b),
    );
    expect(options.any((option) => option.pageCount > 1), isTrue);
    expect(
      travelBookActiveMemoryCompositionOptionId(step: step, options: options),
      options.first.id,
    );
  });

  test('active composition resolves independently from recommendation', () {
    final step = _step(note: 'Kısa not.', ids: const ['p1']).copyWith(
      narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
    );
    const photoPage = TravelBookMemoryCompositionPageOption(
      role: TravelBookMemoryCompositionPageRole.photosOnly,
      photoIds: ['p1'],
      slotPhotoIds: ['p1'],
    );
    const options = <TravelBookMemoryCompositionOption>[
      TravelBookMemoryCompositionOption(
        id: 'recommended',
        memoryId: 'm1',
        sourcePhotoIds: ['p1'],
        sourceRevision: 'r',
        mediaGeometryRevision: 'g',
        pages: [photoPage],
        narrativePlacement:
            TravelBookNarrativePlacement.shareWithFirstPhotoPage,
        score: 1,
        preservesCurrentGrouping: true,
      ),
      TravelBookMemoryCompositionOption(
        id: 'active',
        memoryId: 'm1',
        sourcePhotoIds: ['p1'],
        sourceRevision: 'r',
        mediaGeometryRevision: 'g',
        pages: [photoPage],
        narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
        score: 2,
        preservesCurrentGrouping: true,
      ),
    ];

    expect(
      travelBookActiveMemoryCompositionOptionId(step: step, options: options),
      'active',
    );
  });

  test('two photos expose and persist an exact one plus one split', () {
    final step = _step(note: '', ids: const ['p1', 'p2']);
    final state = _state(step);
    final options = service.compatibleOptions(
      step: step,
      photoMetrics: _metrics,
      localeTag: 'tr-TR',
    );
    final split = options.firstWhere(
      (option) =>
          option.photoPages.map((page) => page.photoIds.length).join('+') ==
          '1+1',
    );

    final updated = const TravelBookEditorStateService().applyMemoryComposition(
      state,
      memoryId: 'm1',
      option: split,
      photoMetrics: _metrics,
      localeTag: 'tr-TR',
    );

    expect(split.pageCount, 2);
    expect(
      updated.steps.single.pageGroups.map((group) => group.photoIds.length),
      orderedEquals(const [1, 1]),
    );
    expect(updated.steps.single.photoGroupingIsManual, isTrue);
  });

  test(
    'four-photo short story exposes one/two-photo narrative splits but never three-photo prose',
    () {
      final step = _step(
        note: 'Akşamüstü meydana vardık. Işık çok güzeldi.',
        ids: const ['p1', 'p2', 'p3', 'p4'],
      );
      final options = service.compatibleOptions(
        step: step,
        photoMetrics: _metrics,
        localeTag: 'tr-TR',
      );

      final signatures = options
          .where(
            (option) =>
                option.narrativePlacement ==
                TravelBookNarrativePlacement.shareWithFirstPhotoPage,
          )
          .map(
            (option) =>
                option.photoPages.map((page) => page.photoIds.length).join('+'),
          )
          .toSet();

      expect(signatures, contains('1+3'));
      expect(signatures, contains('2+2'));
      expect(signatures, isNot(contains('3+1')));
      expect(
        options.any(
          (option) =>
              option.narrativePlacement ==
              TravelBookNarrativePlacement.separateTextPage,
        ),
        isTrue,
      );
    },
  );

  test('long prose keeps one/two-photo choices by adding continuation pages', () {
    final step = _step(
      note: List.filled(
        35,
        'Bu bölüm yolculuğun ayrıntılarını, karşılaşmaları ve uzun gözlemleri anlatıyor.',
      ).join(' '),
      ids: const ['p1', 'p2', 'p3', 'p4'],
    );
    final options = service.compatibleOptions(
      step: step,
      photoMetrics: _metrics,
      localeTag: 'tr-TR',
    );

    final shared = options
        .where(
          (option) =>
              option.narrativePlacement ==
              TravelBookNarrativePlacement.shareWithFirstPhotoPage,
        )
        .toList(growable: false);
    final sharedCounts = shared
        .map((option) => option.firstNarrativePhotoCount)
        .toSet();

    expect(sharedCounts, containsAll(const [1, 2]));
    expect(sharedCounts, isNot(contains(3)));
    for (final count in const [1, 2]) {
      expect(
        shared
            .where((option) => option.firstNarrativePhotoCount == count)
            .any(
              (option) => option.pages.any(
                (page) =>
                    page.role ==
                    TravelBookMemoryCompositionPageRole.narrativeContinuation,
              ),
            ),
        isTrue,
        reason: 'long prose choice with $count photo(s) must continue safely',
      );
    }
  });

  test(
    'every advertised multi-photo page carries an exact no-crop plan id',
    () {
      final options = service.compatibleOptions(
        step: _step(note: 'Kısa not.', ids: const ['p1', 'p2', 'p3', 'p4']),
        photoMetrics: _metrics,
        localeTag: 'tr-TR',
      );

      for (final option in options) {
        for (final page in option.photoPages) {
          if (page.photoIds.length >= 2) {
            expect(page.layoutPlanId, isNotNull, reason: option.id);
            expect(page.layoutVariant, isNotNull, reason: option.id);
          }
        }
      }
    },
  );

  test(
    'editor persists whole-memory composition intent instead of UI-only grouping',
    () {
      final step = _step(
        note: 'Kısa not.',
        ids: const ['p1', 'p2', 'p3', 'p4'],
      );
      final state = _state(step);
      final options = const TravelBookEditorStateService()
          .compatibleMemoryCompositions(
            state,
            memoryId: 'm1',
            photoMetrics: _metrics,
            localeTag: 'tr-TR',
          );
      final selected = options.firstWhere(
        (option) =>
            option.narrativePlacement ==
                TravelBookNarrativePlacement.shareWithFirstPhotoPage &&
            option.photoPages.map((page) => page.photoIds.length).join('+') ==
                '2+2',
      );

      final updated = const TravelBookEditorStateService()
          .applyMemoryComposition(
            state,
            memoryId: 'm1',
            option: selected,
            photoMetrics: _metrics,
            localeTag: 'tr-TR',
          );
      final updatedStep = updated.steps.single;

      expect(updated.version, travelBookEditorStateCurrentVersion);
      expect(updatedStep.photoGroupingIsManual, isTrue);
      expect(
        updatedStep.narrativePlacement,
        TravelBookNarrativePlacement.shareWithFirstPhotoPage,
      );
      expect(
        updatedStep.pageGroups.map((group) => group.photoIds.length),
        orderedEquals(const [2, 2]),
      );
      expect(
        updatedStep.pageGroups.every(
          (group) => group.layoutPlanIdOverride != null,
        ),
        isTrue,
      );

      final decoded = TravelBookEditorState.fromJsonString(
        updated.toJsonString(),
      );
      expect(
        decoded.steps.single.narrativePlacement,
        TravelBookNarrativePlacement.shareWithFirstPhotoPage,
      );
      expect(
        decoded.steps.single.pageGroups.map((group) => group.photoIds.length),
        orderedEquals(const [2, 2]),
      );
    },
  );

  test(
    'stale composition option is rejected after photo membership changes',
    () {
      final state = _state(
        _step(note: 'Not.', ids: const ['p1', 'p2', 'p3', 'p4']),
      );
      final option = service
          .compatibleOptions(
            step: state.steps.single,
            photoMetrics: _metrics,
            localeTag: 'tr-TR',
          )
          .first;
      final changed = state.copyWith(
        steps: [
          state.steps.single.copyWith(
            pageGroups: const [
              TravelBookPhotoPageGroup(
                id: 'changed',
                photoIds: ['p1', 'p2', 'p3'],
              ),
            ],
            photoGroupingIsManual: true,
          ),
        ],
      );

      expect(
        () => const TravelBookEditorStateService().applyMemoryComposition(
          changed,
          memoryId: 'm1',
          option: option,
          photoMetrics: _metrics,
          localeTag: 'tr-TR',
        ),
        throwsStateError,
      );
    },
  );

  test(
    'stale option is rejected when page boundaries change with the same photo order',
    () {
      final state = _state(
        _step(note: 'Not.', ids: const ['p1', 'p2', 'p3', 'p4']),
      );
      final editor = const TravelBookEditorStateService();
      final option = editor
          .compatibleMemoryCompositions(
            state,
            memoryId: 'm1',
            photoMetrics: _metrics,
            localeTag: 'tr-TR',
          )
          .first;
      final changed = state.copyWith(
        steps: <TravelBookEditorStepState>[
          state.steps.single.copyWith(
            pageGroups: const <TravelBookPhotoPageGroup>[
              TravelBookPhotoPageGroup(id: 'a', photoIds: ['p1', 'p2']),
              TravelBookPhotoPageGroup(id: 'b', photoIds: ['p3', 'p4']),
            ],
            photoGroupingIsManual: true,
          ),
        ],
      );

      expect(
        () => editor.applyMemoryComposition(
          changed,
          memoryId: 'm1',
          option: option,
          photoMetrics: _metrics,
          localeTag: 'tr-TR',
        ),
        throwsStateError,
      );
    },
  );

  test('excluded memories do not expose or accept composition options', () {
    final step = _step(
      note: 'Not.',
      ids: const ['p1', 'p2'],
    ).copyWith(included: false);
    final state = _state(step);
    final editor = const TravelBookEditorStateService();

    expect(
      editor.compatibleMemoryCompositions(
        state,
        memoryId: 'm1',
        photoMetrics: _metrics,
        localeTag: 'tr-TR',
      ),
      isEmpty,
    );
  });

  test('hidden step text never produces narrative composition choices', () {
    final step = _step(
      note: 'Bu metin proje ayarı nedeniyle kitapta görünmemeli.',
      ids: const ['p1', 'p2', 'p3', 'p4'],
    );
    final options = service.compatibleOptions(
      step: step,
      photoMetrics: _metrics,
      localeTag: 'tr-TR',
      showStepText: false,
    );

    expect(options, isNotEmpty);
    expect(
      options.every(
        (option) =>
            option.narrativePlacement ==
                TravelBookNarrativePlacement.automatic &&
            option.pages.every(
              (page) =>
                  page.role == TravelBookMemoryCompositionPageRole.photosOnly,
            ),
      ),
      isTrue,
    );
  });

  test(
    'stale composition option is rejected after narrative content changes',
    () {
      final state = _state(
        _step(note: 'İlk kısa not.', ids: const ['p1', 'p2', 'p3', 'p4']),
      );
      final editor = const TravelBookEditorStateService();
      final option = editor
          .compatibleMemoryCompositions(
            state,
            memoryId: 'm1',
            photoMetrics: _metrics,
            localeTag: 'tr-TR',
          )
          .first;
      final changed = state.copyWith(
        steps: <TravelBookEditorStepState>[
          state.steps.single.copyWith(
            note: List.filled(
              30,
              'Düzen uygunluğunu değiştirecek kadar uzatılmış yeni anlatı.',
            ).join(' '),
          ),
        ],
      );

      expect(
        () => editor.applyMemoryComposition(
          changed,
          memoryId: 'm1',
          option: option,
          photoMetrics: _metrics,
          localeTag: 'tr-TR',
        ),
        throwsStateError,
      );
    },
  );

  test(
    'composition option is rejected when global step-text visibility changes',
    () {
      final state = _state(_step(note: 'Kısa not.', ids: const ['p1', 'p2']));
      final editor = const TravelBookEditorStateService();
      final option = editor
          .compatibleMemoryCompositions(
            state,
            memoryId: 'm1',
            photoMetrics: _metrics,
            localeTag: 'tr-TR',
          )
          .first;
      final changed = state.copyWith(
        settings: state.settings.copyWith(showStepText: false),
      );

      expect(
        () => editor.applyMemoryComposition(
          changed,
          memoryId: 'm1',
          option: option,
          photoMetrics: _metrics,
          localeTag: 'tr-TR',
        ),
        throwsStateError,
      );
    },
  );

  test('crowded footer metadata filters unsafe duo and trio story choices', () {
    final step = TravelBookEditorStepState(
      memoryId: 'm1',
      title:
          'Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı',
      countryId: 'TR',
      countryName: 'Türkiye',
      locationLabel:
          'Eski şehir merkezindeki çok uzun ve ayrıntılı konum açıklaması',
      note: 'Kısa not.',
      rating: 5,
      tripDayNumber: 3,
      dateLabel: '7 Ağustos 2026',
      stepMeta: const TravelBookStepMetaSnapshot(
        weatherLabel: 'Parçalı bulutlu',
        temperatureC: 28,
      ),
      allPhotoIds: const ['p1', 'p2', 'p3', 'p4'],
      pageGroups: const [
        TravelBookPhotoPageGroup(id: 'g0', photoIds: ['p1', 'p2', 'p3', 'p4']),
      ],
    );
    final options = service.compatibleOptions(
      step: step,
      photoMetrics: _metrics,
      localeTag: 'tr-TR',
    );

    final unsafeSharedCounts = options
        .where(
          (option) =>
              option.narrativePlacement ==
              TravelBookNarrativePlacement.shareWithFirstPhotoPage,
        )
        .map((option) => option.firstNarrativePhotoCount)
        .where((count) => count == 2);
    expect(unsafeSharedCounts, isEmpty);
    expect(
      options.any(
        (option) =>
            option.narrativePlacement ==
            TravelBookNarrativePlacement.separateTextPage,
      ),
      isTrue,
    );
  });

  test(
    'legacy automatic state without page groups still exposes all non-excluded photos',
    () {
      final legacyStep =
          _step(
            note: 'Kısa not.',
            ids: const ['p1', 'p2', 'p3', 'p4'],
          ).copyWith(
            pageGroups: const <TravelBookPhotoPageGroup>[],
            excludedPhotoIds: const <String>['p4'],
            photoGroupingIsManual: false,
          );
      final state = _state(legacyStep);
      final editor = const TravelBookEditorStateService();
      final options = editor.compatibleMemoryCompositions(
        state,
        memoryId: 'm1',
        photoMetrics: _metrics,
        localeTag: 'tr-TR',
      );

      expect(options, isNotEmpty);
      expect(
        options.first.sourcePhotoIds,
        orderedEquals(const ['p1', 'p2', 'p3']),
      );

      final applied = editor.applyMemoryComposition(
        state,
        memoryId: 'm1',
        option: options.first,
        photoMetrics: _metrics,
        localeTag: 'tr-TR',
      );
      expect(applied.steps.single.photoGroupingIsManual, isTrue);
      expect(
        applied.steps.single.includedPhotoIds,
        orderedEquals(const ['p1', 'p2', 'p3']),
      );
    },
  );

  test(
    'composition option is stale after locale changes because measured semantic strings changed',
    () {
      final state = _state(_step(note: 'Short note.', ids: const ['p1', 'p2']));
      const editor = TravelBookEditorStateService();
      final option = editor
          .compatibleMemoryCompositions(
            state,
            memoryId: 'm1',
            photoMetrics: _metrics,
            localeTag: 'tr-TR',
          )
          .first;

      expect(
        () => editor.applyMemoryComposition(
          state,
          memoryId: 'm1',
          option: option,
          photoMetrics: _metrics,
          localeTag: 'en-US',
        ),
        throwsStateError,
      );
      expect(
        travelBookMemoryCompositionRevision(
          state.steps.single,
          showStepText: true,
          localeTag: 'tr-TR',
        ),
        isNot(
          travelBookMemoryCompositionRevision(
            state.steps.single,
            showStepText: true,
            localeTag: 'en-US',
          ),
        ),
      );
    },
  );

  test(
    'composition revision changes when rendered weather metadata changes',
    () {
      final base = _step(note: 'Kısa not.', ids: const ['p1', 'p2']).copyWith(
        stepMeta: const TravelBookStepMetaSnapshot(
          weatherCode: 1,
          weatherLabel: 'Açık',
          temperatureC: 21,
          enrichmentStatus: TravelBookStepEnrichmentStatus.complete,
        ),
      );
      final state = _state(base);
      final editor = const TravelBookEditorStateService();
      final option = editor
          .compatibleMemoryCompositions(
            state,
            memoryId: 'm1',
            photoMetrics: _metrics,
            localeTag: 'tr-TR',
          )
          .first;
      final changed = state.copyWith(
        steps: <TravelBookEditorStepState>[
          base.copyWith(
            stepMeta: const TravelBookStepMetaSnapshot(
              weatherCode: 3,
              weatherLabel: 'Parçalı bulutlu',
              temperatureC: -12,
              enrichmentStatus: TravelBookStepEnrichmentStatus.complete,
            ),
          ),
        ],
      );

      expect(
        () => editor.applyMemoryComposition(
          changed,
          memoryId: 'm1',
          option: option,
          photoMetrics: _metrics,
          localeTag: 'tr-TR',
        ),
        throwsStateError,
      );
    },
  );

  test(
    'very long localized country label keeps physically validated metadata surfaces',
    () {
      final baselineStep = _step(
        note: 'Kısa not.',
        ids: const ['p1', 'p2', 'p3', 'p4'],
      );
      final baseline = service.compatibleOptions(
        step: baselineStep,
        photoMetrics: _metrics,
        localeTag: 'en',
      );
      expect(
        baseline.any(
          (option) =>
              option.narrativePlacement ==
              TravelBookNarrativePlacement.shareWithFirstPhotoPage,
        ),
        isTrue,
        reason: 'control case must prove the country label changes feasibility',
      );

      final step = baselineStep.copyWith(
        countryName:
            'A Very Long Localized Country Display Name That Must Not Be Ellipsized Or Silently Clipped In The Printed Travel Book',
      );
      final options = service.compatibleOptions(
        step: step,
        photoMetrics: _metrics,
        localeTag: 'en',
      );

      expect(options, isNotEmpty);
      expect(
        options.every(
          (option) => option.pages.any((page) => page.showMetadata),
        ),
        isTrue,
      );
      expect(
        options.any(
          (option) =>
              option.narrativePlacement ==
              TravelBookNarrativePlacement.separateTextPage,
        ),
        isTrue,
      );
    },
  );

  test('country is measured as both a dedicated label and part of location', () {
    final compact = _step(note: 'Kısa not.', ids: const ['p1', 'p2']).copyWith(
      title: 'Akşam',
      placeName: 'Konya',
      locationLabel: 'legacy fallback that production must ignore',
      countryName: 'Türkiye',
    );
    final longCountry = compact.copyWith(
      countryName:
          'Extremely Long Localized Country Label Repeated To Consume Real Printed Metadata Width And Height Extremely Long Localized Country Label',
    );

    final compactOptions = service.compatibleOptions(
      step: compact,
      photoMetrics: _metrics,
      localeTag: 'en',
    );
    final longOptions = service.compatibleOptions(
      step: longCountry,
      photoMetrics: _metrics,
      localeTag: 'en',
    );

    expect(
      compactOptions.any(
        (option) =>
            option.narrativePlacement ==
            TravelBookNarrativePlacement.shareWithFirstPhotoPage,
      ),
      isTrue,
    );
    expect(
      longOptions
          .where(
            (option) =>
                option.narrativePlacement ==
                TravelBookNarrativePlacement.shareWithFirstPhotoPage,
          )
          .length,
      lessThan(
        compactOptions
            .where(
              (option) =>
                  option.narrativePlacement ==
                  TravelBookNarrativePlacement.shareWithFirstPhotoPage,
            )
            .length,
      ),
      reason:
          'editor feasibility must measure the same country/location text as production',
    );
  });

  test(
    'photo-only option models metadata reflow instead of advertising an impossible caption',
    () {
      final step = _step(note: '', ids: const ['p1']).copyWith(
        title: List<String>.filled(
          4,
          'Uluslararası Çok Uzun Hatıra Başlığı',
        ).join(' '),
        poiName: null,
        placeName: List<String>.filled(4, 'Tarihî Merkez Bölgesi').join(' '),
        locationLabel: null,
        countryName: 'Türkiye',
      );
      final options = service.compatibleOptions(
        step: step,
        photoMetrics: _metrics,
        localeTag: 'tr-TR',
      );

      expect(options, isNotEmpty);
      expect(
        options.any(
          (option) =>
              option.pages.first.role ==
                  TravelBookMemoryCompositionPageRole.metadataOnly &&
              option.photoPages.single.showMetadata == false,
        ),
        isTrue,
        reason:
            'editor must preview the same metadata story + photo-only reflow production will generate',
      );
    },
  );

  test(
    'editor exposes metadata-only memories and uses the same bounded story scale as production',
    () {
      final scalable = _scalableOptionsTitle(requireBodyCapacity: false);
      final step = _step(note: '', ids: const <String>[]).copyWith(
        title: scalable.title,
        placeName: 'Konya',
        locationLabel: 'Konya',
        countryName: 'Türkiye',
      );
      final options = service.compatibleOptions(
        step: step,
        photoMetrics: const <String, PhotoMetrics>{},
        localeTag: 'tr-TR',
      );

      expect(options, hasLength(1));
      expect(options.single.pages, hasLength(1));
      final page = options.single.pages.single;
      expect(page.role, TravelBookMemoryCompositionPageRole.metadataOnly);
      expect(page.photoIds, isEmpty);
      expect(page.metadataScale, scalable.scale);
      expect(page.metadataScale, lessThan(1.0));
    },
  );

  test(
    'editor keeps one bounded metadata scale across text opener and continuations',
    () {
      final scalable = _scalableOptionsTitle(requireBodyCapacity: true);
      final note = List<String>.filled(
        120,
        'Bu ayrıntılı yolculuk cümlesi hiçbir kelime kaybetmeden devam ediyor.',
      ).join(' ');
      final step = _step(note: note, ids: const <String>[]).copyWith(
        title: scalable.title,
        placeName: 'Konya',
        locationLabel: 'Konya',
        countryName: 'Türkiye',
      );
      final options = service.compatibleOptions(
        step: step,
        photoMetrics: const <String, PhotoMetrics>{},
        localeTag: 'tr-TR',
      );

      expect(options, hasLength(1));
      expect(
        options.single.pages.first.role,
        TravelBookMemoryCompositionPageRole.narrativeTextOnly,
      );
      expect(
        options.single.pages.map((page) => page.metadataScale).toSet(),
        {scalable.scale},
        reason:
            'pagination and every continuation must share the exact resolved typography budget',
      );
      expect(
        options.single.pages.any(
          (page) =>
              page.role ==
              TravelBookMemoryCompositionPageRole.narrativeContinuation,
        ),
        isTrue,
      );
      expect(
        options.single.pages.where(
          (page) =>
              page.role ==
              TravelBookMemoryCompositionPageRole.narrativeContinuation,
        ),
        everyElement(
          isA<TravelBookMemoryCompositionPageOption>().having(
            (page) => page.showMetadata,
            'showMetadata',
            isFalse,
          ),
        ),
        reason:
            'editor options must match production: continuations keep semantic identity but do not visibly repeat metadata',
      );
    },
  );

  test(
    'editor does not advertise metadata reflow when even the story surface is impossible',
    () {
      const impossibleMetadata = TravelBookMemoryCompositionOptionsService(
        narrative: _RejectAllMetadataNarrativeService(),
      );
      final options = impossibleMetadata.compatibleOptions(
        step: _step(note: '', ids: const ['p1']),
        photoMetrics: _metrics,
        localeTag: 'tr-TR',
      );

      expect(
        options,
        isEmpty,
        reason:
            'an editor choice must never promise a caption reflow that the finite story surface cannot render safely',
      );
    },
  );

  test('metadata is presented once across a multi-page memory composition', () {
    final options = service.compatibleOptions(
      step: _step(
        note: 'Bu anının metni ayrı bir anlatı yüzeyinde gösterilsin.',
        ids: const ['p1', 'p2', 'p3', 'p4'],
      ),
      photoMetrics: _metrics,
      localeTag: 'tr-TR',
    );

    final separate = options.firstWhere(
      (option) =>
          option.narrativePlacement ==
              TravelBookNarrativePlacement.separateTextPage &&
          option.photoPages.length > 1,
    );

    expect(
      separate.photoPages.where((page) => page.showMetadata),
      isEmpty,
      reason:
          'the text-only story already owns semantic metadata; later photo pages must stay photo-led',
    );
  });

  test(
    'photo-only memories expose semantic metadata on at most one photo page',
    () {
      final options = service.compatibleOptions(
        step: _step(note: '', ids: const ['p1', 'p2', 'p3', 'p4']),
        photoMetrics: _metrics,
        localeTag: 'tr-TR',
      );

      final multiPage = options.firstWhere(
        (option) => option.photoPages.length > 1,
      );
      expect(
        multiPage.photoPages.where((page) => page.showMetadata),
        hasLength(1),
        reason:
            'metadata is identity, not a footer repeated on every gallery continuation',
      );
    },
  );

  test(
    'source-derived title/date participate in option feasibility and stale checks',
    () {
      final state = _state(
        _step(
          note: 'Kısa not.',
          ids: const ['p1', 'p2'],
        ).copyWith(title: '', dateLabel: ''),
      );
      final editor = const TravelBookEditorStateService();
      final source = SourceMemory(
        id: 'm1',
        title: 'Kaynak Başlık',
        poiName: 'Meclis Parkı',
        placeName: 'Tirana',
        countryId: 'AL',
        countryName: 'Arnavutluk',
        date: DateTime(2025, 7, 27),
      );
      final option = editor
          .compatibleMemoryCompositions(
            state,
            memoryId: 'm1',
            photoMetrics: _metrics,
            localeTag: 'tr-TR',
            memory: source,
          )
          .first;

      final changedSource = SourceMemory(
        id: 'm1',
        title: 'Kaynak Başlık Artık Daha Uzun Ve Farklı',
        poiName: 'Meclis Parkı',
        placeName: 'Tirana',
        countryId: 'AL',
        countryName: 'Arnavutluk',
        date: DateTime(2025, 7, 28),
      );

      expect(
        () => editor.applyMemoryComposition(
          state,
          memoryId: 'm1',
          option: option,
          photoMetrics: _metrics,
          memory: changedSource,
          localeTag: 'tr-TR',
        ),
        throwsStateError,
        reason:
            'source semantic refresh can change printable layout feasibility',
      );
    },
  );

  test('composition option revision includes manual semantic provenance', () {
    final base = _step(note: 'Kısa not.', ids: const ['p1', 'p2']).copyWith(
      locationLabel: 'Konya · Türkiye',
      dateLabel: '11 May 2026',
      locationLabelIsManual: false,
      dateLabelIsManual: false,
    );
    final authored = base.copyWith(
      locationLabelIsManual: true,
      dateLabelIsManual: true,
    );

    expect(
      travelBookMemoryCompositionRevision(
        base,
        showStepText: true,
        localeTag: 'tr-TR',
      ),
      isNot(
        travelBookMemoryCompositionRevision(
          authored,
          showStepText: true,
          localeTag: 'tr-TR',
        ),
      ),
      reason:
          'the same visible string has different refresh/reflow semantics once it becomes durable author intent',
    );
  });

  test('composition option is rejected when source photo geometry changes', () {
    final state = _state(_step(note: 'Kısa not.', ids: const ['p1', 'p2']));
    final editor = const TravelBookEditorStateService();
    final option = editor
        .compatibleMemoryCompositions(
          state,
          memoryId: 'm1',
          photoMetrics: _metrics,
          localeTag: 'tr-TR',
        )
        .first;
    final changedMetrics = <String, PhotoMetrics>{..._metrics};
    changedMetrics['p1'] = const PhotoMetrics(
      photoId: 'p1',
      width: 1800,
      height: 900,
      orientation: PhotoOrientation.landscape,
    );

    expect(
      () => editor.applyMemoryComposition(
        state,
        memoryId: 'm1',
        option: option,
        photoMetrics: changedMetrics,
        localeTag: 'tr-TR',
      ),
      throwsStateError,
    );
  });
}

({String title, double scale}) _scalableOptionsTitle({
  required bool requireBodyCapacity,
}) {
  const narrative = TravelBookNarrativeLayoutService();
  for (var count = 4; count <= 180; count += 2) {
    final title = List<String>.filled(count, 'Uluslararası Hatıra').join(' ');
    final context = TravelBookNarrativeContext(
      title: title,
      locationLabel: 'Konya · Türkiye',
      dateLabel: '7 Ağu 2026',
      countryLabel: 'Türkiye',
      hasCountryLabel: true,
    );
    final scale = narrative.resolveStoryMetadataScale(
      slot: TravelBookNarrativeSlot.storyTextOnly,
      localeTag: 'tr-TR',
      context: context,
      requireBodyCapacity: requireBodyCapacity,
    );
    if (scale != null && scale < 1.0) {
      return (title: title, scale: scale);
    }
  }
  throw StateError('Test fixture could not find bounded metadata scaling.');
}

TravelBookEditorStepState _step({
  required String note,
  required List<String> ids,
}) {
  return TravelBookEditorStepState(
    memoryId: 'm1',
    title: 'Konya Akşamı',
    countryId: 'TR',
    countryName: 'Türkiye',
    placeName: 'Konya',
    locationLabel: 'Konya',
    note: note,
    dateLabel: '7 Ağu 2026',
    allPhotoIds: ids,
    pageGroups: [TravelBookPhotoPageGroup(id: 'g0', photoIds: ids)],
  );
}

TravelBookEditorState _state(TravelBookEditorStepState step) {
  return TravelBookEditorState(
    cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
    titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
    settings: const TravelBookBookSettings(),
    steps: [step],
  );
}

const Map<String, PhotoMetrics> _metrics = {
  'p1': PhotoMetrics(
    photoId: 'p1',
    width: 1000,
    height: 1600,
    orientation: PhotoOrientation.portrait,
  ),
  'p2': PhotoMetrics(
    photoId: 'p2',
    width: 1080,
    height: 1620,
    orientation: PhotoOrientation.portrait,
  ),
  'p3': PhotoMetrics(
    photoId: 'p3',
    width: 1800,
    height: 1200,
    orientation: PhotoOrientation.landscape,
  ),
  'p4': PhotoMetrics(
    photoId: 'p4',
    width: 2000,
    height: 1200,
    orientation: PhotoOrientation.landscape,
  ),
};

class _RejectAllMetadataNarrativeService
    extends TravelBookNarrativeLayoutService {
  const _RejectAllMetadataNarrativeService();

  @override
  bool metadataFits({
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    double metadataScale = 1.0,
  }) => false;
}
