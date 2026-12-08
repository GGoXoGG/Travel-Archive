import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';

import 'photo_exif_reader.dart';
import 'provider_log_sanitizer.dart';

/// Photo library authorization, including an unavailable status query.
///
/// Only a limited or full grant allows the importer to read photos.
enum PhotoLibraryAccess {
  unavailable,
  notDetermined,
  denied,
  restricted,
  limited,
  full;

  bool get canRead => this == limited || this == full;
}

/// Photo metadata extracted from gallery asset
class PhotoMeta {
  final String assetId;
  final int takenAt; // epoch ms
  final double? lat;
  final double? lon;

  const PhotoMeta({
    required this.assetId,
    required this.takenAt,
    this.lat,
    this.lon,
  });

  bool get hasLocation => lat != null && lon != null;
}

/// Reads the device photo library. The import screen requests access after
/// the user chooses to open the system permission prompt.
class PhotoLibraryService {
  PhotoLibraryService({PhotoExifReader exifReader = const PhotoExifReader()})
    : _exifReader = exifReader;

  final PhotoExifReader _exifReader;

  static const _permissionChannel = MethodChannel(
    'memorymap/photo_permissions',
  );

  /// Gallery authorization does not include Android's separate EXIF GPS grant.
  Future<bool> hasMediaLocationPermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      return await _permissionChannel.invokeMethod<bool>(
            'hasMediaLocationPermission',
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static const _requestOption = PermissionRequestOption(
    androidPermission: AndroidPermission(
      type: RequestType.image,
      mediaLocation: true,
    ),
  );

  Future<PhotoLibraryAccess> accessLevel() async {
    final state = await PhotoManager.getPermissionState(
      requestOption: _requestOption,
    );
    return switch (state) {
      PermissionState.authorized => PhotoLibraryAccess.full,
      PermissionState.limited => PhotoLibraryAccess.limited,
      PermissionState.notDetermined => PhotoLibraryAccess.notDetermined,
      PermissionState.denied => PhotoLibraryAccess.denied,
      PermissionState.restricted => PhotoLibraryAccess.restricted,
    };
  }

  /// Request photo library permission.
  /// Returns true if granted (full or limited).
  Future<bool> requestPermission() async {
    final state = await PhotoManager.requestPermissionExtend(
      requestOption: _requestOption,
    );
    PrivacyDiagnostics.event('photo_library_permission_requested');
    return state.isAuth || state == PermissionState.limited;
  }

  /// Checks whether photos can be read without opening a permission prompt.
  Future<bool> hasPermission() async {
    return (await accessLevel()).canRead;
  }

  /// Opens the system settings for this app's photo access.
  Future<void> openAccessSettings() async {
    await PhotoManager.openSetting();
  }

  /// Lets a person revise the system's selected-photo grant without leaving
  /// the import flow. Older unsupported platforms fall back to app settings.
  Future<void> manageLimitedAccess() async {
    if (await accessLevel() != PhotoLibraryAccess.limited) return;

    if (await _canPresentLimitedPicker()) {
      try {
        await PhotoManager.presentLimited(type: RequestType.image);
        PrivacyDiagnostics.event('photo_library_limited_selection_presented');
        return;
      } catch (_) {
        // A platform implementation can still reject the picker. Settings is
        // the safe recovery route and is intentionally user initiated.
      }
    }

    await PhotoManager.openSetting();
    PrivacyDiagnostics.event('photo_library_limited_settings_opened');
  }

  /// Opens the system-owned permission surface where limited access can be
  /// upgraded to the full photo library. Neither iOS nor Android lets an app
  /// silently promote a limited grant; the person must make that choice in a
  /// system permission UI.
  Future<void> openFullAccessSettings() async {
    if (await accessLevel() != PhotoLibraryAccess.limited) return;
    await PhotoManager.openSetting();
    PrivacyDiagnostics.event('photo_library_full_access_settings_opened');
  }

  Future<bool> _canPresentLimitedPicker() async {
    if (kIsWeb) return false;
    try {
      final version = await PhotoManager.systemVersion();
      final major = int.tryParse(version.split('.').first) ?? 0;
      return (Platform.isAndroid && major >= 34) ||
          (Platform.isIOS && major >= 14);
    } catch (_) {
      return false;
    }
  }

  /// Fetch recent photo assets from the last [days] days.
  /// Returns raw AssetEntity list, sorted by creation date desc.
  /// Default: last 30 days. Max configurable.
  Future<List<AssetEntity>> fetchRecentAssets({
    int days = 30,
    int limit = 10000,
  }) async {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: days));

