import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../adapter/maplibre_adapter.dart';
import '../core/map_engine_diff.dart';

abstract final class CurrentLocationLayerIds {
  static const source = 'memorymap-current-location-source';
  static const symbol = 'memorymap-current-location-symbol';
  static const image = 'memorymap-current-location-image';
}

Map<String, dynamic> currentLocationFeatureCollection({
  double? latitude,
  double? longitude,
}) {
  final valid =
      latitude != null &&
      longitude != null &&
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;
  return <String, dynamic>{
    'type': 'FeatureCollection',
    'features': <Map<String, dynamic>>[
      if (valid)
        <String, dynamic>{
          'type': 'Feature',
          'id': 'current-location',
          'geometry': <String, dynamic>{
            'type': 'Point',
            'coordinates': <double>[longitude, latitude],
          },
          'properties': const <String, dynamic>{'kind': 'currentLocation'},
        },
    ],
  };
}

/// Stable style-owned location indicator. GPS ownership remains outside this
/// service; it only installs and deduplicates one native GeoJSON symbol graph.
class CurrentLocationLayerService {
  int _styleGeneration = 0;
  bool _installed = false;
  String? _payloadHash;

  int get styleGeneration => _styleGeneration;
  bool get installed => _installed;

  void resetForStyleGeneration(int generation) {
    if (_styleGeneration == generation) return;
    _styleGeneration = generation;
    _installed = false;
    _payloadHash = null;
  }

  Future<bool> update({
    required MapLibreAdapter adapter,
    required double? latitude,
    required double? longitude,
  }) async {
    final payload = currentLocationFeatureCollection(
      latitude: latitude,
      longitude: longitude,
    );
    final hash = MapEngineStableHash.hashString(jsonEncode(payload));
    if (!_installed) {
      await _registerImage(adapter);
      await adapter.addGeoJsonSource(CurrentLocationLayerIds.source, payload);
      await adapter.addSymbolLayer(
        CurrentLocationLayerIds.source,
        CurrentLocationLayerIds.symbol,
        const mgl.SymbolLayerProperties(
          iconImage: CurrentLocationLayerIds.image,
          iconSize: 1,
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
          iconOptional: false,
          iconPitchAlignment: 'viewport',
          iconRotationAlignment: 'viewport',
        ),
        enableInteraction: false,
      );
      _installed = true;
      _payloadHash = hash;
      return true;
    }
    if (_payloadHash == hash) return false;
    await adapter.setGeoJsonSource(CurrentLocationLayerIds.source, payload);
    _payloadHash = hash;
    return true;
  }
}

Future<void> _registerImage(MapLibreAdapter adapter) async {
  try {
    await adapter.addImage(
      CurrentLocationLayerIds.image,
      await _currentLocationImageBytes(),
    );
  } catch (error) {
    if (!error.toString().toLowerCase().contains('already exists')) rethrow;
  }
}

Future<Uint8List>? _locationImageFuture;

Future<Uint8List> _currentLocationImageBytes() =>
    _locationImageFuture ??= renderCurrentLocationIndicatorImage();

/// Renders the familiar blue current-location puck used by modern map apps.
///
/// The translucent outer disc remains legible on both light and dark tiles,
/// while the white keyline separates the blue fix from dense map content.
@visibleForTesting
Future<Uint8List> renderCurrentLocationIndicatorImage() async {
  // MapLibre consumes this bitmap in physical pixels. A 48px puck becomes
  // barely 13 logical pixels on a 3.75 DPR phone, so render enough source
  // resolution for the familiar, easily spotted map-app location dot.
  const size = 112.0;
  const center = Offset(size / 2, size / 2);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  // Soft accuracy/context halo.
  canvas.drawCircle(center, 50, Paint()..color = const Color(0x331A73E8));

  // Subtle elevation under the puck.
  canvas.drawCircle(
    center + const Offset(0, 3),
    29,
    Paint()..color = const Color(0x33000000),
  );

  canvas.drawCircle(center, 28, Paint()..color = const Color(0xFFFFFFFF));
  canvas.drawCircle(center, 21, Paint()..color = const Color(0xFF1A73E8));
  final image = await recorder.endRecording().toImage(
    size.toInt(),
    size.toInt(),
  );
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Could not encode location symbol.');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}
