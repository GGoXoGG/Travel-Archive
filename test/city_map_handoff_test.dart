import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/scene/persistent_map_host.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene_transition_coordinator.dart';
import 'package:travel_archive/core/utils/city_map_handoff.dart';

void main() {
  final overlay = CityMapOverlayController.instance;

  tearDown(() {
    final request = overlay.value;
    if (request != null) overlay.dismiss(request);
  });

  test('keeps the country-to-city request in the existing map tree', () {
    final request = CityMapOverlayRequest(
      countryId: 'TR',
      placeId: 'ADM1:TR:68',
      handoff: CityMapHandoff(
        latitude: 39.9334,
        longitude: 32.8597,
        zoom: 12.2,
        pitch: 52,
        bearing: 0,
        readinessTicket: MapSceneTransitionCoordinator().begin(generation: 1),
        sceneCommit: CitySceneCommit(transactionId: 41),
      ),
    );

    overlay.show(request);

    expect(identical(overlay.value, request), isTrue);
    overlay.dismiss(request);
    expect(overlay.value, isNull);
  });

  test('does not dismiss a newer city request with an old callback', () {
    final oldRequest = _request(transactionId: 42, placeId: 'old');
    final currentRequest = _request(transactionId: 43, placeId: 'current');
    overlay.show(oldRequest);
    overlay.show(currentRequest);

    overlay.dismiss(oldRequest);

    expect(identical(overlay.value, currentRequest), isTrue);
  });

  test('country exit dismisses only the overlay owned by that host', () {
    final request = CityMapOverlayRequest(
      countryId: 'VA',
      placeId: 'va:vatican-city',
      handoff: CityMapHandoff(
        hostCountryId: 'IT',
        latitude: 41.9029,
        longitude: 12.4534,
        zoom: 12.2,
        pitch: 52,
        bearing: 0,
        readinessTicket: MapSceneTransitionCoordinator().begin(generation: 1),
        sceneCommit: CitySceneCommit(transactionId: 45),
      ),
    );
    overlay.show(request);

    overlay.dismissForHost('VA');
    expect(identical(overlay.value, request), isTrue);

    overlay.dismissForHost('IT');
    expect(overlay.value, isNull);
  });

  test('handoff rejection cannot create a cold-start City map', () {
    final lifecycleSource = File(
      'lib/features/travel_place/presentation/map/'
      'travel_place_map_lifecycle_runtime.dart',
    ).readAsStringSync();

    expect(lifecycleSource, contains('mapUsesPersistentMapHost = true;'));
    expect(
      lifecycleSource,
      contains('Persistent map host rejected the City handoff.'),
    );
  });

  test('contextual city keeps the originating country map host', () {
    final request = CityMapOverlayRequest(
      countryId: 'VA',
      placeId: 'va:vatican-city',
      handoff: CityMapHandoff(
        hostCountryId: 'IT',
        latitude: 41.9029,
        longitude: 12.4534,
        zoom: 12.2,
        pitch: 52,
        bearing: 0,
        readinessTicket: MapSceneTransitionCoordinator().begin(generation: 1),
        sceneCommit: CitySceneCommit(transactionId: 44),
      ),
    );

    expect(request.countryId, 'VA');
    expect(request.hostCountryId, 'IT');
  });

  test(
    'country prepares the selected city source before reserving the host',
    () {
      final source = File(
        'lib/features/country/presentation/country_map_screen.dart',
      ).readAsStringSync();

      expect(source, contains('_prepareCitySceneForNode'));
      expect(source, contains('immutableDestinationMapSet'));
      expect(
        source,
        contains('final place = await _prepareCitySceneForNode(node);'),
      );
      expect(
        source.indexOf('final place = await _prepareCitySceneForNode(node);'),
        lessThan(source.indexOf('_mapHost.beginCityTransaction()')),
      );
    },
  );
}

CityMapOverlayRequest _request({
  required int transactionId,
  required String placeId,
}) => CityMapOverlayRequest(
  countryId: 'TR',
  placeId: placeId,
  handoff: CityMapHandoff(
    latitude: 39.9334,
    longitude: 32.8597,
    zoom: 12.2,
    pitch: 52,
    bearing: 0,
    readinessTicket: MapSceneTransitionCoordinator().begin(generation: 1),
    sceneCommit: CitySceneCommit(transactionId: transactionId),
  ),
);
