import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const application = 'lib/features/travel_book_v2/application';
  const rendering = '$application/rendering';

  test('render-service remains a small stable facade', () {
    final source = File(
      '$application/travel_book_render_service.dart',
    ).readAsStringSync();
    final lineCount = '\n'.allMatches(source).length + 1;

    expect(lineCount, lessThanOrEqualTo(180));
    expect(source, contains('class TravelBookRenderService'));
    expect(source, contains('TravelBookRenderCoordinator'));
    expect(source, isNot(contains('../presentation/')));
    expect(source, isNot(contains('pw.Document(')));
  });

  test('render ownership is split into focused, non-cyclic part modules', () {
    const parts = <String>[
      'travel_book_render_shared.dart',
      'travel_book_pdf_renderer.dart',
      'travel_book_atlas_renderer.dart',
      'travel_book_preview_renderer.dart',
      'travel_book_preview_cover.dart',
      'travel_book_preview_summary_editorial.dart',
    ];

    for (final name in parts) {
      final file = File('$rendering/$name');
      final source = file.readAsStringSync();
      final lineCount = '\n'.allMatches(source).length + 1;

      expect(
        source,
        startsWith("part of '../travel_book_render_service.dart';"),
      );
      expect(lineCount, lessThanOrEqualTo(4000), reason: name);
      expect(
        source,
        isNot(contains("import 'travel_book_render_service.dart'")),
      );
    }
  });

  test('PDF asset resolver remains independent of presentation widgets', () {
    final source = File(
      '$rendering/travel_book_pdf_asset_resolver.dart',
    ).readAsStringSync();

    expect(source, contains('class TravelBookPdfAssetResolver'));
    expect(source, contains('loadPdfImage'));
    expect(source, contains('loadUiImage'));
    expect(source, isNot(contains('package:flutter/material.dart')));
    expect(source, isNot(contains('../presentation/')));
  });

  test('book locale is part of the preview render contract', () {
    final facade = File(
      '$application/travel_book_render_service.dart',
    ).readAsStringSync();
    final preview = File(
      '$rendering/travel_book_preview_renderer.dart',
    ).readAsStringSync();
    final card = File(
      'lib/features/travel_book_v2/presentation/travel_book_page_preview_card.dart',
    ).readAsStringSync();

    expect(facade, contains('String? localeTag'));
    expect(facade, contains('localeTag: localeTag'));
    expect(
      preview,
      contains('_pageResolver.resolve(spec, localeTag: localeTag)'),
    );
    expect(preview, contains('_previewLocaleTag(data, context)'));
    expect(card, contains('final String? localeTag;'));
    expect(card, contains('localeTag: localeTag'));
  });

  test('small editor page previews use the bounded media profile', () {
    final studio = File(
      'lib/features/travel_book_v2/presentation/editor/'
      'travel_book_studio_body.dart',
    ).readAsStringSync();
    final organizer = File(
      'lib/features/travel_book_v2/presentation/editor/'
      'travel_book_storyboard_sheet.dart',
    ).readAsStringSync();
    final card = File(
      'lib/features/travel_book_v2/presentation/'
      'travel_book_page_preview_card.dart',
    ).readAsStringSync();
    final preview = File(
      '$rendering/travel_book_preview_renderer.dart',
    ).readAsStringSync();
    final cover = File(
      '$rendering/travel_book_preview_cover.dart',
    ).readAsStringSync();

    expect(studio, contains('photoDecodeWidth: 384'));
    expect(
      'photoDecodeWidth: 384'.allMatches(organizer).length,
      greaterThanOrEqualTo(2),
    );
    expect(card, contains('photoDecodeWidth: photoDecodeWidth'));
    expect(
      preview,
      contains('cacheWidth: _previewPhotoDecodeWidthOf(context)'),
    );
    expect(cover, contains('cacheWidth: _previewPhotoDecodeWidthOf(context)'));
    expect(card, contains('cacheWidth: 256'));
  });

  test('WYSIWYG page cards do not add a fake inner frame', () {
    final card = File(
      'lib/features/travel_book_v2/presentation/'
      'travel_book_page_preview_card.dart',
    ).readAsStringSync();

    expect(card, contains('final padding = useSafePreview ? 12.0 : 0.0;'));
    expect(card, contains('? const <BoxShadow>[]'));
    expect(card, contains('(compact ? 0.0 : 4.0)'));
    expect(card, isNot(contains('bookStyle ? 10.0 : 12.0')));
    expect(card, isNot(contains('bookStyle ? 14.0 : 18.0')));
  });

  test('cover stays vector-first and closing sign-off keeps brand parity', () {
    final pdf = File(
      '$rendering/travel_book_pdf_renderer.dart',
    ).readAsStringSync();
    final preview = File(
      '$rendering/travel_book_preview_renderer.dart',
    ).readAsStringSync();

    expect(pdf, isNot(contains('_renderPdfCoverPosterImage')));
    expect(
      pdf,
      isNot(contains('.shade(appearance.scrimOpacity)')),
      reason: 'PDF shade() changes luminance; it is not alpha compositing.',
    );
    expect(pdf, contains('_loadTravelBookBrandLogoBytes'));
    expect(pdf, contains('pw.Image(brandLogo, width: 16, height: 16)'));
    expect(preview, contains('_travelBookBrandLogoAsset'));
  });

  test('editorial raster surfaces replay typography as real PDF text', () {
    final pdf = File(
      '$rendering/travel_book_pdf_renderer.dart',
    ).readAsStringSync();
    final shared = File(
      '$rendering/travel_book_render_shared.dart',
    ).readAsStringSync();

    expect(shared, contains('class _PdfTextRun'));
    expect(pdf, contains('pw.Widget _pdfRasterTextStack'));
    expect(pdf, contains('paintTypography: false'));
    expect(pdf, contains('textRuns: textRuns'));
    expect(pdf, contains('child: _pdfRasterTextStack(layer, fontBundle)'));
    expect(pdf, isNot(contains('pw.Image(rasterStory, fit: pw.BoxFit.fill)')));
  });
}
