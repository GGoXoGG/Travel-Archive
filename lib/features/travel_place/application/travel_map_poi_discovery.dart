import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../core/services/map_style_config.dart';
import '../../../core/map_engine/adapter/maplibre_adapter.dart';
import '../../../core/map_engine/runtime/map_runtime.dart';
import '../presentation/map/travel_place_map_basics.dart';
import 'travel_map_poi_tile_discovery.dart';

class TravelMapPoiFeatureDiscovery {
  final List<Object?> features;
  final String strategy;

  const TravelMapPoiFeatureDiscovery({
    required this.features,
    required this.strategy,
  });
}

/// Discovers vector-tile POIs only when the user asks to add a place.
///
/// MapLibre Native's rendered/source query APIs can return an empty result for
/// collision-hidden OpenMapTiles POIs on Android. The deterministic path reads
/// only the z14 tiles intersecting the pressed neighborhood and decodes their
/// `poi` layer off the UI isolate. The map query remains an offline/style
/// compatibility fallback.
Future<TravelMapPoiFeatureDiscovery> discoverTravelMapPoiFeatures({
  required MapRuntime runtime,
  required mgl.LatLng coordinates,
  required int queryGeneration,
  required bool Function(int generation) isCurrent,
}) async {
  try {
    final features = await TravelMapPoiTileDiscoveryService.instance.discover(
      coordinates,
    );
    if (!isCurrent(queryGeneration)) {
      return const TravelMapPoiFeatureDiscovery(
        features: <Object?>[],
        strategy: 'cancelled',
      );
    }
    if (features.isNotEmpty) {
      return TravelMapPoiFeatureDiscovery(
        features: features,
        strategy: 'tile-neighborhood-z14',
      );
    }
  } catch (_) {
    // Preserve the native compatibility path when the network is unavailable.
  }

  if (!isCurrent(queryGeneration)) {
    return const TravelMapPoiFeatureDiscovery(
      features: <Object?>[],
      strategy: 'cancelled',
    );
  }

  final lease = runtime.lease;
  final rendered = await runtime.run<List<dynamic>>(lease, (adapter) async {
    if (!isCurrent(queryGeneration)) return const <dynamic>[];
    final projected = await adapter.toScreenLocation(coordinates);
    final queryRect = await _projectedRadiusRect(
      adapter,
      coordinates,
      projected,
      travelMapPoiSourceQueryRadiusMeters,
    );
    if (!isCurrent(queryGeneration) || !adapter.isAvailable) {
      return const <dynamic>[];
    }
    return adapter.queryRenderedFeaturesInRect(queryRect, <String>[
      ...MapStyleConfig.knownOpenFreeMapBasePoiSymbolLayerIds,
      ...MapStyleConfig.basePoiCompanionLayerIds,
    ], null);
  });
  if (rendered == null ||
      !runtime.isCurrent(lease) ||
      !isCurrent(queryGeneration)) {
    return const TravelMapPoiFeatureDiscovery(
      features: <Object?>[],
      strategy: 'cancelled',
    );
  }
  return TravelMapPoiFeatureDiscovery(
    features: List<Object?>.from(rendered),
    strategy: 'bounded-rendered-fallback',
  );
}

Future<Rect> _projectedRadiusRect(
  MapLibreAdapter adapter,
  mgl.LatLng center,
  math.Point<num> projectedCenter,
  double radiusMeters,
) async {
  const metersPerLatitudeDegree = 111320.0;
  final latitudeDelta = radiusMeters / metersPerLatitudeDegree;
  final longitudeScale = math.cos(center.latitude * math.pi / 180).abs();
  final longitudeDelta =
      radiusMeters / (metersPerLatitudeDegree * math.max(longitudeScale, 0.01));
  final projectedBounds =
      await Future.wait<math.Point<num>>(<Future<math.Point<num>>>[
        adapter.toScreenLocation(
          mgl.LatLng(center.latitude + latitudeDelta, center.longitude),
        ),
        adapter.toScreenLocation(
          mgl.LatLng(center.latitude - latitudeDelta, center.longitude),
        ),
        adapter.toScreenLocation(
          mgl.LatLng(center.latitude, center.longitude + longitudeDelta),
        ),
        adapter.toScreenLocation(
          mgl.LatLng(center.latitude, center.longitude - longitudeDelta),
        ),
      ]);
  final xs = <double>[
    projectedCenter.x.toDouble(),
    ...projectedBounds.map((point) => point.x.toDouble()),
  ];
  final ys = <double>[
    projectedCenter.y.toDouble(),
    ...projectedBounds.map((point) => point.y.toDouble()),
  ];
  const margin = 24.0;
  return Rect.fromLTRB(
    xs.reduce(math.min) - margin,
    ys.reduce(math.min) - margin,
    xs.reduce(math.max) + margin,
    ys.reduce(math.max) + margin,
  );
}
