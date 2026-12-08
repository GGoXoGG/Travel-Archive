import 'dart:math' as math;

import '../services/city_bbox_service.dart';
import 'offline_map_models.dart';

class OfflineDestinationCoordinate {
  const OfflineDestinationCoordinate(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  bool get isValid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -85.05112878 &&
      latitude <= 85.05112878 &&
      longitude >= -180 &&
      longitude <= 180;
}

/// Product geometry supplied by the City screen, never a province or country
/// polygon. [overviewBounds] is intentionally optional because the current
/// domain model contains a city centroid and curated POIs, not municipal
/// boundary geometry.
class OfflineDestinationCoverageInput {
  const OfflineDestinationCoverageInput({
    required this.destinationId,
    required this.destinationName,
    required this.latitude,
    required this.longitude,
    required this.population,
    this.explicitDownloadBounds,
    this.overviewBounds,
    this.overviewCoordinates = const <OfflineDestinationCoordinate>[],
  });

  final String destinationId;
  final String destinationName;
  final double latitude;
  final double longitude;
  final int population;
  final OfflineDestinationBounds? explicitDownloadBounds;
  final OfflineDestinationBounds? overviewBounds;
  final List<OfflineDestinationCoordinate> overviewCoordinates;
}

/// Resolves one bounded urban city footprint. It deliberately does not accept
/// arbitrary user camera positions or administrative rectangles.
class OfflineDestinationCoverageResolver {
  const OfflineDestinationCoverageResolver({
    this.maximumWidthKm = 80,
    this.maximumHeightKm = 80,
    this.maximumAspectRatio = 7,
  });

  final double maximumWidthKm;
  final double maximumHeightKm;
  final double maximumAspectRatio;

  OfflineDestinationCoverage resolve(OfflineDestinationCoverageInput input) {
    _validateCentroid(input);

    final explicit = input.explicitDownloadBounds;
    if (explicit != null) {
      _validateBounds(explicit);
      return _coverage(input, explicit, 'explicit-city-download-bounds');
    }

    final overview = input.overviewBounds;
    if (overview != null && overview.isGeographicallyValid) {
      _validateBounds(overview);
      return _coverage(input, overview, 'city-overview-camera-bounds');
    }

    final coordinates = input.overviewCoordinates
        .where((coordinate) => coordinate.isValid)
        .toList(growable: false);
    if (coordinates.isNotEmpty) {
      final bounds = _boundsForOverviewCoordinates(
        input.latitude,
        input.longitude,
        coordinates,
      );
      _validateBounds(bounds);
      return _coverage(input, bounds, 'city-overview-poi-extent');
    }

    final fallback = _fallbackBounds(input);
    _validateBounds(fallback);
    return _coverage(input, fallback, 'deterministic-city-centroid-fallback');
  }

  OfflineDestinationCoverage reducedTo(
    OfflineDestinationCoverage coverage,
    double factor,
  ) {
    final bounds = coverage.bounds.scaleAboutCenter(factor);
    _validateBounds(bounds);
    return coverage.copyWith(
      bounds: bounds,
      source: '${coverage.source}:budget-reduced',
      wasReducedToBudget: true,
    );
  }

  void validate(OfflineDestinationBounds bounds) => _validateBounds(bounds);

  OfflineDestinationCoverage _coverage(
    OfflineDestinationCoverageInput input,
    OfflineDestinationBounds bounds,
    String source,
  ) => OfflineDestinationCoverage(
    destinationId: input.destinationId,
    destinationName: input.destinationName,
    bounds: bounds,
    source: source,
  );

