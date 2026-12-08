import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../core/offline_map/offline_map_provider_policy.dart';
import '../presentation/map/travel_place_map_basics.dart';

const int _poiTileZoom = 14;
const int _maxCachedPoiTiles = 24;
const Duration _networkTimeout = Duration(seconds: 6);

/// Lazily reads only the z14 vector tiles intersecting a long-press radius.
///
/// Nothing is fetched or decoded while a City screen opens. The first request
/// happens only after the user long-presses, and decoded tiles are kept in a
/// small process-local LRU for subsequent nearby presses.
class TravelMapPoiTileDiscoveryService {
  TravelMapPoiTileDiscoveryService({http.Client? client})
    : _client = client ?? http.Client();

  static final instance = TravelMapPoiTileDiscoveryService();

  final http.Client _client;
  final LinkedHashMap<String, List<Object?>> _decodedTileCache =
      LinkedHashMap<String, List<Object?>>();
  Future<String>? _tileTemplateRequest;

  Future<List<Object?>> discover(mgl.LatLng coordinates) async {
    final template = await _tileTemplate();
    final tiles = _travelMapPoiTilesForRadius(
      latitude: coordinates.latitude,
      longitude: coordinates.longitude,
    );
    final collected = <Object?>[];
    final missing = <_PoiTileCoordinate>[];

    for (final tile in tiles) {
      final cached = _takeCached(tile.cacheKey);
      if (cached == null) {
        missing.add(tile);
      } else {
        collected.addAll(cached);
      }
    }

    if (missing.isNotEmpty) {
      final downloaded = await Future.wait(
        missing.map((tile) => _downloadTile(template, tile)),
      );
      final encodedTiles = <Map<String, Object>>[];
      final downloadedKeys = <String>{};
      for (var index = 0; index < missing.length; index++) {
        final bytes = downloaded[index];
        if (bytes == null) continue;
        final tile = missing[index];
        downloadedKeys.add(tile.cacheKey);
        encodedTiles.add(<String, Object>{
          'z': tile.z,
          'x': tile.x,
          'y': tile.y,
          'bytes': bytes,
        });
      }

      final decoded = encodedTiles.isEmpty
          ? const <Map<String, Object?>>[]
          : await compute(decodeTravelMapPoiVectorTiles, encodedTiles);
      final byTile = <String, List<Object?>>{};
      for (final feature in decoded) {
        final tileKey = feature.remove('_tileKey');
        if (tileKey is! String) continue;
        byTile.putIfAbsent(tileKey, () => <Object?>[]).add(feature);
      }
      for (final tile in missing) {
        if (!downloadedKeys.contains(tile.cacheKey)) continue;
        final features = byTile[tile.cacheKey] ?? const <Object?>[];
        _cache(tile.cacheKey, features);
        collected.addAll(features);
      }
    }
    return List<Object?>.unmodifiable(collected);
  }

  List<Object?>? _takeCached(String key) {
    final value = _decodedTileCache.remove(key);
    if (value != null) _decodedTileCache[key] = value;
    return value;
  }

  void _cache(String key, List<Object?> value) {
    _decodedTileCache.remove(key);
    _decodedTileCache[key] = List<Object?>.unmodifiable(value);
    while (_decodedTileCache.length > _maxCachedPoiTiles) {
      _decodedTileCache.remove(_decodedTileCache.keys.first);
    }
  }

  Future<String> _tileTemplate() {
    final active = _tileTemplateRequest;
    if (active != null) return active;
    final request = _loadTileTemplate();
    _tileTemplateRequest = request;
    request.catchError((Object _) {
      if (identical(_tileTemplateRequest, request)) {
        _tileTemplateRequest = null;
      }
      return '';
    });
    return request;
  }

