import 'travel_book_types.dart';

/// Complete theme definition for Travel Book rendering.
///
/// Each theme controls fonts, colors, backgrounds, frames, and which
/// templates are permitted.
class TravelBookThemePack {
  final TravelBookThemeId id;
  final String displayName;
  final ThemeFontPair fontPair;
  final ThemeColorTokens colors;
  final String backgroundTreatment; // "clean", "paper_texture", "alternating"
  final String frameStyle; // "none", "soft_rounded", "sharp_geometric"
  final String captionStyle; // "sans", "italic_serif", "bold_sans"
  final String decorationPolicy; // "none", "light", "expressive"
  final double cornerRadius;
  final Set<TravelBookTemplateId> allowedTemplates;

  const TravelBookThemePack({
    required this.id,
    required this.displayName,
    required this.fontPair,
    required this.colors,
    required this.backgroundTreatment,
    required this.frameStyle,
    required this.captionStyle,
    required this.decorationPolicy,
    required this.cornerRadius,
    required this.allowedTemplates,
  });

  bool supportsTemplate(TravelBookTemplateId templateId) =>
      allowedTemplates.contains(templateId);

  /// Keeps the editorial system intact while allowing the user to choose a
  /// restrained accent. This is deliberately narrower than replacing the
  /// whole palette: a colour choice must never silently turn one book system
  /// into another.
  TravelBookThemePack copyWith({
    String? displayName,
    ThemeColorTokens? colors,
  }) {
    return TravelBookThemePack(
      id: id,
      displayName: displayName ?? this.displayName,
      fontPair: fontPair,
      colors: colors ?? this.colors,
      backgroundTreatment: backgroundTreatment,
      frameStyle: frameStyle,
      captionStyle: captionStyle,
      decorationPolicy: decorationPolicy,
      cornerRadius: cornerRadius,
      allowedTemplates: allowedTemplates,
    );
  }
}

/// Font pair for a theme — heading + body.
class ThemeFontPair {
  final String heading;
  final String body;

  const ThemeFontPair({required this.heading, required this.body});
}

/// Color palette tokens for a theme.
class ThemeColorTokens {
  final String background;
  final String surface;
  final String textPrimary;
  final String textSecondary;
  final String accent;
  final String divider;
  final String coverBackground;
  final String coverText;

  const ThemeColorTokens({
    required this.background,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.divider,
    required this.coverBackground,
    required this.coverText,
  });
}

// =============================================================================
// V1 theme pack instances
// =============================================================================

/// All V1 templates — used as default allowed set.
const _allV1Templates = {
  TravelBookTemplateId.coverHero,
  TravelBookTemplateId.introWelcome,
  TravelBookTemplateId.summaryInfographic,
  TravelBookTemplateId.summaryCountriesStats,
  TravelBookTemplateId.summaryEditorial,
  TravelBookTemplateId.summaryWorldMap,
  TravelBookTemplateId.sectionDividerCity,
  TravelBookTemplateId.daySummaryCompact,
  TravelBookTemplateId.memoryStoryOpener,
  TravelBookTemplateId.memoryStoryContinuation,
  TravelBookTemplateId.memoryGallery1up,
  TravelBookTemplateId.memoryGallery2up,
  TravelBookTemplateId.memoryGallery3up,
  TravelBookTemplateId.memoryGallery4up,
  TravelBookTemplateId.memoryGallery5up,
  TravelBookTemplateId.memoryGallery6up,
  TravelBookTemplateId.memoryNarrative,
  TravelBookTemplateId.memoryFullBleed,
  TravelBookTemplateId.memoryHeroCaption,
  TravelBookTemplateId.memoryDuo,
  TravelBookTemplateId.memoryTrio,
  TravelBookTemplateId.memoryQuad,
  TravelBookTemplateId.mapSnapshot,
  TravelBookTemplateId.quoteSimple,
  TravelBookTemplateId.highlightsMosaic,
  TravelBookTemplateId.closingReflection,
};

const minimalTheme = TravelBookThemePack(
  id: TravelBookThemeId.minimal,
  displayName: 'Sessiz Atlas',
  fontPair: ThemeFontPair(heading: 'Inter', body: 'Inter'),
  colors: ThemeColorTokens(
    background: '#FCF8F3',
    surface: '#F5EEE4',
    textPrimary: '#111827',
    textSecondary: '#776B5F',
    accent: '#8C6A47',
    divider: '#E4D8C8',
    coverBackground: '#2A221C',
    coverText: '#FCF8F3',
  ),
  backgroundTreatment: 'clean',
  frameStyle: 'none',
  captionStyle: 'sans',
  decorationPolicy: 'none',
  cornerRadius: 16,
  allowedTemplates: _allV1Templates,
);

