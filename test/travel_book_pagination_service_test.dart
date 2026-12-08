import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editor_state_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_generation_models.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_pagination_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_relevance_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_country_localization.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec_editing.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookPaginationService', () {
    const service = TravelBookPaginationService();
    const theme = modernMagazineTheme;

    test(
      'cover spec distinguishes default blur from an authored solid color',
      () {
        final base = _editorState(note: '', photoCount: 1, tripDayNumber: 1);

        TravelBookPageSpec coverFor(TravelBookEditorState state) => service
            .buildPages(
              trip: _trip(),
              editorState: state,
              theme: theme,
              memories: _memory(),
              photosByMemory: _photosByMemory(1),
              photoMetrics: _photoMetrics(1),
            )
            .first
            .spec;

        final automatic = coverFor(
          base,
        ).blocks.whereType<BackgroundBlock>().single;
        final manual = coverFor(
          base.copyWith(
            cover: base.cover.copyWith(
              backgroundColorHex: '#23395B',
              backgroundColorIsManual: true,
            ),
          ),
        ).blocks.whereType<BackgroundBlock>().single;

        expect(automatic.useSolidColor, isFalse);
        expect(manual.colorHex, '#23395B');
        expect(manual.useSolidColor, isTrue);
        expect(BackgroundBlock.fromJson(manual.toJson()).useSolidColor, isTrue);
      },
    );

    test('cover subtitle is emitted for the editorial metadata line', () {
      final base = _editorState(note: '', photoCount: 1, tripDayNumber: 1);
      final pages = service.buildPages(
        trip: _trip(),
        localeTag: 'tr',
        editorState: base.copyWith(
          cover: base.cover.copyWith(subtitle: 'Legacy subtitle'),
        ),
        theme: theme,
        memories: _memory(),
        photosByMemory: _photosByMemory(1),
        photoMetrics: _photoMetrics(1),
      );

      final cover = pages.first.spec;
      expect(cover.pageKind, TravelBookPageKind.cover);
      expect(
        cover.blocks.whereType<TextBlock>().map((block) => block.field),
        contains('subtitle'),
      );
      expect(
        cover.blocks
            .whereType<TextBlock>()
            .singleWhere((block) => block.field == 'subtitle')
            .displayValue,
        'Legacy subtitle',
      );
    });

    test(
      'country names and flag emoji cover common localized travel book cases',
      () {
        expect(
          TravelBookCountryLocalization.countryDisplayName(
            'US',
            localeTag: 'tr',
            fallbackName: 'United States',
          ),
          'Amerika Birleşik Devletleri',
        );
        expect(
          TravelBookCountryLocalization.countryDisplayName(
            'DE',
            localeTag: 'ja',
            fallbackName: 'Germany',
          ),
          'ドイツ',
        );
        expect(
          TravelBookCountryLocalization.countryDisplayName(
            'FR',
            localeTag: 'ko',
            fallbackName: 'France',
          ),
          '프랑스',
        );
        expect(TravelBookCountryLocalization.flagEmoji('US'), '🇺🇸');
        expect(TravelBookCountryLocalization.flagEmoji('CA'), '🇨🇦');
        expect(TravelBookCountryLocalization.flagEmoji('BR'), '🇧🇷');
        expect(TravelBookCountryLocalization.flagEmoji('CN'), '🇨🇳');
        expect(TravelBookCountryLocalization.flagEmoji('KR'), '🇰🇷');
        expect(TravelBookCountryLocalization.flagEmoji('AU'), '🇦🇺');
        expect(TravelBookCountryLocalization.flagEmoji('TR'), '🇹🇷');
      },
    );

    test('trip day labels are localized for generated memory metadata', () {
      final expectations = <String, String>{
        'tr': '1. GÜN',
        'es': 'DÍA 1',
        'fr': 'JOUR 1',
        'de': 'TAG 1',
        'pt': 'DIA 1',
        'zh-Hans': '第 1 天',
        'ja': '1日目',
        'ko': '1일차',
      };

      for (final entry in expectations.entries) {
        final pages = service.buildPages(
          trip: _trip(),
          localeTag: entry.key,
          editorState: _editorState(
            note: 'A localized day label test.',
            photoCount: 1,
            tripDayNumber: 1,
          ),
          theme: theme,
          memories: _memory(),
          photosByMemory: _photosByMemory(1),
          photoMetrics: _photoMetrics(1),
        );
        final opener = pages
            .firstWhere(
              (page) =>
                  page.spec.templateId ==
                  TravelBookTemplateId.memoryStoryOpener,
            )
            .spec;
        expect(
          opener.blocks.whereType<StepMetaBlock>().single.tripDayLabel,
          entry.value,
        );
      }
    });

    test(
      'canonical structural selection fixes legacy automatic summary counts without changing baseline default',
      () {
        final legacyStep =
            _editorState(
              note: '',
              photoCount: 2,
              tripDayNumber: 1,
            ).steps.single.copyWith(
              pageGroups: const <TravelBookPhotoPageGroup>[],
              excludedPhotoIds: const <String>['p2'],
              photoGroupingIsManual: false,
            );
        final state = _editorState(
          note: '',
          photoCount: 2,
          tripDayNumber: 1,
        ).copyWith(steps: <TravelBookEditorStepState>[legacyStep]);

        final baseline = service.buildPages(
          trip: _trip(),
          editorState: state,
          theme: theme,
          memories: _memory(),
          photosByMemory: _photosByMemory(2),
          photoMetrics: _photoMetrics(2),
        );
        final canonical = service.buildPages(
          trip: _trip(),
          editorState: state,
          theme: theme,
          memories: _memory(),
          photosByMemory: _photosByMemory(2),
          photoMetrics: _photoMetrics(2),
          includeMemoryPages: false,
          useCanonicalPhotoSelection: true,
        );

        SummaryEditorialBlock summaryOf(List<GeneratedTravelBookPage> pages) =>
            pages
                .firstWhere(
                  (page) =>
                      page.spec.templateId ==
                      TravelBookTemplateId.summaryEditorial,
                )
                .spec
                .blocks
                .whereType<SummaryEditorialBlock>()
                .single;

        final baselinePhotoMetrics = summaryOf(
          baseline,
        ).metrics.where((metric) => metric.key == 'photos');
        final canonicalPhotoMetric = summaryOf(
          canonical,
        ).metrics.singleWhere((metric) => metric.key == 'photos');

        // Historical baseline behavior remains available for exact V3 parity.
        expect(baselinePhotoMetrics, isEmpty);
        // Adaptive structural pages use all non-excluded source photos when a
        // legacy automatic state has no persisted page groups.
        expect(canonicalPhotoMetric.value, '1');
      },
    );

    test(
      'short text with multiple photos prefers opener plus hero gallery',
      () {
        final pages = service.buildPages(
          trip: _trip(),
          editorState: _editorState(
            note: 'Depart Singapore Changi Airport with two bags and a dream.',
            photoCount: 2,
            tripDayNumber: 1,
          ),
          theme: theme,
          memories: _memory(),
          photosByMemory: _photosByMemory(2),
          photoMetrics: _photoMetrics(2),
        );

        final memoryPages = pages
            .where((page) => page.spec.pageKind == TravelBookPageKind.memory)
            .map((page) => page.spec.templateId)
            .toList(growable: false);
        expect(memoryPages, [
          TravelBookTemplateId.memoryStoryOpener,
          TravelBookTemplateId.memoryGallery1up,
        ]);
        final opener = pages
            .firstWhere(
              (page) =>
                  page.spec.templateId ==
                  TravelBookTemplateId.memoryStoryOpener,
            )
            .spec;
        expect(
          opener.blocks.whereType<StoryHeaderBlock>().single.countryId,
          'SG',
        );
        final meta = opener.blocks.whereType<StepMetaBlock>().single;
        expect(meta.tripDayLabel, 'DAY 1');
        expect(meta.weatherCode, 61);
        expect(meta.weatherIconKey, 'rain');
        expect(meta.temperatureLabel, '32°C');
        expect(meta.rating, 4);
        expect(meta.altitudeLabel, isNull);
      },
    );

    test('closing page can be disabled from book settings', () {
      final pages = service.buildPages(
        trip: _trip(),
        editorState: _editorState(
          note: 'Departure day.',
          photoCount: 1,
          tripDayNumber: 1,
          showClosingPage: false,
        ),
        theme: theme,
        memories: _memory(),
        photosByMemory: _photosByMemory(1),
        photoMetrics: _photoMetrics(1),
      );

      expect(
        pages.any(
          (page) =>
              page.spec.templateId == TravelBookTemplateId.closingReflection,
        ),
        isFalse,
      );
    });

    test('closing page uses editable reflection text from settings', () {
      final pages = service.buildPages(
        trip: _trip(),
        editorState: _editorState(
          note: 'Departure day.',
          photoCount: 1,
          tripDayNumber: 1,
          closingReflectionText: 'A custom ending.\nWritten by me.',
        ),
        theme: theme,
        memories: _memory(),
        photosByMemory: _photosByMemory(1),
        photoMetrics: _photoMetrics(1),
      );

      final closing = pages
          .lastWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.closingReflection,
          )
          .spec;
      expect(
        closing.blocks
            .whereType<TextBlock>()
            .firstWhere((b) => b.field == 'closingReflection')
            .displayValue,
        'A custom ending.\nWritten by me.',
      );
    });

    test('closing page uses editable title from settings', () {
      final pages = service.buildPages(
        trip: _trip(),
        editorState: _editorState(
          note: 'Departure day.',
          photoCount: 1,
          tripDayNumber: 1,
          closingPageTitle: 'A Soft Goodbye',
        ),
        theme: theme,
        memories: _memory(),
        photosByMemory: _photosByMemory(1),
        photoMetrics: _photoMetrics(1),
      );

      final closing = pages
          .lastWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.closingReflection,
          )
          .spec;
      expect(
        closing.blocks
            .whereType<TextBlock>()
            .firstWhere((b) => b.field == 'closingTitle')
            .displayValue,
        'A Soft Goodbye',
      );
      final closingTextFields = closing.blocks.whereType<TextBlock>().map(
        (block) => block.field,
      );
      expect(closingTextFields, isNot(contains('brandPrimary')));
      expect(closingTextFields, isNot(contains('brandSecondary')));
    });

    test('long text produces opener plus continuation before hero gallery', () {
      final pages = service.buildPages(
        trip: _trip(),
        editorState: _editorState(
          note: List.filled(
            18,
            'We kept moving through stations, ferries, bus terminals and late-night walks across the city while trying to remember every smell, every conversation, every wrong turn and every tiny bit of nervous excitement from the first day.',
          ).join('\n\n'),
          photoCount: 2,
          tripDayNumber: 3,
        ),
        theme: theme,
        memories: _memory(),
        photosByMemory: _photosByMemory(2),
        photoMetrics: _photoMetrics(2),
      );

      final memoryPages = pages
          .where((page) => page.spec.pageKind == TravelBookPageKind.memory)
          .map((page) => page.spec.templateId)
          .toList(growable: false);
      expect(memoryPages.first, TravelBookTemplateId.memoryStoryOpener);
      expect(memoryPages[1], TravelBookTemplateId.memoryStoryContinuation);
      expect(memoryPages.last, TravelBookTemplateId.memoryGallery1up);
    });

    test('gallery-only pages preserve the order chosen in the photo group', () {
      final service = TravelBookPaginationService(
        photoRelevance: _FakePhotoRelevanceService({
          'p1': _fakeRelevance(score: 18, screenshot: true),
          'p2': _fakeRelevance(score: 88),
          'p3': _fakeRelevance(score: 76),
        }),
      );
      final pages = service.buildPages(
        trip: _trip(),
        editorState: _editorState(note: '   ', photoCount: 3, tripDayNumber: 2),
        theme: theme,
        memories: _memory(),
        photosByMemory: _photosByMemory(3),
        photoMetrics: _photoMetrics(3),
      );

      final gallery = pages
          .firstWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.memoryGallery3up,
          )
          .spec;
      final photoIds = gallery.blocks
          .whereType<PhotoBlock>()
          .map((block) => block.photoId)
          .toList(growable: false);

      expect(photoIds, ['p1', 'p2', 'p3']);
    });

    test('oversized legacy groups are split without losing photos', () {
      final photoIds = [for (var index = 1; index <= 8; index++) 'p$index'];
      final state = TravelBookEditorState(
        cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2024'),
        titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
        settings: const TravelBookBookSettings(
          formatId: TravelBookFormatId.polarstepsLandscape297x210,
        ),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'Singapore',
            dateLabel: 'Sep 9, 2024',
            allPhotoIds: photoIds,
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: photoIds),
            ],
          ),
        ],
      );
      final pages = service.buildPages(
        trip: _trip(),
        editorState: state,
        theme: theme,
        memories: _memory(),
        photosByMemory: _photosByMemory(8),
        photoMetrics: _photoMetrics(8),
      );
      final galleries = pages
          .where(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.memoryGallery6up ||
                page.spec.templateId == TravelBookTemplateId.memoryGallery2up,
          )
          .map((page) => page.spec)
          .toList(growable: false);

      expect(galleries, hasLength(2));
      expect(
        galleries
            .expand((spec) => travelBookPhotoBlocks(spec))
            .map((photo) => photo.photoId),
        photoIds,
      );
    });

    test('moving one photo into another page group changes the PDF page', () {
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2024'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(
          formatId: TravelBookFormatId.polarstepsLandscape297x210,
        ),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'Singapore',
            note: 'A short story that would normally claim an opener photo.',
            dateLabel: 'Sep 9, 2024',
            allPhotoIds: ['p1', 'p2'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1']),
              TravelBookPhotoPageGroup(id: 'g2', photoIds: ['p2']),
            ],
          ),
        ],
      );
      const stateService = TravelBookEditorStateService();
      final moved = stateService.movePhotoBetweenGroups(
        state,
        memoryId: 'memory-1',
        photoId: 'p2',
        targetGroupId: 'g1',
      );
      final pages = service.buildPages(
        trip: _trip(),
        editorState: moved,
        theme: theme,
        memories: _memory(),
        photosByMemory: _photosByMemory(2),
        photoMetrics: _photoMetrics(2),
      );
      final gallery = pages
          .firstWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.memoryGallery2up,
          )
          .spec;

      expect(travelBookPhotoBlocks(gallery).map((photo) => photo.photoId), [
        'p1',
        'p2',
      ]);
    });

    test(
      'screenshot-like photos are not selected as story hero when better photos exist',
      () {
        final service = TravelBookPaginationService(
          photoRelevance: _FakePhotoRelevanceService({
            'p1': _fakeRelevance(score: 16, screenshot: true),
            'p2': _fakeRelevance(score: 92),
            'p3': _fakeRelevance(score: 84),
          }),
        );
        final pages = service.buildPages(
          trip: _trip(),
          editorState: _editorState(
            note: 'A short story with a few travel photos.',
            photoCount: 3,
            tripDayNumber: 2,
          ),
          theme: theme,
          memories: _memory(),
          photosByMemory: _photosByMemory(3),
          photoMetrics: _photoMetrics(3),
        );

        final memoryPhotoIds = pages
            .where((page) => page.spec.pageKind == TravelBookPageKind.memory)
            .expand((page) => page.spec.blocks.whereType<PhotoBlock>())
            .map((block) => block.photoId)
            .toList(growable: false);

        expect(memoryPhotoIds.take(2), isNot(contains('p1')));
        expect(memoryPhotoIds, containsAll(<String>['p2', 'p3', 'p1']));
      },
    );

    test('empty text falls back to gallery-only pages', () {
      final pages = service.buildPages(
        trip: _trip(),
        editorState: _editorState(note: '   ', photoCount: 3, tripDayNumber: 2),
        theme: theme,
        memories: _memory(),
        photosByMemory: _photosByMemory(3),
        photoMetrics: _photoMetrics(3),
      );

      final memoryPages = pages
          .where((page) => page.spec.pageKind == TravelBookPageKind.memory)
          .map((page) => page.spec.templateId)
          .toList(growable: false);
      expect(memoryPages, [TravelBookTemplateId.memoryGallery3up]);
      final gallery = pages
          .firstWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.memoryGallery3up,
          )
          .spec;
      expect(gallery.blocks.whereType<StepMetaBlock>().single.rating, 4);
    });

    test('Turkish locale transcreates summary and closing book copy', () {
      final pages = service.buildPages(
        trip: _trip(),
        localeTag: 'tr',
        editorState: _duplicatePlaceEditorState().copyWith(
          settings: const TravelBookBookSettings(
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            closingPageTitle: 'Bir Sonraki Yolculuğa',
            closingReflectionText: 'Her rota bir iz bırakır.',
          ),
        ),
        theme: theme,
        memories: _duplicatePlaceMemories(),
        photosByMemory: _duplicatePhotosByMemory(),
        photoMetrics: _duplicatePhotoMetrics(),
      );

      final summary = pages
          .firstWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.summaryEditorial,
          )
          .spec
          .blocks
          .whereType<SummaryEditorialBlock>()
          .single;

      expect(summary.brandSecondary, 'SEYAHAT KİTABI');
      expect(summary.metrics.map((metric) => metric.label), contains('Anı'));
      expect(
        summary.metrics.map((metric) => metric.label),
        contains('Fotoğraf'),
      );
      expect(summary.routePreview?.label, 'YOLCULUK ROTASI');
      final dateRange = summary.bottomStats.singleWhere(
        (stat) => stat.key == 'dateRange',
      );
      expect(dateRange.value, contains('Mayıs'));
      expect(dateRange.value, isNot(contains('May ')));
      expect(dateRange.compactValue, isNotNull);
      final distance = summary.metrics.singleWhere(
        (metric) => metric.key == 'distance',
      );
      expect(distance.value, isNot(contains(',')));
      if (distance.value.length > 3) {
        expect(distance.value, contains('.'));
      }

      final closing = pages
          .lastWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.closingReflection,
          )
          .spec;
      expect(
        closing.blocks
            .whereType<TextBlock>()
            .firstWhere((block) => block.field == 'branding')
            .displayValue,
        'Travel Archive ile oluşturuldu',
      );
    });

    test(
      'Turkish locale transcreates atlas labels without changing place names',
      () {
        final pages = service.buildPages(
          trip: _trip(),
          localeTag: 'tr-TR',
          editorState: _duplicatePlaceEditorState(),
          theme: theme,
          memories: _duplicatePlaceMemories(),
          photosByMemory: _duplicatePhotosByMemory(),
          photoMetrics: _duplicatePhotoMetrics(),
        );

        final atlas = pages
            .firstWhere(
              (page) =>
                  page.spec.templateId == TravelBookTemplateId.summaryWorldMap,
            )
            .spec;

        expect(
          atlas.blocks
              .whereType<TextBlock>()
              .firstWhere((block) => block.field == 'title')
              .displayValue,
          'ROTA ATLASI',
        );
        expect(
          atlas.blocks.whereType<StatRowBlock>().map((block) => block.label),
          contains('Gün'),
        );
        expect(
          atlas.blocks.whereType<MapBlock>().single.pins.map(
            (pin) => pin.label,
          ),
          containsAll(['Paris', 'Oklahoma City', 'Ankara']),
        );
      },
    );

    test(
      'Western European locales transcreate summary and final page copy',
      () {
        final expectations =
            <String, ({String brand, String route, String closing})>{
              'es': (
                brand: 'LIBRO DE VIAJE',
                route: 'RUTA DEL VIAJE',
                closing: 'Creado con Travel Archive',
              ),
              'fr': (
                brand: 'CARNET DE VOYAGE',
                route: 'ITINÉRAIRE DU VOYAGE',
                closing: 'Créé avec Travel Archive',
              ),
              'de': (
                brand: 'REISEBUCH',
                route: 'REISEROUTE',
                closing: 'Erstellt mit Travel Archive',
              ),
              'pt': (
                brand: 'LIVRO DE VIAGEM',
                route: 'ROTA DA VIAGEM',
                closing: 'Criado com Travel Archive',
              ),
            };

        for (final entry in expectations.entries) {
          final pages = service.buildPages(
            trip: _trip(),
            localeTag: entry.key,
            editorState: _duplicatePlaceEditorState(),
            theme: theme,
            memories: _duplicatePlaceMemories(),
            photosByMemory: _duplicatePhotosByMemory(),
            photoMetrics: _duplicatePhotoMetrics(),
          );

          final summary = pages
              .firstWhere(
                (page) =>
                    page.spec.templateId ==
                    TravelBookTemplateId.summaryEditorial,
              )
              .spec
              .blocks
              .whereType<SummaryEditorialBlock>()
              .single;

          expect(summary.brandSecondary, entry.value.brand);
          expect(summary.routePreview?.label, entry.value.route);
          expect(
            summary.routePreview?.routePoints.map((point) => point.label),
            containsAll(['Paris', 'Oklahoma City', 'Ankara']),
          );

          final closing = pages
              .lastWhere(
                (page) =>
                    page.spec.templateId ==
                    TravelBookTemplateId.closingReflection,
              )
              .spec;
          expect(
            closing.blocks
                .whereType<TextBlock>()
                .firstWhere((block) => block.field == 'branding')
                .displayValue,
            entry.value.closing,
          );
        }
      },
    );

    test('regional locale tags use their Western European language copy', () {
      final localeExpectations = <String, String>{
        'es-MX': 'LIBRO DE VIAJE',
        'fr-CA': 'CARNET DE VOYAGE',
        'de-AT': 'REISEBUCH',
        'pt-BR': 'LIVRO DE VIAGEM',
      };

      for (final entry in localeExpectations.entries) {
        final pages = service.buildPages(
          trip: _trip(),
          localeTag: entry.key,
          editorState: _duplicatePlaceEditorState(),
          theme: theme,
          memories: _duplicatePlaceMemories(),
          photosByMemory: _duplicatePhotosByMemory(),
          photoMetrics: _duplicatePhotoMetrics(),
        );
        final summary = pages
            .firstWhere(
              (page) =>
                  page.spec.templateId == TravelBookTemplateId.summaryEditorial,
            )
            .spec
            .blocks
            .whereType<SummaryEditorialBlock>()
            .single;
        expect(summary.brandSecondary, entry.value);
      }
    });

    test('CJK locales transcreate summary and final page copy compactly', () {
      final expectations =
          <String, ({String brand, String route, String closing})>{
            'zh-Hans': (
              brand: '旅行书',
              route: '旅程路线',
              closing: '由 Travel Archive 创建',
            ),
            'zh-CN': (
              brand: '旅行书',
              route: '旅程路线',
              closing: '由 Travel Archive 创建',
            ),
            'ja': (
              brand: '旅の記録',
              route: '旅のルート',
              closing: 'Travel Archive で作成',
            ),
            'ko': (
              brand: '여행 기록',
              route: '여행 경로',
              closing: 'Travel Archive으로 제작',
            ),
          };

      for (final entry in expectations.entries) {
        final pages = service.buildPages(
          trip: _trip(),
          localeTag: entry.key,
          editorState: _duplicatePlaceEditorState(),
          theme: theme,
          memories: _duplicatePlaceMemories(),
          photosByMemory: _duplicatePhotosByMemory(),
          photoMetrics: _duplicatePhotoMetrics(),
        );

        final summary = pages
            .firstWhere(
              (page) =>
                  page.spec.templateId == TravelBookTemplateId.summaryEditorial,
            )
            .spec
            .blocks
            .whereType<SummaryEditorialBlock>()
            .single;

        expect(summary.brandSecondary, entry.value.brand);
        expect(summary.routePreview?.label, entry.value.route);
        expect(
          summary.routePreview?.routePoints.map((point) => point.label),
          containsAll(['Paris', 'Oklahoma City', 'Ankara']),
        );

        final closing = pages
            .lastWhere(
              (page) =>
                  page.spec.templateId ==
                  TravelBookTemplateId.closingReflection,
            )
            .spec;
        expect(
          closing.blocks
              .whereType<TextBlock>()
              .firstWhere((block) => block.field == 'branding')
              .displayValue,
          entry.value.closing,
        );
      }
    });

    test('CJK locale keeps place names as source content', () {
      final pages = service.buildPages(
        trip: _trip(),
        localeTag: 'ja-JP',
        editorState: _duplicatePlaceEditorState(),
        theme: theme,
        memories: _duplicatePlaceMemories(),
        photosByMemory: _duplicatePhotosByMemory(),
        photoMetrics: _duplicatePhotoMetrics(),
      );

      final atlas = pages
          .firstWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.summaryWorldMap,
          )
          .spec;

      expect(
        atlas.blocks
            .whereType<TextBlock>()
            .firstWhere((block) => block.field == 'title')
            .displayValue,
        '旅の地図',
      );
      expect(
        atlas.blocks.whereType<MapBlock>().single.pins.map((pin) => pin.label),
        containsAll(['Paris', 'Oklahoma City', 'Ankara']),
      );
    });

    test('summary and atlas collapse consecutive duplicate places', () {
      final pages = service.buildPages(
        trip: _trip(),
        editorState: _duplicatePlaceEditorState(),
        theme: theme,
        memories: _duplicatePlaceMemories(),
        photosByMemory: _duplicatePhotosByMemory(),
        photoMetrics: _duplicatePhotoMetrics(),
      );

      final summary = pages
          .firstWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.summaryEditorial,
          )
          .spec
          .blocks
          .whereType<SummaryEditorialBlock>()
          .single;
      final route = summary.routePreview!;

      expect(route.routePoints.map((point) => point.label), [
        'Paris',
        'Oklahoma City',
        'Ankara',
      ]);
      expect(route.routePoints.first.visitCount, 3);
      expect(route.previewStops.first.visitCount, 3);

      final placesMetric = summary.metrics.firstWhere(
        (metric) => metric.key == 'places',
      );
      expect(placesMetric.value, '3');

      final atlas = pages
          .firstWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.summaryWorldMap,
          )
          .spec
          .blocks
          .whereType<MapBlock>()
          .single;
      expect(atlas.pins.map((pin) => pin.label), [
        'Paris',
        'Oklahoma City',
        'Ankara',
      ]);
      expect(atlas.pins.first.visitCount, 3);
    });

    test('summary and atlas preserve non-consecutive return visits', () {
      final pages = service.buildPages(
        trip: _trip(),
        editorState: _duplicatePlaceEditorState(includeReturnToParis: true),
        theme: theme,
        memories: _duplicatePlaceMemories(includeReturnToParis: true),
        photosByMemory: _duplicatePhotosByMemory(includeReturnToParis: true),
        photoMetrics: _duplicatePhotoMetrics(includeReturnToParis: true),
      );

      final summary = pages
          .firstWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.summaryEditorial,
          )
          .spec
          .blocks
          .whereType<SummaryEditorialBlock>()
          .single;
      final route = summary.routePreview!;

      expect(route.routePoints.map((point) => point.label), [
        'Paris',
        'Oklahoma City',
        'Ankara',
        'Paris',
      ]);
      expect(route.routePoints.first.visitCount, 3);
      expect(route.routePoints.last.visitCount, 1);

      final atlas = pages
          .firstWhere(
            (page) =>
                page.spec.templateId == TravelBookTemplateId.summaryWorldMap,
          )
          .spec
          .blocks
          .whereType<MapBlock>()
          .single;
      expect(atlas.pins.map((pin) => pin.label), [
        'Paris',
        'Oklahoma City',
        'Ankara',
        'Paris',
      ]);
      expect(atlas.pins.first.visitCount, 3);
      expect(atlas.pins.last.visitCount, 1);
    });
  });
}

