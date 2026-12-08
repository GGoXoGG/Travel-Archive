import 'travel_book_source_spec.dart';

// Core enums and value types for Travel Book V2.

/// Hard physical capacity shared by the durable editor model and the adaptive
/// layout engine. Keeping this in the domain layer prevents editor, paginator
/// and renderer-facing services from drifting to different page capacities.
const int travelBookMaxPhotosPerMemoryPage = 6;

/// Project lifecycle state machine.
///
/// ```
/// wizard → draft → generating → ready ↔ exporting
///                  ↘ failed (retryable)
/// ```
enum TravelBookStatus {
  draft,
  generating,
  ready,
  exporting,
  failed;

  bool get canGenerate => this == draft || this == ready || this == failed;
  bool get canExport => this == ready;
  bool get canEdit => this == ready;
}

/// The sole supported persisted/output format. Legacy unknown strings resolve
/// to landscape in project loading; no portrait authoring/export mode exists.
enum TravelBookFormatId {
  polarstepsLandscape297x210;

  double get pageAspectRatio => 297 / 210;
}

/// Polarsteps-like color families layered on top of the editorial base theme.
enum TravelBookThemeColorId {
  oceanBlue,
  forestGreen,
  sunrisePink,
  volcanicBlack,
}

/// Cover title anchoring positions inspired by the Polarsteps editor.
enum TravelBookCoverTitlePosition {
  centerCenter,
  centerBottom,
  centerTop,
  leftBottom,
}

/// Canonical preview freshness state.
enum TravelBookPreviewState {
  empty,
  stale,
  ready;

  bool get isFresh => this == ready;
}

/// Canonical page kinds.
enum TravelBookPageKind {
  cover,
  intro,
  summary,
  sectionDivider,
  daySummary,
  memory,
  map,
  quote,
  highlights,
  closingSummary,
  back;

  /// Structural pages cannot be deleted by the user.
  bool get isStructural =>
      this == cover || this == back || this == closingSummary;

  /// Whether this page kind can be added manually by the user.
  bool get isManuallyAddable => this == memory || this == map || this == quote;
}

/// V1 template identifiers.
enum TravelBookTemplateId {
  coverHero,
  introWelcome,
  summaryInfographic,
  summaryCountriesStats,
  summaryEditorial,
  summaryWorldMap,
  sectionDividerCity,
  daySummaryCompact,
  memoryStoryOpener,
  memoryStoryContinuation,
  memoryGallery1up,
  memoryGallery2up,
  memoryGallery3up,
  memoryGallery4up,
  memoryGallery5up,
  memoryGallery6up,
  memoryFullBleed,
  memoryHeroCaption,
  memoryDuo,
  memoryTrio,
  memoryQuad,
  mapSnapshot,
  quoteSimple,
  highlightsMosaic,
  closingReflection,
  memoryNarrative,
}

/// Map viewport behavior for summary and map pages.
enum TravelBookMapViewportMode { fitRoute, fullWorld }

/// Map visual families used by preview and PDF rendering.
enum TravelBookMapVisualStyle { lightAtlas, darkSatellite }

/// Layout variants refine how a template arranges its content without
/// introducing new template identifiers.
enum TravelBookLayoutVariant {
  singlePhotoCard,
  singlePhotoStory,
  singlePhotoStoryReversed,
  duoStacked,
  duoSideBySide,
  duoBalanced,
  duoAsymmetric,
  duoAsymmetricStrong,
  trioHeroLeft,
  trioHeroTop,
  trioBalanced,
  quadBalanced,
  quadHeroTop,
  quadHeroPlus3,
  quadDense,
  highlightsFour,
  highlightsThree,
  heroCaptionCompact,
  heroCaptionEditorial,
  heroCaptionStory,
  duoPhotoCaption,
  trioTextAssist,
  quadCurated,
  sectionPhotoHeavy,
  sectionSummaryHeavy,
}

/// V1 theme identifiers.
enum TravelBookThemeId { minimal, vintage, modernMagazine }

/// Photo orientation derived from aspect ratio.
enum PhotoOrientation {
  landscape,
  portrait,
  square,
  panorama;

  static PhotoOrientation fromDimensions(int width, int height) {
    if (height == 0) return square;
    final ar = width / height;
    if (ar >= 2.0) return panorama;
    if (ar > 1.2) return landscape;
    if (ar < 0.8) return portrait;
    return square;
  }
}

/// Defines the durable source and optional wizard subset that feed a book.
class BookSourceScope {
  final TravelBookSourceSpec sourceSpec;

  /// Null means every memory resolved by [sourceSpec].
  final Set<String>? selectedMemoryIds;

  /// Backward-compatible Trip constructor used by existing callers and tests.
  BookSourceScope({required String tripId, this.selectedMemoryIds})
    : sourceSpec = TravelBookSourceSpec.trip(tripId: tripId);

  const BookSourceScope.fromSpec({
    required this.sourceSpec,
    this.selectedMemoryIds,
  });

  String get tripId => sourceSpec.tripId ?? '';

  bool get isAllMemories => selectedMemoryIds == null;
}

/// User preferences captured in the wizard.
class TravelBookGenerationPrefs {
  final TravelBookThemeId themeId;
  final TravelBookFormatId formatId;
  final TravelBookThemeColorId themeColorId;
  final String pageBackgroundColorHex;
  final String textColorHex;
  final bool allowLowContrastText;
  final String? coverPhotoId;
  final String? coverBackgroundColorHex;
  final bool coverBackgroundColorIsManual;
  final String? subtitle;
  final String titleAlignment;
  final bool mapPagesEnabled;
  final bool showStepText;
  final bool showWeather;
  final String? bookAuthor;
  final String? titlePagePhotoId;
  final TravelBookCoverTitlePosition coverTitlePosition;
  final String localeTag;

  const TravelBookGenerationPrefs({
    required this.themeId,
    this.formatId = TravelBookFormatId.polarstepsLandscape297x210,
    this.themeColorId = TravelBookThemeColorId.oceanBlue,
    this.pageBackgroundColorHex = '#FFFFFF',
    this.textColorHex = '#111827',
    this.allowLowContrastText = false,
    this.coverPhotoId,
    this.coverBackgroundColorHex,
    this.coverBackgroundColorIsManual = false,
    this.subtitle,
    this.titleAlignment = 'left',
    this.mapPagesEnabled = true,
    this.showStepText = true,
    this.showWeather = false,
    this.bookAuthor,
    this.titlePagePhotoId,
    this.coverTitlePosition = TravelBookCoverTitlePosition.centerBottom,
    required this.localeTag,
  });
}

class TravelBookNarrativePaginationResult {
  final List<String> pageTexts;
  final bool usesSidebarPhoto;

  const TravelBookNarrativePaginationResult({
    required this.pageTexts,
    required this.usesSidebarPhoto,
  });
}

/// Lightweight photo metrics used by the generator.
class PhotoMetrics {
  final String photoId;
  final int width;
  final int height;
  final PhotoOrientation orientation;
  final String? dominantColorHex;

  const PhotoMetrics({
    required this.photoId,
    required this.width,
    required this.height,
    required this.orientation,
    this.dominantColorHex,
  });

  double get aspectRatio => height == 0 ? 1 : width / height;
}
