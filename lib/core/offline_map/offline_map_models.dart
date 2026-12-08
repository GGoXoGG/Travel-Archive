import 'dart:convert';

import 'package:crypto/crypto.dart';

/// The application-level state of one logical city.  A city remains one item
/// in the product even though MapLibre stores a native region for each theme.
enum OfflineDestinationState {
  notDownloaded,
  estimating,
  ready,
  downloadingActiveTheme,
  downloadingOtherTheme,
  paused,
  completed,
  partial,
  repairRequired,
  failed,
  deleting,
}

enum OfflineDestinationFailureCode {
  invalidDestinationBounds,
  regionTooLarge,
  tileLimitExceeded,
  estimateFailed,
  insufficientStorage,
  wifiRequired,
  networkUnavailable,
  providerDisabled,
  providerUnavailable,
  downloadFailed,
  downloadPaused,
  pauseFailed,
  resumeFailed,
  downloadCancelled,
  nativeRegionMissing,
  partialThemeCoverage,
  repairRequired,
  deleteFailed,
  storageReconciliationFailed,
  unknown,
}

enum OfflineThemeVariant { light, dark }

/// The product exposes a deliberate storage choice. Vector tiles remain
/// canonical and shareable in MapLibre's native database; selecting both only
/// asks MapLibre to retain the second style graph as well.
enum OfflineThemeSelection { light, dark, both }

extension OfflineThemeSelectionX on OfflineThemeSelection {
  List<OfflineThemeVariant> get themes => switch (this) {
    OfflineThemeSelection.light => const [OfflineThemeVariant.light],
    OfflineThemeSelection.dark => const [OfflineThemeVariant.dark],
    OfflineThemeSelection.both => const [
      OfflineThemeVariant.light,
      OfflineThemeVariant.dark,
    ],
  };

  bool contains(OfflineThemeVariant theme) => themes.contains(theme);

  OfflineThemeSelection union(OfflineThemeSelection other) {
    final light =
        contains(OfflineThemeVariant.light) ||
        other.contains(OfflineThemeVariant.light);
    final dark =
        contains(OfflineThemeVariant.dark) ||
        other.contains(OfflineThemeVariant.dark);
    if (light && dark) return OfflineThemeSelection.both;
    return light ? OfflineThemeSelection.light : OfflineThemeSelection.dark;
  }

  List<OfflineThemeVariant> orderedFor(OfflineThemeVariant activeTheme) {
    final selected = themes;
    if (!selected.contains(activeTheme)) return selected;
    return <OfflineThemeVariant>[
      activeTheme,
      ...selected.where((theme) => theme != activeTheme),
    ];
  }
}

enum OfflineEstimateConfidence { measured, modelled, conservative }

enum OfflineNetworkKind { wifi, mobile, offline, unknown }

enum OpenFreeMapOfflineCapability {
  enabled,
  temporarilyDisabled,
  providerPolicyBlocked,
  providerUnavailable,
}

class OfflineMapException implements Exception {
  const OfflineMapException(this.code, {this.cause});

  final OfflineDestinationFailureCode code;
  final Object? cause;

  @override
  String toString() => 'OfflineMapException($code)';
}

