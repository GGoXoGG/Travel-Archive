import '../services/map_style_config.dart';
import 'offline_map_models.dart';

/// Build-time capability gate. It contains no device identifier, remote
/// configuration fetch, telemetry or automatic prefetch behaviour.
abstract final class OpenFreeMapOfflinePolicy {
  static const offlineMinZoom = 10.0;
  // Keep the offline city profile at the established z13 ceiling. The live
  // provider can serve z14 vector tiles, but including that last zoom roughly
  // quadruples the tile count for the same footprint.
  static const offlineMaxZoom = 13.0;
  static const perCitySoftTileCap = 2500;
  static const perCityHardTileCap = 3000;
  static const globalNativeTileLimit = 6000;
  static const maxRequests = 4;
  static const maxRequestsPerHost = 2;
  static const minimumFreeStorageReserveBytes = 32 * 1024 * 1024;

  /// Public OpenFreeMap downloads are limited to 50 decimal megabytes.
  /// Use the upper estimate when deciding whether a region can be downloaded.
  static const maxCityPackageBytes = 50 * 1000 * 1000;
  static const provider = 'openfreemap';
  static const providerVersion = 'openmaptiles-3.16.0';
  static const releasePolicy = 'bounded-user-initiated-v1';

  static OpenFreeMapOfflineCapability get capability {
    if (!bool.fromEnvironment(
      'OPENFREEMAP_OFFLINE_ENABLED',
      defaultValue: true,
    )) {
      return OpenFreeMapOfflineCapability.temporarilyDisabled;
    }
    return OpenFreeMapOfflineCapability.enabled;
  }

  static bool allowsHost(Uri? uri) =>
      uri != null &&
      uri.scheme == 'https' &&
      uri.host == OpenFreeMapResourceGraph.host;
}

/// This is the single canonical graph used by both the online style resolver
/// and offline definitions.  The app never appends a cache-busting query
/// parameter and never translates a style URL into a second tile URL.
abstract final class OpenFreeMapResourceGraph {
  static const host = 'tiles.openfreemap.org';
  static const tileJsonUrl = 'https://tiles.openfreemap.org/planet';
  static const vectorTemplateVersion = '20260621_080001_pt';
  static const vectorTemplate =
      'https://tiles.openfreemap.org/planet/$vectorTemplateVersion/{z}/{x}/{y}.pbf';
  static const naturalEarthTemplate =
      'https://tiles.openfreemap.org/natural_earth/ne2sr/{z}/{x}/{y}.png';
  static const spriteUrl = 'https://tiles.openfreemap.org/sprites/ofm_f384/ofm';
  static const glyphUrl =
      'https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf';
  static const lightStyleVersion = 'liberty-current';
  static const darkStyleVersion = 'dark-current';

  /// The live TileJSON advertises z14 as its vector-source ceiling. The
  /// deliberately smaller offline profile stops at z13; the online City
  /// camera may still use the live z14 source and zoom to 18.
  static const activeTiledSources = <OfflineTileSource>[
    OfflineTileSource(
      id: 'openmaptiles-vector',
      canonicalUrl: tileJsonUrl,
      minZoom: 0,
      maxZoom: 14,
    ),
    OfflineTileSource(
      id: 'natural-earth-raster',
      canonicalUrl: naturalEarthTemplate,
      minZoom: 0,
      maxZoom: 6,
    ),
  ];

  static const attribution =
      '© OpenStreetMap contributors · © OpenMapTiles · OpenFreeMap';

  static bool isCanonicalUrl(String value) {
    final uri = Uri.tryParse(value);
    return OpenFreeMapOfflinePolicy.allowsHost(uri);
  }
}

/// Native offline-region APIs require a network-addressable style URL. The
/// interactive renderer uses Travel Archive's pinned asset copy, while downloads
/// intentionally resolve to the manifest's corresponding upstream resource.
class OfflineMapStyleResolver {
  const OfflineMapStyleResolver();

  String styleUrlFor(OfflineThemeVariant theme) => switch (theme) {
    OfflineThemeVariant.light => MapStyleConfig.openFreeMapLibertyStyleUrl,
    OfflineThemeVariant.dark => MapStyleConfig.openFreeMapDarkStyleUrl,
  };

  String styleVersionFor(OfflineThemeVariant theme) => switch (theme) {
    OfflineThemeVariant.light => OpenFreeMapResourceGraph.lightStyleVersion,
    OfflineThemeVariant.dark => OpenFreeMapResourceGraph.darkStyleVersion,
  };

  bool includeIdeographsForLocale(String languageCode) {
    switch (MapStyleConfig.normalizeLabelLocale(languageCode)) {
      case 'ja':
      case 'ko':
      case 'zh':
        return true;
      default:
        return false;
    }
  }
}