String _duplicatePlaceName(String id) {
  if (id.startsWith('paris')) return 'Paris';
  if (id == 'oklahoma') return 'Oklahoma City';
  return 'Ankara';
}

String _duplicateCountryId(String id) {
  if (id.startsWith('paris')) return 'FR';
  if (id == 'oklahoma') return 'US';
  return 'TR';
}

String _duplicateCountryName(String id) {
  if (id.startsWith('paris')) return 'France';
  if (id == 'oklahoma') return 'United States';
  return 'Turkey';
}

TravelBookEditorState _duplicatePlaceEditorState({
  bool includeReturnToParis = false,
}) {
  final stepIds = [
    'paris-1',
    'paris-2',
    'paris-3',
    'oklahoma',
    'ankara',
    if (includeReturnToParis) 'paris-return',
  ];
  return TravelBookEditorState(
    cover: const TravelBookCoverConfig(
      title: 'Duplicate Places',
      yearLabel: '2026',
    ),
    titlePage: const TravelBookTitlePageConfig(title: 'Duplicate Places'),
    settings: const TravelBookBookSettings(
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
    ),
    steps: [
      for (var i = 0; i < stepIds.length; i++)
        TravelBookEditorStepState(
          memoryId: stepIds[i],
          title: _duplicatePlaceName(stepIds[i]),
          countryId: _duplicateCountryId(stepIds[i]),
          countryName: _duplicateCountryName(stepIds[i]),
          placeName: _duplicatePlaceName(stepIds[i]),
          locationLabel:
              '${_duplicatePlaceName(stepIds[i])}, ${_duplicateCountryName(stepIds[i])}',
          note: 'A short stop.',
          dateLabel: 'May ${9 + i}, 2026',
          tripDayNumber: i + 1,
          allPhotoIds: ['dup-p$i'],
          pageGroups: [
            TravelBookPhotoPageGroup(id: 'dup-g$i', photoIds: ['dup-p$i']),
          ],
        ),
    ],
  );
}

