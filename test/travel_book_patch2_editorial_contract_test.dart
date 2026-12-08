import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('map action restores the generated atlas instead of a manual map', () {
    final addPage = File(
      'lib/features/travel_book_v2/presentation/editor/'
      'travel_book_editor_add_page_flow.dart',
    ).readAsStringSync();
    final pagination = File(
      'lib/features/travel_book_v2/application/'
      'travel_book_pagination_service.dart',
    ).readAsStringSync();
    expect(addPage, isNot(contains('_addManualMapPage')));
    expect(addPage, contains('_TravelBookAddPageAction.map'));
    expect(
      addPage,
      contains('templateId: TravelBookTemplateId.summaryWorldMap'),
    );
    expect(addPage, contains('enableMapPages: true'));
    expect(pagination, contains('TravelBookTemplateId.summaryWorldMap'));
  });

  test('atlas and closing fallback do not draw obsolete branding', () {
    final atlas = File(
      'lib/features/travel_book_v2/application/rendering/'
      'travel_book_atlas_renderer.dart',
    ).readAsStringSync();
    final pdf = File(
      'lib/features/travel_book_v2/application/rendering/'
      'travel_book_pdf_renderer.dart',
    ).readAsStringSync();
    expect(atlas, isNot(contains('_paintSeal')));
    expect(atlas, isNot(contains("text: 'TRAVEL ARCHIVE'")));
    expect(pdf, isNot(contains('_buildPdfClosingSeal')));
  });

  test('closing decoration has no opaque pixels in old seal center', () async {
    final bytes = File(
      'assets/travel_book/closing_editorial_decoration.png',
    ).readAsBytesSync();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    expect(data, isNotNull);
    final rgba = data!.buffer.asUint8List();
    int alpha(int x, int y) => rgba[(y * frame.image.width + x) * 4 + 3];
    expect(alpha(714, 127), 0);
    expect(alpha(500, 700), greaterThan(0));
    frame.image.dispose();
    codec.dispose();
  });
}
