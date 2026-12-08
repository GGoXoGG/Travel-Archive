import 'package:flutter_test/flutter_test.dart';

import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';

void main() {
  group('TravelBookPageSpec JSON round-trip', () {
    test('basic cover page spec round-trips via JSON', () {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.cover,
        templateId: TravelBookTemplateId.coverHero,
        blocks: [
          const BackgroundBlock(colorHex: '#0F172A', gradientEndHex: '#1E293B'),
          const PhotoBlock(
            slot: 0,
            photoId: 'photo-001',
            localPath: '/photos/sunset.jpg',
            thumbnailPath: '/thumbnails/sunset_thumb.jpg',
            width: 1920,
            height: 1080,
            aspectRatio: 1.77,
          ),
          const TextBlock(field: 'title', generatedValue: 'Istanbul 2024'),
          const TextBlock(
            field: 'subtitle',
            generatedValue: 'A journey through time',
          ),
          const TextBlock(field: 'date', generatedValue: 'October 12-18, 2024'),
        ],
      );

      final json = spec.toJsonString();
      final restored = TravelBookPageSpec.fromJsonString(json);

      expect(restored.pageKind, spec.pageKind);
      expect(restored.templateId, spec.templateId);
      expect(restored.blocks.length, spec.blocks.length);
      expect(restored, spec);
    });

    test('memory page with photo grid round-trips', () {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryQuad,
        blocks: [
          const TextBlock(field: 'title', generatedValue: 'Blue Mosque'),
          const TextBlock(
            field: 'locationLabel',
            generatedValue: 'Istanbul · Turkey',
          ),
          PhotoGridBlock(
            photos: List.generate(
              4,
              (i) => PhotoBlock(
                slot: i,
                photoId: 'photo-$i',
                localPath: '/photos/photo_$i.jpg',
                width: 800,
                height: 600,
                aspectRatio: 1.33,
              ),
            ),
          ),
        ],
      );

      final json = spec.toJsonString();
      final restored = TravelBookPageSpec.fromJsonString(json);

      expect(restored, spec);
      expect(restored.blocks[2], isA<PhotoGridBlock>());
      final grid = restored.blocks[2] as PhotoGridBlock;
      expect(grid.photos.length, 4);
    });

    test(
      'resolved adaptive photo geometry round-trips without precision loss',
      () {
        const layout = PhotoLayoutBlock(
          solverVersion: 3,
          planId: 'v3:duo_side_by_side',
          stageAspectRatio: 1.46,
          debugLabel: 'duo_side_by_side',
          totalCost: 0.42,
          rects: [
            PhotoLayoutRectSpec(
              slot: 0,
              left: 0.08,
              top: 0.04,
              width: 0.29,
              height: 0.82,
            ),
            PhotoLayoutRectSpec(
              slot: 1,
              left: 0.57,
              top: 0.04,
              width: 0.29,
              height: 0.82,
            ),
          ],
        );
        final spec = TravelBookPageSpec(
          pageKind: TravelBookPageKind.memory,
          templateId: TravelBookTemplateId.memoryDuo,
          layoutVariant: TravelBookLayoutVariant.duoSideBySide,
          blocks: [
            const PhotoBlock(
              slot: 0,
              photoId: 'a',
              localPath: '/a.jpg',
              width: 900,
              height: 1600,
              aspectRatio: 0.5625,
            ),
            const PhotoBlock(
              slot: 1,
              photoId: 'b',
              localPath: '/b.jpg',
              width: 900,
              height: 1600,
              aspectRatio: 0.5625,
            ),
            layout,
          ],
        );

        final restored = TravelBookPageSpec.fromJsonString(spec.toJsonString());

        expect(restored, spec);
        expect(restored.blocks.whereType<PhotoLayoutBlock>(), hasLength(1));
        final restoredLayout = restored.blocks
            .whereType<PhotoLayoutBlock>()
            .single;
        expect(restoredLayout, layout);
        expect(restoredLayout.planId, 'v3:duo_side_by_side');
      },
    );

    test('text block user override survives round trip', () {
      const original = TextBlock(field: 'title', generatedValue: 'Auto Title');

      final edited = original.withUserOverride('My Custom Title');
      expect(edited.displayValue, 'My Custom Title');
      expect(edited.source, 'user');
      expect(edited.generatedValue, 'Auto Title');

      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryFullBleed,
        blocks: [edited],
      );

      final json = spec.toJsonString();
      final restored = TravelBookPageSpec.fromJsonString(json);
      final restoredBlock = restored.blocks[0] as TextBlock;

      expect(restoredBlock.generatedValue, 'Auto Title');
      expect(restoredBlock.userOverride, 'My Custom Title');
      expect(restoredBlock.source, 'user');
      expect(restoredBlock.displayValue, 'My Custom Title');
    });

    test('reset to generated clears user override', () {
      const edited = TextBlock(
        field: 'note',
        generatedValue: 'Auto note',
        userOverride: 'User note',
        source: 'user',
      );

      final reset = edited.resetToGenerated();
      expect(reset.userOverride, isNull);
      expect(reset.source, 'generated');
      expect(reset.displayValue, 'Auto note');
    });

    test('map block with pins round-trips', () {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.map,
        templateId: TravelBookTemplateId.mapSnapshot,
        blocks: [
          const MapBlock(
            pins: [
              MapPin(lat: 41.0082, lon: 28.9784, label: 'Istanbul', order: 0),
              MapPin(lat: 39.9334, lon: 32.8597, label: 'Ankara', order: 1),
              MapPin(lat: 38.4237, lon: 27.1428, label: 'İzmir', order: 2),
            ],
            viewportMode: TravelBookMapViewportMode.fullWorld,
            visualStyle: TravelBookMapVisualStyle.darkSatellite,
            showLabels: false,
          ),
          const TextBlock(field: 'title', generatedValue: 'Your Journey'),
        ],
      );

      final restored = TravelBookPageSpec.fromJsonString(spec.toJsonString());
      expect(restored, spec);

      final map = restored.blocks[0] as MapBlock;
      expect(map.pins.length, 3);
      expect(map.pins[0].label, 'Istanbul');
      expect(map.pins[2].lat, 38.4237);
      expect(map.viewportMode, TravelBookMapViewportMode.fullWorld);
      expect(map.visualStyle, TravelBookMapVisualStyle.darkSatellite);
      expect(map.showLabels, isFalse);
    });

    test('visit counts round-trip and legacy JSON defaults to one visit', () {
      const routePoint = SummaryEditorialRoutePoint(
        lat: 48.8566,
        lon: 2.3522,
        label: 'Paris',
        order: 0,
        visitCount: 4,
      );
      const previewStop = SummaryEditorialStopPreview(
        memoryId: 'm1',
        label: 'Paris',
        countryName: 'France',
        countryId: 'FR',
        lat: 48.8566,
        lon: 2.3522,
        routeOrder: 0,
        visitCount: 4,
      );
      const pin = MapPin(
        lat: 48.8566,
        lon: 2.3522,
        label: 'Paris',
        order: 0,
        visitCount: 4,
      );

      expect(
        SummaryEditorialRoutePoint.fromJson(routePoint.toJson()).visitCount,
        4,
      );
      expect(
        SummaryEditorialStopPreview.fromJson(previewStop.toJson()).visitCount,
        4,
      );
      expect(MapPin.fromJson(pin.toJson()).visitCount, 4);

      expect(
        SummaryEditorialRoutePoint.fromJson({
          'lat': 48.8566,
          'lon': 2.3522,
          'label': 'Paris',
          'order': 0,
        }).visitCount,
        1,
      );
      expect(
        SummaryEditorialStopPreview.fromJson({
          'memoryId': 'm1',
          'label': 'Paris',
          'lat': 48.8566,
          'lon': 2.3522,
          'routeOrder': 0,
        }).visitCount,
        1,
      );
      expect(
        MapPin.fromJson({
          'lat': 48.8566,
          'lon': 2.3522,
          'label': 'Paris',
          'order': 0,
        }).visitCount,
        1,
      );
    });
    test('summary page with stat rows round-trips', () {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.summary,
        templateId: TravelBookTemplateId.summaryInfographic,
        blocks: [
          const TextBlock(field: 'title', generatedValue: 'Trip Summary'),
          const StatRowBlock(label: 'Days', value: '7'),
          const StatRowBlock(label: 'Places', value: '12'),
          const StatRowBlock(label: 'Photos', value: '234'),
          const StatRowBlock(label: 'Countries', value: '2'),
          const DividerBlock(style: 'ornamental'),
          const BadgeBlock(icon: 'calendar', label: 'Oct 12-18, 2024'),
        ],
      );

      final restored = TravelBookPageSpec.fromJsonString(spec.toJsonString());
      expect(restored, spec);
    });

    test('summary spread semantic blocks round-trip', () {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.summary,
        templateId: TravelBookTemplateId.summaryCountriesStats,
        blocks: const [
          BackgroundBlock(colorHex: '#FFFFFF'),
          TextBlock(field: 'title', generatedValue: 'Trip Summary'),
          CountryListBlock(
            heading: 'Countries',
            countries: ['Turkey', 'France', 'Spain'],
            overflowCount: 2,
          ),
          SummaryMetricBlock(icon: 'calendar', label: 'Days', value: '12'),
          SummaryMetricBlock(icon: 'route', label: 'Memories', value: '8'),
          SummaryMetricBlock(icon: 'camera', label: 'Photos', value: '44'),
          SummaryMetricBlock(icon: 'pin', label: 'Places', value: '5'),
          JourneyArcBlock(
            startLabel: 'Istanbul',
            endLabel: 'Madrid',
            distanceLabel: '4,214 KM',
          ),
        ],
      );

      final restored = TravelBookPageSpec.fromJsonString(spec.toJsonString());
      expect(restored, spec);
      expect(
        restored.blocks.whereType<CountryListBlock>().single.overflowCount,
        2,
      );
      expect(restored.blocks.whereType<SummaryMetricBlock>(), hasLength(4));
      expect(
        restored.blocks.whereType<JourneyArcBlock>().single.distanceLabel,
        '4,214 KM',
      );
    });

    test('summary editorial block round-trips', () {
      const spec = TravelBookPageSpec(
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
              ],
              overflowCount: 1,
              density: SummaryCountryDensity.compact,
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
                  lat: 52.3676,
                  lon: 4.9041,
                  label: 'Amsterdam',
                  order: 1,
                ),
              ],
              previewStops: [
                SummaryEditorialStopPreview(
                  memoryId: 'm1',
                  label: 'Paris',
                  countryName: 'France',
                  countryId: 'FR',
                  lat: 48.8566,
                  lon: 2.3522,
                  routeOrder: 0,
                  isStart: true,
                  image: SummaryEditorialPreviewImage(
                    photoId: 'p1',
                    localPath: '/photos/paris.jpg',
                  ),
                ),
                SummaryEditorialStopPreview(
                  memoryId: 'm2',
                  label: 'Amsterdam',
                  countryName: 'Netherlands',
                  countryId: 'NL',
                  lat: 52.3676,
                  lon: 4.9041,
                  routeOrder: 1,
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
      );

      final restored = TravelBookPageSpec.fromJsonString(spec.toJsonString());
      expect(restored, spec);
      final summary = restored.blocks.whereType<SummaryEditorialBlock>().single;
      expect(summary.metrics, hasLength(2));
      expect(summary.countries.overflowCount, 1);
      expect(summary.routePreview!.previewStops, hasLength(2));
      expect(summary.bottomStats, hasLength(2));
    });

    test('story semantic blocks round-trip', () {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryStoryOpener,
        blocks: const [
          BackgroundBlock(colorHex: '#FFFDF8'),
          StoryHeaderBlock(
            countryId: 'FR',
            countryName: 'France',
            title: 'Dunkirk',
            locationLabel: 'Dunkirk · France',
          ),
          TextBlock(
            field: 'note',
            generatedValue: 'First ferry stop on the route west.',
          ),
          StepMetaBlock(
            dateLabel: 'October 12, 2024',
            tripDayLabel: 'DAY 3',
            weatherLabel: 'Rain',
            weatherCode: 61,
            weatherIconKey: 'rain',
            temperatureLabel: '19°C',
            rating: 5,
            altitudeLabel: '8 m',
          ),
        ],
      );

      final restored = TravelBookPageSpec.fromJsonString(spec.toJsonString());
      expect(restored, spec);
      expect(
        restored.blocks.whereType<StoryHeaderBlock>().single.countryId,
        'FR',
      );
      expect(
        restored.blocks.whereType<StepMetaBlock>().single.tripDayLabel,
        'DAY 3',
      );
      expect(restored.blocks.whereType<StepMetaBlock>().single.rating, 5);
    });

    test(
      'legacy story header without title does not inject an English fallback',
      () {
        final restored = StoryHeaderBlock.fromJson({
          'type': 'storyHeader',
          'countryId': 'TR',
        });

        expect(restored.title, isEmpty);
      },
    );

    test('all block types survive round trip', () {
      final spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryHeroCaption,
        layoutVariant: TravelBookLayoutVariant.duoAsymmetric,
        blocks: [
          const BackgroundBlock(colorHex: '#FFFFFF'),
          const PhotoBlock(
            slot: 0,
            photoId: 'p1',
            localPath: '/p1.jpg',
            width: 1200,
            height: 800,
            aspectRatio: 1.5,
          ),
          const TextBlock(field: 'title', generatedValue: 'Title'),
          const BadgeBlock(icon: 'pin', label: 'Istanbul'),
          const DividerBlock(style: 'dots'),
        ],
      );

      final json = spec.toJson();
      final restored = TravelBookPageSpec.fromJson(json);
      expect(restored.blocks.length, 5);
      expect(restored.blocks[0], isA<BackgroundBlock>());
      expect(restored.blocks[1], isA<PhotoBlock>());
      expect(restored.blocks[2], isA<TextBlock>());
      expect(restored.blocks[3], isA<BadgeBlock>());
      expect(restored.blocks[4], isA<DividerBlock>());
      expect(restored.layoutVariant, TravelBookLayoutVariant.duoAsymmetric);
    });

    test('new layout variants round-trip via JSON', () {
      for (final variant in const [
        TravelBookLayoutVariant.trioBalanced,
        TravelBookLayoutVariant.quadHeroPlus3,
        TravelBookLayoutVariant.quadDense,
        TravelBookLayoutVariant.highlightsFour,
        TravelBookLayoutVariant.highlightsThree,
        TravelBookLayoutVariant.heroCaptionStory,
        TravelBookLayoutVariant.duoPhotoCaption,
        TravelBookLayoutVariant.trioTextAssist,
        TravelBookLayoutVariant.quadCurated,
      ]) {
        final spec = TravelBookPageSpec(
          pageKind: TravelBookPageKind.memory,
          templateId: TravelBookTemplateId.memoryHeroCaption,
          layoutVariant: variant,
          blocks: const [
            BackgroundBlock(colorHex: '#FFFFFF'),
            TextBlock(field: 'title', generatedValue: 'Variant check'),
          ],
        );
        final restored = TravelBookPageSpec.fromJsonString(spec.toJsonString());
        expect(restored.layoutVariant, variant);
      }
    });
  });
}
