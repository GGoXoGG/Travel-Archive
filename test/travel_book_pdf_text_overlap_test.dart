import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:travel_archive/features/travel_book_v2/application/travel_book_pdf_font_loader.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

// Poppler checks the actual exported text coordinates, not the layout code or
// PDF byte count. Run on Linux with pdftotext (poppler-utils) installed.
void main() {
  testWidgets('exported multi-line titles stay above location and prose', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final directory = await Directory.systemTemp.createTemp(
        'book-text-overlap-',
      );
      try {
        final recorder = ui.PictureRecorder();
        ui.Canvas(
          recorder,
        ).drawColor(const ui.Color(0xffb8c8ce), ui.BlendMode.src);
        final picture = recorder.endRecording();
        final photo = await picture.toImage(1500, 1000);
        final png = await photo.toByteData(format: ui.ImageByteFormat.png);
        final photoFile = File('${directory.path}/photo.png');
        await photoFile.writeAsBytes(png!.buffer.asUint8List());
        photo.dispose();
        picture.dispose();

        const examples = [
          ('BREAKFAST BEFORE THE TOUR GROUPS', 'Berlin', 'Germany', 'DE'),
          ('THE CROSSING AFTER MIDNIGHT', 'Tokyo', 'Japan', 'JP'),
          ('İSTANBUL İÇİN BİR SABAH', 'Istanbul', 'Turkey', 'TR'),
          ('A QUIET MORNING', 'London', 'England', 'GB'),
        ];
        final pages = [
          for (final example in examples)
            TravelBookPageSpec(
              pageKind: TravelBookPageKind.memory,
              templateId: TravelBookTemplateId.memoryStoryOpener,
              layoutVariant: TravelBookLayoutVariant.singlePhotoStory,
              blocks: [
                const BackgroundBlock(colorHex: '#F5F1E8'),
                PhotoBlock(
                  slot: 0,
                  photoId: example.$4,
                  localPath: photoFile.path,
                  width: 1500,
                  height: 1000,
                  aspectRatio: 1.5,
                ),
                StoryHeaderBlock(
                  title: example.$1,
                  locationLabel: example.$2,
                  countryName: example.$3,
                  countryId: example.$4,
                ),
                const TextBlock(
                  field: 'note',
                  generatedValue:
                      'Jet lag had us outside far too early, so we walked with coffee. '
                      'We stopped beside the station and watched the city wake up.',
                ),
              ],
            ),
          const TravelBookPageSpec(
            pageKind: TravelBookPageKind.summary,
            templateId: TravelBookTemplateId.summaryCountriesStats,
            blocks: [
              BackgroundBlock(colorHex: '#FFFFFF'),
              CountryListBlock(
                heading: 'Countries',
                countries: ['Germany'],
                countryIds: ['DE'],
              ),
            ],
          ),
        ];
        final assets = await const TravelBookPdfFontLoader().loadForDocument(
          localeTag: 'en',
          pages: pages,
        );
        final bytes = await const TravelBookRenderService().buildPdfBytes(
          pages: pages,
          theme: minimalTheme,
          localeTag: 'en',
          fonts: TravelBookPdfFontBundle(
            base: pw.Font.ttf(ByteData.sublistView(assets.baseFont)),
            bold: pw.Font.ttf(ByteData.sublistView(assets.boldFont)),
            extraBold: pw.Font.ttf(ByteData.sublistView(assets.extraBoldFont!)),
          ),
        );
        final pdf = File('${directory.path}/regression.pdf');
        await pdf.writeAsBytes(bytes);
        final result = await Process.run('pdftotext', ['-bbox', pdf.path, '-']);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final extracted = RegExp(
          r'<page\b[^>]*>(.*?)</page>',
          dotAll: true,
        ).allMatches(result.stdout as String).toList();
        expect(extracted.length, pages.length);
        for (var index = 0; index < examples.length; index++) {
          final words = RegExp(
            r'<word xMin="([^"]+)" yMin="([^"]+)" xMax="([^"]+)" yMax="([^"]+)">([^<]*)</word>',
          ).allMatches(extracted[index].group(1)!).toList();
          final location = words.singleWhere(
            (word) => word.group(5) == examples[index].$2,
          );
          final titleWords = examples[index].$1.split(' ');
          final title = words
              .where((word) => titleWords.contains(word.group(5)))
              .toList();
          expect(title.map((word) => word.group(5)).toList(), titleWords);
          if (index < 2) {
            expect(
              title.map((word) => word.group(2)).toSet(),
              hasLength(4),
              reason: 'Both reported titles must exercise four lines',
            );
          }
          final titleBottom = title
              .map((word) => double.parse(word.group(4)!))
              .reduce(math.max);
          expect(
            titleBottom,
            lessThan(double.parse(location.group(2)!)),
            reason: 'Title overlaps location on page ${index + 1}',
          );
          final prose = words.singleWhere((word) => word.group(5) == 'Jet');
          expect(
            double.parse(location.group(4)!),
            lessThan(double.parse(prose.group(2)!)),
          );
          expect(
            words
                .skip(words.indexOf(prose))
                .map((word) => word.group(5))
                .join(' '),
            'Jet lag had us outside far too early, so we walked with coffee. '
            'We stopped beside the station and watched the city wake up.',
            reason: 'The entire narrative must remain searchable',
          );
        }
        // The shared replay also serves centered summary text. Its heading
        // must remain centered in the content area to the right of the rail.
        final summaryWords = RegExp(
          r'<word xMin="([^"]+)" yMin="([^"]+)" xMax="([^"]+)" yMax="([^"]+)">([^<]*)</word>',
        ).allMatches(extracted.last.group(1)!).toList();
        final journey = summaryWords.singleWhere(
          (word) => word.group(5) == 'Journey',
        );
        final summary = summaryWords.singleWhere(
          (word) => word.group(5) == 'Summary',
        );
        final headingCenter =
            (double.parse(journey.group(1)!) +
                double.parse(summary.group(3)!)) /
            2;
        expect(
          headingCenter,
          closeTo(travelBookLandscape297x210PageFormat.width * 0.5975, 2),
        );
        final output =
            Platform.environment['TRAVEL_BOOK_PDF_REGRESSION_OUTPUT'];
        if (output != null) await pdf.copy(output);
      } finally {
        await directory.delete(recursive: true);
      }
    });
  }, skip: !Platform.isLinux);
}
