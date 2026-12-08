import 'dart:math' as math;

/// App-facing projection of an immutable VNext destination plus its mutable
/// user status. It is deliberately independent of the legacy Drift
/// `TravelPlace` table: destinations are geographic catalog entities, not rows
/// in the user's memory database.
class TravelDestination {
  final String id;
  final String countryId;
  final String name;
  final String source;
  final String hydrationState;
  final String status;
  final int? visitedAt;
  final double lat;
  final double lon;
  final String? geonameId;
  final String featureCode;
  final int adminLevel;
  final String? parentId;
  final int population;
  final double importanceScore;
  final bool isLoaded;
  final int? lastSeededAt;
  final String poiHydrationState;
  final int? poisHydratedAt;
  final bool isCapital;
  final bool userPromoted;

  const TravelDestination({
    required this.id,
    required this.countryId,
    required this.name,
    required this.source,
    required this.hydrationState,
    required this.status,
    this.visitedAt,
    required this.lat,
    required this.lon,
    this.geonameId,
    required this.featureCode,
    required this.adminLevel,
    this.parentId,
    required this.population,
    required this.importanceScore,
    required this.isLoaded,
    this.lastSeededAt,
    required this.poiHydrationState,
    this.poisHydratedAt,
    required this.isCapital,
    required this.userPromoted,
  });
}

class GeoCountry {
  final String stableId, iso2, name;
  final double lat, lon;
  final int displayRank;
  const GeoCountry(
    this.stableId,
    this.iso2,
    this.name,
    this.lat,
    this.lon,
    this.displayRank,
  );
  factory GeoCountry.fromMap(Map<Object?, Object?> r) => GeoCountry(
    r['stable_id'] as String,
    r['iso2'] as String,
    r['display_name'] as String,
    (r['lat'] as num).toDouble(),
    (r['lon'] as num).toDouble(),
    (r['display_rank'] as num).toInt(),
  );
}

class GeoBoundsPart {
  final double minLat, minLon, maxLat, maxLon;
  const GeoBoundsPart(this.minLat, this.minLon, this.maxLat, this.maxLon);
  factory GeoBoundsPart.fromMap(Map<Object?, Object?> r) => GeoBoundsPart(
    (r['min_lat'] as num).toDouble(),
    (r['min_lon'] as num).toDouble(),
    (r['max_lat'] as num).toDouble(),
    (r['max_lon'] as num).toDouble(),
  );
}

class GeoAdminRegion {
  final String stableId, countryIso2, regionCode, name;
  final int adminLevel;
  final double? lat, lon;
  const GeoAdminRegion({
    required this.stableId,
    required this.countryIso2,
    required this.regionCode,
    required this.name,
    required this.adminLevel,
    required this.lat,
    required this.lon,
  });
  factory GeoAdminRegion.fromMap(Map<Object?, Object?> r) => GeoAdminRegion(
    stableId: r['stable_id'] as String,
    countryIso2: r['country_iso2'] as String,
    regionCode: r['region_code'] as String,
    name: r['display_name'] as String,
    adminLevel: (r['admin_level'] as num).toInt(),
    lat: (r['lat'] as num?)?.toDouble(),
    lon: (r['lon'] as num?)?.toDouble(),
  );
}

class GeoDestination {
  final String stableId, countryIso2, name, featureCode;
  final double lat, lon, scoreDelta;
  final int destinationKind,
      displayRank,
      population,
      adminLevel,
      referencePoiCount,
      overrideAction;
  final bool isCapital;
  final String? admin1StableId, admin1Name;
  const GeoDestination({
    required this.stableId,
    required this.countryIso2,
    required this.name,
    required this.lat,
    required this.lon,
    required this.destinationKind,
    required this.displayRank,
    this.population = 0,
    this.adminLevel = 0,
    this.featureCode = '',
    this.isCapital = false,
    this.referencePoiCount = 0,
    this.admin1StableId,
    this.admin1Name,
    this.overrideAction = 0,
    this.scoreDelta = 0,
  });
  factory GeoDestination.fromMap(Map<Object?, Object?> r) => GeoDestination(
    stableId: r['stable_id'] as String,
    countryIso2: r['country_iso2'] as String,
    name: r['display_name'] as String,
    lat: (r['lat'] as num).toDouble(),
    lon: (r['lon'] as num).toDouble(),
    destinationKind: (r['destination_kind'] as num).toInt(),
    displayRank: (r['display_rank'] as num).toInt(),
    population: (r['population'] as num?)?.toInt() ?? 0,
    adminLevel: (r['admin_level'] as num?)?.toInt() ?? 0,
    featureCode: r['feature_code'] as String? ?? '',
    isCapital: (r['is_capital'] as num?)?.toInt() == 1,
    referencePoiCount: (r['reference_poi_count'] as num?)?.toInt() ?? 0,
    admin1StableId: r['admin1_stable_id'] as String?,
    admin1Name: r['admin1_name'] as String?,
    overrideAction: (r['override_action'] as num?)?.toInt() ?? 0,
    scoreDelta: (r['score_delta'] as num?)?.toDouble() ?? 0,
  );
}

class GeoPoiMapItem {
  final String stableId, destinationStableId, name, categoryKey;
  final double lat, lon;
  final int renderClass, displayRank;
  final String? wikidataQid;
  const GeoPoiMapItem({
    required this.stableId,
    required this.destinationStableId,
    required this.name,
    required this.lat,
    required this.lon,
    required this.categoryKey,
    required this.renderClass,
    required this.displayRank,
    this.wikidataQid,
  });
  factory GeoPoiMapItem.fromMap(Map<Object?, Object?> r) => GeoPoiMapItem(
    stableId: r['stable_id'] as String,
    destinationStableId: r['destination_stable_id'] as String,
    name: r['display_name'] as String,
    lat: (r['lat'] as num).toDouble(),
    lon: (r['lon'] as num).toDouble(),
    categoryKey: r['category_key'] as String,
    renderClass: (r['render_class'] as num).toInt(),
    displayRank: (r['display_rank'] as num).toInt(),
    wikidataQid: r['wikidata_qid'] as String?,
  );
}

