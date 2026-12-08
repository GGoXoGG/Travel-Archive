enum CountrySurfaceType { regions, destinations }

enum SurfaceNodeKind { destination, regionFilter, admin1Region }

enum SurfaceVisibility { surface, searchOnly, hidden }

class SurfaceBounds {
  final double minLat;
  final double minLon;
  final double maxLat;
  final double maxLon;

  const SurfaceBounds({
    required this.minLat,
    required this.minLon,
    required this.maxLat,
    required this.maxLon,
  });
}

class SurfaceNode {
  final String id;
  final SurfaceNodeKind kind;
  final String label;
  final double lat;
  final double lon;
  final SurfaceBounds? bounds;
  final String countryCode;
  final String? admin1Code;
  final String? admin1Name;
  final int? geonameId;
  final int population;
  final int poiCount;
  final int adminLevel;
  final bool isCapital;
  final double score;
  final bool isNavigable;
  final String? filterLabel;
  final SurfaceVisibility visibility;

  const SurfaceNode({
    required this.id,
    required this.kind,
    required this.label,
    required this.lat,
    required this.lon,
    required this.bounds,
    required this.countryCode,
    required this.admin1Code,
    required this.admin1Name,
    required this.geonameId,
    required this.population,
    this.poiCount = 0,
    required this.adminLevel,
    required this.isCapital,
    required this.score,
    required this.isNavigable,
    required this.filterLabel,
    required this.visibility,
  });
}

class CountrySurfaceResult {
  final CountrySurfaceType surfaceType;
  final List<SurfaceNode> visibleNodes;
  final List<SurfaceNode> regionFilterNodes;
  final SurfaceBounds? visibleBounds;
  final String? selectedAdmin1Code;

  const CountrySurfaceResult({
    required this.surfaceType,
    required this.visibleNodes,
    required this.regionFilterNodes,
    required this.visibleBounds,
    required this.selectedAdmin1Code,
  });

  const CountrySurfaceResult.destinations({
    required List<SurfaceNode> destinationNodes,
    required List<SurfaceNode> regionFilterNodes,
    required SurfaceBounds? destinationBounds,
    required String? selectedAdmin1Code,
  }) : this(
         surfaceType: CountrySurfaceType.destinations,
         visibleNodes: destinationNodes,
         regionFilterNodes: regionFilterNodes,
         visibleBounds: destinationBounds,
         selectedAdmin1Code: selectedAdmin1Code,
       );

  const CountrySurfaceResult.regions({
    required List<SurfaceNode> regionNodes,
    required SurfaceBounds? regionBounds,
  }) : this(
         surfaceType: CountrySurfaceType.regions,
         visibleNodes: regionNodes,
         regionFilterNodes: const <SurfaceNode>[],
         visibleBounds: regionBounds,
         selectedAdmin1Code: null,
       );

  List<SurfaceNode> get destinationNodes =>
      surfaceType == CountrySurfaceType.destinations
      ? visibleNodes
      : const <SurfaceNode>[];

  List<SurfaceNode> get regionNodes => surfaceType == CountrySurfaceType.regions
      ? visibleNodes
      : const <SurfaceNode>[];

  SurfaceBounds? get destinationBounds =>
      surfaceType == CountrySurfaceType.destinations ? visibleBounds : null;
}
