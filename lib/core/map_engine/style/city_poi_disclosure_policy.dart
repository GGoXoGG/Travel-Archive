import 'city_disclosure_scale.dart';

enum CityPoiSemanticClass { hero, curated, discovery }

enum CityPoiUserState { normal, wishlist, planned, visited, userCreated }

enum CityPoiMarkerPhase { overview, mid, near, detail }

/// Central semantic policy for City POI candidacy and collision ordering.
///
/// It deliberately knows nothing about viewport size or City row count.
/// MapLibre owns physical screen-space admission after this policy establishes
/// stable semantic candidates and ordering.
abstract final class CityPoiDisclosurePolicy {
  static CityPoiMarkerPhase markerPhaseForZoom(double zoom) {
    if (zoom < CityDisclosureScale.curatedMicrodotMinZoom) {
      return CityPoiMarkerPhase.overview;
    }
    if (zoom < CityDisclosureScale.neighborhoodMinZoom) {
      return CityPoiMarkerPhase.mid;
    }
    if (zoom < CityDisclosureScale.detailMinZoom) {
      return CityPoiMarkerPhase.near;
    }
    return CityPoiMarkerPhase.detail;
  }

  static bool isMarkerEligible({
    required CityPoiSemanticClass semanticClass,
    required double zoom,
  }) {
    // All unclustered places can compete for space, including isolated
    // low-ranked district POIs. Aggregate membership belongs to MapLibre.
    return zoom.isFinite && zoom >= CityDisclosureScale.overviewSignalMinZoom;
  }

  static CityPoiSemanticClass editorialClassForRank(int editorialRank) {
    if (editorialRank < CityDisclosureScale.landmarkLabelRankLimit) {
      return CityPoiSemanticClass.hero;
    }
    if (editorialRank < CityDisclosureScale.curatedLabelRankLimit) {
      return CityPoiSemanticClass.curated;
    }
    return CityPoiSemanticClass.discovery;
  }

  static CityPoiSemanticClass effectiveClass({
    required CityPoiSemanticClass editorialClass,
    CityPoiUserState userState = CityPoiUserState.normal,
    bool filterMatch = false,
  }) {
    if (filterMatch || userState == CityPoiUserState.userCreated) {
      return CityPoiSemanticClass.hero;
    }
    // Personal state changes collision priority only. It must never rewrite
    // the immutable editorial class (for example discovery -> hero).
    return editorialClass;
  }

  static int effectivePriority({
    int? editorialRank,
    @Deprecated('Use editorialRank') int? sourceIndex,
    required CityPoiSemanticClass editorialClass,
    CityPoiUserState userState = CityPoiUserState.normal,
    bool filterMatch = false,
    bool selected = false,
  }) {
    final stableEditorialRank = editorialRank ?? sourceIndex ?? 9999;
    if (selected) {
      return 2000000 + _editorialPriority(stableEditorialRank, editorialClass);
    }
    return _editorialPriority(stableEditorialRank, editorialClass) +
        (filterMatch ? 300000 : 0) +
        switch (userState) {
          CityPoiUserState.userCreated => 70000,
          CityPoiUserState.visited => 12000,
          CityPoiUserState.planned => 7000,
          CityPoiUserState.wishlist => 5000,
          CityPoiUserState.normal => 0,
        };
  }

  static double labelMinZoom(CityPoiSemanticClass semanticClass) =>
      switch (semanticClass) {
        CityPoiSemanticClass.hero => CityDisclosureScale.districtMinZoom,
        CityPoiSemanticClass.curated => CityDisclosureScale.curatedLabelMinZoom,
        CityPoiSemanticClass.discovery =>
          CityDisclosureScale.discoveryLabelMinZoom,
      };

  static double microdotMinZoom(CityPoiSemanticClass semanticClass) =>
      switch (semanticClass) {
        CityPoiSemanticClass.hero => CityDisclosureScale.heroMicrodotMinZoom,
        CityPoiSemanticClass.curated =>
          CityDisclosureScale.curatedMicrodotMinZoom,
        CityPoiSemanticClass.discovery =>
          CityDisclosureScale.discoveryMicrodotMinZoom,
      };

  static int _editorialPriority(
    int editorialRank,
    CityPoiSemanticClass semanticClass,
  ) =>
      (semanticClass == CityPoiSemanticClass.hero
          ? 120000
          : semanticClass == CityPoiSemanticClass.curated
          ? 80000
          : 40000) +
      (10000 - editorialRank.clamp(0, 9999));
}

extension CityPoiSemanticClassStyleValue on CityPoiSemanticClass {
  String get styleValue => name;
}
