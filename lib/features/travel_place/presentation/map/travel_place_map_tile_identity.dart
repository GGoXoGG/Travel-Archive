import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/services/osm_identity_resolver.dart';
import 'travel_place_map_basics.dart';

Rect travelMapFeatureHitRectForPoint(
  math.Point<double> point, {
  double radius = travelPlaceMapFeatureHitRadius,
}) {
  return Rect.fromLTRB(
    point.x - radius,
    point.y - radius,
    point.x + radius,
    point.y + radius,
  );
}

typedef TravelMapRenderedFeaturePointQuery =
    Future<Iterable<Object?>> Function();
typedef TravelMapRenderedFeatureRectQuery =
    Future<Iterable<Object?>> Function(Rect rect);

Future<OsmIdentity?> travelMapTileIdentityFromRenderedFeatureQueries({
  required math.Point<double> point,
  required TravelMapRenderedFeaturePointQuery pointQuery,
  required TravelMapRenderedFeatureRectQuery rectQuery,
  double hitRadius = travelPlaceMapFeatureHitRadius,
}) async {
  try {
    final identity = travelMapTileIdentityFromRenderedFeatures(
      await pointQuery(),
    );
    if (identity != null) return identity;
  } catch (_) {
    return null;
  }

  try {
    return travelMapTileIdentityFromRenderedFeatures(
      await rectQuery(
        travelMapFeatureHitRectForPoint(point, radius: hitRadius),
      ),
    );
  } catch (_) {
    return null;
  }
}

OsmIdentity? travelMapTileIdentityFromRenderedFeatures(Iterable features) {
  for (final feature in features) {
    var identity = OpenFreeMapFeatureIdCodec.decodeFeatureId(
      travelMapRenderedFeatureId(feature),
    );
    if (identity == null) {
      final rawId = travelMapRenderedFeatureId(feature);
      if (rawId is int && rawId > 0) {
        identity = OsmIdentity(
          osmType: OsmElementType.way,
          osmId: rawId,
          source: OsmIdentitySource.tileFeatureDecoded,
        );
      } else if (rawId is String) {
        final parsed = int.tryParse(rawId);
        if (parsed != null && parsed > 0) {
          identity = OsmIdentity(
            osmType: OsmElementType.way,
            osmId: parsed,
            source: OsmIdentitySource.tileFeatureDecoded,
          );
        }
      }
    }
    if (identity != null &&
        OsmIdentityResolver.persistentKeyForTileIdentity(identity) != null) {
      return identity;
    }
  }
  return null;
}

Object? travelMapRenderedFeatureId(Object? feature) {
  if (feature is Map) return feature['id'];
  return null;
}
