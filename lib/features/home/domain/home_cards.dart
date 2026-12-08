enum HomeInsightKind { thisMonth, topDestination, worldProgress }

enum HomeInsightVisual { bars, destination, world }

class HomeInsightCardData {
  final HomeInsightKind kind;
  final String title;
  final String primaryValue;
  final String? primaryUnit;
  final String subtitle;
  final HomeInsightVisual visual;
  final List<int> barValues;
  final int? progressPercent;

  const HomeInsightCardData({
    required this.kind,
    required this.title,
    required this.primaryValue,
    this.primaryUnit,
    required this.subtitle,
    required this.visual,
    this.barValues = const [],
    this.progressPercent,
  });

  String get selectionKey =>
      '${kind.name}|$title|$primaryValue|${primaryUnit ?? ''}|$subtitle';
}

enum HomeSuggestionKind {
  draft,
  lastPlace,
  onThisDay,
  travelBook,
  importPrompt,
  firstMemory,
}

enum HomeSuggestionVisual { draft, memory, travelBook, import }

class HomeSuggestionCardData {
  final HomeSuggestionKind kind;
  final String title;
  final String headline;
  final String subtitle;
  final String ctaLabel;
  final HomeSuggestionVisual visual;
  final String? imagePath;
  final String? route;

  const HomeSuggestionCardData({
    required this.kind,
    required this.title,
    required this.headline,
    required this.subtitle,
    required this.ctaLabel,
    required this.visual,
    this.imagePath,
    this.route,
  });
}

String homeLastPlaceMapRoute({
  required String countryId,
  required String placeId,
}) =>
    '/country/${Uri.encodeComponent(countryId)}/destination/'
    '${Uri.encodeComponent(placeId)}/map';

HomeInsightCardData selectHomeInsightForDay({
  required List<HomeInsightCardData> eligibleInsights,
  required DateTime date,
  required HomeInsightCardData fallback,
}) {
  if (eligibleInsights.isEmpty) return fallback;

  final sorted = [...eligibleInsights]
    ..sort((a, b) => a.selectionKey.compareTo(b.selectionKey));
  final dateKey = date.year * 10000 + date.month * 100 + date.day;
  final poolKey = sorted.map((card) => card.selectionKey).join('||');
  final index = _stablePositiveHash('$dateKey|$poolKey') % sorted.length;
  return sorted[index];
}

HomeInsightCardData selectHomeInsightForRotation({
  required List<HomeInsightCardData> eligibleInsights,
  required int rotationSeed,
  required HomeInsightCardData fallback,
}) {
  if (eligibleInsights.isEmpty) return fallback;

  final sorted = [...eligibleInsights]
    ..sort((a, b) => a.selectionKey.compareTo(b.selectionKey));
  return sorted[rotationSeed.abs() % sorted.length];
}

HomeSuggestionCardData selectHomeSuggestion({
  required List<HomeSuggestionCardData> eligibleSuggestions,
  required int rotationSeed,
  required HomeSuggestionCardData fallback,
}) {
  if (eligibleSuggestions.isEmpty) return fallback;

  final sorted = [...eligibleSuggestions]
    ..sort((a, b) {
      final kindOrder = a.kind.index.compareTo(b.kind.index);
      return kindOrder != 0 ? kindOrder : a.headline.compareTo(b.headline);
    });
  return sorted[rotationSeed.abs() % sorted.length];
}

int _stablePositiveHash(String value) {
  var hash = 0;
  for (final unit in value.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return hash;
}
