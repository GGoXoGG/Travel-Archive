import 'dart:math' as math;
import '../database/daos/travel_place_dao.dart';
import '../utils/place_normalizer.dart';

/// TravelPlace dedup service — prevents duplicate places.
/// Duplicate condition:
///   same country_id AND normalized_name equal AND haversine < 200m
class TravelPlaceDedupService {
  final TravelPlaceDao _placeDao;

  TravelPlaceDedupService({required TravelPlaceDao placeDao})
    : _placeDao = placeDao;

  /// Check if a place is a duplicate of an existing one.
  /// Returns the existing place ID if duplicate, null if unique.
  Future<String?> findDuplicate({
    required String countryId,
    required String name,
    required double lat,
    required double lng,
    String? geonameId,
  }) async {
    // Fast path: geonameId match
    if (geonameId != null && geonameId.isNotEmpty) {
      final existing = await _placeDao.getByGeonameId(geonameId);
      if (existing != null) return existing.id;
    }

    // Fetch all places in this country (cached by Drift)
    final places = await _placeDao.getByCountry(countryId);
    final normalizedName = PlaceNormalizer.normalize(name);

    for (final p in places) {
      final dist = _haversineMeters(lat, lng, p.lat, p.lon);
      final sameName = PlaceNormalizer.normalize(p.name) == normalizedName;
      final fuzzyName = PlaceNormalizer.prefixMatch(name, p.name);

      if (dist < 200 && (sameName || fuzzyName)) {
        return p.id;
      }
    }

    return null; // Not a duplicate
  }

  /// Check boolean shorthand
  Future<bool> isDuplicate({
    required String countryId,
    required String name,
    required double lat,
    required double lng,
    String? geonameId,
  }) async {
    return await findDuplicate(
          countryId: countryId,
          name: name,
          lat: lat,
          lng: lng,
          geonameId: geonameId,
        ) !=
        null;
  }

  static double _haversineMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371000.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _toRad(double d) => d * math.pi / 180;
}
