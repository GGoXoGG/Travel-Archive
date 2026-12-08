import '../../../place_map/domain/poi_display.dart';

int travelMapCollisionSortKey(
  PoiDisplay poi, {
  required bool selected,
  bool neutralPersonalState = false,
  required int priority,
}) {
  // `priority` already contains the immutable editorial base plus exactly one
  // bounded user-state/intent bonus. Do not classify personal state again.
  return -priority;
}
