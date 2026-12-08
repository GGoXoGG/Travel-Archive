import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;
import 'package:travel_archive/features/travel_book_v2/application/cjk_font_package_locator.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_pdf_font_loader.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';

Future<TravelBookPdfFontBundle> loadRepositoryTravelBookPdfFonts(
  List<TravelBookPageSpec> specs,
) async {
  final assets = await const TravelBookPdfFontLoader(
    cjkFontPackages: RepositoryCjkFontPackageLocator(),
  ).loadForDocument(localeTag: 'en', pages: specs);
  return TravelBookPdfFontBundle(
    base: pw.Font.ttf(ByteData.sublistView(assets.baseFont)),
    bold: pw.Font.ttf(ByteData.sublistView(assets.boldFont)),
    display: pw.Font.ttf(ByteData.sublistView(assets.displayFont)),
    fallback: [
      for (final bytes in assets.fallbackFonts)
        pw.Font.ttf(ByteData.sublistView(bytes)),
    ],
  );
}

final class RepositoryCjkFontPackageLocator implements CjkFontPackageLocator {
  const RepositoryCjkFontPackageLocator();

  @override
  Future<Uint8List> load(String languageCode) {
    final assetDirectory = switch (languageCode) {
      'ja' => 'cjk_font_ja/src/main/assets/noto-sans-jp-variable.ttf',
      'ko' => 'cjk_font_ko/src/main/assets/noto-sans-kr-variable.ttf',
      'zh' => 'cjk_font_zh/src/main/assets/noto-sans-sc-variable.ttf',
      _ => throw ArgumentError.value(languageCode, 'languageCode'),
    };
    return File('android/$assetDirectory').readAsBytes();
  }
}
