import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/camera/map_camera_intent.dart';
import 'package:travel_archive/core/map_engine/viewport/map_viewport_query_policy.dart';

void main() {
  test('country never performs viewport POI queries', () {
    const policy = MapViewportQueryPolicy.country();
    final now = DateTime.utc(2026, 7, 14);

    expect(
      policy.evaluate(
        committed: null,
        current: MapViewportSample(
          center: const MapGeoPoint(41, 29),
          zoom: 6,
          timestamp: now,
        ),
        cameraIdle: true,
        userGesture: true,
      ),
      MapViewportQueryDecision.disabled,
    );
  });

  test('nearby never performs viewport POI queries', () {
    const policy = MapViewportQueryPolicy.nearby();
    final committedAt = DateTime.utc(2026, 7, 14, 10);

    expect(
      policy.evaluate(
        committed: MapViewportSample(
          center: const MapGeoPoint(41, 29),
          zoom: 15,
          timestamp: committedAt,
        ),
        current: MapViewportSample(
          center: const MapGeoPoint(41.01, 29.01),
          zoom: 15,
          timestamp: committedAt.add(const Duration(seconds: 2)),
        ),
        cameraIdle: true,
        userGesture: true,
      ),
      MapViewportQueryDecision.disabled,
    );
  });
}
