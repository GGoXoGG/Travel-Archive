import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/location/current_location_layer_service.dart';

void main() {
  group('Nearby stable style location indicator', () {
    test('null or invalid location produces one stable empty collection', () {
      for (final point in <(double?, double?)>[
        (null, null),
        (100, 32.8),
        (39.9, double.nan),
      ]) {
        final payload = currentLocationFeatureCollection(
          latitude: point.$1,
          longitude: point.$2,
        );
        expect(payload['features'], isEmpty);
      }
    });

    test('valid location produces exactly one non-POI feature', () {
      final payload = currentLocationFeatureCollection(
        latitude: 39.9,
        longitude: 32.8,
      );
      final features = payload['features']! as List;
      expect(features, hasLength(1));
      expect((features.single as Map)['properties'], <String, dynamic>{
        'kind': 'currentLocation',
      });
    });

    test('current location is a standard blue circular puck', () async {
      final bytes = await renderCurrentLocationIndicatorImage();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      addTearDown(() {
        image.dispose();
        codec.dispose();
      });

      expect(image.width, 112);
      expect(image.height, 112);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      expect(data, isNotNull);
      final center = (56 * image.width + 56) * 4;
      expect(data!.getUint8(center), 0x1A);
      expect(data.getUint8(center + 1), 0x73);
      expect(data.getUint8(center + 2), 0xE8);
      expect(data.getUint8(center + 3), 0xFF);
    });

    test('Nearby disables the stock puck and has no manual update path', () {
      final source = File(
        'lib/features/nearby/presentation/nearby_map_widget.dart',
      ).readAsStringSync();
      expect(source, contains('myLocationEnabled: false'));
      expect(source, isNot(contains('ManualLocationSource')));
      expect(source, isNot(contains('updateManualLocation')));
      expect(source, contains('CurrentLocationLayerService'));
    });

    test('Android keeps foreground Geolocator service merge intact', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, isNot(contains('GeolocatorLocationService')));
      expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
      expect(manifest, isNot(contains('foregroundServiceType="location"')));
    });
  });
}
