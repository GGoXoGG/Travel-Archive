import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/style/map_visual_tokens.dart';
import 'package:travel_archive/core/poi/poi_category_catalog.dart';

void main() {
  test(
    'all final categories belong to one of six semantic colour families',
    () {
      const expectedFamilies = <String, MapPoiCategoryColorFamily>{
        'historic_site': MapPoiCategoryColorFamily.history,
        'archaeological_site': MapPoiCategoryColorFamily.history,
        'monument': MapPoiCategoryColorFamily.history,
        'castle': MapPoiCategoryColorFamily.history,
        'heritage_site': MapPoiCategoryColorFamily.history,
        'museum': MapPoiCategoryColorFamily.culture,
        'arts_culture': MapPoiCategoryColorFamily.culture,
        'theatre': MapPoiCategoryColorFamily.culture,
        'religious': MapPoiCategoryColorFamily.religious,
        'natural_site': MapPoiCategoryColorFamily.nature,
        'park': MapPoiCategoryColorFamily.nature,
        'viewpoint': MapPoiCategoryColorFamily.nature,
        'public_square': MapPoiCategoryColorFamily.neutral,
        'landmark': MapPoiCategoryColorFamily.neutral,
        'market': MapPoiCategoryColorFamily.activity,
        'food': MapPoiCategoryColorFamily.activity,
        'activity': MapPoiCategoryColorFamily.activity,
        'other': MapPoiCategoryColorFamily.neutral,
      };

      expect(
        expectedFamilies.keys,
        orderedEquals(PoiCategoryCatalog.orderedKeys),
      );
      expectedFamilies.forEach((type, family) {
        expect(MapVisualTokens.categoryFamilyFor(type), family, reason: type);
      });
      expect(expectedFamilies.values.toSet(), hasLength(6));
    },
  );

  test('six families own six stable Nearby map tones', () {
    final colors = PoiCategoryCatalog.orderedKeys
        .map(MapVisualTokens.categoryColorFor)
        .toSet();

    expect(colors, {
      MapVisualTokens.categoryNeutral,
      MapVisualTokens.categoryHistory,
      MapVisualTokens.categoryCulture,
      MapVisualTokens.categoryReligious,
      MapVisualTokens.categoryNature,
      MapVisualTokens.categoryActivity,
    });
  });

  test('status rings stay distinct from colliding category families', () {
    expect(MapVisualTokens.statusVisitedRing, '#4AA878');
    expect(MapVisualTokens.statusPlannedRing, '#55A7E0');
    expect(MapVisualTokens.statusWishlistRing, '#DFA13A');
    expect(
      MapVisualTokens.statusVisitedRing,
      isNot(MapVisualTokens.categoryNature),
    );
    expect(
      MapVisualTokens.statusPlannedRing,
      isNot(MapVisualTokens.categoryCulture),
    );
    expect(
      MapVisualTokens.statusWishlistRing,
      isNot(MapVisualTokens.categoryHistory),
    );
    expect(MapVisualTokens.statusUserCreatedRing, '#D05C78');
    expect(
      MapVisualTokens.statusUserCreatedRing,
      isNot(
        anyOf(
          MapVisualTokens.statusVisitedRing,
          MapVisualTokens.statusPlannedRing,
          MapVisualTokens.statusWishlistRing,
          MapVisualTokens.categoryReligious,
        ),
      ),
    );
  });
}
