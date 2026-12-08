import 'package:flutter/material.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

import '../domain/travel_book_theme.dart';

/// Shared colour conversion used by application rendering and presentation.
///
/// This is intentionally in the application layer because render services
/// require it; presentation keeps a compatibility re-export at its old path.
const travelBookCoverBackgroundPresets = <String>[
  '#FFFFFF',
  '#E7D0A7',
  '#789B82',
  '#718FB5',
  '#C57C77',
  '#25272B',
];

/// Print-friendly interior paper tones. The light options intentionally stay
/// quiet behind photographs; the final charcoal option supports a deliberate
/// dark-page treatment.
const travelBookPageBackgroundPresets = <String>[
  '#FFFFFF',
  '#F7F1E5',
  '#E8EEF5',
  '#E5EEE8',
  '#F4E8E6',
  '#25272B',
];

const double travelBookMinimumTextContrast = 4.5;

/// Keeps every approved cover matte and appends the book's current paper
/// colour as the final concrete cover choice. Duplicate colours collapse so a
/// matching paper preset does not create two indistinguishable swatches.
List<String> travelBookCoverBackgroundChoices(String pageBackgroundColorHex) {
  final result = <String>{...travelBookCoverBackgroundPresets};
  final pageBackground = normalizeTravelBookHex(pageBackgroundColorHex);
  if (pageBackground != null) result.add(pageBackground);
  return result.toList(growable: false);
}

/// Appends an authored cover matte to an existing recommendation row while
/// preserving order and removing duplicates. Presentation places the custom
/// colour picker after this list, so the cover-derived choice is always the
/// final concrete swatch before the rainbow action.
List<String> travelBookAppendCoverColorSuggestion(
  Iterable<String> values, {
  String? coverColorHex,
  bool coverColorIsManual = false,
}) {
  final result = <String>{
    for (final value in values) ?normalizeTravelBookHex(value),
  };
  final cover = coverColorIsManual
      ? normalizeTravelBookHex(coverColorHex ?? '')
      : null;
  if (cover != null) result.add(cover);
  return result.toList(growable: false);
}

/// Complete interior-book palette derived from the two author-visible inputs.
/// The user owns paper and primary ink; supporting editorial roles are tonal,
/// contrast-safe derivatives rather than copies of the same colour.
class TravelBookInteriorPalette {
  final String background;
  final String surface;
  final String textPrimary;
  final String textSecondary;
  final String accent;
  final String divider;

  const TravelBookInteriorPalette({
    required this.background,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.divider,
  });
}

Color travelBookColorFromHex(String hex) {
  final normalized = hex.replaceFirst('#', '');
  final value = normalized.length == 6 ? 'FF$normalized' : normalized;
  return Color(int.parse(value, radix: 16));
}

String? normalizeTravelBookHex(String raw) {
  final normalized = raw.trim().replaceFirst('#', '').toUpperCase();
  final isValid = RegExp(r'^[0-9A-F]{6}$').hasMatch(normalized);
  if (!isValid) return null;
  return '#$normalized';
}

String travelBookPreferredTextHex(
  String backgroundHex, {
  String lightHex = '#FFFFFF',
  String darkHex = '#111111',
  // WCAG's contrast crossover for black and white is approximately 0.179.
  // Picking by a much higher "looks light" threshold makes mid-tone cover
  // mattes receive white text even when dark ink is substantially clearer.
  double darkThreshold = 0.179,
}) {
  final background = travelBookColorFromHex(backgroundHex);
  return background.computeLuminance() >= darkThreshold ? darkHex : lightHex;
}

double travelBookContrastRatio(String foregroundHex, String backgroundHex) {
  final foreground = travelBookColorFromHex(foregroundHex).computeLuminance();
  final background = travelBookColorFromHex(backgroundHex).computeLuminance();
  final lighter = foreground > background ? foreground : background;
  final darker = foreground > background ? background : foreground;
  return (lighter + 0.05) / (darker + 0.05);
}

bool travelBookHasReadableTextContrast(
  String foregroundHex,
  String backgroundHex, {
  double minimum = travelBookMinimumTextContrast,
}) => travelBookContrastRatio(foregroundHex, backgroundHex) >= minimum;

