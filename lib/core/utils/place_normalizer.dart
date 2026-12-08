/// Unicode-safe place name normalizer for deduplication.
/// Used by seeder and dedup service to compare place names consistently.
class PlaceNormalizer {
  /// Normalize a place name for comparison:
  /// 1. Trim whitespace
  /// 2. Lowercase
  /// 3. Expand common abbreviations (St. → Saint, Mt. → Mount)
  /// 4. Remove quotes and apostrophes
  /// 5. Collapse multiple spaces
  static String normalize(String name) {
    var n = name.trim().toLowerCase();

    // Expand abbreviations
    n = n.replaceAll(RegExp(r'\bst\.?\s'), 'saint ');
    n = n.replaceAll(RegExp(r'\bmt\.?\s'), 'mount ');
    n = n.replaceAll(RegExp(r'\bft\.?\s'), 'fort ');

    // Remove quotes and apostrophes
    n = n.replaceAll(RegExp('[\'"`\u2018\u2019\u201C\u201D]'), '');

    // Remove parenthesized suffixes like "(city)" or "(province)"
    n = n.replaceAll(RegExp(r'\s*\([^)]*\)\s*'), ' ');

    // Collapse whitespace
    n = n.replaceAll(RegExp(r'\s+'), ' ').trim();

    return n;
  }

  /// Check if two place names are the same after normalization.
  static bool isSameName(String a, String b) {
    return normalize(a) == normalize(b);
  }

  /// Fuzzy prefix match — first N chars match.
  static bool prefixMatch(String a, String b, {int chars = 5}) {
    final na = normalize(a);
    final nb = normalize(b);
    if (na.length < chars || nb.length < chars) return na == nb;
    return na.substring(0, chars) == nb.substring(0, chars);
  }
}