List<SourceMemory> _duplicatePlaceMemories({
  bool includeReturnToParis = false,
}) {
  final data = [
    ('paris-1', 'Paris', 'FR', 'France', 48.8566, 2.3522, 'paris-place'),
    ('paris-2', 'Paris', 'FR', 'France', 48.8570, 2.3525, 'paris-place'),
    ('paris-3', 'Paris', 'FR', 'France', 48.8562, 2.3518, 'paris-place'),
    (
      'oklahoma',
      'Oklahoma City',
      'US',
      'United States',
      35.4676,
      -97.5164,
      'oklahoma-place',
    ),
    ('ankara', 'Ankara', 'TR', 'Turkey', 39.9334, 32.8597, 'ankara-place'),
    if (includeReturnToParis)
      ('paris-return', 'Paris', 'FR', 'France', 48.8566, 2.3522, 'paris-place'),
  ];
  return [
    for (var i = 0; i < data.length; i++)
      SourceMemory(
        id: data[i].$1,
        title: data[i].$2,
        note: 'A short stop.',
        date: DateTime.utc(2026, 5, 9 + i),
        poiName: data[i].$2,
        poiLat: data[i].$5,
        poiLon: data[i].$6,
        placeId: data[i].$7,
        placeName: data[i].$2,
        countryId: data[i].$3,
        countryName: data[i].$4,
      ),
  ];
}

