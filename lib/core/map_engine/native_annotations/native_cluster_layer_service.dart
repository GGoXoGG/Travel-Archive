import 'dart:convert';

import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../core/map_engine_diff.dart';
import '../poi_visuals/semantic_poi_visual_scale.dart';
import '../style/map_visual_tokens.dart';
import '../style/map_collision_policy.dart';

class NativeClusterFeature {
  final String appId;
  final String domainId;
  final String title;
  final String category;
  final String status;
  final double latitude;
  final double longitude;
  final int priority;
  final bool memoryLinked;
  final bool userCreated;
  final String? categoryColor;
  final String? semanticIconImage;

  const NativeClusterFeature({
    required this.appId,
    required this.domainId,
    required this.title,
    required this.category,
    required this.status,
    required this.latitude,
    required this.longitude,
    required this.priority,
    this.memoryLinked = false,
    this.userCreated = false,
    this.categoryColor,
    this.semanticIconImage,
  });

  bool get isUsable =>
      appId.trim().isNotEmpty &&
      domainId.trim().isNotEmpty &&
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  Map<String, dynamic> toGeoJsonFeature() => <String, dynamic>{
    'type': 'Feature',
    'id': appId,
    'geometry': <String, dynamic>{
      'type': 'Point',
      'coordinates': <double>[longitude, latitude],
    },
    'properties': <String, dynamic>{
      'appId': appId,
      'domainId': domainId,
      'title': title,
      'category': category,
      'status': status,
      'priority': priority,
      'collisionRank': -priority,
      'memoryLinked': memoryLinked,
      'userCreated': userCreated,
      if (categoryColor != null) 'categoryColor': categoryColor,
      if (semanticIconImage != null) 'semanticIconImage': semanticIconImage,
    },
  };
}

abstract final class NativeClusterGeoJson {
  static List<NativeClusterFeature> normalized(
    Iterable<NativeClusterFeature> features,
  ) {
    final bestById = <String, NativeClusterFeature>{};
    for (final feature in features) {
      if (!feature.isUsable) continue;
      final existing = bestById[feature.appId];
      if (existing == null || feature.priority > existing.priority) {
        bestById[feature.appId] = feature;
      }
    }
    final sorted = bestById.values.toList(growable: false)
      ..sort((left, right) {
        final priority = right.priority.compareTo(left.priority);
        return priority != 0 ? priority : left.appId.compareTo(right.appId);
      });
    return List<NativeClusterFeature>.unmodifiable(sorted);
  }

  static Map<String, dynamic> collection(
    Iterable<NativeClusterFeature> features,
  ) {
    final sorted = normalized(features);
    return <String, dynamic>{
      'type': 'FeatureCollection',
      'features': sorted
          .map((feature) => feature.toGeoJsonFeature())
          .toList(growable: false),
    };
  }
}

/// A deterministic low-capability policy. This makes any feature cap explicit
/// and independent of provider/list order; selected features use their own
/// source and are therefore never lost because of this budget.
abstract final class NativeClusterFeatureBudget {
  static List<NativeClusterFeature> select(
    Iterable<NativeClusterFeature> features, {
    required int maximumFeatures,
  }) {
    final ordered = NativeClusterGeoJson.normalized(features);
    if (maximumFeatures <= 0 || ordered.length <= maximumFeatures) {
      return ordered;
    }
    return List<NativeClusterFeature>.unmodifiable(
      ordered.take(maximumFeatures),
    );
  }
}

abstract interface class NativeClusterLayerController {
  Future<void> addSource(String sourceId, mgl.SourceProperties properties);
  Future<void> addGeoJsonSource(
    String sourceId,
    Map<String, dynamic> geoJson, {
    String? promoteId,
  });
  Future<void> setGeoJsonSource(String sourceId, Map<String, dynamic> geoJson);
  Future<void> addCircleLayer(
    String sourceId,
    String layerId,
    mgl.CircleLayerProperties properties, {
    String? belowLayerId,
    double? minzoom,
    double? maxzoom,
    Object? filter,
    bool enableInteraction,
  });
  Future<void> addSymbolLayer(
    String sourceId,
    String layerId,
    mgl.SymbolLayerProperties properties, {
    String? belowLayerId,
    double? minzoom,
    double? maxzoom,
    Object? filter,
    bool enableInteraction,
  });
  Future<void> removeLayer(String layerId);
  Future<void> removeSource(String sourceId);
}

