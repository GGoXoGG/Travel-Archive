import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/country/application/admin1_label_service.dart';

void main() {
  group('Admin1LabelService.parseTsv', () {
    test('parses official admin1 rows keyed by country and code', () {
      const raw = '''
country_code\tadmin1_code\tofficial_name\tascii_name\tsource\tadmin1_geoname_id
TR\t31\tHatay\tHatay\tgeonames_admin1CodesASCII\t443183
TR\t41\tKocaeli\tKocaeli\tgeonames_admin1CodesASCII\t742865
TR\t54\tSakarya\tSakarya\tgeonames_admin1CodesASCII\t740352
''';

      final rows = Admin1LabelService.parseTsv(raw);

      expect(rows, hasLength(3));
      expect(
        rows[Admin1LabelService.keyFor('TR', '31')]?.officialName,
        'Hatay',
      );
      expect(
        rows[Admin1LabelService.keyFor('TR', '41')]?.officialName,
        'Kocaeli',
      );
      expect(
        rows[Admin1LabelService.keyFor('TR', '54')]?.officialName,
        'Sakarya',
      );
    });
  });
}
