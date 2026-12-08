import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'offline_destination_coverage_resolver.dart';
import 'offline_map_gateway.dart';
import 'offline_map_models.dart';
import 'offline_map_provider_policy.dart';
import 'offline_map_size_estimator.dart';
import 'offline_map_storage_policy.dart';
import 'offline_tile_count_calculator.dart';

class OfflineMapReconciliationReport {
  const OfflineMapReconciliationReport({
    required this.reconciledCities,
    required this.orphanNativeRegionIds,
    required this.repairRequiredCities,
    this.deletedOwnedOrphanRegionIds = const [],
    this.unresolvedOwnedOrphanRegionIds = const [],
    this.foreignRegionIds = const [],
    this.quarantinedRegionIds = const [],
  });

  final int reconciledCities;
  final List<int> orphanNativeRegionIds;
  final List<String> repairRequiredCities;
  final List<int> deletedOwnedOrphanRegionIds;
  final List<int> unresolvedOwnedOrphanRegionIds;
  final List<int> foreignRegionIds;
  final List<int> quarantinedRegionIds;
}

typedef OfflineVerificationDelay = Future<void> Function(Duration delay);
typedef OfflineCatalogRevisionResolver = Future<String> Function();
typedef OfflineDestinationIdentityResolver =
    Future<Set<String>> Function(String destinationStableId);

/// The only repository allowed to call MapLibre's global OfflineManager API.
/// It persists stable metadata in Drift while keeping all tile binaries in
/// MapLibre's one shared ambient/offline database.
class OfflineMapRepository {
  OfflineMapRepository({
    required AppDatabase database,
    required NativeOfflineMapGateway nativeGateway,
    required DeviceStorageProbe storageProbe,
    required OfflineNetworkProbe networkProbe,
    OfflineDestinationCoverageResolver? coverageResolver,
    OfflineTileCountCalculator? tileCalculator,
    OfflineMapSizeEstimator? sizeEstimator,
    OfflineMapStoragePolicy? storagePolicy,
    OfflineMapStyleResolver? styleResolver,
    OfflineVerificationDelay? verificationDelay,
    required OfflineCatalogRevisionResolver catalogRevisionResolver,
    OfflineDestinationIdentityResolver? destinationIdentityResolver,
    List<Duration>? deletionVerificationDelays,
  }) : _database = database,
       _nativeGateway = nativeGateway,
       _storageProbe = storageProbe,
       _networkProbe = networkProbe,
       _coverageResolver =
           coverageResolver ?? const OfflineDestinationCoverageResolver(),
       _tileCalculator = tileCalculator ?? const OfflineTileCountCalculator(),
       _sizeEstimator = sizeEstimator ?? const OfflineMapSizeEstimator(),
       _storagePolicy = storagePolicy ?? const OfflineMapStoragePolicy(),
       _styleResolver = styleResolver ?? const OfflineMapStyleResolver(),
       _verificationDelay = verificationDelay ?? Future<void>.delayed,
       _catalogRevisionResolver = catalogRevisionResolver,
       _destinationIdentityResolver = destinationIdentityResolver,
       _deletionVerificationDelays =
           deletionVerificationDelays ??
           const [
             Duration(milliseconds: 100),
             Duration(milliseconds: 250),
             Duration(milliseconds: 500),
           ];

  static const metadataSchemaVersion = 1;
  static const _nativeIdAbsent = -1;

  final AppDatabase _database;
  final NativeOfflineMapGateway _nativeGateway;
  final DeviceStorageProbe _storageProbe;
  final OfflineNetworkProbe _networkProbe;
  final OfflineDestinationCoverageResolver _coverageResolver;
  final OfflineTileCountCalculator _tileCalculator;
  final OfflineMapSizeEstimator _sizeEstimator;
  final OfflineMapStoragePolicy _storagePolicy;
  final OfflineMapStyleResolver _styleResolver;
  final OfflineVerificationDelay _verificationDelay;
  final OfflineCatalogRevisionResolver _catalogRevisionResolver;
  final OfflineDestinationIdentityResolver? _destinationIdentityResolver;
  final List<Duration> _deletionVerificationDelays;