/// A compact, antimeridian-safe city rectangle.  The bounded product policy
/// intentionally rejects a wrapping rectangle instead of silently turning it
/// into a world-sized region.
class OfflineDestinationBounds {
  const OfflineDestinationBounds({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  final double south;
  final double west;
  final double north;
  final double east;

  double get latitudeSpan => north - south;
  double get longitudeSpan => east - west;
  double get latitudeCenter => (south + north) / 2;
  double get longitudeCenter => (west + east) / 2;

  bool get isFinite =>
      south.isFinite && west.isFinite && north.isFinite && east.isFinite;

  bool get isGeographicallyValid =>
      isFinite &&
      south >= -85.05112878 &&
      north <= 85.05112878 &&
      west >= -180 &&
      east <= 180 &&
      south < north &&
      west < east;

  String get canonicalJson => jsonEncode(<String, double>{
    'south': _round(south),
    'west': _round(west),
    'north': _round(north),
    'east': _round(east),
  });

  String get deterministicHash =>
      sha256.convert(utf8.encode(canonicalJson)).toString();

  OfflineDestinationBounds scaleAboutCenter(double factor) {
    assert(factor > 0);
    final halfLat = latitudeSpan * factor / 2;
    final halfLon = longitudeSpan * factor / 2;
    return OfflineDestinationBounds(
      south: (latitudeCenter - halfLat).clamp(-85.05112878, 85.05112878),
      west: (longitudeCenter - halfLon).clamp(-180.0, 180.0),
      north: (latitudeCenter + halfLat).clamp(-85.05112878, 85.05112878),
      east: (longitudeCenter + halfLon).clamp(-180.0, 180.0),
    );
  }

  Map<String, double> toJson() => <String, double>{
    'south': south,
    'west': west,
    'north': north,
    'east': east,
  };

  static OfflineDestinationBounds fromJson(String value) {
    final json = Map<String, dynamic>.from(jsonDecode(value) as Map);
    return OfflineDestinationBounds(
      south: (json['south'] as num).toDouble(),
      west: (json['west'] as num).toDouble(),
      north: (json['north'] as num).toDouble(),
      east: (json['east'] as num).toDouble(),
    );
  }

  static double _round(double value) =>
      (value * 1000000).roundToDouble() / 1000000;

  @override
  bool operator ==(Object other) =>
      other is OfflineDestinationBounds &&
      other.south == south &&
      other.west == west &&
      other.north == north &&
      other.east == east;

  @override
  int get hashCode => Object.hash(south, west, north, east);
}

class OfflineDestinationCoverage {
  const OfflineDestinationCoverage({
    required this.destinationId,
    required this.destinationName,
    required this.bounds,
    required this.source,
    this.wasReducedToBudget = false,
  });

  final String destinationId;
  final String destinationName;

  final OfflineDestinationBounds bounds;
  final String source;
  final bool wasReducedToBudget;

  String get boundsHash => bounds.deterministicHash;

  OfflineDestinationCoverage copyWith({
    OfflineDestinationBounds? bounds,
    String? source,
    bool? wasReducedToBudget,
  }) => OfflineDestinationCoverage(
    destinationId: destinationId,
    destinationName: destinationName,
    bounds: bounds ?? this.bounds,
    source: source ?? this.source,
    wasReducedToBudget: wasReducedToBudget ?? this.wasReducedToBudget,
  );
}

class OfflineTileSource {
  const OfflineTileSource({
    required this.id,
    required this.canonicalUrl,
    required this.minZoom,
    required this.maxZoom,
    this.bounds,
  });

  final String id;
  final String canonicalUrl;
  final int minZoom;
  final int maxZoom;
  final OfflineDestinationBounds? bounds;
}

class OfflineTileCount {
  const OfflineTileCount({
    required this.requestedTilesByZoom,
    required this.newUniqueBaseTilesByZoom,
    required this.totalUniqueBaseTiles,
    required this.styleResourceCountEstimate,
    required this.sourceCount,
    required this.confidenceNote,
  });

  /// Tile requests induced by each requested zoom. A source whose max zoom is
  /// lower than the profile can legitimately report an already-known parent
  /// tile here.
  final Map<int, int> requestedTilesByZoom;

  /// New canonical resources first introduced at each requested zoom. Their
  /// sum is [totalUniqueBaseTiles], so shared light/dark source URLs are not
  /// counted twice.
  final Map<int, int> newUniqueBaseTilesByZoom;
  final int totalUniqueBaseTiles;
  final int styleResourceCountEstimate;
  final int sourceCount;
  final String confidenceNote;

  int get totalEstimatedResources =>
      totalUniqueBaseTiles + styleResourceCountEstimate;
}

class OfflineMapSizeEstimate {
  const OfflineMapSizeEstimate({
    required this.estimatedMinBytes,
    required this.estimatedMaxBytes,
    required this.confidence,
    required this.modelVersion,
  });

  final int estimatedMinBytes;
  final int estimatedMaxBytes;
  final OfflineEstimateConfidence confidence;
  final String modelVersion;
}

class OfflineMapDownloadPlan {
  const OfflineMapDownloadPlan({
    required this.coverage,
    required this.tileCount,
    required this.estimates,
    required this.availableStorageBytes,
    required this.networkKind,
    required this.requiresLargeCoverageConfirmation,
    required this.includeIdeographs,
  });

  final OfflineDestinationCoverage coverage;
  final OfflineTileCount tileCount;
  final Map<OfflineThemeSelection, OfflineMapSizeEstimate> estimates;
  final int? availableStorageBytes;
  final OfflineNetworkKind networkKind;
  final bool requiresLargeCoverageConfirmation;
  final bool includeIdeographs;

  /// Compatibility/default presentation is the full Light + Dark package.
  /// Call [estimateFor] whenever the user has made a theme choice.
  OfflineMapSizeEstimate get estimate =>
      estimateFor(OfflineThemeSelection.both);

  OfflineMapSizeEstimate estimateFor(OfflineThemeSelection selection) =>
      estimates[selection] ?? estimates[OfflineThemeSelection.both]!;
}

/// Stable app metadata; tile bytes remain exclusively in MapLibre's shared
/// native database and are never copied into Drift.
class OfflineDestinationRecord {
  const OfflineDestinationRecord({
    required this.logicalRegionId,
    required this.destinationId,
    required this.destinationName,
    required this.bounds,
    required this.boundsHash,
    required this.minZoom,
    required this.maxZoom,
    required this.state,
    required this.estimatedMinBytes,
    required this.estimatedMaxBytes,
    required this.tileCount,
    required this.provider,
    required this.providerVersion,
    required this.lightStyleVersion,
    required this.darkStyleVersion,
    this.catalogRevision = '',
    required this.createdAt,
    required this.updatedAt,
    this.lightNativeRegionId,
    this.darkNativeRegionId,
    this.actualBytes,
    this.completedAt,
    this.lastValidatedAt,
    this.failureCode,
    this.activeTheme,
    this.themeSelection = OfflineThemeSelection.both,
    this.includeIdeographs = false,
  });

  final String logicalRegionId;
  final String destinationId;
  final String destinationName;

  final OfflineDestinationBounds bounds;
  final String boundsHash;
  final double minZoom;
  final double maxZoom;
  final int? lightNativeRegionId;
  final int? darkNativeRegionId;
  final OfflineDestinationState state;
  final int estimatedMinBytes;
  final int estimatedMaxBytes;
  final int? actualBytes;
  final int tileCount;
  final String provider;
  final String providerVersion;
  final String lightStyleVersion;
  final String darkStyleVersion;
  final String catalogRevision;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final DateTime? lastValidatedAt;
  final OfflineDestinationFailureCode? failureCode;
  final OfflineThemeVariant? activeTheme;
  final OfflineThemeSelection themeSelection;
  final bool includeIdeographs;

  bool get lightReady => lightNativeRegionId != null;
  bool get darkReady => darkNativeRegionId != null;
  bool get isCompleted => state == OfflineDestinationState.completed;

  OfflineDestinationRecord copyWith({
    int? lightNativeRegionId,
    bool clearLightNativeRegionId = false,
    int? darkNativeRegionId,
    bool clearDarkNativeRegionId = false,
    OfflineDestinationState? state,
    int? estimatedMinBytes,
    int? estimatedMaxBytes,
    int? actualBytes,
    bool clearActualBytes = false,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? lastValidatedAt,
    OfflineDestinationFailureCode? failureCode,
    bool clearFailureCode = false,
    OfflineThemeVariant? activeTheme,
    bool clearActiveTheme = false,
    OfflineThemeSelection? themeSelection,
    String? catalogRevision,
    DateTime? updatedAt,
  }) => OfflineDestinationRecord(
    logicalRegionId: logicalRegionId,
    destinationId: destinationId,
    destinationName: destinationName,
    bounds: bounds,
    boundsHash: boundsHash,
    minZoom: minZoom,
    maxZoom: maxZoom,
    lightNativeRegionId: clearLightNativeRegionId
        ? null
        : lightNativeRegionId ?? this.lightNativeRegionId,
    darkNativeRegionId: clearDarkNativeRegionId
        ? null
        : darkNativeRegionId ?? this.darkNativeRegionId,
    state: state ?? this.state,
    estimatedMinBytes: estimatedMinBytes ?? this.estimatedMinBytes,
    estimatedMaxBytes: estimatedMaxBytes ?? this.estimatedMaxBytes,
    actualBytes: clearActualBytes ? null : actualBytes ?? this.actualBytes,
    tileCount: tileCount,
    provider: provider,
    providerVersion: providerVersion,
    lightStyleVersion: lightStyleVersion,
    darkStyleVersion: darkStyleVersion,
    catalogRevision: catalogRevision ?? this.catalogRevision,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
    completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
    lastValidatedAt: lastValidatedAt ?? this.lastValidatedAt,
    failureCode: clearFailureCode ? null : failureCode ?? this.failureCode,
    activeTheme: clearActiveTheme ? null : activeTheme ?? this.activeTheme,
    themeSelection: themeSelection ?? this.themeSelection,
    includeIdeographs: includeIdeographs,
  );
}

class OfflineMapProgress {
  const OfflineMapProgress({
    required this.logicalRegionId,
    required this.destinationId,
    required this.state,
    required this.theme,
    required this.completedResourceCount,
    required this.requiredResourceCount,
    required this.completedResourceSize,
  });

  final String logicalRegionId;
  final String destinationId;
  final OfflineDestinationState state;
  final OfflineThemeVariant theme;
  final int completedResourceCount;
  final int requiredResourceCount;
  final int completedResourceSize;

  double get fraction => requiredResourceCount <= 0
      ? 0
      : completedResourceCount / requiredResourceCount;
}
