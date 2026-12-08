import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';
import 'package:travel_archive/core/services/localized_content_service.dart';
import 'package:travel_archive/core/services/poi_description_service.dart';

void main() {
  group('LocalizedContentService VNext projections', () {
    late AppDatabase db;
    late LocalizedContentService service;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      service = LocalizedContentService(
        poiDescriptionService: PoiDescriptionService(
          detailLoader: (stableId) => Future.error(StateError('not needed')),
          activeLocaleLoader: () => Future.value('en'),
          userStore: UserGeoStore(db),
        ),
        geoRepositoryLoader: () => Future.error(StateError('not needed')),
      );
    });

    tearDown(() async => db.close());

    test(
      'country projection uses the already-localized VNext display name',
      () {
        const country = Country(
          id: 'TR',
          name: 'Türkiye',
          status: 'default',
          lat: 39,
          lon: 35,
          placeHydrationState: 'vnext',
        );
        expect(
          service.countryDisplayName(country, const Locale('tr')),
          'Türkiye',
        );
        expect(
          service.countryDisplayNameByCode(
            'TR',
            const Locale('xx'),
            fallbackName: 'Türkiye',
          ),
          'Türkiye',
        );
      },
    );

    test(
      'destination and POI DTO names are not re-queried from mutable tables',
      () async {
        const place = TravelDestination(
          id: 'dest:ankara',
          countryId: 'TR',
          name: 'Ankara',
          source: 'geo_vnext',
          hydrationState: 'hydrated',
          status: 'default',
          lat: 39.9334,
          lon: 32.8597,
          featureCode: 'PPLC',
          adminLevel: 0,
          population: 0,
          importanceScore: 0,
          isLoaded: true,
          poiHydrationState: 'vnext',
          isCapital: true,
          userPromoted: false,
        );
        const poi = Poi(
          id: 'poi:anitkabir',
          travelPlaceId: 'dest:ankara',
          name: 'Anıtkabir',
          source: 'geo_vnext',
          hydrationState: 'hydrated',
          type: 'museum',
          status: 'default',
          lat: 39.925,
          lon: 32.837,
          isPredefined: true,
          isUserCreated: false,
        );

        expect(
          await service.resolvePlaceDisplayName(place, const Locale('tr')),
          'Ankara',
        );
        expect(
          await service.resolvePoiDisplayName(poi, const Locale('tr')),
          'Anıtkabir',
        );
      },
    );

    test('query matching still supports normalized local filtering', () {
      expect(service.matchesQuery('anitkabir', primary: 'Anıtkabir'), isTrue);
      expect(
        service.locationLabel(
          placeName: 'Ankara',
          countryId: 'TR',
          countryName: 'Türkiye',
          locale: const Locale('tr'),
        ),
        'Ankara, Türkiye',
      );
    });
  });
}
