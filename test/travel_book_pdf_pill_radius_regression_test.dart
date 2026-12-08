import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_pdf_font_loader.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:pdf/widgets.dart' as pw;

const _evidencePath = String.fromEnvironment('TB_PDF_PILL_EVIDENCE');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PDF renderer never uses an unclamped sentinel pill radius', () {
    final renderer = File(
      'lib/features/travel_book_v2/application/rendering/'
      'travel_book_pdf_renderer.dart',
    ).readAsStringSync();
    final shared = File(
      'lib/features/travel_book_v2/application/rendering/'
      'travel_book_render_shared.dart',
    ).readAsStringSync();

    expect(renderer, isNot(contains('pw.BorderRadius.circular(999)')));
    expect(shared, isNot(contains('pw.BorderRadius.circular(999)')));
    expect(shared, contains('_pdfDrawRatingStar('));
    expect(shared, contains('_travelBookRatingChipFillPdf'));
  });

  test('trip-day 1 and 333 export through bounded PDF chips', () async {
    final temp = await Directory.systemTemp.createTemp('tb-pill-radius-');
    addTearDown(() => temp.delete(recursive: true));
    final photos = <PhotoBlock>[
      await _photo(
        temp,
        slot: 0,
        width: 360,
        height: 540,
        color: const (201, 120, 92),
      ),
      await _photo(
        temp,
        slot: 1,
        width: 360,
        height: 540,
        color: const (77, 127, 143),
      ),
    ];
    final specs = <TravelBookPageSpec>[
      _page(photos, day: 1, rating: 5),
      _page(photos, day: 333, rating: 3),
    ];
    final loadedFonts = await const TravelBookPdfFontLoader().loadForDocument(
      localeTag: 'tr',
      pages: specs,
    );
    final bytes = await const TravelBookRenderService().buildPdfBytes(
      pages: specs,
      theme: minimalTheme,
      localeTag: 'tr',
      fonts: TravelBookPdfFontBundle(
        base: pw.Font.ttf(ByteData.sublistView(loadedFonts.baseFont)),
        bold: pw.Font.ttf(ByteData.sublistView(loadedFonts.boldFont)),
        fallback: <pw.Font>[
          for (final font in loadedFonts.fallbackFonts)
            pw.Font.ttf(ByteData.sublistView(font)),
        ],
      ),
    );

    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    if (_evidencePath.isNotEmpty) {
      final evidence = File(_evidencePath);
      await evidence.parent.create(recursive: true);
      await evidence.writeAsBytes(bytes, flush: true);
    }
  });
}

TravelBookPageSpec _page(
  List<PhotoBlock> photos, {
  required int day,
  required int rating,
}) {
  const solver = TravelBookMemoryLayoutSolver();
  final plan = solver.solve(
    aspectRatios: <double>[for (final photo in photos) photo.aspectRatio],
    preferredVariant: TravelBookLayoutVariant.duoSideBySide,
  );
  return TravelBookPageSpec(
    pageKind: TravelBookPageKind.memory,
    templateId: TravelBookTemplateId.memoryDuo,
    layoutVariant: plan.variant,
    blocks: <TravelBookBlockSpec>[
      const BackgroundBlock(colorHex: '#FCF8F3'),
      ...photos,
      const StoryHeaderBlock(
        countryId: 'TR',
        countryName: 'Türkiye',
        title: 'PDF Gün Etiketi Regresyonu',
        locationLabel: 'İstanbul · Türkiye',
      ),
      const TextBlock(
        field: 'title',
        generatedValue: 'PDF Gün Etiketi Regresyonu',
      ),
      const TextBlock(
        field: 'locationLabel',
        generatedValue: 'İstanbul · Türkiye',
      ),
      const TextBlock(field: 'date', generatedValue: '8 Ağustos 2026'),
      StepMetaBlock(tripDayLabel: '$day. GÜN', rating: rating),
      PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        planId: solver.planIdFor(plan),
        stageAspectRatio: plan.stageAspectRatio,
        debugLabel: plan.debugLabel,
        totalCost: plan.totalCost,
        rects: <PhotoLayoutRectSpec>[
          for (var index = 0; index < plan.rects.length; index++)
            PhotoLayoutRectSpec(
              slot: photos[index].slot,
              left: plan.rects[index].left,
              top: plan.rects[index].top,
              width: plan.rects[index].width,
              height: plan.rects[index].height,
            ),
        ],
      ),
    ],
  );
}

Future<PhotoBlock> _photo(
  Directory directory, {
  required int slot,
  required int width,
  required int height,
  required (int, int, int) color,
}) async {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(color.$1, color.$2, color.$3));
  final file = File('${directory.path}/photo-$slot.jpg');
  await file.writeAsBytes(img.encodeJpg(image, quality: 90), flush: true);
  return PhotoBlock(
    slot: slot,
    photoId: 'photo-$slot',
    localPath: file.path,
    width: width,
    height: height,
    aspectRatio: width / height,
    dominantColorHex: slot == 0 ? '#C9785C' : '#4D7F8F',
  );
}
