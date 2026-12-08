import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_generator.dart';
import 'package:travel_archive/features/travel_book_v2/application/planner/travel_book_planner_models.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookGenerator', () {
    const generator = TravelBookGenerator();

    test('keeps single-memory trip compact without intro filler', () {
      final result = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
        ),
        memories: [
          _memory(
            id: 'memory-1',
            title: 'Sunrise in Istanbul',
            note: 'A calm first morning by the Bosphorus.',
            date: DateTime(2024, 10, 12),
            placeId: 'istanbul',
            placeName: 'Istanbul',
            countryId: 'TR',
            countryName: 'Turkey',
            poiName: 'Ortakoy',
          ),
        ],
        photosByMemory: {
          'memory-1': [
            _photo(
              id: 'photo-1',
              memoryId: 'memory-1',
              createdAt: DateTime(2024, 10, 12, 8),
            ),
          ],
        },
        photoMetrics: {
          'photo-1': _metrics(photoId: 'photo-1', width: 1800, height: 1200),
        },
      );

      expect(result.pages.map((page) => page.spec.pageKind), [
        TravelBookPageKind.cover,
        TravelBookPageKind.summary,
        TravelBookPageKind.memory,
        TravelBookPageKind.closingSummary,
      ]);
      expect(
        result.pages
            .firstWhere(
              (page) => page.spec.pageKind == TravelBookPageKind.memory,
            )
            .spec
            .templateId,
        TravelBookTemplateId.memoryFullBleed,
      );
      expect(result.warnings, isEmpty);
    });

    test('generates cover, summary, and closing summary for an empty trip', () {
      final result = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
        ),
        memories: const [],
        photosByMemory: const {},
        photoMetrics: const {},
      );

      expect(result.pages.map((page) => page.spec.pageKind), [
        TravelBookPageKind.cover,
        TravelBookPageKind.summary,
        TravelBookPageKind.closingSummary,
      ]);
      expect(result.warnings, isEmpty);
    });

    test('defaults to the stable V2 baseline path', () {
      final result = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
        ),
        memories: [
          _memory(
            id: 'memory-1',
            title: 'Baseline Memory',
            note: 'A note that should go through the existing baseline path.',
            date: DateTime(2024, 10, 12),
            placeId: 'istanbul',
            placeName: 'Istanbul',
            countryId: 'TR',
            countryName: 'Turkey',
          ),
        ],
        photosByMemory: {
          'memory-1': [
            _photo(
              id: 'photo-1',
              memoryId: 'memory-1',
              createdAt: DateTime(2024, 10, 12, 10),
            ),
          ],
        },
        photoMetrics: {
          'photo-1': _metrics(photoId: 'photo-1', width: 2200, height: 1400),
        },
      );

      expect(result.planningTrace, isNull);
    });

    test(
      'small trips keep multi-photo memories compact without promoting a hero page',
      () {
        final result = generator.generate(
          trip: _tripSummary(),
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
          memories: [
            _memory(
              id: 'memory-1',
              title: 'Hero Memory',
              note: 'A short note that should still allow a hero image.',
              date: DateTime(2024, 10, 12),
              placeId: 'istanbul',
              placeName: 'Istanbul',
              countryId: 'TR',
              countryName: 'Turkey',
            ),
          ],
          photosByMemory: {
            'memory-1': [
              _photo(
                id: 'photo-low',
                memoryId: 'memory-1',
                createdAt: DateTime(2024, 10, 12, 8, 0, 0),
              ),
              _photo(
                id: 'photo-hero',
                memoryId: 'memory-1',
                createdAt: DateTime(2024, 10, 12, 8, 0, 1),
              ),
              _photo(
                id: 'photo-2',
                memoryId: 'memory-1',
                createdAt: DateTime(2024, 10, 12, 8, 5, 0),
              ),
              _photo(
                id: 'photo-3',
                memoryId: 'memory-1',
                createdAt: DateTime(2024, 10, 12, 8, 10, 0),
              ),
              _photo(
                id: 'photo-4',
                memoryId: 'memory-1',
                createdAt: DateTime(2024, 10, 12, 8, 15, 0),
              ),
            ],
          },
          photoMetrics: {
            'photo-low': _metrics(
              photoId: 'photo-low',
              width: 900,
              height: 600,
            ),
            'photo-hero': _metrics(
              photoId: 'photo-hero',
              width: 2800,
              height: 1800,
            ),
            'photo-2': _metrics(photoId: 'photo-2', width: 1600, height: 1000),
            'photo-3': _metrics(photoId: 'photo-3', width: 1500, height: 1000),
            'photo-4': _metrics(photoId: 'photo-4', width: 1400, height: 1000),
          },
        );

        final memoryPages = result.pages
            .where((page) => page.spec.pageKind == TravelBookPageKind.memory)
            .toList();
        expect(memoryPages, hasLength(1));
        expect(
          memoryPages.first.spec.templateId,
          TravelBookTemplateId.memoryQuad,
        );
        expect(_pagePhotoIds(memoryPages.first.spec), [
          'photo-hero',
          'photo-2',
          'photo-3',
          'photo-4',
        ]);
      },
    );

    test('downgrades a low-quality hero photo to hero caption', () {
      final result = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
        ),
        memories: [
          _memory(
            id: 'memory-1',
            title: 'Awkward Crop Candidate',
            date: DateTime(2024, 10, 12),
            placeId: 'pamukkale',
            placeName: 'Pamukkale',
            countryId: 'TR',
            countryName: 'Turkey',
          ),
        ],
        photosByMemory: {
          'memory-1': [
            _photo(
              id: 'photo-weak',
              memoryId: 'memory-1',
              createdAt: DateTime(2024, 10, 12, 8),
            ),
          ],
        },
        photoMetrics: {
          'photo-weak': _metrics(
            photoId: 'photo-weak',
            width: 400,
            height: 180,
          ),
        },
      );

      final memoryPage = result.pages.firstWhere(
        (page) => page.spec.pageKind == TravelBookPageKind.memory,
      );
      expect(
        memoryPage.spec.templateId,
        TravelBookTemplateId.memoryHeroCaption,
      );
    });

    test(
      'suppresses near-duplicate supporting photos when stronger alternatives exist',
      () {
        final result = generator.generate(
          trip: _tripSummary(),
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
            mapPagesEnabled: false,
          ),
          memories: [
            _memory(
              id: 'hero-memory',
              title: 'Strong Hero',
              note: 'This memory stays the chapter hero.',
              date: DateTime(2024, 10, 12),
              placeId: 'istanbul',
              placeName: 'Istanbul',
              countryId: 'TR',
              countryName: 'Turkey',
              poiName: 'Blue Mosque',
            ),
            _memory(
              id: 'supporting-memory',
              title: 'Supporting Set',
              date: DateTime(2024, 10, 13),
              placeId: 'ankara',
              placeName: 'Ankara',
              countryId: 'TR',
              countryName: 'Turkey',
            ),
          ],
          photosByMemory: {
            'hero-memory': [
              _photo(
                id: 'hero-photo',
                memoryId: 'hero-memory',
                createdAt: DateTime(2024, 10, 12, 9),
              ),
            ],
            'supporting-memory': [
              _photo(
                id: 'dup-a',
                memoryId: 'supporting-memory',
                createdAt: DateTime(2024, 10, 13, 9, 0, 0),
              ),
              _photo(
                id: 'dup-b',
                memoryId: 'supporting-memory',
                createdAt: DateTime(2024, 10, 13, 9, 0, 20),
              ),
              _photo(
                id: 'unique-c',
                memoryId: 'supporting-memory',
                createdAt: DateTime(2024, 10, 13, 9, 5, 0),
              ),
              _photo(
                id: 'unique-d',
                memoryId: 'supporting-memory',
                createdAt: DateTime(2024, 10, 13, 9, 10, 0),
              ),
              _photo(
                id: 'unique-e',
                memoryId: 'supporting-memory',
                createdAt: DateTime(2024, 10, 13, 9, 15, 0),
              ),
            ],
          },
          photoMetrics: {
            'hero-photo': _metrics(
              photoId: 'hero-photo',
              width: 2600,
              height: 1800,
            ),
            'dup-a': _metrics(photoId: 'dup-a', width: 2200, height: 1600),
            'dup-b': _metrics(photoId: 'dup-b', width: 2100, height: 1600),
            'unique-c': _metrics(
              photoId: 'unique-c',
              width: 1800,
              height: 1200,
            ),
            'unique-d': _metrics(
              photoId: 'unique-d',
              width: 1750,
              height: 1200,
            ),
            'unique-e': _metrics(
              photoId: 'unique-e',
              width: 1700,
              height: 1200,
            ),
          },
        );

        final supportingPages = result.pages
            .where((page) => page.memoryId == 'supporting-memory')
            .toList();
        expect(supportingPages, hasLength(1));
        expect(
          supportingPages.first.spec.templateId,
          TravelBookTemplateId.memoryQuad,
        );

        final firstSupportingIds = _pagePhotoIds(supportingPages.first.spec);
        expect(firstSupportingIds, contains('dup-a'));
        expect(firstSupportingIds, isNot(contains('dup-b')));
      },
    );

    test('assigns quality-aware layout variants to duo, trio, and quad pages', () {
      final result = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
          mapPagesEnabled: false,
        ),
        memories: [
          _memory(
            id: 'hero-memory',
            title: 'Hero',
            note:
                'A long reflective note about golden-hour light, ferry horns, and the city skyline fading into the evening.',
            date: DateTime(2024, 10, 12),
            placeId: 'istanbul',
            placeName: 'Istanbul',
            countryId: 'TR',
            countryName: 'Turkey',
            poiName: 'Galata Tower',
          ),
          _memory(
            id: 'duo-memory',
            title: 'Duo',
            date: DateTime(2024, 10, 13),
            placeId: 'ankara',
            placeName: 'Ankara',
            countryId: 'TR',
            countryName: 'Turkey',
          ),
          _memory(
            id: 'trio-memory',
            title: 'Trio',
            date: DateTime(2024, 10, 14),
            placeId: 'izmir',
            placeName: 'Izmir',
            countryId: 'TR',
            countryName: 'Turkey',
          ),
          _memory(
            id: 'quad-memory',
            title: 'Quad',
            date: DateTime(2024, 10, 15),
            placeId: 'antalya',
            placeName: 'Antalya',
            countryId: 'TR',
            countryName: 'Turkey',
          ),
          _memory(
            id: 'anchor-memory',
            title: 'Anchor',
            note: 'A calmer supporting stop.',
            date: DateTime(2024, 10, 16),
            placeId: 'bursa',
            placeName: 'Bursa',
            countryId: 'TR',
            countryName: 'Turkey',
            poiName: 'Grand Mosque',
          ),
          _memory(
            id: 'strong-memory',
            title: 'Strong Finale',
            note:
                'The trip ended with a strong final walk across the bridge, a long sunset, and enough detail to clearly deserve hero treatment.',
            date: DateTime(2024, 10, 17),
            placeId: 'adana',
            placeName: 'Adana',
            countryId: 'TR',
            countryName: 'Turkey',
            poiName: 'Stone Bridge',
          ),
        ],
        photosByMemory: {
          'hero-memory': [
            _photo(
              id: 'hero-photo',
              memoryId: 'hero-memory',
              createdAt: DateTime(2024, 10, 12, 8),
            ),
            _photo(
              id: 'hero-extra-1',
              memoryId: 'hero-memory',
              createdAt: DateTime(2024, 10, 12, 8, 10),
            ),
            _photo(
              id: 'hero-extra-2',
              memoryId: 'hero-memory',
              createdAt: DateTime(2024, 10, 12, 8, 20),
            ),
            _photo(
              id: 'hero-extra-3',
              memoryId: 'hero-memory',
              createdAt: DateTime(2024, 10, 12, 8, 30),
            ),
          ],
          'duo-memory': [
            _photo(
              id: 'duo-1',
              memoryId: 'duo-memory',
              createdAt: DateTime(2024, 10, 13, 8),
            ),
            _photo(
              id: 'duo-2',
              memoryId: 'duo-memory',
              createdAt: DateTime(2024, 10, 13, 8, 5),
            ),
          ],
          'trio-memory': [
            _photo(
              id: 'trio-1',
              memoryId: 'trio-memory',
              createdAt: DateTime(2024, 10, 14, 8),
            ),
            _photo(
              id: 'trio-2',
              memoryId: 'trio-memory',
              createdAt: DateTime(2024, 10, 14, 8, 5),
            ),
            _photo(
              id: 'trio-3',
              memoryId: 'trio-memory',
              createdAt: DateTime(2024, 10, 14, 8, 10),
            ),
          ],
          'quad-memory': [
            _photo(
              id: 'quad-1',
              memoryId: 'quad-memory',
              createdAt: DateTime(2024, 10, 15, 8),
            ),
            _photo(
              id: 'quad-2',
              memoryId: 'quad-memory',
              createdAt: DateTime(2024, 10, 15, 8, 5),
            ),
            _photo(
              id: 'quad-3',
              memoryId: 'quad-memory',
              createdAt: DateTime(2024, 10, 15, 8, 10),
            ),
            _photo(
              id: 'quad-4',
              memoryId: 'quad-memory',
              createdAt: DateTime(2024, 10, 15, 8, 15),
            ),
          ],
          'anchor-memory': [
            _photo(
              id: 'anchor-photo',
              memoryId: 'anchor-memory',
              createdAt: DateTime(2024, 10, 16, 8),
            ),
          ],
          'strong-memory': [
            _photo(
              id: 'strong-1',
              memoryId: 'strong-memory',
              createdAt: DateTime(2024, 10, 17, 8),
            ),
            _photo(
              id: 'strong-2',
              memoryId: 'strong-memory',
              createdAt: DateTime(2024, 10, 17, 8, 10),
            ),
          ],
        },
        photoMetrics: {
          'hero-photo': _metrics(
            photoId: 'hero-photo',
            width: 2600,
            height: 1800,
          ),
          'hero-extra-1': _metrics(
            photoId: 'hero-extra-1',
            width: 2200,
            height: 1400,
          ),
          'hero-extra-2': _metrics(
            photoId: 'hero-extra-2',
            width: 2000,
            height: 1300,
          ),
          'hero-extra-3': _metrics(
            photoId: 'hero-extra-3',
            width: 1800,
            height: 1200,
          ),
          'duo-1': _metrics(photoId: 'duo-1', width: 2200, height: 1400),
          'duo-2': _metrics(photoId: 'duo-2', width: 2100, height: 1300),
          'trio-1': _metrics(photoId: 'trio-1', width: 2200, height: 1400),
          'trio-2': _metrics(photoId: 'trio-2', width: 900, height: 1400),
          'trio-3': _metrics(photoId: 'trio-3', width: 950, height: 1450),
          'quad-1': _metrics(photoId: 'quad-1', width: 2600, height: 1800),
          'quad-2': _metrics(photoId: 'quad-2', width: 1200, height: 900),
          'quad-3': _metrics(photoId: 'quad-3', width: 1100, height: 900),
          'quad-4': _metrics(photoId: 'quad-4', width: 1000, height: 900),
          'anchor-photo': _metrics(
            photoId: 'anchor-photo',
            width: 2400,
            height: 1600,
          ),
          'strong-1': _metrics(photoId: 'strong-1', width: 2600, height: 1800),
          'strong-2': _metrics(photoId: 'strong-2', width: 2300, height: 1500),
        },
      );

      final duoPage = result.pages.firstWhere(
        (page) => page.memoryId == 'duo-memory',
      );
      expect(duoPage.spec.templateId, TravelBookTemplateId.memoryDuo);
      expect(duoPage.spec.layoutVariant, TravelBookLayoutVariant.duoStacked);

      final trioPage = result.pages.firstWhere(
        (page) => page.memoryId == 'trio-memory',
      );
      expect(trioPage.spec.templateId, TravelBookTemplateId.memoryTrio);
      expect(trioPage.spec.layoutVariant, TravelBookLayoutVariant.trioBalanced);

      final quadPage = result.pages.firstWhere(
        (page) => page.memoryId == 'quad-memory',
      );
      expect(quadPage.spec.templateId, TravelBookTemplateId.memoryQuad);
      expect(
        quadPage.spec.layoutVariant,
        TravelBookLayoutVariant.quadHeroPlus3,
      );
      expect(_pagePhotoIds(quadPage.spec).first, 'quad-1');
    });

    test('adds an overview map page only for denser multi-chapter trips', () {
      final compactResult = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
          mapPagesEnabled: true,
        ),
        memories: [
          _memory(
            id: 'memory-1',
            title: 'Istanbul',
            date: DateTime(2024, 10, 12),
            placeId: 'istanbul',
            placeName: 'Istanbul',
            countryId: 'TR',
            countryName: 'Turkey',
            poiLat: 41.0082,
            poiLon: 28.9784,
          ),
          _memory(
            id: 'memory-2',
            title: 'Kadikoy',
            date: DateTime(2024, 10, 13),
            placeId: 'istanbul',
            placeName: 'Istanbul',
            countryId: 'TR',
            countryName: 'Turkey',
            poiLat: 40.9909,
            poiLon: 29.0287,
          ),
          _memory(
            id: 'memory-3',
            title: 'Paris',
            date: DateTime(2024, 10, 15),
            placeId: 'paris',
            placeName: 'Paris',
            countryId: 'FR',
            countryName: 'France',
            poiLat: 48.8566,
            poiLon: 2.3522,
          ),
          _memory(
            id: 'memory-4',
            title: 'Montmartre',
            date: DateTime(2024, 10, 16),
            placeId: 'paris',
            placeName: 'Paris',
            countryId: 'FR',
            countryName: 'France',
            poiLat: 48.8867,
            poiLon: 2.3431,
          ),
        ],
        photosByMemory: {
          'memory-1': [
            _photo(
              id: 'photo-1',
              memoryId: 'memory-1',
              createdAt: DateTime(2024, 10, 12),
            ),
          ],
          'memory-2': [
            _photo(
              id: 'photo-2',
              memoryId: 'memory-2',
              createdAt: DateTime(2024, 10, 13),
            ),
          ],
          'memory-3': [
            _photo(
              id: 'photo-3',
              memoryId: 'memory-3',
              createdAt: DateTime(2024, 10, 15),
            ),
          ],
          'memory-4': [
            _photo(
              id: 'photo-4',
              memoryId: 'memory-4',
              createdAt: DateTime(2024, 10, 16),
            ),
          ],
        },
        photoMetrics: {
          'photo-1': _metrics(photoId: 'photo-1', width: 1200, height: 800),
          'photo-2': _metrics(photoId: 'photo-2', width: 1200, height: 800),
          'photo-3': _metrics(photoId: 'photo-3', width: 1200, height: 800),
          'photo-4': _metrics(photoId: 'photo-4', width: 1200, height: 800),
        },
      );

      expect(
        compactResult.pages.any(
          (page) => page.spec.pageKind == TravelBookPageKind.map,
        ),
        isFalse,
      );

      final denseResult = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
          mapPagesEnabled: true,
        ),
        memories: [
          _memory(
            id: 'dense-1',
            title: 'Istanbul',
            note: 'A strong opening day by the waterfront.',
            date: DateTime(2024, 10, 12),
            placeId: 'istanbul',
            placeName: 'Istanbul',
            countryId: 'TR',
            countryName: 'Turkey',
            poiLat: 41.0082,
            poiLon: 28.9784,
          ),
          _memory(
            id: 'dense-2',
            title: 'Kadikoy',
            date: DateTime(2024, 10, 13),
            placeId: 'istanbul',
            placeName: 'Istanbul',
            countryId: 'TR',
            countryName: 'Turkey',
            poiLat: 40.9909,
            poiLon: 29.0287,
          ),
          _memory(
            id: 'dense-3',
            title: 'Paris',
            note:
                'The middle of the trip had more layers and enough detail to stay dense.',
            date: DateTime(2024, 10, 15),
            placeId: 'paris',
            placeName: 'Paris',
            countryId: 'FR',
            countryName: 'France',
            poiLat: 48.8566,
            poiLon: 2.3522,
          ),
          _memory(
            id: 'dense-4',
            title: 'Montmartre',
            date: DateTime(2024, 10, 16),
            placeId: 'paris',
            placeName: 'Paris',
            countryId: 'FR',
            countryName: 'France',
            poiLat: 48.8867,
            poiLon: 2.3431,
          ),
          _memory(
            id: 'dense-5',
            title: 'Berlin',
            note:
                'A final chapter with enough content to justify the route overview.',
            date: DateTime(2024, 10, 18),
            placeId: 'berlin',
            placeName: 'Berlin',
            countryId: 'DE',
            countryName: 'Germany',
            poiLat: 52.52,
            poiLon: 13.405,
          ),
        ],
        photosByMemory: {
          'dense-1': [
            _photo(
              id: 'dense-1a',
              memoryId: 'dense-1',
              createdAt: DateTime(2024, 10, 12, 9),
            ),
            _photo(
              id: 'dense-1b',
              memoryId: 'dense-1',
              createdAt: DateTime(2024, 10, 12, 9, 10),
            ),
            _photo(
              id: 'dense-1c',
              memoryId: 'dense-1',
              createdAt: DateTime(2024, 10, 12, 9, 20),
            ),
          ],
          'dense-2': [
            _photo(
              id: 'dense-2a',
              memoryId: 'dense-2',
              createdAt: DateTime(2024, 10, 13, 9),
            ),
            _photo(
              id: 'dense-2b',
              memoryId: 'dense-2',
              createdAt: DateTime(2024, 10, 13, 9, 10),
            ),
            _photo(
              id: 'dense-2c',
              memoryId: 'dense-2',
              createdAt: DateTime(2024, 10, 13, 9, 20),
            ),
          ],
          'dense-3': [
            _photo(
              id: 'dense-3a',
              memoryId: 'dense-3',
              createdAt: DateTime(2024, 10, 15, 10),
            ),
            _photo(
              id: 'dense-3b',
              memoryId: 'dense-3',
              createdAt: DateTime(2024, 10, 15, 10, 10),
            ),
            _photo(
              id: 'dense-3c',
              memoryId: 'dense-3',
              createdAt: DateTime(2024, 10, 15, 10, 20),
            ),
          ],
          'dense-4': [
            _photo(
              id: 'dense-4a',
              memoryId: 'dense-4',
              createdAt: DateTime(2024, 10, 16, 10),
            ),
            _photo(
              id: 'dense-4b',
              memoryId: 'dense-4',
              createdAt: DateTime(2024, 10, 16, 10, 10),
            ),
          ],
          'dense-5': [
            _photo(
              id: 'dense-5a',
              memoryId: 'dense-5',
              createdAt: DateTime(2024, 10, 18, 11),
            ),
            _photo(
              id: 'dense-5b',
              memoryId: 'dense-5',
              createdAt: DateTime(2024, 10, 18, 11, 10),
            ),
          ],
        },
        photoMetrics: {
          for (final id in [
            'dense-1a',
            'dense-1b',
            'dense-1c',
            'dense-2a',
            'dense-2b',
            'dense-2c',
            'dense-3a',
            'dense-3b',
            'dense-3c',
            'dense-4a',
            'dense-4b',
            'dense-5a',
            'dense-5b',
          ])
            id: _metrics(photoId: id, width: 1600, height: 1000),
        },
      );

      expect(
        denseResult.pages.any(
          (page) => page.spec.pageKind == TravelBookPageKind.map,
        ),
        isTrue,
      );
    });

    test('weak text is degraded instead of being promoted as a story page', () {
      final result = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
          mapPagesEnabled: false,
        ),
        memories: [
          _memory(
            id: 'memory-1',
            title: '48383',
            note: '123',
            date: DateTime(2024, 10, 12),
            placeId: 'rome',
            placeName: 'Rome',
            countryId: 'IT',
            countryName: 'Italy',
          ),
        ],
        photosByMemory: {
          'memory-1': [
            _photo(
              id: 'photo-1',
              memoryId: 'memory-1',
              createdAt: DateTime(2024, 10, 12),
            ),
          ],
        },
        photoMetrics: {
          'photo-1': _metrics(photoId: 'photo-1', width: 2200, height: 1400),
        },
      );

      final memoryPage = result.pages.firstWhere(
        (page) => page.spec.pageKind == TravelBookPageKind.memory,
      );
      final titleBlock = memoryPage.spec.blocks
          .whereType<TextBlock>()
          .firstWhere((block) => block.field == 'title');

      expect(
        memoryPage.spec.blocks.whereType<TextBlock>().any(
          (block) => block.field == 'note',
        ),
        isFalse,
      );
      expect(titleBlock.generatedValue, startsWith('Rome - '));
      expect(memoryPage.spec.templateId, TravelBookTemplateId.memoryFullBleed);
    });

    test('suppresses highlight page when curated pool is too weak', () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'travel_book_generator_highlights_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final weakPaths = <String>[];
      for (var i = 0; i < 5; i++) {
        final path = '${tempDir.path}/weak-$i.png';
        final image = i.isEven
            ? _screenshotLikeImage()
            : _documentLikeImage(320, 420);
        await File(path).writeAsBytes(img.encodePng(image));
        weakPaths.add(path);
      }

      final result = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
          mapPagesEnabled: false,
        ),
        memories: [
          for (var i = 0; i < 5; i++)
            _memory(
              id: 'memory-$i',
              title: 'Memory $i',
              note: '123',
              date: DateTime(2024, 10, 12 + i),
              placeId: 'place-$i',
              placeName: 'Place $i',
              countryId: 'TR',
              countryName: 'Turkey',
            ),
        ],
        photosByMemory: {
          for (var i = 0; i < 5; i++)
            'memory-$i': [
              _photo(
                id: 'photo-$i',
                memoryId: 'memory-$i',
                createdAt: DateTime(2024, 10, 12 + i, 10),
                localPath: weakPaths[i],
                thumbnailPath: weakPaths[i],
              ),
            ],
        },
        photoMetrics: {
          for (var i = 0; i < 5; i++)
            'photo-$i': _metrics(
              photoId: 'photo-$i',
              width: i.isEven ? 320 : 320,
              height: i.isEven ? 220 : 420,
            ),
        },
      );

      expect(
        result.pages.any(
          (page) => page.spec.pageKind == TravelBookPageKind.highlights,
        ),
        isFalse,
      );
    });

    test('uses native localized strings for CJK locales', () {
      final result = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'ja',
        ),
        memories: const [],
        photosByMemory: const {},
        photoMetrics: const {},
      );

      final summaryTitle = result.pages[1].spec.blocks
          .whereType<TextBlock>()
          .firstWhere((block) => block.field == 'title');
      final closingBranding = result.pages.last.spec.blocks
          .whereType<TextBlock>()
          .firstWhere((block) => block.field == 'branding');

      expect(summaryTitle.generatedValue, '旅行概要');
      expect(closingBranding.generatedValue, 'Travel Archiveで作成');
    });

    test('v3 planner marks story-led chapters and avoids full-bleed dumping', () {
      final result = generator.generate(
        trip: _tripSummary(),
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
        ),
        engineMode: TravelBookGenerationEngineMode.v3Planner,
        memories: [
          _memory(
            id: 'memory-1',
            title: 'Story Walk',
            note:
                'We stayed in the alley until the sound of dinner plates and distant traffic turned the whole stop into a small story. A woman folded chairs outside the cafe while scooters cut through the lane and the light kept changing on the walls. It felt like one of those pauses that deserves editorial treatment instead of a blunt photo dump.',
            date: DateTime(2024, 10, 12),
            placeId: 'rome',
            placeName: 'Rome',
            countryId: 'IT',
            countryName: 'Italy',
            poiName: 'Trastevere',
          ),
        ],
        photosByMemory: {
          'memory-1': [
            _photo(
              id: 'photo-1',
              memoryId: 'memory-1',
              createdAt: DateTime(2024, 10, 12, 18),
            ),
          ],
        },
        photoMetrics: {
          'photo-1': _metrics(photoId: 'photo-1', width: 2400, height: 1500),
        },
      );

      final trace = result.planningTrace;
      expect(trace, isNotNull);
      expect(trace!.engineMode, TravelBookGenerationEngineMode.v3Planner);
      expect(
        trace.chapters.single.storyDecision.style,
        TravelBookChapterStyle.storyLed,
      );
      expect(
        trace.pages.any((page) => page.role == TravelBookPageRole.chapterStory),
        isTrue,
      );

      final memoryPage = result.pages.firstWhere(
        (page) => page.spec.pageKind == TravelBookPageKind.memory,
      );
      expect(
        memoryPage.spec.templateId,
        TravelBookTemplateId.memoryHeroCaption,
      );
      expect(
        memoryPage.spec.layoutVariant,
        anyOf(
          TravelBookLayoutVariant.heroCaptionEditorial,
          TravelBookLayoutVariant.heroCaptionStory,
        ),
      );
    });
  });
}

