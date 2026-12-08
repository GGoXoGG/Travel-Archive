import 'dart:math' as math;

import 'offline_map_models.dart';

/// Deterministic Web-Mercator tile coverage. It counts canonical source URLs
/// and effective source zooms, not Light/Dark region definitions, so shared
/// vector resources stay one logical base-tile budget.
class OfflineTileCountCalculator {
  const OfflineTileCountCalculator();

  OfflineTileCount calculate({
    required OfflineDestinationBounds bounds,
    required int minZoom,
    required int maxZoom,
    required Iterable<OfflineTileSource> sources,
    required bool includeIdeographs,
  }) {
    if (!bounds.isGeographicallyValid || minZoom < 0 || maxZoom < minZoom) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.invalidDestinationBounds,
      );
    }

    final canonicalSources = <String, OfflineTileSource>{};
    for (final source in sources) {
      if (source.minZoom < 0 || source.maxZoom < source.minZoom) continue;
      // Identical URL + source zoom constraints describe one cache resource
      // graph even if both styles declare it under different source IDs.
      final key = '${source.canonicalUrl}|${source.minZoom}|${source.maxZoom}';
      canonicalSources.putIfAbsent(key, () => source);
    }
    if (canonicalSources.isEmpty) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.estimateFailed,
      );
    }

    final allResourceKeys = <String>{};
    final requestedByZoom = <int, int>{};
    final newlyIntroducedByZoom = <int, int>{};
    for (
      var requestedZoom = minZoom;
      requestedZoom <= maxZoom;
      requestedZoom += 1
    ) {
      final requestedKeys = <String>{};
      for (final source in canonicalSources.values) {
        final clipped = _intersect(bounds, source.bounds);
        if (clipped == null) continue;
        final effectiveZoom = requestedZoom.clamp(
          source.minZoom,
          source.maxZoom,
        );
        final tiles = _tilesAtZoom(clipped, effectiveZoom);
        for (final coordinate in tiles) {
          requestedKeys.add(
            '${source.canonicalUrl}|$effectiveZoom/${coordinate.$1}/${coordinate.$2}',
          );
        }
      }
      requestedByZoom[requestedZoom] = requestedKeys.length;
      final before = allResourceKeys.length;
      allResourceKeys.addAll(requestedKeys);
      newlyIntroducedByZoom[requestedZoom] = allResourceKeys.length - before;
    }

    // Two style documents, theme-specific sprite files, and only the glyph
    // ranges the selected locale needs. This is an estimate, never tile data.
    final styleResources = includeIdeographs ? 16 : 10;
    return OfflineTileCount(
      requestedTilesByZoom: Map<int, int>.unmodifiable(requestedByZoom),
      newUniqueBaseTilesByZoom: Map<int, int>.unmodifiable(
        newlyIntroducedByZoom,
      ),
      totalUniqueBaseTiles: allResourceKeys.length,
      styleResourceCountEstimate: styleResources,
      sourceCount: canonicalSources.length,
      confidenceNote:
          'web-mercator-canonical-source-v1; source-max-zoom is respected',
    );
  }

  OfflineDestinationBounds? _intersect(
    OfflineDestinationBounds requested,
    OfflineDestinationBounds? sourceBounds,
  ) {
    if (sourceBounds == null) return requested;
    final south = math.max(requested.south, sourceBounds.south);
    final west = math.max(requested.west, sourceBounds.west);
    final north = math.min(requested.north, sourceBounds.north);
    final east = math.min(requested.east, sourceBounds.east);
    if (south >= north || west >= east) return null;
    return OfflineDestinationBounds(
      south: south,
      west: west,
      north: north,
      east: east,
    );
  }

  Set<(int, int)> _tilesAtZoom(OfflineDestinationBounds bounds, int zoom) {
    final tileCount = 1 << zoom;
    final minX = _minimumTileX(bounds.west, tileCount);
    final maxX = _maximumTileX(bounds.east, tileCount);
    final minY = _minimumTileY(bounds.north, tileCount);
    final maxY = _maximumTileY(bounds.south, tileCount);
    final result = <(int, int)>{};
    for (var x = minX; x <= maxX; x += 1) {
      for (var y = minY; y <= maxY; y += 1) {
        result.add((x, y));
      }
    }
    return result;
  }

  int _minimumTileX(double longitude, int tileCount) =>
      _projectX(longitude, tileCount).floor().clamp(0, tileCount - 1);

  int _maximumTileX(double longitude, int tileCount) =>
      (_projectX(longitude, tileCount).ceil() - 1).clamp(0, tileCount - 1);

  int _minimumTileY(double latitude, int tileCount) =>
      _projectY(latitude, tileCount).floor().clamp(0, tileCount - 1);

  int _maximumTileY(double latitude, int tileCount) =>
      (_projectY(latitude, tileCount).ceil() - 1).clamp(0, tileCount - 1);

  double _projectX(double longitude, int tileCount) =>
      (longitude + 180) / 360 * tileCount;

  double _projectY(double latitude, int tileCount) {
    final radians = latitude * math.pi / 180;
    final mercatorY = math.log(math.tan(math.pi / 4 + radians / 2));
    return (1 - mercatorY / math.pi) / 2 * tileCount;
  }
}
