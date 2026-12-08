/// Text normalization and deterministic relevance primitives shared by every
/// Travel Archive search source.
///
/// The important invariant is that non-text signals (visited, distance,
/// popularity) never change the text-match tier. An exact match therefore
/// cannot be overtaken by a nearby prefix or fuzzy result.
enum SearchMatchTier { exact, tokenExact, prefix, fuzzy, contains, none }

class SearchTextMatch implements Comparable<SearchTextMatch> {
  final SearchMatchTier tier;
  final int editDistance;
  final int tokenPenalty;
  final int leadingPenalty;
  final int lengthPenalty;
  final String matchedValue;

  const SearchTextMatch({
    required this.tier,
    this.editDistance = 0,
    this.tokenPenalty = 0,
    this.leadingPenalty = 0,
    this.lengthPenalty = 0,
    this.matchedValue = '',
  });

  static const none = SearchTextMatch(tier: SearchMatchTier.none);

  bool get isMatch => tier != SearchMatchTier.none;
  bool get isStrong => tier.index <= SearchMatchTier.prefix.index;

  @override
  int compareTo(SearchTextMatch other) {
    var result = tier.index.compareTo(other.tier.index);
    if (result != 0) return result;
    // Within a tier, matching the whole entity name is stronger than finding
    // a similar token buried in a longer name. This prevents queries such as
    // `mnih` from preferring `Ho Chi Minh City` over `Munich`.
    result = tokenPenalty.compareTo(other.tokenPenalty);
    if (result != 0) return result;
    result = editDistance.compareTo(other.editDistance);
    if (result != 0) return result;
    // A typo that preserves the first character is usually the intended
    // entity rather than an unrelated equally distant word. Example:
    // `mnih` must rank `Munich` ahead of `Vinh` even though both have edit
    // distance two.
    result = leadingPenalty.compareTo(other.leadingPenalty);
    if (result != 0) return result;
    return lengthPenalty.compareTo(other.lengthPenalty);
  }

  /// Stable compatibility score. The million-point tier bands make it
  /// impossible for any later tie-breaker to cross a text tier.
  int get bandedScore =>
      tier.index * 1000000000 +
      _bounded(tokenPenalty, 0, 99) * 10000000 +
      _bounded(editDistance, 0, 99) * 100000 +
      _bounded(leadingPenalty, 0, 9) * 10000 +
      _bounded(lengthPenalty, 0, 999) * 10;

  static int _bounded(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }
}

class SearchNormalizer {
  static final RegExp _apostrophePattern = RegExp(
    r"[\u2019'`\u00b4]",
    unicode: true,
  );
  static final RegExp _nonWordPattern = RegExp(
    r'[^\p{L}\p{N}\p{M}\s-]',
    unicode: true,
  );
  static final RegExp _separatorPattern = RegExp(r'[-_/]+', unicode: true);
  static final RegExp _combiningMarkPattern = RegExp(r'\p{M}+', unicode: true);
  static final RegExp _spacePattern = RegExp(r'\s+', unicode: true);

  static const Map<String, String> _charMap = <String, String>{
    '\u00e0': 'a',
    '\u00e1': 'a',
    '\u00e2': 'a',
    '\u00e3': 'a',
    '\u00e4': 'a',
    '\u00e5': 'a',
    '\u0101': 'a',
    '\u0103': 'a',
    '\u0105': 'a',
    '\u00e7': 'c',
    '\u0107': 'c',
    '\u010d': 'c',
    '\u010f': 'd',
    '\u0111': 'd',
    '\u00e8': 'e',
    '\u00e9': 'e',
    '\u00ea': 'e',
    '\u00eb': 'e',
    '\u0113': 'e',
    '\u0117': 'e',
    '\u0119': 'e',
    '\u011f': 'g',
    '\u01e7': 'g',
    '\u00ec': 'i',
    '\u00ed': 'i',
    '\u00ee': 'i',
    '\u00ef': 'i',
    '\u012b': 'i',
    '\u0131': 'i',
    '\u0130': 'i',
    '\u0142': 'l',
    '\u00f1': 'n',
    '\u0144': 'n',
    '\u0148': 'n',
    '\u00f2': 'o',
    '\u00f3': 'o',
    '\u00f4': 'o',
    '\u00f5': 'o',
    '\u00f6': 'o',
    '\u00f8': 'o',
    '\u014d': 'o',
    '\u0159': 'r',
    '\u015f': 's',
    '\u015b': 's',
    '\u0161': 's',
    '\u00df': 'ss',
    '\u0165': 't',
    '\u00f9': 'u',
    '\u00fa': 'u',
    '\u00fb': 'u',
    '\u00fc': 'u',
    '\u016b': 'u',
    '\u00fd': 'y',
    '\u00ff': 'y',
    '\u017e': 'z',
    '\u017a': 'z',
    '\u017c': 'z',
    '\u00e6': 'ae',
    '\u0153': 'oe',
  };

