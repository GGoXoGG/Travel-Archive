import 'dart:math' as math;

import '../../../../core/poi/openmaptiles_poi_category_mapper.dart';
import '../../../../core/map_engine/style/city_disclosure_scale.dart';
import '../../../../core/map_engine/style/map_name_policy.dart';
import '../../../../core/services/osm_identity_resolver.dart';
import '../../application/travel_place_poi_label_policy.dart';

typedef TravelMapHotLogBuilder = String Function(int suppressed);

/// A coverage warning only describes an offline map the user explicitly
/// downloaded. Ordinary MapLibre disk caching is not a downloaded destination
/// and must never opt a City into this UI.
bool travelMapShouldShowOfflineCoveragePrompt({
  required bool isOffline,
  required bool hasCompletedDownload,
  required bool isInsideDownloadedCoverage,
}) => isOffline && hasCompletedDownload && !isInsideDownloadedCoverage;

/// A named object discovered from the vector tile at a long-press point.
/// It is a suggestion, not persisted data: only a strict OSM identity may
/// cross the confirmation boundary into a user-created POI.
class TravelMapPoiSuggestion {
  final String title;
  final String type;
  final double latitude;
  final double longitude;
  final OsmIdentity? osmIdentity;
  final double distanceMeters;

  const TravelMapPoiSuggestion({
    required this.title,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    this.osmIdentity,
  });
}

class TravelMapExistingPoi {
  final List<String> names;
  final double latitude;
  final double longitude;
  final OsmIdentity? osmIdentity;

  const TravelMapExistingPoi({
    required this.names,
    required this.latitude,
    required this.longitude,
    this.osmIdentity,
  });
}

/// Radius used only for the native vector-source query. The final Dart-side
/// acceptance radius remains 220 m below, so this slightly larger envelope
/// tolerates projection/earth-model rounding without changing product
/// semantics.
const double travelMapPoiSourceQueryRadiusMeters = 260;

/// Builds a MapLibre native distance filter around a long-press coordinate.
///
/// The distance expression is evaluated by the native map engine before
/// features cross the platform channel. A source-wide query in the Madrid
/// runtime log returned 43,536 POIs and caused a large allocation/frame stall.
/// Keeping the source query spatially bounded still discovers loaded
/// vector-tile POIs that lost symbol collision (and therefore are not
/// rendered), including POIs not present in Travel Archive's database. Unlike a
/// hand-built bounding polygon, the distance expression also behaves correctly
/// across the antimeridian.
List<Object> travelMapPoiSourceDistanceFilter({
  required double latitude,
  required double longitude,
  double radiusMeters = travelMapPoiSourceQueryRadiusMeters,
}) {
  final safeLatitude = latitude.clamp(-90.0, 90.0).toDouble();
  final wrappedLongitude =
      ((longitude + 180.0) % 360.0 + 360.0) % 360.0 - 180.0;
  final safeRadius = radiusMeters.isFinite && radiusMeters > 0
      ? radiusMeters
      : travelMapPoiSourceQueryRadiusMeters;
  final point = <String, Object>{
    'type': 'Point',
    'coordinates': <double>[wrappedLongitude, safeLatitude],
  };
  return <Object>[
    '<=',
    <Object>['distance', point],
    safeRadius,
  ];
}