/// HCT-generated ink suggestions that respond to the selected paper colour.
/// Every returned colour is safe for normal-size text against [backgroundHex].
List<String> travelBookRecommendedTextColors(String backgroundHex) {
  final background =
      normalizeTravelBookHex(backgroundHex) ??
      travelBookPageBackgroundPresets.first;
  final backgroundHct = Hct.fromInt(
    travelBookColorFromHex(background).toARGB32(),
  );
  final editorialSeed = Hct.fromInt(const Color(0xFF6B2F42).toARGB32());
  final seedHue = backgroundHct.chroma >= 10
      ? backgroundHct.hue
      : editorialSeed.hue;
  final complementHue = TemperatureCache(
    Hct.from(seedHue, 40, 50),
  ).complement.hue;
  final isDark = travelBookColorFromHex(background).computeLuminance() < 0.179;
  final preferredTone = isDark ? 92.0 : 18.0;
  final candidates = <String>[
    _travelBookHctForeground(
      background,
      hue: seedHue,
      chroma: 4,
      preferredTone: preferredTone,
    ),
    _travelBookHctForeground(
      background,
      hue: seedHue,
      chroma: 34,
      preferredTone: preferredTone,
    ),
    _travelBookHctForeground(
      background,
      hue: (seedHue + 42) % 360,
      chroma: 30,
      preferredTone: preferredTone,
    ),
    _travelBookHctForeground(
      background,
      hue: (seedHue + 318) % 360,
      chroma: 30,
      preferredTone: preferredTone,
    ),
    _travelBookHctForeground(
      background,
      hue: complementHue,
      chroma: 28,
      preferredTone: preferredTone,
    ),
  ];
  final strongest = travelBookPreferredTextHex(background);
  return <String>{...candidates, strongest}
      .where((hex) => travelBookHasReadableTextContrast(hex, background))
      .toList(growable: false);
}

TravelBookInteriorPalette travelBookDeriveInteriorPalette({
  required String pageBackgroundColorHex,
  required String textColorHex,
  bool allowLowContrastText = false,
}) {
  final background =
      normalizeTravelBookHex(pageBackgroundColorHex) ?? '#FFFFFF';
  final authoredPrimary = normalizeTravelBookHex(textColorHex);
  final primary = allowLowContrastText && authoredPrimary != null
      ? authoredPrimary
      : travelBookResolveReadableTextHex(textColorHex, background);
  final backgroundHct = Hct.fromInt(
    travelBookColorFromHex(background).toARGB32(),
  );
  final primaryHct = Hct.fromInt(travelBookColorFromHex(primary).toARGB32());
  final isDark = travelBookColorFromHex(background).computeLuminance() < 0.179;
  final editorialSeed = Hct.fromInt(const Color(0xFF6B2F42).toARGB32());
  final accentHue = backgroundHct.chroma >= 10
      ? backgroundHct.hue
      : primaryHct.chroma >= 10
      ? primaryHct.hue
      : editorialSeed.hue;

  final secondary = _travelBookHctForeground(
    background,
    hue: primaryHct.hue,
    chroma: primaryHct.chroma.clamp(4, 18).toDouble(),
    preferredTone: isDark ? 76 : 34,
  );
  final accent = _travelBookHctForeground(
    background,
    hue: accentHue,
    chroma: 36,
    preferredTone: isDark ? 80 : 32,
  );
  final surfaceTone = (backgroundHct.tone + (isDark ? 6 : -4)).clamp(0, 100);
  final surface = _travelBookArgbToHex(
    Hct.from(
      backgroundHct.hue,
      (backgroundHct.chroma * 0.55).clamp(0, 18),
      surfaceTone.toDouble(),
    ).toInt(),
  );
  final divider = _travelBookBlendHex(
    background,
    primary,
    isDark ? 0.24 : 0.16,
  );
  return TravelBookInteriorPalette(
    background: background,
    surface: surface,
    textPrimary: primary,
    textSecondary: secondary,
    accent: accent,
    divider: divider,
  );
}

