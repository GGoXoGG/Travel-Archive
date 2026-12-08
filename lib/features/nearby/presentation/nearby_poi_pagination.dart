/// Small, presentation-only paginator for Nearby's compact POI selector.
///
/// A page may contain up to three entries. The final page intentionally keeps
/// its real item count so one and two result pages can use their dedicated
/// full-width and two-column layouts instead of empty grid slots.
abstract final class NearbyPoiPagination {
  static List<List<T>> pagesOf<T>(Iterable<T> items, {int pageSize = 3}) {
    assert(pageSize > 0);
    final source = items.toList(growable: false);
    if (source.isEmpty) return <List<T>>[];

    return [
      for (var start = 0; start < source.length; start += pageSize)
        source.skip(start).take(pageSize).toList(growable: false),
    ];
  }
}