  Future<String> _loadTileTemplate() async {
    final response = await _client
        .get(Uri.parse(OpenFreeMapResourceGraph.tileJsonUrl))
        .timeout(_networkTimeout);
    if (response.statusCode != 200) {
      throw StateError('POI TileJSON HTTP ${response.statusCode}');
    }
    final payload = jsonDecode(response.body);
    final tiles = payload is Map ? payload['tiles'] : null;
    final candidate = tiles is List && tiles.isNotEmpty ? tiles.first : null;
    if (candidate is! String ||
        !candidate.contains('{z}') ||
        !candidate.contains('{x}') ||
        !candidate.contains('{y}')) {
      throw const FormatException('POI TileJSON has no vector template');
    }
    final uri = Uri.tryParse(candidate);
    if (!OpenFreeMapOfflinePolicy.allowsHost(uri)) {
      throw const FormatException('POI tile template host is not allowed');
    }
    return candidate;
  }

  Future<Uint8List?> _downloadTile(
    String template,
    _PoiTileCoordinate tile,
  ) async {
    final url = template
        .replaceAll('{z}', '${tile.z}')
        .replaceAll('{x}', '${tile.x}')
        .replaceAll('{y}', '${tile.y}');
    try {
      final response = await _client
          .get(
            Uri.parse(url),
            headers: const <String, String>{
              'Accept':
                  'application/x-protobuf,application/vnd.mapbox-vector-tile',
            },
          )
          .timeout(_networkTimeout);
      return response.statusCode == 200 ? response.bodyBytes : null;
    } catch (_) {
      return null;
    }
  }
}

List<_PoiTileCoordinate> _travelMapPoiTilesForRadius({
  required double latitude,
  required double longitude,
  double radiusMeters = travelMapPoiSourceQueryRadiusMeters,
  int zoom = _poiTileZoom,
}) {
  const metersPerLatitudeDegree = 111320.0;
  final safeLatitude = latitude.clamp(-85.05112878, 85.05112878).toDouble();
  final wrappedLongitude = ((longitude + 180) % 360 + 360) % 360 - 180;
  final latitudeDelta = radiusMeters / metersPerLatitudeDegree;
  final longitudeDelta =
      radiusMeters /
      (metersPerLatitudeDegree *
          math.max(math.cos(safeLatitude * math.pi / 180).abs(), 0.01));
  final north = (safeLatitude + latitudeDelta).clamp(-85.05112878, 85.05112878);
  final south = (safeLatitude - latitudeDelta).clamp(-85.05112878, 85.05112878);
  final worldSize = 1 << zoom;
  final westWorld = (wrappedLongitude - longitudeDelta + 180) / 360 * worldSize;
  final eastWorld = (wrappedLongitude + longitudeDelta + 180) / 360 * worldSize;
  final minRawX = westWorld.floor();
  final maxRawX = eastWorld.floor();
  final minY = _latitudeToTileY(
    north,
    worldSize,
  ).floor().clamp(0, worldSize - 1);
  final maxY = _latitudeToTileY(
    south,
    worldSize,
  ).floor().clamp(0, worldSize - 1);
  final result = <_PoiTileCoordinate>[];
  for (var rawX = minRawX; rawX <= maxRawX; rawX++) {
    final x = ((rawX % worldSize) + worldSize) % worldSize;
    for (var y = minY; y <= maxY; y++) {
      result.add(_PoiTileCoordinate(zoom, x, y));
    }
  }
  return result;
}

double _latitudeToTileY(num latitude, int worldSize) {
  final radians = latitude * math.pi / 180;
  return (1 - math.log(math.tan(radians) + 1 / math.cos(radians)) / math.pi) /
      2 *
      worldSize;
}

class _PoiTileCoordinate {
  final int z;
  final int x;
  final int y;

  const _PoiTileCoordinate(this.z, this.x, this.y);

  String get cacheKey => '$z/$x/$y';
}

