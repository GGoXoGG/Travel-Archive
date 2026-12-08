import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/geography/models/discovery_poi.dart';
import 'package:travel_archive/core/services/city_poi_ranker.dart';

TripPoi _poi({
  String name = 'Test',
  String xid = '',
  int rate = 3,
  double lat = 41.0,
  double lng = 29.0,
  String kinds = 'cultural',
}) =>
    TripPoi(xid: xid, name: name, kinds: kinds, rate: rate, lat: lat, lng: lng);

void main() {
  group('CityPoiRanker.dedupe', () {
    test('removes XID duplicates', () {
      final pois = [
        _poi(name: 'A', xid: 'Q1'),
        _poi(name: 'B', xid: 'Q1'),
        _poi(name: 'C', xid: 'Q2'),
      ];
      final result = CityPoiRanker.dedupe(pois);
      expect(result.length, 2);
      expect(result.map((p) => p.name).toList(), ['A', 'C']);
    });

    test('removes normalized name + coordinate duplicates', () {
      final pois = [
        _poi(name: 'Hagia Sophia', xid: '', lat: 41.0, lng: 28.9),
        _poi(name: 'hagia sophia', xid: '', lat: 41.0, lng: 28.9),
      ];
      final result = CityPoiRanker.dedupe(pois);
      expect(result.length, 1);
    });

    test('keeps different POIs at same coordinates', () {
      final pois = [
        _poi(name: 'Museum A', xid: 'x1', lat: 41.0, lng: 28.9),
        _poi(name: 'Museum B', xid: 'x2', lat: 41.0, lng: 28.9),
      ];
      final result = CityPoiRanker.dedupe(pois);
      expect(result.length, 2);
    });
  });

  group('CityPoiRanker.visibleCountForPopulation', () {
    test('medium city = 36', () {
      // CityPoiRanker uses strict greater-than population tiers:
      // 500k stays in the >100k slice, while 500001 enters the next slice.
      expect(CityPoiRanker.visibleCountForPopulation(500000), 36);
      expect(CityPoiRanker.visibleCountForPopulation(500001), 42);
    });

    test('large city = 52', () {
      expect(CityPoiRanker.visibleCountForPopulation(2000000), 52);
    });

    test('megacity', () {
      expect(CityPoiRanker.visibleCountForPopulation(6000000), 60);
      expect(CityPoiRanker.visibleCountForPopulation(15000000), 72);
    });
  });

  group('CityPoiRanker.rankForCity', () {
    test('higher rate POI ranked first', () {
      final pois = [
        _poi(name: 'Low', rate: 1, lat: 41.0, lng: 28.9),
        _poi(name: 'High', rate: 7, lat: 41.0, lng: 28.9),
      ];
      final ranked = CityPoiRanker.rankForCity(
        pois,
        cityLat: 41.0,
        cityLon: 28.9,
        population: 500000,
      );
      expect(ranked.first.name, 'High');
    });

    test('museum gets category boost over default', () {
      final pois = [
        _poi(name: 'Park', rate: 3, kinds: 'natural', lat: 41.0, lng: 28.9),
        _poi(name: 'Museum', rate: 3, kinds: 'museums', lat: 41.0, lng: 28.9),
      ];
      final ranked = CityPoiRanker.rankForCity(
        pois,
        cityLat: 41.0,
        cityLon: 28.9,
        population: 500000,
      );
      expect(ranked.first.name, 'Museum');
    });

    test('distant POI penalized less in megacity', () {
      // In a megacity (pop > 10M), distance penalty multiplier is 0.5
      // In a small city, it's 2.5 — so the same distant POI gets penalized more
      final distantPoi = _poi(name: 'Far', rate: 5, lat: 41.3, lng: 29.3);
      final nearPoi = _poi(name: 'Near', rate: 5, lat: 41.01, lng: 28.91);

      final megaCityRanked = CityPoiRanker.rankForCity(
        [distantPoi, nearPoi],
        cityLat: 41.0,
        cityLon: 28.9,
        population: 16000000,
      );

      final smallCityRanked = CityPoiRanker.rankForCity(
        [distantPoi, nearPoi],
        cityLat: 41.0,
        cityLon: 28.9,
        population: 100000,
      );

      // In megacity, the far POI should rank closer to the near one
      final megaFarIdx = megaCityRanked.indexWhere((p) => p.name == 'Far');
      final smallFarIdx = smallCityRanked.indexWhere((p) => p.name == 'Far');

      // The far POI should have a better (lower) index in megacity
      expect(megaFarIdx, lessThanOrEqualTo(smallFarIdx));
    });
  });

  group('CityPoiRanker.visibleSubset', () {
    test('returns all when fewer than limit', () {
      final pois = List.generate(10, (i) => _poi(name: 'P$i', xid: 'x$i'));
      final result = CityPoiRanker.visibleSubset(pois, population: 500000);
      expect(result.length, 10);
    });

    test('truncates to visible count', () {
      final pois = List.generate(100, (i) => _poi(name: 'P$i', xid: 'x$i'));
      final result = CityPoiRanker.visibleSubset(pois, population: 500000);
      expect(result.length, 36);
    });

    test('megacity gets more POIs', () {
      final pois = List.generate(100, (i) => _poi(name: 'P$i', xid: 'x$i'));
      final result = CityPoiRanker.visibleSubset(pois, population: 16000000);
      expect(result.length, 72);
    });
  });
}
