import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'provider_log_sanitizer.dart';

enum LocationServiceErrorKind {
  none,
  servicesDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  liveFixFailed,
}

class LocationServiceException implements Exception {
  final LocationServiceErrorKind kind;

  const LocationServiceException(this.kind);

  @override
  String toString() => 'LocationServiceException(${kind.name})';
}

/// Location service - wraps geolocator with safe permission handling.
///
/// Permission strategy: LAZY - only requests when user taps "Nearby".
/// Never crashes on denied permission.
class LocationService {
  bool _hasPermission = false;
  bool _lastErrorWasPermissionIssue = false;
  LocationServiceErrorKind _lastErrorKind = LocationServiceErrorKind.none;

  bool get lastErrorWasPermissionIssue => _lastErrorWasPermissionIssue;
  LocationServiceErrorKind get lastErrorKind => _lastErrorKind;

  /// Request permission and get current position.
  /// Returns null if permission denied or location unavailable.
  Future<Position?> getCurrentPosition() async {
    _lastErrorWasPermissionIssue = false;
    _lastErrorKind = LocationServiceErrorKind.none;

    try {
      final granted = await _ensurePermission();
      if (!granted) return null;

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } on TimeoutException {
      _lastErrorKind = LocationServiceErrorKind.timeout;
      PrivacyDiagnostics.event('location_live_fix_timeout');
      return getLastKnownPosition();
    } catch (_) {
      _lastErrorKind = LocationServiceErrorKind.liveFixFailed;
      PrivacyDiagnostics.event('location_live_fix_failed');
      return getLastKnownPosition();
    }
  }

  Future<Position?> getLastKnownPosition() async {
    try {
      final granted = await hasPermission();
      if (!granted) return null;
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      // The permission bridge can also be unavailable during early plugin
      // attachment or host-side tests. Cached location is an optimization,
      // never a prerequisite for the authoritative live-fix path.
      PrivacyDiagnostics.event('location_last_known_failed');
      return null;
    }
  }

  /// Watch position stream with battery-friendly settings.
  /// Emits a typed error if permission or location services are unavailable.
  Stream<Position> watchPosition({
    int distanceFilter = 30,
    Duration? interval,
  }) async* {
    final granted = await _ensurePermission();
    if (!granted) {
      throw LocationServiceException(_lastErrorKind);
    }

    yield* Geolocator.getPositionStream(
      locationSettings: _locationSettings(
        distanceFilter: distanceFilter,
        interval: interval ?? const Duration(seconds: 15),
      ),
    );
  }

  LocationSettings _locationSettings({
    required int distanceFilter,
    required Duration interval,
  }) {
    if (kIsWeb) {
      return LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: distanceFilter,
      );
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => AndroidSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: distanceFilter,
        intervalDuration: interval,
        foregroundNotificationConfig: null,
      ),
      TargetPlatform.iOS || TargetPlatform.macOS => AppleSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: distanceFilter,
        pauseLocationUpdatesAutomatically: true,
        showBackgroundLocationIndicator: false,
      ),
      TargetPlatform.windows ||
      TargetPlatform.linux ||
      TargetPlatform.fuchsia => LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: distanceFilter,
      ),
    };
  }

  /// Check if we have location permission without requesting it.
  Future<bool> hasPermission() async {
    final perm = await Geolocator.checkPermission();
    _hasPermission =
        perm == LocationPermission.always ||
        perm == LocationPermission.whileInUse;
    return _hasPermission;
  }

  /// Check if location permission was permanently denied.
  Future<bool> isDeniedForever() async {
    final perm = await Geolocator.checkPermission();
    return perm == LocationPermission.deniedForever;
  }

  /// Open app settings so user can manually grant location permission.
  Future<bool> openSettings() async {
    return Geolocator.openAppSettings();
  }

  /// Check if location services are enabled on device.
  Future<bool> isLocationEnabled() async {
    return Geolocator.isLocationServiceEnabled();
  }

  /// Internal: ensure we have permission, request if needed.
  Future<bool> _ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _lastErrorKind = LocationServiceErrorKind.servicesDisabled;
      _lastErrorWasPermissionIssue = false;
      PrivacyDiagnostics.event('location_services_disabled');
      return false;
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      PrivacyDiagnostics.event('location_permission_requested');
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _lastErrorKind = permission == LocationPermission.deniedForever
          ? LocationServiceErrorKind.permissionDeniedForever
          : LocationServiceErrorKind.permissionDenied;
      _lastErrorWasPermissionIssue = true;
      PrivacyDiagnostics.event('location_permission_denied');
      _hasPermission = false;
      return false;
    }

    _hasPermission = true;
    _lastErrorKind = LocationServiceErrorKind.none;
    return true;
  }

  /// Snap a coordinate to ~1km grid for cache keys.
  /// Prevents GPS jitter from creating unique cache entries.
  static double gridSnap(double value) {
    return (value * 100).round() / 100;
  }

  /// Calculate distance between two points in meters.
  static double distanceBetween(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }
}
