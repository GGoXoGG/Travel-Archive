import '../core/map_engine_mode.dart';
import '../style/city_disclosure_scale.dart';

enum MapSceneKind { country, city, nearby }

enum MapLabelDensity { sparse, balanced, rich }

enum MapThreeDimensionalMode { disabled, adaptive, preferred }

class MapScenePolicy {
  final MapSceneKind scene;
  final double minZoom;
  final double maxZoom;
  final double initialZoom;
  final double initialPitch;
  final double maximumPitch;
  final bool clusteringEnabled;
  final bool viewportQueryEnabled;
  final bool userLocationEnabled;
  final MapLabelDensity labelDensity;
  final MapThreeDimensionalMode threeDimensionalMode;
  final int maximumFeatures;

  const MapScenePolicy({
    required this.scene,
    required this.minZoom,
    required this.maxZoom,
    required this.initialZoom,
    required this.initialPitch,
    required this.maximumPitch,
    required this.clusteringEnabled,
    required this.viewportQueryEnabled,
    required this.userLocationEnabled,
    required this.labelDensity,
    required this.threeDimensionalMode,
    required this.maximumFeatures,
  });

  const MapScenePolicy.country()
    : this(
        scene: MapSceneKind.country,
        minZoom: 2.5,
        maxZoom: 12,
        initialZoom: 5.5,
        initialPitch: 0,
        maximumPitch: 0,
        clusteringEnabled: true,
        viewportQueryEnabled: false,
        userLocationEnabled: false,
        labelDensity: MapLabelDensity.sparse,
        threeDimensionalMode: MapThreeDimensionalMode.disabled,
        maximumFeatures: 220,
      );

  const MapScenePolicy.city()
    : this(
        scene: MapSceneKind.city,
        minZoom: 8,
        maxZoom: 20,
        initialZoom: 12.5,
        initialPitch: 34,
        maximumPitch: 52,
        clusteringEnabled: true,
        viewportQueryEnabled: true,
        userLocationEnabled: true,
        labelDensity: MapLabelDensity.balanced,
        threeDimensionalMode: MapThreeDimensionalMode.adaptive,
        maximumFeatures: 420,
      );

  const MapScenePolicy.nearby()
    : this(
        scene: MapSceneKind.nearby,
        minZoom: 3,
        maxZoom: 20,
        initialZoom: 15,
        initialPitch: 55,
        maximumPitch: 56,
        clusteringEnabled: true,
        viewportQueryEnabled: true,
        userLocationEnabled: true,
        labelDensity: MapLabelDensity.rich,
        threeDimensionalMode: MapThreeDimensionalMode.preferred,
        maximumFeatures: 320,
      );

  factory MapScenePolicy.forScene(MapSceneKind scene) {
    return switch (scene) {
      MapSceneKind.country => const MapScenePolicy.country(),
      MapSceneKind.city => const MapScenePolicy.city(),
      MapSceneKind.nearby => const MapScenePolicy.nearby(),
    };
  }

  factory MapScenePolicy.forEngineMode(MapEngineMode mode) {
    return switch (mode) {
      MapEngineMode.country => const MapScenePolicy.country(),
      MapEngineMode.city ||
      MapEngineMode.travelPlace => const MapScenePolicy.city(),
      MapEngineMode.nearby => const MapScenePolicy.nearby(),
    };
  }

  double pitchForZoom(
    double zoom, {
    required bool twoDimensional,
    required bool reduceMotion,
    required bool allowThreeDimensional,
  }) {
    if (scene == MapSceneKind.country ||
        twoDimensional ||
        reduceMotion ||
        !allowThreeDimensional) {
      return 0;
    }

    final normalizedZoom = zoom.clamp(minZoom, maxZoom).toDouble();
    if (scene == MapSceneKind.city) {
      if (normalizedZoom < CityDisclosureScale.districtMinZoom) return 0;
      if (normalizedZoom < CityDisclosureScale.neighborhoodMinZoom) {
        return ((normalizedZoom - CityDisclosureScale.districtMinZoom) /
                (CityDisclosureScale.neighborhoodMinZoom -
                    CityDisclosureScale.districtMinZoom) *
                28)
            .clamp(0, maximumPitch)
            .toDouble();
      }
      return (28 +
              (normalizedZoom - CityDisclosureScale.neighborhoodMinZoom) * 8)
          .clamp(0, maximumPitch)
          .toDouble();
    }

    if (normalizedZoom < 11.5) return 0;
    if (normalizedZoom < 13.5) {
      return (15 + (normalizedZoom - 11.5) / 2 * 20)
          .clamp(0, maximumPitch)
          .toDouble();
    }
    return 55.0.clamp(0, maximumPitch).toDouble();
  }

  MapScenePolicy constrainedForLowCapability() {
    return MapScenePolicy(
      scene: scene,
      minZoom: minZoom,
      maxZoom: maxZoom,
      initialZoom: initialZoom,
      initialPitch: scene == MapSceneKind.country ? 0 : 24,
      maximumPitch: scene == MapSceneKind.country ? 0 : 32,
      clusteringEnabled: clusteringEnabled,
      viewportQueryEnabled: viewportQueryEnabled,
      userLocationEnabled: userLocationEnabled,
      labelDensity: MapLabelDensity.sparse,
      threeDimensionalMode: scene == MapSceneKind.country
          ? MapThreeDimensionalMode.disabled
          : MapThreeDimensionalMode.adaptive,
      maximumFeatures: (maximumFeatures * 0.65).round(),
    );
  }
}
