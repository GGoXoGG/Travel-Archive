import 'offline_map_models.dart';

class OfflineMapMeasurement {
  const OfflineMapMeasurement({
    required this.tileCount,
    required this.completedResourceBytes,
    required this.themeSelection,
    required this.providerVersion,
    required this.lightStyleVersion,
    required this.darkStyleVersion,
  });

  final int tileCount;
  final int completedResourceBytes;
  final OfflineThemeSelection themeSelection;
  final String providerVersion;
  final String lightStyleVersion;
  final String darkStyleVersion;

  bool matchesGraph({
    required String providerVersion,
    required String lightStyleVersion,
    required String darkStyleVersion,
    required OfflineThemeSelection themeSelection,
  }) =>
      this.providerVersion == providerVersion &&
      this.lightStyleVersion == lightStyleVersion &&
      this.darkStyleVersion == darkStyleVersion &&
      this.themeSelection == themeSelection &&
      tileCount > 0 &&
      completedResourceBytes > 0;
}

/// Versioned range model. It estimates the final MapLibre resource set, not
/// pre-download network traffic: the native cache can serve some resources but
/// the installed plugin has no reliable cache-served-byte counter.
class OfflineMapSizeEstimator {
  const OfflineMapSizeEstimator();

  static const modelVersion = 'openfreemap-z13-resource-range-v3';
  static const _seedMinBytesPerTile = 18 * 1024;
  static const _seedMaxBytesPerTile = 44 * 1024;
  static const _singleThemeMinimumOverheadBytes = 2 * 1024 * 1024;
  static const _singleThemeMaximumOverheadBytes = 5 * 1024 * 1024;
  static const _bothThemesMinimumOverheadBytes = 3 * 1024 * 1024;
  static const _bothThemesMaximumOverheadBytes = 9 * 1024 * 1024;

  OfflineMapSizeEstimate estimate({
    required OfflineTileCount tileCount,
    required Iterable<OfflineMapMeasurement> measurements,
    required String providerVersion,
    required String lightStyleVersion,
    required String darkStyleVersion,
    required bool includeIdeographs,
    required OfflineThemeSelection themeSelection,
  }) {
    final matching = measurements
        .where(
          (measurement) => measurement.matchesGraph(
            providerVersion: providerVersion,
            lightStyleVersion: lightStyleVersion,
            darkStyleVersion: darkStyleVersion,
            themeSelection: themeSelection,
          ),
        )
        .toList(growable: false);
    final ideographMin = includeIdeographs ? 2 * 1024 * 1024 : 0;
    final ideographMax = includeIdeographs ? 8 * 1024 * 1024 : 0;
    final minimumOverhead = themeSelection == OfflineThemeSelection.both
        ? _bothThemesMinimumOverheadBytes
        : _singleThemeMinimumOverheadBytes;
    final maximumOverhead = themeSelection == OfflineThemeSelection.both
        ? _bothThemesMaximumOverheadBytes
        : _singleThemeMaximumOverheadBytes;

    if (matching.isNotEmpty) {
      final rates =
          matching
              .map(
                (measurement) =>
                    measurement.completedResourceBytes / measurement.tileCount,
              )
              .toList(growable: false)
            ..sort();
      final median = rates[rates.length ~/ 2];
      // Historic completed region bytes are informative but can include a
      // different glyph set and native shared-resource accounting. Keep a
      // deliberately broad range rather than presenting false precision.
      final minBytes =
          (tileCount.totalUniqueBaseTiles * median * 0.72).round() +
          minimumOverhead +
          ideographMin;
      final maxBytes =
          (tileCount.totalUniqueBaseTiles * median * 1.38).round() +
          maximumOverhead +
          ideographMax;
      return OfflineMapSizeEstimate(
        estimatedMinBytes: minBytes,
        estimatedMaxBytes: maxBytes < minBytes ? minBytes : maxBytes,
        confidence: OfflineEstimateConfidence.modelled,
        modelVersion: modelVersion,
      );
    }

    return OfflineMapSizeEstimate(
      estimatedMinBytes:
          tileCount.totalUniqueBaseTiles * _seedMinBytesPerTile +
          minimumOverhead +
          ideographMin,
      estimatedMaxBytes:
          tileCount.totalUniqueBaseTiles * _seedMaxBytesPerTile +
          maximumOverhead +
          ideographMax,
      confidence: OfflineEstimateConfidence.conservative,
      modelVersion: modelVersion,
    );
  }
}