/// Minimal Mapbox Vector Tile decoder for the OpenMapTiles `poi` point layer.
/// The function is top-level so Flutter can execute it in a worker isolate.
@visibleForTesting
List<Map<String, Object?>> decodeTravelMapPoiVectorTiles(
  List<Map<String, Object>> encodedTiles,
) {
  final result = <Map<String, Object?>>[];
  for (final encoded in encodedTiles) {
    final z = encoded['z'];
    final x = encoded['x'];
    final y = encoded['y'];
    final bytes = encoded['bytes'];
    if (z is! int || x is! int || y is! int || bytes is! Uint8List) continue;
    final reader = _PbfReader(bytes);
    while (!reader.isAtEnd) {
      final tag = reader.readVarint();
      final field = tag >> 3;
      final wire = tag & 7;
      if (field == 3 && wire == 2) {
        final layerBytes = reader.readBytes();
        result.addAll(_decodePoiLayer(layerBytes, z: z, x: x, y: y));
      } else {
        reader.skip(wire);
      }
    }
  }
  return result;
}

List<Map<String, Object?>> _decodePoiLayer(
  Uint8List bytes, {
  required int z,
  required int x,
  required int y,
}) {
  final reader = _PbfReader(bytes);
  String? name;
  var extent = 4096;
  final keys = <String>[];
  final values = <Object?>[];
  final featurePayloads = <Uint8List>[];
  while (!reader.isAtEnd) {
    final tag = reader.readVarint();
    final field = tag >> 3;
    final wire = tag & 7;
    if (field == 1 && wire == 2) {
      name = utf8.decode(reader.readBytes(), allowMalformed: true);
    } else if (field == 2 && wire == 2) {
      featurePayloads.add(reader.readBytes());
    } else if (field == 3 && wire == 2) {
      keys.add(utf8.decode(reader.readBytes(), allowMalformed: true));
    } else if (field == 4 && wire == 2) {
      values.add(_decodeValue(reader.readBytes()));
    } else if (field == 5 && wire == 0) {
      extent = reader.readVarint();
    } else {
      reader.skip(wire);
    }
  }
  if (name != 'poi' || extent <= 0) return const <Map<String, Object?>>[];

  final tileKey = '$z/$x/$y';
  return featurePayloads
      .map(
        (feature) => _decodePoiFeature(
          feature,
          keys: keys,
          values: values,
          extent: extent,
          z: z,
          x: x,
          y: y,
          tileKey: tileKey,
        ),
      )
      .whereType<Map<String, Object?>>()
      .toList(growable: false);
}

Map<String, Object?>? _decodePoiFeature(
  Uint8List bytes, {
  required List<String> keys,
  required List<Object?> values,
  required int extent,
  required int z,
  required int x,
  required int y,
  required String tileKey,
}) {
  final reader = _PbfReader(bytes);
  int? id;
  var geometryType = 0;
  var tags = const <int>[];
  var geometry = const <int>[];
  while (!reader.isAtEnd) {
    final tag = reader.readVarint();
    final field = tag >> 3;
    final wire = tag & 7;
    if (field == 1 && wire == 0) {
      id = reader.readVarint();
    } else if (field == 2 && wire == 2) {
      tags = _readPackedVarints(reader.readBytes());
    } else if (field == 3 && wire == 0) {
      geometryType = reader.readVarint();
    } else if (field == 4 && wire == 2) {
      geometry = _readPackedVarints(reader.readBytes());
    } else {
      reader.skip(wire);
    }
  }
  if (geometryType != 1 || geometry.isEmpty) return null;
  final point = _decodeFirstPoint(geometry);
  if (point == null) return null;

  final properties = <String, Object?>{};
  for (var index = 0; index + 1 < tags.length; index += 2) {
    final keyIndex = tags[index];
    final valueIndex = tags[index + 1];
    if (keyIndex < keys.length && valueIndex < values.length) {
      properties[keys[keyIndex]] = values[valueIndex];
    }
  }
  if (travelMapFeatureTitle(properties) == null) return null;
  final worldSize = 1 << z;
  final worldX = (x + point.x / extent) / worldSize;
  final worldY = (y + point.y / extent) / worldSize;
  final longitude = worldX * 360 - 180;
  final mercator = math.pi * (1 - 2 * worldY);
  final sinh = (math.exp(mercator) - math.exp(-mercator)) / 2;
  final latitude = math.atan(sinh) * 180 / math.pi;
  return <String, Object?>{
    '_tileKey': tileKey,
    'id': ?id,
    'type': 'Feature',
    'properties': properties,
    'geometry': <String, Object>{
      'type': 'Point',
      'coordinates': <double>[longitude, latitude],
    },
  };
}

