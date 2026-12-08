import 'package:flutter_test/flutter_test.dart';

import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_template_schema.dart';

void main() {
  group('TravelBookTemplateSchema', () {
    test('all template schemas are registered', () {
      for (final templateId in TravelBookTemplateId.values) {
        expect(
          () => getTemplateSchema(templateId),
          returnsNormally,
          reason: '${templateId.name} should be registered',
        );
      }
      expect(allTemplateSchemas.length, TravelBookTemplateId.values.length);
    });

    test('each template has valid min/max photo range', () {
      for (final schema in allTemplateSchemas) {
        expect(
          schema.minPhotos,
          lessThanOrEqualTo(schema.maxPhotos),
          reason:
              '${schema.templateId.name}: min=${schema.minPhotos} should <= max=${schema.maxPhotos}',
        );
        expect(
          schema.minPhotos,
          greaterThanOrEqualTo(0),
          reason: '${schema.templateId.name}: min should be >= 0',
        );
      }
    });

    test('all templates are compatible with at least one theme', () {
      for (final schema in allTemplateSchemas) {
        expect(
          schema.themeCompatibility,
          isNotEmpty,
          reason:
              '${schema.templateId.name} should be compatible with at least one theme',
        );
      }
    });

    test('template lookup by ID returns correct schema', () {
      final schema = getTemplateSchema(TravelBookTemplateId.memoryDuo);
      expect(schema.templateId, TravelBookTemplateId.memoryDuo);
      expect(schema.supportedKind, TravelBookPageKind.memory);
      expect(schema.minPhotos, 2);
      expect(schema.maxPhotos, 2);
    });

    test('summary spread templates are registered with correct page kinds', () {
      final countries = getTemplateSchema(
        TravelBookTemplateId.summaryCountriesStats,
      );
      final editorial = getTemplateSchema(
        TravelBookTemplateId.summaryEditorial,
      );
      final worldMap = getTemplateSchema(TravelBookTemplateId.summaryWorldMap);
      final opener = getTemplateSchema(TravelBookTemplateId.memoryStoryOpener);
      final continuation = getTemplateSchema(
        TravelBookTemplateId.memoryStoryContinuation,
      );
      final galleryFive = getTemplateSchema(
        TravelBookTemplateId.memoryGallery5up,
      );

      expect(countries.supportedKind, TravelBookPageKind.summary);
      expect(editorial.supportedKind, TravelBookPageKind.summary);
      expect(worldMap.supportedKind, TravelBookPageKind.map);
      expect(opener.supportedKind, TravelBookPageKind.memory);
      expect(continuation.supportedKind, TravelBookPageKind.memory);
      expect(galleryFive.supportedKind, TravelBookPageKind.memory);
      expect(countries.maxPhotos, 0);
      expect(editorial.maxPhotos, 0);
      expect(worldMap.maxPhotos, 0);
      expect(opener.maxPhotos, 1);
      expect(continuation.maxPhotos, 0);
      expect(galleryFive.maxPhotos, 5);
    });

    test('acceptsPhotoCount validates correctly', () {
      final schema = getTemplateSchema(TravelBookTemplateId.memoryQuad);
      expect(schema.acceptsPhotoCount(2), false);
      expect(schema.acceptsPhotoCount(3), false);
      expect(schema.acceptsPhotoCount(4), true);
      expect(schema.acceptsPhotoCount(6), true);
      expect(schema.acceptsPhotoCount(7), false);
    });

    test('cover template does not require photos', () {
      final cover = getTemplateSchema(TravelBookTemplateId.coverHero);
      expect(cover.acceptsPhotoCount(0), true);
      expect(cover.acceptsPhotoCount(1), true);
    });

    test('findCompatibleTemplates returns correct results', () {
      // Memory templates for minimal theme with 2 photos
      final templates = findCompatibleTemplates(
        kind: TravelBookPageKind.memory,
        themeId: TravelBookThemeId.minimal,
        photoCount: 2,
      );
      expect(
        templates.any((s) => s.templateId == TravelBookTemplateId.memoryDuo),
        true,
      );
      expect(
        templates.any(
          (s) => s.templateId == TravelBookTemplateId.memoryFullBleed,
        ),
        false,
        reason: 'memoryFullBleed needs 1 photo, not 2',
      );
    });

    test('findCompatibleTemplates filters by kind', () {
      final coverTemplates = findCompatibleTemplates(
        kind: TravelBookPageKind.cover,
        themeId: TravelBookThemeId.minimal,
      );
      for (final schema in coverTemplates) {
        expect(schema.supportedKind, TravelBookPageKind.cover);
      }

      final memoryTemplates = findCompatibleTemplates(
        kind: TravelBookPageKind.memory,
        themeId: TravelBookThemeId.vintage,
      );
      for (final schema in memoryTemplates) {
        expect(schema.supportedKind, TravelBookPageKind.memory);
      }
    });

    test('quote template supports full text capacity', () {
      final quote = getTemplateSchema(TravelBookTemplateId.quoteSimple);
      expect(quote.supportedKind, TravelBookPageKind.quote);
      expect(quote.textCapacity, 'full');
      expect(quote.noteMaxLines, 20);
      expect(quote.minPhotos, 0);
    });
  });
}
