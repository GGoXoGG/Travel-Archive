import 'dart:convert';
import 'dart:io';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_atlas_layout_service.dart';

void main() {
  const atlasSize = Size(1200, 650);

  group('canonical atlas viewport', () {
    TravelBookResolvedMapViewport viewport(List<Offset> points) =>
        resolveAtlasViewport(points: points, canvasSize: atlasSize);

    test('single city and country-scale routes remain intentional', () {
      final single = viewport(const [Offset(32.85, 39.93)]);
      final country = viewport(const [Offset(26.1, 38.4), Offset(44.8, 41.1)]);
      expect(single.width, inInclusiveRange(18, 30));
      expect(country.width, lessThan(50));
    });

    test('regional, transatlantic and regression routes auto-fit', () {
      final europe = viewport(const [
        Offset(-0.13, 51.5),
        Offset(2.35, 48.86),
        Offset(12.49, 41.9),
      ]);
      final transatlantic = viewport(const [
        Offset(-74.0, 40.7),
        Offset(2.35, 48.86),
      ]);
      final regression = viewport(const [
        Offset(-104.62, 50.45), // Regina
        Offset(-0.63, 35.70), // Oran
        Offset(19.82, 41.33), // Tirana
        Offset(32.49, 37.87), // Central Anatolia
      ]);
      expect(europe.width, lessThan(55));
      expect(transatlantic.isFullWorld, isFalse);
      expect(regression.isFullWorld, isFalse);
      expect(regression.width, lessThan(230));
    });

    test('179E and 179W use a narrow circular longitude arc', () {
      final result = viewport(const [Offset(179, 10), Offset(-179, 12)]);
      expect(result.isFullWorld, isFalse);
      expect(result.width, lessThan(30));
      expect(
        result.normalizeLon(-179) - result.normalizeLon(179),
        closeTo(2, 0.01),
      );
    });

    test('genuinely world-spanning route reaches world view', () {
      final result = viewport(const [
        Offset(-170, -70),
        Offset(-20, 80),
        Offset(130, 0),
      ]);
      expect(result.isFullWorld, isTrue);
    });
  });

  test(
    'Natural Earth polar caps retain land below the Antarctic coastline',
    () {
      final world = resolveFullWorldAtlasViewport(canvasSize: atlasSize);
      for (final resolution in ['110m', '50m']) {
        final json =
            jsonDecode(
                  File(
                    'assets/natural_earth/ne_${resolution}_land.geojson',
                  ).readAsStringSync(),
                )
                as Map;
        var polarCount = 0;
        for (final feature in json['features'] as List) {
          final geometry = feature['geometry'];
          final polygons = geometry['type'] == 'Polygon'
              ? [geometry['coordinates']]
              : geometry['coordinates'] as List;
          for (final polygon in polygons) {
            final rings = <List<Offset>>[
              for (final ring in polygon)
                [
                  for (final point in ring)
                    Offset(
                      (point[0] as num).toDouble(),
                      (point[1] as num).toDouble(),
                    ),
                ],
            ];
            if (!rings.first.any((p) => p.dy < -89.99)) continue;
            polarCount++;
            final path = Path()..fillType = PathFillType.evenOdd;
            for (final copy in TravelBookAtlasGeometry.visiblePolygonCopies(
              rings,
              world,
            )) {
              expect(
                (copy.first.first - copy.first.last).distance,
                lessThan(1e-6),
              );
              for (final ring in copy) {
                path.addPolygon(ring, true);
              }
            }
            expect(path.contains(const Offset(0, -89)), isTrue);
            expect(path.contains(const Offset(0, -60)), isFalse);
          }
        }
        expect(polarCount, greaterThan(0));
      }
    },
  );

  group('dateline geometry', () {
    const viewport = TravelBookResolvedMapViewport(
      west: 165,
      east: 195,
      south: -30,
      north: 70,
    );

    test('route lines never create an accidental cross-map span', () {
      for (final route in [
        const [Offset(179, 35), Offset(-179, 36)], // Tokyo/Honolulu style
        const [Offset(170, 52), Offset(-170, 53)], // Aleutians
        const [Offset(178, -18), Offset(-179, -17)], // Fiji
      ]) {
        final copies = TravelBookAtlasGeometry.visibleLineCopies(
          route,
          viewport,
        );
        expect(copies, isNotEmpty);
        for (final copy in copies) {
          for (var i = 1; i < copy.length; i++) {
            expect((copy[i].dx - copy[i - 1].dx).abs(), lessThan(180));
          }
        }
      }
    });

    test('polygon rings and holes stay together across the dateline', () {
      final copies = TravelBookAtlasGeometry.visiblePolygonCopies(const [
        [
          Offset(178, 10),
          Offset(-178, 10),
          Offset(-178, 20),
          Offset(178, 20),
          Offset(178, 10),
        ],
        [
          Offset(179, 13),
          Offset(-179, 13),
          Offset(-179, 16),
          Offset(179, 16),
          Offset(179, 13),
        ],
      ], viewport);
      expect(copies, isNotEmpty);
      expect(copies.first, hasLength(2));
      for (final ring in copies.first) {
        final xs = ring.map((point) => point.dx);
        expect(
          xs.reduce((a, b) => a > b ? a : b) -
              xs.reduce((a, b) => a < b ? a : b),
          lessThan(10),
        );
      }
    });
  });

  group('label solver', () {
    const solver = TravelBookAtlasLabelSolver();
    const style = TextStyle(fontSize: 16);
    const mapRect = Rect.fromLTWH(0, 0, 500, 260);

    List<TravelBookAtlasLabelPlacement> solve() => solver.solve(
      requests: const [
        TravelBookAtlasLabelRequest(
          id: 'a',
          text: 'Tirana',
          marker: Offset(180, 120),
          priority: 100,
          sourceOrder: 0,
        ),
        TravelBookAtlasLabelRequest(
          id: 'b',
          text: 'Konya Metropolitan',
          marker: Offset(230, 125),
          priority: 90,
          sourceOrder: 1,
        ),
        TravelBookAtlasLabelRequest(
          id: 'c',
          text: 'Oran',
          marker: Offset(285, 120),
          priority: 80,
          sourceOrder: 2,
        ),
      ],
      mapRect: mapRect,
      routePoints: const [Offset(120, 130), Offset(350, 130)],
      markerRadius: 6,
      textStyle: style,
      textDirection: TextDirection.ltr,
    );

    test('is deterministic, measured and collision-free', () {
      final first = solve();
      final second = solve();
      expect(first.map((item) => item.rect), second.map((item) => item.rect));
      final visible = first.where((item) => !item.suppressed).toList();
      for (var i = 0; i < visible.length; i++) {
        expect(mapRect.contains(visible[i].rect!.topLeft), isTrue);
        expect(mapRect.contains(visible[i].rect!.bottomRight), isTrue);
        expect(
          (visible[i].rect!.center - visible[i].request.marker).distance,
          lessThan(90),
        );
        for (var j = i + 1; j < visible.length; j++) {
          expect(visible[i].rect!.overlaps(visible[j].rect!), isFalse);
        }
      }
      expect(first[1].rect!.width, greaterThan(first[2].rect!.width));
    });

    test('second-ring placement exposes a leader line only when needed', () {
      const center = Offset(250, 130);
      final placement = solver
          .solve(
            requests: const [
              TravelBookAtlasLabelRequest(
                id: 'center',
                text: 'Central Stop',
                marker: center,
                priority: 100,
                sourceOrder: 0,
              ),
            ],
            mapRect: mapRect,
            routePoints: const [
              center,
              Offset(250, 105),
              center,
              Offset(275, 105),
              center,
              Offset(275, 130),
              center,
              Offset(275, 155),
              center,
              Offset(250, 155),
              center,
              Offset(225, 155),
              center,
              Offset(225, 130),
              center,
              Offset(225, 105),
            ],
            markerRadius: 6,
            textStyle: style,
            textDirection: TextDirection.ltr,
          )
          .single;
      expect(placement.suppressed, isFalse);
      expect(placement.hasLeaderLine, isTrue);
    });
  });
}
