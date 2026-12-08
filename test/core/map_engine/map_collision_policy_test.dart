import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/style/map_collision_policy.dart';

void main() {
  test('City collision hierarchy is explicit and strictly increasing', () {
    final ranks = MapCollisionPolicy.cityLayerClassOrder
        .map((value) => MapCollisionPolicy.directiveFor(value).rank)
        .toList();
    expect(ranks, orderedEquals(<int>[300, 800, 1000]));
  });

  test(
    'selected is required while personal still participates in placement',
    () {
      final selected = MapCollisionPolicy.directiveFor(
        MapCollisionClass.selected,
      );
      final personal = MapCollisionPolicy.directiveFor(
        MapCollisionClass.personal,
      );
      expect(selected.textAllowOverlap, isTrue);
      expect(selected.textIgnorePlacement, isTrue);
      expect(
        personal.rank,
        greaterThan(
          MapCollisionPolicy.directiveFor(MapCollisionClass.reference).rank,
        ),
      );
      expect(personal.textIgnorePlacement, isFalse);
    },
  );
}
