import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/native_annotations/native_cluster_layer_service.dart';
import 'package:travel_archive/core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';

void main() {
  test(
    'category identity is stable while status remains an independent ring',
    () {
      final visited = semanticPoiIconImageId('museum', status: 'visited');
      final planned = semanticPoiIconImageId('museum', status: 'planned');
      final park = semanticPoiIconImageId('park', status: 'visited');

      expect(visited, isNot(planned));
      expect(visited, contains('museum'));
      expect(planned, contains('museum'));
      expect(park, isNot(visited));
    },
  );

  test('Nearby GeoJSON carries the shared semantic sprite identity', () {
    final imageId = semanticPoiIconImageId('museum', status: 'visited');
    const base = NativeClusterFeature(
      appId: 'poi',
      domainId: 'poi',
      title: 'Museum',
      category: 'museum',
      status: 'visited',
      latitude: 41,
      longitude: 29,
      priority: 10,
      semanticIconImage: 'memorymap-poi-icon-museum-visited',
    );

    expect(base.toGeoJsonFeature()['properties']['semanticIconImage'], imageId);
  });

  test('City and Nearby import one neutral registry implementation', () {
    final city = File(
      'lib/features/travel_place/presentation/map/'
      'travel_place_map_native_annotation_plan.dart',
    ).readAsStringSync();
    final nearby = File(
      'lib/features/nearby/presentation/nearby_map_widget.dart',
    ).readAsStringSync();
    const shared = 'semantic_poi_icon_registry.dart';

    expect(city, contains(shared));
    expect(nearby, contains(shared));
    expect(
      Directory('lib/features/travel_place/presentation/map')
          .listSync()
          .whereType<File>()
          .map((file) => file.path)
          .where((path) => path.contains('semantic_icon_runtime')),
      isEmpty,
    );
  });
}
