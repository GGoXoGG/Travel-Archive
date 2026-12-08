abstract final class AppMapStyleLayers {
  static const buildingSourceLayer = 'building';
  static const buildingLayerId = 'building-3d';
}

enum MapStyleVariant { light, dark, fallback }

class MapStyleCapabilities {
  final bool vectorTiles;
  final bool buildingHeights;
  final bool satellite;
  final bool localizedNames;
  final bool offlineArchive;

  const MapStyleCapabilities({
    required this.vectorTiles,
    required this.buildingHeights,
    required this.satellite,
    required this.localizedNames,
    required this.offlineArchive,
  });
}

class MapStyleContract {
  final String id;
  final String lightStyle;
  final String darkStyle;
  final String fallbackStyle;
  final String vectorSourceId;
  final String poiSourceLayer;
  final String buildingSourceLayer;
  final String buildingLayerId;
  final String roadLabelAnchorLayerId;
  final String fallbackAnchorLayerId;
  final String attribution;
  final MapStyleCapabilities capabilities;

  const MapStyleContract({
    required this.id,
    required this.lightStyle,
    required this.darkStyle,
    required this.fallbackStyle,
    required this.vectorSourceId,
    required this.poiSourceLayer,
    required this.buildingSourceLayer,
    required this.buildingLayerId,
    required this.roadLabelAnchorLayerId,
    required this.fallbackAnchorLayerId,
    required this.attribution,
    required this.capabilities,
  });

  String styleFor(MapStyleVariant variant) => switch (variant) {
    MapStyleVariant.light => lightStyle,
    MapStyleVariant.dark => darkStyle,
    MapStyleVariant.fallback => fallbackStyle,
  };
}
