import 'offline_map_models.dart';
import 'offline_map_provider_policy.dart';

class OfflineMapStoragePolicy {
  const OfflineMapStoragePolicy();

  void validateBeforeDownload({
    required int? availableStorageBytes,
    required OfflineMapSizeEstimate estimate,
  }) {
    if (estimate.estimatedMaxBytes >
        OpenFreeMapOfflinePolicy.maxCityPackageBytes) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.regionTooLarge,
      );
    }
    if (availableStorageBytes == null ||
        availableStorageBytes <
            estimate.estimatedMaxBytes +
                OpenFreeMapOfflinePolicy.minimumFreeStorageReserveBytes) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.insufficientStorage,
      );
    }
  }

  void validateTileBudgets({
    required int cityTileCount,
    required int existingLogicalTileCount,
  }) {
    if (cityTileCount > OpenFreeMapOfflinePolicy.perCityHardTileCap) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.tileLimitExceeded,
      );
    }
    if (existingLogicalTileCount + cityTileCount >
        OpenFreeMapOfflinePolicy.globalNativeTileLimit) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.tileLimitExceeded,
      );
    }
  }

  bool requiresLargeCoverageConfirmation(int tileCount) =>
      tileCount > OpenFreeMapOfflinePolicy.perCitySoftTileCap;

  void validateNetwork({
    required OfflineNetworkKind networkKind,
    required bool allowMobileData,
  }) {
    switch (networkKind) {
      case OfflineNetworkKind.wifi:
        return;
      case OfflineNetworkKind.mobile:
        // Downloads are user-initiated and checked against the provider budget.
        return;
      case OfflineNetworkKind.offline:
      case OfflineNetworkKind.unknown:
        throw const OfflineMapException(
          OfflineDestinationFailureCode.networkUnavailable,
        );
    }
  }
}
