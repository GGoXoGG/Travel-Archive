import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/camera/map_camera_intent.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene_restoration.dart';
import 'package:travel_archive/core/map_engine/selection/map_selection.dart';
import 'package:travel_archive/core/services/session_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('complete map scene round-trips and keeps legacy camera keys', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final timestamp = DateTime.utc(2026, 7, 14, 10);
    final service = SessionService(preferences, now: () => timestamp);

    await service.updateMapScene(
      'nearby',
      MapSceneRestorationSnapshot(
        scene: MapSceneKind.nearby,
        camera: const MapCameraSnapshot(
          center: MapGeoPoint(41.0082, 28.9784),
          zoom: 15.25,
          pitch: 46,
          bearing: 17,
          insets: MapViewportInsets(top: 90, bottom: 310),
        ),
        selectedEntity: const MapSelectedEntity.poi('poi:1'),
        sheetDetent: MapSheetDetent.half,
        followMode: MapLocationFollowMode.heading,
        twoDimensional: false,
        timestamp: timestamp,
      ),
      force: true,
    );

    final restored = service.restoreMapSceneFor(
      'nearby',
      fallbackScene: MapSceneKind.nearby,
    );

    expect(restored, isNotNull);
    expect(restored!.camera.center, const MapGeoPoint(41.0082, 28.9784));
    expect(restored.camera.pitch, 46);
    expect(restored.camera.bearing, 17);
    expect(restored.sheetDetent, MapSheetDetent.half);
    expect(restored.followMode, MapLocationFollowMode.heading);
    expect(restored.selectedEntity?.id, 'poi:1');

    final legacy = service.restoreMapPositionFor('nearby');
    expect(legacy?.lat, 41.0082);
    expect(legacy?.zoom, 15.25);
  });

  test('legacy center and zoom payload upgrades to a flat scene', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final service = SessionService(preferences);

    await service.updateMapPosition(
      40.0,
      29.0,
      11.0,
      mapKey: 'place:TR:istanbul',
      force: true,
    );

    final restored = service.restoreMapSceneFor(
      'place:TR:istanbul',
      fallbackScene: MapSceneKind.city,
    );

    expect(restored, isNotNull);
    expect(restored!.scene, MapSceneKind.city);
    expect(restored.camera.zoom, 11);
    expect(restored.camera.pitch, 0);
    expect(restored.schemaVersion, 1);
  });
}
