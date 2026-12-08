import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_map_snapshot_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  testWidgets('renders a PNG snapshot for mapped pins', (tester) async {
    final bytes = await tester.runAsync(
      () => const TravelBookMapSnapshotService().renderSnapshot(
        pins: const [
          MapPin(lat: 41.0082, lon: 28.9784, label: 'Istanbul', order: 0),
          MapPin(lat: 48.8566, lon: 2.3522, label: 'Paris', order: 1),
          MapPin(lat: 35.6762, lon: 139.6503, label: 'Tokyo', order: 2),
        ],
        theme: minimalTheme,
        viewportMode: TravelBookMapViewportMode.fullWorld,
        visualStyle: TravelBookMapVisualStyle.darkSatellite,
        showLabels: false,
      ),
    );

    expect(bytes, isNotNull);
    final resolvedBytes = bytes!;
    expect(resolvedBytes, isNotEmpty);
    expect(resolvedBytes.take(8).toList(), <int>[
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
    ]);
  });

  test('resolveAtlasViewport keeps regional trips regional', () {
    final canvas = const Size(1600, 950);

    final westernEurope = resolveAtlasViewport(
      points: const [
        Offset(2.3522, 48.8566),
        Offset(12.4964, 41.9028),
        Offset(2.1734, 41.3851),
      ],
      canvasSize: canvas,
    );
    expect(westernEurope.west, greaterThan(-25));
    expect(westernEurope.east, lessThan(35));

    final europeEastMed = resolveAtlasViewport(
      points: const [
        Offset(28.9784, 41.0082),
        Offset(14.4378, 50.0755),
        Offset(23.7275, 37.9838),
        Offset(4.9041, 52.3676),
      ],
      canvasSize: canvas,
    );
    expect(europeEastMed.west, greaterThan(-20));
    expect(europeEastMed.east, lessThan(45));
    expect(europeEastMed.north, greaterThan(52));

    final europeKyoto = resolveAtlasViewport(
      points: const [
        Offset(2.3522, 48.8566),
        Offset(12.4964, 41.9028),
        Offset(135.7681, 35.0116),
      ],
      canvasSize: canvas,
    );
    expect(europeKyoto.width, greaterThan(120));
    expect(europeKyoto.width, lessThan(220));
    expect(europeKyoto.west, greaterThan(-45));
    expect(europeKyoto.east, lessThan(175));

    final middleEast = resolveAtlasViewport(
      points: const [
        Offset(28.9784, 41.0082),
        Offset(35.9304, 31.9516),
        Offset(31.2357, 30.0444),
        Offset(55.2708, 25.2048),
        Offset(58.4059, 23.5880),
      ],
      canvasSize: canvas,
    );
    expect(middleEast.west, greaterThan(5));
    expect(middleEast.east, lessThan(80));
    expect(middleEast.south, lessThan(24));

    final shortTrip = resolveAtlasViewport(
      points: const [Offset(28.9784, 41.0082), Offset(29.05, 40.99)],
      canvasSize: canvas,
    );
    expect(shortTrip.width, greaterThanOrEqualTo(22));
    expect(shortTrip.height, greaterThanOrEqualTo(12));

    final onePin = resolveAtlasViewport(
      points: const [Offset(28.9784, 41.0082)],
      canvasSize: canvas,
    );
    expect(onePin.width, greaterThanOrEqualTo(18));
    expect(onePin.height, greaterThanOrEqualTo(10));

    final sparseFallback = resolveAtlasViewport(
      points: const [Offset(double.nan, 41), Offset(20, double.infinity)],
      canvasSize: canvas,
    );
    expect(sparseFallback.west, -35);
    expect(sparseFallback.east, 55);
  });
}
