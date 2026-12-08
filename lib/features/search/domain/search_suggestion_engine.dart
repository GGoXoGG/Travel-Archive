import '../../../core/utils/search_normalizer.dart';

/// The provenance of a search suggestion. It is deliberately kept separate
/// from display text so ranking can evolve without changing the UI contract.
enum SearchSuggestionSource { visited, planned, wishlist, popular }

class SearchSuggestion {
  final String query;
  final SearchSuggestionSource source;

  const SearchSuggestion({required this.query, required this.source});
}

/// Candidate generation + diversity pass for the zero-query search state.
///
/// This is the compact, on-device version of the retrieval/ranking pattern
/// used by large recommendation surfaces: generate candidates from distinct
/// intent pools, deduplicate by normalized entity name, then interleave pools
/// so the screen never becomes a wall of the same kind of suggestion.
class SearchSuggestionEngine {
  const SearchSuggestionEngine._();

  static List<SearchSuggestion> build({
    required Iterable<SearchSuggestion> visited,
    required Iterable<SearchSuggestion> planned,
    required Iterable<SearchSuggestion> wishlist,
    required Iterable<SearchSuggestion> popular,
    required int rotation,
    int limit = 5,
  }) {
    if (limit <= 0) return const <SearchSuggestion>[];

    final pools = <SearchSuggestionSource, List<SearchSuggestion>>{
      SearchSuggestionSource.visited: _rotatedUnique(
        visited,
        rotation: rotation,
      ),
      SearchSuggestionSource.planned: _rotatedUnique(
        planned,
        rotation: rotation + 1,
      ),
      SearchSuggestionSource.wishlist: _rotatedUnique(
        wishlist,
        rotation: rotation + 2,
      ),
      SearchSuggestionSource.popular: _rotatedUnique(
        popular,
        rotation: rotation + 3,
      ),
    };

    // Personal history stays prominent, while a popular destination guarantees
    // a discovery opportunity. Empty pools are simply skipped.
    const firstPass = <SearchSuggestionSource>[
      SearchSuggestionSource.visited,
      SearchSuggestionSource.planned,
      SearchSuggestionSource.wishlist,
      SearchSuggestionSource.popular,
    ];
    final sourceOrder = <SearchSuggestionSource>[
      ...firstPass.skip(rotation.abs() % firstPass.length),
      ...firstPass.take(rotation.abs() % firstPass.length),
    ];
    final cursors = <SearchSuggestionSource, int>{
      for (final source in SearchSuggestionSource.values) source: 0,
    };
    final selected = <SearchSuggestion>[];
    final seenQueries = <String>{};

    void takeNext(SearchSuggestionSource source) {
      final candidates = pools[source] ?? const <SearchSuggestion>[];
      var cursor = cursors[source] ?? 0;
      while (cursor < candidates.length) {
        final candidate = candidates[cursor++];
        final normalized = SearchNormalizer.normalize(candidate.query);
        if (normalized.isNotEmpty && seenQueries.add(normalized)) {
          selected.add(candidate);
          break;
        }
      }
      cursors[source] = cursor;
    }

    for (final source in sourceOrder) {
      if (selected.length == limit) break;
      takeNext(source);
    }
    while (selected.length < limit) {
      final previousLength = selected.length;
      for (final source in sourceOrder) {
        if (selected.length == limit) break;
        takeNext(source);
      }
      if (selected.length == previousLength) break;
    }
    return List<SearchSuggestion>.unmodifiable(selected);
  }

  static List<SearchSuggestion> _rotatedUnique(
    Iterable<SearchSuggestion> source, {
    required int rotation,
  }) {
    final seen = <String>{};
    final values = <SearchSuggestion>[];
    for (final candidate in source) {
      final normalized = SearchNormalizer.normalize(candidate.query);
      if (normalized.isNotEmpty && seen.add(normalized)) values.add(candidate);
    }
    if (values.length < 2) return values;
    final offset = rotation.abs() % values.length;
    return <SearchSuggestion>[...values.skip(offset), ...values.take(offset)];
  }
}

/// Each zero-query screen receives a new, stable rotation. Keeping this
/// session-local avoids persisting behavioural data while still ensuring that
/// a rebuild of the same screen does not reshuffle its chips.
class SearchSuggestionRotation {
  SearchSuggestionRotation._();

  static int _value = 0;

  static int next() => _value++;
}
