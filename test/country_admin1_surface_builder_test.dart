import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/geography/models/geo_place_anchor.dart';
import 'package:travel_archive/features/country/application/admin1_label_service.dart';
import 'package:travel_archive/features/country/application/country_admin1_surface_builder.dart';
import 'package:travel_archive/features/country/application/country_surface_models.dart';

void main() {
  group('CountryAdmin1SurfaceBuilder', () {
    test('uses official admin1 labels instead of anchor city names', () {
      final labels = Admin1LabelService.parseTsv('''
country_code\tadmin1_code\tofficial_name\tascii_name\tsource\tadmin1_geoname_id
TR\t31\tHatay\tHatay\tgeonames_admin1CodesASCII\t443183
TR\t41\tKocaeli\tKocaeli\tgeonames_admin1CodesASCII\t742865
TR\t54\tSakarya\tSakarya\tgeonames_admin1CodesASCII\t740352
''');

      final nodes = CountryAdmin1SurfaceBuilder.buildNodes(
        countryCode: 'TR',
        labelsByKey: labels,
        anchors: const [
          GeoPlace(
            geonameId: '323779',
            name: 'Antakya',
            asciiName: 'Antakya',
            lat: 36.2066,
            lng: 36.1572,
            countryCode: 'TR',
            population: 210000,
            adminName: 'Hatay',
            adminCode: '31',
            featureCode: 'PPLA',
            adminLevel: 1,
            isCapital: false,
          ),
          GeoPlace(
            geonameId: '745028',
            name: 'İzmit',
            asciiName: 'Izmit',
            lat: 40.7654,
            lng: 29.9408,
            countryCode: 'TR',
            population: 367990,
            adminName: 'Kocaeli',
            adminCode: '41',
            featureCode: 'PPLA',
            adminLevel: 1,
            isCapital: false,
          ),
          GeoPlace(
            geonameId: '752850',
            name: 'Adapazarı',
            asciiName: 'Adapazari',
            lat: 40.7806,
            lng: 30.4033,
            countryCode: 'TR',
            population: 286787,
            adminName: 'Sakarya',
            adminCode: '54',
            featureCode: 'PPLA',
            adminLevel: 1,
            isCapital: false,
          ),
        ],
      );

      expect(nodes, hasLength(3));
      expect(nodes.map((node) => node.kind).toSet(), {
        SurfaceNodeKind.admin1Region,
      });
      expect(
        nodes.map((node) => node.label),
        containsAll(<String>['Hatay', 'Kocaeli', 'Sakarya']),
      );
      expect(nodes.map((node) => node.label), isNot(contains('Antakya')));
      expect(nodes.map((node) => node.label), isNot(contains('İzmit')));
      expect(nodes.map((node) => node.label), isNot(contains('Adapazarı')));
    });
  });
}
