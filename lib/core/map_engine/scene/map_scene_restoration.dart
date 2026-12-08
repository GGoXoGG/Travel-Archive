import '../camera/map_camera_intent.dart';
import '../selection/map_selection.dart';
import 'map_scene.dart';

enum MapSheetDetent { collapsed, selected, half, expanded }

enum MapListMode { map, list }

enum MapLocationFollowMode { none, follow, heading }

class MapSceneRestorationSnapshot {
  static const currentSchemaVersion = 2;

  final int schemaVersion;
  final MapSceneKind scene;
  final MapCameraSnapshot camera;
  final MapSelectedEntity? selectedEntity;
  final MapSheetDetent sheetDetent;
  final MapListMode mapListMode;
  final MapLocationFollowMode followMode;
  final Set<String> filters;
  final String? viewportQueryState;
  final bool twoDimensional;
  final DateTime timestamp;

  const MapSceneRestorationSnapshot({
    this.schemaVersion = currentSchemaVersion,
    required this.scene,
    required this.camera,
    this.selectedEntity,
    this.sheetDetent = MapSheetDetent.collapsed,
    this.mapListMode = MapListMode.map,
    this.followMode = MapLocationFollowMode.none,
    this.filters = const <String>{},
    this.viewportQueryState,
    this.twoDimensional = false,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'schemaVersion': schemaVersion,
    'scene': scene.name,
    'lat': camera.center.latitude,
    'lon': camera.center.longitude,
    'zoom': camera.zoom,
    'pitch': camera.pitch,
    'bearing': camera.bearing,
    'insets': <String, double>{
      'left': camera.insets.left,
      'top': camera.insets.top,
      'right': camera.insets.right,
      'bottom': camera.insets.bottom,
    },
    if (selectedEntity != null) 'selectedEntity': selectedEntity!.toJson(),
    'sheetDetent': sheetDetent.name,
    'mapListMode': mapListMode.name,
    'followMode': followMode.name,
    'filters': filters.toList(growable: false)..sort(),
    if (viewportQueryState != null) 'viewportQueryState': viewportQueryState,
    'twoDimensional': twoDimensional,
    'timestamp': timestamp.toUtc().toIso8601String(),
  };

  factory MapSceneRestorationSnapshot.fromJson(
    Map<String, dynamic> json, {
    MapSceneKind fallbackScene = MapSceneKind.city,
    DateTime? now,
  }) {
    final scene =
        _enumByName(MapSceneKind.values, json['scene']) ?? fallbackScene;
    final policy = MapScenePolicy.forScene(scene);
    final lat = _finiteDouble(json['lat']) ?? 0;
    final lon = _finiteDouble(json['lon']) ?? 0;
    final zoom = _finiteDouble(json['zoom']) ?? policy.initialZoom;
    final pitch = _finiteDouble(json['pitch']) ?? 0;
    final bearing = _finiteDouble(json['bearing']) ?? 0;
    final insetsJson = json['insets'];
    final insets = insetsJson is Map
        ? MapViewportInsets(
            left: _finiteDouble(insetsJson['left']) ?? 0,
            top: _finiteDouble(insetsJson['top']) ?? 0,
            right: _finiteDouble(insetsJson['right']) ?? 0,
            bottom: _finiteDouble(insetsJson['bottom']) ?? 0,
          )
        : MapViewportInsets.zero;
    final rawFilters = json['filters'];
    final filters = rawFilters is List
        ? rawFilters
              .whereType<String>()
              .map((value) => value.trim())
              .where((value) => value.isNotEmpty)
              .toSet()
        : <String>{};
    final parsedTimestamp = DateTime.tryParse('${json['timestamp'] ?? ''}');

    return MapSceneRestorationSnapshot(
      schemaVersion: _intValue(json['schemaVersion']) ?? 1,
      scene: scene,
      camera: MapCameraSnapshot(
        center: MapGeoPoint(lat, lon),
        zoom: zoom,
        pitch: pitch,
        bearing: bearing,
        insets: insets,
      ).sanitized(policy),
      selectedEntity: MapSelectedEntity.fromJson(json['selectedEntity']),
      sheetDetent:
          _enumByName(MapSheetDetent.values, json['sheetDetent']) ??
          MapSheetDetent.collapsed,
      mapListMode:
          _enumByName(MapListMode.values, json['mapListMode']) ??
          MapListMode.map,
      followMode:
          _enumByName(MapLocationFollowMode.values, json['followMode']) ??
          MapLocationFollowMode.none,
      filters: Set<String>.unmodifiable(filters),
      viewportQueryState: json['viewportQueryState'] is String
          ? json['viewportQueryState'] as String
          : null,
      twoDimensional: json['twoDimensional'] == true,
      timestamp: parsedTimestamp ?? now ?? DateTime.now().toUtc(),
    );
  }

  bool isStale(DateTime now, {Duration maxAge = const Duration(days: 30)}) {
    return now.toUtc().difference(timestamp.toUtc()) > maxAge;
  }

  static double? _finiteDouble(Object? raw) {
    final value = raw is num ? raw.toDouble() : double.tryParse('$raw');
    return value != null && value.isFinite ? value : null;
  }

  static int? _intValue(Object? raw) {
    if (raw is int) return raw;
    return int.tryParse('$raw');
  }

  static T? _enumByName<T extends Enum>(Iterable<T> values, Object? raw) {
    if (raw is! String) return null;
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}
