import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_motion.dart';
import 'package:travel_archive/core/map_engine/camera/map_camera_intent.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene.dart';

void main() {
  const current = MapCameraSnapshot(
    center: MapGeoPoint(41.0, 29.0),
    zoom: 12,
    pitch: 0,
  );

  test('nearby focus POI uses detailed pitch on capable devices', () {
    final plan = MapCameraPlanner.plan(
      intent: const MapCameraIntent(
        kind: MapCameraIntentKind.focusPoi,
        scene: MapSceneKind.nearby,
        origin: MapCameraOrigin.poiSelection,
        target: MapGeoPoint(41.01, 29.02),
      ),
      current: current,
      policy: const MapScenePolicy.nearby(),
      reduceMotion: false,
      lowCapability: false,
      twoDimensional: false,
    );

    expect(plan.target.zoom, 15.5);
    expect(plan.target.pitch, 48);
    expect(plan.priority, MapCameraPriority.critical);
    expect(plan.animated, isTrue);
  });

  test('reduced motion makes a camera command immediate and flat', () {
    final plan = MapCameraPlanner.plan(
      intent: const MapCameraIntent(
        kind: MapCameraIntentKind.descendToCity,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.sceneTransition,
      ),
      current: current,
      policy: const MapScenePolicy.city(),
      reduceMotion: true,
      lowCapability: false,
      twoDimensional: false,
    );

    expect(plan.duration, Duration.zero);
    expect(plan.target.pitch, 0);
    expect(plan.animated, isFalse);
  });

  test(
    'explicit City-entry duration is preserved for one continuous descent',
    () {
      final plan = MapCameraPlanner.plan(
        intent: const MapCameraIntent(
          kind: MapCameraIntentKind.descendToCity,
          scene: MapSceneKind.city,
          origin: MapCameraOrigin.sceneTransition,
          target: MapGeoPoint(39.9334, 32.8597),
          durationOverride: AppMotion.mapSceneDescent,
        ),
        current: current,
        policy: const MapScenePolicy.city(),
        reduceMotion: false,
        lowCapability: false,
        twoDimensional: false,
      );

      expect(plan.duration, AppMotion.mapSceneDescent);
      expect(plan.animated, isTrue);
    },
  );

  test('reduced motion overrides an explicit City-entry duration', () {
    final plan = MapCameraPlanner.plan(
      intent: const MapCameraIntent(
        kind: MapCameraIntentKind.descendToCity,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.sceneTransition,
        durationOverride: Duration(milliseconds: 1600),
      ),
      current: current,
      policy: const MapScenePolicy.city(),
      reduceMotion: true,
      lowCapability: false,
      twoDimensional: false,
    );

    expect(plan.duration, Duration.zero);
    expect(plan.target.pitch, 0);
  });

  test('memory preview screen correction preserves pitch bearing and zoom', () {
    for (final pitch in <double>[0, 45, 52]) {
      for (final bearing in <double>[0, 90, 225]) {
        final currentPerspective = MapCameraSnapshot(
          center: const MapGeoPoint(39.9334, 32.8597),
          zoom: 15.25,
          pitch: pitch,
          bearing: bearing,
        );
        final plan = MapCameraPlanner.plan(
          intent: const MapCameraIntent(
            kind: MapCameraIntentKind.memoryPhotoPreviewReveal,
            scene: MapSceneKind.city,
            origin: MapCameraOrigin.memoryPhotoPreviewReveal,
            screenScrollDelta: Offset(0, -36),
          ),
          current: currentPerspective,
          policy: const MapScenePolicy.city(),
          reduceMotion: false,
          lowCapability: false,
          twoDimensional: false,
        );
        expect(plan.intent.screenScrollDelta, const Offset(0, -36));
        expect(plan.target.zoom, currentPerspective.zoom);
        expect(plan.target.pitch, pitch);
        expect(plan.target.bearing, bearing);
        expect(plan.intent.origin, MapCameraOrigin.memoryPhotoPreviewReveal);
        expect(plan.cancelsOnGesture, isTrue);
      }
    }
  });

  test('native camera duration scales with visual travel distance', () {
    MapCameraCommandPlan focus(MapGeoPoint target) => MapCameraPlanner.plan(
      intent: MapCameraIntent(
        kind: MapCameraIntentKind.sheetChangedViewport,
        scene: MapSceneKind.nearby,
        origin: MapCameraOrigin.sheetLayout,
        target: target,
      ),
      current: current,
      policy: const MapScenePolicy.nearby(),
      reduceMotion: false,
      lowCapability: false,
      twoDimensional: false,
    );

    final nearby = focus(const MapGeoPoint(41.001, 29.001));
    final distant = focus(const MapGeoPoint(51.5, -0.12));

    expect(distant.duration, greaterThan(nearby.duration));
  });
}
