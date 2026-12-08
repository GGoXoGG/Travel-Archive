import '../../../core/services/location_service.dart';
import 'nearby_discovery_provider.dart';

/// Density is always measured against the complete 3 km discovery snapshot,
/// never the filtered list, so the controls remain available after narrowing.
abstract final class NearbyRadiusPolicy {
  static const densityThreshold = 10;
  static const defaultDenseRadiusMeters = 1000.0;
  static const options = <double>[500, 1000, 3000];

  static bool showsSelector({
    required List<NearbyPoiItem> broadItems,
    required double latitude,
    required double longitude,
  }) =>
      broadItems.length >= densityThreshold &&
      broadItems
              .where(
                (poi) =>
                    LocationService.distanceBetween(
                      latitude,
                      longitude,
                      poi.lat,
                      poi.lng,
                    ) <=
                    defaultDenseRadiusMeters,
              )
              .take(3)
              .length >=
          3;

  static List<NearbyPoiItem> visibleItems({
    required List<NearbyPoiItem> broadItems,
    required double latitude,
    required double longitude,
    required double selectedRadiusMeters,
  }) {
    assert(options.contains(selectedRadiusMeters));
    if (!showsSelector(
          broadItems: broadItems,
          latitude: latitude,
          longitude: longitude,
        ) ||
        selectedRadiusMeters == NearbyProductContract.maxRadiusMeters) {
      return broadItems;
    }
    return List<NearbyPoiItem>.unmodifiable(
      broadItems.where(
        (poi) =>
            LocationService.distanceBetween(
              latitude,
              longitude,
              poi.lat,
              poi.lng,
            ) <=
            selectedRadiusMeters,
      ),
    );
  }
}