  Future<OfflineMapReconciliationReport>? _reconciliationInFlight;

  Future<void> configureNativePolicy() async {
    if (OpenFreeMapOfflinePolicy.capability !=
        OpenFreeMapOfflineCapability.enabled) {
      return;
    }
    await _nativeGateway.configure(
      globalTileLimit: OpenFreeMapOfflinePolicy.globalNativeTileLimit,
      maxRequests: OpenFreeMapOfflinePolicy.maxRequests,
      maxRequestsPerHost: OpenFreeMapOfflinePolicy.maxRequestsPerHost,
    );
  }

  Future<List<OfflineDestinationRecord>> listDestinations() async {
    final rows = await _database.customSelect('''
      SELECT * FROM offline_destination_regions_vnext
      ORDER BY updated_at DESC, destination_name_snapshot COLLATE NOCASE ASC
    ''').get();
    return rows.map(_recordFromRow).toList(growable: false);
  }

  Stream<List<OfflineDestinationRecord>> watchDestinations() => _database
      .watchUserGeographyRevision(scopes: UserGeographyChangeScope.offline)
      .asyncMap((_) => listDestinations());

  Future<OfflineDestinationRecord?> destinationForId(
    String destinationId,
  ) async {
    final normalized = destinationId.trim();
    if (normalized.isEmpty) return null;
    Set<String> identities = <String>{normalized};
    final resolver = _destinationIdentityResolver;
    if (resolver != null) {
      try {
        identities = await resolver(normalized);
        if (identities.isEmpty) identities = <String>{normalized};
      } catch (_) {
        // Offline user truth remains readable when geo_core is temporarily
        // unavailable (for example during restore/startup recovery).
      }
    }
    final ids = identities.toList(growable: false);
    final placeholders = List.filled(ids.length, '?').join(',');
    final rows = await _database
        .customSelect(
          '''SELECT * FROM offline_destination_regions_vnext
         WHERE destination_stable_id IN ($placeholders)
         ORDER BY CASE WHEN destination_stable_id=? THEN 0 ELSE 1 END,
                  updated_at DESC
         LIMIT 1''',
          variables: <Variable<Object>>[
            ...ids.map(Variable.withString),
            Variable.withString(normalized),
          ],
        )
        .get();
    return rows.isEmpty ? null : _recordFromRow(rows.single);
  }