class MapLibreNativeClusterLayerController
    implements NativeClusterLayerController {
  final mgl.MapLibreMapController controller;

  const MapLibreNativeClusterLayerController(this.controller);

  void _ensureActive() {
    if (controller.isDisposed) {
      throw StateError('MapLibre controller is disposed.');
    }
  }

  @override
  Future<void> addSource(String sourceId, mgl.SourceProperties properties) {
    _ensureActive();
    return controller.addSource(sourceId, properties);
  }

  @override
  Future<void> addGeoJsonSource(
    String sourceId,
    Map<String, dynamic> geoJson, {
    String? promoteId,
  }) {
    _ensureActive();
    return controller.addGeoJsonSource(sourceId, geoJson, promoteId: promoteId);
  }

  @override
  Future<void> setGeoJsonSource(String sourceId, Map<String, dynamic> geoJson) {
    _ensureActive();
    return controller.setGeoJsonSource(sourceId, geoJson);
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
  }) {
    _ensureActive();
    return controller.addCircleLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      minzoom: minzoom,
      maxzoom: maxzoom,
      filter: filter,
      enableInteraction: enableInteraction,
    );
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
  }) {
    _ensureActive();
    return controller.addSymbolLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      minzoom: minzoom,
      maxzoom: maxzoom,
      filter: filter,
      enableInteraction: enableInteraction,
    );
  }

  @override
  Future<void> removeLayer(String layerId) {
    _ensureActive();
    return controller.removeLayer(layerId);
  }

  @override
  Future<void> removeSource(String sourceId) {
    _ensureActive();
    return controller.removeSource(sourceId);
  }
}

/// Per-update generation guard for Nearby's native source/layer graph.
///
/// Runtime serialization prevents two current commands from overlapping, while
/// this guard closes the second stale window: ownership can change while a
/// multi-await install is already executing. Once that happens, no later
/// plugin mutation from the old update is allowed across the boundary.
class _GenerationGuardedNativeClusterLayerController
    implements NativeClusterLayerController {
  final NativeClusterLayerController delegate;
  final bool Function() isCurrent;

  const _GenerationGuardedNativeClusterLayerController(
    this.delegate,
    this.isCurrent,
  );

  void _ensureCurrent() {
    if (isCurrent()) return;
    throw StateError(
      'Native cluster update belongs to a stale map generation.',
    );
  }

  @override
  Future<void> addSource(String sourceId, mgl.SourceProperties properties) {
    _ensureCurrent();
    return delegate.addSource(sourceId, properties);
  }

  @override
  Future<void> addGeoJsonSource(
    String sourceId,
    Map<String, dynamic> geoJson, {
    String? promoteId,
  }) {
    _ensureCurrent();
    return delegate.addGeoJsonSource(sourceId, geoJson, promoteId: promoteId);
  }

  @override
  Future<void> setGeoJsonSource(String sourceId, Map<String, dynamic> geoJson) {
    _ensureCurrent();
    return delegate.setGeoJsonSource(sourceId, geoJson);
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
  }) {
    _ensureCurrent();
    return delegate.addCircleLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      minzoom: minzoom,
      maxzoom: maxzoom,
      filter: filter,
      enableInteraction: enableInteraction,
    );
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
  }) {
    _ensureCurrent();
    return delegate.addSymbolLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      minzoom: minzoom,
      maxzoom: maxzoom,
      filter: filter,
      enableInteraction: enableInteraction,
    );
  }

  @override
  Future<void> removeLayer(String layerId) {
    _ensureCurrent();
    return delegate.removeLayer(layerId);
  }

  @override
  Future<void> removeSource(String sourceId) {
    _ensureCurrent();
    return delegate.removeSource(sourceId);
  }
}