  static String normalize(String value) {
    if (value.trim().isEmpty) return '';

    final buffer = StringBuffer();
    for (final rune in value.trim().toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_charMap[char] ?? char);
    }

    return buffer
        .toString()
        .replaceAll(_apostrophePattern, '')
        .replaceAll(_combiningMarkPattern, '')
        .replaceAll(_nonWordPattern, ' ')
        .replaceAll(_separatorPattern, ' ')
        .replaceAll(_spacePattern, ' ')
        .trim();
  }

  static Set<String> alternateSpellings(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return const <String>{};

    final aliases = <String>{};
    final germanStyle = trimmed
        .replaceAll('\u00c4', 'Ae')
        .replaceAll('\u00d6', 'Oe')
        .replaceAll('\u00dc', 'Ue')
        .replaceAll('\u00e4', 'ae')
        .replaceAll('\u00f6', 'oe')
        .replaceAll('\u00fc', 'ue')
        .replaceAll('\u00df', 'ss');
    if (germanStyle != trimmed) aliases.add(germanStyle);

    final normalized = normalize(trimmed);
    if (normalized.isNotEmpty && normalized != trimmed.toLowerCase()) {
      aliases.add(normalized);
    }
    return aliases;
  }

  static bool matches(String query, Iterable<String?> values) {
    if (normalize(query).isEmpty) return true;
    return bestMatch(query, values).isMatch;
  }

  static SearchTextMatch bestMatch(
    String query,
    Iterable<String?> values, {
    bool allowFuzzy = true,
  }) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return SearchTextMatch.none;

    var best = SearchTextMatch.none;
    for (final value in values) {
      if (value == null || value.trim().isEmpty) continue;
      final normalizedValue = normalize(value);
      final candidate = evaluateNormalized(
        normalizedQuery,
        normalizedValue,
        allowFuzzy: allowFuzzy,
      );
      if (candidate.compareTo(best) < 0) best = candidate;
      if (best.tier == SearchMatchTier.exact) break;
    }
    return best;
  }

  static SearchTextMatch evaluateNormalized(
    String normalizedQuery,
    String normalizedTarget, {
    bool allowFuzzy = true,
  }) {
    if (normalizedQuery.isEmpty || normalizedTarget.isEmpty) {
      return SearchTextMatch.none;
    }

    final rawLengthPenalty = (normalizedTarget.length - normalizedQuery.length)
        .abs();
    final lengthPenalty = rawLengthPenalty > 999 ? 999 : rawLengthPenalty;
    final leadingPenalty = _leadingPenalty(normalizedQuery, normalizedTarget);
    if (normalizedTarget == normalizedQuery) {
      return SearchTextMatch(
        tier: SearchMatchTier.exact,
        lengthPenalty: lengthPenalty,
        matchedValue: normalizedTarget,
      );
    }

    final queryTokens = _tokens(normalizedQuery);
    final targetTokens = _tokens(normalizedTarget);
    if (queryTokens.isNotEmpty && queryTokens.every(targetTokens.contains)) {
      return SearchTextMatch(
        tier: SearchMatchTier.tokenExact,
        tokenPenalty: targetTokens.length - queryTokens.length,
        lengthPenalty: lengthPenalty,
        matchedValue: normalizedTarget,
      );
    }

    if (normalizedTarget.startsWith(normalizedQuery) ||
        _tokensPrefixMatch(queryTokens, targetTokens)) {
      return SearchTextMatch(
        tier: SearchMatchTier.prefix,
        tokenPenalty: (targetTokens.length - queryTokens.length).abs(),
        lengthPenalty: lengthPenalty,
        matchedValue: normalizedTarget,
      );
    }

    if (allowFuzzy && normalizedQuery.length >= 4) {
      final maxDistance = maxEditDistance(normalizedQuery);
      final distance = damerauLevenshtein(
        normalizedQuery,
        normalizedTarget,
        maxDistance: maxDistance,
      );
      if (distance <= maxDistance) {
        return SearchTextMatch(
          tier: SearchMatchTier.fuzzy,
          editDistance: distance,
          leadingPenalty: leadingPenalty,
          lengthPenalty: lengthPenalty,
          matchedValue: normalizedTarget,
        );
      }

      final tokenDistance = _bestTokenFuzzyDistance(
        queryTokens,
        targetTokens,
        maxDistance,
      );
      if (tokenDistance != null) {
        return SearchTextMatch(
          tier: SearchMatchTier.fuzzy,
          editDistance: tokenDistance,
          tokenPenalty: (targetTokens.length - queryTokens.length).abs(),
          leadingPenalty: leadingPenalty,
          lengthPenalty: lengthPenalty,
          matchedValue: normalizedTarget,
        );
      }
    }

    // Contains remains available as a recovery tier for deliberate infix
    // searches. Entity-specific type-ahead policies can opt out of this broad
    // tier where it would be noisy (for example, country search).
    if (normalizedTarget.contains(normalizedQuery)) {
      return SearchTextMatch(
        tier: SearchMatchTier.contains,
        tokenPenalty: (targetTokens.length - queryTokens.length).abs(),
        lengthPenalty: lengthPenalty,
        matchedValue: normalizedTarget,
      );
    }

    // Token-level contains: every query token must be a *prefix* of at least
    // one target token. This keeps multi-word partial queries useful even
    // where the whole normalized query is not contiguous.
    if (queryTokens.isNotEmpty &&
        queryTokens.every(
          (queryToken) =>
              targetTokens.any((target) => target.startsWith(queryToken)),
        )) {
      return SearchTextMatch(
        tier: SearchMatchTier.contains,
        tokenPenalty: (targetTokens.length - queryTokens.length).abs(),
        lengthPenalty: lengthPenalty,
        matchedValue: normalizedTarget,
      );
    }

    return SearchTextMatch.none;
  }

  static int maxEditDistance(String normalizedQuery) {
    final compactLength = compact(normalizedQuery).length;
    if (compactLength <= 3) return 1;
    if (compactLength == 4) return 2;
    if (compactLength <= 8) return 2;
    if (compactLength <= 15) return 2;
    return 3;
  }

  /// Space-free normalized form used only by substring candidate indexes.
  /// Final matching still uses the regular normalized value so token boundaries
  /// remain available to the ranker.
  static String compact(String value) => normalize(value).replaceAll(' ', '');

  /// Escapes user input for a bound SQLite LIKE pattern. Callers must add
  /// `ESCAPE '\'` to the SQL expression.
  static String escapeSqlLike(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  /// Returns a stable, evenly sampled set of compact trigrams for candidate
  /// retrieval. Final relevance must still be verified with [bestMatch].
  static List<String> trigramTerms(String value, {int maxTerms = 16}) {
    final normalized = compact(value);
    if (normalized.length < 3 || maxTerms <= 0) {
      return const <String>[];
    }

    final grams = <String>[];
    for (var i = 0; i <= normalized.length - 3; i++) {
      final gram = normalized.substring(i, i + 3);
      if (!grams.contains(gram)) grams.add(gram);
    }
    if (grams.length <= maxTerms) return List<String>.unmodifiable(grams);

    final sampled = <String>{grams.first};
    for (var i = 1; i < maxTerms - 1; i++) {
      sampled.add(grams[(i * (grams.length - 1) / (maxTerms - 1)).round()]);
    }
    sampled.add(grams.last);
    return List<String>.unmodifiable(sampled);
  }

  /// Legacy FTS helper retained for source compatibility.
  static String? trigramFtsQuery(String value, {int maxTerms = 16}) {
    final grams = trigramTerms(value, maxTerms: maxTerms);
    if (grams.isEmpty) return null;
    return grams
        .map((gram) {
          final escaped = gram.replaceAll('"', '""');
          return '"$escaped"';
        })
        .join(' OR ');
  }

  static int damerauLevenshtein(String left, String right, {int? maxDistance}) {
    if (left == right) return 0;
    final a = left.runes.toList(growable: false);
    final b = right.runes.toList(growable: false);
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    if (maxDistance != null && (a.length - b.length).abs() > maxDistance) {
      return maxDistance + 1;
    }

    var previousPrevious = List<int>.filled(b.length + 1, 0);
    var previous = List<int>.generate(b.length + 1, (index) => index);
    for (var i = 1; i <= a.length; i++) {
      final current = List<int>.filled(b.length + 1, 0)..[0] = i;
      var rowMin = current[0];
      for (var j = 1; j <= b.length; j++) {
        final substitutionCost = a[i - 1] == b[j - 1] ? 0 : 1;
        var value = _min3(
          current[j - 1] + 1,
          previous[j] + 1,
          previous[j - 1] + substitutionCost,
        );
        if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
          final transposition = previousPrevious[j - 2] + 1;
          if (transposition < value) value = transposition;
        }
        current[j] = value;
        if (value < rowMin) rowMin = value;
      }
      if (maxDistance != null && rowMin > maxDistance) {
        return maxDistance + 1;
      }
      previousPrevious = previous;
      previous = current;
    }
    return previous[b.length];
  }

  /// Retained for compatibility with older tests and diagnostics.
  static int matchQuality(String normalizedQuery, String normalizedTarget) {
    final match = evaluateNormalized(normalizedQuery, normalizedTarget);
    return switch (match.tier) {
      SearchMatchTier.exact => 0,
      SearchMatchTier.tokenExact => 50,
      SearchMatchTier.prefix => 100,
      SearchMatchTier.fuzzy => 150 + match.editDistance,
      SearchMatchTier.contains => 200,
      SearchMatchTier.none => 300,
    };
  }

  static double bigramSimilarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.length < 2 || b.length < 2) return 0.0;
    final bigramsA = _bigrams(a);
    final bigramsB = _bigrams(b);
    if (bigramsA.isEmpty || bigramsB.isEmpty) return 0.0;
    var intersectionCount = 0;
    final bCopy = Map<String, int>.from(bigramsB);
    for (final entry in bigramsA.entries) {
      final bCount = bCopy[entry.key] ?? 0;
      if (bCount <= 0) continue;
      final overlap = entry.value < bCount ? entry.value : bCount;
      intersectionCount += overlap;
      bCopy[entry.key] = bCount - overlap;
    }
    final total =
        bigramsA.values.fold<int>(0, (sum, value) => sum + value) +
        bigramsB.values.fold<int>(0, (sum, value) => sum + value);
    return (2 * intersectionCount) / total;
  }

  static List<String> _tokens(String value) => value
      .split(' ')
      .where((token) => token.isNotEmpty)
      .toList(growable: false);

  static bool _tokensPrefixMatch(List<String> query, List<String> target) {
    if (query.isEmpty || query.length > target.length) return false;
    var targetIndex = 0;
    for (final queryToken in query) {
      var matched = false;
      while (targetIndex < target.length) {
        if (target[targetIndex].startsWith(queryToken)) {
          matched = true;
          targetIndex++;
          break;
        }
        targetIndex++;
      }
      if (!matched) return false;
    }
    return true;
  }

  static int? _bestTokenFuzzyDistance(
    List<String> queryTokens,
    List<String> targetTokens,
    int maxDistance,
  ) {
    if (queryTokens.isEmpty || targetTokens.isEmpty) return null;
    var total = 0;
    for (final queryToken in queryTokens) {
      if (queryToken.length < 4) return null;
      var best = maxDistance + 1;
      for (final targetToken in targetTokens) {
        final distance = damerauLevenshtein(
          queryToken,
          targetToken,
          maxDistance: maxDistance,
        );
        if (distance < best) best = distance;
      }
      if (best > maxDistance) return null;
      total += best;
    }
    return total;
  }

  static int _min3(int a, int b, int c) {
    var result = a < b ? a : b;
    if (c < result) result = c;
    return result;
  }

  static int _leadingPenalty(String query, String target) {
    if (query.isEmpty || target.isEmpty) return 1;
    return query.runes.first == target.runes.first ? 0 : 1;
  }

  static Map<String, int> _bigrams(String value) {
    final map = <String, int>{};
    for (var i = 0; i < value.length - 1; i++) {
      final gram = value.substring(i, i + 2);
      map[gram] = (map[gram] ?? 0) + 1;
    }
    return map;
  }
}
