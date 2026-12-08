import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _coordinateKey(List<dynamic> coordinate) {
  final lng = (coordinate[0] as num).toStringAsFixed(7);
  final lat = (coordinate[1] as num).toStringAsFixed(7);
  return '$lng,$lat';
}

void main() {
  test('Atlas VNext border asset is deterministic and edge-deduplicated', () {
    final document =
        jsonDecode(
              File('assets/globe/world_borders.geojson').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final metadata = document['atlasVNext'] as Map<String, dynamic>;
    final features = document['features'] as List<dynamic>;

    final countries =
        jsonDecode(File('assets/countries.geo.json').readAsStringSync())
            as Map<String, dynamic>;
    final countryFeatures = countries['features'] as List<dynamic>;
    expect(metadata['sourceFeatureCount'], countryFeatures.length);
    expect(
      countryFeatures.map((feature) => feature['id']),
      containsAll(['BMU', 'GUF', 'MLT', 'CS-KM', 'TUR', 'USA']),
    );
    expect(metadata['uniqueEdgeCount'], greaterThan(7000));
    expect(metadata['pathCount'], features.length);
    expect(features, isNotEmpty);

    final edges = <String>{};
    var segmentCount = 0;
    for (final rawFeature in features) {
      final feature = rawFeature as Map<String, dynamic>;
      final geometry = feature['geometry'] as Map<String, dynamic>;
      expect(geometry['type'], 'LineString');
      final coordinates = geometry['coordinates'] as List<dynamic>;
      expect(coordinates.length, greaterThan(1));
      for (var index = 0; index < coordinates.length - 1; index++) {
        final a = _coordinateKey(coordinates[index] as List<dynamic>);
        final b = _coordinateKey(coordinates[index + 1] as List<dynamic>);
        final key = a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';
        expect(edges.add(key), isTrue, reason: 'Duplicate border edge: $key');
        segmentCount++;
      }
    }

    expect(segmentCount, metadata['uniqueEdgeCount']);
  });
}
