import 'dart:convert';

import '../map_engine/style/map_style_contract.dart';
import '../map_engine/style/map_name_policy.dart';

enum MapTheme { light, dark }

abstract final class MapStyleConfig {
  static const openFreeMapLibertyStyleUrl =
      'https://tiles.openfreemap.org/styles/liberty';

  static const openFreeMapDarkStyleUrl =
      'https://tiles.openfreemap.org/styles/dark';

  static const memoryMapLibertyStyleAsset =
      'assets/map_styles/memorymap_openfreemap_liberty_v1.json';
  static const memoryMapDarkStyleAsset =
      'assets/map_styles/memorymap_openfreemap_dark_v1.json';
  static const memoryMapStyleManifestAsset =
      'assets/map_styles/memorymap_style_manifest_v1.json';

  static const fallbackLabelLocale = MapNamePolicy.fallbackLocale;

  static const openMapTilesSourceId = 'openmaptiles';
  static const openMapTilesPoiSourceLayer = 'poi';
  static const buildingSourceLayer = AppMapStyleLayers.buildingSourceLayer;
  static const buildingLayerId = AppMapStyleLayers.buildingLayerId;
  static const roadLabelAnchorLayerId = 'highway-name-path';
  static const fallbackLabelAnchorLayerId = 'label_other';

  static const supportedLabelLocales = MapNamePolicy.supportedLocales;

  static const knownOpenFreeMapBasePoiSymbolLayerIds = <String>{
    'poi_r20',
    'poi_r7',
    'poi_r1',
    'poi_transit',
  };

  /// Settlement labels are useful on Country/Nearby, but compete with the
  /// City engine's own disclosure labels. Keep roads and water untouched.
  static const knownOpenFreeMapSettlementLabelLayerIds = <String>{
    'label_other',
    'label_city',
    'label_city_capital',
    'label_town',
    'label_village',
    'label_state',
    'label_country_1',
    'label_country_2',
    'label_country_3',
  };

  static const basePoiCompanionPriorityLayerId =
      'memorymap-base-poi-priority-label';
  static const basePoiCompanionLocalLayerId = 'memorymap-base-poi-local-label';
  static const basePoiCompanionDenseLayerId = 'memorymap-base-poi-dense-label';

  static const basePoiCompanionLayerIds = <String>{
    basePoiCompanionPriorityLayerId,
    basePoiCompanionLocalLayerId,
    basePoiCompanionDenseLayerId,
  };

  static const currentContract = MapStyleContract(
    id: 'openfreemap-openmaptiles-v1',
    lightStyle: memoryMapLibertyStyleAsset,
    darkStyle: memoryMapDarkStyleAsset,
    fallbackStyle: memoryMapLibertyStyleAsset,
    vectorSourceId: openMapTilesSourceId,
    poiSourceLayer: openMapTilesPoiSourceLayer,
    buildingSourceLayer: buildingSourceLayer,
    buildingLayerId: buildingLayerId,
    roadLabelAnchorLayerId: roadLabelAnchorLayerId,
    fallbackAnchorLayerId: fallbackLabelAnchorLayerId,
    attribution: '© OpenStreetMap contributors · © OpenMapTiles · OpenFreeMap',
    capabilities: MapStyleCapabilities(
      vectorTiles: true,
      buildingHeights: true,
      satellite: false,
      localizedNames: true,
      offlineArchive: false,
    ),
  );

  static String styleUrlFor(MapTheme theme) {
    return switch (theme) {
      MapTheme.light => currentContract.lightStyle,
      MapTheme.dark => currentContract.darkStyle,
    };
  }

  static bool isPlaceholderTheme(MapTheme theme) => false;

  static String normalizeLabelLocale(String? locale) =>
      MapNamePolicy.normalizeLocale(locale);

  static List<Object> localizedLabelExpressionFor(String? locale) {
    return MapNamePolicy.providerExpression(locale);
  }

  static Map<String, dynamic> patchLocalizedStyleJson(
    Map<String, dynamic> styleJson, {
    required String? locale,
  }) {
    final patchedStyle = Map<String, dynamic>.of(styleJson);
    final layers = styleJson['layers'];
    if (layers is! List) return patchedStyle;

    patchedStyle['layers'] = layers
        .map((layer) => _patchLayer(layer, locale: locale))
        .toList(growable: false);
    return patchedStyle;
  }

  static String encodePatchedStyleJson(
    Map<String, dynamic> styleJson, {
    required String? locale,
  }) {
    return jsonEncode(patchLocalizedStyleJson(styleJson, locale: locale));
  }

  static List<String> basePoiSymbolLayerIds(Map<String, dynamic> styleJson) {
    final layers = styleJson['layers'];
    if (layers is! List) return const <String>[];

    final ids = <String>[];
    for (final layer in layers) {
      final layerMap = _copyStringKeyedMap(layer);
      if (layerMap == null) continue;
      if (!isBasePoiSymbolLayer(layerMap)) continue;
      final id = layerMap['id'];
      if (id is String && id.trim().isNotEmpty) ids.add(id);
    }
    return List<String>.unmodifiable(ids);
  }

  static List<String> settlementLabelLayerIds(Map<String, dynamic> styleJson) {
    final layers = styleJson['layers'];
    if (layers is! List) return const <String>[];
    final ids = <String>[];
    for (final raw in layers) {
      final layer = _copyStringKeyedMap(raw);
      if (layer == null || layer['type'] != 'symbol') continue;
      final id = layer['id'];
      if (id is! String || id.trim().isEmpty) continue;
      final sourceLayer = layer['source-layer'];
      if (knownOpenFreeMapSettlementLabelLayerIds.contains(id) ||
          (layer['source'] == openMapTilesSourceId &&
              sourceLayer == 'place' &&
              (id.startsWith('label_') || id.startsWith('place_')))) {
        ids.add(id);
      }
    }
    return List<String>.unmodifiable(ids);
  }

  static bool isBasePoiSymbolLayer(Map<String, dynamic> layer) {
    if (layer['type'] != 'symbol') return false;
    final id = layer['id'];
    if (id is String && basePoiCompanionLayerIds.contains(id)) return false;
    if (layer['source'] != openMapTilesSourceId) return false;
    return layer['source-layer'] == openMapTilesPoiSourceLayer;
  }

  static Object? _patchLayer(Object? layer, {required String? locale}) {
    final layerMap = _copyStringKeyedMap(layer);
    if (layerMap == null) return layer;
    if (layerMap['type'] != 'symbol') return layerMap;

    final layout = _copyStringKeyedMap(layerMap['layout']);
    if (layout == null || !layout.containsKey('text-field')) return layerMap;

    layout['text-field'] = localizedLabelExpressionFor(locale);
    layerMap['layout'] = layout;
    return layerMap;
  }

  static Map<String, dynamic>? _copyStringKeyedMap(Object? value) {
    if (value is! Map) return null;

    final copy = <String, dynamic>{};
    for (final entry in value.entries) {
      final key = entry.key;
      if (key is! String) return null;
      copy[key] = entry.value;
    }
    return copy;
  }
}