math.Point<int>? _decodeFirstPoint(List<int> geometry) {
  var cursor = 0;
  var x = 0;
  var y = 0;
  while (cursor < geometry.length) {
    final commandInteger = geometry[cursor++];
    final command = commandInteger & 7;
    final count = commandInteger >> 3;
    if (command == 1 || command == 2) {
      for (var index = 0; index < count; index++) {
        if (cursor + 1 >= geometry.length) return null;
        x += _zigZagDecode(geometry[cursor++]);
        y += _zigZagDecode(geometry[cursor++]);
        if (command == 1) return math.Point<int>(x, y);
      }
    } else if (command != 7) {
      return null;
    }
  }
  return null;
}

List<int> _readPackedVarints(Uint8List bytes) {
  final reader = _PbfReader(bytes);
  final result = <int>[];
  while (!reader.isAtEnd) {
    result.add(reader.readVarint());
  }
  return result;
}

Object? _decodeValue(Uint8List bytes) {
  final reader = _PbfReader(bytes);
  Object? value;
  while (!reader.isAtEnd) {
    final tag = reader.readVarint();
    final field = tag >> 3;
    final wire = tag & 7;
    if (field == 1 && wire == 2) {
      value = utf8.decode(reader.readBytes(), allowMalformed: true);
    } else if (field == 2 && wire == 5) {
      value = reader.readFloat32();
    } else if (field == 3 && wire == 1) {
      value = reader.readFloat64();
    } else if ((field == 4 || field == 5) && wire == 0) {
      value = reader.readVarint();
    } else if (field == 6 && wire == 0) {
      value = _zigZagDecode(reader.readVarint());
    } else if (field == 7 && wire == 0) {
      value = reader.readVarint() != 0;
    } else {
      reader.skip(wire);
    }
  }
  return value;
}

int _zigZagDecode(int value) => (value >> 1) ^ -(value & 1);

class _PbfReader {
  _PbfReader(this.bytes);

  final Uint8List bytes;
  int offset = 0;

  bool get isAtEnd => offset >= bytes.length;

  int readVarint() {
    var value = 0;
    var shift = 0;
    while (offset < bytes.length && shift < 64) {
      final byte = bytes[offset++];
      value |= (byte & 0x7f) << shift;
      if ((byte & 0x80) == 0) return value;
      shift += 7;
    }
    throw const FormatException('Invalid vector-tile varint');
  }

  Uint8List readBytes() {
    final length = readVarint();
    final end = offset + length;
    if (length < 0 || end > bytes.length) {
      throw const FormatException('Invalid vector-tile field length');
    }
    final value = Uint8List.sublistView(bytes, offset, end);
    offset = end;
    return value;
  }

  double readFloat32() {
    _ensureAvailable(4);
    final value = ByteData.sublistView(
      bytes,
      offset,
      offset + 4,
    ).getFloat32(0, Endian.little);
    offset += 4;
    return value;
  }

  double readFloat64() {
    _ensureAvailable(8);
    final value = ByteData.sublistView(
      bytes,
      offset,
      offset + 8,
    ).getFloat64(0, Endian.little);
    offset += 8;
    return value;
  }

  void skip(int wireType) {
    switch (wireType) {
      case 0:
        readVarint();
      case 1:
        _ensureAvailable(8);
        offset += 8;
      case 2:
        final length = readVarint();
        _ensureAvailable(length);
        offset += length;
      case 5:
        _ensureAvailable(4);
        offset += 4;
      default:
        throw FormatException('Unsupported vector-tile wire type $wireType');
    }
  }

  void _ensureAvailable(int length) {
    if (length < 0 || offset + length > bytes.length) {
      throw const FormatException('Unexpected end of vector tile');
    }
  }
}
