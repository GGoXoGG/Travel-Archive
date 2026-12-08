import 'dart:math' as math;

import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../../core/database/app_database.dart';
import '../../../../core/services/city_bbox_service.dart';
import '../../../../core/map_engine/camera/map_camera_intent.dart';
import '../../../../core/map_engine/viewport/city_initial_framing_policy.dart';
import '../../../place_map/domain/poi_display.dart';
import 'travel_place_map_host.dart';
import 'travel_place_map_native_tap.dart';
import 'travel_place_map_runtime_models.dart';

/// Deterministic initial City Map viewport and POI-priority planning.
extension TravelMapViewportRuntime on TravelPlaceMapScreenState {
  TravelMapViewportPlan mapViewportPlanFor(
    TravelDestination place,
    List<PoiDisplay> pois,
  ) {
    final poisForViewport = mapPriorityPoisForViewport(pois);
    final frame = CityInitialFramingPolicy.resolve(
      cityCenter: MapGeoPoint(place.lat, place.lon),
      contentPoints: poisForViewport.map(
        (poi) => MapGeoPoint(poi.lat, poi.lon),
      ),
      population: mapPopulationForViewport(place),
      administrativeRegion:
          mapAdmin1Code != null || place.featureCode == 'ADM1',
    );
    final semanticBounds = frame.geographicBounds;
    if (semanticBounds != null) {
      return TravelMapViewportPlan(
        bounds: travelMapBoundsFromCoordinates(
          minLat: semanticBounds.southwest.latitude,
          minLon: semanticBounds.southwest.longitude,
          maxLat: semanticBounds.northeast.latitude,
          maxLon: semanticBounds.northeast.longitude,
        ),
        targetCenter: mgl.LatLng(
          frame.targetCenter.latitude,
          frame.targetCenter.longitude,
        ),
        targetZoom: frame.targetZoom,
        minZoom: frame.minZoom,
        maxZoom: frame.maxZoom,
      );
    }

    final bbox = CityBboxService.build(
      lat: place.lat,
      lon: place.lon,
      population: mapPopulationForViewport(place),
    );
    final latPadding = ((bbox.latMax - bbox.latMin) * 0.12)
        .clamp(0.012, 0.08)
        .toDouble();
    final lonPadding = ((bbox.lonMax - bbox.lonMin) * 0.12)
        .clamp(0.012, 0.10)
        .toDouble();
    return TravelMapViewportPlan(
      bounds: travelMapBoundsFromCoordinates(
        minLat: (bbox.latMin - latPadding).clamp(-85.0, 85.0).toDouble(),
        minLon: (bbox.lonMin - lonPadding).clamp(-180.0, 180.0).toDouble(),
        maxLat: (bbox.latMax + latPadding).clamp(-85.0, 85.0).toDouble(),
        maxLon: (bbox.lonMax + lonPadding).clamp(-180.0, 180.0).toDouble(),
      ),
      targetCenter: mgl.LatLng(
        frame.targetCenter.latitude,
        frame.targetCenter.longitude,
      ),
      targetZoom: frame.targetZoom,
      minZoom: frame.minZoom,
      maxZoom: frame.maxZoom,
    );
  }

  List<PoiDisplay> mapPriorityPoisForViewport(List<PoiDisplay> pois) {
    // Locality filtering must happen before the shared representative cap.
    // Pre-truncating here lets early outliers hide later core POIs and makes a
    // direct entry derive a different zoom than Country prewarm/deep-link.
    return List<PoiDisplay>.unmodifiable(pois);
  }

  int mapPopulationForViewport(TravelDestination place) {
    if (mapAdmin1Code != null || place.featureCode == 'ADM1') {
      return math.max(place.population, 1000000);
    }
    return math.max(place.population, 1);
  }

  double mapInitialZoomFor(TravelDestination place) {
    return CityInitialFramingPolicy.targetZoom(
      cityCenter: MapGeoPoint(place.lat, place.lon),
      contentPoints: const <MapGeoPoint>[],
      population: mapPopulationForViewport(place),
      administrativeRegion:
          mapAdmin1Code != null || place.featureCode == 'ADM1',
    );
  }
}