List<String> _pagePhotoIds(TravelBookPageSpec spec) {
  final ids = <String>[];
  for (final block in spec.blocks) {
    if (block is PhotoBlock) {
      ids.add(block.photoId);
    } else if (block is PhotoGridBlock) {
      ids.addAll(block.photos.map((photo) => photo.photoId));
    }
  }
  return ids;
}

SourceMemory _memory({
  required String id,
  required DateTime date,
  String? title,
  String? note,
  String? placeId,
  String? placeName,
  String? countryId,
  String? countryName,
  String? poiName,
  double? poiLat,
  double? poiLon,
}) {
  return SourceMemory(
    id: id,
    title: title,
    note: note,
    date: date,
    poiName: poiName,
    poiLat: poiLat,
    poiLon: poiLon,
    placeId: placeId,
    placeName: placeName,
    countryId: countryId,
    countryName: countryName,
  );
}

SourcePhoto _photo({
  required String id,
  required String memoryId,
  required DateTime createdAt,
  String? localPath,
  String? thumbnailPath,
}) {
  return SourcePhoto(
    id: id,
    memoryId: memoryId,
    localPath: localPath ?? '/photos/$id.jpg',
    thumbnailPath: thumbnailPath ?? localPath,
    createdAt: createdAt,
  );
}

