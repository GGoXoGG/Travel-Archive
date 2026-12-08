import '../../domain/travel_book_editorial_copy.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_types.dart';

/// Immutable, render-neutral block view. Preview and PDF paths receive the
/// same block ordering and fallback inputs from this resolver.
class TravelBookResolvedPageData {
  final TravelBookPageSpec spec;
  final String? localeTag;
  final Map<String, TextBlock> textByField;
  final List<PhotoBlock> photos;
  final PhotoLayoutBlock? photoLayout;
  final List<StatRowBlock> stats;
  final CountryListBlock? countryList;
  final List<SummaryMetricBlock> summaryMetrics;
  final JourneyArcBlock? journeyArc;
  final SummaryEditorialBlock? summaryEditorial;
  final StoryHeaderBlock? storyHeader;
  final MemorySurfacePolicyBlock? memorySurfacePolicy;
  final StepMetaBlock? stepMeta;
  final MapBlock? map;
  final BackgroundBlock? background;

  const TravelBookResolvedPageData({
    required this.spec,
    required this.localeTag,
    required this.textByField,
    required this.photos,
    required this.photoLayout,
    required this.stats,
    required this.countryList,
    required this.summaryMetrics,
    required this.journeyArc,
    required this.summaryEditorial,
    required this.storyHeader,
    required this.memorySurfacePolicy,
    required this.stepMeta,
    required this.map,
    required this.background,
  });

  String? get title => textByField['title']?.displayValue ?? storyHeader?.title;
  String? get subtitle => textByField['subtitle']?.displayValue;
  String? get author => textByField['author']?.displayValue;
  String? get location =>
      textByField['locationLabel']?.displayValue ?? storyHeader?.locationLabel;
  String? get date => textByField['date']?.displayValue ?? stepMeta?.dateLabel;
  String? get note => textByField['note']?.displayValue;
  String get brandPrimaryLabel =>
      textByField['brandPrimary']?.displayValue ??
      summaryEditorial?.brandPrimary ??
      TravelBookEditorialCopy.brandPrimary;
  String get brandSecondaryLabel =>
      textByField['brandSecondary']?.displayValue ??
      summaryEditorial?.brandSecondary ??
      TravelBookEditorialCopy.brandSecondary;
  String? get statsText => textByField['stats']?.displayValue;
  String? get coverTitlePosition =>
      textByField['coverTitlePosition']?.displayValue;
  String? get chapterTitle =>
      textByField['chapterTitle']?.displayValue ?? title;
  String? get chapterDate => textByField['chapterDate']?.displayValue ?? date;
  String? get chapterSummary =>
      textByField['chapterSummary']?.displayValue ?? note;
  String? get chapterStats =>
      textByField['chapterStats']?.displayValue ?? statsText;
  String? get quote => textByField['quote']?.displayValue;
  String? get branding => textByField['branding']?.displayValue;
  String? get storyCountryId => storyHeader?.countryId;
  String? get storyCountryName => storyHeader?.countryName;
  String? get storyLocationLabel => storyHeader?.locationLabel ?? location;
  bool get showMemoryMetadata => memorySurfacePolicy?.showMetadata ?? true;
  double get memoryMetadataScale => memorySurfacePolicy?.metadataScale ?? 1.0;
  String? get tripDayLabel => stepMeta?.tripDayLabel;
  String? get weatherLabel => stepMeta?.weatherLabel;
  int? get weatherCode => stepMeta?.weatherCode;
  String? get weatherIconKey => stepMeta?.weatherIconKey;
  String? get temperatureLabel => stepMeta?.temperatureLabel;
  int? get rating => stepMeta?.rating;
  String? get altitudeLabel => stepMeta?.altitudeLabel;
  TravelBookLayoutVariant? get layoutVariant => spec.layoutVariant;
  PhotoBlock? get firstPhoto => photos.isEmpty ? null : photos.first;

  String? summaryCountryIdAt(int index) {
    if (countryList == null) return null;
    if (index < 0 || index >= countryList!.countryIds.length) return null;
    return countryList!.countryIds[index];
  }

  String titleOr(String fallback) {
    final value = title?.trim();
    return value == null || value.isEmpty ? fallback : value;
  }

  String quoteOr(String fallback) {
    final value = quote?.trim();
    return value == null || value.isEmpty ? fallback : value;
  }
}

/// Sole owner of domain-page to render-neutral block classification.
class TravelBookPageResolver {
  const TravelBookPageResolver();

  TravelBookResolvedPageData resolve(
    TravelBookPageSpec spec, {
    String? localeTag,
  }) {
    final texts = <String, TextBlock>{};
    final photos = <PhotoBlock>[];
    PhotoLayoutBlock? photoLayout;
    final stats = <StatRowBlock>[];
    final summaryMetrics = <SummaryMetricBlock>[];
    CountryListBlock? countryList;
    JourneyArcBlock? journeyArc;
    SummaryEditorialBlock? summaryEditorial;
    StoryHeaderBlock? storyHeader;
    MemorySurfacePolicyBlock? memorySurfacePolicy;
    StepMetaBlock? stepMeta;
    MapBlock? map;
    BackgroundBlock? background;

    for (final block in spec.blocks) {
      switch (block) {
        case TextBlock():
          texts[block.field] = block;
        case PhotoBlock():
          photos.add(block);
        case PhotoGridBlock():
          photos.addAll(block.photos);
        case PhotoLayoutBlock():
          photoLayout = block;
        case StatRowBlock():
          stats.add(block);
        case CountryListBlock():
          countryList = block;
        case SummaryMetricBlock():
          summaryMetrics.add(block);
        case JourneyArcBlock():
          journeyArc = block;
        case SummaryEditorialBlock():
          summaryEditorial = block;
        case StoryHeaderBlock():
          storyHeader = block;
        case MemorySurfacePolicyBlock():
          memorySurfacePolicy = block;
        case StepMetaBlock():
          stepMeta = block;
        case MapBlock():
          map = block;
        case BackgroundBlock():
          background = block;
        default:
          break;
      }
    }
    photos.sort((a, b) => a.slot.compareTo(b.slot));
    return TravelBookResolvedPageData(
      spec: spec,
      localeTag: localeTag,
      textByField: Map.unmodifiable(texts),
      photos: List.unmodifiable(photos),
      photoLayout: photoLayout,
      stats: List.unmodifiable(stats),
      countryList: countryList,
      summaryMetrics: List.unmodifiable(summaryMetrics),
      journeyArc: journeyArc,
      summaryEditorial: summaryEditorial,
      storyHeader: storyHeader,
      memorySurfacePolicy: memorySurfacePolicy,
      stepMeta: stepMeta,
      map: map,
      background: background,
    );
  }
}
