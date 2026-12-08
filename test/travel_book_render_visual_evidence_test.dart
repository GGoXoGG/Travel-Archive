import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_color_utils.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

import 'support/travel_book_pdf_fonts.dart';

const _evidenceDirectory = String.fromEnvironment('TB_RENDER_EVIDENCE_DIR');

void main() {
  testWidgets('writes deterministic Travel Book PDF color evidence', (
    tester,
  ) async {
    final output = Directory(_evidenceDirectory);
    output.createSync(recursive: true);
    final fixtures = _fixtures();
    final pages = [
      for (final fixture in fixtures)
        if (fixture.spec.pageKind != TravelBookPageKind.memory) fixture.spec,
    ];

    final palettes = <String, TravelBookThemePack>{
      'light': withTravelBookPageColors(
        minimalTheme,
        pageBackgroundColorHex: '#FFF0C9',
        textColorHex: '#351700',
      ),
      'dark': withTravelBookPageColors(
        minimalTheme,
        pageBackgroundColorHex: '#17233B',
        textColorHex: '#FFF1C7',
      ),
      'neon_custom': withTravelBookPageColors(
        minimalTheme,
        pageBackgroundColorHex: '#B7FF00',
        textColorHex: '#123A8C',
      ),
    };

    for (final palette in palettes.entries) {
      final paletteOutput = Directory('${output.path}/${palette.key}');
      paletteOutput.createSync(recursive: true);
      final fonts = await tester.runAsync(
        () => loadRepositoryTravelBookPdfFonts(pages),
      );
      final pdfBytes = await tester.runAsync(
        () => const TravelBookRenderService().buildPdfBytes(
          pages: pages,
          theme: palette.value,
          localeTag: 'en',
          fonts: fonts,
        ),
      );
      expect(pdfBytes, isNotNull, reason: palette.key);
      File(
        '${paletteOutput.path}/travel_book_render_${palette.key}.pdf',
      ).writeAsBytesSync(pdfBytes!);
    }
  }, skip: _evidenceDirectory.isEmpty);
}

class _Fixture {
  final String name;
  final TravelBookPageSpec spec;

  const _Fixture(this.name, this.spec);
}

