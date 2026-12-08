/// Stable Nearby reference content. Selection is supplied separately to the
/// native cluster service, which removes only the selected feature from the
/// base channel and places it in its sparse selected source.
abstract final class NearbyPoiMapPresentation {
  static List<T> visibleItems<T>({
    required Iterable<T> items,
    required T? selected,
  }) {
    return items.toList(growable: false);
  }
}
