import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:travel_archive/core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';

void main() {
  testWidgets('Country capsule is adaptive and keeps every status in one PNG', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await (FontLoader(
        'Inter',
      )..addFont(rootBundle.load('assets/fonts/inter-bold.ttf'))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      final images = <ui.Image>[];
      for (final entry in const <(String, String)>[
        ('Antalya', 'default'),
        ('Bursa', 'visited'),
        ('Ankara', 'planned'),
        ('Çanakkale', 'wishlist'),
      ]) {
        final bytes = await countryDestinationCapsuleBytes(
          title: entry.$1,
          status: entry.$2,
        );
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        codec.dispose();
        expect(frame.image.height, 52);
        expect(frame.image.width, inInclusiveRange(82, 180));
        images.add(frame.image);
      }
      expect(images.last.width, greaterThan(images[1].width));

      final previewPath = Platform.environment['COUNTRY_CAPSULE_PREVIEW_PATH'];
      if (previewPath != null && previewPath.isNotEmpty) {
        const previewWidth = 220;
        const rowHeight = 64;
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder)
          ..drawColor(const ui.Color(0xfff5f1ea), ui.BlendMode.src);
        for (var index = 0; index < images.length; index++) {
          canvas.drawImage(
            images[index],
            ui.Offset(8, (6 + index * rowHeight).toDouble()),
            ui.Paint(),
          );
        }
        final preview = await recorder.endRecording().toImage(
          previewWidth,
          rowHeight * images.length,
        );
        final data = await preview.toByteData(format: ui.ImageByteFormat.png);
        await File(previewPath).writeAsBytes(data!.buffer.asUint8List());
        preview.dispose();
      }
      for (final image in images) {
        image.dispose();
      }
    });
  });

  test('capsule image identity changes with content and status', () {
    final base = countryDestinationCapsuleImageId(
      domainId: 'ankara',
      title: 'Ankara',
      status: 'default',
    );
    expect(
      countryDestinationCapsuleImageId(
        domainId: 'ankara',
        title: 'Ankara',
        status: 'visited',
      ),
      isNot(base),
    );
    expect(
      countryDestinationCapsuleImageId(
        domainId: 'istanbul',
        title: 'İstanbul',
        status: 'default',
      ),
      isNot(base),
    );
    expect(
      countryDestinationCapsuleImageId(
        domainId: 'ankara',
        title: 'Ankara',
        status: 'default',
        kind: CountryMapCapsuleKind.country,
      ),
      isNot(base),
    );
  });
}
