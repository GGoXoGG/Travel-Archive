import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('City restores camera and filters but never an old POI selection', () {
    final lifecycle = File(
      'lib/features/travel_place/presentation/map/'
      'travel_place_map_lifecycle_runtime.dart',
    ).readAsStringSync();
    final host = File(
      'lib/features/travel_place/presentation/map/travel_place_map_host.dart',
    ).readAsStringSync();

    expect(lifecycle, isNot(contains('persisted.selectedEntity')));
    expect(lifecycle, contains('selectedEntity: null'));
    expect(host, contains('mapConfigureExplicitInitialPoiSelection'));
    expect(host, contains('mapSelectionEpoch++'));
  });

  test('late City native taps are bound to their originating scene', () {
    final actions = File(
      'lib/features/travel_place/presentation/map/'
      'travel_place_map_actions.dart',
    ).readAsStringSync();

    expect(actions, contains('final selectionEpoch = mapSelectionEpoch'));
    expect(actions, contains('mapIsSelectionRequestCurrent('));
    expect(
      actions.indexOf('mapIsSelectionRequestCurrent('),
      lessThan(actions.indexOf('mapSelectedPoi = poi')),
    );
  });

  test('Country never persists selection and rejects stale scene taps', () {
    final country = File(
      'lib/features/country/presentation/country_map_screen.dart',
    ).readAsStringSync();

    expect(country, isNot(contains('MapSelectedEntity.city(')));
    expect(country, contains('selectedEntity: null'));
    expect(
      country,
      contains('_mapHost.state.sceneGeneration != selectionSceneGeneration'),
    );
    expect(
      country.indexOf('setState(() => _selectedNode = null);'),
      lessThan(
        country.indexOf('transactionId = _mapHost.beginCityTransaction()'),
      ),
    );
  });

  test('Country overlaps channels only during selected exit animation', () {
    final country = File(
      'lib/features/country/presentation/country_map_screen.dart',
    ).readAsStringSync();

    expect(country, contains('final selectedAppIds = _isClosingSelectedNode'));
    expect(country, contains('? const <String>{}'));
    expect(
      country,
      contains('.where((feature) => !selectedAppIds.contains(feature.appId))'),
    );
    expect(
      country,
      contains(
        r"'$referenceSignature|$selectedSignature|$referenceSelectionSignature'",
      ),
    );
  });
}
