import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene_restoration.dart';
import 'package:travel_archive/core/map_engine/viewport/map_sheet_padding.dart';

void main() {
  test('expanded sheet always preserves the minimum visible map area', () {
    const contract = MapSheetLayoutContract(minimumVisibleMapHeight: 160);

    final height = contract.heightFor(
      detent: MapSheetDetent.expanded,
      viewportHeight: 700,
      bottomSafeArea: 24,
    );

    expect(height, lessThanOrEqualTo(540));
  });

  test('nearest detent uses stable semantic snap points', () {
    const contract = MapSheetLayoutContract();

    expect(contract.nearestDetent(0.17), MapSheetDetent.collapsed);
    expect(contract.nearestDetent(0.27), MapSheetDetent.selected);
    expect(contract.nearestDetent(0.55), MapSheetDetent.half);
    expect(contract.nearestDetent(0.88), MapSheetDetent.expanded);
  });

  test('keyboard inset is centralized with safe area and sheet occupancy', () {
    const contract = MapSheetLayoutContract();

    final insets = contract.insetsFor(
      detent: MapSheetDetent.collapsed,
      viewportHeight: 800,
      topSafeArea: 28,
      bottomSafeArea: 32,
      headerHeight: 64,
      keyboardInset: 420,
    );

    // The keyboard is taller than the collapsed sheet, so selected content
    // cannot be focused under the active input surface.
    expect(insets.bottom, 468);
    expect(insets.top, 92);
  });
}