  Future<OfflineMapDownloadPlan> prepareDownload({
    required OfflineDestinationCoverageInput input,
    required String localeLanguageCode,
  }) async {
    _ensureProviderEnabled();
    var coverage = _coverageResolver.resolve(input);
    final includeIdeographs = _styleResolver.includeIdeographsForLocale(
      localeLanguageCode,
    );
    final records = await listDestinations();
    final alreadyReserved = records
        .where(
          (record) =>
              record.destinationId != input.destinationId &&
              record.state != OfflineDestinationState.notDownloaded,
        )
        .fold<int>(0, (total, record) => total + record.tileCount);
    final measurements = records
        .where(
          (record) =>
              record.state == OfflineDestinationState.completed &&
              record.actualBytes != null,
        )
        .map(
          (record) => OfflineMapMeasurement(
            tileCount: record.tileCount,
            completedResourceBytes: record.actualBytes!,
            themeSelection: record.themeSelection,
            providerVersion: record.providerVersion,
            lightStyleVersion: record.lightStyleVersion,
            darkStyleVersion: record.darkStyleVersion,
          ),
        );
    Map<OfflineThemeSelection, OfflineMapSizeEstimate> estimateThemes(
      OfflineTileCount tileCount,
    ) => <OfflineThemeSelection, OfflineMapSizeEstimate>{
      for (final selection in OfflineThemeSelection.values)
        selection: _sizeEstimator.estimate(
          tileCount: tileCount,
          measurements: measurements,
          providerVersion: OpenFreeMapOfflinePolicy.providerVersion,
          lightStyleVersion: _styleResolver.styleVersionFor(
            OfflineThemeVariant.light,
          ),
          darkStyleVersion: _styleResolver.styleVersionFor(
            OfflineThemeVariant.dark,
          ),
          includeIdeographs: includeIdeographs,
          themeSelection: selection,
        ),
    };

    var tiles = _calculateTiles(coverage, includeIdeographs);
    var estimates = estimateThemes(tiles);
    bool exceedsDownloadBudget() =>
        tiles.totalUniqueBaseTiles >
            OpenFreeMapOfflinePolicy.perCityHardTileCap ||
        estimates.values.any(
          (estimate) =>
              estimate.estimatedMaxBytes >
              OpenFreeMapOfflinePolicy.maxCityPackageBytes,
        );

    // Keep zoom levels unchanged and reduce the footprint when necessary so
    // that each offered theme choice fits the public service's estimate budget.
    for (var attempt = 0; attempt < 6 && exceedsDownloadBudget(); attempt++) {
      coverage = _coverageResolver.reducedTo(coverage, 0.78);
      tiles = _calculateTiles(coverage, includeIdeographs);
      estimates = estimateThemes(tiles);
    }
    if (exceedsDownloadBudget()) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.regionTooLarge,
      );
    }
    _storagePolicy.validateTileBudgets(
      cityTileCount: tiles.totalUniqueBaseTiles,
      existingLogicalTileCount: alreadyReserved,
    );

    final storage = await _storageProbe.availableBytes();
    final network = await _networkProbe.currentNetwork();
    return OfflineMapDownloadPlan(
      coverage: coverage,
      tileCount: tiles,
      estimates: estimates,
      availableStorageBytes: storage,
      networkKind: network,
      requiresLargeCoverageConfirmation: _storagePolicy
          .requiresLargeCoverageConfirmation(tiles.totalUniqueBaseTiles),
      includeIdeographs: includeIdeographs,
    );
  }

  Future<OfflineDestinationRecord> createOrReplacePendingRecord(
    OfflineMapDownloadPlan plan,
    OfflineThemeSelection themeSelection,
  ) async {
    final existing = await destinationForId(plan.coverage.destinationId);
    final requestedThemes = existing == null
        ? themeSelection
        : existing.themeSelection.union(themeSelection);
    if (existing != null &&
        existing.state == OfflineDestinationState.completed &&
        existing.themeSelection == requestedThemes) {
      return existing;
    }
    final now = DateTime.now();
    final logicalRegionId =
        existing?.logicalRegionId ??
        _logicalRegionId(plan.coverage.destinationId, plan.coverage.boundsHash);
    final record = OfflineDestinationRecord(
      logicalRegionId: logicalRegionId,
      destinationId: plan.coverage.destinationId,
      destinationName: plan.coverage.destinationName,
      bounds: plan.coverage.bounds,
      boundsHash: plan.coverage.boundsHash,
      minZoom: OpenFreeMapOfflinePolicy.offlineMinZoom,
      maxZoom: OpenFreeMapOfflinePolicy.offlineMaxZoom,
      lightNativeRegionId: existing?.lightNativeRegionId,
      darkNativeRegionId: existing?.darkNativeRegionId,
      state: OfflineDestinationState.ready,
      estimatedMinBytes: plan.estimateFor(requestedThemes).estimatedMinBytes,
      estimatedMaxBytes: plan.estimateFor(requestedThemes).estimatedMaxBytes,
      actualBytes: existing?.actualBytes,
      tileCount: plan.tileCount.totalUniqueBaseTiles,
      provider: OpenFreeMapOfflinePolicy.provider,
      providerVersion: OpenFreeMapOfflinePolicy.providerVersion,
      lightStyleVersion: _styleResolver.styleVersionFor(
        OfflineThemeVariant.light,
      ),
      darkStyleVersion: _styleResolver.styleVersionFor(
        OfflineThemeVariant.dark,
      ),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      completedAt: existing?.completedAt,
      lastValidatedAt: existing?.lastValidatedAt,
      failureCode: null,
      activeTheme: null,
      themeSelection: requestedThemes,
      includeIdeographs: plan.includeIdeographs,
    );
    await save(record);
    return record;
  }

  Future<void> validateStart(
    OfflineMapDownloadPlan plan, {
    required bool allowMobileData,
    required OfflineThemeSelection themeSelection,
  }) async {
    await validateStartForEstimate(
      plan.estimateFor(themeSelection),
      tileCount: plan.tileCount.totalUniqueBaseTiles,
      allowMobileData: allowMobileData,
    );
  }

  Future<void> validateStartForEstimate(
    OfflineMapSizeEstimate estimate, {
    required int tileCount,
    required bool allowMobileData,
  }) async {
    _ensureProviderEnabled();
    _storagePolicy.validateTileBudgets(
      cityTileCount: tileCount,
      existingLogicalTileCount: 0,
    );
    final network = await _networkProbe.currentNetwork();
    _storagePolicy.validateNetwork(
      networkKind: network,
      allowMobileData: allowMobileData,
    );
    final available = await _storageProbe.availableBytes();
    _storagePolicy.validateBeforeDownload(
      availableStorageBytes: available,
      estimate: estimate,
    );
  }

  Future<NativeOfflineRegion> createNativeRegion({
    required OfflineDestinationRecord record,
    required OfflineThemeVariant theme,
    required void Function(NativeOfflineDownloadEvent event) onEvent,
  }) {
    _ensureProviderEnabled();
    return _nativeGateway.download(
      bounds: record.bounds,
      styleUrl: _styleResolver.styleUrlFor(theme),
      minZoom: record.minZoom,
      maxZoom: record.maxZoom,
      includeIdeographs: record.includeIdeographs,
      metadata: nativeMetadata(record, theme),
      onEvent: onEvent,
    );
  }

  Map<String, dynamic> nativeMetadata(
    OfflineDestinationRecord record,
    OfflineThemeVariant theme,
  ) => <String, dynamic>{
    'schemaVersion': metadataSchemaVersion,
    'logicalRegionId': record.logicalRegionId,
    'destinationId': record.destinationId,
    'themeVariant': theme.name,
    'boundsHash': record.boundsHash,
    'minZoom': record.minZoom,
    'maxZoom': record.maxZoom,
    'provider': record.provider,
    'styleVersion': _styleResolver.styleVersionFor(theme),
    'catalogRevision': record.catalogRevision,
  };

  Future<void> save(OfflineDestinationRecord record) async {
    var catalogRevision = record.catalogRevision.trim();
    if (catalogRevision.isEmpty) {
      catalogRevision = (await _catalogRevisionResolver()).trim();
    }
    if (catalogRevision.isEmpty) {
      throw StateError('Offline city metadata requires a catalog revision');
    }
    await _database.customStatement(
      '''
        INSERT OR REPLACE INTO offline_destination_regions_vnext (
          logical_region_id, destination_stable_id, destination_name_snapshot,
          bounds_json, bounds_hash, min_zoom, max_zoom,
          light_native_region_id, dark_native_region_id, state,
          estimated_min_bytes, estimated_max_bytes, actual_bytes, tile_count,
          provider, provider_version, light_style_version, dark_style_version,
          catalog_revision, created_at, updated_at, completed_at,
          last_validated_at, failure_code, active_theme, theme_selection,
          include_ideographs
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        record.logicalRegionId,
        record.destinationId,
        record.destinationName,
        record.bounds.canonicalJson,
        record.boundsHash,
        record.minZoom,
        record.maxZoom,
        record.lightNativeRegionId,
        record.darkNativeRegionId,
        record.state.name,
        record.estimatedMinBytes,
        record.estimatedMaxBytes,
        record.actualBytes ?? 0,
        record.tileCount,
        record.provider,
        record.providerVersion,
        record.lightStyleVersion,
        record.darkStyleVersion,
        catalogRevision,
        record.createdAt.millisecondsSinceEpoch,
        record.updatedAt.millisecondsSinceEpoch,
        record.completedAt?.millisecondsSinceEpoch,
        record.lastValidatedAt?.millisecondsSinceEpoch,
        record.failureCode?.name,
        record.activeTheme?.name ?? '',
        record.themeSelection.name,
        record.includeIdeographs ? 1 : 0,
      ],
    );
    _database.notifyUserGeographyChanged(
      scopes: UserGeographyChangeScope.offline,
    );
  }

  Future<void> removeMetadata(String logicalRegionId) async {
    await _database.customStatement(
      'DELETE FROM offline_destination_regions_vnext WHERE logical_region_id = ?',
      [logicalRegionId],
    );
    _database.notifyUserGeographyChanged(
      scopes: UserGeographyChangeScope.offline,
    );
  }

  Future<NativeOfflineRegionStatus?> nativeStatus(int? regionId) async {
    if (regionId == null) return null;
    try {
      return await _nativeGateway.status(regionId);
    } catch (_) {
      return null;
    }
  }

  Future<void> pauseNative(int regionId) => _nativeGateway.pause(regionId);
  Future<void> resumeNative(int regionId) => _nativeGateway.resume(regionId);

  Future<bool> deleteNativeIfPresent(int? regionId) async {
    if (regionId == null) return true;
    try {
      await deleteNativeAndVerify(regionId);
      return true;
    } catch (_) {
      // Best-effort cleanup for cancellation/retry paths. Explicit user
      // deletion uses [deleteNativeAndVerify] so storage is never reported as
      // reclaimed merely because the metadata row disappeared.
      return false;
    }
  }

  Future<void> deleteNativeAndVerify(int? regionId) async {
    if (regionId == null) return;

    Object? deletionError;
    StackTrace? deletionStackTrace;
    try {
      await _nativeGateway.delete(regionId);
    } catch (error, stackTrace) {
      deletionError = error;
      deletionStackTrace = stackTrace;
    }

    Object? listError;
    StackTrace? listStackTrace;
    for (final delay in _deletionVerificationDelays) {
      await _verificationDelay(delay);
      try {
        final remaining = await _nativeGateway.listRegions();
        final stillPresent = remaining.any((region) => region.id == regionId);
        if (!stillPresent) return;
      } catch (error, stackTrace) {
        listError = error;
        listStackTrace = stackTrace;
      }
    }

    if (deletionError != null) {
      Error.throwWithStackTrace(deletionError, deletionStackTrace!);
    }
    if (listError != null) {
      Error.throwWithStackTrace(listError, listStackTrace!);
    }
    throw StateError('Native offline region $regionId survived deletion');
  }

  Future<OfflineMapReconciliationReport> reconcile() {
    final inFlight = _reconciliationInFlight;
    if (inFlight != null) return inFlight;
    final future = _reconcile();
    _reconciliationInFlight = future;
    return future.whenComplete(() {
      _reconciliationInFlight = null;
    });
  }

  Future<OfflineMapReconciliationReport> _reconcile() async {
    final records = await listDestinations();
    final nativeRegions = await _nativeGateway.listRegions();
    final regionsByLogicalId =
        <String, Map<OfflineThemeVariant, NativeOfflineRegion>>{};
    final orphanIds = <int>[];
    final foreignIds = <int>[];
    final quarantinedIds = <int>[];
    final ownedOrphans = <NativeOfflineRegion>[];
    for (final native in nativeRegions) {
      final metadata = native.metadata;
      final logicalId = metadata['logicalRegionId'];
      final themeRaw = metadata['themeVariant'];
      final theme = switch (themeRaw) {
        'light' => OfflineThemeVariant.light,
        'dark' => OfflineThemeVariant.dark,
        _ => null,
      };
      if (logicalId is! String || theme == null) {
        foreignIds.add(native.id);
        continue;
      }
      regionsByLogicalId.putIfAbsent(
        logicalId,
        () => <OfflineThemeVariant, NativeOfflineRegion>{},
      )[theme] = native;
    }

    final recordIds = records.map((record) => record.logicalRegionId).toSet();
    for (final entry in regionsByLogicalId.entries) {
      if (!recordIds.contains(entry.key)) {
        for (final region in entry.value.values) {
          if (_isSafeOwnedOrphan(region)) {
            ownedOrphans.add(region);
          } else {
            foreignIds.add(region.id);
          }
        }
      }
    }

    final repairRequired = <String>[];
    for (final record in records) {
      // A delete can be interrupted after its durable intent was written but
      // before MapLibre confirms physical absence.  The metadata record is the
      // product-owned recovery record for that native region: retain it and
      // retry the same bounded verification on the next reconciliation.
      if (record.state == OfflineDestinationState.deleting ||
          (record.state == OfflineDestinationState.failed &&
              record.failureCode ==
                  OfflineDestinationFailureCode.deleteFailed)) {
        final deleted = await _retryPendingDeletion(record);
        if (deleted) {
          await removeMetadata(record.logicalRegionId);
        } else {
          repairRequired.add(record.destinationId);
          await save(
            record.copyWith(
              state: OfflineDestinationState.failed,
              failureCode: OfflineDestinationFailureCode.deleteFailed,
              clearActiveTheme: true,
            ),
          );
        }
        continue;
      }
      final mapped = regionsByLogicalId[record.logicalRegionId] ?? const {};
      final light = mapped[OfflineThemeVariant.light];
      final dark = mapped[OfflineThemeVariant.dark];
      if ((light != null && !_metadataMatches(record, light)) ||
          (dark != null && !_metadataMatches(record, dark))) {
        quarantinedIds.addAll([light?.id, dark?.id].whereType<int>());
        repairRequired.add(record.destinationId);
        await save(
          record.copyWith(
            state: OfflineDestinationState.repairRequired,
            failureCode:
                OfflineDestinationFailureCode.storageReconciliationFailed,
            clearActiveTheme: true,
          ),
        );
        continue;
      }
      final next = record.copyWith(
        lightNativeRegionId: light?.id,
        clearLightNativeRegionId: light == null,
        darkNativeRegionId: dark?.id,
        clearDarkNativeRegionId: dark == null,
        lastValidatedAt: DateTime.now(),
      );
      final lightStatus = await nativeStatus(light?.id);
      final darkStatus = await nativeStatus(dark?.id);
      final actualBytes =
          (lightStatus?.completedResourceSize ?? 0) +
          (darkStatus?.completedResourceSize ?? 0);
      final requiredThemes = record.themeSelection.themes;
      final statusByTheme = <OfflineThemeVariant, NativeOfflineRegionStatus?>{
        OfflineThemeVariant.light: lightStatus,
        OfflineThemeVariant.dark: darkStatus,
      };
      final allRequiredComplete = requiredThemes.every(
        (theme) => statusByTheme[theme]?.isComplete == true,
      );
      final anyRequiredComplete = requiredThemes.any(
        (theme) => statusByTheme[theme]?.isComplete == true,
      );
      final hasRequiredNativeRegion = requiredThemes.any(
        (theme) => switch (theme) {
          OfflineThemeVariant.light => next.lightNativeRegionId != null,
          OfflineThemeVariant.dark => next.darkNativeRegionId != null,
        },
      );
      if (allRequiredComplete) {
        await save(
          next.copyWith(
            state: OfflineDestinationState.completed,
            actualBytes: actualBytes,
            completedAt: DateTime.now(),
            clearFailureCode: true,
            clearActiveTheme: true,
          ),
        );
        continue;
      }
      if (anyRequiredComplete) {
        repairRequired.add(record.destinationId);
        await save(
          next.copyWith(
            state: OfflineDestinationState.partial,
            actualBytes: actualBytes,
            failureCode: OfflineDestinationFailureCode.partialThemeCoverage,
            clearActiveTheme: true,
          ),
        );
        continue;
      }
      if (!hasRequiredNativeRegion) {
        if (record.themeSelection.themes.any(
              (theme) => switch (theme) {
                OfflineThemeVariant.light => record.lightNativeRegionId != null,
                OfflineThemeVariant.dark => record.darkNativeRegionId != null,
              },
            ) ||
            record.state == OfflineDestinationState.partial ||
            record.state == OfflineDestinationState.repairRequired ||
            record.state == OfflineDestinationState.completed) {
          repairRequired.add(record.destinationId);
          await save(
            next.copyWith(
              state: OfflineDestinationState.repairRequired,
              failureCode: OfflineDestinationFailureCode.nativeRegionMissing,
              clearActiveTheme: true,
            ),
          );
        }
        continue;
      }

      // A paused native pack remains paused after process death. Keep the
      // truthful paused state rather than calling it complete or auto-resuming
      // it. The coordinator restarts its incomplete native region only after
      // the user explicitly chooses Resume.
      if (record.state == OfflineDestinationState.paused) {
        await save(
          next.copyWith(
            state: OfflineDestinationState.paused,
            failureCode: OfflineDestinationFailureCode.downloadPaused,
            clearActiveTheme: true,
          ),
        );
        continue;
      }

      if (hasRequiredNativeRegion) {
        repairRequired.add(record.destinationId);
        // A process-death recovery must never silently resume downloads. Mark
        // the logical item accurately; the explicit Resume/Repair action owns
        // the next network transition.
        if (record.state == OfflineDestinationState.downloadingActiveTheme ||
            record.state == OfflineDestinationState.downloadingOtherTheme) {
          final pauseFailures = <Object>[];
          for (final id in [light?.id, dark?.id].whereType<int>()) {
            try {
              await _nativeGateway.pause(id);
            } catch (error) {
              pauseFailures.add(error);
            }
          }
          await save(
            next.copyWith(
              state: pauseFailures.isEmpty
                  ? OfflineDestinationState.paused
                  : OfflineDestinationState.failed,
              failureCode: pauseFailures.isEmpty
                  ? OfflineDestinationFailureCode.downloadPaused
                  : OfflineDestinationFailureCode.pauseFailed,
              clearActiveTheme: true,
            ),
          );
        } else {
          await save(
            next.copyWith(
              state: OfflineDestinationState.repairRequired,
              failureCode: OfflineDestinationFailureCode.nativeRegionMissing,
              clearActiveTheme: true,
            ),
          );
        }
      }
    }
    final deletedOwnedOrphans = <int>[];
    final unresolvedOwnedOrphans = <int>[];
    for (final orphan in ownedOrphans) {
      try {
        await deleteNativeAndVerify(orphan.id);
        deletedOwnedOrphans.add(orphan.id);
      } catch (_) {
        unresolvedOwnedOrphans.add(orphan.id);
        orphanIds.add(orphan.id);
      }
    }
    return OfflineMapReconciliationReport(
      reconciledCities: records.length,
      orphanNativeRegionIds: List<int>.unmodifiable(orphanIds),
      repairRequiredCities: List<String>.unmodifiable(repairRequired),
      deletedOwnedOrphanRegionIds: List<int>.unmodifiable(deletedOwnedOrphans),
      unresolvedOwnedOrphanRegionIds: List<int>.unmodifiable(
        unresolvedOwnedOrphans,
      ),
      foreignRegionIds: List<int>.unmodifiable(foreignIds),
      quarantinedRegionIds: List<int>.unmodifiable(quarantinedIds),
    );
  }

  Future<bool> _retryPendingDeletion(OfflineDestinationRecord record) async {
    try {
      await deleteNativeAndVerify(record.lightNativeRegionId);
      await deleteNativeAndVerify(record.darkNativeRegionId);
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _isSafeOwnedOrphan(NativeOfflineRegion region) {
    final metadata = region.metadata;
    return metadata['schemaVersion'] == metadataSchemaVersion &&
        metadata['logicalRegionId'] is String &&
        (metadata['logicalRegionId'] as String).startsWith('offline-city-') &&
        metadata['destinationId'] is String &&
        metadata['boundsHash'] is String &&
        metadata['provider'] == OpenFreeMapOfflinePolicy.provider &&
        (metadata['themeVariant'] == 'light' ||
            metadata['themeVariant'] == 'dark');
  }

  bool _metadataMatches(
    OfflineDestinationRecord record,
    NativeOfflineRegion region,
  ) {
    final metadata = region.metadata;
    final theme = metadata['themeVariant'];
    final expectedStyle = theme == 'light'
        ? record.lightStyleVersion
        : theme == 'dark'
        ? record.darkStyleVersion
        : null;
    return metadata['schemaVersion'] == metadataSchemaVersion &&
        metadata['logicalRegionId'] == record.logicalRegionId &&
        metadata['destinationId'] == record.destinationId &&
        metadata['boundsHash'] == record.boundsHash &&
        metadata['provider'] == record.provider &&
        metadata['styleVersion'] == expectedStyle &&
        metadata['catalogRevision'] == record.catalogRevision;
  }

  OfflineTileCount _calculateTiles(
    OfflineDestinationCoverage coverage,
    bool includeIdeographs,
  ) => _tileCalculator.calculate(
    bounds: coverage.bounds,
    minZoom: OpenFreeMapOfflinePolicy.offlineMinZoom.toInt(),
    maxZoom: OpenFreeMapOfflinePolicy.offlineMaxZoom.toInt(),
    sources: OpenFreeMapResourceGraph.activeTiledSources,
    includeIdeographs: includeIdeographs,
  );

  OfflineDestinationRecord _recordFromRow(QueryRow row) {
    final lightId = row.readNullable<int>('light_native_region_id');
    final darkId = row.readNullable<int>('dark_native_region_id');
    final actualBytes = row.readNullable<int>('actual_bytes');
    final completedAt = row.readNullable<int>('completed_at');
    final validatedAt = row.readNullable<int>('last_validated_at');
    final failureRaw = row.readNullable<String>('failure_code') ?? '';
    final themeRaw = row.readNullable<String>('active_theme') ?? '';
    final selectionRaw = row.readNullable<String>('theme_selection') ?? 'both';
    return OfflineDestinationRecord(
      logicalRegionId: row.read<String>('logical_region_id'),
      destinationId: row.read<String>('destination_stable_id'),
      destinationName: row.read<String>('destination_name_snapshot'),
      bounds: OfflineDestinationBounds.fromJson(
        row.read<String>('bounds_json'),
      ),
      boundsHash: row.read<String>('bounds_hash'),
      minZoom: row.read<double>('min_zoom'),
      maxZoom: row.read<double>('max_zoom'),
      lightNativeRegionId: lightId == null || lightId == _nativeIdAbsent
          ? null
          : lightId,
      darkNativeRegionId: darkId == null || darkId == _nativeIdAbsent
          ? null
          : darkId,
      state: OfflineDestinationState.values.byName(row.read<String>('state')),
      estimatedMinBytes: row.read<int>('estimated_min_bytes'),
      estimatedMaxBytes: row.read<int>('estimated_max_bytes'),
      actualBytes: actualBytes == null || actualBytes == _nativeIdAbsent
          ? null
          : actualBytes,
      tileCount: row.read<int>('tile_count'),
      provider: row.read<String>('provider'),
      providerVersion: row.read<String>('provider_version'),
      lightStyleVersion: row.read<String>('light_style_version'),
      darkStyleVersion: row.read<String>('dark_style_version'),
      catalogRevision: row.read<String>('catalog_revision'),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('created_at'),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('updated_at'),
      ),
      completedAt: completedAt == null || completedAt == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(completedAt),
      lastValidatedAt: validatedAt == null || validatedAt == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(validatedAt),
      failureCode: failureRaw.isEmpty
          ? null
          : OfflineDestinationFailureCode.values.byName(failureRaw),
      activeTheme: themeRaw.isEmpty
          ? null
          : OfflineThemeVariant.values.byName(themeRaw),
      themeSelection:
          OfflineThemeSelection.values
              .where((selection) => selection.name == selectionRaw)
              .firstOrNull ??
          OfflineThemeSelection.both,
      includeIdeographs: row.read<int>('include_ideographs') == 1,
    );
  }

  String _logicalRegionId(String destinationId, String boundsHash) =>
      'offline-city-${sha256.convert(utf8.encode('$destinationId|$boundsHash')).toString().substring(0, 24)}';

  void _ensureProviderEnabled() {
    switch (OpenFreeMapOfflinePolicy.capability) {
      case OpenFreeMapOfflineCapability.enabled:
        return;
      case OpenFreeMapOfflineCapability.providerUnavailable:
        throw const OfflineMapException(
          OfflineDestinationFailureCode.providerUnavailable,
        );
      case OpenFreeMapOfflineCapability.temporarilyDisabled:
      case OpenFreeMapOfflineCapability.providerPolicyBlocked:
        throw const OfflineMapException(
          OfflineDestinationFailureCode.providerDisabled,
        );
    }
  }
}
