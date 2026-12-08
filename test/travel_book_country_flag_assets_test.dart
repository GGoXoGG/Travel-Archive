import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/data/country_display_names.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_country_localization.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every application country has a bundled Travel Book flag', () async {
    final countryCodes = localizedCountryDisplayNames['en']!.keys.toList()
      ..sort();
    // Coverage follows the shipped catalog, including every supported country.
    expect(countryCodes, isNotEmpty);

    for (final code in countryCodes) {
      final data = await rootBundle.load(
        'assets/travel_book/flags/${code.toLowerCase()}.png',
      );
      final bytes = data.buffer.asUint8List();
      expect(bytes.length, greaterThan(32), reason: 'Empty flag asset: $code');
      expect(
        bytes.take(8),
        orderedEquals(const <int>[137, 80, 78, 71, 13, 10, 26, 10]),
        reason: 'Invalid PNG flag asset: $code',
      );
    }
  });

  test('localized country names resolve to the canonical flag code', () {
    expect(
      TravelBookCountryLocalization.resolveCountryCode(
        null,
        fallbackName: 'Fransa',
      ),
      'FR',
    );
    expect(
      TravelBookCountryLocalization.resolveCountryCode(
        'Türkiye',
        fallbackName: 'Türkiye',
      ),
      'TR',
    );
    expect(
      TravelBookCountryLocalization.resolveCountryCode(
        null,
        fallbackName: 'Japan',
      ),
      'JP',
    );
  });
}