Map<String, List<SourcePhoto>> _duplicatePhotosByMemory({
  bool includeReturnToParis = false,
}) {
  final ids = [
    'paris-1',
    'paris-2',
    'paris-3',
    'oklahoma',
    'ankara',
    if (includeReturnToParis) 'paris-return',
  ];
  return {
    for (var i = 0; i < ids.length; i++)
      ids[i]: [
        SourcePhoto(
          id: 'dup-p$i',
          memoryId: ids[i],
          localPath: '/tmp/dup-p$i.jpg',
          thumbnailPath: '/tmp/dup-p${i}_thumb.jpg',
          createdAt: DateTime.utc(2026, 5, 9 + i),
        ),
      ],
  };
}

Map<String, PhotoMetrics> _duplicatePhotoMetrics({
  bool includeReturnToParis = false,
}) {
  final count = includeReturnToParis ? 6 : 5;
  return {
    for (var i = 0; i < count; i++)
      'dup-p$i': PhotoMetrics(
        photoId: 'dup-p$i',
        width: 1200,
        height: 900,
        orientation: PhotoOrientation.landscape,
      ),
  };
}

class _FakePhotoRelevanceService extends TravelBookPhotoRelevanceService {
  final Map<String, PhotoRelevanceMetrics> scores;

  const _FakePhotoRelevanceService(this.scores);

