import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/camera/map_camera_intent.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene_restoration.dart';
import 'package:travel_archive/core/map_engine/selection/map_selection.dart';

void main() {
  test('legacy center and zoom payload restores with safe defaults', () {
    final snapshot = MapSceneRestorationSnapshot.fromJson(
      <String, dynamic>{'lat': 41.0, 'lon': 29.0, 'zoom': 14.2},
      fallbackScene: MapSceneKind.nearby,
      now: DateTime.utc(2026, 7, 14),
    );

    expect(snapshot.schemaVersion, 1);
    expect(snapshot.scene, MapSceneKind.nearby);
    expect(snapshot.camera.pitch, 0);
    expect(snapshot.mapListMode, MapListMode.map);
    expect(snapshot.followMode, MapLocationFollowMode.none);
  });

  test('full scene state round-trips', () {
    final original = MapSceneRestorationSnapshot(
      scene: MapSceneKind.city,
      camera: const MapCameraSnapshot(
        center: MapGeoPoint(48.8566, 2.3522),
        zoom: 15.4,
        pitch: 42,
        bearing: 15,
      ),
      selectedEntity: const MapSelectedEntity(
        kind: MapSelectedEntityKind.poi,
        id: 'poi-1',
      ),
      sheetDetent: MapSheetDetent.selected,
      mapListMode: MapListMode.list,
      followMode: MapLocationFollowMode.follow,
      filters: const <String>{'museum'},
      twoDimensional: false,
      timestamp: DateTime.utc(2026, 7, 14),
    );

    final restored = MapSceneRestorationSnapshot.fromJson(original.toJson());

    expect(restored.scene, original.scene);
    expect(restored.camera.zoom, original.camera.zoom);
    expect(restored.camera.pitch, original.camera.pitch);
    expect(restored.selectedEntity, original.selectedEntity);
    expect(restored.sheetDetent, original.sheetDetent);
    expect(restored.filters, original.filters);
  });

  test('invalid camera values are sanitized for the scene', () {
    final snapshot = MapSceneRestorationSnapshot.fromJson(<String, dynamic>{
      'scene': 'country',
      'lat': 999,
      'lon': -999,
      'zoom': 99,
      'pitch': 60,
    });

    expect(snapshot.camera.center.latitude, 0);
    expect(snapshot.camera.center.longitude, 0);
    expect(snapshot.camera.zoom, 12);
    expect(snapshot.camera.pitch, 0);
  });
}
