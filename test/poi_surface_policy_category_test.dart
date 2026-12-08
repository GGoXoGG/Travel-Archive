import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';
import 'package:travel_archive/core/services/localized_content_service.dart';
import 'package:travel_archive/core/services/poi_description_service.dart';
import 'package:travel_archive/features/place_map/domain/poi_display.dart';
import 'package:travel_archive/features/place_map/domain/poi_surface_policy.dart';

void main() {
  test('map other filter matches every value counted under other', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final localizedContent = LocalizedContentService(
      poiDescriptionService: PoiDescriptionService(
        detailLoader: (_) => Future.error(StateError('not needed')),
        activeLocaleLoader: () => Future.value('en'),
        userStore: UserGeoStore(database),
      ),
      geoRepositoryLoader: () => Future.error(StateError('not needed')),
    );
    final pois = <PoiDisplay>[
      _display('general', 0),
      _display('', 1),
      _display('unknown_source_category', 2),
      _display('museum', 3),
    ];

    final filtered = const PoiSurfacePolicy().applyFilter(
      pois: pois,
      filter: const PlaceMapFilterState(category: 'other'),
      localizedContent: localizedContent,
    );

    expect(filtered.map((poi) => poi.id), ['poi-0', 'poi-1', 'poi-2']);
  });

  test('city map keeps the complete city detail POI universe', () {
    const place = TravelDestination(
      id: 'place',
      countryId: 'TR',
      name: 'Ankara',
      source: 'geo_vnext',
      hydrationState: 'hydrated',
      status: 'default',
      lat: 39.93,
      lon: 32.85,
      featureCode: 'PPLC',
      adminLevel: 0,
      population: 0,
      importanceScore: 0,
      isLoaded: true,
      poiHydrationState: 'hydrated',
      isCapital: true,
      userPromoted: false,
    );
    final pois = <Poi>[
      _poi(type: 'other', index: 0, name: 'Çankaya'),
      _poi(type: 'other', index: 1, name: 'Ankara Garı'),
      _poi(type: 'museum', index: 2, name: 'Anadolu Medeniyetleri Müzesi'),
      _poi(type: 'other', index: 3, name: 'Keçiören', status: 'visited'),
    ];

    final mapPois = const PoiSurfacePolicy().surfacePois(
      place: place,
      pois: pois.map(_displayPoi),
    );

    expect(mapPois.map((poi) => poi.id), pois.map((poi) => poi.id));
    expect(mapPois, hasLength(4));
  });
}

PoiDisplay _display(String type, int index) {
  return _displayPoi(_poi(type: type, index: index));
}

Poi _poi({
  required String type,
  required int index,
  String? name,
  String status = 'default',
}) {
  return Poi(
    id: 'poi-$index',
    travelPlaceId: 'place',
    name: name ?? 'POI $index',
    source: 'geo_vnext',
    hydrationState: 'hydrated',
    type: type,
    status: status,
    lat: index.toDouble(),
    lon: index.toDouble(),
    isPredefined: true,
    isUserCreated: false,
  );
}

PoiDisplay _displayPoi(Poi poi) {
  return PoiDisplay.fromPoi(
    poi: poi,
    displayName: poi.name,
    nameSource: PoiDisplayNameSource.canonical,
  );
}
