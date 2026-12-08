import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:travel_archive/core/services/location_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GeolocatorPlatform original;
  setUp(() => original = GeolocatorPlatform.instance);
  tearDown(() => GeolocatorPlatform.instance = original);

  for (final timeout in [true, false]) {
    test(
      'live fix and cached fix failure return unavailable (timeout=$timeout)',
      () async {
        GeolocatorPlatform.instance = _FailingLocationPlatform(
          timeout: timeout,
        );
        final service = LocationService();
        expect(await service.getCurrentPosition(), isNull);
        expect(
          service.lastErrorKind,
          timeout
              ? LocationServiceErrorKind.timeout
              : LocationServiceErrorKind.liveFixFailed,
        );
        expect(service.lastErrorWasPermissionIssue, isFalse);
      },
    );
  }
  test(
    'permission bridge failure returns unavailable without requesting again',
    () async {
      GeolocatorPlatform.instance = _FailingLocationPlatform(
        permissionBridgeFails: true,
      );
      final service = LocationService();
      expect(await service.getCurrentPosition(), isNull);
      expect(service.lastErrorKind, LocationServiceErrorKind.liveFixFailed);
    },
  );
}

class _FailingLocationPlatform extends GeolocatorPlatform {
  final bool timeout;
  final bool permissionBridgeFails;
  _FailingLocationPlatform({
    this.timeout = false,
    this.permissionBridgeFails = false,
  });
  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async {
    if (permissionBridgeFails) throw PlatformException(code: 'unavailable');
    return LocationPermission.whileInUse;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    if (timeout) throw TimeoutException('No GPS fix');
    throw PlatformException(code: 'position_unavailable');
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async {
    throw PlatformException(code: 'cached_position_unavailable');
  }
}
