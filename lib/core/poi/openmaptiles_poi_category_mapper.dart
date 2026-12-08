import 'poi_category_catalog.dart';

/// Converts OpenMapTiles POI `class`/`subclass` values into Travel Archive's
/// product-owned POI taxonomy.
///
/// OpenMapTiles intentionally keeps `subclass` close to the original OSM tag
/// and groups selected values into a broader `class`. Both fields therefore
/// participate in classification. More specific product categories have a
/// higher priority than broad source groups (for example, a `viewpoint`
/// remains a viewpoint even when its general class is `attraction`).
abstract final class OpenMapTilesPoiCategoryMapper {
  static String fromProperties(Map properties) => fromValues(
    poiClass: properties['class'],
    subclass: properties['subclass'],
    kind: properties['kind'],
  );

  static String fromValues({Object? poiClass, Object? subclass, Object? kind}) {
    final keys = <String>{
      ..._keysFrom(poiClass),
      ..._keysFrom(subclass),
      ..._keysFrom(kind),
    };
    if (keys.isEmpty) return PoiCategoryCatalog.other;

    String result = PoiCategoryCatalog.other;
    var bestPriority = -1;
    for (final key in keys) {
      final category = _categoryBySourceKey[key];
      if (category == null) continue;
      final priority = _categoryPriority[category] ?? 0;
      if (priority > bestPriority) {
        result = category;
        bestPriority = priority;
      }
    }
    return result;
  }

  static Iterable<String> _keysFrom(Object? value) sync* {
    if (value == null) return;
    final text = value.toString().trim().toLowerCase();
    if (text.isEmpty) return;

    // `kind` is used by a few compatible sources and may be a CSV/list-like
    // value. `class` and `subclass` are normally single values, but accepting
    // the same delimiters makes this boundary resilient without fuzzy matches.
    for (final part in text.split(RegExp(r'[,;|]'))) {
      final normalized = part
          .trim()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      if (normalized.isNotEmpty) yield normalized;
    }
  }

  // Priority resolves meaningful overlaps in source tags. A UNESCO church is
  // heritage, castle ruins remain a castle, and prepared-food subclasses win
  // over the broad `shop` group.
  static const _categoryPriority = <String, int>{
    PoiCategoryCatalog.heritageSite: 180,
    PoiCategoryCatalog.castle: 170,
    PoiCategoryCatalog.museum: 160,
    PoiCategoryCatalog.theatre: 150,
    PoiCategoryCatalog.artsCulture: 140,
    PoiCategoryCatalog.viewpoint: 130,
    PoiCategoryCatalog.religious: 120,
    PoiCategoryCatalog.archaeologicalSite: 110,
    PoiCategoryCatalog.monument: 100,
    PoiCategoryCatalog.historicSite: 90,
    PoiCategoryCatalog.publicSquare: 80,
    PoiCategoryCatalog.park: 70,
    PoiCategoryCatalog.naturalSite: 60,
    PoiCategoryCatalog.food: 50,
    PoiCategoryCatalog.market: 40,
    PoiCategoryCatalog.activity: 30,
    PoiCategoryCatalog.landmark: 20,
    PoiCategoryCatalog.other: 0,
  };