List<_Fixture> _fixtures() => [
  _Fixture(
    '01_cover',
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.cover,
      templateId: TravelBookTemplateId.coverHero,
      blocks: [
        BackgroundBlock(colorHex: '#F5F1E8'),
        TextBlock(field: 'title', generatedValue: 'Autumn Escape'),
        TextBlock(field: 'date', generatedValue: '2024'),
      ],
    ),
  ),
  _Fixture(
    '02_text',
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.quote,
      templateId: TravelBookTemplateId.quoteSimple,
      blocks: [
        BackgroundBlock(colorHex: '#FFFFFF'),
        TextBlock(
          field: 'quote',
          generatedValue:
              'Some places stay with you long after the route ends.',
        ),
      ],
    ),
  ),
  _Fixture(
    '02a_statistics_editorial_legacy_colors',
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.summary,
      templateId: TravelBookTemplateId.summaryEditorial,
      blocks: [
        BackgroundBlock(colorHex: '#FCF8F3'),
        SummaryEditorialBlock(
          brandPrimary: 'TRAVEL ARCHIVE',
          brandSecondary: 'TRAVEL BOOK',
          hero: SummaryEditorialHero(
            headlineLine1: '12 Days',
            headlineLine2Prefix: 'Across',
            headlineLine2Accent: '3 Countries',
            subline: 'From Istanbul to Rome',
          ),
          metrics: [
            SummaryEditorialMetric(
              key: 'days',
              icon: 'calendar',
              label: 'Days',
              value: '12',
            ),
            SummaryEditorialMetric(
              key: 'countries',
              icon: 'globe',
              label: 'Countries',
              value: '3',
            ),
            SummaryEditorialMetric(
              key: 'photos',
              icon: 'camera',
              label: 'Photos',
              value: '86',
            ),
          ],
          countries: SummaryEditorialCountries(
            label: 'COUNTRIES VISITED',
            items: [
              SummaryEditorialCountry(name: 'Turkey', countryId: 'TR'),
              SummaryEditorialCountry(name: 'Greece', countryId: 'GR'),
              SummaryEditorialCountry(name: 'Italy', countryId: 'IT'),
            ],
          ),
          bottomStats: [
            SummaryEditorialBottomStat(
              key: 'firstStop',
              icon: 'pin',
              label: 'FIRST STOP',
              value: 'Istanbul',
              detail: 'Turkey',
            ),
            SummaryEditorialBottomStat(
              key: 'lastStop',
              icon: 'pin',
              label: 'LAST STOP',
              value: 'Rome',
              detail: 'Italy',
            ),
          ],
          backgroundHex: '#FCF8F3',
          accentHex: '#6B2F42',
          textPrimaryHex: '#1D1718',
          textSecondaryHex: '#706662',
        ),
      ],
    ),
  ),
  _Fixture(
    '02b_statistics_countries_legacy_colors',
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.summary,
      templateId: TravelBookTemplateId.summaryCountriesStats,
      blocks: [
        BackgroundBlock(colorHex: '#FFFFFF'),
        TextBlock(field: 'title', generatedValue: 'Trip Summary'),
        CountryListBlock(
          heading: 'Countries',
          countries: ['Turkey', 'Greece', 'Italy'],
          countryIds: ['TR', 'GR', 'IT'],
        ),
        SummaryMetricBlock(icon: 'calendar', label: 'Days', value: '12'),
        SummaryMetricBlock(icon: 'camera', label: 'Photos', value: '86'),
        JourneyArcBlock(
          startLabel: 'Istanbul',
          endLabel: 'Rome',
          distanceLabel: '2,214 KM',
        ),
      ],
    ),
  ),
  _Fixture(
    '03_multi_photo',
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryDuo,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _missingPhoto(0, 'duo-a'),
        _missingPhoto(1, 'duo-b'),
        const TextBlock(field: 'title', generatedValue: 'Station Rituals'),
        const TextBlock(field: 'locationLabel', generatedValue: 'Berlin'),
      ],
    ),
  ),
  _Fixture(
    '04_atlas',
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.map,
      templateId: TravelBookTemplateId.summaryWorldMap,
      blocks: [
        BackgroundBlock(colorHex: '#123246'),
        MapBlock(
          pins: [
            MapPin(lat: 41.0082, lon: 28.9784, label: 'Istanbul', order: 0),
            MapPin(lat: 48.8566, lon: 2.3522, label: 'Paris', order: 1),
            MapPin(lat: 35.6762, lon: 139.6503, label: 'Tokyo', order: 2),
          ],
          viewportMode: TravelBookMapViewportMode.fullWorld,
        ),
      ],
    ),
  ),
  _Fixture(
    '05_closing',
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.closingSummary,
      templateId: TravelBookTemplateId.closingReflection,
      blocks: [
        BackgroundBlock(colorHex: '#F5F1E8'),
        TextBlock(field: 'title', generatedValue: 'Until the Next Journey'),
        TextBlock(field: 'date', generatedValue: '2026'),
        TextBlock(
          field: 'closingReflection',
          generatedValue: 'Every route remains a story worth keeping.',
        ),
      ],
    ),
  ),
  _Fixture(
    '06_cjk',
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.quote,
      templateId: TravelBookTemplateId.quoteSimple,
      blocks: [
        BackgroundBlock(colorHex: '#FFFFFF'),
        TextBlock(field: 'quote', generatedValue: '旅の記録 · 여행 기록 · 旅行书'),
      ],
    ),
  ),
  _Fixture(
    '07_long_text',
    const TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryNarrative,
      blocks: [
        BackgroundBlock(colorHex: '#FFFFFF'),
        TextBlock(field: 'title', generatedValue: 'Long Form Memory'),
        TextBlock(
          field: 'note',
          generatedValue:
              'This fixed fixture intentionally carries a longer paragraph so wrapping and line spacing remain visible in the regression evidence without using personal data.',
        ),
      ],
    ),
  ),
  _Fixture(
    '08_missing_photo',
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryHeroCaption,
      blocks: [
        const BackgroundBlock(colorHex: '#FFFFFF'),
        _missingPhoto(0, 'missing'),
        const TextBlock(field: 'title', generatedValue: 'Missing Photo'),
      ],
    ),
  ),
];

PhotoBlock _missingPhoto(int slot, String id) => PhotoBlock(
  photoId: id,
  localPath: '/definitely-missing/$id.jpg',
  thumbnailPath: '/definitely-missing/$id-thumb.jpg',
  width: 1600,
  height: 900,
  aspectRatio: 1600 / 900,
  slot: slot,
);