List<TravelMapPoiSuggestion> travelMapPoiSuggestionsFromFeatures(
  Iterable features, {
  required double latitude,
  required double longitude,
  String? languageCode,
  int limit = 3,
}) {
  final results = <TravelMapPoiSuggestion>[];
  final seen = <String>{};
  for (final rawFeature in features) {
    if (rawFeature is! Map) continue;
    final properties = rawFeature['properties'];
    final geometry = rawFeature['geometry'];
    if (properties is! Map || geometry is! Map) continue;
    final coordinates = geometry['coordinates'];
    if (coordinates is! List || coordinates.length < 2) continue;
    final featureLongitude = _asDouble(coordinates[0]);
    final featureLatitude = _asDouble(coordinates[1]);
    if (featureLatitude == null ||
        featureLongitude == null ||
        !featureLatitude.isFinite ||
        !featureLongitude.isFinite ||
        featureLatitude.abs() > 90 ||
        featureLongitude.abs() > 180) {
      continue;
    }
    final title = travelMapFeatureTitle(properties, languageCode: languageCode);
    if (title == null) continue;
    final distance = _distanceMeters(
      latitude,
      longitude,
      featureLatitude,
      featureLongitude,
    );
    // Source queries contain loaded tiles, not only the pressed pixel.
    if (distance > 220) continue;
    final dedupeKey =
        '${title.toLowerCase()}@${featureLatitude.toStringAsFixed(4)},${featureLongitude.toStringAsFixed(4)}';
    if (!seen.add(dedupeKey)) continue;
    results.add(
      TravelMapPoiSuggestion(
        title: title,
        type: OpenMapTilesPoiCategoryMapper.fromProperties(properties),
        latitude: featureLatitude,
        longitude: featureLongitude,
        distanceMeters: distance,
        osmIdentity: OpenFreeMapFeatureIdCodec.decodeFeatureId(
          rawFeature['id'],
        ),
      ),
    );
  }
  results.sort((left, right) {
    final distance = left.distanceMeters.compareTo(right.distanceMeters);
    return distance != 0 ? distance : left.title.compareTo(right.title);
  });
  return List<TravelMapPoiSuggestion>.unmodifiable(results.take(limit));
}

/// Removes map-engine candidates that already exist in Travel Archive.
///
/// Tile identities are useful when available but optional. A strict local
/// name/coordinate match covers tiles and historic DB rows without a stable
/// OSM identity, while deliberately avoiding the broad 200 m/prefix duplicate
/// policy used by ingestion.
List<TravelMapPoiSuggestion> travelMapExcludeExistingPoiSuggestions(
  Iterable<TravelMapPoiSuggestion> suggestions,
  Iterable<TravelMapExistingPoi> existingPois, {
  int limit = 3,
}) {
  final existing = existingPois.toList(growable: false);
  final filtered = <TravelMapPoiSuggestion>[];
  for (final suggestion in suggestions) {
    final suggestionIdentity = suggestion.osmIdentity?.persistentOsmKey;
    final suggestionName = _normalizePoiMatchName(suggestion.title);
    final alreadyExists = existing.any((poi) {
      final existingIdentity = poi.osmIdentity?.persistentOsmKey;
      if (suggestionIdentity != null &&
          existingIdentity != null &&
          suggestionIdentity == existingIdentity) {
        return true;
      }
      final distance = _distanceMeters(
        suggestion.latitude,
        suggestion.longitude,
        poi.latitude,
        poi.longitude,
      );
      if (distance <= 12) return true;
      if (distance > 50 || suggestionName.isEmpty) return false;
      return poi.names.any(
        (name) => _normalizePoiMatchName(name) == suggestionName,
      );
    });
    if (!alreadyExists) filtered.add(suggestion);
    if (filtered.length == limit) break;
  }
  return List<TravelMapPoiSuggestion>.unmodifiable(filtered);
}

String _normalizePoiMatchName(String value) => value
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r"['’`]"), '')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

double? _asDouble(Object? value) => switch (value) {
  num() => value.toDouble(),
  String() => double.tryParse(value),
  _ => null,
};

String? travelMapFeatureTitle(Map properties, {String? languageCode}) =>
    MapNamePolicy.providerName(properties, languageCode);

double _distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  const earthRadiusMeters = 6371000.0;
  final dLat = (lat2 - lat1) * math.pi / 180;
  final dLon = (lon2 - lon1) * math.pi / 180;
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180) *
          math.cos(lat2 * math.pi / 180) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return earthRadiusMeters * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

const int travelPlaceMapMarkerCap = CityDisclosureScale.referenceSourceCap;

const int travelPlaceNativePoiSourceCap =
    CityDisclosureScale.referenceSourceCap;

const double mapTravelMapMinZoom = 6;

const double mapTravelMapMaxZoom = 18;

const double travelPlaceMapCityPitch = 55;

