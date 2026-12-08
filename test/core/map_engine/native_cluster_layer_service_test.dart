import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;
import 'package:travel_archive/core/map_engine/native_annotations/native_cluster_layer_service.dart';

class _FakeClusterController implements NativeClusterLayerController {
  final List<String> operations = <String>[];
  final Map<String, double?> symbolLayerMinZooms = <String, double?>{};
  final Map<String, Map<String, dynamic>> sourcePayloads =
      <String, Map<String, dynamic>>{};

  @override
  Future<void> addSource(
    String sourceId,
    mgl.SourceProperties properties,
  ) async {
    operations.add('addSource:$sourceId');
  }

  @override
  Future<void> addGeoJsonSource(
    String sourceId,
    Map<String, dynamic> geoJson, {
    String? promoteId,
  }) async {
    operations.add('addGeoJsonSource:$sourceId:$promoteId');
    sourcePayloads[sourceId] = geoJson;
  }

  @override
  Future<void> setGeoJsonSource(
    String sourceId,
    Map<String, dynamic> geoJson,
  ) async {
    operations.add('setGeoJsonSource:$sourceId');
    sourcePayloads[sourceId] = geoJson;
  }

  @override
  Future<void> addCircleLayer(
    String sourceId,
    String layerId,
    mgl.CircleLayerProperties properties, {
    String? belowLayerId,
    double? minzoom,
    double? maxzoom,
    Object? filter,
    bool enableInteraction = true,
  }) async {
    operations.add('addCircleLayer:$layerId');
  }

  @override
  Future<void> addSymbolLayer(
    String sourceId,
    String layerId,
    mgl.SymbolLayerProperties properties, {
    String? belowLayerId,
    double? minzoom,
    double? maxzoom,
    Object? filter,
    bool enableInteraction = true,
  }) async {
    operations.add('addSymbolLayer:$layerId');
    symbolLayerMinZooms[layerId] = minzoom;
  }

  @override
  Future<void> removeLayer(String layerId) async {
    operations.add('removeLayer:$layerId');
  }

  @override
  Future<void> removeSource(String sourceId) async {
    operations.add('removeSource:$sourceId');
  }
}

class _InvalidatingClusterController extends _FakeClusterController {
  final void Function() invalidate;
  bool _invalidated = false;

  _InvalidatingClusterController(this.invalidate);

  @override
  Future<void> addSource(
    String sourceId,
    mgl.SourceProperties properties,
  ) async {
    await super.addSource(sourceId, properties);
    if (_invalidated) return;
    _invalidated = true;
    invalidate();
  }
}

const _feature = NativeClusterFeature(
  appId: 'poi-1',
  domainId: 'poi-1',
  title: 'Museum',
  category: 'museum',
  status: 'visited',
  latitude: 41,
  longitude: 29,
  priority: 100,
);

