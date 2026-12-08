import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/country/application/country_surface_metadata_service.dart';

void main() {
  group('CountrySurfaceMetadataService.parseTsv', () {
    test('parses rows into geoname keyed map', () {
      const raw = '''
geoname_id\tname\tcountry_code\tfeature_code\tadmin1_code\tadmin1_name\tadmin2_code\tadmin2_name
745044\tIstanbul\tTR\tPPLA\t34\tIstanbul\t\t
6955677\tÇankaya\tTR\tPPL\t68\tAnkara\t7732084\tÇankaya
''';

      final rows = CountrySurfaceMetadataService.parseTsv(raw);

      expect(rows, hasLength(2));
      expect(rows[745044]?.featureCode, 'PPLA');
      expect(rows[745044]?.admin1Name, 'Istanbul');
      expect(rows[745044]?.admin2Name, isNull);
      expect(rows[6955677]?.featureCode, 'PPL');
      expect(rows[6955677]?.admin2Code, '7732084');
      expect(rows[6955677]?.admin2Name, 'Çankaya');
    });
  });
}
