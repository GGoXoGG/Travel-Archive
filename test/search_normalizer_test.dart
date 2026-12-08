import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/utils/search_normalizer.dart';

void main() {
  group('SearchNormalizer.normalize', () {
    test('empty and whitespace', () {
      expect(SearchNormalizer.normalize(''), '');
      expect(SearchNormalizer.normalize('   '), '');
    });

    test('lowercases', () {
      expect(SearchNormalizer.normalize('HELLO'), 'hello');
      expect(SearchNormalizer.normalize('Hello World'), 'hello world');
    });

    test('Turkish characters', () {
      expect(SearchNormalizer.normalize('İstanbul'), 'istanbul');
      expect(SearchNormalizer.normalize('Şişli'), 'sisli');
      expect(SearchNormalizer.normalize('Çamlıca'), 'camlica');
      expect(SearchNormalizer.normalize('Gümüşsuyu'), 'gumussuyu');
      expect(SearchNormalizer.normalize('Üsküdar'), 'uskudar');
    });

    test('German umlauts', () {
      expect(SearchNormalizer.normalize('München'), 'munchen');
      expect(SearchNormalizer.normalize('Zürich'), 'zurich');
      expect(SearchNormalizer.normalize('Straße'), 'strasse');
    });

    test('decomposed Unicode marks', () {
      expect(SearchNormalizer.normalize('Cafe\u0301'), 'cafe');
      expect(SearchNormalizer.normalize('I\u0307stanbul'), 'istanbul');
    });

    test('French accents', () {
      expect(SearchNormalizer.normalize('Café'), 'cafe');
      expect(SearchNormalizer.normalize('Château'), 'chateau');
      expect(SearchNormalizer.normalize('Résumé'), 'resume');
    });

    test('apostrophes removed', () {
      expect(SearchNormalizer.normalize("St. Patrick's"), 'st patricks');
      expect(SearchNormalizer.normalize('O\u2019Hare'), 'ohare');
    });

    test('whitespace and separators normalized', () {
      expect(SearchNormalizer.normalize('a   b   c'), 'a b c');
      expect(SearchNormalizer.normalize('Hagia-Sophia'), 'hagia sophia');
      expect(SearchNormalizer.normalize('a/b/c'), 'a b c');
    });
  });

  group('SearchNormalizer.alternateSpellings', () {
    test('empty input', () {
      expect(SearchNormalizer.alternateSpellings(''), isEmpty);
    });

    test('German alternate', () {
      expect(
        SearchNormalizer.alternateSpellings('München'),
        contains('Muenchen'),
      );
    });

    test('plain ASCII adds at most its normalized spelling', () {
      expect(
        SearchNormalizer.alternateSpellings('Paris').length,
        lessThanOrEqualTo(1),
      );
    });
  });

  group('SearchNormalizer.matches', () {
    test('empty query matches everything', () {
      expect(SearchNormalizer.matches('', ['hello']), isTrue);
    });

    test('substring and accent-insensitive matching', () {
      expect(SearchNormalizer.matches('stan', ['Istanbul']), isTrue);
      expect(SearchNormalizer.matches('cafe', ['Café de Flore']), isTrue);
    });

    test('unrelated values and null values', () {
      expect(SearchNormalizer.matches('tokyo', ['Istanbul']), isFalse);
      expect(SearchNormalizer.matches('foo', [null, 'foobar']), isTrue);
      expect(SearchNormalizer.matches('foo', [null, null]), isFalse);
    });
  });

  group('SearchNormalizer relevance tiers', () {
    test('exact, token, prefix, fuzzy and contains are ordered', () {
      final exact = SearchNormalizer.bestMatch('istanbul', ['İstanbul']);
      final token = SearchNormalizer.bestMatch('modern art', [
        'Museum of Modern Art',
      ]);
      final prefix = SearchNormalizer.bestMatch('istanb', ['İstanbul Park']);
      final fuzzy = SearchNormalizer.bestMatch('istanbl', ['İstanbul']);
      final contains = SearchNormalizer.bestMatch('tanbu', ['İstanbul']);

      expect(exact.tier, SearchMatchTier.exact);
      expect(token.tier, SearchMatchTier.tokenExact);
      expect(prefix.tier, SearchMatchTier.prefix);
      expect(fuzzy.tier, SearchMatchTier.fuzzy);
      expect(contains.tier, SearchMatchTier.contains);
      expect(exact.compareTo(token), lessThan(0));
      expect(token.compareTo(prefix), lessThan(0));
      expect(prefix.compareTo(fuzzy), lessThan(0));
      expect(fuzzy.compareTo(contains), lessThan(0));
    });

    test('single full tokens rank above generic contains matches', () {
      final token = SearchNormalizer.bestMatch('art', ['Museum of Modern Art']);

      expect(token.tier, SearchMatchTier.tokenExact);
    });

    test('Damerau transpositions are recovered', () {
      expect(
        SearchNormalizer.bestMatch('istnabul', ['İstanbul']).tier,
        SearchMatchTier.fuzzy,
      );
      expect(
        SearchNormalizer.bestMatch('mosocw', ['Moscow']).tier,
        SearchMatchTier.fuzzy,
      );
      expect(
        SearchNormalizer.bestMatch('tokoy', ['Tokyo']).tier,
        SearchMatchTier.fuzzy,
      );
      expect(SearchNormalizer.damerauLevenshtein('mosocw', 'moscow'), 1);
    });

    test('short city typos are verified after candidate retrieval', () {
      final match = SearchNormalizer.bestMatch('mnih', ['Münih']);

      expect(match.tier, SearchMatchTier.fuzzy);
      expect(match.editDistance, 1);
    });

    test('whole-name fuzzy beats a similar token inside a longer name', () {
      final wholeName = SearchNormalizer.bestMatch('mnih', const ['Munich']);
      final embeddedToken = SearchNormalizer.bestMatch('mnih', const [
        'Ho Chi Minh City',
      ]);

      expect(wholeName.tier, SearchMatchTier.fuzzy);
      expect(embeddedToken.tier, SearchMatchTier.fuzzy);
      expect(wholeName.compareTo(embeddedToken), lessThan(0));
    });

    test('same-leading-letter typo wins equal edit-distance ties', () {
      final munich = SearchNormalizer.bestMatch('mnih', const ['Munich']);
      final vinh = SearchNormalizer.bestMatch('mnih', const ['Vinh']);

      expect(munich.tier, SearchMatchTier.fuzzy);
      expect(vinh.tier, SearchMatchTier.fuzzy);
      expect(munich.editDistance, vinh.editDistance);
      expect(munich.leadingPenalty, 0);
      expect(vinh.leadingPenalty, 1);
      expect(munich.compareTo(vinh), lessThan(0));
    });

    test('all aliases participate while display choice stays external', () {
      final match = SearchNormalizer.bestMatch('Muenchen', [
        'Münih',
        'Munich',
        'München',
      ]);

      expect(match.isMatch, isTrue);
      expect(match.tier, SearchMatchTier.fuzzy);
      expect(match.matchedValue, 'munchen');
    });

    test('short queries do not use typo recovery', () {
      expect(
        SearchNormalizer.bestMatch('ist', ['İzmit']).tier,
        SearchMatchTier.none,
      );
      expect(
        SearchNormalizer.bestMatch('pr', ['Paris']).tier,
        SearchMatchTier.none,
      );
    });

    test('infix matching remains available behind stronger prefix tiers', () {
      expect(
        SearchNormalizer.bestMatch('istan', ['Istanbul']).tier,
        SearchMatchTier.prefix,
      );
      expect(
        SearchNormalizer.bestMatch('istan', ['Pakistan']).tier,
        SearchMatchTier.contains,
      );
      expect(
        SearchNormalizer.bestMatch('york', ['New York']).tier,
        SearchMatchTier.tokenExact,
      );
    });

    test('million-point score bands cannot cross a text tier', () {
      const worstExact = SearchTextMatch(
        tier: SearchMatchTier.exact,
        editDistance: 99,
        tokenPenalty: 999,
        lengthPenalty: 999,
      );
      const bestPrefix = SearchTextMatch(tier: SearchMatchTier.prefix);

      expect(worstExact.bandedScore, lessThan(bestPrefix.bandedScore));
    });
  });

  group('SearchNormalizer candidate helpers', () {
    test('normalizes diacritics before producing trigram terms', () {
      expect(SearchNormalizer.trigramTerms('İstanbul'), [
        'ist',
        'sta',
        'tan',
        'anb',
        'nbu',
        'bul',
      ]);
    });

    test('samples long terms without losing first and last trigrams', () {
      final terms = SearchNormalizer.trigramTerms(
        'Sagrada Família Basilica',
        maxTerms: 6,
      );

      expect(terms, hasLength(6));
      expect(terms.first, 'sag');
      expect(terms.last, 'ica');
    });

    test('short values do not generate trigrams', () {
      expect(SearchNormalizer.trigramTerms('ab'), isEmpty);
    });

    test('SQL wildcard characters are escaped literally', () {
      expect(
        SearchNormalizer.escapeSqlLike(r'50%_off\sale'),
        r'50\%\_off\\sale',
      );
    });
  });
}
