import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/core/map_engine_mode.dart';
import 'package:travel_archive/core/map_engine/core/map_engine_policy.dart';

void main() {
  test('TravelPlace policy preserves native POI runtime constraints', () {
    const policy = MapEnginePolicy.travelPlace();

    expect(policy.mode, MapEngineMode.travelPlace);
    expect(policy.maxPoiFeatures, 300);
    expect(policy.allowFlutterOverlayMarkers, isFalse);
    expect(policy.allowQueryRenderedFeaturesOnTapOnly, isTrue);
    expect(policy.allowSourceUpdateDuringCameraMove, isFalse);
    expect(policy.sourceUpdateDebounce, const Duration(milliseconds: 80));
    expect(policy.cameraIdleTrailingDelay, const Duration(milliseconds: 120));
    expect(policy.tapMode, 'nativePoiHitbox');
  });

  test('policies are immutable and equality-safe', () {
    expect(
      const MapEnginePolicy.travelPlace(),
      const MapEnginePolicy.travelPlace(),
    );
    expect(
      const MapEnginePolicy.city(),
      isNot(const MapEnginePolicy.country()),
    );
  });
  test('Country and Nearby use native MapLibre rendering policies', () {
    const country = MapEnginePolicy.country();
    const nearby = MapEnginePolicy.nearby();

    expect(country.mode, MapEngineMode.country);
    expect(country.allowFlutterOverlayMarkers, isFalse);
    expect(country.clusteringMode, 'native-geojson');
    expect(country.tapMode, 'native-feature-hitbox');

    expect(nearby.mode, MapEngineMode.nearby);
    expect(nearby.allowFlutterOverlayMarkers, isFalse);
    expect(nearby.allowRuntimeStyleMutation, isTrue);
    expect(nearby.clusteringMode, 'native-geojson');
  });
}