    // Filter by date range and image type only
    final filter = FilterOptionGroup(
      createTimeCond: DateTimeCond(min: start, max: now),
      orders: [const OrderOption(type: OrderOptionType.createDate, asc: false)],
    );

    final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      filterOption: filter,
    );

    if (albums.isEmpty) return [];

    // Get "Recent" album (all photos)
    final recentAlbum = albums.first;
    final count = await recentAlbum.assetCountAsync;
    final actualLimit = count < limit ? count : limit;

    if (actualLimit == 0) return [];

    final assets = await recentAlbum.getAssetListRange(
      start: 0,
      end: actualLimit,
    );

    PrivacyDiagnostics.event(
      'photo_library_assets_fetched',
      count: assets.length,
    );
    return assets;
  }

  /// Fetch all visible image albums.
  Future<List<AssetPathEntity>> fetchAlbums() {
    return PhotoManager.getAssetPathList(
      type: RequestType.image,
      hasAll: true,
      filterOption: FilterOptionGroup(
        orders: [
          const OrderOption(type: OrderOptionType.createDate, asc: false),
        ],
      ),
    );
  }

  /// Fetch a page of assets from a single album.
  Future<List<AssetEntity>> fetchAssetsPage(
    AssetPathEntity album, {
    int start = 0,
    int size = 120,
  }) {
    return album.getAssetListRange(start: start, end: start + size);
  }

  Future<int> getAlbumCount(AssetPathEntity album) {
    return album.assetCountAsync;
  }

  Future<AssetEntity?> getAssetById(String assetId) {
    return AssetEntity.fromId(assetId);
  }

  /// Extract metadata from a single asset.
  ///
  /// The original JPEG's EXIF is authoritative for its capture date and GPS.
  /// Android's media-library values are retained as a fallback for photos that
  /// have no EXIF, unsupported formats such as HEIC, or inaccessible originals.
  Future<PhotoMeta> readMeta(AssetEntity asset) async {
    final exif = await _readExif(asset);
    final latLng = await asset.latlngAsync();
    final createDate = asset.createDateTime;

    final galleryHasLocation =
        latLng != null && (latLng.latitude != 0.0 || latLng.longitude != 0.0);

    return PhotoMeta(
      assetId: asset.id,
      takenAt: (exif.takenAt ?? createDate).millisecondsSinceEpoch,
      lat: exif.latitude ?? (galleryHasLocation ? latLng.latitude : null),
      lon: exif.longitude ?? (galleryHasLocation ? latLng.longitude : null),
    );
  }

  Future<PhotoExifMetadata> _readExif(AssetEntity asset) async {
    try {
      final original = await asset.originFile;
      if (original == null) return const PhotoExifMetadata();
      return await _exifReader.read(original);
    } catch (_) {
      return const PhotoExifMetadata();
    }
  }

  /// Batch read metadata from assets.
  /// Progress callback: (processed, total)
  /// Yields to the event loop every 10 photos to keep the interface responsive.
  /// Corrupted photos are skipped (returns partial results).
  Future<List<PhotoMeta>> readMetaBatch(
    List<AssetEntity> assets, {
    void Function(int processed, int total)? onProgress,
  }) async {
    final metas = <PhotoMeta>[];
    for (int i = 0; i < assets.length; i++) {
      try {
        metas.add(await readMeta(assets[i]));
      } catch (_) {
        PrivacyDiagnostics.event('photo_library_asset_skipped');
      }
      // Yield to event loop every 10 photos — prevents UI freeze on 100+ imports
      if (i % 10 == 0) {
        onProgress?.call(i, assets.length);
        await Future.delayed(Duration.zero);
      }
    }
    onProgress?.call(assets.length, assets.length);
    PrivacyDiagnostics.event(
      'photo_library_metadata_read',
      count: metas.length,
    );
    PrivacyDiagnostics.event(
      'photo_library_metadata_with_location',
      count: metas.where((meta) => meta.hasLocation).length,
    );
    return metas;
  }
}
