import 'country_surface_models.dart';
import 'country_surface_policy_registry.dart';

enum CountryMapDisclosureBand { overview, regional, destination, local }

/// Stateful semantic disclosure for Country zoom gestures.
///
/// Margins are intentionally small in zoom units because Country spans are
/// much broader than City POI-density tiers: 0.12 at the two lower boundaries
/// and 0.18 before the dense local band. A jump across more than one nominal
/// band (and every restoration) resolves directly instead of crawling.
class CountryDisclosureHysteresis {
  static const double overviewRegionalZoom = 5.8;
  static const double regionalCityZoom = 6.8;
  static const double destinationLocalZoom = 8.2;
  static const double lowerMargin = 0.12;
  static const double localMargin = 0.18;

  CountryMapDisclosureBand? _current;

  CountryMapDisclosureBand? get current => _current;

  CountryMapDisclosureBand resolve(double zoom, {bool restoration = false}) {
    final nominal = bandForZoom(zoom);
    final current = _current;
    if (current == null ||
        restoration ||
        (nominal.index - current.index).abs() > 1) {
      return _current = nominal;
    }
    final next = switch (current) {
      CountryMapDisclosureBand.overview =>
        zoom >= overviewRegionalZoom + lowerMargin
            ? CountryMapDisclosureBand.regional
            : current,
      CountryMapDisclosureBand.regional =>
        zoom <= overviewRegionalZoom - lowerMargin
            ? CountryMapDisclosureBand.overview
            : zoom >= regionalCityZoom + lowerMargin
            ? CountryMapDisclosureBand.destination
            : current,
      CountryMapDisclosureBand.destination =>
        zoom <= regionalCityZoom - lowerMargin
            ? CountryMapDisclosureBand.regional
            : zoom >= destinationLocalZoom + localMargin
            ? CountryMapDisclosureBand.local
            : current,
      CountryMapDisclosureBand.local =>
        zoom <= destinationLocalZoom - localMargin
            ? CountryMapDisclosureBand.destination
            : current,
    };
    return _current = next;
  }

  void reset() => _current = null;

  static CountryMapDisclosureBand bandForZoom(double zoom) {
    if (zoom < overviewRegionalZoom) return CountryMapDisclosureBand.overview;
    if (zoom < regionalCityZoom) return CountryMapDisclosureBand.regional;
    if (zoom < destinationLocalZoom) {
      return CountryMapDisclosureBand.destination;
    }
    return CountryMapDisclosureBand.local;
  }
}

String countryMapMarkerStyleFor({
  required SurfaceNode node,
  required bool showLabel,
  required bool selected,
  CountryDestinationProminence? prominence,
}) {
  if (selected) return 'country-selected';
  return 'country-destination';
}

/// Semantic presentation tier. Every valid node receives one at every zoom;
/// tiers affect prominence and label eligibility, never source membership.
enum CountryDestinationProminence { primary, secondary, discovery }

class CountryMapDisclosureRect {
  final double left;
  final double top;
  final double right;
  final double bottom;

  const CountryMapDisclosureRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  bool overlaps(CountryMapDisclosureRect other) {
    return left < other.right &&
        right > other.left &&
        top < other.bottom &&
        bottom > other.top;
  }
}

class CountryMapDisclosureViewport {
  final CountryMapDisclosureCenter center;
  final double width;
  final double height;
  final double safeTop;
  final double safeRight;
  final double safeBottom;
  final double safeLeft;

  const CountryMapDisclosureViewport({
    required this.center,
    required this.width,
    required this.height,
    this.safeTop = 0,
    this.safeRight = 0,
    this.safeBottom = 0,
    this.safeLeft = 0,
  });

  bool get isUsable => width > 0 && height > 0;

  CountryMapDisclosureRect get safeRect => CountryMapDisclosureRect(
    left: safeLeft,
    top: safeTop,
    right: width - safeRight,
    bottom: height - safeBottom,
  );
}

class CountryMapDisclosureMarker {
  final List<SurfaceNode> nodes;
  final double lat;
  final double lon;
  final bool showLabel;
  final bool overviewLabelEligible;
  final CountryDestinationProminence prominence;
  final CountryMapDisclosureRect? markerRect;
  final CountryMapDisclosureRect? labelRect;

  const CountryMapDisclosureMarker._({
    required this.nodes,
    required this.lat,
    required this.lon,
    required this.showLabel,
    required this.overviewLabelEligible,
    required this.prominence,
    required this.markerRect,
    required this.labelRect,
  });

  factory CountryMapDisclosureMarker.single(
    SurfaceNode node, {
    required bool showLabel,
    bool overviewLabelEligible = false,
    CountryDestinationProminence prominence =
        CountryDestinationProminence.discovery,
    CountryMapDisclosureRect? markerRect,
    CountryMapDisclosureRect? labelRect,
  }) {
    return CountryMapDisclosureMarker._(
      nodes: [node],
      lat: node.lat,
      lon: node.lon,
      showLabel: showLabel,
      overviewLabelEligible: overviewLabelEligible,
      prominence: prominence,
      markerRect: markerRect,
      labelRect: labelRect,
    );
  }

  int get count => nodes.length;

  SurfaceNode get primaryNode {
    return nodes.reduce((left, right) {
      final leftPriority = CountryMapDisclosureEngine.priorityFor(left);
      final rightPriority = CountryMapDisclosureEngine.priorityFor(right);
      return rightPriority > leftPriority ? right : left;
    });
  }
}

