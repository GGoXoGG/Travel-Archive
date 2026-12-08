import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/country/application/destination_cluster_service.dart';

void main() {
  group('DestinationClusterService.parseTsv', () {
    test('parses destination cluster rows with bounds and members', () {
      const raw = '''
cluster_id\tcountry_code\tlabel\tlat\tlon\tmin_lat\tmin_lon\tmax_lat\tmax_lon\tpriority\tmember_geoname_ids
tr-cappadocia\tTR\tCappadocia\t38.6431\t34.8270\t38.3220\t34.5340\t38.8350\t35.1810\t100\t303828,303827,304184
''';

      final clusters = DestinationClusterService.parseTsv(raw);

      expect(clusters, hasLength(1));
      expect(clusters.first.id, 'tr-cappadocia');
      expect(clusters.first.countryCode, 'TR');
      expect(clusters.first.label, 'Cappadocia');
      expect(clusters.first.priority, 100);
      expect(clusters.first.memberGeonameIds, [303828, 303827, 304184]);
      expect(clusters.first.bounds.minLat, closeTo(38.3220, 0.0001));
      expect(clusters.first.bounds.maxLon, closeTo(35.1810, 0.0001));
    });
  });
}
