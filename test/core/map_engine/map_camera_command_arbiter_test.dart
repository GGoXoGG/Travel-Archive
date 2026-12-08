import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/camera/map_camera_command_arbiter.dart';
import 'package:travel_archive/core/map_engine/camera/map_camera_intent.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene.dart';

MapCameraCommandPlan _plan(
  MapCameraIntentKind kind,
  MapCameraPriority priority, {
  bool cancelsOnGesture = true,
  MapCameraOrigin origin = MapCameraOrigin.programmaticNavigation,
}) {
  return MapCameraCommandPlan(
    intent: MapCameraIntent(
      kind: kind,
      scene: MapSceneKind.city,
      origin: origin,
    ),
    target: const MapCameraSnapshot(center: MapGeoPoint(41, 29), zoom: 15),
    duration: const Duration(milliseconds: 200),
    priority: priority,
    animated: true,
    cancelsOnGesture: cancelsOnGesture,
  );
}

void main() {
  test('higher-priority command replaces an active command', () {
    final arbiter = MapCameraCommandArbiter();
    final first = arbiter.submit(
      _plan(MapCameraIntentKind.fitCity, MapCameraPriority.automatic),
    );
    final second = arbiter.submit(
      _plan(MapCameraIntentKind.focusPoi, MapCameraPriority.critical),
    );

    expect(first.outcome, MapCameraCommandOutcome.accepted);
    expect(second.outcome, MapCameraCommandOutcome.replaced);
    expect(second.replaced, first.token);
    expect(arbiter.active, second.token);
  });

  test('lower-priority command cannot steal explicit selection camera', () {
    final arbiter = MapCameraCommandArbiter();
    final selected = arbiter.submit(
      _plan(MapCameraIntentKind.focusPoi, MapCameraPriority.critical),
    );
    final background = arbiter.submit(
      _plan(MapCameraIntentKind.restoreScene, MapCameraPriority.automatic),
    );

    expect(background.outcome, MapCameraCommandOutcome.rejectedLowerPriority);
    expect(arbiter.active, selected.token);
  });

  test('gesture cancels only gesture-cancellable commands', () {
    final arbiter = MapCameraCommandArbiter();
    arbiter.submit(
      _plan(MapCameraIntentKind.descendToCity, MapCameraPriority.explicit),
    );
    expect(
      arbiter.cancelForGesture().outcome,
      MapCameraCommandOutcome.cancelledByGesture,
    );

    arbiter.submit(
      _plan(
        MapCameraIntentKind.focusPoi,
        MapCameraPriority.critical,
        cancelsOnGesture: false,
      ),
    );
    expect(arbiter.cancelForGesture().outcome, MapCameraCommandOutcome.stale);
  });

  test('equivalent active camera request is deduplicated', () {
    final arbiter = MapCameraCommandArbiter();
    final first = arbiter.submit(
      _plan(MapCameraIntentKind.focusPoi, MapCameraPriority.critical),
    );
    final repeat = arbiter.submit(
      _plan(MapCameraIntentKind.focusPoi, MapCameraPriority.critical),
    );

    expect(repeat.outcome, MapCameraCommandOutcome.deduplicated);
    expect(repeat.token, first.token);
    expect(arbiter.active, first.token);
  });

  test('tiny native floating-point noise is deduplicated', () {
    final arbiter = MapCameraCommandArbiter();
    final first = arbiter.submit(
      _plan(MapCameraIntentKind.focusPoi, MapCameraPriority.critical),
    );
    final noisy = MapCameraCommandPlan(
      intent: const MapCameraIntent(
        kind: MapCameraIntentKind.focusPoi,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.programmaticNavigation,
      ),
      target: const MapCameraSnapshot(
        center: MapGeoPoint(41.000001, 29.000001),
        zoom: 15.0002,
        pitch: 0.01,
        bearing: 359.99,
      ),
      duration: const Duration(milliseconds: 200),
      priority: MapCameraPriority.critical,
      animated: true,
      cancelsOnGesture: true,
    );

    expect(arbiter.submit(noisy).outcome, MapCameraCommandOutcome.deduplicated);
    expect(arbiter.active, first.token);
  });

  test('meaningful camera movement is not deduplicated', () {
    final arbiter = MapCameraCommandArbiter();
    arbiter.submit(
      _plan(MapCameraIntentKind.focusPoi, MapCameraPriority.critical),
    );
    final moved = MapCameraCommandPlan(
      intent: const MapCameraIntent(
        kind: MapCameraIntentKind.focusPoi,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.poiSelection,
      ),
      target: const MapCameraSnapshot(
        center: MapGeoPoint(41.001, 29),
        zoom: 15.1,
      ),
      duration: const Duration(milliseconds: 200),
      priority: MapCameraPriority.critical,
      animated: true,
      cancelsOnGesture: true,
    );

    expect(arbiter.submit(moved).outcome, MapCameraCommandOutcome.replaced);
  });

  test('camera ownership origin survives transaction admission', () {
    final arbiter = MapCameraCommandArbiter();
    final focus = arbiter.submit(
      _plan(
        MapCameraIntentKind.focusPoi,
        MapCameraPriority.critical,
        origin: MapCameraOrigin.poiSelection,
      ),
    );
    expect(focus.token?.origin, MapCameraOrigin.poiSelection);

    final sameTargetDifferentOwner = arbiter.submit(
      _plan(
        MapCameraIntentKind.focusPoi,
        MapCameraPriority.critical,
        origin: MapCameraOrigin.locationFollow,
      ),
    );
    expect(sameTargetDifferentOwner.outcome, MapCameraCommandOutcome.replaced);
    expect(
      sameTargetDifferentOwner.token?.origin,
      MapCameraOrigin.locationFollow,
    );
  });

  test('user gesture cancels memory preview reveal ownership', () {
    final arbiter = MapCameraCommandArbiter();
    final reveal = arbiter.submit(
      _plan(
        MapCameraIntentKind.memoryPhotoPreviewReveal,
        MapCameraPriority.automatic,
        origin: MapCameraOrigin.memoryPhotoPreviewReveal,
      ),
    );
    expect(reveal.outcome, MapCameraCommandOutcome.accepted);
    expect(
      arbiter.cancelForGesture().outcome,
      MapCameraCommandOutcome.cancelledByGesture,
    );
    expect(arbiter.active, isNull);
  });
}