const vintageTheme = TravelBookThemePack(
  id: TravelBookThemeId.vintage,
  displayName: 'Klasik Seyahat Günlüğü',
  fontPair: ThemeFontPair(heading: 'Inter', body: 'Inter'),
  colors: ThemeColorTokens(
    background: '#FDF6E3',
    surface: '#FAF0DC',
    textPrimary: '#3C2415',
    textSecondary: '#8B7355',
    accent: '#C4956A',
    divider: '#E6D5B8',
    coverBackground: '#2C1810',
    coverText: '#FDF6E3',
  ),
  backgroundTreatment: 'paper_texture',
  frameStyle: 'soft_rounded',
  captionStyle: 'italic_serif',
  decorationPolicy: 'light',
  cornerRadius: 12,
  allowedTemplates: _allV1Templates,
);

const modernMagazineTheme = TravelBookThemePack(
  id: TravelBookThemeId.modernMagazine,
  displayName: 'Çağdaş Fotoğraf Kitabı',
  fontPair: ThemeFontPair(heading: 'Inter', body: 'Inter'),
  colors: ThemeColorTokens(
    background: '#FFFFFF',
    surface: '#F8F9FA',
    textPrimary: '#0B1B2A', // Dark Navy
    textSecondary: '#64748B',
    accent: '#D82855', // Polarsteps Pink/Red Accent
    divider: '#E2E8F0',
    coverBackground: '#0B1B2A', // Dark Navy for cover/sidebar
    coverText: '#FFFFFF',
  ),
  backgroundTreatment: 'clean',
  frameStyle: 'sharp_geometric',
  captionStyle: 'bold_sans',
  decorationPolicy: 'none',
  cornerRadius: 0, // Sharp editorial corners
  allowedTemplates: _allV1Templates,
);

/// Theme registry — lookup by ID.
const travelBookThemes = <TravelBookThemeId, TravelBookThemePack>{
  TravelBookThemeId.minimal: minimalTheme,
  TravelBookThemeId.vintage: vintageTheme,
  TravelBookThemeId.modernMagazine: modernMagazineTheme,
};

TravelBookThemePack getThemePack(TravelBookThemeId id) =>
    travelBookThemes[id] ?? minimalTheme;

const _polarstepsThemeColors = <TravelBookThemeColorId, ThemeColorTokens>{
  TravelBookThemeColorId.oceanBlue: ThemeColorTokens(
    background: '#FFFFFF',
    surface: '#F5F8FA',
    textPrimary: '#112433',
    textSecondary: '#657788',
    accent: '#54758C',
    divider: '#D9E3EA',
    coverBackground: '#123246',
    coverText: '#FFFFFF',
  ),
  TravelBookThemeColorId.forestGreen: ThemeColorTokens(
    background: '#FFFFFF',
    surface: '#F4F7F4',
    textPrimary: '#16261F',
    textSecondary: '#69786F',
    accent: '#426C57',
    divider: '#DCE6DF',
    coverBackground: '#224437',
    coverText: '#FFFFFF',
  ),
  TravelBookThemeColorId.sunrisePink: ThemeColorTokens(
    background: '#FFFDFC',
    surface: '#FFF5F4',
    textPrimary: '#312126',
    textSecondary: '#816A73',
    accent: '#8D4653',
    divider: '#F0D9DE',
    coverBackground: '#5B2E3E',
    coverText: '#FFFDFC',
  ),
  TravelBookThemeColorId.volcanicBlack: ThemeColorTokens(
    background: '#FFFFFF',
    surface: '#F3F4F6',
    textPrimary: '#111827',
    textSecondary: '#6B7280',
    accent: '#34383B',
    divider: '#D8DDE3',
    coverBackground: '#1D2630',
    coverText: '#FFFFFF',
  ),
};

/// Print-oriented editorial accent used by polarstepsLandscape297x210 pages.
///
/// Bright theme colors are useful in the app UI, but exported Travel Book
/// pages need a calmer ink-like accent so the PDF reads as a premium book.
const String travelBookEditorialPaperHex = '#FCF8F3';
const String travelBookEditorialMapPaperHex = '#F8F4EE';
const String travelBookEditorialInkHex = '#1D1718';
const String travelBookEditorialSecondaryHex = '#706662';

String resolveTravelBookEditorialAccentHex({
  required TravelBookThemePack theme,
  required TravelBookFormatId formatId,
}) {
  return theme.colors.accent;
}

ThemeColorTokens withTravelBookEditorialAccent(
  ThemeColorTokens colors, {
  required TravelBookThemeColorId colorId,
}) {
  final accentSource =
      _polarstepsThemeColors[colorId] ??
      _polarstepsThemeColors[TravelBookThemeColorId.oceanBlue]!;
  return ThemeColorTokens(
    background: colors.background,
    surface: colors.surface,
    textPrimary: colors.textPrimary,
    textSecondary: colors.textSecondary,
    accent: accentSource.accent,
    divider: colors.divider,
    coverBackground: colors.coverBackground,
    coverText: colors.coverText,
  );
}

TravelBookThemePack resolveTravelBookThemePack({
  required TravelBookThemeId baseThemeId,
  required TravelBookFormatId formatId,
  required TravelBookThemeColorId themeColorId,
}) {
  final base = getThemePack(baseThemeId);
  return base.copyWith(
    colors: withTravelBookEditorialAccent(base.colors, colorId: themeColorId),
  );
}
