import 'package:flutter_test/flutter_test.dart';

import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';

void main() {
  group('TravelBookThemePack', () {
    test('all 3 V1 themes are registered', () {
      for (final themeId in TravelBookThemeId.values) {
        expect(
          travelBookThemes.containsKey(themeId),
          true,
          reason: '${themeId.name} should be registered',
        );
      }
      expect(travelBookThemes.length, 3);
    });

    test('all themes have non-empty font pairs', () {
      for (final theme in travelBookThemes.values) {
        expect(
          theme.fontPair.heading,
          isNotEmpty,
          reason: '${theme.id.name} heading font should not be empty',
        );
        expect(
          theme.fontPair.body,
          isNotEmpty,
          reason: '${theme.id.name} body font should not be empty',
        );
      }
    });

    test('all themes have complete color tokens', () {
      for (final theme in travelBookThemes.values) {
        expect(
          theme.colors.background,
          isNotEmpty,
          reason: '${theme.id.name} background',
        );
        expect(
          theme.colors.surface,
          isNotEmpty,
          reason: '${theme.id.name} surface',
        );
        expect(
          theme.colors.textPrimary,
          isNotEmpty,
          reason: '${theme.id.name} textPrimary',
        );
        expect(
          theme.colors.textSecondary,
          isNotEmpty,
          reason: '${theme.id.name} textSecondary',
        );
        expect(
          theme.colors.accent,
          isNotEmpty,
          reason: '${theme.id.name} accent',
        );
        expect(
          theme.colors.divider,
          isNotEmpty,
          reason: '${theme.id.name} divider',
        );
        expect(
          theme.colors.coverBackground,
          isNotEmpty,
          reason: '${theme.id.name} coverBackground',
        );
        expect(
          theme.colors.coverText,
          isNotEmpty,
          reason: '${theme.id.name} coverText',
        );
      }
    });

    test('all themes have at least 5 allowed templates', () {
      for (final theme in travelBookThemes.values) {
        expect(
          theme.allowedTemplates.length,
          greaterThanOrEqualTo(5),
          reason:
              '${theme.id.name} should allow at least 5 templates, got ${theme.allowedTemplates.length}',
        );
      }
    });

    test('theme allowedTemplates reference valid template IDs', () {
      for (final theme in travelBookThemes.values) {
        for (final templateId in theme.allowedTemplates) {
          expect(
            TravelBookTemplateId.values.contains(templateId),
            true,
            reason:
                '${theme.id.name}: ${templateId.name} should be a valid TravelBookTemplateId',
          );
        }
      }
    });

    test('getThemePack returns correct theme', () {
      final minimal = getThemePack(TravelBookThemeId.minimal);
      expect(minimal.id, TravelBookThemeId.minimal);
      expect(minimal.displayName, 'Sessiz Atlas');

      final vintage = getThemePack(TravelBookThemeId.vintage);
      expect(vintage.id, TravelBookThemeId.vintage);
      expect(vintage.fontPair.heading, 'Inter');
    });

    test('each theme has distinct visual identity', () {
      final themes = travelBookThemes.values.toList();
      // Background colors should differ
      final backgrounds = themes.map((t) => t.colors.background).toSet();
      expect(
        backgrounds.length,
        greaterThanOrEqualTo(2),
        reason: 'At least 2 themes should have distinct backgrounds',
      );

      // Themes differ through color, framing, and treatment; their typography
      // stays in the product-wide family so a book never looks like another
      // application.
      final headingFonts = themes.map((t) => t.fontPair.heading).toSet();
      expect(headingFonts, <String>{
        'Inter',
      }, reason: 'All themes should retain the shared product typeface');
    });

    test(
      'polarsteps format preserves its editorial system and only layers accent',
      () {
        final resolved = resolveTravelBookThemePack(
          baseThemeId: TravelBookThemeId.vintage,
          formatId: TravelBookFormatId.polarstepsLandscape297x210,
          themeColorId: TravelBookThemeColorId.forestGreen,
        );

        expect(resolved.id, TravelBookThemeId.vintage);
        expect(resolved.displayName, 'Klasik Seyahat Günlüğü');
        expect(resolved.colors.background, vintageTheme.colors.background);
        expect(resolved.colors.accent, '#426C57');
        expect(resolved.captionStyle, vintageTheme.captionStyle);
      },
    );

    test('supportsTemplate checks allowed list', () {
      final minimal = getThemePack(TravelBookThemeId.minimal);
      expect(minimal.supportsTemplate(TravelBookTemplateId.coverHero), true);
      // V1 themes support all V1 templates
      for (final templateId in TravelBookTemplateId.values) {
        expect(minimal.supportsTemplate(templateId), true);
      }
    });
  });
}
