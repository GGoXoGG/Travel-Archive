import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_pane_geometry.dart';

void main() {
  test('Nearby uses actual region after rail and preserves minimum map', () {
    expect(nearbyResultsPaneWidth(const Size(392, 850), shortWindow: false), 0);
    expect(
      nearbyResultsPaneWidth(const Size(600 - 96, 900), shortWindow: false),
      0,
    );
    expect(
      nearbyResultsPaneWidth(const Size(820 - 96, 1180), shortWindow: false),
      0,
    );
    expect(
      nearbyResultsPaneWidth(const Size(850, 392), shortWindow: true),
      inInclusiveRange(300, 360),
    );
    expect(nearbyResultsPaneWidth(const Size(568, 320), shortWindow: true), 0);
    expect(
      nearbyResultsPaneWidth(const Size(1374 - 96, 866), shortWindow: false),
      inInclusiveRange(320, 420),
    );
  });
}