  OfflineDestinationBounds _boundsForOverviewCoordinates(
    double cityLatitude,
    double cityLongitude,
    List<OfflineDestinationCoordinate> coordinates,
  ) {
    var south = cityLatitude;
    var north = cityLatitude;
    var west = cityLongitude;
    var east = cityLongitude;
    for (final point in coordinates) {
      south = math.min(south, point.latitude);
      north = math.max(north, point.latitude);
      west = math.min(west, point.longitude);
      east = math.max(east, point.longitude);
    }

    // Mirrors the City overview camera's POI-fit floor and padding. This is
    // not an administrative geometry: it is the scene the product already
    // shows on City entry.
    final latitudePadding = (math.max(0.01, north - south) * 0.24)
        .clamp(0.008, 0.08)
        .toDouble();
    final longitudePadding = (math.max(0.01, east - west) * 0.24)
        .clamp(0.008, 0.10)
        .toDouble();
    return OfflineDestinationBounds(
      south: (south - latitudePadding)
          .clamp(-85.05112878, 85.05112878)
          .toDouble(),
      west: (west - longitudePadding).clamp(-180.0, 180.0).toDouble(),
      north: (north + latitudePadding)
          .clamp(-85.05112878, 85.05112878)
          .toDouble(),
      east: (east + longitudePadding).clamp(-180.0, 180.0).toDouble(),
    );
  }

  OfflineDestinationBounds _fallbackBounds(
    OfflineDestinationCoverageInput input,
  ) {
    // Keep the historic two-stage coverage contract: start with the
    // population-aware POI discovery box, then add 12% of that full box span
    // to every side. This preserves the familiar city footprint rather than
    // replacing it with a smaller fixed-radius area.
    final bbox = CityBboxService.build(
      lat: input.latitude,
      lon: input.longitude,
      population: math.max(1, input.population),
    );
    final latitudePadding = ((bbox.latMax - bbox.latMin) * 0.12)
        .clamp(0.012, 0.08)
        .toDouble();
    final longitudePadding = ((bbox.lonMax - bbox.lonMin) * 0.12)
        .clamp(0.012, 0.10)
        .toDouble();
    return OfflineDestinationBounds(
      south: (bbox.latMin - latitudePadding)
          .clamp(-85.05112878, 85.05112878)
          .toDouble(),
      west: (bbox.lonMin - longitudePadding).clamp(-180.0, 180.0).toDouble(),
      north: (bbox.latMax + latitudePadding)
          .clamp(-85.05112878, 85.05112878)
          .toDouble(),
      east: (bbox.lonMax + longitudePadding).clamp(-180.0, 180.0).toDouble(),
    );
  }

  void _validateCentroid(OfflineDestinationCoverageInput input) {
    if (input.destinationId.trim().isEmpty ||
        input.destinationName.trim().isEmpty ||
        !OfflineDestinationCoordinate(
          input.latitude,
          input.longitude,
        ).isValid) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.invalidDestinationBounds,
      );
    }
  }

  void _validateBounds(OfflineDestinationBounds bounds) {
    if (!bounds.isGeographicallyValid) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.invalidDestinationBounds,
      );
    }
    final height = _distanceKm(
      bounds.south,
      bounds.longitudeCenter,
      bounds.north,
      bounds.longitudeCenter,
    );
    final width = _distanceKm(
      bounds.latitudeCenter,
      bounds.west,
      bounds.latitudeCenter,
      bounds.east,
    );
    final aspect = width / math.max(height, 0.001);
    if (width > maximumWidthKm ||
        height > maximumHeightKm ||
        aspect > maximumAspectRatio ||
        aspect < 1 / maximumAspectRatio) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.regionTooLarge,
      );
    }
  }

  double _distanceKm(double latA, double lonA, double latB, double lonB) {
    const earthRadiusKm = 6371.0088;
    final latitudeDelta = (latB - latA) * math.pi / 180;
    final longitudeDelta = (lonB - lonA) * math.pi / 180;
    final a =
        math.sin(latitudeDelta / 2) * math.sin(latitudeDelta / 2) +
        math.cos(latA * math.pi / 180) *
            math.cos(latB * math.pi / 180) *
            math.sin(longitudeDelta / 2) *
            math.sin(longitudeDelta / 2);
    return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}
