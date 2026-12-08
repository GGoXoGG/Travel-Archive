import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/map_style_config.dart';

void main() {
  test('light and dark styles use the OpenFreeMap host', () {
    expect(
      Uri.parse(MapStyleConfig.openFreeMapLibertyStyleUrl).host,
      'tiles.openfreemap.org',
    );
    expect(
      Uri.parse(MapStyleConfig.openFreeMapDarkStyleUrl).host,
      'tiles.openfreemap.org',
    );
  });

  test('runtime style selection uses version-owned theme artifacts', () {
    expect(
      MapStyleConfig.styleUrlFor(MapTheme.light),
      MapStyleConfig.memoryMapLibertyStyleAsset,
    );
    expect(
      MapStyleConfig.styleUrlFor(MapTheme.dark),
      MapStyleConfig.memoryMapDarkStyleAsset,
    );
  });
}
