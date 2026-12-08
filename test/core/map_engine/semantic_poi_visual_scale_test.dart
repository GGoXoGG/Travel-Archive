import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';
import 'package:travel_archive/core/map_engine/poi_visuals/semantic_poi_visual_scale.dart';

void main() {
  test('City discovery badges grow gradually from 15 to at most 20 points', () {
    expect(
      [
        SemanticPoiVisualScale.cityDiscoveryOverviewGlyph * 24,
        SemanticPoiVisualScale.cityDiscoveryNeighborhoodGlyph * 24,
        SemanticPoiVisualScale.cityDiscoveryDetailGlyph * 24,
        SemanticPoiVisualScale.cityDiscoveryHighZoomGlyph * 24,
      ],
      [15, 16, 18, 20],
    );
  });
  test('City and Nearby share the same selected marker growth', () {
    expect(SemanticPoiVisualScale.cityMicrodot, 0.52);
    expect(SemanticPoiVisualScale.selectedGlyphScale, 1.35);
    expect(
      SemanticPoiVisualScale.nearbySelectedGlyphScale,
      SemanticPoiVisualScale.selectedGlyphScale,
    );

    expect(
      SemanticPoiVisualScale.cityNeighborhoodGlyph *
          SemanticPoiVisualScale.selectedGlyphScale,
      closeTo(1.485, 0.000001),
    );
    expect(
      SemanticPoiVisualScale.cityDetailGlyph *
          SemanticPoiVisualScale.selectedGlyphScale,
      closeTo(1.8225, 0.000001),
    );
    expect(
      SemanticPoiVisualScale.cityHighZoomGlyph *
          SemanticPoiVisualScale.selectedGlyphScale,
      closeTo(2.025, 0.000001),
    );
  });

  test('Country destination states resolve to stable marker sprites', () {
    expect(
      countryDestinationIconImageId('default'),
      'memorymap-country-destination-icon-default',
    );
    expect(
      countryDestinationIconImageId('visited'),
      'memorymap-country-destination-icon-visited',
    );
    expect(
      countryDestinationIconImageId('planned'),
      'memorymap-country-destination-icon-planned',
    );
    expect(
      countryDestinationIconImageId('wishlist'),
      'memorymap-country-destination-icon-wishlist',
    );
  });

  test('Contextual countries use dedicated globe marker sprites', () {
    expect(
      contextualCountryIconImageId('default'),
      'memorymap-contextual-country-icon-default',
    );
    expect(
      contextualCountryIconImageId('visited'),
      'memorymap-contextual-country-icon-visited',
    );
    expect(
      contextualCountryIconImageId('visited'),
      isNot(countryDestinationIconImageId('visited')),
    );
  });

  test('Country destination selection grows its compensated base by 35%', () {
    expect(SemanticPoiVisualScale.countryDestinationGlyph, 2.25);
    expect(
      SemanticPoiVisualScale.countrySelectedDestinationGlyph,
      closeTo(3.0375, 0.000001),
    );
    expect(
      SemanticPoiVisualScale.countrySelectedDestinationGlyph /
          SemanticPoiVisualScale.countryDestinationGlyph,
      SemanticPoiVisualScale.selectedGlyphScale,
    );
  });
}
