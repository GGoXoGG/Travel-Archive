import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/cjk_font_package_locator.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_pdf_font_loader.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

import 'support/travel_book_pdf_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> expectFallbackFor({
    required String localeTag,
    required String text,
    required List<String> expectedLanguages,
  }) async {
    final packages = _RecordingCjkFontPackageLocator();
    final assets = await TravelBookPdfFontLoader(cjkFontPackages: packages)
        .loadForDocument(
          localeTag: localeTag,
          pages: [
            TravelBookPageSpec(
              pageKind: TravelBookPageKind.quote,
              templateId: TravelBookTemplateId.quoteSimple,
              blocks: [
                BackgroundBlock(colorHex: '#FFFFFF'),
                TextBlock(field: 'quote', generatedValue: text),
              ],
            ),
          ],
        );

    expect(assets.baseFont, isNotEmpty);
    expect(assets.boldFont, isNotEmpty);
    expect(packages.requested, expectedLanguages);
    expect(assets.fallbackFonts, hasLength(expectedLanguages.length));
    expect(assets.fallbackFonts, everyElement(isNotEmpty));
  }

  testWidgets('loads a Japanese fallback font when locale requires it', (
    tester,
  ) async {
    await tester.runAsync(
      () => expectFallbackFor(
        localeTag: 'ja',
        text: '旅の記録',
        expectedLanguages: ['ja'],
      ),
    );
  });

  testWidgets('loads Simplified Chinese fallback fonts for zh locale tags', (
    tester,
  ) async {
    await tester.runAsync(
      () => expectFallbackFor(
        localeTag: 'zh-Hans',
        text: '旅行书',
        expectedLanguages: ['zh'],
      ),
    );
    await tester.runAsync(
      () => expectFallbackFor(
        localeTag: 'zh-CN',
        text: '旅程路线',
        expectedLanguages: ['zh'],
      ),
    );
  });

  testWidgets('loads a Korean fallback font when locale requires it', (
    tester,
  ) async {
    await tester.runAsync(
      () => expectFallbackFor(
        localeTag: 'ko-KR',
        text: '여행 기록',
        expectedLanguages: ['ko'],
      ),
    );
  });

  testWidgets('loads a Chinese font when other CJK packs lack a Han glyph', (
    tester,
  ) async {
    await tester.runAsync(
      () => expectFallbackFor(
        localeTag: 'en',
        text: '旅の記録 · 여행 기록 · 旅行书',
        expectedLanguages: ['ja', 'ko', 'zh'],
      ),
    );
    await tester.runAsync(
      () => expectFallbackFor(
        localeTag: 'ja',
        text: '旅行书',
        expectedLanguages: ['ja', 'zh'],
      ),
    );
  });

  testWidgets('does not request a CJK pack for a non-CJK document locale', (
    tester,
  ) async {
    final assets = await tester.runAsync(
      () => const TravelBookPdfFontLoader().loadForDocument(
        localeTag: 'en',
        pages: const [],
      ),
    );
    expect(assets, isNotNull);
    expect(assets!.fallbackFonts, isEmpty);
  });

  testWidgets('keeps Turkish glyph coverage on the approved base font', (
    tester,
  ) async {
    final assets = await tester.runAsync(
      () => const TravelBookPdfFontLoader().loadForDocument(
        localeTag: 'tr-TR',
        pages: [
          TravelBookPageSpec(
            pageKind: TravelBookPageKind.quote,
            templateId: TravelBookTemplateId.quoteSimple,
            blocks: const [
              BackgroundBlock(colorHex: '#FFFFFF'),
              TextBlock(
                field: 'quote',
                generatedValue:
                    'İstanbul’da güzel bir gün: ş, ğ, ı, ç, ö ve ü.',
              ),
            ],
          ),
        ],
      ),
    );

    expect(assets, isNotNull);
    expect(assets!.baseFont, isNotEmpty);
    expect(assets.boldFont, isNotEmpty);
    // The bundled Inter font covers the Turkish Latin alphabet.
    expect(assets.fallbackFonts, isEmpty);
  });
}

final class _RecordingCjkFontPackageLocator implements CjkFontPackageLocator {
  final requested = <String>[];

  @override
  Future<Uint8List> load(String languageCode) {
    requested.add(languageCode);
    return const RepositoryCjkFontPackageLocator().load(languageCode);
  }
}
