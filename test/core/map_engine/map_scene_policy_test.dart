import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene.dart';

void main() {
  test('country scene is intentionally flat and sparse', () {
    const policy = MapScenePolicy.country();

    expect(policy.maximumPitch, 0);
    expect(policy.threeDimensionalMode, MapThreeDimensionalMode.disabled);
    expect(policy.labelDensity, MapLabelDensity.sparse);
    expect(
      policy.pitchForZoom(
        18,
        twoDimensional: false,
        reduceMotion: false,
        allowThreeDimensional: true,
      ),
      0,
    );
  });

  test('nearby adaptive pitch increases with detailed zoom', () {
    const policy = MapScenePolicy.nearby();

    final overview = policy.pitchForZoom(
      10,
      twoDimensional: false,
      reduceMotion: false,
      allowThreeDimensional: true,
    );
    final detail = policy.pitchForZoom(
      16,
      twoDimensional: false,
      reduceMotion: false,
      allowThreeDimensional: true,
    );

    expect(overview, 0);
    expect(detail, greaterThanOrEqualTo(42));
    expect(detail, lessThanOrEqualTo(policy.maximumPitch));
  });

  test('reduced motion and explicit 2D always flatten pitch', () {
    const policy = MapScenePolicy.city();

    expect(
      policy.pitchForZoom(
        16,
        twoDimensional: false,
        reduceMotion: true,
        allowThreeDimensional: true,
      ),
      0,
    );
    expect(
      policy.pitchForZoom(
        16,
        twoDimensional: true,
        reduceMotion: false,
        allowThreeDimensional: true,
      ),
      0,
    );
  });
}
