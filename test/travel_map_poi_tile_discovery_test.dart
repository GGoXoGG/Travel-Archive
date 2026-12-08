import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;
import 'package:travel_archive/features/travel_place/application/travel_map_poi_tile_discovery.dart';

void main() {
  test('on-demand z14 tile decoder returns named POI point features', () async {
    const tileX = 8761;
    const tileY = 6089;
    const worldSize = 1 << 14;
    final longitude = (tileX + 0.5) / worldSize * 360 - 180;
    final mercator = math.pi * (1 - 2 * (tileY + 0.5) / worldSize);
    final sinh = (math.exp(mercator) - math.exp(-mercator)) / 2;
    final latitude = math.atan(sinh) * 180 / math.pi;
    var tileRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/planet') {
        return http.Response(
          jsonEncode(<String, Object>{
            'tiles': <String>[
              'https://tiles.openfreemap.org/planet/test/{z}/{x}/{y}.pbf',
            ],
          }),
          200,
        );
      }
      tileRequests++;
      return http.Response.bytes(_singlePoiVectorTile(), 200);
    });
    final service = TravelMapPoiTileDiscoveryService(client: client);

    final features = await service.discover(mgl.LatLng(latitude, longitude));

    expect(tileRequests, 1);
    expect(features, hasLength(1));
    final feature = features.single as Map;
    expect(feature['id'], 1231);
    expect((feature['properties'] as Map)['name'], 'Test Museum');
    final coordinates = (feature['geometry'] as Map)['coordinates'] as List;
    expect(coordinates[0], closeTo(longitude, 0.00001));
    expect(coordinates[1], closeTo(latitude, 0.00001));

    final cached = await service.discover(mgl.LatLng(latitude, longitude));
    expect(cached, hasLength(1));
    expect(tileRequests, 1);
  });
}

Uint8List _singlePoiVectorTile() {
  final feature = <int>[
    ..._fieldVarint(1, 1231),
    ..._fieldBytes(2, _packed(<int>[0, 0, 1, 1])),
    ..._fieldVarint(3, 1),
    ..._fieldBytes(4, _packed(<int>[9, 4096, 4096])),
  ];
  final layer = <int>[
    ..._fieldBytes(1, utf8.encode('poi')),
    ..._fieldBytes(2, feature),
    ..._fieldBytes(3, utf8.encode('name')),
    ..._fieldBytes(3, utf8.encode('class')),
    ..._fieldBytes(4, _fieldBytes(1, utf8.encode('Test Museum'))),
    ..._fieldBytes(4, _fieldBytes(1, utf8.encode('museum'))),
    ..._fieldVarint(5, 4096),
    ..._fieldVarint(15, 2),
  ];
  return Uint8List.fromList(_fieldBytes(3, layer));
}

List<int> _packed(List<int> values) => <int>[
  for (final value in values) ..._varint(value),
];

List<int> _fieldVarint(int field, int value) => <int>[
  ..._varint(field << 3),
  ..._varint(value),
];

List<int> _fieldBytes(int field, List<int> value) => <int>[
  ..._varint((field << 3) | 2),
  ..._varint(value.length),
  ...value,
];

List<int> _varint(int value) {
  final result = <int>[];
  var remaining = value;
  while (remaining >= 0x80) {
    result.add((remaining & 0x7f) | 0x80);
    remaining >>= 7;
  }
  result.add(remaining);
  return result;
}
