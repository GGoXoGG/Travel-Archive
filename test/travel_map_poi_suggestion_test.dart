import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_place/presentation/travel_place_map_screen.dart';

void main() {
  test('source query filter is a native metric-distance expression', () {
    final filter = travelMapPoiSourceDistanceFilter(
      latitude: 40.4168,
      longitude: -3.7038,
    );

    expect(filter[0], '<=');
    final distance = filter[1] as List<Object>;
    expect(distance[0], 'distance');
    final point = distance[1] as Map<String, Object>;
    expect(point['type'], 'Point');
    final coordinates = point['coordinates'] as List<double>;
    expect(coordinates[0], closeTo(-3.7038, 0.0001));
    expect(coordinates[1], closeTo(40.4168, 0.0001));
    expect(filter[2], travelMapPoiSourceQueryRadiusMeters);
  });

  test('source distance filter wraps coordinates across the antimeridian', () {
    final filter = travelMapPoiSourceDistanceFilter(
      latitude: 0,
      longitude: 180.2,
    );
    final distance = filter[1] as List<Object>;
    final point = distance[1] as Map<String, Object>;
    final coordinates = point['coordinates'] as List<double>;
    expect(coordinates[0], closeTo(-179.8, 0.000001));
  });

  test('long press suggestions keep only nearby named tile features', () {
    final suggestions = travelMapPoiSuggestionsFromFeatures(
      [
        {
          'id': 1231,
          'properties': {'name': 'Yakındaki Cami', 'class': 'mosque'},
          'geometry': {
            'type': 'Point',
            'coordinates': [28.9780, 41.0082],
          },
        },
        {
          'id': 4561,
          'properties': {'name': 'Uzak Yer', 'class': 'museum'},
          'geometry': {
            'type': 'Point',
            'coordinates': [29.0780, 41.1082],
          },
        },
        {
          'id': 99,
          'properties': {'class': 'museum'},
          'geometry': {
            'type': 'Point',
            'coordinates': [28.9780, 41.0082],
          },
        },
      ],
      latitude: 41.0082,
      longitude: 28.9780,
    );

    expect(suggestions, hasLength(1));
    expect(suggestions.single.title, 'Yakındaki Cami');
    expect(suggestions.single.type, 'religious');
    expect(suggestions.single.osmIdentity?.persistentOsmKey, 'N123');
  });

  test('DB-unknown base-map POIs remain discoverable and top 3 are bounded', () {
    final suggestions = travelMapPoiSuggestionsFromFeatures(
      [
        {
          'id': 1011,
          'properties': {'name': 'Vector Only A', 'class': 'museum'},
          'geometry': {
            'type': 'Point',
            'coordinates': [28.97800, 41.00820],
          },
        },
        {
          // Same vector feature repeated by an adjacent tile must deduplicate.
          'id': 1011,
          'properties': {'name': 'Vector Only A', 'class': 'museum'},
          'geometry': {
            'type': 'Point',
            'coordinates': [28.97800, 41.00820],
          },
        },
        {
          'id': 1021,
          'properties': {'name': 'Vector Only B', 'class': 'cafe'},
          'geometry': {
            'type': 'Point',
            'coordinates': [28.97810, 41.00820],
          },
        },
        {
          'id': 1031,
          'properties': {'name': 'Vector Only C', 'class': 'park'},
          'geometry': {
            'type': 'Point',
            'coordinates': [28.97820, 41.00820],
          },
        },
        {
          'id': 1041,
          'properties': {'name': 'Vector Only D', 'class': 'market'},
          'geometry': {
            'type': 'Point',
            'coordinates': [28.97830, 41.00820],
          },
        },
      ],
      latitude: 41.0082,
      longitude: 28.9780,
    );

    expect(suggestions, hasLength(3));
    expect(
      suggestions.map((item) => item.title),
      orderedEquals(['Vector Only A', 'Vector Only B', 'Vector Only C']),
    );
  });

  test(
    'DB-backed POIs are removed before the final top three are selected',
    () {
      final suggestions = <TravelMapPoiSuggestion>[
        const TravelMapPoiSuggestion(
          title: 'Ankara Kalesi',
          type: 'historical',
          latitude: 39.9389,
          longitude: 32.8640,
          distanceMeters: 8,
        ),
        const TravelMapPoiSuggestion(
          title: 'Yeni Müze',
          type: 'museum',
          latitude: 39.9392,
          longitude: 32.8644,
          distanceMeters: 18,
        ),
        const TravelMapPoiSuggestion(
          title: 'Yeni Kafe',
          type: 'food',
          latitude: 39.9394,
          longitude: 32.8646,
          distanceMeters: 30,
        ),
        const TravelMapPoiSuggestion(
          title: 'Yeni Park',
          type: 'natural_site',
          latitude: 39.9396,
          longitude: 32.8648,
          distanceMeters: 42,
        ),
      ];

      final eligible = travelMapExcludeExistingPoiSuggestions(
        suggestions,
        const <TravelMapExistingPoi>[
          TravelMapExistingPoi(
            names: <String>['Ankara Kalesi'],
            latitude: 39.9389,
            longitude: 32.8640,
          ),
        ],
      );

      expect(eligible.map((item) => item.title), <String>[
        'Yeni Müze',
        'Yeni Kafe',
        'Yeni Park',
      ]);
    },
  );

  test('DB exclusion is strict and keeps nearby distinct places', () {
    const candidate = TravelMapPoiSuggestion(
      title: 'Museum Cafe',
      type: 'food',
      latitude: 39.9392,
      longitude: 32.8644,
      distanceMeters: 20,
    );
    final eligible = travelMapExcludeExistingPoiSuggestions(
      const <TravelMapPoiSuggestion>[candidate],
      const <TravelMapExistingPoi>[
        TravelMapExistingPoi(
          names: <String>['Museum of Ankara'],
          latitude: 39.93945,
          longitude: 32.8644,
        ),
      ],
    );

    expect(eligible, <TravelMapPoiSuggestion>[candidate]);
  });

  test('empty spatial neighborhood produces no suggestions', () {
    expect(
      travelMapPoiSuggestionsFromFeatures(
        const <Object?>[],
        latitude: 40,
        longitude: 29,
      ),
      isEmpty,
    );
  });
}
