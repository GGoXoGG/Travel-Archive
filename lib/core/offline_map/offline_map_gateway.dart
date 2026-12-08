import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import 'offline_map_models.dart';

class NativeOfflineRegion {
  const NativeOfflineRegion({
    required this.id,
    required this.metadata,
    required this.minZoom,
    required this.maxZoom,
  });

  final int id;
  final Map<String, dynamic> metadata;
  final double minZoom;
  final double maxZoom;
}

class NativeOfflineRegionStatus {
  const NativeOfflineRegionStatus({
    required this.completedResourceCount,
    required this.requiredResourceCount,
    required this.completedResourceSize,
    required this.isComplete,
  });

  final int completedResourceCount;
  final int requiredResourceCount;
  final int completedResourceSize;
  final bool isComplete;
}

class NativeOfflineDownloadEvent {
  const NativeOfflineDownloadEvent.progress({
    required this.completedResourceCount,
    required this.requiredResourceCount,
    required this.completedResourceSize,
  }) : isSuccess = false,
       errorCode = null;

  const NativeOfflineDownloadEvent.success()
    : completedResourceCount = 0,
      requiredResourceCount = 0,
      completedResourceSize = 0,
      isSuccess = true,
      errorCode = null;

  const NativeOfflineDownloadEvent.failure(this.errorCode)
    : completedResourceCount = 0,
      requiredResourceCount = 0,
      completedResourceSize = 0,
      isSuccess = false;

  final int completedResourceCount;
  final int requiredResourceCount;
  final int completedResourceSize;
  final bool isSuccess;
  final String? errorCode;
}

/// Narrow testable boundary around maplibre_gl global offline functions.
/// Presentation code never reaches this interface directly.
abstract class NativeOfflineMapGateway {
  Future<void> configure({
    required int globalTileLimit,
    required int maxRequests,
    required int maxRequestsPerHost,
  });

  Future<List<NativeOfflineRegion>> listRegions();
  Future<NativeOfflineRegionStatus> status(int nativeRegionId);
  Future<NativeOfflineRegion> download({
    required OfflineDestinationBounds bounds,
    required String styleUrl,
    required double minZoom,
    required double maxZoom,
    required bool includeIdeographs,
    required Map<String, dynamic> metadata,
    required void Function(NativeOfflineDownloadEvent event) onEvent,
  });
  Future<void> pause(int nativeRegionId);
  Future<void> resume(int nativeRegionId);
  Future<void> delete(int nativeRegionId);
  Future<void> updateMetadata(
    int nativeRegionId,
    Map<String, dynamic> metadata,
  );

  /// This exists only for automated offline rendering validation. Product
  /// flows rely on MapLibre's shared cache and do not globally force offline
  /// mode while a user is online.
  Future<void> setExplicitOfflineTestMode(bool enabled);
}

class MapLibreNativeOfflineMapGateway implements NativeOfflineMapGateway {
  const MapLibreNativeOfflineMapGateway();

  @override
  Future<void> configure({
    required int globalTileLimit,
    required int maxRequests,
    required int maxRequestsPerHost,
  }) async {
    await mgl.setOfflineTileCountLimit(globalTileLimit);
    await mgl.setOfflineMaxConcurrentRequests(
      maxRequests: maxRequests,
      maxRequestsPerHost: maxRequestsPerHost,
    );
  }

  @override
  Future<void> delete(int nativeRegionId) async {
    await mgl.deleteOfflineRegion(nativeRegionId);
  }

  @override
  Future<NativeOfflineRegion> download({
    required OfflineDestinationBounds bounds,
    required String styleUrl,
    required double minZoom,
    required double maxZoom,
    required bool includeIdeographs,
    required Map<String, dynamic> metadata,
    required void Function(NativeOfflineDownloadEvent event) onEvent,
  }) async {
    final region = await mgl.downloadOfflineRegion(
      mgl.OfflineRegionDefinition(
        bounds: mgl.LatLngBounds(
          southwest: mgl.LatLng(bounds.south, bounds.west),
          northeast: mgl.LatLng(bounds.north, bounds.east),
        ),
        mapStyleUrl: styleUrl,
        minZoom: minZoom,
        maxZoom: maxZoom,
        includeIdeographs: includeIdeographs,
      ),
      metadata: metadata,
      onEvent: (event) {
        switch (event) {
          case mgl.InProgress():
            onEvent(
              NativeOfflineDownloadEvent.progress(
                completedResourceCount: event.completedResourceCount,
                requiredResourceCount: event.requiredResourceCount,
                completedResourceSize: event.completedResourceSize,
              ),
            );
          case mgl.Success():
            onEvent(const NativeOfflineDownloadEvent.success());
          case mgl.Error():
            onEvent(NativeOfflineDownloadEvent.failure(event.cause.code));
        }
      },
    );
    return _region(region);
  }

  @override
  Future<List<NativeOfflineRegion>> listRegions() async {
    final regions = await mgl.getListOfRegions();
    return regions.map(_region).toList(growable: false);
  }

  @override
  Future<void> pause(int nativeRegionId) =>
      mgl.pauseOfflineRegionDownload(nativeRegionId);

  @override
  Future<void> resume(int nativeRegionId) =>
      mgl.resumeOfflineRegionDownload(nativeRegionId);

  @override
  Future<void> setExplicitOfflineTestMode(bool enabled) =>
      mgl.setOffline(enabled);

  @override
  Future<NativeOfflineRegionStatus> status(int nativeRegionId) async {
    final status = await mgl.getOfflineRegionStatus(nativeRegionId);
    return NativeOfflineRegionStatus(
      completedResourceCount: status.completedResourceCount,
      requiredResourceCount: status.requiredResourceCount,
      completedResourceSize: status.completedResourceSize,
      isComplete: status.isComplete,
    );
  }

  @override
  Future<void> updateMetadata(
    int nativeRegionId,
    Map<String, dynamic> metadata,
  ) async {
    await mgl.updateOfflineRegionMetadata(nativeRegionId, metadata);
  }

  NativeOfflineRegion _region(mgl.OfflineRegion region) => NativeOfflineRegion(
    id: region.id,
    metadata: Map<String, dynamic>.from(region.metadata),
    minZoom: region.definition.minZoom,
    maxZoom: region.definition.maxZoom,
  );
}

abstract class DeviceStorageProbe {
  Future<int?> availableBytes();
}

abstract class OfflineNetworkProbe {
  Future<OfflineNetworkKind> currentNetwork();
}

class PlatformDeviceStorageProbe implements DeviceStorageProbe {
  const PlatformDeviceStorageProbe();

  static const _channel = MethodChannel(
    'com.travelarchive.app/offline_storage',
  );

  @override
  Future<int?> availableBytes() async {
    try {
      return await _channel.invokeMethod<int>('availableBytes');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

class PlatformOfflineNetworkProbe implements OfflineNetworkProbe {
  const PlatformOfflineNetworkProbe();

  static const _channel = MethodChannel(
    'com.travelarchive.app/offline_network',
  );

  @override
  Future<OfflineNetworkKind> currentNetwork() async {
    try {
      final value = await _channel.invokeMethod<String>('currentNetwork');
      return switch (value) {
        'wifi' => OfflineNetworkKind.wifi,
        'mobile' => OfflineNetworkKind.mobile,
        'offline' => OfflineNetworkKind.offline,
        _ => OfflineNetworkKind.unknown,
      };
    } on PlatformException {
      return OfflineNetworkKind.unknown;
    } on MissingPluginException {
      return OfflineNetworkKind.unknown;
    }
  }
}
