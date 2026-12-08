/// The single zoom/disclosure contract for the City map.
///
/// Dart decides semantic admission and stable priority classes. MapLibre owns
/// physical placement, viewport collision and cluster expansion.
enum CitySemanticZoomTier {
  overview,
  district,
  neighborhood,
  detail,
  immersive,
}

enum CityLabelPriorityClass { personal, landmark, curated, discovery }

abstract final class CityDisclosureScale {
  static const double entryLabelMinZoom = 9.5;
  static const double districtMinZoom = 11.5;
  static const double neighborhoodMinZoom = 13.5;
  static const double detailMinZoom = 15.5;
  static const double immersiveMinZoom = 17.0;

  /// Progressive label admission endpoints. These are semantic disclosure
  /// boundaries, not renderer interpolation stops. Keeping them here ensures
  /// the label planner and its cache invalidation share one authority.
  static const double landmarkLabelsCompleteZoom = 14.0;
  static const double curatedLabelsCompleteZoom = 16.0;
  static const double discoveryLabelsCompleteZoom = 18.0;

  /// Android maplibre_gl 0.27 converts GeoJSON `clusterMaxZoom` to an integer
  /// before passing it to MapLibre Native. Keep that source value explicit and
  /// use a separate layer/presentation boundary for the fractional camera.
  static const double clusterMaxZoom = 11.0;
  static const double cityPresentationMinZoom = 12.0;
  static const double initialCityMinZoom = 12.2;
  static const double clusterRadius = 48;

  /// A sparse, non-semantic presence signal starts before the normal City
  /// presentation. At this scale the marker says only "places exist here";
  /// category meaning arrives later, once a real glyph can be read.
  static const double overviewSignalMinZoom = 8.8;

  /// Individual POIs enter only after the integer native cluster boundary.
  /// Staggering these bands prevents a 170-row city from exploding into one
  /// frame while the persistent cluster dots still advertise POI coverage at
  /// lower zooms.
  static const double heroMicrodotMinZoom = cityPresentationMinZoom;
  static const double curatedMicrodotMinZoom = 12.15;
  static const double curatedMicrodotCompleteZoom = 12.45;
  static const double discoveryMicrodotMinZoom = 12.55;
  static const double discoveryMicrodotCompleteZoom = 13.05;

  /// Editorial classes graduate from dot to glyph instead of switching as one
  /// wall. Hero landmarks lead, curated places follow, and the discovery tail
  /// remains a compact density signal until the map has enough room.
  static const double heroIconTransitionStartZoom = 13.15;
  static const double heroIconTransitionEndZoom = 13.75;
  static const double iconTransitionStartZoom = 13.45;
  static const double iconTransitionEndZoom = 14.15;
  static const double discoveryIconTransitionStartZoom = 13.85;
  static const double discoveryIconTransitionEndZoom = 14.55;
  static const double microdotMaxZoom = discoveryIconTransitionEndZoom;
  static const double curatedLabelMinZoom = 13.25;
  static const double discoveryLabelMinZoom = discoveryIconTransitionEndZoom;

  /// Marker collision relaxes with exploration depth. Text remains optional
  /// and collision-aware even after marker admission becomes effectively full.
  static const double overviewMarkerPadding = 4.0;
  static const double neighborhoodMarkerPadding = 5.0;
  static const double detailMarkerPadding = 1.5;
  static const double immersiveMarkerPadding = 0.0;

  /// Production catalog contract: at most 170 reference rows plus a small,
  /// independently updated personal overlay and one selected entity.
  static const int referenceSourceCap = 170;
  static const int personalSourceCap = 40;
  static const int selectedSourceCap = 1;

  /// Ranked label disclosure bands. These do not cap or remove POI markers;
  /// all admitted source rows remain tappable. They only decide when a place
  /// name joins MapLibre's collision system.
  static const int landmarkLabelRankLimit = 12;
  static const int curatedLabelRankLimit = 48;

  static CitySemanticZoomTier tierForZoom(double zoom) {
    if (!zoom.isFinite || zoom < districtMinZoom) {
      return CitySemanticZoomTier.overview;
    }
    if (zoom < neighborhoodMinZoom) return CitySemanticZoomTier.district;
    if (zoom < detailMinZoom) return CitySemanticZoomTier.neighborhood;
    if (zoom < immersiveMinZoom) return CitySemanticZoomTier.detail;
    return CitySemanticZoomTier.immersive;
  }

  static int tierIndexForZoom(double zoom) => tierForZoom(zoom).index;

  static double labelMinZoomFor(CityLabelPriorityClass priorityClass) {
    return switch (priorityClass) {
      CityLabelPriorityClass.personal => entryLabelMinZoom,
      CityLabelPriorityClass.landmark => districtMinZoom,
      CityLabelPriorityClass.curated => neighborhoodMinZoom,
      CityLabelPriorityClass.discovery => detailMinZoom,
    };
  }
}

abstract final class CityDisclosureHysteresis {
  static const List<double> _boundaries = <double>[
    CityDisclosureScale.districtMinZoom,
    CityDisclosureScale.neighborhoodMinZoom,
    CityDisclosureScale.detailMinZoom,
    CityDisclosureScale.immersiveMinZoom,
  ];
  static const List<double> _enterMargins = <double>[0.12, 0.10, 0.08, 0.06];
  static const List<double> _exitMargins = <double>[0.08, 0.08, 0.06, 0.05];

  static int resolveTierIndex(
    double zoom, {
    required int currentTierIndex,
    bool restoration = false,
  }) {
    final direct = CityDisclosureScale.tierIndexForZoom(zoom);
    if (restoration ||
        currentTierIndex < 0 ||
        currentTierIndex > CitySemanticZoomTier.values.length - 1 ||
        (direct - currentTierIndex).abs() > 1) {
      return direct;
    }
    if (direct > currentTierIndex) {
      final boundary = _boundaries[currentTierIndex];
      return zoom >= boundary + _enterMargins[currentTierIndex]
          ? direct
          : currentTierIndex;
    }
    if (direct < currentTierIndex) {
      final boundaryIndex = currentTierIndex - 1;
      final boundary = _boundaries[boundaryIndex];
      return zoom <= boundary - _exitMargins[boundaryIndex]
          ? direct
          : currentTierIndex;
    }
    return currentTierIndex;
  }
}
