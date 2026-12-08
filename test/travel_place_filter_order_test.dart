import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_city_chrome.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_poi_sheet.dart';
import 'package:travel_archive/features/travel_place/presentation/travel_place_screen.dart';

void main() {
  test(
    'city category filters contain only present types ordered by frequency',
    () {
      final filters = travelPlaceAvailableFilterTypes(const [
        'museum',
        'monument',
        'monument',
        'theatre',
        'monument',
        'museum',
      ]);

      expect(filters, ['all', 'monument', 'museum', 'theatre']);
      expect(filters, isNot(contains('archaeological_site')));
    },
  );

  test(
    'city category filter ties use their visible label deterministically',
    () {
      final filters = travelPlaceAvailableFilterTypes(
        const ['theatre', 'archaeological_site'],
        labelFor: (type) => switch (type) {
          'theatre' => 'Tiyatro',
          'archaeological_site' => 'Arkeolojik alan',
          _ => type,
        },
      );

      expect(filters, ['all', 'archaeological_site', 'theatre']);
    },
  );

  test('city map categories mirror the available list filters', () {
    final categories = travelMapAvailableCategories(const [
      'museum',
      'monument',
      'monument',
      'theatre',
      'monument',
      'museum',
    ]);

    expect(categories.map((category) => category.key), [
      null,
      'monument',
      'museum',
      'theatre',
    ]);
    expect(
      categories.map((category) => category.key),
      isNot(contains('archaeological_site')),
    );
  });

  test('city list and map count every raw other-category value alike', () {
    const types = [
      'museum',
      'museum',
      'general',
      '',
      'unknown_source_category',
    ];

    expect(travelPlaceAvailableFilterTypes(types), ['all', 'other', 'museum']);
    expect(
      travelMapAvailableCategories(types).map((category) => category.key),
      [null, 'other', 'museum'],
    );
  });

  test('city map POI statuses keep the intended top-of-list order', () {
    expect(travelMapPoiStatusRank('visited'), 0);
    expect(travelMapPoiStatusRank('wishlist'), 1);
    expect(travelMapPoiStatusRank('planned'), 2);
    expect(travelMapPoiStatusRank(''), 3);
  });
}
