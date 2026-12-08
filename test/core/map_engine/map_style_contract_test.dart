import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/style/map_style_contract.dart';
import 'package:travel_archive/core/services/map_style_config.dart';

void main() {
  test('current style contract owns source, layers, and attribution', () {
    const contract = MapStyleConfig.currentContract;

    expect(contract.id, 'openfreemap-openmaptiles-v1');
    expect(contract.vectorSourceId, 'openmaptiles');
    expect(contract.poiSourceLayer, 'poi');
    expect(contract.buildingSourceLayer, AppMapStyleLayers.buildingSourceLayer);
    expect(contract.buildingLayerId, AppMapStyleLayers.buildingLayerId);
    expect(contract.attribution, contains('OpenStreetMap'));
    expect(contract.capabilities.vectorTiles, isTrue);
    expect(contract.capabilities.satellite, isFalse);
  });

  test('theme resolution is delegated to the versioned contract', () {
    expect(
      MapStyleConfig.styleUrlFor(MapTheme.light),
      MapStyleConfig.currentContract.lightStyle,
    );
    expect(
      MapStyleConfig.styleUrlFor(MapTheme.dark),
      MapStyleConfig.currentContract.darkStyle,
    );
  });
}