class CountryMapDisclosureResult {
  final CountryMapDisclosureBand band;
  final List<CountryMapDisclosureMarker> markers;
  final int totalNodeCount;

  const CountryMapDisclosureResult({
    required this.band,
    required this.markers,
    required this.totalNodeCount,
  });

  int get shownMarkerCount => markers.length;
  int get primaryCount => markers
      .where(
        (marker) => marker.prominence == CountryDestinationProminence.primary,
      )
      .length;
  int get secondaryCount => markers
      .where(
        (marker) => marker.prominence == CountryDestinationProminence.secondary,
      )
      .length;
  int get heroCount => primaryCount;
  int get labelledCount => secondaryCount;
  int get labelEligibleCount =>
      markers.where((marker) => marker.showLabel).length;
  int get discoveryCount => markers
      .where(
        (marker) => marker.prominence == CountryDestinationProminence.discovery,
      )
      .length;
  int get markerCandidateCount => switch (band) {
    CountryMapDisclosureBand.overview => primaryCount,
    CountryMapDisclosureBand.regional => primaryCount + secondaryCount,
    CountryMapDisclosureBand.destination ||
    CountryMapDisclosureBand.local => markers.length,
  };
}

class CountryMapDisclosureCenter {
  final double lat;
  final double lon;

  const CountryMapDisclosureCenter({required this.lat, required this.lon});
}

abstract final class CountryMapDisclosureEngine {
  static CountryMapDisclosureResult resolve({
    required List<SurfaceNode> nodes,
    required double zoom,
    required CountrySurfacePolicy policy,
    String? selectedNodeId,
    CountryMapDisclosureCenter? cameraCenter,
    CountryMapDisclosureViewport? viewport,
    CountryMapDisclosureBand? disclosureBand,
  }) {
    final band = disclosureBand ?? bandForZoom(zoom);
    if (nodes.isEmpty) {
      return CountryMapDisclosureResult(
        band: band,
        markers: const <CountryMapDisclosureMarker>[],
        totalNodeCount: 0,
      );
    }

    final sortedNodes = [...nodes]..sort(_comparePriority);
    // Country performs semantic admission only. The old implementation
    // projected approximate marker/text rectangles in Dart and therefore
    // competed with MapLibre's real glyph collision engine. Keep the viewport
    // parameters for API compatibility, but physical fit/anchor decisions are
    // now exclusively native.
    // These tiers are stable editorial properties. Zoom changes native layer
    // participation, not reference GeoJSON membership or classification.
    final primaryLimit = policy.overviewHeroLimit.clamp(0, nodes.length);
    final secondaryLimit = policy.cityHeroLimit.clamp(
      primaryLimit,
      nodes.length,
    );
    final primaryIds = sortedNodes
        .take(primaryLimit)
        .map((node) => node.id)
        .toSet();
    final secondaryIds = sortedNodes
        .skip(primaryLimit)
        .take(secondaryLimit - primaryLimit)
        .map((node) => node.id)
        .toSet();
    final overviewLabelIds = sortedNodes
        .take(policy.overviewLabelLimit.clamp(0, nodes.length))
        .map((node) => node.id)
        .toSet();
    final labelLimit = switch (band) {
      CountryMapDisclosureBand.overview => policy.overviewLabelLimit,
      CountryMapDisclosureBand.regional => secondaryLimit,
      CountryMapDisclosureBand.destination ||
      CountryMapDisclosureBand.local => nodes.length,
    };
    final labelIds = sortedNodes
        .take(labelLimit.clamp(0, sortedNodes.length))
        .map((node) => node.id)
        .toSet();
    final markers = <CountryMapDisclosureMarker>[
      for (final node in sortedNodes)
        CountryMapDisclosureMarker.single(
          node,
          showLabel: labelIds.contains(node.id),
          overviewLabelEligible: overviewLabelIds.contains(node.id),
          prominence: primaryIds.contains(node.id)
              ? CountryDestinationProminence.primary
              : secondaryIds.contains(node.id)
              ? CountryDestinationProminence.secondary
              : CountryDestinationProminence.discovery,
          markerRect: null,
        ),
    ]..sort(_compareMarkerPriority);

    return CountryMapDisclosureResult(
      band: band,
      markers: markers,
      totalNodeCount: nodes.length,
    );
  }

  static CountryMapDisclosureBand bandForZoom(double zoom) {
    return CountryDisclosureHysteresis.bandForZoom(zoom);
  }

  static double priorityFor(SurfaceNode node) {
    final capitalBonus = node.isCapital ? 1000000000000.0 : 0.0;
    final scoreWeight = node.score * 10000000.0;
    final populationWeight = node.population.toDouble();
    final poiWeight = node.poiCount * 1000.0;
    return capitalBonus + scoreWeight + populationWeight + poiWeight;
  }

  static int _comparePriority(SurfaceNode left, SurfaceNode right) {
    final priorityCompare = priorityFor(right).compareTo(priorityFor(left));
    if (priorityCompare != 0) return priorityCompare;
    return left.label.compareTo(right.label);
  }

  static int _compareMarkerPriority(
    CountryMapDisclosureMarker left,
    CountryMapDisclosureMarker right,
  ) {
    return _comparePriority(left.primaryNode, right.primaryNode);
  }
}