/// Keeps authored colors when they are readable, but guarantees that imported
/// or legacy state cannot produce invisible text in preview/PDF output.
String travelBookResolveReadableTextHex(
  String requestedTextHex,
  String backgroundHex, {
  double minimum = travelBookMinimumTextContrast,
}) {
  final normalizedText = normalizeTravelBookHex(requestedTextHex);
  final normalizedBackground = normalizeTravelBookHex(backgroundHex);
  if (normalizedText != null &&
      normalizedBackground != null &&
      travelBookHasReadableTextContrast(
        normalizedText,
        normalizedBackground,
        minimum: minimum,
      )) {
    return normalizedText;
  }
  final safeBackground = normalizedBackground ?? '#FFFFFF';
  // Pure black/white guarantee that at least one fallback reaches WCAG 4.5:1
  // even around the luminance crossover, where softened #111 ink can miss by
  // a small but meaningful margin on saturated mid-tone paper.
  final darkRatio = travelBookContrastRatio('#000000', safeBackground);
  final lightRatio = travelBookContrastRatio('#FFFFFF', safeBackground);
  return darkRatio >= lightRatio ? '#000000' : '#FFFFFF';
}

/// Preserves the author's ink when possible and otherwise moves to the first
/// background-aware recommendation. This is intended for interactive paper
/// changes; [travelBookResolveReadableTextHex] remains the deterministic render
/// safety net for imported and legacy state.
String travelBookResolveRecommendedTextHex(
  String requestedTextHex,
  String backgroundHex,
) {
  final normalizedText = normalizeTravelBookHex(requestedTextHex);
  final normalizedBackground = normalizeTravelBookHex(backgroundHex);
  if (normalizedText != null &&
      normalizedBackground != null &&
      travelBookHasReadableTextContrast(normalizedText, normalizedBackground)) {
    return normalizedText;
  }
  return travelBookRecommendedTextColors(
    normalizedBackground ?? '#FFFFFF',
  ).first;
}

/// Applies the author-visible interior paper and ink choices to the full
/// rendering token set. The old theme-color preference remains readable for
/// legacy projects, but new UI no longer exposes it as a separate control.
TravelBookThemePack withTravelBookPageColors(
  TravelBookThemePack theme, {
  required String pageBackgroundColorHex,
  required String textColorHex,
  bool allowLowContrastText = false,
}) {
  final palette = travelBookDeriveInteriorPalette(
    pageBackgroundColorHex: pageBackgroundColorHex,
    textColorHex: textColorHex,
    allowLowContrastText: allowLowContrastText,
  );
  return theme.copyWith(
    colors: ThemeColorTokens(
      background: palette.background,
      surface: palette.surface,
      textPrimary: palette.textPrimary,
      textSecondary: palette.textSecondary,
      accent: palette.accent,
      divider: palette.divider,
      coverBackground: theme.colors.coverBackground,
      coverText: theme.colors.coverText,
    ),
  );
}

String _travelBookHctForeground(
  String backgroundHex, {
  required double hue,
  required double chroma,
  required double preferredTone,
}) {
  String? best;
  var bestDistance = double.infinity;
  for (var tone = 0; tone <= 100; tone++) {
    final candidate = _travelBookArgbToHex(
      Hct.from(hue, chroma, tone.toDouble()).toInt(),
    );
    if (!travelBookHasReadableTextContrast(candidate, backgroundHex)) continue;
    final distance = (tone - preferredTone).abs();
    if (distance < bestDistance) {
      best = candidate;
      bestDistance = distance;
    }
  }
  return best ?? travelBookPreferredTextHex(backgroundHex);
}

String _travelBookArgbToHex(int argb) =>
    '#${(argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

String _travelBookBlendHex(
  String backgroundHex,
  String foregroundHex,
  double t,
) {
  final background = travelBookColorFromHex(backgroundHex).toARGB32();
  final foreground = travelBookColorFromHex(foregroundHex).toARGB32();
  int channel(int backgroundValue, int foregroundValue) =>
      (backgroundValue + ((foregroundValue - backgroundValue) * t)).round();
  return _travelBookArgbToHex(
    Color.fromARGB(
      255,
      channel((background >> 16) & 0xFF, (foreground >> 16) & 0xFF),
      channel((background >> 8) & 0xFF, (foreground >> 8) & 0xFF),
      channel(background & 0xFF, foreground & 0xFF),
    ).toARGB32(),
  );
}
