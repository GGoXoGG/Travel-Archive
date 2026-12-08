import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/poi/poi_category_catalog.dart';

void main() {
  test('final POI taxonomy has 18 unique stable keys and icons', () {
    expect(PoiCategoryCatalog.orderedKeys, hasLength(18));
    expect(PoiCategoryCatalog.keySet, hasLength(18));

    final icons = PoiCategoryCatalog.orderedKeys
        .map(PoiCategoryCatalog.iconFor)
        .map((icon) => (icon.codePoint, icon.fontFamily))
        .toSet();
    expect(icons, hasLength(18));
  });

  test('legacy boundary aliases normalize into the final taxonomy', () {
    const expected = <String, String>{
      'general': 'other',
      'archaeological': 'archaeological_site',
      'nature': 'natural_site',
      'square': 'public_square',
      'world_heritage': 'heritage_site',
      'art_gallery': 'arts_culture',
      'stadium': 'activity',
    };

    expected.forEach((source, finalKey) {
      expect(PoiCategoryCatalog.canonicalize(source), finalKey);
    });
  });

  test('present categories combine raw values before sorting by count', () {
    final categories = PoiCategoryCatalog.presentKeysByCount(const [
      'museum',
      'museum',
      'general',
      '',
      'unknown_source_category',
    ]);

    expect(categories, ['other', 'museum']);
    expect(PoiCategoryCatalog.matches('general', 'other'), isTrue);
    expect(PoiCategoryCatalog.matches('', 'other'), isTrue);
    expect(
      PoiCategoryCatalog.matches('unknown_source_category', 'other'),
      isTrue,
    );
  });

  test('other follows its actual count instead of a fixed position', () {
    expect(
      PoiCategoryCatalog.presentKeysByCount(const [
        'general',
        'museum',
        'museum',
        'museum',
      ]),
      ['museum', 'other'],
    );
  });
}
