import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/style/city_disclosure_scale.dart';

void main() {
  test('small semantic threshold oscillations do not thrash tiers', () {
    var tier = CitySemanticZoomTier.district.index;
    for (final zoom in <double>[13.49, 13.53, 13.47, 13.56, 13.45]) {
      tier = CityDisclosureHysteresis.resolveTierIndex(
        zoom,
        currentTierIndex: tier,
      );
      expect(tier, CitySemanticZoomTier.district.index);
    }
    tier = CityDisclosureHysteresis.resolveTierIndex(
      13.61,
      currentTierIndex: tier,
    );
    expect(tier, CitySemanticZoomTier.neighborhood.index);
  });

  test('restoration and large jumps resolve directly', () {
    expect(
      CityDisclosureHysteresis.resolveTierIndex(
        17.2,
        currentTierIndex: CitySemanticZoomTier.overview.index,
        restoration: true,
      ),
      CitySemanticZoomTier.immersive.index,
    );
  });
}
