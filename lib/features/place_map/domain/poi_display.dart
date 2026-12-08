import '../../../core/database/app_database.dart';

enum PoiDisplayNameSource { user, runtimeLocalized, canonical }

enum PoiSurfaceSource { user, reference, unknown }

class PoiDisplay {
  final Poi poi;
  final String canonicalName;
  final String displayName;
  final PoiDisplayNameSource nameSource;
  final PoiSurfaceSource surfaceSource;
  final double lat;
  final double lon;
  final String type;
  final bool isUserCreated;
  final bool isVisited;
  final bool isWishlist;
  final bool isPlanned;
  final bool isRefBacked;
  final bool isSupplemental;
  final bool isPredefined;
  final int editorialRank;

  const PoiDisplay({
    required this.poi,
    required this.canonicalName,
    required this.displayName,
    required this.nameSource,
    required this.surfaceSource,
    required this.lat,
    required this.lon,
    required this.type,
    required this.isUserCreated,
    required this.isVisited,
    required this.isWishlist,
    required this.isPlanned,
    required this.isRefBacked,
    required this.isSupplemental,
    required this.isPredefined,
    this.editorialRank = 9999,
  });

  String get id => poi.id;
  String get travelPlaceId => poi.travelPlaceId;
  String get status => poi.status;
  String? get wikidataId => poi.wikidataId;

  static PoiSurfaceSource surfaceSourceFor(Poi poi) {
    if (poi.isUserCreated || poi.source == 'user') {
      return PoiSurfaceSource.user;
    }
    if (poi.source == 'geo_vnext' || poi.isPredefined) {
      return PoiSurfaceSource.reference;
    }
    return PoiSurfaceSource.unknown;
  }

  static bool isRefBackedPoi(Poi poi) =>
      !poi.isUserCreated && (poi.source == 'geo_vnext' || poi.isPredefined);

  factory PoiDisplay.fromPoi({
    required Poi poi,
    required String displayName,
    required PoiDisplayNameSource nameSource,
    int editorialRank = 9999,
  }) {
    final status = poi.status.trim().toLowerCase();
    final surfaceSource = surfaceSourceFor(poi);
    return PoiDisplay(
      poi: poi,
      canonicalName: poi.name,
      displayName: displayName,
      nameSource: nameSource,
      surfaceSource: surfaceSource,
      lat: poi.lat,
      lon: poi.lon,
      type: poi.type,
      isUserCreated: poi.isUserCreated || poi.source == 'user',
      isVisited: status == 'visited',
      isWishlist: status == 'wishlist',
      isPlanned: status == 'planned',
      isRefBacked: isRefBackedPoi(poi),
      isSupplemental: isRefBackedPoi(poi) && !poi.isPredefined,
      isPredefined: poi.isPredefined,
      editorialRank: editorialRank,
    );
  }
}
