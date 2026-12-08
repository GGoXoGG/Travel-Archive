import 'map_engine_mode.dart';

class MapEnginePolicy {
  final MapEngineMode mode;
  final int maxPoiFeatures;
  final bool allowFlutterOverlayMarkers;
  final bool allowRuntimeStyleMutation;
  final bool allowQueryRenderedFeaturesOnTapOnly;
  final bool allowSourceUpdateDuringCameraMove;
  final Duration sourceUpdateDebounce;
  final Duration cameraIdleTrailingDelay;
  final bool enableVerboseLogs;
  final String labelMode;
  final String clusteringMode;
  final String tapMode;

  const MapEnginePolicy({
    required this.mode,
    required this.maxPoiFeatures,
    required this.allowFlutterOverlayMarkers,
    required this.allowRuntimeStyleMutation,
    required this.allowQueryRenderedFeaturesOnTapOnly,
    required this.allowSourceUpdateDuringCameraMove,
    required this.sourceUpdateDebounce,
    required this.cameraIdleTrailingDelay,
    required this.enableVerboseLogs,
    required this.labelMode,
    required this.clusteringMode,
    required this.tapMode,
  });

  const MapEnginePolicy.travelPlace()
    : this(
        mode: MapEngineMode.travelPlace,
        maxPoiFeatures: 300,
        allowFlutterOverlayMarkers: false,
        allowRuntimeStyleMutation: false,
        allowQueryRenderedFeaturesOnTapOnly: true,
        allowSourceUpdateDuringCameraMove: false,
        sourceUpdateDebounce: const Duration(milliseconds: 80),
        cameraIdleTrailingDelay: const Duration(milliseconds: 120),
        enableVerboseLogs: false,
        labelMode: 'existing',
        clusteringMode: 'disabled',
        tapMode: 'nativePoiHitbox',
      );

  const MapEnginePolicy.city()
    : this(
        mode: MapEngineMode.city,
        maxPoiFeatures: 300,
        allowFlutterOverlayMarkers: false,
        allowRuntimeStyleMutation: true,
        allowQueryRenderedFeaturesOnTapOnly: true,
        allowSourceUpdateDuringCameraMove: false,
        sourceUpdateDebounce: const Duration(milliseconds: 80),
        cameraIdleTrailingDelay: const Duration(milliseconds: 120),
        enableVerboseLogs: false,
        labelMode: 'existing',
        clusteringMode: 'existing',
        tapMode: 'existing',
      );

  const MapEnginePolicy.nearby()
    : this(
        mode: MapEngineMode.nearby,
        maxPoiFeatures: 320,
        allowFlutterOverlayMarkers: false,
        allowRuntimeStyleMutation: true,
        allowQueryRenderedFeaturesOnTapOnly: true,
        allowSourceUpdateDuringCameraMove: false,
        sourceUpdateDebounce: const Duration(milliseconds: 120),
        cameraIdleTrailingDelay: const Duration(milliseconds: 160),
        enableVerboseLogs: false,
        labelMode: 'native-density-budget',
        clusteringMode: 'native-geojson',
        tapMode: 'native-feature-hitbox',
      );

  const MapEnginePolicy.country()
    : this(
        mode: MapEngineMode.country,
        maxPoiFeatures: 220,
        allowFlutterOverlayMarkers: false,
        allowRuntimeStyleMutation: true,
        allowQueryRenderedFeaturesOnTapOnly: true,
        allowSourceUpdateDuringCameraMove: false,
        sourceUpdateDebounce: const Duration(milliseconds: 80),
        cameraIdleTrailingDelay: const Duration(milliseconds: 120),
        enableVerboseLogs: false,
        labelMode: 'native-density-budget',
        clusteringMode: 'native-geojson',
        tapMode: 'native-feature-hitbox',
      );

  @override
  bool operator ==(Object other) {
    return other is MapEnginePolicy &&
        other.mode == mode &&
        other.maxPoiFeatures == maxPoiFeatures &&
        other.allowFlutterOverlayMarkers == allowFlutterOverlayMarkers &&
        other.allowRuntimeStyleMutation == allowRuntimeStyleMutation &&
        other.allowQueryRenderedFeaturesOnTapOnly ==
            allowQueryRenderedFeaturesOnTapOnly &&
        other.allowSourceUpdateDuringCameraMove ==
            allowSourceUpdateDuringCameraMove &&
        other.sourceUpdateDebounce == sourceUpdateDebounce &&
        other.cameraIdleTrailingDelay == cameraIdleTrailingDelay &&
        other.enableVerboseLogs == enableVerboseLogs &&
        other.labelMode == labelMode &&
        other.clusteringMode == clusteringMode &&
        other.tapMode == tapMode;
  }

  @override
  int get hashCode => Object.hash(
    mode,
    maxPoiFeatures,
    allowFlutterOverlayMarkers,
    allowRuntimeStyleMutation,
    allowQueryRenderedFeaturesOnTapOnly,
    allowSourceUpdateDuringCameraMove,
    sourceUpdateDebounce,
    cameraIdleTrailingDelay,
    enableVerboseLogs,
    labelMode,
    clusteringMode,
    tapMode,
  );
}
