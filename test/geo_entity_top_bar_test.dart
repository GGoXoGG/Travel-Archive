import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/widgets/geo_entity_top_bar.dart';

void main() {
  test('collapse controller uses hysteresis around the hero threshold', () {
    final controller = GeoEntityTitleCollapseController(
      threshold: 100,
      hysteresis: 10,
    );
    expect(controller.collapsed, isFalse);
    controller.update(109);
    expect(controller.collapsed, isFalse);
    controller.update(111);
    expect(controller.collapsed, isTrue);
    controller.update(91);
    expect(controller.collapsed, isTrue);
    controller.update(89);
    expect(controller.collapsed, isFalse);
  });
}
