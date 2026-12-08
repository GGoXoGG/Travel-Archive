import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart' show TtfParser;

import 'cjk_font_package_locator.dart';
import '../domain/travel_book_page_spec.dart';

class TravelBookPdfFontAssets {
  final Uint8List baseFont;
  final Uint8List boldFont;
  final Uint8List? extraBoldFont;
  final Uint8List displayFont;
  final List<Uint8List> fallbackFonts;

  const TravelBookPdfFontAssets({
    required this.baseFont,
    required this.boldFont,
    this.extraBoldFont,
    required this.displayFont,
    this.fallbackFonts = const <Uint8List>[],
  });
}

class TravelBookPdfFontLoader {
  static const _interRegularAsset = 'assets/fonts/inter-regular.ttf';
  static const _interBoldAsset = 'assets/fonts/inter-bold.ttf';
  static const _displayAsset = 'assets/fonts/noto-serif-display-regular.ttf';
  final CjkFontPackageLocator cjkFontPackages;

  const TravelBookPdfFontLoader({
    this.cjkFontPackages = const PlatformCjkFontPackageLocator(),
  });

  Future<TravelBookPdfFontAssets> loadForDocument({
    required String localeTag,
    required List<TravelBookPageSpec> pages,
  }) async {
    final baseFont = await _loadAssetBytes(_interRegularAsset);
    final boldFont = await _loadAssetBytes(_interBoldAsset);
    final extraBoldFont = await _loadAssetBytes(
      'assets/fonts/inter-extrabold.ttf',
    );
    final displayFont = await _loadAssetBytes(_displayAsset);
    final (cjkLanguages, hanRunes) = _cjkFontsForDocument(localeTag, pages);
    final fallbackFonts = [
      ...await Future.wait<Uint8List>(cjkLanguages.map(cjkFontPackages.load)),
    ];

    // A single field can use several scripts. Keep the selected CJK fonts
    // first and load the Simplified Chinese font if a Han glyph is missing.
    if (!cjkLanguages.contains('zh') && hanRunes.isNotEmpty) {
      for (final font in fallbackFonts) {
        final glyphs = TtfParser(
          ByteData.sublistView(font),
        ).charToGlyphIndexMap;
        hanRunes.removeWhere((rune) => (glyphs[rune] ?? 0) != 0);
        if (hanRunes.isEmpty) break;
      }
      if (hanRunes.isNotEmpty) {
        fallbackFonts.add(await cjkFontPackages.load('zh'));
      }
    }

    return TravelBookPdfFontAssets(
      baseFont: baseFont,
      boldFont: boldFont,
      extraBoldFont: extraBoldFont,
      displayFont: displayFont,
      fallbackFonts: fallbackFonts,
    );
  }

  String? _cjkLanguageForLocale(String localeTag) {
    final normalized = localeTag.toLowerCase();
    if (normalized == 'ja' || normalized.startsWith('ja-')) return 'ja';
    if (normalized == 'ko' || normalized.startsWith('ko-')) return 'ko';
    if (normalized == 'zh' || normalized.startsWith('zh-')) return 'zh';
    return null;
  }

  (Set<String>, Set<int>) _cjkFontsForDocument(
    String localeTag,
    List<TravelBookPageSpec> pages,
  ) {
    final languages = <String>{};
    final hanRunes = <int>{};
    final localeLanguage = _cjkLanguageForLocale(localeTag);
    if (localeLanguage != null) languages.add(localeLanguage);

    void inspectText(String text) {
      var hasJapaneseSyllabary = false;
      var hasHangul = false;
      var hasHan = false;
      for (final rune in text.runes) {
        hasJapaneseSyllabary =
            hasJapaneseSyllabary ||
            (rune >= 0x3040 && rune <= 0x30ff) ||
            (rune >= 0x31f0 && rune <= 0x31ff);
        hasHangul =
            hasHangul ||
            (rune >= 0x1100 && rune <= 0x11ff) ||
            (rune >= 0x3130 && rune <= 0x318f) ||
            (rune >= 0xac00 && rune <= 0xd7af);
        if ((rune >= 0x3400 && rune <= 0x4dbf) ||
            (rune >= 0x4e00 && rune <= 0x9fff) ||
            (rune >= 0xf900 && rune <= 0xfaff)) {
          hasHan = true;
          hanRunes.add(rune);
        }
      }
      if (hasJapaneseSyllabary) languages.add('ja');
      if (hasHangul) languages.add('ko');
      if (hasHan) {
        languages.add(
          hasJapaneseSyllabary
              ? 'ja'
              : hasHangul
              ? 'ko'
              : localeLanguage ?? 'zh',
        );
      }
    }

    void inspectValue(Object? value) {
      if (value is String) {
        inspectText(value);
      } else if (value is Map) {
        for (final entry in value.entries) {
          inspectValue(entry.value);
        }
      } else if (value is Iterable) {
        for (final item in value) {
          inspectValue(item);
        }
      }
    }

    // JSON-normalizing the page maps guarantees that nested editorial blocks
    // and future serializable text fields follow the same script scan.
    inspectValue(
      jsonDecode(jsonEncode([for (final page in pages) page.toJson()])),
    );
    return (languages, hanRunes);
  }

  Future<Uint8List> _loadAssetBytes(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    return data.buffer.asUint8List();
  }
}
