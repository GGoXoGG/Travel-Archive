// Data models for the share-map export composer.

/// Travel stats used in the export.
class ShareMapStats {
  final int countriesVisited;
  final int destinationsVisited;
  final int placesVisited;
  final int totalCountries;

  const ShareMapStats({
    required this.countriesVisited,
    required this.destinationsVisited,
    required this.placesVisited,
    required this.totalCountries,
  });

  double get worldExploredFraction =>
      totalCountries == 0 ? 0 : countriesVisited / totalCountries;

  String get worldExploredPercent =>
      '${(worldExploredFraction * 100).toStringAsFixed(1)}%';
}

/// Layer visibility toggles (map coloring).
class ShareMapLayers {
  final bool showVisited;
  final bool showPlanned;
  final bool showWishlist;

  const ShareMapLayers({
    this.showVisited = true,
    this.showPlanned = true,
    this.showWishlist = true,
  });

  ShareMapLayers copyWith({
    bool? showVisited,
    bool? showPlanned,
    bool? showWishlist,
  }) {
    return ShareMapLayers(
      showVisited: showVisited ?? this.showVisited,
      showPlanned: showPlanned ?? this.showPlanned,
      showWishlist: showWishlist ?? this.showWishlist,
    );
  }
}

/// Per-stat visibility toggles for the export.
class ShareMapStatToggles {
  final bool showCountries;
  final bool showDestinations;
  final bool showPlaces;
  final bool showExplored;

  const ShareMapStatToggles({
    this.showCountries = true,
    this.showDestinations = true,
    this.showPlaces = true,
    this.showExplored = true,
  });

  ShareMapStatToggles copyWith({
    bool? showCountries,
    bool? showDestinations,
    bool? showPlaces,
    bool? showExplored,
  }) {
    return ShareMapStatToggles(
      showCountries: showCountries ?? this.showCountries,
      showDestinations: showDestinations ?? this.showDestinations,
      showPlaces: showPlaces ?? this.showPlaces,
      showExplored: showExplored ?? this.showExplored,
    );
  }

  /// How many stats are currently visible.
  int get activeCount =>
      (showCountries ? 1 : 0) +
      (showDestinations ? 1 : 0) +
      (showPlaces ? 1 : 0) +
      (showExplored ? 1 : 0);

  bool get hasAny => activeCount > 0;
}