class NativeClusterLayerIds {
  final String namespace;

  const NativeClusterLayerIds(this.namespace);

  String get clusterSource => '$namespace-cluster-source';
  String get selectedSource => '$namespace-selected-source';
  String get clusterCircle => '$namespace-cluster-circle';
  String get clusterCount => '$namespace-cluster-count';
  String get pointHitbox => '$namespace-point-hitbox';
  String get pointCircle => '$namespace-point-circle';
  String get pointGlyph => '$namespace-point-glyph';
  String get pointLabel => '$namespace-point-label';
  String get selectedHalo => '$namespace-selected-halo';
  String get selectedCircle => '$namespace-selected-circle';
  String get selectedGlyph => '$namespace-selected-glyph';
  String get selectedLabel => '$namespace-selected-label';

  List<String> get tapLayers => <String>[
    selectedLabel,
    selectedGlyph,
    selectedCircle,
    selectedHalo,
    clusterCount,
    clusterCircle,
    pointLabel,
    pointGlyph,
    pointHitbox,
    pointCircle,
  ];

  List<String> get allLayers => <String>[
    selectedLabel,
    selectedGlyph,
    selectedCircle,
    selectedHalo,
    pointLabel,
    pointGlyph,
    pointHitbox,
    pointCircle,
    clusterCount,
    clusterCircle,
  ];
}

class NativeClusterLayerService {
  static const _clusterFilter = <Object>['has', 'point_count'];
  static const _pointFilter = <Object>[
    '!',
    <Object>['has', 'point_count'],
  ];

  final NativeClusterLayerController controller;
  final NativeClusterLayerIds ids;
  final String? insertionAnchor;
  final double clusterRadius;
  final double clusterMaxZoom;
  final double pointLabelMinZoom;
  final double pointRadiusLow;
  final double pointRadiusHigh;
  final double pointGlyphLow;
  final double pointGlyphHigh;
  final double selectedGlyphScale;

  /// Nearby has a deliberately small result set. Rendering each result as its
  /// own point is clearer there than replacing place names with count badges.
  /// Other map surfaces retain their existing clustered behavior by default.
  final bool clusteringEnabled;

  bool _installed = false;
  bool _disposed = false;
  int _styleGeneration = 0;
  Future<void> _operationTail = Future<void>.value();
  String? _clusterPayloadKey;
  String? _selectedPayloadKey;

  NativeClusterLayerService({
    required this.controller,
    required this.ids,
    this.insertionAnchor,
    this.clusterRadius = 72,
    this.clusterMaxZoom = 15,
    this.pointLabelMinZoom = 13.5,
    this.pointRadiusLow = 4.5,
    this.pointRadiusHigh = 6.5,
    this.pointGlyphLow = 0.62,
    this.pointGlyphHigh = 0.90,
    this.selectedGlyphScale = SemanticPoiVisualScale.selectedGlyphScale,
    this.clusteringEnabled = true,
  });

  int get styleGeneration => _styleGeneration;

  void resetForStyleGeneration(int generation) {
    if (_styleGeneration == generation) return;
    _styleGeneration = generation;
    _installed = false;
    _clusterPayloadKey = null;
    _selectedPayloadKey = null;
  }