PhotoMetrics _metrics({
  required String photoId,
  required int width,
  required int height,
}) {
  return PhotoMetrics(
    photoId: photoId,
    width: width,
    height: height,
    orientation: PhotoOrientation.fromDimensions(width, height),
  );
}

TripSummary _tripSummary() {
  return TripSummary(
    id: 'trip-1',
    title: 'Autumn Escape',
    coverPhotoPath: null,
    createdAt: DateTime(2024, 10, 1),
    startDate: DateTime(2024, 10, 12),
    endDate: DateTime(2024, 10, 18),
    memoryCount: 0,
    photoCount: 0,
    placeCount: 0,
    lastMemoryAt: DateTime(2024, 10, 18),
  );
}

img.Image _screenshotLikeImage() {
  final image = img.Image(width: 320, height: 220);
  img.fill(image, color: img.ColorRgb8(245, 245, 245));
  img.fillRect(
    image,
    x1: 20,
    y1: 20,
    x2: 300,
    y2: 58,
    color: img.ColorRgb8(40, 140, 235),
  );
  img.fillRect(
    image,
    x1: 20,
    y1: 76,
    x2: 300,
    y2: 114,
    color: img.ColorRgb8(232, 232, 232),
  );
  img.fillRect(
    image,
    x1: 20,
    y1: 132,
    x2: 300,
    y2: 170,
    color: img.ColorRgb8(226, 226, 226),
  );
  return image;
}

img.Image _documentLikeImage(int width, int height) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(250, 250, 246));
  for (var y = 24; y < height - 24; y += 20) {
    img.drawLine(
      image,
      x1: 18,
      y1: y,
      x2: width - 18,
      y2: y,
      color: img.ColorRgb8(120, 120, 120),
    );
  }
  return image;
}
