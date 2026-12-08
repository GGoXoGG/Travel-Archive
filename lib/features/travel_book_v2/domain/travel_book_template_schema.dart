import 'travel_book_types.dart';

/// Formal capability declaration for a page template.
///
/// The generator uses this to ensure it only assigns compatible content
/// to a template.
class TravelBookTemplateSchema {
  final TravelBookTemplateId templateId;
  final TravelBookPageKind supportedKind;
  final int minPhotos;
  final int maxPhotos;

  /// "any", "landscape", "portrait"
  final String orientationBias;

  /// "minimal", "medium", "full"
  final String textCapacity;

  final int noteMaxLines;
  final Set<TravelBookThemeId> themeCompatibility;

  const TravelBookTemplateSchema({
    required this.templateId,
    required this.supportedKind,
    required this.minPhotos,
    required this.maxPhotos,
    required this.orientationBias,
    required this.textCapacity,
    required this.noteMaxLines,
    required this.themeCompatibility,
  });

  /// Whether a given photo count is valid for this template.
  bool acceptsPhotoCount(int count) => count >= minPhotos && count <= maxPhotos;

  /// Whether this template is compatible with the given theme.
  bool isCompatibleWith(TravelBookThemeId themeId) =>
      themeCompatibility.contains(themeId);
}

// =============================================================================
// V1 template schemas
// =============================================================================

const _allThemes = {
  TravelBookThemeId.minimal,
  TravelBookThemeId.vintage,
  TravelBookThemeId.modernMagazine,
};

const _templateSchemas = <TravelBookTemplateId, TravelBookTemplateSchema>{
  TravelBookTemplateId.coverHero: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.coverHero,
    supportedKind: TravelBookPageKind.cover,
    minPhotos: 0,
    maxPhotos: 1,
    orientationBias: 'any',
    textCapacity: 'medium',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.introWelcome: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.introWelcome,
    supportedKind: TravelBookPageKind.summary,
    minPhotos: 0,
    maxPhotos: 0,
    orientationBias: 'any',
    textCapacity: 'full',
    noteMaxLines: 10,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.summaryInfographic: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.summaryInfographic,
    supportedKind: TravelBookPageKind.summary,
    minPhotos: 0,
    maxPhotos: 0,
    orientationBias: 'any',
    textCapacity: 'full',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.summaryCountriesStats: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.summaryCountriesStats,
    supportedKind: TravelBookPageKind.summary,
    minPhotos: 0,
    maxPhotos: 0,
    orientationBias: 'any',
    textCapacity: 'medium',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.summaryEditorial: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.summaryEditorial,
    supportedKind: TravelBookPageKind.summary,
    minPhotos: 0,
    maxPhotos: 0,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.summaryWorldMap: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.summaryWorldMap,
    supportedKind: TravelBookPageKind.map,
    minPhotos: 0,
    maxPhotos: 0,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.sectionDividerCity: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.sectionDividerCity,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 0,
    maxPhotos: 1,
    orientationBias: 'any',
    textCapacity: 'full',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.daySummaryCompact: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.daySummaryCompact,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 0,
    maxPhotos: 3,
    orientationBias: 'any',
    textCapacity: 'medium',
    noteMaxLines: 4,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryStoryOpener: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryStoryOpener,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 0,
    maxPhotos: 1,
    orientationBias: 'any',
    textCapacity: 'full',
    noteMaxLines: 22,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryStoryContinuation: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryStoryContinuation,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 0,
    maxPhotos: 0,
    orientationBias: 'any',
    textCapacity: 'full',
    noteMaxLines: 30,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryGallery1up: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryGallery1up,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 1,
    maxPhotos: 1,
    orientationBias: 'landscape',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryGallery2up: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryGallery2up,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 2,
    maxPhotos: 2,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryGallery3up: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryGallery3up,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 3,
    maxPhotos: 3,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryGallery4up: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryGallery4up,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 4,
    maxPhotos: 4,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryGallery5up: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryGallery5up,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 5,
    maxPhotos: 5,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryGallery6up: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryGallery6up,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 6,
    maxPhotos: 6,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryNarrative: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryNarrative,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 0,
    maxPhotos: 1,
    orientationBias: 'any',
    textCapacity: 'full',
    noteMaxLines: 40,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryFullBleed: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryFullBleed,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 1,
    maxPhotos: 1,
    orientationBias: 'landscape',
    textCapacity: 'medium',
    noteMaxLines: 4,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryHeroCaption: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryHeroCaption,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 1,
    maxPhotos: 1,
    orientationBias: 'portrait',
    textCapacity: 'full',
    noteMaxLines: 10,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryDuo: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryDuo,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 2,
    maxPhotos: 2,
    orientationBias: 'any',
    textCapacity: 'medium',
    noteMaxLines: 3,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryTrio: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryTrio,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 3,
    maxPhotos: 3,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 2,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.memoryQuad: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.memoryQuad,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 4,
    maxPhotos: 6,
    orientationBias: 'any',
    textCapacity: 'none',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.mapSnapshot: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.mapSnapshot,
    supportedKind: TravelBookPageKind.map,
    minPhotos: 0,
    maxPhotos: 0,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.quoteSimple: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.quoteSimple,
    supportedKind: TravelBookPageKind.quote,
    minPhotos: 0,
    maxPhotos: 0,
    orientationBias: 'any',
    textCapacity: 'full',
    noteMaxLines: 20,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.highlightsMosaic: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.highlightsMosaic,
    supportedKind: TravelBookPageKind.memory,
    minPhotos: 4,
    maxPhotos: 6,
    orientationBias: 'any',
    textCapacity: 'minimal',
    noteMaxLines: 0,
    themeCompatibility: _allThemes,
  ),
  TravelBookTemplateId.closingReflection: TravelBookTemplateSchema(
    templateId: TravelBookTemplateId.closingReflection,
    supportedKind: TravelBookPageKind.back,
    minPhotos: 0,
    maxPhotos: 3,
    orientationBias: 'any',
    textCapacity: 'full',
    noteMaxLines: 10,
    themeCompatibility: _allThemes,
  ),
};

/// Get schema for a specific template.
TravelBookTemplateSchema getTemplateSchema(TravelBookTemplateId id) =>
    _templateSchemas[id]!;

/// Get all template schemas as an iterable.
Iterable<TravelBookTemplateSchema> get allTemplateSchemas =>
    _templateSchemas.values;

/// Find templates matching criteria.
List<TravelBookTemplateSchema> findCompatibleTemplates({
  required TravelBookPageKind kind,
  required TravelBookThemeId themeId,
  int? photoCount,
}) {
  return _templateSchemas.values.where((schema) {
    if (schema.supportedKind != kind) return false;
    if (!schema.isCompatibleWith(themeId)) return false;
    if (photoCount != null && !schema.acceptsPhotoCount(photoCount)) {
      return false;
    }
    return true;
  }).toList();
}
