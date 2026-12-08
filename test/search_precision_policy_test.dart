import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/search_precision_policy.dart';
import 'package:travel_archive/core/utils/search_normalizer.dart';

void main() {
  test('strong prefix intent removes unrelated fuzzy recovery candidates', () {
    final matches = <String, SearchTextMatch>{
      'Istanbul': SearchNormalizer.bestMatch('istan', ['Istanbul']),
      'Patan': SearchNormalizer.bestMatch('istan', ['Patan']),
      'Aswan': SearchNormalizer.bestMatch('istan', ['Aswan']),
    };

    final retained = SearchPrecisionPolicy.retainStrongMatchesWhenAvailable(
      matches.entries.where((entry) => entry.value.isMatch),
      (entry) => entry.value,
    );

    expect(retained.map((entry) => entry.key), ['Istanbul']);
  });

  test('typo recovery remains available when no strong candidate exists', () {
    final matches = <String, SearchTextMatch>{
      'Munich': SearchNormalizer.bestMatch('mnih', ['Munich']),
    };

    final retained = SearchPrecisionPolicy.retainStrongMatchesWhenAvailable(
      matches.entries.where((entry) => entry.value.isMatch),
      (entry) => entry.value,
    );

    expect(retained.single.key, 'Munich');
    expect(retained.single.value.tier, SearchMatchTier.fuzzy);
  });

  test('country type-ahead removes broad -stan infix candidates', () {
    final matches = <String, SearchTextMatch>{
      'Pakistan': SearchNormalizer.bestMatch('istan', ['Pakistan']),
      'Kyrgyzstan': SearchNormalizer.bestMatch('istan', ['Kyrgyzstan']),
      'Turkey': SearchNormalizer.bestMatch('istan', ['Turkey']),
    };

    final retained = SearchPrecisionPolicy.retainCountryTypeaheadMatches(
      matches.entries.where((entry) => entry.value.isMatch),
      (entry) => entry.value,
    );

    expect(retained, isEmpty);
  });
}
