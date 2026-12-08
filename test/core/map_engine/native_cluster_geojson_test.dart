import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/native_annotations/native_cluster_layer_service.dart';

void main() {
  test(
    'cluster GeoJSON removes invalid entries and keeps highest priority id',
    () {
      const low = NativeClusterFeature(
        appId: 'poi:1',
        domainId: '1',
        title: 'Low',
        category: 'museum',
        status: 'default',
        latitude: 41,
        longitude: 29,
        priority: 2,
      );
      const high = NativeClusterFeature(
        appId: 'poi:1',
        domainId: '1',
        title: 'High',
        category: 'museum',
        status: 'visited',
        latitude: 41,
        longitude: 29,
        priority: 8,
      );
      const invalid = NativeClusterFeature(
        appId: '',
        domainId: '',
        title: 'Invalid',
        category: '',
        status: 'default',
        latitude: 999,
        longitude: 999,
        priority: 99,
      );

      final collection = NativeClusterGeoJson.collection(
        const <NativeClusterFeature>[low, high, invalid],
      );
      final features = collection['features']! as List;

      expect(features, hasLength(1));
      expect((features.single as Map)['id'], 'poi:1');
      final properties = (features.single as Map)['properties'] as Map;
      expect(properties['title'], 'High');
      expect(properties['collisionRank'], -8);
    },
  );

  test(
    'feature budget is priority ordered and independent of incoming order',
    () {
      const low = NativeClusterFeature(
        appId: 'poi:low',
        domainId: 'low',
        title: 'Low',
        category: 'museum',
        status: 'default',
        latitude: 41,
        longitude: 29,
        priority: 1,
      );
      const high = NativeClusterFeature(
        appId: 'poi:high',
        domainId: 'high',
        title: 'High',
        category: 'museum',
        status: 'default',
        latitude: 41.1,
        longitude: 29.1,
        priority: 10,
      );

      final selected = NativeClusterFeatureBudget.select(
        const <NativeClusterFeature>[low, high],
        maximumFeatures: 1,
      );

      expect(selected.single.appId, 'poi:high');
    },
  );
}
