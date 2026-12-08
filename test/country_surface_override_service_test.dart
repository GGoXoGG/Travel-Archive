import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/country/application/country_surface_override_service.dart';
import 'package:travel_archive/features/country/data/country_surface_override.dart';

void main() {
  group('CountrySurfaceOverrideService.parseTsv', () {
    test('parses override rows keyed by geoname id', () {
      const raw = '''
country_code\tgeoname_id\taction\tscore_delta\tnote
TR\t6955677\tforce_hidden\t0\tHide Cankaya
US\t5128581\tforce_surface\t0\tKeep NYC
''';

      final rows = CountrySurfaceOverrideService.parseTsv(raw);

      expect(rows, hasLength(2));
      expect(rows[6955677]?.countryCode, 'TR');
      expect(rows[6955677]?.action, CountrySurfaceOverrideAction.forceHidden);
      expect(rows[5128581]?.action, CountrySurfaceOverrideAction.forceSurface);
    });
  });
}