  Future<void> update({
    required Iterable<NativeClusterFeature> features,
    NativeClusterFeature? selected,
    bool Function()? isGenerationCurrent,
  }) {
    if (_disposed) return Future<void>.value();
    final generation = _styleGeneration;
    bool current() =>
        !_disposed &&
        generation == _styleGeneration &&
        (isGenerationCurrent?.call() ?? true);
    final guardedController = _GenerationGuardedNativeClusterLayerController(
      controller,
      current,
    );
    // A selected feature has its own source, point and label. Keeping the same
    // feature in this source would draw both pointLabel and selectedLabel at
    // one coordinate. Preserve every unrelated feature while removing that
    // duplicate representation.
    final clusteredGeoJson = NativeClusterGeoJson.collection(
      selected == null
          ? features
          : features.where((feature) => feature.appId != selected.appId),
    );
    final selectedGeoJson = NativeClusterGeoJson.collection(
      selected == null
          ? const <NativeClusterFeature>[]
          : <NativeClusterFeature>[selected],
    );

    final operation = _operationTail
        .catchError((Object _) {})
        .then<void>(
          (_) => _updateNow(
            generation: generation,
            activeController: guardedController,
            isGenerationCurrent: current,
            clusteredGeoJson: clusteredGeoJson,
            selectedGeoJson: selectedGeoJson,
          ),
        );
    _operationTail = operation;
    return operation;
  }

  Future<void> _updateNow({
    required int generation,
    required NativeClusterLayerController activeController,
    required bool Function() isGenerationCurrent,
    required Map<String, dynamic> clusteredGeoJson,
    required Map<String, dynamic> selectedGeoJson,
  }) async {
    if (!isGenerationCurrent()) return;
    if (!_installed) {
      try {
        await _install(activeController, clusteredGeoJson, selectedGeoJson);
      } catch (_) {
        // Never let cleanup from an obsolete scene delete a newer scene's
        // source graph. Current-generation install failures still clean their
        // own partial graph and propagate normally.
        if (!isGenerationCurrent()) return;
        await _removeRuntimeContentBestEffort(
          activeController: activeController,
        );
        rethrow;
      }
      if (!isGenerationCurrent()) return;
      _installed = true;
      _clusterPayloadKey = _payloadKey(clusteredGeoJson);
      _selectedPayloadKey = _payloadKey(selectedGeoJson);
      return;
    }

    final clusterPayloadKey = _payloadKey(clusteredGeoJson);
    if (_clusterPayloadKey != clusterPayloadKey) {
      await activeController.setGeoJsonSource(
        ids.clusterSource,
        clusteredGeoJson,
      );
      if (!isGenerationCurrent()) return;
      _clusterPayloadKey = clusterPayloadKey;
    }

    final selectedPayloadKey = _payloadKey(selectedGeoJson);
    if (_selectedPayloadKey != selectedPayloadKey) {
      await activeController.setGeoJsonSource(
        ids.selectedSource,
        selectedGeoJson,
      );
      if (!isGenerationCurrent()) return;
      _selectedPayloadKey = selectedPayloadKey;
    }
  }

  String _payloadKey(Map<String, dynamic> payload) =>
      MapEngineStableHash.hashString(jsonEncode(payload));

