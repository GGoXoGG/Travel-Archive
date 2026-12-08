import '../utils/search_normalizer.dart';

/// UI projection for the fully local VNext search pipeline.
class UnifiedSearchResult {
  final String canonicalKey;
  final String displayName;
  final String subtitle;
  final SearchEntityType entityType;
  final List<SearchEvidence> evidence;
  final SearchTextMatch textMatch;
  final SearchRankKey rankKey;

  int get rankScore => rankKey.bandedScore;

  const UnifiedSearchResult({
    required this.canonicalKey,
    required this.displayName,
    required this.subtitle,
    required this.entityType,
    required this.evidence,
    required this.textMatch,
    required this.rankKey,
  });
}

enum SearchEntityType { country, destination, poi, memory, trip }

class SearchEvidence {
  final SearchSource source;
  final dynamic item;
  final String sourceId;

  const SearchEvidence({
    required this.source,
    required this.item,
    required this.sourceId,
  });
}

/// VNext global geography search has no provider/reference merge branch.
enum SearchSource { localDb }

/// Lexicographic sort key. Text relevance is compared before product-state
/// signals so exact/prefix/fuzzy tiers remain deterministic.
class SearchRankKey implements Comparable<SearchRankKey> {
  final SearchTextMatch textMatch;
  final int localPenalty;
  final int statusPenalty;
  final int proximityPenalty;
  final int prominencePenalty;
  final String stableKey;

  const SearchRankKey({
    required this.textMatch,
    required this.localPenalty,
    required this.statusPenalty,
    required this.proximityPenalty,
    required this.prominencePenalty,
    required this.stableKey,
  });

  int get bandedScore =>
      textMatch.bandedScore +
      _bounded(localPenalty, 0, 9) * 1000 +
      _bounded(statusPenalty, 0, 9) * 100 +
      _bounded(proximityPenalty, 0, 9) * 10 +
      _bounded(prominencePenalty, 0, 9);

  static int _bounded(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  @override
  int compareTo(SearchRankKey other) {
    var result = textMatch.compareTo(other.textMatch);
    if (result != 0) return result;
    result = localPenalty.compareTo(other.localPenalty);
    if (result != 0) return result;
    result = statusPenalty.compareTo(other.statusPenalty);
    if (result != 0) return result;
    result = proximityPenalty.compareTo(other.proximityPenalty);
    if (result != 0) return result;
    result = prominencePenalty.compareTo(other.prominencePenalty);
    if (result != 0) return result;
    return stableKey.compareTo(other.stableKey);
  }
}