  @override
  Map<String, PhotoRelevanceMetrics> scorePhotos({
    required List<TravelBookPhotoRelevanceCandidate> candidates,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    return {
      for (final candidate in candidates)
        if (scores[candidate.photo.id] != null)
          candidate.photo.id: scores[candidate.photo.id]!,
    };
  }
}

PhotoRelevanceMetrics _fakeRelevance({
  required double score,
  bool screenshot = false,
  bool document = false,
}) {
  return PhotoRelevanceMetrics(
    contextScore: 20,
    chapterCohesionScore: 15,
    naturalPhotoBoost: screenshot || document ? 0 : 18,
    screenshotPenalty: screenshot ? 24 : 0,
    documentPenalty: document ? 24 : 0,
    outlierPenalty: 0,
    finalScore: score,
    isLikelyScreenshot: screenshot,
    isLikelyDocument: document,
    pixelSignals: const PhotoPixelSignals(
      meanSaturation: 0.45,
      brightnessStdDev: 0.2,
      edgeDensity: 0.2,
      flatRegionRatio: 0.2,
      whiteCoverage: 0.1,
      dominantColorShare: 0.2,
    ),
  );
}

TripSummary _trip() {
  final now = DateTime.utc(2024, 9, 9);
  return TripSummary(
    id: 'trip-1',
    title: 'Singapore to Amsterdam',
    coverPhotoPath: null,
    createdAt: now,
    startDate: now,
    endDate: now.add(const Duration(days: 5)),
    memoryCount: 1,
    photoCount: 3,
    placeCount: 1,
    lastMemoryAt: now,
  );
}

TravelBookEditorState _editorState({
  required String note,
  required int photoCount,
  required int tripDayNumber,
  bool showClosingPage = true,
  String closingPageTitle = TravelBookBookSettings.defaultClosingPageTitle,
  String closingReflectionText =
      TravelBookBookSettings.defaultClosingReflectionText,
}) {
  final photoIds = [for (var i = 0; i < photoCount; i++) 'p${i + 1}'];
  return TravelBookEditorState(
    cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2024'),
    titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
    settings: TravelBookBookSettings(
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
      showClosingPage: showClosingPage,
      closingPageTitle: closingPageTitle,
      closingReflectionText: closingReflectionText,
    ),
    steps: [
      TravelBookEditorStepState(
        memoryId: 'memory-1',
        title: 'Singapore',
        countryId: 'SG',
        countryName: 'Singapore',
        placeName: 'Singapore',
        poiName: 'Changi Airport',
        locationLabel: 'Singapore',
        note: note,
        dateLabel: 'Sep 9, 2024',
        tripDayNumber: tripDayNumber,
        rating: 4,
        stepMeta: const TravelBookStepMetaSnapshot(
          weatherCode: 61,
          weatherLabel: 'Rain',
          temperatureC: 32,
          altitudeM: 31,
          enrichmentStatus: TravelBookStepEnrichmentStatus.complete,
        ),
        allPhotoIds: photoIds,
        pageGroups: [TravelBookPhotoPageGroup(id: 'g1', photoIds: photoIds)],
      ),
    ],
  );
}

List<SourceMemory> _memory() {
  return [
    SourceMemory(
      id: 'memory-1',
      title: 'Singapore',
      note: 'Departure day',
      rating: 4,
      date: DateTime.utc(2024, 9, 9),
      poiName: 'Changi Airport',
      poiLat: 1.3521,
      poiLon: 103.8198,
      placeId: 'sg-place',
      placeName: 'Singapore',
      countryId: 'SG',
      countryName: 'Singapore',
    ),
  ];
}

Map<String, List<SourcePhoto>> _photosByMemory(int count) {
  return {
    'memory-1': [
      for (var i = 0; i < count; i++)
        SourcePhoto(
          id: 'p${i + 1}',
          memoryId: 'memory-1',
          localPath: '/tmp/p${i + 1}.jpg',
          thumbnailPath: '/tmp/p${i + 1}_thumb.jpg',
          createdAt: DateTime.utc(2024, 9, 9, i),
        ),
    ],
  };
}

Map<String, PhotoMetrics> _photoMetrics(int count) {
  return {
    for (var i = 0; i < count; i++)
      'p${i + 1}': PhotoMetrics(
        photoId: 'p${i + 1}',
        width: i == 0 ? 1800 : 900,
        height: i == 0 ? 1100 : 1400,
        orientation: i == 0
            ? PhotoOrientation.landscape
            : PhotoOrientation.portrait,
      ),
  };
}
