import 'dart:ui' as ui;
import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_atlas_provider.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_map_snapshot_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';

void main() {
  test('atlas palette follows light and dark book themes', () {
    final light = TravelBookAtlasStyle.fromTheme(modernMagazineTheme);
    final darkTheme = modernMagazineTheme.copyWith(
      colors: const ThemeColorTokens(
        background: '#15171A',
        surface: '#252A30',
        textPrimary: '#F7F3EA',
        textSecondary: '#C8C2B8',
        accent: '#D7A85B',
        divider: '#4B5058',
        coverBackground: '#15171A',
        coverText: '#F7F3EA',
      ),
    );
    final dark = TravelBookAtlasStyle.fromTheme(darkTheme);

    expect(light.paper, isNot(dark.paper));
    expect(light.water, isNot(dark.water));
    expect(light.land, isNot(dark.land));
    expect(light.coastline, isNot(dark.coastline));
    expect(
      (light.water.computeLuminance() - light.land.computeLuminance()).abs(),
      greaterThan(0.08),
      reason: 'light atlas land and water must remain visibly opposed',
    );
    expect(
      (dark.water.computeLuminance() - dark.land.computeLuminance()).abs(),
      greaterThan(0.02),
      reason: 'dark atlas land and water must remain visibly opposed',
    );
    expect(
      dark.paper.computeLuminance(),
      lessThan(light.paper.computeLuminance()),
    );
  });

  testWidgets('NaturalEarthAtlasProvider renders a PNG regional atlas', (
    tester,
  ) async {
    final result = await tester.runAsync(
      () => const NaturalEarthAtlasProvider().renderAtlasBackground(
        pins: const [
          MapPin(lat: 41.0082, lon: 28.9784, label: 'Istanbul', order: 0),
          MapPin(lat: 37.9838, lon: 23.7275, label: 'Athens', order: 1),
          MapPin(lat: 52.3676, lon: 4.9041, label: 'Amsterdam', order: 2),
        ],
        pixelSize: const Size(1200, 720),
        style: TravelBookAtlasStyle.premium(),
      ),
    );

    expect(result, isNotNull);
    expect(result!.provider, TravelBookAtlasProviderKind.naturalEarth);
    expect(result.viewport.west, greaterThan(-25));
    expect(result.viewport.east, lessThan(55));
    expect(result.bytes.take(8).toList(), const <int>[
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

  testWidgets('NaturalEarthAtlasProvider selects 110m for wide Eurasia', (
    tester,
  ) async {
    final result = await tester.runAsync(
      () => const NaturalEarthAtlasProvider().renderAtlasBackground(
        pins: const [
          MapPin(lat: 48.8566, lon: 2.3522, label: 'Paris', order: 0),
          MapPin(lat: 41.9028, lon: 12.4964, label: 'Rome', order: 1),
          MapPin(lat: 35.0116, lon: 135.7681, label: 'Kyoto', order: 2),
        ],
        pixelSize: const Size(1200, 720),
        style: TravelBookAtlasStyle.premium(),
      ),
    );

    expect(result, isNotNull);
    expect(result!.scale, TravelBookAtlasScale.naturalEarth110m);
    expect(result.viewport.west, greaterThan(-45));
    expect(result.viewport.east, lessThan(175));
  });

  testWidgets(
    'full world paints Antarctica as land rather than an inverted band',
    (tester) async {
      await tester.runAsync(() async {
        final style = TravelBookAtlasStyle.premium();
        final result = await const NaturalEarthAtlasProvider()
            .renderAtlasBackground(
              pins: const [],
              pixelSize: const Size(1200, 720),
              style: style,
              viewportMode: TravelBookMapViewportMode.fullWorld,
            );
        expect(result, isNotNull);
        final codec = await ui.instantiateImageCodec(result!.bytes);
        final frame = await codec.getNextFrame();
        final rgba = (await frame.image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        int pixelAt(double latitude) {
          final y =
              ((result.viewport.north - latitude) /
                      result.viewport.height *
                      frame.image.height)
                  .floor();
          final offset = (y * frame.image.width + frame.image.width ~/ 2) * 4;
          return (rgba.getUint8(offset + 3) << 24) |
              (rgba.getUint8(offset) << 16) |
              (rgba.getUint8(offset + 1) << 8) |
              rgba.getUint8(offset + 2);
        }

        expect(pixelAt(-89), style.land.toARGB32());
        expect(pixelAt(-60), style.water.toARGB32());
        final output = Platform.environment['ATLAS_REVIEW_OUTPUT'];
        if (output != null) await File(output).writeAsBytes(result.bytes);
        frame.image.dispose();
        codec.dispose();
      });
    },
  );

  test('TravelBookAtlasService falls through null providers', () async {
    final service = TravelBookAtlasService(
      providers: const [_NullAtlasProvider(), _FixedAtlasProvider()],
    );

    final result = await service.renderAtlasBackground(
      pins: const [],
      pixelSize: const Size(20, 12),
      style: TravelBookAtlasStyle.premium(),
    );

    expect(result, isNotNull);
    expect(result!.provider, TravelBookAtlasProviderKind.minimalLandmass);
    expect(result.bytes, const [1, 2, 3]);
  });

  test('Page 2 static route band no longer uses dynamic geography', () {
    final source = File(
      'lib/features/travel_book_v2/application/travel_book_render_summary_painters.dart',
    ).readAsStringSync();
    final start = source.indexOf('void _paintStaticEditorialMapBand');
    final end = source.indexOf('void _paintStaticVectorRouteBackdrop');
    expect(start, greaterThanOrEqualTo(0));
    expect(end, greaterThan(start));
    final methodBody = source.substring(start, end);

    expect(methodBody, isNot(contains('resolveAtlasViewport')));
    expect(methodBody, isNot(contains('worldMapPolygons')));
    expect(methodBody, isNot(contains('routePoints')));
  });
}

class _NullAtlasProvider implements TravelBookAtlasProvider {
  const _NullAtlasProvider();

  @override
  Future<TravelBookAtlasResult?> renderAtlasBackground({
    required List<MapPin> pins,
    required Size pixelSize,
    required TravelBookAtlasStyle style,
    TravelBookMapViewportMode viewportMode = TravelBookMapViewportMode.fitRoute,
  }) async {
    return null;
  }
}

class _FixedAtlasProvider implements TravelBookAtlasProvider {
  const _FixedAtlasProvider();

  @override
  Future<TravelBookAtlasResult?> renderAtlasBackground({
    required List<MapPin> pins,
    required Size pixelSize,
    required TravelBookAtlasStyle style,
    TravelBookMapViewportMode viewportMode = TravelBookMapViewportMode.fitRoute,
  }) async {
    return TravelBookAtlasResult(
      bytes: Uint8List.fromList(const [1, 2, 3]),
      viewport: const TravelBookResolvedMapViewport(
        west: -10,
        east: 10,
        south: -5,
        north: 5,
      ),
      scale: TravelBookAtlasScale.minimalFallback,
      provider: TravelBookAtlasProviderKind.minimalLandmass,
    );
  }
}
