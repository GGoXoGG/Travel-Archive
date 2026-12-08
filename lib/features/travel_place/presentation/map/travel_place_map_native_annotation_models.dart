import '../../../../core/map_engine/native_annotations/app_map_feature.dart';
import '../../../place_map/domain/poi_display.dart';

enum TravelMapMarkerKind { poi, cluster }

class TravelMapCluster {
  final List<PoiDisplay> pois;
  final double lat;
  final double lon;

  const TravelMapCluster({
    required this.pois,
    required this.lat,
    required this.lon,
  });

  int get count => pois.length;
}

class TravelMapMarkerEntry {
  final TravelMapMarkerKind kind;
  final PoiDisplay? poi;
  final TravelMapCluster? cluster;
  final bool selected;
  final bool showLabel;
  final int sortIndex;

  const TravelMapMarkerEntry._({
    required this.kind,
    required this.poi,
    required this.cluster,
    required this.selected,
    required this.showLabel,
    required this.sortIndex,
  });

  factory TravelMapMarkerEntry.poi({
    required PoiDisplay poi,
    required bool selected,
    required bool showLabel,
    required int sortIndex,
  }) {
    return TravelMapMarkerEntry._(
      kind: TravelMapMarkerKind.poi,
      poi: poi,
      cluster: null,
      selected: selected,
      showLabel: showLabel,
      sortIndex: sortIndex,
    );
  }

  factory TravelMapMarkerEntry.cluster({
    required TravelMapCluster cluster,
    required int sortIndex,
  }) {
    return TravelMapMarkerEntry._(
      kind: TravelMapMarkerKind.cluster,
      poi: null,
      cluster: cluster,
      selected: false,
      showLabel: false,
      sortIndex: sortIndex,
    );
  }

  String get id {
    switch (kind) {
      case TravelMapMarkerKind.poi:
        return 'travel-map-poi-${poi!.id}-${selected ? 'selected' : 'normal'}';
      case TravelMapMarkerKind.cluster:
        final ids = cluster!.pois.map((poi) => poi.id).toList(growable: false)
          ..sort();
        return 'travel-map-cluster-${ids.join('|')}';
    }
  }

  int get priority {
    switch (kind) {
      case TravelMapMarkerKind.poi:
        // Source capping/order uses immutable editorial rank only. Mutable
        // state is applied once by CityPoiDisclosurePolicy at feature build.
        return 10000 - sortIndex.clamp(0, 9999);
      case TravelMapMarkerKind.cluster:
        return 500 + cluster!.count;
    }
  }
}

class TravelMapMarkerPlan {
  final List<TravelMapMarkerEntry> normalEntries;
  final List<TravelMapMarkerEntry> selectedEntries;
  final int omittedMarkerCount;

  const TravelMapMarkerPlan({
    required this.normalEntries,
    required this.selectedEntries,
    required this.omittedMarkerCount,
  });

  int get renderedMarkerCount => normalEntries.length + selectedEntries.length;

  bool get isCapped => omittedMarkerCount > 0;
}

class TravelMapNativeAnnotationPlan {
  final List<AppMapFeature> features;
  final List<AppMapFeature> referenceFeatures;
  final List<AppMapFeature> userFeatures;
  final List<AppMapFeature> selectedFeatures;
  final bool channelized;
  final Map<String, PoiDisplay> poiByAppId;
  final Map<String, TravelMapCluster> clusterByAppId;

  const TravelMapNativeAnnotationPlan({
    required this.features,
    this.referenceFeatures = const <AppMapFeature>[],
    this.userFeatures = const <AppMapFeature>[],
    this.selectedFeatures = const <AppMapFeature>[],
    this.channelized = false,
    required this.poiByAppId,
    required this.clusterByAppId,
  });
}
