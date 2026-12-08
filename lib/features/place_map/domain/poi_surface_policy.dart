import '../../../core/database/app_database.dart';
import '../../../core/poi/poi_category_catalog.dart';
import '../../../core/services/localized_content_service.dart';
import 'poi_display.dart';

class PlaceMapFilterState {
  final String? category;
  final String searchQuery;

  const PlaceMapFilterState({this.category, this.searchQuery = ''});

  bool get hasCategory => category != null && category!.trim().isNotEmpty;
  bool get hasSearch => searchQuery.trim().isNotEmpty;
  bool get isActive => hasCategory || hasSearch;
}

class PlaceMapDensityPolicy {
  final int densityTier;
  final int visibleLimit;
  final bool bypassedByFilter;

  const PlaceMapDensityPolicy({
    required this.densityTier,
    required this.visibleLimit,
    required this.bypassedByFilter,
  });
}

class PoiSurfacePolicy {
  const PoiSurfacePolicy();

  int visibleLimitForDensityTier(int densityTier) {
    // Source membership is no longer a disclosure mechanism. MapLibre gets
    // every eligible point (under the renderer safety ceiling) so selecting a
    // POI can never add/remove a normal marker. Label placement is handled by
    // the single City disclosure policy and MapLibre collision rules.
    return 500;
  }

  PlaceMapDensityPolicy densityPolicy({
    required int densityTier,
    required PlaceMapFilterState filter,
  }) {
    return PlaceMapDensityPolicy(
      densityTier: densityTier,
      visibleLimit: visibleLimitForDensityTier(densityTier),
      bypassedByFilter: filter.isActive,
    );
  }

  List<PoiDisplay> surfacePois({
    required TravelDestination place,
    required Iterable<PoiDisplay> pois,
    Set<String>? prequalifiedReferenceIds,
  }) {
    // City Map and City Detail intentionally expose the complete destination
    // POI set. Marker/label density is a renderer concern and must never alter
    // category counts or make a POI disappear from one of the two surfaces.
    return List<PoiDisplay>.unmodifiable(pois);
  }

  List<PoiDisplay> applyFilter({
    required Iterable<PoiDisplay> pois,
    required PlaceMapFilterState filter,
    required LocalizedContentService localizedContent,
  }) {
    var result = pois;
    final category = filter.category?.trim();
    if (category != null && category.isNotEmpty) {
      result = result.where(
        (poi) => PoiCategoryCatalog.matches(poi.type, category),
      );
    }

    final query = filter.searchQuery.trim();
    if (query.isNotEmpty) {
      result = result.where(
        (poi) => localizedContent.matchesQuery(
          query,
          primary: poi.displayName,
          alternates: [poi.canonicalName],
        ),
      );
    }

    return result.toList(growable: false);
  }

  List<PoiDisplay> applyDensity(
    List<PoiDisplay> pois,
    PlaceMapDensityPolicy densityPolicy,
  ) {
    return List<PoiDisplay>.unmodifiable(pois);
  }
}
