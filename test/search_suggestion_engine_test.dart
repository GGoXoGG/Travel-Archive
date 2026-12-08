import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/search/domain/search_suggestion_engine.dart';

SearchSuggestion _suggestion(String query, SearchSuggestionSource source) =>
    SearchSuggestion(query: query, source: source);

void main() {
  test(
    'interleaves personal and discovery pools without duplicate queries',
    () {
      final suggestions = SearchSuggestionEngine.build(
        visited: [
          _suggestion('Istanbul', SearchSuggestionSource.visited),
          _suggestion('Ankara', SearchSuggestionSource.visited),
        ],
        planned: [_suggestion('Tokyo', SearchSuggestionSource.planned)],
        wishlist: [_suggestion('Paris', SearchSuggestionSource.wishlist)],
        popular: [
          _suggestion('Paris', SearchSuggestionSource.popular),
          _suggestion('Rome', SearchSuggestionSource.popular),
        ],
        rotation: 0,
      );

      expect(suggestions.map((item) => item.query), [
        'Istanbul',
        'Tokyo',
        'Paris',
        'Rome',
        'Ankara',
      ]);
      expect(
        suggestions.map((item) => item.query.toLowerCase()).toSet(),
        hasLength(suggestions.length),
      );
    },
  );

  test('a new rotation changes the eligible suggestion set predictably', () {
    List<SearchSuggestion> build(int rotation) => SearchSuggestionEngine.build(
      visited: [_suggestion('Istanbul', SearchSuggestionSource.visited)],
      planned: [_suggestion('Tokyo', SearchSuggestionSource.planned)],
      wishlist: [_suggestion('Rome', SearchSuggestionSource.wishlist)],
      popular: [
        _suggestion('Paris', SearchSuggestionSource.popular),
        _suggestion('Kyoto', SearchSuggestionSource.popular),
        _suggestion('Prague', SearchSuggestionSource.popular),
      ],
      rotation: rotation,
    );

    expect(
      build(0).map((item) => item.query),
      isNot(build(1).map((item) => item.query)),
    );
  });
}
