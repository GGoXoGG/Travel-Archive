/// Product-level display priority. Numeric values are stable style payload
/// inputs; layer order remains the authority across separate symbol layers.
enum MapCollisionClass {
  providerPoi,
  discovery,
  reference,
  landmark,
  personal,
  selected,
}

class MapCollisionDirective {
  final int rank;
  final bool textAllowOverlap;
  final bool textIgnorePlacement;
  final bool iconAllowOverlap;
  final bool iconIgnorePlacement;

  const MapCollisionDirective({
    required this.rank,
    required this.textAllowOverlap,
    required this.textIgnorePlacement,
    required this.iconAllowOverlap,
    required this.iconIgnorePlacement,
  });
}

abstract final class MapCollisionPolicy {
  /// A mixed semantic-glyph layer contains reference/personal/selected rows;
  /// per-feature sort rank decides priority while icons remain visible and
  /// continue reserving placement space for optional labels.
  static const bool semanticGlyphIconAllowOverlap = true;
  static const bool semanticGlyphIconIgnorePlacement = false;
  static const bool clusterCountTextAllowOverlap = true;
  static const bool clusterCountTextIgnorePlacement = true;
  static const bool discoveryTextAllowOverlap = false;
  static const bool discoveryTextIgnorePlacement = false;
  static const bool selectedTextAllowOverlap = true;
  static const bool selectedTextIgnorePlacement = true;
  static const bool selectedIconAllowOverlap = true;
  static const bool selectedIconIgnorePlacement = true;

  /// Selected companion labels stay visible but still reserve placement space
  /// for the selected-content lane below the marker.
  static const bool selectedCompanionTextAllowOverlap = true;
  static const bool selectedCompanionTextIgnorePlacement = false;
  static const providerPoi = MapCollisionDirective(
    rank: 0,
    textAllowOverlap: false,
    textIgnorePlacement: false,
    iconAllowOverlap: false,
    iconIgnorePlacement: false,
  );
  static const discovery = MapCollisionDirective(
    rank: 100,
    textAllowOverlap: false,
    textIgnorePlacement: false,
    iconAllowOverlap: false,
    iconIgnorePlacement: false,
  );
  static const reference = MapCollisionDirective(
    rank: 300,
    textAllowOverlap: false,
    textIgnorePlacement: false,
    iconAllowOverlap: false,
    iconIgnorePlacement: false,
  );
  static const landmark = MapCollisionDirective(
    rank: 500,
    textAllowOverlap: false,
    textIgnorePlacement: false,
    iconAllowOverlap: false,
    iconIgnorePlacement: false,
  );
  static const personal = MapCollisionDirective(
    rank: 800,
    textAllowOverlap: false,
    textIgnorePlacement: false,
    iconAllowOverlap: true,
    iconIgnorePlacement: false,
  );
  static const selected = MapCollisionDirective(
    rank: 1000,
    textAllowOverlap: true,
    textIgnorePlacement: true,
    iconAllowOverlap: true,
    iconIgnorePlacement: true,
  );

  static MapCollisionDirective directiveFor(MapCollisionClass value) =>
      switch (value) {
        MapCollisionClass.providerPoi => providerPoi,
        MapCollisionClass.discovery => discovery,
        MapCollisionClass.reference => reference,
        MapCollisionClass.landmark => landmark,
        MapCollisionClass.personal => personal,
        MapCollisionClass.selected => selected,
      };

  /// City layer installation order is low-to-high priority. MapLibre places
  /// later symbol layers above earlier layers, making personal/selected
  /// ownership explicit instead of relying on cross-layer sort keys.
  static const cityLayerClassOrder = <MapCollisionClass>[
    MapCollisionClass.reference,
    MapCollisionClass.personal,
    MapCollisionClass.selected,
  ];
}
