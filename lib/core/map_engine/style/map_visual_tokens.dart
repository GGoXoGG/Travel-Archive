import '../../poi/poi_category_catalog.dart';

/// MapLibre expressions shared by the country, city, and nearby maps.
///
/// These tokens keep markers and clusters consistent across those maps.
/// Flutter widget colors come from the application theme.
enum MapPoiCategoryColorFamily {
  neutral,
  history,
  culture,
  religious,
  nature,
  activity,
}

abstract final class MapVisualTokens {
  static const ink = '#17332E';
  static const inkSoft = '#33534D';
  static const paper = '#FFFDF8';
  static const paperHalo = '#FFFDF8';
  static const memory = '#C56A3D';
  static const visited = '#24745C';
  static const planned = '#3867A8';
  static const saved = '#7A5C9E';
  // Reserved exclusively for user-created POIs; it must not overlap a
  // category, visit state or selection tone.
  static const userPlace = '#D05C78';
  static const discovery = '#2D8278';
  static const statusVisitedRing = '#4AA878';
  static const statusPlannedRing = '#55A7E0';
  static const statusWishlistRing = '#DFA13A';
  static const statusUserCreatedRing = '#D05C78';
  static const contextualEnclaveCountry = '#24745C';
  static const contextualNeighborCountry = '#123A31';
  static const selection = '#D89135';
  // Nearby POI categories intentionally share six semantic tones. Every
  // category has its own icon; related categories share colour so labels and
  // markers remain calm and scannable.
  static const categoryNeutral = '#70655B';
  static const categoryHistory = '#C98F45';
  static const categoryCulture = '#245F9A';
  static const categoryReligious = '#7A5C9E';
  static const categoryNature = '#287A52';
  static const categoryActivity = '#B7791F';
  static const cluster = '#1F5149';
  static const clusterInner = '#E9F2EC';
  static const location = '#2F7DDD';
  static const accuracy = '#2F7DDD';

  static const markerStroke = paper;
  static const label = ink;
  static const labelMuted = inkSoft;

  /// The deliberate, product-owned category grouping shared by Nearby's
  /// markers, cards and filters as well as the City place surfaces.
  static MapPoiCategoryColorFamily categoryFamilyFor(String type) {
    return switch (PoiCategoryCatalog.canonicalize(type)) {
      'historic_site' ||
      'archaeological_site' ||
      'monument' ||
      'castle' ||
      'heritage_site' => MapPoiCategoryColorFamily.history,
      'museum' ||
      'arts_culture' ||
      'theatre' => MapPoiCategoryColorFamily.culture,
      'religious' => MapPoiCategoryColorFamily.religious,
      'natural_site' ||
      'park' ||
      'viewpoint' => MapPoiCategoryColorFamily.nature,
      'market' || 'food' || 'activity' => MapPoiCategoryColorFamily.activity,
      'public_square' ||
      'landmark' ||
      'other' => MapPoiCategoryColorFamily.neutral,
      _ => MapPoiCategoryColorFamily.neutral,
    };
  }

  static String categoryColorFor(String type) {
    return switch (categoryFamilyFor(type)) {
      MapPoiCategoryColorFamily.neutral => categoryNeutral,
      MapPoiCategoryColorFamily.history => categoryHistory,
      MapPoiCategoryColorFamily.culture => categoryCulture,
      MapPoiCategoryColorFamily.religious => categoryReligious,
      MapPoiCategoryColorFamily.nature => categoryNature,
      MapPoiCategoryColorFamily.activity => categoryActivity,
    };
  }

  /// Opt-in overlay for inspecting native annotations. Debug builds still
  /// require this flag before drawing the overlay.
  static const debugOverlayEnabled = false;
}