void main() {
  test('keeps an explicit category colour on the native GeoJSON feature', () {
    const feature = NativeClusterFeature(
      appId: 'poi-museum',
      domainId: 'museum-1',
      title: 'Museum',
      category: 'museum',
      status: 'discovered',
      latitude: 41,
      longitude: 29,
      priority: 100,
      categoryColor: '#245F9A',
    );

    expect(
      feature.toGeoJsonFeature()['properties']['categoryColor'],
      '#245F9A',
    );
  });

  test(
    'installs sources before layers and updates without reinstalling',
    () async {
      final controller = _FakeClusterController();
      final service = NativeClusterLayerService(
        controller: controller,
        ids: const NativeClusterLayerIds('test'),
      )..resetForStyleGeneration(1);

      await service.update(features: const <NativeClusterFeature>[_feature]);

      expect(controller.operations.first, 'addSource:test-cluster-source');
      expect(
        controller.operations[1],
        'addGeoJsonSource:test-selected-source:appId',
      );
      expect(
        controller.operations.indexWhere(
          (value) => value.startsWith('addCircleLayer'),
        ),
        greaterThan(1),
      );

      controller.operations.clear();
      await service.update(
        features: const <NativeClusterFeature>[_feature],
        selected: _feature,
      );

      expect(controller.operations, <String>[
        'setGeoJsonSource:test-cluster-source',
        'setGeoJsonSource:test-selected-source',
      ]);
      expect(
        controller.sourcePayloads['test-cluster-source']?['features'],
        isEmpty,
      );
      expect(
        controller.sourcePayloads['test-selected-source']?['features'],
        hasLength(1),
      );
    },
  );

  test(
    'selection moves exactly one of ten POIs to the sparse source',
    () async {
      final controller = _FakeClusterController();
      final ids = const NativeClusterLayerIds('selection');
      final service = NativeClusterLayerService(
        controller: controller,
        ids: ids,
      )..resetForStyleGeneration(1);
      final features = <NativeClusterFeature>[
        for (var index = 0; index < 10; index++)
          NativeClusterFeature(
            appId: 'poi-$index',
            domainId: 'poi-$index',
            title: 'POI $index',
            category: 'museum',
            status: 'default',
            latitude: 40 + index / 100,
            longitude: 29 + index / 100,
            priority: 100 - index,
          ),
      ];

      await service.update(features: features);
      await service.update(features: features, selected: features[4]);
      expect(
        controller.sourcePayloads[ids.clusterSource]?['features'],
        hasLength(9),
      );
      expect(
        controller.sourcePayloads[ids.selectedSource]?['features'],
        hasLength(1),
      );

      await service.update(features: features, selected: features[7]);
      expect(
        controller.sourcePayloads[ids.clusterSource]?['features'],
        hasLength(9),
      );
      expect(
        controller.sourcePayloads[ids.selectedSource]?['features'],
        hasLength(1),
      );

      await service.update(features: features);
      expect(
        controller.sourcePayloads[ids.clusterSource]?['features'],
        hasLength(10),
      );
      expect(
        controller.sourcePayloads[ids.selectedSource]?['features'],
        isEmpty,
      );
    },
  );

  test(
    'supports an earlier point-label zoom without changing defaults',
    () async {
      final controller = _FakeClusterController();
      final ids = const NativeClusterLayerIds('nearby');
      final service = NativeClusterLayerService(
        controller: controller,
        ids: ids,
        clusteringEnabled: false,
        pointLabelMinZoom: 10.5,
      )..resetForStyleGeneration(1);

      await service.update(features: const <NativeClusterFeature>[_feature]);

      expect(controller.symbolLayerMinZooms[ids.pointLabel], 10.5);
    },
  );

  test(
    'can render an individual-point map without count badge layers',
    () async {
      final controller = _FakeClusterController();
      final ids = const NativeClusterLayerIds('nearby');
      final service = NativeClusterLayerService(
        controller: controller,
        ids: ids,
        clusteringEnabled: false,
      )..resetForStyleGeneration(1);

      await service.update(features: const <NativeClusterFeature>[_feature]);

      expect(
        controller.operations,
        isNot(contains('addCircleLayer:${ids.clusterCircle}')),
      );
      expect(
        controller.operations,
        isNot(contains('addSymbolLayer:${ids.clusterCount}')),
      );
      expect(
        controller.operations,
        contains('addCircleLayer:${ids.pointCircle}'),
      );
      expect(
        controller.operations,
        contains('addSymbolLayer:${ids.pointLabel}'),
      );
    },
  );

  test(
    'same cluster and selected payload skip all native source writes',
    () async {
      final controller = _FakeClusterController();
      final service = NativeClusterLayerService(
        controller: controller,
        ids: const NativeClusterLayerIds('test'),
      )..resetForStyleGeneration(1);

      await service.update(
        features: const <NativeClusterFeature>[_feature],
        selected: _feature,
      );
      controller.operations.clear();

      await service.update(
        features: const <NativeClusterFeature>[_feature],
        selected: _feature,
      );

      expect(controller.operations, isEmpty);
    },
  );

  test('style generation causes a deterministic reinstall', () async {
    final controller = _FakeClusterController();
    final service = NativeClusterLayerService(
      controller: controller,
      ids: const NativeClusterLayerIds('test'),
    )..resetForStyleGeneration(1);

    await service.update(features: const <NativeClusterFeature>[_feature]);
    controller.operations.clear();

    service.resetForStyleGeneration(2);
    await service.update(features: const <NativeClusterFeature>[_feature]);

    expect(controller.operations.first, 'addSource:test-cluster-source');
    expect(
      controller.operations.any(
        (value) => value.startsWith('setGeoJsonSource'),
      ),
      isFalse,
    );
  });

  test(
    'stale generation stops a multi-step install without deleting newer graph',
    () async {
      var current = true;
      final controller = _InvalidatingClusterController(() => current = false);
      final service = NativeClusterLayerService(
        controller: controller,
        ids: const NativeClusterLayerIds('test'),
      )..resetForStyleGeneration(1);

      await service.update(
        features: const <NativeClusterFeature>[_feature],
        isGenerationCurrent: () => current,
      );

      expect(controller.operations, <String>['addSource:test-cluster-source']);
      expect(
        controller.operations.any((value) => value.startsWith('remove')),
        isFalse,
      );
    },
  );

  test('dispose removes layers before sources', () async {
    final controller = _FakeClusterController();
    final ids = const NativeClusterLayerIds('test');
    final service = NativeClusterLayerService(controller: controller, ids: ids)
      ..resetForStyleGeneration(1);

    await service.update(features: const <NativeClusterFeature>[_feature]);
    controller.operations.clear();
    await service.dispose();

    final firstSourceRemoval = controller.operations.indexWhere(
      (value) => value.startsWith('removeSource:'),
    );
    final lastLayerRemoval = controller.operations.lastIndexWhere(
      (value) => value.startsWith('removeLayer:'),
    );
    expect(firstSourceRemoval, greaterThan(lastLayerRemoval));
    expect(
      controller.operations,
      contains('removeSource:${ids.clusterSource}'),
    );
  });
}