  /// OpenMapTiles general classes plus the OSM-derived subclasses relevant to
  /// the product taxonomy. Unlisted infrastructure/service POIs deliberately
  /// fall through to `other` because the product has no matching category.
  static const _categoryBySourceKey = <String, String>{
    // Product keys and import aliases.
    'historic_site': PoiCategoryCatalog.historicSite,
    'archaeological_site': PoiCategoryCatalog.archaeologicalSite,
    'archaeological': PoiCategoryCatalog.archaeologicalSite,
    'monument': PoiCategoryCatalog.monument,
    'castle': PoiCategoryCatalog.castle,
    'heritage_site': PoiCategoryCatalog.heritageSite,
    'world_heritage': PoiCategoryCatalog.heritageSite,
    'museum': PoiCategoryCatalog.museum,
    'arts_culture': PoiCategoryCatalog.artsCulture,
    'theatre': PoiCategoryCatalog.theatre,
    'theater': PoiCategoryCatalog.theatre,
    'religious': PoiCategoryCatalog.religious,
    'natural_site': PoiCategoryCatalog.naturalSite,
    'nature': PoiCategoryCatalog.naturalSite,
    'park': PoiCategoryCatalog.park,
    'viewpoint': PoiCategoryCatalog.viewpoint,
    'public_square': PoiCategoryCatalog.publicSquare,
    'square': PoiCategoryCatalog.publicSquare,
    'market': PoiCategoryCatalog.market,
    'food': PoiCategoryCatalog.food,
    'activity': PoiCategoryCatalog.activity,
    'landmark': PoiCategoryCatalog.landmark,

    // Heritage, historic structures and archaeology.
    'unesco': PoiCategoryCatalog.heritageSite,
    'heritage': PoiCategoryCatalog.heritageSite,
    'protected_monument': PoiCategoryCatalog.heritageSite,
    'fortress': PoiCategoryCatalog.castle,
    'citadel': PoiCategoryCatalog.castle,
    'palace': PoiCategoryCatalog.castle,
    'fortification': PoiCategoryCatalog.castle,
    'manor': PoiCategoryCatalog.castle,
    'ruins': PoiCategoryCatalog.archaeologicalSite,
    'tumulus': PoiCategoryCatalog.archaeologicalSite,
    'megalith': PoiCategoryCatalog.archaeologicalSite,
    'stone': PoiCategoryCatalog.archaeologicalSite,
    'historic': PoiCategoryCatalog.historicSite,
    'battlefield': PoiCategoryCatalog.historicSite,
    'city_gate': PoiCategoryCatalog.historicSite,
    'fort': PoiCategoryCatalog.historicSite,
    'bunker': PoiCategoryCatalog.historicSite,
    'aqueduct': PoiCategoryCatalog.historicSite,
    'roman_road': PoiCategoryCatalog.historicSite,
    'boundary_stone': PoiCategoryCatalog.historicSite,
    'milestone': PoiCategoryCatalog.historicSite,
    'wayside_cross': PoiCategoryCatalog.historicSite,
    'wayside_shrine': PoiCategoryCatalog.historicSite,
    'wreck': PoiCategoryCatalog.historicSite,
    'memorial': PoiCategoryCatalog.monument,
    'statue': PoiCategoryCatalog.monument,
    'bust': PoiCategoryCatalog.monument,
    'obelisk': PoiCategoryCatalog.monument,
    'plaque': PoiCategoryCatalog.monument,
    'stele': PoiCategoryCatalog.monument,

    // Museums, culture and performance.
    'art_gallery': PoiCategoryCatalog.artsCulture,
    'gallery': PoiCategoryCatalog.artsCulture,
    'art': PoiCategoryCatalog.artsCulture,
    'artwork': PoiCategoryCatalog.artsCulture,
    'arts_centre': PoiCategoryCatalog.artsCulture,
    'cultural_centre': PoiCategoryCatalog.artsCulture,
    'community_centre': PoiCategoryCatalog.artsCulture,
    'library': PoiCategoryCatalog.artsCulture,
    'music': PoiCategoryCatalog.artsCulture,
    'musical_instrument': PoiCategoryCatalog.artsCulture,
    'cinema': PoiCategoryCatalog.artsCulture,
    'opera': PoiCategoryCatalog.theatre,
    'opera_house': PoiCategoryCatalog.theatre,
    'concert_hall': PoiCategoryCatalog.theatre,

    // Places of worship and religion-derived subclasses.
    'religion': PoiCategoryCatalog.religious,
    'place_of_worship': PoiCategoryCatalog.religious,
    'church': PoiCategoryCatalog.religious,
    'cathedral': PoiCategoryCatalog.religious,
    'chapel': PoiCategoryCatalog.religious,
    'mosque': PoiCategoryCatalog.religious,
    'synagogue': PoiCategoryCatalog.religious,
    'temple': PoiCategoryCatalog.religious,
    'shrine': PoiCategoryCatalog.religious,
    'monastery': PoiCategoryCatalog.religious,
    'convent': PoiCategoryCatalog.religious,
    'basilica': PoiCategoryCatalog.religious,
    'pagoda': PoiCategoryCatalog.religious,
    'cemetery': PoiCategoryCatalog.religious,
    'grave_yard': PoiCategoryCatalog.religious,
    'christian': PoiCategoryCatalog.religious,
    'muslim': PoiCategoryCatalog.religious,
    'jewish': PoiCategoryCatalog.religious,
    'buddhist': PoiCategoryCatalog.religious,
    'hindu': PoiCategoryCatalog.religious,
    'shinto': PoiCategoryCatalog.religious,
    'sikh': PoiCategoryCatalog.religious,
    'taoist': PoiCategoryCatalog.religious,
    'jain': PoiCategoryCatalog.religious,
    'bahai': PoiCategoryCatalog.religious,

    // Nature, parks and viewpoints.
    'observation_tower': PoiCategoryCatalog.viewpoint,
    'lookout': PoiCategoryCatalog.viewpoint,
    'bird_hide': PoiCategoryCatalog.viewpoint,
    'park_entrance': PoiCategoryCatalog.park,
    'garden': PoiCategoryCatalog.park,
    'dog_park': PoiCategoryCatalog.park,
    'picnic_site': PoiCategoryCatalog.park,
    'recreation_ground': PoiCategoryCatalog.park,
    'nature_reserve': PoiCategoryCatalog.naturalSite,
    'protected_area': PoiCategoryCatalog.naturalSite,
    'beach': PoiCategoryCatalog.naturalSite,
    'peak': PoiCategoryCatalog.naturalSite,
    'volcano': PoiCategoryCatalog.naturalSite,
    'cave_entrance': PoiCategoryCatalog.naturalSite,
    'waterfall': PoiCategoryCatalog.naturalSite,
    'spring': PoiCategoryCatalog.naturalSite,
    'hot_spring': PoiCategoryCatalog.naturalSite,
    'cliff': PoiCategoryCatalog.naturalSite,
    'rock': PoiCategoryCatalog.naturalSite,
    'wetland': PoiCategoryCatalog.naturalSite,
    'wood': PoiCategoryCatalog.naturalSite,
    'forest': PoiCategoryCatalog.naturalSite,
    'glacier': PoiCategoryCatalog.naturalSite,
    'bay': PoiCategoryCatalog.naturalSite,
    'reef': PoiCategoryCatalog.naturalSite,
    'zoo': PoiCategoryCatalog.naturalSite,
    'aquarium': PoiCategoryCatalog.naturalSite,
    'wildlife_park': PoiCategoryCatalog.naturalSite,

    // Civic spaces and recognizable structures.
    'plaza': PoiCategoryCatalog.publicSquare,
    'fountain': PoiCategoryCatalog.publicSquare,
    'town_hall': PoiCategoryCatalog.landmark,
    'public_building': PoiCategoryCatalog.landmark,
    'courthouse': PoiCategoryCatalog.landmark,
    'government': PoiCategoryCatalog.landmark,
    'tower': PoiCategoryCatalog.landmark,
    'lighthouse': PoiCategoryCatalog.landmark,
    'windmill': PoiCategoryCatalog.landmark,
    'watermill': PoiCategoryCatalog.landmark,
    'bridge': PoiCategoryCatalog.landmark,
    'clock': PoiCategoryCatalog.landmark,
    'harbor': PoiCategoryCatalog.landmark,
    'harbour': PoiCategoryCatalog.landmark,
    'marina': PoiCategoryCatalog.landmark,
    'attraction': PoiCategoryCatalog.landmark,

    // Retail and markets. OpenMapTiles uses these as general classes for a
    // large number of OSM shop subclasses.
    'shop': PoiCategoryCatalog.market,
    'grocery': PoiCategoryCatalog.market,
    'marketplace': PoiCategoryCatalog.market,
    'mall': PoiCategoryCatalog.market,
    'department_store': PoiCategoryCatalog.market,
    'supermarket': PoiCategoryCatalog.market,
    'convenience': PoiCategoryCatalog.market,
    'clothing_store': PoiCategoryCatalog.market,
    'clothes': PoiCategoryCatalog.market,
    'alcohol_shop': PoiCategoryCatalog.market,
    'beverages': PoiCategoryCatalog.market,
    'laundry': PoiCategoryCatalog.market,

    // Prepared food and drink.
    'fast_food': PoiCategoryCatalog.food,
    'food_court': PoiCategoryCatalog.food,
    'restaurant': PoiCategoryCatalog.food,
    'cafe': PoiCategoryCatalog.food,
    'ice_cream': PoiCategoryCatalog.food,
    'bar': PoiCategoryCatalog.food,
    'pub': PoiCategoryCatalog.food,
    'biergarten': PoiCategoryCatalog.food,
    'beer': PoiCategoryCatalog.food,
    'bakery': PoiCategoryCatalog.food,
    'deli': PoiCategoryCatalog.food,
    'delicatessen': PoiCategoryCatalog.food,
    'confectionery': PoiCategoryCatalog.food,
    'chocolate': PoiCategoryCatalog.food,
    'coffee': PoiCategoryCatalog.food,

    // Sport, recreation and visitor activities.
    'stadium': PoiCategoryCatalog.activity,
    'golf': PoiCategoryCatalog.activity,
    'swimming': PoiCategoryCatalog.activity,
    'sports_centre': PoiCategoryCatalog.activity,
    'fitness_centre': PoiCategoryCatalog.activity,
    'pitch': PoiCategoryCatalog.activity,
    'track': PoiCategoryCatalog.activity,
    'ice_rink': PoiCategoryCatalog.activity,
    'water_park': PoiCategoryCatalog.activity,
    'theme_park': PoiCategoryCatalog.activity,
    'amusement_arcade': PoiCategoryCatalog.activity,
    'bowling_alley': PoiCategoryCatalog.activity,
    'casino': PoiCategoryCatalog.activity,
    'nightclub': PoiCategoryCatalog.activity,
    'playground': PoiCategoryCatalog.activity,
    'campsite': PoiCategoryCatalog.activity,
    'caravan_site': PoiCategoryCatalog.activity,
    'soccer': PoiCategoryCatalog.activity,
    'football': PoiCategoryCatalog.activity,
    'basketball': PoiCategoryCatalog.activity,
    'baseball': PoiCategoryCatalog.activity,
    'tennis': PoiCategoryCatalog.activity,
    'volleyball': PoiCategoryCatalog.activity,
    'athletics': PoiCategoryCatalog.activity,
    'equestrian': PoiCategoryCatalog.activity,
    'climbing': PoiCategoryCatalog.activity,
    'skiing': PoiCategoryCatalog.activity,
  };
}
