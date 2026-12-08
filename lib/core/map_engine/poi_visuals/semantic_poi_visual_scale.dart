/// Shared native marker sizing. These values describe visual grammar only;
/// semantic admission and collision remain surface-owned.
abstract final class SemanticPoiVisualScale {
  // Dedicated City sprites have a 24 logical-pixel badge at scale 1.
  static const double cityDiscoveryOverviewGlyph = 15 / 24;
  static const double cityDiscoveryNeighborhoodGlyph = 16 / 24;
  static const double cityDiscoveryDetailGlyph = 18 / 24;
  static const double cityDiscoveryHighZoomGlyph = 20 / 24;
  static const double cityNeighborhoodGlyph = 1.10;
  static const double cityDetailGlyph = 1.35;
  static const double cityHighZoomGlyph = 1.50;
  // The full category sprite is used at this compact scale, then grows
  // continuously into the neighborhood glyph. This keeps early City POIs
  // category-coloured instead of swapping a neutral dot for an icon.
  static const double cityMicrodot = 0.52;
  static const double selectedGlyphScale = 1.35;

  // MapLibre decodes runtime PNGs at native display density on mobile. The
  // Country medallion therefore needs its own compensated base scale instead
  // of reusing the 1x legacy destination dot scale.
  static const double countryDestinationGlyph = 2.25;
  static const double countrySelectedDestinationGlyph =
      countryDestinationGlyph * selectedGlyphScale;

  static const double nearbyPointRadiusLow = 7.0;
  static const double nearbyPointRadiusHigh = 9.0;
  // Nearby's legacy sprite has a 40px badge. The caller compensates display
  // density so its visible diameter matches City's 15–20 logical pixels.
  static const double nearbyGlyphLow = 15 / 40;
  static const double nearbyGlyphHigh = 20 / 40;
  static const double nearbySelectedGlyphScale = selectedGlyphScale;
}

abstract final class NearbyMapVisualScale {
  /// MapLibre Native treats GeoJSON clusterMaxZoom as an integer boundary.
  /// Clusters therefore exist through z9 and are expanded to points at z10.
  static const double clusterMaxZoom = 9.0;
  static const double clusterRadius = 60.0;
}
