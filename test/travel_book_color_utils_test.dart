import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_color_utils.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';

void main() {
  test('manual cover color is appended once after built-in suggestions', () {
    expect(
      travelBookAppendCoverColorSuggestion(
        const ['#FFFFFF', '#F7F1E5'],
        coverColorHex: '#123456',
        coverColorIsManual: true,
      ),
      const ['#FFFFFF', '#F7F1E5', '#123456'],
    );
    expect(
      travelBookAppendCoverColorSuggestion(
        const ['#FFFFFF', '#F7F1E5'],
        coverColorHex: '#ffffff',
        coverColorIsManual: true,
      ),
      const ['#FFFFFF', '#F7F1E5'],
    );
    expect(
      travelBookAppendCoverColorSuggestion(const [
        '#FFFFFF',
      ], coverColorHex: '#123456'),
      const ['#FFFFFF'],
    );
  });

  test('cover background presets use the approved distinct palette', () {
    expect(travelBookCoverBackgroundPresets, const <String>[
      '#FFFFFF',
      '#E7D0A7',
      '#789B82',
      '#718FB5',
      '#C57C77',
      '#25272B',
    ]);
    expect(travelBookCoverBackgroundPresets.toSet(), hasLength(6));
  });

  test('cover choices append the current page background without loss', () {
    expect(travelBookCoverBackgroundChoices('#123456'), const <String>[
      ...travelBookCoverBackgroundPresets,
      '#123456',
    ]);
    expect(
      travelBookCoverBackgroundChoices('#ffffff'),
      travelBookCoverBackgroundPresets,
    );
  });

  test('approved cover mattes choose a readable ink direction', () {
    for (final hex in travelBookCoverBackgroundPresets.take(5)) {
      expect(
        travelBookPreferredTextHex(hex),
        '#111111',
        reason: '$hex should use dark ink',
      );
    }
    expect(travelBookPreferredTextHex('#25272B'), '#FFFFFF');
  });

  test('interior page presets remain distinct print-safe choices', () {
    expect(travelBookPageBackgroundPresets, const <String>[
      '#FFFFFF',
      '#F7F1E5',
      '#E8EEF5',
      '#E5EEE8',
      '#F4E8E6',
      '#25272B',
    ]);
    expect(travelBookPageBackgroundPresets.toSet(), hasLength(6));
  });

  test('unreadable authored ink falls back to the strongest safe ink', () {
    expect(travelBookResolveReadableTextHex('#FFFFFF', '#FFFFFF'), '#000000');
    expect(travelBookResolveReadableTextHex('#111827', '#25272B'), '#FFFFFF');
    expect(travelBookResolveReadableTextHex('#17324D', '#E8EEF5'), '#17324D');
  });

  test('page colors derive a readable multi-role editorial palette', () {
    final resolved = withTravelBookPageColors(
      modernMagazineTheme,
      pageBackgroundColorHex: '#E8EEF5',
      textColorHex: '#17324D',
    );
    expect(resolved.colors.background, '#E8EEF5');
    expect(resolved.colors.textPrimary, '#17324D');
    expect(resolved.colors.surface, isNot(resolved.colors.background));
    expect(resolved.colors.textSecondary, isNot(resolved.colors.textPrimary));
    expect(resolved.colors.accent, isNot(resolved.colors.textPrimary));
    expect(resolved.colors.divider, isNot(resolved.colors.textPrimary));
    for (final ink in <String>[
      resolved.colors.textPrimary,
      resolved.colors.textSecondary,
      resolved.colors.accent,
    ]) {
      expect(
        travelBookContrastRatio(ink, resolved.colors.background),
        greaterThanOrEqualTo(travelBookMinimumTextContrast),
      );
    }
  });

  test('dynamic ink recommendations adapt to paper and remain readable', () {
    final light = travelBookRecommendedTextColors('#FFFFFF');
    final dark = travelBookRecommendedTextColors('#111111');
    final green = travelBookRecommendedTextColors('#B7FF00');

    expect(light, isNotEmpty);
    expect(dark, isNotEmpty);
    expect(green, isNotEmpty);
    expect(light, isNot(equals(dark)));
    expect(light, isNot(equals(green)));
    for (final entry in <(String, List<String>)>[
      ('#FFFFFF', light),
      ('#111111', dark),
      ('#B7FF00', green),
    ]) {
      expect(entry.$2.toSet(), hasLength(entry.$2.length));
      for (final ink in entry.$2) {
        expect(
          travelBookContrastRatio(ink, entry.$1),
          greaterThanOrEqualTo(travelBookMinimumTextContrast),
          reason: '$ink must remain readable on ${entry.$1}',
        );
      }
    }
  });

  test('paper changes preserve readable ink and repair unreadable ink', () {
    expect(
      travelBookResolveRecommendedTextHex('#17324D', '#FFFFFF'),
      '#17324D',
    );
    final repaired = travelBookResolveRecommendedTextHex('#FFFFFF', '#FFFFFF');
    expect(travelBookRecommendedTextColors('#FFFFFF'), contains(repaired));
    expect(
      travelBookContrastRatio(repaired, '#FFFFFF'),
      greaterThanOrEqualTo(travelBookMinimumTextContrast),
    );
  });

  test('explicit low-contrast consent preserves the exact authored ink', () {
    final protected = withTravelBookPageColors(
      modernMagazineTheme,
      pageBackgroundColorHex: '#FFFFFF',
      textColorHex: '#FFFFFF',
    );
    final consented = withTravelBookPageColors(
      modernMagazineTheme,
      pageBackgroundColorHex: '#FFFFFF',
      textColorHex: '#FFFFFF',
      allowLowContrastText: true,
    );

    expect(protected.colors.textPrimary, '#000000');
    expect(consented.colors.textPrimary, '#FFFFFF');
  });

  test('low-contrast consent is durable but defaults to protected', () {
    const consented = TravelBookBookSettings(
      pageBackgroundColorHex: '#FFFFFF',
      textColorHex: '#FFFFFF',
      allowLowContrastText: true,
    );
    final restored = TravelBookBookSettings.fromJson(consented.toJson());
    final legacy = TravelBookBookSettings.fromJson(const <String, dynamic>{
      'pageBackgroundColorHex': '#FFFFFF',
      'textColorHex': '#FFFFFF',
    });

    expect(restored.allowLowContrastText, isTrue);
    expect(legacy.allowLowContrastText, isFalse);
  });

  test('dynamic palette remains safe across a deterministic RGB cube', () {
    const channels = <int>[0, 51, 102, 153, 204, 255];
    String hex(int red, int green, int blue) =>
        '#${red.toRadixString(16).padLeft(2, '0')}'
                '${green.toRadixString(16).padLeft(2, '0')}'
                '${blue.toRadixString(16).padLeft(2, '0')}'
            .toUpperCase();

    for (final red in channels) {
      for (final green in channels) {
        for (final blue in channels) {
          final background = hex(red, green, blue);
          final recommendations = travelBookRecommendedTextColors(background);
          expect(recommendations, isNotEmpty, reason: background);
          for (final ink in recommendations) {
            expect(
              travelBookContrastRatio(ink, background),
              greaterThanOrEqualTo(travelBookMinimumTextContrast),
              reason: '$ink on $background',
            );
          }

          final palette = travelBookDeriveInteriorPalette(
            pageBackgroundColorHex: background,
            textColorHex: '#7A3D92',
          );
          for (final ink in <String>[
            palette.textPrimary,
            palette.textSecondary,
            palette.accent,
          ]) {
            expect(
              travelBookContrastRatio(ink, background),
              greaterThanOrEqualTo(travelBookMinimumTextContrast),
              reason: 'derived $ink on $background',
            );
          }
        }
      }
    }
  });
}
