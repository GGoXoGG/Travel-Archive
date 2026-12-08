import 'dart:math';

/// Grid-based spatial clustering for map markers.
/// No external dependencies — pure Dart math.
class ClusterHelper {
  /// Cluster points into groups based on zoom level.
  /// Returns a mix of single points and cluster groups.
  static List<ClusterOrPoint<T>> cluster<T>({
    required List<T> items,
    required double Function(T) getLat,
    required double Function(T) getLng,
    required double zoom,
    double clusterRadiusPx = 60, // pixels
  }) {
    if (items.isEmpty) return [];
    if (items.length <= 3) {
      return items
          .map((i) => ClusterOrPoint.single(i, getLat(i), getLng(i)))
          .toList();
    }

    // Grid size in degrees (larger grid = more clustering at low zoom)
    final gridSize = clusterRadiusPx / pow(2, zoom) * 0.5;
    final Map<String, _GridCell<T>> grid = {};

    for (final item in items) {
      final lat = getLat(item);
      final lng = getLng(item);
      final cellX = (lng / gridSize).floor();
      final cellY = (lat / gridSize).floor();
      final key = '$cellX:$cellY';

      grid.putIfAbsent(key, () => _GridCell(cellX, cellY));
      grid[key]!.items.add(item);
      grid[key]!.totalLat += lat;
      grid[key]!.totalLng += lng;
    }

    final result = <ClusterOrPoint<T>>[];
    for (final cell in grid.values) {
      if (cell.items.length == 1) {
        final item = cell.items.first;
        result.add(ClusterOrPoint.single(item, getLat(item), getLng(item)));
      } else {
        result.add(
          ClusterOrPoint.cluster(
            cell.items,
            cell.totalLat / cell.items.length,
            cell.totalLng / cell.items.length,
          ),
        );
      }
    }

    return result;
  }
}

class _GridCell<T> {
  final int x, y;
  final List<T> items = [];
  double totalLat = 0;
  double totalLng = 0;
  _GridCell(this.x, this.y);
}

/// Either a single point or a cluster of multiple points.
class ClusterOrPoint<T> {
  final List<T> items;
  final double lat;
  final double lng;
  final bool isCluster;

  ClusterOrPoint._({
    required this.items,
    required this.lat,
    required this.lng,
    required this.isCluster,
  });

  factory ClusterOrPoint.single(T item, double lat, double lng) =>
      ClusterOrPoint._(items: [item], lat: lat, lng: lng, isCluster: false);

  factory ClusterOrPoint.cluster(List<T> items, double lat, double lng) =>
      ClusterOrPoint._(items: items, lat: lat, lng: lng, isCluster: true);

  int get count => items.length;
  T get first => items.first;
}
