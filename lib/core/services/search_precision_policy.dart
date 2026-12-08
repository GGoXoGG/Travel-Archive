import '../utils/search_normalizer.dart';

/// Keeps type-ahead results useful once the user has expressed a clear intent.
///
/// Fuzzy matching remains available as a recovery path for typos, but it must
/// not dilute an already available exact, token or prefix result. For example,
/// after `istan` finds Istanbul, unrelated fuzzy matches such as Patan and
/// Aswan are not useful suggestions anymore.
class SearchPrecisionPolicy {
  const SearchPrecisionPolicy._();

  /// Country names are short and type-ahead intent is overwhelmingly a name
  /// prefix. Broad infix matches turn a query like `istan` into every `-stan`
  /// country, so they are excluded while typo recovery remains available.
  static List<T> retainCountryTypeaheadMatches<T>(
    Iterable<T> items,
    SearchTextMatch Function(T item) matchFor,
  ) => retainStrongMatchesWhenAvailable(
    items.where((item) => matchFor(item).tier != SearchMatchTier.contains),
    matchFor,
  );

  static List<T> retainStrongMatchesWhenAvailable<T>(
    Iterable<T> items,
    SearchTextMatch Function(T item) matchFor,
  ) {
    final values = items.toList(growable: false);
    if (!values.any((item) => matchFor(item).isStrong)) return values;
    return values
        .where((item) => matchFor(item).isStrong)
        .toList(growable: false);
  }
}