class GeoNearbyItem extends GeoPoiMapItem {
  final double distanceMeters;
  const GeoNearbyItem({
    required super.stableId,
    required super.destinationStableId,
    required super.name,
    required super.lat,
    required super.lon,
    required super.categoryKey,
    required super.renderClass,
    required super.displayRank,
    super.wikidataQid,
    required this.distanceMeters,
  });
}

class GeoEntityRedirect {
  final int entityType;
  final String oldStableId, newStableId;
  const GeoEntityRedirect({
    required this.entityType,
    required this.oldStableId,
    required this.newStableId,
  });
  factory GeoEntityRedirect.fromMap(Map<Object?, Object?> r) =>
      GeoEntityRedirect(
        entityType: (r['entity_type'] as num).toInt(),
        oldStableId: r['old_stable_id'] as String,
        newStableId: r['new_stable_id'] as String,
      );
}

class GeoSearchHit {
  final String entityType, stableId, name;
  final int score;
  final String matchKind;
  final String? parentStableId, countryIso2, categoryKey;
  final double? lat, lon;
  const GeoSearchHit({
    required this.entityType,
    required this.stableId,
    required this.name,
    required this.score,
    this.matchKind = 'fuzzy',
    this.parentStableId,
    this.countryIso2,
    this.categoryKey,
    this.lat,
    this.lon,
  });
  factory GeoSearchHit.fromMap(Map<Object?, Object?> r) => GeoSearchHit(
    entityType: r['entity_type'] as String,
    stableId: r['stable_id'] as String,
    name: r['display_name'] as String,
    score: (r['score'] as num).toInt(),
    matchKind: (r['match_kind'] as String?) ?? 'fuzzy',
    parentStableId: r['parent_stable_id'] as String?,
    countryIso2: r['country_iso2'] as String?,
    categoryKey: r['category_key'] as String?,
    lat: (r['lat'] as num?)?.toDouble(),
    lon: (r['lon'] as num?)?.toDouble(),
  );
}

class GeoWikipediaRoute {
  final int pageId;
  const GeoWikipediaRoute(this.pageId);
}

enum GeoEntityKind { country, destination }

class GeoEntityMetrics {
  final int destinationCount;
  final int poiCount;

  const GeoEntityMetrics({
    required this.destinationCount,
    required this.poiCount,
  });
}

class GeoEntityDetailBase {
  final GeoEntityKind kind;
  final String stableId;
  final String displayName;
  final String? wikidataQid;
  final GeoWikipediaRoute? localeWikipedia, englishWikipedia;

  const GeoEntityDetailBase({
    required this.kind,
    required this.stableId,
    required this.displayName,
    required this.wikidataQid,
    required this.localeWikipedia,
    required this.englishWikipedia,
  });
}

class GeoPoiDetailBase {
  final GeoPoiMapItem poi;
  final String? wikidataQid;
  final GeoWikipediaRoute? localeWikipedia, englishWikipedia;
  final List<int> commonsPageIds;
  const GeoPoiDetailBase({
    required this.poi,
    required this.wikidataQid,
    required this.localeWikipedia,
    required this.englishWikipedia,
    required this.commonsPageIds,
  });
}

abstract final class GeoNearbyContract {
  static const double maxRadiusMeters = 3000.0;
}

class GeoRadialBounds {
  final double minLat, maxLat, minLon, maxLon;
  const GeoRadialBounds({
    required this.minLat,
    required this.maxLat,
    required this.minLon,
    required this.maxLon,
  });
}

abstract final class GeoMath {
  static const double earthRadiusMeters = 6371008.8;

  static double distanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = earthRadiusMeters;
    final p1 = lat1 * math.pi / 180,
        p2 = lat2 * math.pi / 180,
        dp = (lat2 - lat1) * math.pi / 180,
        dl = _wrap(lon2 - lon1) * math.pi / 180;
    final a =
        math.sin(dp / 2) * math.sin(dp / 2) +
        math.cos(p1) * math.cos(p2) * math.sin(dl / 2) * math.sin(dl / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  /// Conservative spherical bounding box for an exact radial query. The old
  /// meters-per-degree approximation could be narrower than the Haversine
  /// circle and reject valid points before exact-distance filtering.
  static GeoRadialBounds conservativeBounds(
    double lat,
    double lon,
    double radiusMeters,
  ) {
    final radius = math.max(0.0, radiusMeters);
    final angular = math.min(math.pi, radius / earthRadiusMeters);
    final latDelta = angular * 180 / math.pi;
    final minLat = math.max(-90.0, lat - latDelta);
    final maxLat = math.min(90.0, lat + latDelta);

    var lonDelta = 180.0;
    if (minLat > -90.0 && maxLat < 90.0) {
      final cosLat = math.cos(lat * math.pi / 180).abs();
      if (cosLat > 1e-15) {
        final ratio = (math.sin(angular) / cosLat).abs();
        lonDelta = ratio >= 1.0 ? 180.0 : math.asin(ratio) * 180 / math.pi;
      }
    }
    return GeoRadialBounds(
      minLat: minLat,
      maxLat: maxLat,
      minLon: lon - lonDelta,
      maxLon: lon + lonDelta,
    );
  }

  static double _wrap(double d) {
    while (d > 180) {
      d -= 360;
    }
    while (d < -180) {
      d += 360;
    }
    return d;
  }
}