  Future<void> _install(
    NativeClusterLayerController activeController,
    Map<String, dynamic> clusteredGeoJson,
    Map<String, dynamic> selectedGeoJson,
  ) async {
    await activeController.addSource(
      ids.clusterSource,
      mgl.GeojsonSourceProperties(
        data: clusteredGeoJson,
        cluster: clusteringEnabled,
        clusterRadius: clusterRadius,
        clusterMaxZoom: clusterMaxZoom,
        promoteId: 'appId',
        buffer: 128,
        tolerance: 0.25,
      ),
    );
    await activeController.addGeoJsonSource(
      ids.selectedSource,
      selectedGeoJson,
      promoteId: 'appId',
    );

    if (clusteringEnabled) {
      await activeController.addCircleLayer(
        ids.clusterSource,
        ids.clusterCircle,
        const mgl.CircleLayerProperties(
          circleRadius: <Object>[
            'step',
            <Object>['get', 'point_count'],
            17,
            10,
            21,
            30,
            26,
          ],
          circleColor: MapVisualTokens.cluster,
          circleOpacity: 0.94,
          circleStrokeColor: MapVisualTokens.clusterInner,
          circleStrokeWidth: 2,
          circlePitchScale: 'viewport',
        ),
        belowLayerId: insertionAnchor,
        filter: _clusterFilter,
        enableInteraction: true,
      );
      await activeController.addSymbolLayer(
        ids.clusterSource,
        ids.clusterCount,
        const mgl.SymbolLayerProperties(
          textField: <Object>[
            'to-string',
            <Object>['get', 'point_count_abbreviated'],
          ],
          textFont: <String>['Noto Sans Bold'],
          textSize: 13,
          textColor: MapVisualTokens.paper,
          textHaloColor: MapVisualTokens.cluster,
          textHaloWidth: 0.8,
          textAllowOverlap: MapCollisionPolicy.clusterCountTextAllowOverlap,
          textIgnorePlacement:
              MapCollisionPolicy.clusterCountTextIgnorePlacement,
        ),
        belowLayerId: insertionAnchor,
        filter: _clusterFilter,
        enableInteraction: true,
      );
    }
    await activeController.addCircleLayer(
      ids.clusterSource,
      ids.pointHitbox,
      mgl.CircleLayerProperties(
        circleRadius: 26,
        circleColor: MapVisualTokens.ink,
        circleOpacity: 0.01,
        circlePitchScale: 'viewport',
      ),
      filter: _pointFilter,
      enableInteraction: true,
    );
    await activeController.addCircleLayer(
      ids.clusterSource,
      ids.pointCircle,
      mgl.CircleLayerProperties(
        circleRadius: <Object>[
          'interpolate',
          <Object>['linear'],
          <Object>['zoom'],
          11,
          pointRadiusLow,
          16,
          pointRadiusHigh,
        ],
        // The semantic sprite now owns the complete marker geometry: category
        // body, pictogram, neutral separator and status ring. Keeping the old
        // Nearby circle visible underneath it makes the two independently
        // scaled bodies peek through as an empty coloured rim. Retain this
        // layer only as a compatibility/tap target; pointHitbox remains the
        // primary generous interaction surface.
        circleColor: MapVisualTokens.ink,
        circleOpacity: 0,
        circleStrokeColor: MapVisualTokens.ink,
        circleStrokeWidth: 0,
        circlePitchScale: 'map',
        circleSortKey: <Object>['get', 'priority'],
      ),
      belowLayerId: insertionAnchor,
      minzoom: 8,
      filter: _pointFilter,
      enableInteraction: true,
    );
    await activeController.addSymbolLayer(
      ids.clusterSource,
      ids.pointGlyph,
      mgl.SymbolLayerProperties(
        iconImage: <Object>['get', 'semanticIconImage'],
        iconSize: <Object>[
          'interpolate',
          <Object>['linear'],
          <Object>['zoom'],
          10,
          pointGlyphLow,
          16,
          pointGlyphHigh,
        ],
        iconAllowOverlap: MapCollisionPolicy.semanticGlyphIconAllowOverlap,
        iconIgnorePlacement:
            MapCollisionPolicy.semanticGlyphIconIgnorePlacement,
        iconOptional: true,
        symbolSortKey: <Object>['get', 'collisionRank'],
        iconPitchAlignment: 'viewport',
        iconRotationAlignment: 'viewport',
      ),
      filter: _pointFilter,
      enableInteraction: true,
    );
    await activeController.addSymbolLayer(
      ids.clusterSource,
      ids.pointLabel,
      mgl.SymbolLayerProperties(
        textField: <Object>['get', 'title'],
        textFont: <String>['Noto Sans Regular'],
        textVariableAnchor: <String>['top', 'bottom', 'right', 'left'],
        textRadialOffset: 0.8,
        textJustify: 'auto',
        textSize: <Object>[
          'interpolate',
          <Object>['linear'],
          <Object>['zoom'],
          13,
          10.5,
          17,
          13,
        ],
        textMaxWidth: 14,
        textColor: MapVisualTokens.label,
        textHaloColor: MapVisualTokens.paperHalo,
        textHaloWidth: 1.8,
        textOptional: true,
        textAllowOverlap: MapCollisionPolicy.discoveryTextAllowOverlap,
        textIgnorePlacement: MapCollisionPolicy.discoveryTextIgnorePlacement,
        symbolSortKey: <Object>['get', 'collisionRank'],
        textPitchAlignment: 'viewport',
      ),
      belowLayerId: insertionAnchor,
      minzoom: pointLabelMinZoom,
      filter: _pointFilter,
      enableInteraction: true,
    );
    await activeController.addCircleLayer(
      ids.selectedSource,
      ids.selectedHalo,
      const mgl.CircleLayerProperties(
        circleRadius: <Object>[
          'interpolate',
          <Object>['linear'],
          <Object>['zoom'],
          10,
          29,
          16,
          36,
        ],
        circleColor: MapVisualTokens.selection,
        circleOpacity: 0,
        circleStrokeColor: MapVisualTokens.selection,
        circleStrokeWidth: 0,
        circlePitchScale: 'viewport',
      ),
      enableInteraction: true,
    );
    await activeController.addCircleLayer(
      ids.selectedSource,
      ids.selectedCircle,
      const mgl.CircleLayerProperties(
        circleRadius: 28,
        circleColor: MapVisualTokens.ink,
        circleOpacity: 0.001,
        circleStrokeColor: MapVisualTokens.ink,
        circleStrokeWidth: 0,
        circlePitchScale: 'viewport',
      ),
      enableInteraction: true,
    );
    await activeController.addSymbolLayer(
      ids.selectedSource,
      ids.selectedGlyph,
      mgl.SymbolLayerProperties(
        iconImage: <Object>['get', 'semanticIconImage'],
        iconSize: <Object>[
          'interpolate',
          <Object>['linear'],
          <Object>['zoom'],
          10,
          pointGlyphLow * selectedGlyphScale,
          16,
          pointGlyphHigh * selectedGlyphScale,
        ],
        iconAllowOverlap: MapCollisionPolicy.selectedIconAllowOverlap,
        iconIgnorePlacement: MapCollisionPolicy.selectedIconIgnorePlacement,
        iconOptional: true,
        iconPitchAlignment: 'viewport',
        iconRotationAlignment: 'viewport',
      ),
      enableInteraction: true,
    );
    await activeController.addSymbolLayer(
      ids.selectedSource,
      ids.selectedLabel,
      const mgl.SymbolLayerProperties(
        textField: <Object>['get', 'title'],
        textFont: <String>['Noto Sans Bold'],
        textVariableAnchor: <String>['top', 'bottom', 'right', 'left'],
        textRadialOffset: 1.05,
        // The available native style exposes Regular and Bold, but no Medium.
        // A slightly smaller Bold gives selection a modest weight lift without
        // returning to the oversized heavy label treatment.
        textSize: 13.0,
        textMaxWidth: 16,
        textColor: MapVisualTokens.ink,
        textHaloColor: MapVisualTokens.paperHalo,
        textHaloWidth: 2.0,
        textAllowOverlap: MapCollisionPolicy.selectedCompanionTextAllowOverlap,
        textIgnorePlacement:
            MapCollisionPolicy.selectedCompanionTextIgnorePlacement,
        textPitchAlignment: 'viewport',
      ),
      enableInteraction: true,
    );
  }

  Future<void> _removeRuntimeContentBestEffort({
    NativeClusterLayerController? activeController,
  }) async {
    final target = activeController ?? controller;
    for (final layerId in ids.allLayers) {
      try {
        await target.removeLayer(layerId);
      } catch (_) {
        // A partial install or style teardown may have removed the layer.
      }
    }
    for (final sourceId in <String>[ids.selectedSource, ids.clusterSource]) {
      try {
        await target.removeSource(sourceId);
      } catch (_) {
        // A partial install or style teardown may have removed the source.
      }
    }
    _installed = false;
    _clusterPayloadKey = null;
    _selectedPayloadKey = null;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      await _operationTail;
    } catch (_) {
      // Best-effort cleanup below also covers a failed partial install.
    }
    await _removeRuntimeContentBestEffort();
  }
}
