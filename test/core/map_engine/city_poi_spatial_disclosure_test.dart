import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';
import 'package:travel_archive/core/map_engine/style/city_poi_spatial_disclosure.dart';
import '../../fixtures/city_discovery_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  CityPoiSpatialCandidate point(String id, int rank, double lon) =>
      CityPoiSpatialCandidate(id: id, lat: 40, lon: lon, rank: rank);

  test('isolated low rank district labels early, dense tail does not', () {
    final rows = [
      point('hero', 0, 32),
      point('dense-tail', 168, 32.00001),
      point('district', 169, 33),
    ];
    final thresholds = CityPoiSpatialDisclosure.labelMinZooms(rows);
    expect(thresholds['district'], 9.5);
    expect(thresholds['dense-tail'], 18);
    expect(thresholds, CityPoiSpatialDisclosure.labelMinZooms(rows.reversed));
  });

  test('five sparse places get five early discovery opportunities', () {
    final thresholds = CityPoiSpatialDisclosure.labelMinZooms([
      for (var i = 0; i < 5; i++) point('$i', 165 + i, 30 + i * 0.5),
    ]);
    expect(thresholds.length, 5);
    expect(thresholds.values, everyElement(9.5));
  });

  test(
    'icon admission is local, deterministic and never hides isolated ranks',
    () {
      final rows = [
        point('a', 1, 32),
        point('b', 2, 32.001),
        point('c', 3, 32.002),
        point('district', 169, 33),
      ];
      final zooms = CityPoiSpatialDisclosure.iconMinZooms(rows);
      expect(zooms, CityPoiSpatialDisclosure.iconMinZooms(rows.reversed));
      expect(zooms['a'], 8.8);
      expect(zooms['district'], 8.8);
      expect(zooms['b'], greaterThan(12));
      expect(zooms['c'], lessThan(zooms['b']!));
      // C fills available space while B is hidden by A; when B opens later it
      // must respect C's established space instead of evicting it.
      var admitted = <String>{};
      for (double z = 8.8; z <= 22; z += 0.125) {
        final next = zooms.keys.where((id) => zooms[id]! <= z).toSet();
        expect(next.containsAll(admitted), isTrue);
        admitted = next;
      }
      expect(admitted, rows.map((row) => row.id).toSet());
    },
  );

  test('coincident icons do not force an overlap at ordinary zoom', () {
    expect(
      CityPoiSpatialDisclosure.iconMinZooms([
        point('b', 1, 32),
        point('a', 1, 32),
      ]),
      {'a': 8.8, 'b': 24},
    );
  });

  test('coincident coordinates stay finite and ties are deterministic', () {
    final rows = [point('b', 0, 32), point('a', 0, 32)];
    expect(CityPoiSpatialDisclosure.labelMinZooms(rows), {'a': 9.5, 'b': 18});
  });

  test('antimeridian neighbors are not treated as isolated districts', () {
    final thresholds = CityPoiSpatialDisclosure.labelMinZooms([
      point('a', 0, 179.99999),
      point('b', 1, -179.99999),
    ]);
    expect(thresholds['b'], 18);
  });

  test('real Ankara and Istanbul catalogs retain every stable ID', () {
    final rows = (jsonDecode(cityDiscoveryCatalogJson) as List).cast<Map>();
    for (final city in ['tr:ankara', 'tr:istanbul']) {
      final candidates = rows
          .where((r) => r['city'] == city)
          .map(
            (r) => CityPoiSpatialCandidate(
              id: r['id'] as String,
              lat: (r['lat'] as num).toDouble(),
              lon: (r['lon'] as num).toDouble(),
              rank: r['rank'] as int,
            ),
          )
          .toList();
      final result = CityPoiSpatialDisclosure.labelMinZooms(candidates);
      expect(result.keys.toSet(), candidates.map((r) => r.id).toSet());
      expect(result.length, city == 'tr:ankara' ? 95 : 169);
      expect(result.values, everyElement(inInclusiveRange(9.5, 18.0)));
      expect(
        result,
        CityPoiSpatialDisclosure.labelMinZooms(candidates.reversed),
      );
      expect(result.values.where((z) => z <= 12).length, greaterThan(1));
      final icons = CityPoiSpatialDisclosure.iconMinZooms(candidates);
      expect(icons.keys.toSet(), result.keys.toSet());
      expect(icons, CityPoiSpatialDisclosure.iconMinZooms(candidates.reversed));
      for (final zoom in [10.0, 12.0, 13.5, 16.0, 18.0]) {
        final visible = candidates.where((p) => icons[p.id]! <= zoom).toList();
        double mercatorY(double latitude) {
          final lat = latitude * math.pi / 180;
          return (1 - math.log(math.tan(math.pi / 4 + lat / 2)) / math.pi) / 2;
        }

        for (var i = 0; i < visible.length; i++) {
          for (var j = i + 1; j < visible.length; j++) {
            final a = visible[i];
            final b = visible[j];
            final dx = (a.lon - b.lon) / 360;
            final dy = mercatorY(a.lat) - mercatorY(b.lat);
            final pixels =
                math.sqrt(dx * dx + dy * dy) * 512 * math.pow(2, zoom);
            expect(
              pixels + 0.001,
              greaterThanOrEqualTo(
                CityPoiSpatialDisclosure.iconSpacingAtZoom(zoom),
              ),
              reason: '$city z$zoom: ${a.id} / ${b.id}',
            );
          }
        }
      }
    }
  });

  test(
    'City sprite raster size follows density, retaining logical size',
    () async {
      for (final dpr in [1.0, 2.0, 2.75, 3.0]) {
        final bytes = await cityPoiIconBytes(
          'museum',
          'default',
          devicePixelRatio: dpr,
        );
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        expect(frame.image.width / dpr, closeTo(31.2, 1));
        expect(frame.image.height, frame.image.width);
        frame.image.dispose();
        codec.dispose();
      }
    },
  );
}