/// Detail-to-map entries should reveal the selected POI together with enough
/// surrounding streets to preserve orientation. This intentionally ignores a
/// previously cached City camera that may be at either geographic extreme.
const double travelPlaceMapPoiDeepLinkFocusZoom = 16.2;

const double travelPlaceMapPoiSelectionMaxZoom = 16.4;

double travelPlaceMapPoiFocusZoom({
  required double currentZoom,
  double? preferredZoom,
}) {
  final preferred = preferredZoom;
  if (preferred != null && preferred.isFinite) {
    return preferred
        .clamp(mapTravelMapMinZoom, travelPlaceMapPoiSelectionMaxZoom)
        .toDouble();
  }
  if (currentZoom >= travelPlaceNativePoiLabelsVisibleFromZoom) {
    return currentZoom
        .clamp(mapTravelMapMinZoom, travelPlaceMapPoiSelectionMaxZoom)
        .toDouble();
  }
  return travelPlaceNativePoiLabelsVisibleFromZoom
      .clamp(mapTravelMapMinZoom, mapTravelMapMaxZoom)
      .toDouble();
}

const double travelPlaceMapFeatureHitRadius = 18;

const double travelPlaceMapNativeTapQueryRadius = 30;

const double travelPlaceMapNativeNearestTapRadius = 36;

const double travelPlaceMapNativeNearestHardCap = 48;

const double travelPlaceMapNativeNearestAmbiguousGap = 12;

const double travelPlaceMapNativeNearestAmbiguousRatio = 1.35;

const double travelPlaceNativePoiLabelsVisibleFromZoom =
    TravelPlacePoiLabelPolicy.entryHeroLabelMinZoom;

enum TravelPlaceMapRendererMode { nativeSemanticScene }

enum TravelMapSheetState { browseCollapsed, browseExpanded, poiPeek }

const TravelPlaceMapRendererMode travelPlaceMapRendererMode =
    TravelPlaceMapRendererMode.nativeSemanticScene;

/// Handle + summary/search row + their fixed vertical padding.
///
/// Keep the collapsed extent limited to this header. The old 112dp extent
/// left enough spare space for the first POI list row to peek into view.
const double travelPlacePoiSheetCollapsedContentHeight = 70;

const double travelPlacePoiSheetPeekContentHeight = 156;

const double travelPlacePoiSheetPreferredCollapsedSize = 0.08;

const double travelPlacePoiSheetExpandedSize = 0.65;

double travelPlacePoiSheetCollapsedSizeForViewportHeight(
  double viewportHeight,
) {
  if (!viewportHeight.isFinite || viewportHeight <= 0) {
    return travelPlacePoiSheetPreferredCollapsedSize;
  }
  return (travelPlacePoiSheetCollapsedContentHeight / viewportHeight)
      .clamp(
        travelPlacePoiSheetPreferredCollapsedSize,
        travelPlacePoiSheetExpandedSize,
      )
      .toDouble();
}

double travelPlacePoiSheetPeekContentHeightForTextScale(double textScale) {
  final normalizedScale = textScale.isFinite ? textScale : 1.0;
  final largeTextStack = normalizedScale >= 1.6 ? 64.0 : 0.0;
  final growth = (normalizedScale - 1.3).clamp(0.0, 1.0) * 120;
  return travelPlacePoiSheetPeekContentHeight + largeTextStack + growth;
}

double travelPlacePoiSheetPeekSizeForViewportHeight(
  double viewportHeight, {
  double textScale = 1,
}) {
  if (!viewportHeight.isFinite || viewportHeight <= 0) {
    return 0.20;
  }
  return (travelPlacePoiSheetPeekContentHeightForTextScale(textScale) /
          viewportHeight)
      .clamp(0.16, travelPlacePoiSheetExpandedSize)
      .toDouble();
}

TravelMapSheetState travelMapSheetState({
  required bool hasSelectedPoi,
  required double currentSize,
  required double minimumSize,
}) {
  final expanded = currentSize > minimumSize + 0.08;
  if (hasSelectedPoi) return TravelMapSheetState.poiPeek;
  return expanded
      ? TravelMapSheetState.browseExpanded
      : TravelMapSheetState.browseCollapsed;
}
