import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_adaptive_memory_page_validator.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/rendering/travel_book_page_resolver.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_page_preview_card.dart';

import 'support/travel_book_pdf_fonts.dart';

void main() {
  group('TravelBookRenderService', () {
    final specs = _sampleSpecs();
    final variantSpecs = _variantSpecs();

    testWidgets('builds PDF bytes for all V1 templates', (tester) async {
      final fonts = await tester.runAsync(
        () => loadRepositoryTravelBookPdfFonts(specs),
      );
      final bytes = await tester.runAsync(
        () => const TravelBookRenderService().buildPdfBytes(
          pages: specs,
          theme: minimalTheme,
          localeTag: 'en',
          fonts: fonts,
        ),
      );

      expect(bytes, isNotNull);
      final resolvedBytes = bytes!;
      expect(resolvedBytes.length, greaterThan(1000));
      expect(String.fromCharCodes(resolvedBytes.take(5)), '%PDF-');
    });

    testWidgets('preserves PDF page cardinality and page-format objects', (
      tester,
    ) async {
      final pages = [specs.first, ...specs.take(4), specs.last];
      final fonts = await tester.runAsync(
        () => loadRepositoryTravelBookPdfFonts(pages),
      );
      final bytes = await tester.runAsync(
        () => const TravelBookRenderService().buildPdfBytes(
          pages: pages,
          theme: minimalTheme,
          localeTag: 'en',
          fonts: fonts,
        ),
      );

      expect(bytes, isNotNull);
      final pdfSource = String.fromCharCodes(bytes!);
      expect(
        RegExp(r'/Type\s*/Page(?!s)\b').allMatches(pdfSource).length,
        pages.length,
      );
      expect(pdfSource, contains('/MediaBox'));
    });

    testWidgets('120-page vector book exports page-at-a-time', (tester) async {
      final pages = <TravelBookPageSpec>[
        for (var index = 0; index < 120; index++)
          TravelBookPageSpec(
            pageKind: TravelBookPageKind.quote,
            templateId: TravelBookTemplateId.quoteSimple,
            blocks: [
              const BackgroundBlock(colorHex: '#FFFFFF'),
              TextBlock(
                field: 'quote',
                generatedValue: 'Deterministic page ${index + 1}',
              ),
            ],
          ),
      ];
      final fonts = await tester.runAsync(
        () => loadRepositoryTravelBookPdfFonts(pages),
      );
      final stopwatch = Stopwatch()..start();
      final bytes = await tester.runAsync(
        () => const TravelBookRenderService().buildPdfBytes(
          pages: pages,
          theme: minimalTheme,
          localeTag: 'en',
          fonts: fonts,
        ),
      );
      stopwatch.stop();
      expect(bytes, isNotNull);
      final pdfSource = String.fromCharCodes(bytes!);
      expect(
        RegExp(r'/Type\s*/Page(?!s)\b').allMatches(pdfSource).length,
        pages.length,
      );
      debugPrint(
        'TRAVEL_BOOK_120_PAGE_PDF ms=${stopwatch.elapsedMilliseconds} '
        'bytes=${bytes.length}',
      );
    });

    testWidgets('CJK, Turkish and Latin copy render through preview and PDF', (
      tester,
    ) async {
      const scripts = <(String, String)>[
        ('tr-TR', 'İstanbul: ş, ğ, ı, ç, ö, ü'),
        ('de-DE', 'Köln: Straße und Grüße'),
        ('ja-JP', '旅の記録'),
        ('ko-KR', '여행 기록'),
        ('zh-Hans', '旅行书'),
      ];
      final pages = [
        for (final script in scripts)
          TravelBookPageSpec(
            pageKind: TravelBookPageKind.quote,
            templateId: TravelBookTemplateId.quoteSimple,
            blocks: [
              const BackgroundBlock(colorHex: '#FFFFFF'),
              TextBlock(field: 'quote', generatedValue: script.$2),
            ],
          ),
      ];
      final fonts = await tester.runAsync(
        () => loadRepositoryTravelBookPdfFonts(pages),
      );
      expect(fonts!.fallback, hasLength(3));
      final pdfBytes = await tester.runAsync(
        () => const TravelBookRenderService().buildPdfBytes(
          pages: pages,
          theme: minimalTheme,
          localeTag: 'en',
          fonts: fonts,
        ),
      );
      expect(pdfBytes, isNotNull);
      expect(pdfBytes!.length, greaterThan(1000));

      for (var index = 0; index < pages.length; index++) {
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(scripts[index].$1.split('-').first),
            home: Scaffold(
              body: TravelBookPagePreviewCard(
                spec: pages[index],
                theme: minimalTheme,
                localeTag: scripts[index].$1,
                compact: false,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: scripts[index].$1);
        expect(find.text(scripts[index].$2), findsOneWidget);
      }
    });

    testWidgets('preview cards render all V1 templates without exceptions', (
      tester,
    ) async {
      for (final spec in specs) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 180,
                  child: TravelBookPagePreviewCard(
                    spec: spec,
                    theme: minimalTheme,
                    localeTag: 'en',
                    compact: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(tester.takeException(), isNull, reason: spec.templateId.name);
        expect(find.byType(TravelBookPagePreviewCard), findsOneWidget);
      }
    });

    testWidgets('manual text page follows the current appearance colors', (
      tester,
    ) async {
      const currentBackground = Color(0xFF102030);
      const currentText = Color(0xFFF4EEDD);
      const spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.quote,
        templateId: TravelBookTemplateId.quoteSimple,
        blocks: [
          BackgroundBlock(colorHex: '#FFFFFF'),
          TextBlock(field: 'title', generatedValue: 'Remembered'),
          TextBlock(field: 'quote', generatedValue: 'Only this text'),
        ],
      );
      final theme = minimalTheme.copyWith(
        colors: const ThemeColorTokens(
          background: '#102030',
          surface: '#203040',
          textPrimary: '#F4EEDD',
          textSecondary: '#C8C2B4',
          accent: '#8C6A47',
          divider: '#405060',
          coverBackground: '#2A221C',
          coverText: '#FCF8F3',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TravelBookPagePreviewCard(spec: spec, theme: theme),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester
            .widgetList<ColoredBox>(find.byType(ColoredBox))
            .any((box) => box.color == currentBackground),
        isTrue,
      );
      final text = tester.widget<Text>(find.text('Only this text'));
      expect(text.style?.color, currentText);
      expect(find.text('Remembered'), findsNothing);
    });

    testWidgets('compact WYSIWYG thumbnails scale without device overflows', (
      tester,
    ) async {
      for (final spec in _overflowRegressionSpecs()) {
        for (final width in <double>[220, 96]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: width,
                    child: TravelBookPagePreviewCard(
                      spec: spec,
                      theme: minimalTheme,
                      localeTag: 'en',
                      compact: true,
                      aspectRatio: 297 / 210,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          expect(
            tester.takeException(),
            isNull,
            reason: '${spec.templateId.name} at $width px',
          );
        }
      }
    });

    testWidgets('summary and atlas previews use export-scale WYSIWYG canvas', (
      tester,
    ) async {
      for (final spec in _summaryAtlasRegressionSpecs()) {
        for (final bookStyle in <bool>[false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 320,
                    child: TravelBookPagePreviewCard(
                      spec: spec,
                      theme: minimalTheme,
                      localeTag: 'en',
                      compact: !bookStyle,
                      bookStyle: bookStyle,
                      aspectRatio: 297 / 210,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          expect(
            tester.takeException(),
            isNull,
            reason: '${spec.templateId.name}, bookStyle=$bookStyle',
          );
          expect(find.byType(FittedBox), findsOneWidget);
          final customPaintSizes = [
            for (final element in find.byType(CustomPaint).evaluate())
              (element.renderObject! as RenderBox).size,
          ];
          expect(
            customPaintSizes.any((size) => size.width >= 2000),
            isTrue,
            reason: '${spec.templateId.name}, bookStyle=$bookStyle',
          );
        }
      }
    });

    testWidgets('preview and PDF render layout variants without exceptions', (
      tester,
    ) async {
      final fonts = await tester.runAsync(
        () => loadRepositoryTravelBookPdfFonts(variantSpecs),
      );
      final bytes = await tester.runAsync(
        () => const TravelBookRenderService().buildPdfBytes(
          pages: variantSpecs,
          theme: minimalTheme,
          localeTag: 'en',
          fonts: fonts,
        ),
      );

      expect(bytes, isNotNull);
      expect(bytes!.length, greaterThan(1000));

      for (final spec in variantSpecs) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 180,
                  child: TravelBookPagePreviewCard(
                    spec: spec,
                    theme: minimalTheme,
                    localeTag: 'en',
                    compact: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          tester.takeException(),
          isNull,
          reason: spec.layoutVariant?.name,
        );
      }
    });

    testWidgets(
      'every adaptive distribution and layout uses thumbnail-first bounded preview media',
      (tester) async {
        final cases = _thumbnailPreviewCoverageSpecs();
        expect(cases, isNotEmpty);

        for (final decodeWidth in <int>[1440, 384]) {
          for (final spec in cases) {
            final photoCount = const TravelBookPageResolver()
                .resolve(spec)
                .photos
                .length;
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: decodeWidth == 384 ? 96 : 620,
                      child: TravelBookPagePreviewCard(
                        spec: spec,
                        theme: minimalTheme,
                        localeTag: 'en',
                        compact: decodeWidth == 384,
                        bookStyle: true,
                        photoDecodeWidth: decodeWidth,
                        aspectRatio: 297 / 210,
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(
              tester.takeException(),
              isNull,
              reason:
                  '${spec.templateId.name}/${spec.layoutVariant?.name}/$photoCount photos @$decodeWidth',
            );
            final images = tester
                .widgetList<Image>(find.byType(Image))
                .toList(growable: false);
            expect(
              images,
              hasLength(photoCount),
              reason:
                  '${spec.layoutVariant?.name}/$photoCount photos @$decodeWidth',
            );
            for (final image in images) {
              expect(image.image, isA<ResizeImage>());
              final resized = image.image as ResizeImage;
              expect(resized.width, decodeWidth);
              expect(resized.imageProvider, isA<FileImage>());
              expect(
                (resized.imageProvider as FileImage).file.path,
                'assets/brand/memory_map_final_logo.png',
              );
            }
          }
        }
      },
    );

    testWidgets('preview cover renders portrait and no-photo poster variants', (
      tester,
    ) async {
      final previewSpecs = [
        TravelBookPageSpec(
          pageKind: TravelBookPageKind.cover,
          templateId: TravelBookTemplateId.coverHero,
          blocks: [
            const BackgroundBlock(colorHex: '#F5F1E8'),
            _portraitPhoto(slot: 0, photoId: 'cover-portrait'),
            const TextBlock(field: 'title', generatedValue: 'Portrait Cover'),
            const TextBlock(field: 'date', generatedValue: '2024'),
          ],
        ),
        const TravelBookPageSpec(
          pageKind: TravelBookPageKind.cover,
          templateId: TravelBookTemplateId.coverHero,
          blocks: [
            BackgroundBlock(colorHex: '#1F2937'),
            TextBlock(field: 'title', generatedValue: 'No Photo Cover'),
            TextBlock(field: 'date', generatedValue: '2024'),
          ],
        ),
      ];

      for (final spec in previewSpecs) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 240,
                  child: TravelBookPagePreviewCard(
                    spec: spec,
                    theme: modernMagazineTheme,
                    localeTag: 'en',
                    compact: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull, reason: spec.blocks.toString());
      }
    });

    testWidgets('cover uses one source as cover backdrop and contained hero', (
      tester,
    ) async {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.cover,
        templateId: TravelBookTemplateId.coverHero,
        blocks: [
          const BackgroundBlock(colorHex: '#F5F1E8'),
          _portraitPhoto(slot: 0, photoId: 'cover-dual-layer'),
          const TextBlock(field: 'title', generatedValue: 'Selected Memories'),
          const TextBlock(field: 'date', generatedValue: '2024'),
          const TextBlock(field: 'subtitle', generatedValue: 'Linz → Andorra'),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 594,
              height: 420,
              child: TravelBookPagePreviewCard(
                spec: spec,
                theme: modernMagazineTheme,
                localeTag: 'en',
                compact: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final fits = tester
          .widgetList<Image>(find.byType(Image))
          .map((image) => image.fit);
      expect(fits, containsAll(<BoxFit>[BoxFit.cover, BoxFit.contain]));
      expect(find.text('TRAVEL ARCHIVE'), findsNothing);
      expect(find.text('Linz → Andorra'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'mirrored story reverses photo and text positions and exports to PDF',
      (tester) async {
        final original = _weatherStorySpec(
          iconKey: 'clear',
          temperatureLabel: '16°C',
        );
        final mirrored = TravelBookPageSpec(
          pageKind: original.pageKind,
          templateId: original.templateId,
          layoutVariant: TravelBookLayoutVariant.singlePhotoStoryReversed,
          blocks: original.blocks,
        );
        for (final spec in [original, mirrored]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 420,
                  height: 297,
                  child: const TravelBookRenderService().buildPreviewBody(
                    spec: spec,
                    theme: minimalTheme,
                    compact: true,
                    localeTag: 'en',
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          final text = find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_PreviewStoryTextColumn',
          );
          final photo = find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_PreviewPhotoBlock',
          );
          expect(text, findsOneWidget);
          expect(photo, findsOneWidget);
          expect(
            tester.getTopLeft(photo).dx > tester.getTopLeft(text).dx,
            spec == original,
          );
          expect(tester.takeException(), isNull);
        }
        final fonts = await tester.runAsync(
          () => loadRepositoryTravelBookPdfFonts([original, mirrored]),
        );
        final bytes = await tester.runAsync(
          () => const TravelBookRenderService().buildPdfBytes(
            pages: [original, mirrored],
            theme: minimalTheme,
            localeTag: 'en',
            fonts: fonts,
          ),
        );
        expect(bytes, isNotNull);
        expect(String.fromCharCodes(bytes!.take(5)), '%PDF-');
      },
    );

    testWidgets('weather badge renders line icons in preview', (tester) async {
      for (final iconKey in <String>['clear', 'rain']) {
        await _pumpWeatherPreview(
          tester,
          _weatherStorySpec(iconKey: iconKey, temperatureLabel: '16°C'),
        );

        expect(tester.takeException(), isNull, reason: iconKey);
        expect(find.byType(CustomPaint), findsWidgets);
        expect(find.textContaining('Çiseleme'), findsNothing);
        expect(find.textContaining('☔'), findsNothing);
        expect(find.textContaining('⛈'), findsNothing);
      }
    });

    testWidgets('weather badge hides when temperature is missing', (
      tester,
    ) async {
      await _pumpWeatherPreview(
        tester,
        _weatherStorySpec(iconKey: 'rain', temperatureLabel: null),
      );

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Çiseleme'), findsNothing);
    });

    testWidgets('weather badge shows temperature only without icon key', (
      tester,
    ) async {
      await _pumpWeatherPreview(
        tester,
        _weatherStorySpec(iconKey: null, temperatureLabel: '16°C'),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(CustomPaint), findsWidgets);
      expect(find.textContaining('Çiseleme'), findsNothing);
    });

    testWidgets('PDF weather rendering avoids platform emoji glyphs', (
      tester,
    ) async {
      final weatherSpecs = [
        _weatherStorySpec(iconKey: 'clear', temperatureLabel: '16°C'),
        _weatherStorySpec(iconKey: 'rain', temperatureLabel: '9°C'),
        _weatherStorySpec(iconKey: 'storm', temperatureLabel: null),
      ];
      final fonts = await tester.runAsync(
        () => loadRepositoryTravelBookPdfFonts(weatherSpecs),
      );
      final bytes = await tester.runAsync(
        () => const TravelBookRenderService().buildPdfBytes(
          pages: weatherSpecs,
          theme: minimalTheme,
          localeTag: 'en',
          fonts: fonts,
        ),
      );

      expect(bytes, isNotNull);
      expect(bytes!.length, greaterThan(1000));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });

    testWidgets('closing decoration asset is bundled for preview and PDF', (
      tester,
    ) async {
      final bytes = await tester.runAsync(
        () => rootBundle.load(
          TravelBookRenderService.closingEditorialDecorationAsset,
        ),
      );

      expect(bytes, isNotNull);
      expect(bytes!.lengthInBytes, greaterThan(1024));
    });

    testWidgets('long closing titles stay safe in compact preview', (
      tester,
    ) async {
      const longClosing = TravelBookPageSpec(
        pageKind: TravelBookPageKind.closingSummary,
        templateId: TravelBookTemplateId.closingReflection,
        blocks: [
          BackgroundBlock(colorHex: '#F5F1E8'),
          TextBlock(field: 'title', generatedValue: 'Grand Route Notes'),
          TextBlock(
            field: 'closingTitle',
            generatedValue:
                'The Very Long Final Chapter Of Our Cross Country Journey '
                'That Keeps Repeating Far Beyond The Authored Limit '
                'Without Ever Reaching A Natural Ending',
          ),
          TextBlock(
            field: 'closingReflection',
            generatedValue:
                'Every route tells a story. Every memory adds a new layer. '
                'Let these pages hold what matters so we can carry it forward. '
                'This intentionally oversized legacy reflection repeats to '
                'prove that compact preview rendering remains bounded. '
                'Every route tells a story. Every memory adds a new layer. '
                'Let these pages hold what matters so we can carry it forward. '
                'This intentionally oversized legacy reflection repeats to '
                'prove that compact preview rendering remains bounded.',
          ),
          TextBlock(field: 'date', generatedValue: '2026'),
          TextBlock(
            field: 'branding',
            generatedValue: 'Created with Travel Archive',
          ),
        ],
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 112,
                child: TravelBookPagePreviewCard(
                  spec: longClosing,
                  theme: minimalTheme,
                  localeTag: 'en',
                  compact: true,
                  aspectRatio: 297 / 210,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}

Future<void> _pumpWeatherPreview(
  WidgetTester tester,
  TravelBookPageSpec spec,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 420,
            child: TravelBookPagePreviewCard(
              spec: spec,
              theme: minimalTheme,
              localeTag: 'en',
              compact: true,
              aspectRatio: 297 / 210,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

TravelBookPageSpec _weatherStorySpec({
  required String? iconKey,
  required String? temperatureLabel,
}) {
  return _canonicalAdaptiveSpec(
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryOpener,
      blocks: [
        const BackgroundBlock(colorHex: '#F8FAFC'),
        _photo(slot: 0, photoId: 'weather-photo-${iconKey ?? 'none'}'),
        const StoryHeaderBlock(
          countryId: 'TR',
          countryName: 'Turkey',
          title: 'Weather Story',
          locationLabel: 'Istanbul · Turkey',
        ),
        StepMetaBlock(
          tripDayLabel: 'DAY 1',
          weatherLabel: 'Çiseleme',
          weatherCode: 61,
          weatherIconKey: iconKey,
          temperatureLabel: temperatureLabel,
        ),
        const TextBlock(
          field: 'note',
          generatedValue:
              'A clean weather badge should read as part of the book typography.',
        ),
      ],
    ),
  );
}

List<TravelBookPageSpec> _sampleSpecs() {
  final specs = <TravelBookPageSpec>[
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.cover,
      templateId: TravelBookTemplateId.coverHero,
      blocks: [
        const BackgroundBlock(colorHex: '#F5F1E8'),
        _photo(slot: 0, photoId: 'cover-photo'),
        const TextBlock(field: 'title', generatedValue: 'Autumn Escape'),
        const TextBlock(field: 'date', generatedValue: '2024'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.intro,
      templateId: TravelBookTemplateId.introWelcome,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'intro-avatar'),
        const TextBlock(field: 'title', generatedValue: 'Istanbul Weekend'),
        const TextBlock(field: 'author', generatedValue: 'Hsyn'),
        const TextBlock(field: 'date', generatedValue: 'October 12-13, 2024'),
        const TextBlock(
          field: 'subtitle',
          generatedValue:
              'A short book generated from step-first editor state.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.summary,
      templateId: TravelBookTemplateId.summaryInfographic,
      blocks: const [
        BackgroundBlock(colorHex: '#FFFFFF'),
        TextBlock(field: 'title', generatedValue: 'Trip Summary'),
        TextBlock(field: 'date', generatedValue: 'October 2024'),
        StatRowBlock(label: 'Memories', value: '12'),
        StatRowBlock(label: 'Photos', value: '44'),
        StatRowBlock(label: 'Countries', value: '2'),
        StatRowBlock(label: 'Days', value: '7'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.summary,
      templateId: TravelBookTemplateId.summaryCountriesStats,
      blocks: const [
        BackgroundBlock(colorHex: '#FFFFFF'),
        TextBlock(field: 'title', generatedValue: 'Trip Summary'),
        CountryListBlock(
          heading: 'Countries',
          countries: [
            'Turkey',
            'France',
            'Germany',
            'Spain',
            'Portugal',
            'Morocco',
          ],
          countryIds: ['TR', 'FR', 'DE', 'ES', 'PT', 'MA'],
          overflowCount: 4,
        ),
        SummaryMetricBlock(icon: 'calendar', label: 'Days', value: '21'),
        SummaryMetricBlock(icon: 'book', label: 'Memories', value: '14'),
        SummaryMetricBlock(icon: 'camera', label: 'Photos', value: '132'),
        SummaryMetricBlock(icon: 'pin', label: 'Places', value: '18'),
        JourneyArcBlock(
          startLabel: 'Istanbul',
          endLabel: 'Marrakesh',
          distanceLabel: '8,214 KM',
        ),
      ],
    ),
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.summary,
      templateId: TravelBookTemplateId.summaryEditorial,
      blocks: [
        BackgroundBlock(colorHex: '#FCF8F3'),
        SummaryEditorialBlock(
          brandPrimary: 'TRAVEL ARCHIVE',
          brandSecondary: 'TRAVEL BOOK',
          hero: SummaryEditorialHero(
            headlineLine1: '44 Days',
            headlineLine2Prefix: 'Across',
            headlineLine2Accent: '8 Countries',
            subline: 'From Paris to Amsterdam',
          ),
          metrics: [
            SummaryEditorialMetric(
              key: 'days',
              icon: 'calendar',
              label: 'Days',
              value: '44',
            ),
            SummaryEditorialMetric(
              key: 'countries',
              icon: 'globe',
              label: 'Countries',
              value: '8',
            ),
            SummaryEditorialMetric(
              key: 'places',
              icon: 'pin',
              label: 'Places',
              value: '16',
            ),
            SummaryEditorialMetric(
              key: 'memories',
              icon: 'book',
              label: 'Memories',
              value: '8',
            ),
            SummaryEditorialMetric(
              key: 'photos',
              icon: 'camera',
              label: 'Photos',
              value: '16',
            ),
            SummaryEditorialMetric(
              key: 'distance',
              icon: 'route',
              label: 'Total Distance',
              value: '25,759',
              secondaryValue: 'KM',
            ),
          ],
          countries: SummaryEditorialCountries(
            label: 'COUNTRIES VISITED',
            items: [
              SummaryEditorialCountry(name: 'France', countryId: 'FR'),
              SummaryEditorialCountry(name: 'Italy', countryId: 'IT'),
              SummaryEditorialCountry(name: 'Spain', countryId: 'ES'),
              SummaryEditorialCountry(name: 'Turkey', countryId: 'TR'),
              SummaryEditorialCountry(name: 'Czech Republic', countryId: 'CZ'),
              SummaryEditorialCountry(name: 'Greece', countryId: 'GR'),
              SummaryEditorialCountry(name: 'Japan', countryId: 'JP'),
              SummaryEditorialCountry(name: 'Netherlands', countryId: 'NL'),
            ],
          ),
          routePreview: SummaryEditorialRoutePreview(
            label: 'JOURNEY ROUTE',
            viewport: SummaryEditorialViewport.fullWorld,
            routePoints: [
              SummaryEditorialRoutePoint(
                lat: 48.8566,
                lon: 2.3522,
                label: 'Paris',
                order: 0,
              ),
              SummaryEditorialRoutePoint(
                lat: 41.9028,
                lon: 12.4964,
                label: 'Rome',
                order: 1,
              ),
              SummaryEditorialRoutePoint(
                lat: 41.0082,
                lon: 28.9784,
                label: 'Istanbul',
                order: 2,
              ),
              SummaryEditorialRoutePoint(
                lat: 35.6762,
                lon: 139.6503,
                label: 'Tokyo',
                order: 3,
              ),
              SummaryEditorialRoutePoint(
                lat: 52.3676,
                lon: 4.9041,
                label: 'Amsterdam',
                order: 4,
              ),
            ],
            previewStops: [
              SummaryEditorialStopPreview(
                memoryId: 'paris',
                label: 'Paris',
                countryName: 'France',
                countryId: 'FR',
                lat: 48.8566,
                lon: 2.3522,
                routeOrder: 0,
                isStart: true,
              ),
              SummaryEditorialStopPreview(
                memoryId: 'rome',
                label: 'Rome',
                countryName: 'Italy',
                countryId: 'IT',
                lat: 41.9028,
                lon: 12.4964,
                routeOrder: 1,
              ),
              SummaryEditorialStopPreview(
                memoryId: 'istanbul',
                label: 'Istanbul',
                countryName: 'Turkey',
                countryId: 'TR',
                lat: 41.0082,
                lon: 28.9784,
                routeOrder: 2,
              ),
              SummaryEditorialStopPreview(
                memoryId: 'tokyo',
                label: 'Tokyo',
                countryName: 'Japan',
                countryId: 'JP',
                lat: 35.6762,
                lon: 139.6503,
                routeOrder: 3,
              ),
              SummaryEditorialStopPreview(
                memoryId: 'amsterdam',
                label: 'Amsterdam',
                countryName: 'Netherlands',
                countryId: 'NL',
                lat: 52.3676,
                lon: 4.9041,
                routeOrder: 4,
                isEnd: true,
              ),
            ],
          ),
          bottomStats: [
            SummaryEditorialBottomStat(
              key: 'firstStop',
              icon: 'pin',
              label: 'FIRST STOP',
              value: 'Paris',
              detail: 'France',
            ),
            SummaryEditorialBottomStat(
              key: 'lastStop',
              icon: 'pin',
              label: 'LAST STOP',
              value: 'Amsterdam',
              detail: 'Netherlands',
            ),
            SummaryEditorialBottomStat(
              key: 'longestSegment',
              icon: 'route',
              label: 'LONGEST LEG',
              value: '11,204 KM',
              detail: 'Tokyo to Amsterdam',
            ),
            SummaryEditorialBottomStat(
              key: 'tripDates',
              icon: 'calendar',
              label: 'TRIP DATES',
              value: 'Apr 12 - May 25, 2024',
            ),
          ],
          backgroundHex: '#FCF8F3',
          accentHex: '#7A1F32',
          textPrimaryHex: '#181012',
          textSecondaryHex: '#6F6662',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryNarrative,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'narrative-photo'),
        const TextBlock(field: 'title', generatedValue: 'Narrative Step'),
        const TextBlock(field: 'locationLabel', generatedValue: 'Istanbul'),
        const TextBlock(field: 'date', generatedValue: 'October 12, 2024'),
        const TextBlock(
          field: 'note',
          generatedValue:
              'A longer narrative step page that uses the new memoryNarrative template id.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryFullBleed,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'memory-hero'),
        const TextBlock(field: 'title', generatedValue: 'Golden Hour Ferry'),
        const TextBlock(field: 'locationLabel', generatedValue: 'Istanbul'),
        const TextBlock(field: 'date', generatedValue: 'October 12, 2024'),
        const TextBlock(
          field: 'note',
          generatedValue: 'The city felt suspended between light and water.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryHeroCaption,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'memory-caption'),
        const TextBlock(field: 'title', generatedValue: 'Rain on the Window'),
        const TextBlock(field: 'locationLabel', generatedValue: 'Paris'),
        const TextBlock(field: 'date', generatedValue: 'October 15, 2024'),
        const TextBlock(
          field: 'note',
          generatedValue: 'A slow cafe stop between museum hours.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryDuo,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'duo-1'),
        _photo(slot: 1, photoId: 'duo-2'),
        const TextBlock(field: 'title', generatedValue: 'Station Rituals'),
        const TextBlock(field: 'locationLabel', generatedValue: 'Berlin'),
        const TextBlock(field: 'date', generatedValue: 'October 17, 2024'),
        const TextBlock(
          field: 'note',
          generatedValue: 'Tickets, coffee, and a platform full of noise.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryQuad,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'quad-1'),
            _photo(slot: 1, photoId: 'quad-2'),
            _photo(slot: 2, photoId: 'quad-3'),
            _photo(slot: 3, photoId: 'quad-4'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Four City Fragments'),
        const TextBlock(field: 'locationLabel', generatedValue: 'Europe'),
        const TextBlock(field: 'date', generatedValue: 'October 2024'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryQuad,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'six-1'),
            _photo(slot: 1, photoId: 'six-2'),
            _photo(slot: 2, photoId: 'six-3'),
            _photo(slot: 3, photoId: 'six-4'),
            _photo(slot: 4, photoId: 'six-5'),
            _photo(slot: 5, photoId: 'six-6'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Six Photo Grid'),
        const TextBlock(field: 'locationLabel', generatedValue: 'Turkey'),
        const TextBlock(field: 'date', generatedValue: 'October 2024'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.map,
      templateId: TravelBookTemplateId.mapSnapshot,
      blocks: const [
        BackgroundBlock(colorHex: '#FFFFFF'),
        TextBlock(field: 'title', generatedValue: 'Journey Map'),
        MapBlock(
          pins: [
            MapPin(lat: 41.0082, lon: 28.9784, label: 'Istanbul', order: 0),
            MapPin(lat: 48.8566, lon: 2.3522, label: 'Paris', order: 1),
            MapPin(lat: 52.52, lon: 13.405, label: 'Berlin', order: 2),
          ],
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.map,
      templateId: TravelBookTemplateId.summaryWorldMap,
      blocks: const [
        BackgroundBlock(colorHex: '#123246'),
        MapBlock(
          pins: [
            MapPin(lat: 41.0082, lon: 28.9784, label: 'Istanbul', order: 0),
            MapPin(lat: 48.8566, lon: 2.3522, label: 'Paris', order: 1),
            MapPin(lat: 31.6295, lon: -7.9811, label: 'Marrakesh', order: 2),
            MapPin(lat: -33.9249, lon: 18.4241, label: 'Cape Town', order: 3),
          ],
          viewportMode: TravelBookMapViewportMode.fullWorld,
          visualStyle: TravelBookMapVisualStyle.darkSatellite,
          showLabels: false,
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.quote,
      templateId: TravelBookTemplateId.quoteSimple,
      blocks: const [
        BackgroundBlock(colorHex: '#FFFFFF'),
        TextBlock(field: 'title', generatedValue: 'Remembered'),
        TextBlock(
          field: 'quote',
          generatedValue:
              'Some places stay with you long after the route ends.',
        ),
      ],
    ),
  ];
  return [for (final spec in specs) _canonicalAdaptiveSpec(spec)];
}

List<TravelBookPageSpec> _summaryAtlasRegressionSpecs() {
  return _sampleSpecs()
      .where(
        (spec) =>
            spec.templateId == TravelBookTemplateId.summaryEditorial ||
            spec.templateId == TravelBookTemplateId.summaryWorldMap,
      )
      .toList(growable: false);
}

List<TravelBookPageSpec> _overflowRegressionSpecs() {
  final specs = <TravelBookPageSpec>[
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryOpener,
      blocks: [
        const BackgroundBlock(colorHex: '#F8FAFC'),
        _portraitPhoto(slot: 0, photoId: 'overflow-story-opener'),
        const StoryHeaderBlock(
          countryId: 'TR',
          countryName: 'Turkey',
          title: 'Torellleel With A Long Device Title',
          locationLabel: 'Sivas · Turkey',
        ),
        const StepMetaBlock(
          tripDayLabel: 'DAY 1',
          weatherLabel: 'Çiseleme',
          weatherCode: 51,
          weatherIconKey: 'drizzle',
          temperatureLabel: '10°C',
          rating: 5,
        ),
        const TextBlock(
          field: 'note',
          generatedValue:
              'A compact generated preview should stay WYSIWYG without forcing '
              'the full editorial story layout into the tiny device thumbnail.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryHeroCaption,
      layoutVariant: TravelBookLayoutVariant.heroCaptionStory,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _portraitPhoto(slot: 0, photoId: 'overflow-hero-caption'),
        const TextBlock(field: 'title', generatedValue: 'Deneme'),
        const TextBlock(field: 'locationLabel', generatedValue: 'Sivas'),
        const TextBlock(field: 'date', generatedValue: '8 May 2026'),
        const TextBlock(field: 'note', generatedValue: 'Çiseleme 10°C.'),
      ],
    ),
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.back,
      templateId: TravelBookTemplateId.closingReflection,
      blocks: [
        BackgroundBlock(colorHex: '#F5F1E8'),
        TextBlock(field: 'title', generatedValue: '4838rkd'),
        TextBlock(field: 'subtitle', generatedValue: '8 May 2026'),
        TextBlock(
          field: 'branding',
          generatedValue: 'Created with Travel Archive',
        ),
      ],
    ),
  ];
  return [for (final spec in specs) _canonicalAdaptiveSpec(spec)];
}

PhotoBlock _photo({required int slot, required String photoId}) {
  return PhotoBlock(
    slot: slot,
    photoId: photoId,
    localPath: 'assets/brand/memory_map_final_logo.png',
    width: 1200,
    height: 800,
    aspectRatio: 1.5,
  );
}

PhotoBlock _portraitPhoto({required int slot, required String photoId}) {
  return PhotoBlock(
    slot: slot,
    photoId: photoId,
    localPath: 'assets/brand/memory_map_final_logo.png',
    width: 800,
    height: 1200,
    aspectRatio: 800 / 1200,
  );
}

List<TravelBookPageSpec> _variantSpecs() {
  final specs = <TravelBookPageSpec>[
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryDuo,
      layoutVariant: TravelBookLayoutVariant.duoStacked,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'duo-stacked-1'),
        _photo(slot: 1, photoId: 'duo-stacked-2'),
        const TextBlock(field: 'title', generatedValue: 'Stacked Duo'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryDuo,
      layoutVariant: TravelBookLayoutVariant.duoAsymmetric,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'duo-asym-1'),
        PhotoBlock(
          slot: 1,
          photoId: 'duo-asym-2',
          localPath: 'assets/brand/memory_map_final_logo.png',
          width: 800,
          height: 1400,
          aspectRatio: 0.57,
        ),
        const TextBlock(field: 'title', generatedValue: 'Asymmetric Duo'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryDuo,
      layoutVariant: TravelBookLayoutVariant.duoAsymmetricStrong,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'duo-strong-1'),
        PhotoBlock(
          slot: 1,
          photoId: 'duo-strong-2',
          localPath: 'assets/brand/memory_map_final_logo.png',
          width: 700,
          height: 1400,
          aspectRatio: 0.5,
        ),
        const TextBlock(
          field: 'title',
          generatedValue: 'Strong Asymmetric Duo',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryHeroCaption,
      layoutVariant: TravelBookLayoutVariant.heroCaptionEditorial,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'hero-editorial'),
        const TextBlock(field: 'title', generatedValue: 'Editorial Hero'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryHeroCaption,
      layoutVariant: TravelBookLayoutVariant.heroCaptionStory,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'hero-story'),
        const TextBlock(field: 'title', generatedValue: 'Story Hero'),
        const TextBlock(
          field: 'note',
          generatedValue: 'A text-forward caption.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryTrio,
      layoutVariant: TravelBookLayoutVariant.trioHeroTop,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'trio-1'),
            _photo(slot: 1, photoId: 'trio-2'),
            _photo(slot: 2, photoId: 'trio-3'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Hero Top Trio'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryTrio,
      layoutVariant: TravelBookLayoutVariant.trioBalanced,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'trio-balanced-1'),
            _photo(slot: 1, photoId: 'trio-balanced-2'),
            _photo(slot: 2, photoId: 'trio-balanced-3'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Balanced Trio'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryDuo,
      layoutVariant: TravelBookLayoutVariant.duoPhotoCaption,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'duo-caption-1'),
        _photo(slot: 1, photoId: 'duo-caption-2'),
        const TextBlock(field: 'title', generatedValue: 'Caption Duo'),
        const TextBlock(
          field: 'note',
          generatedValue: 'A story-oriented duo variant.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryTrio,
      layoutVariant: TravelBookLayoutVariant.trioTextAssist,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'trio-text-1'),
            _photo(slot: 1, photoId: 'trio-text-2'),
            _photo(slot: 2, photoId: 'trio-text-3'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Text Assist Trio'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryQuad,
      layoutVariant: TravelBookLayoutVariant.quadHeroTop,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'quad-hero-1'),
            _photo(slot: 1, photoId: 'quad-hero-2'),
            _photo(slot: 2, photoId: 'quad-hero-3'),
            _photo(slot: 3, photoId: 'quad-hero-4'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Hero Top Quad'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryQuad,
      layoutVariant: TravelBookLayoutVariant.quadHeroPlus3,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'quad-plus-1'),
            _photo(slot: 1, photoId: 'quad-plus-2'),
            _photo(slot: 2, photoId: 'quad-plus-3'),
            _photo(slot: 3, photoId: 'quad-plus-4'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Hero Plus Three'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryQuad,
      layoutVariant: TravelBookLayoutVariant.quadDense,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'quad-dense-1'),
            _photo(slot: 1, photoId: 'quad-dense-2'),
            _photo(slot: 2, photoId: 'quad-dense-3'),
            _photo(slot: 3, photoId: 'quad-dense-4'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Dense Quad'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryQuad,
      layoutVariant: TravelBookLayoutVariant.quadCurated,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'quad-curated-1'),
            _photo(slot: 1, photoId: 'quad-curated-2'),
            _photo(slot: 2, photoId: 'quad-curated-3'),
            _photo(slot: 3, photoId: 'quad-curated-4'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Curated Quad'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.sectionDivider,
      templateId: TravelBookTemplateId.sectionDividerCity,
      layoutVariant: TravelBookLayoutVariant.sectionSummaryHeavy,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _photo(slot: 0, photoId: 'section-photo'),
        const TextBlock(field: 'chapterTitle', generatedValue: 'Rome'),
        const TextBlock(
          field: 'chapterDate',
          generatedValue: 'October 15-16, 2024',
        ),
        const TextBlock(
          field: 'chapterSummary',
          generatedValue:
              'A summary-heavy opener that should render differently.',
        ),
        const TextBlock(
          field: 'chapterStats',
          generatedValue: '3 memories - 8 photos',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.highlights,
      templateId: TravelBookTemplateId.highlightsMosaic,
      layoutVariant: TravelBookLayoutVariant.highlightsFour,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'highlight-four-1'),
            _photo(slot: 1, photoId: 'highlight-four-2'),
            _photo(slot: 2, photoId: 'highlight-four-3'),
            _photo(slot: 3, photoId: 'highlight-four-4'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Highlights Four'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.highlights,
      templateId: TravelBookTemplateId.highlightsMosaic,
      layoutVariant: TravelBookLayoutVariant.highlightsThree,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'highlight-three-1'),
            _photo(slot: 1, photoId: 'highlight-three-2'),
            _photo(slot: 2, photoId: 'highlight-three-3'),
          ],
        ),
        const TextBlock(field: 'title', generatedValue: 'Highlights Three'),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.closingSummary,
      templateId: TravelBookTemplateId.closingReflection,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        const TextBlock(field: 'title', generatedValue: 'Closing Reflection'),
        const TextBlock(
          field: 'subtitle',
          generatedValue: 'Most captured: Rome',
        ),
        const TextBlock(
          field: 'branding',
          generatedValue: 'Made with Travel Archive',
        ),
        PhotoGridBlock(
          photos: [
            _photo(slot: 0, photoId: 'closing-strip-1'),
            _photo(slot: 1, photoId: 'closing-strip-2'),
            _photo(slot: 2, photoId: 'closing-strip-3'),
          ],
        ),
      ],
    ),
  ];
  return [for (final spec in specs) _canonicalAdaptiveSpec(spec)];
}

TravelBookPageSpec _canonicalAdaptiveSpec(TravelBookPageSpec spec) {
  if (!TravelBookAdaptiveMemoryPageValidator.adaptiveTemplates.contains(
    spec.templateId,
  )) {
    return spec;
  }
  final photos = <PhotoBlock>[
    for (final block in spec.blocks)
      if (block is PhotoBlock)
        block
      else if (block is PhotoGridBlock)
        ...block.photos,
  ]..sort((a, b) => a.slot.compareTo(b.slot));
  final title = spec.blocks
      .whereType<TextBlock>()
      .where((block) => block.field == 'title')
      .map((block) => block.displayValue.trim())
      .firstOrNull;
  final location = spec.blocks
      .whereType<TextBlock>()
      .where((block) => block.field == 'locationLabel')
      .map((block) => block.displayValue.trim())
      .firstOrNull;
  final hasNarrative = spec.blocks.whereType<TextBlock>().any(
    (block) => block.field == 'note' && block.displayValue.trim().isNotEmpty,
  );
  TravelBookPhotoLayoutPlan? plan;
  if (photos.isNotEmpty &&
      spec.templateId != TravelBookTemplateId.memoryStoryOpener) {
    const solver = TravelBookMemoryLayoutSolver();
    final compatible = solver.editorCompatiblePlans(
      aspectRatios: [for (final photo in photos) photo.aspectRatio],
    );
    plan = compatible.firstWhere(
      (candidate) => candidate.variant == spec.layoutVariant,
      orElse: () => compatible.first,
    );
  }
  final blocks = <TravelBookBlockSpec>[
    for (final block in spec.blocks)
      if (block is! StoryHeaderBlock && block is! PhotoLayoutBlock) block,
    StoryHeaderBlock(
      title: title?.isNotEmpty == true ? title! : 'Memory',
      locationLabel: location?.isNotEmpty == true ? location : null,
    ),
    if (plan != null)
      PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        planId: const TravelBookMemoryLayoutSolver().planIdFor(plan),
        stageAspectRatio: plan.stageAspectRatio,
        debugLabel: plan.debugLabel,
        totalCost: plan.totalCost,
        rects: [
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
  ];
  return TravelBookPageSpec(
    pageKind: spec.pageKind,
    templateId: spec.templateId,
    layoutVariant: photos.length == 1
        ? (spec.layoutVariant ??
              (hasNarrative
                  ? TravelBookLayoutVariant.heroCaptionStory
                  : TravelBookLayoutVariant.heroCaptionCompact))
        : (plan?.variant ?? spec.layoutVariant),
    blocks: blocks,
  );
}

List<TravelBookPageSpec> _thumbnailPreviewCoverageSpecs() {
  const solver = TravelBookMemoryLayoutSolver();
  const ratios = <double>[1.5, 0.72, 1.0, 1.82, 0.64, 1.24];
  final specs = <TravelBookPageSpec>[];

  for (var photoCount = 1; photoCount <= 6; photoCount++) {
    final photos = <PhotoBlock>[
      for (var slot = 0; slot < photoCount; slot++)
        PhotoBlock(
          slot: slot,
          photoId: 'thumbnail-only-$photoCount-$slot',
          localPath: '/definitely-missing/travel-book-original-$slot.jpg',
          thumbnailPath: 'assets/brand/memory_map_final_logo.png',
          width: (ratios[slot] * 1000).round(),
          height: 1000,
          aspectRatio: ratios[slot],
        ),
    ];
    final templateId = switch (photoCount) {
      1 => TravelBookTemplateId.memoryHeroCaption,
      2 => TravelBookTemplateId.memoryDuo,
      3 => TravelBookTemplateId.memoryTrio,
      _ => TravelBookTemplateId.memoryQuad,
    };
    final plans = solver.editorCompatiblePlans(
      aspectRatios: ratios.take(photoCount).toList(growable: false),
    );
    expect(plans, isNotEmpty, reason: '$photoCount-photo coverage plans');

    for (final plan in plans) {
      final variants = photoCount == 1
          ? const <TravelBookLayoutVariant>[
              TravelBookLayoutVariant.heroCaptionCompact,
              TravelBookLayoutVariant.heroCaptionEditorial,
              TravelBookLayoutVariant.heroCaptionStory,
            ]
          : <TravelBookLayoutVariant>[plan.variant!];
      for (final variant in variants) {
        specs.add(
          TravelBookPageSpec(
            pageKind: TravelBookPageKind.memory,
            templateId: templateId,
            layoutVariant: variant,
            blocks: <TravelBookBlockSpec>[
              const BackgroundBlock(colorHex: '#FFFFFF'),
              if (photoCount == 1)
                photos.single
              else
                PhotoGridBlock(photos: photos),
              const StoryHeaderBlock(title: 'Thumbnail preview coverage'),
              PhotoLayoutBlock(
                solverVersion:
                    TravelBookMemoryLayoutSolver.currentSolverVersion,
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
          ),
        );
      }
    }

    // Pagination still emits the legacy-named 1up...6up templates for manual
    // page distribution. They use a separate renderer from the adaptive
    // solver layouts, so keep the same thumbnail/decode contract under test.
    final galleryTemplate = switch (photoCount) {
      1 => TravelBookTemplateId.memoryGallery1up,
      2 => TravelBookTemplateId.memoryGallery2up,
      3 => TravelBookTemplateId.memoryGallery3up,
      4 => TravelBookTemplateId.memoryGallery4up,
      5 => TravelBookTemplateId.memoryGallery5up,
      _ => TravelBookTemplateId.memoryGallery6up,
    };
    specs.add(
      TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: galleryTemplate,
        blocks: <TravelBookBlockSpec>[
          const BackgroundBlock(colorHex: '#FFFFFF'),
          if (photoCount >= 4) PhotoGridBlock(photos: photos) else ...photos,
        ],
      ),
    );
  }
  return specs;
}
