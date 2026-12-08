import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/core/map_engine_mode.dart';

void main() {
  test('mode debug names and helpers are stable', () {
    expect(MapEngineMode.country.debugName, 'country');
    expect(MapEngineMode.city.debugName, 'city');
    expect(MapEngineMode.nearby.debugName, 'nearby');
    expect(MapEngineMode.travelPlace.debugName, 'travelPlace');

    expect(MapEngineMode.country.isCountry, isTrue);
    expect(MapEngineMode.city.isCity, isTrue);
    expect(MapEngineMode.nearby.isNearby, isTrue);
    expect(MapEngineMode.travelPlace.isTravelPlace, isTrue);
  });
}
