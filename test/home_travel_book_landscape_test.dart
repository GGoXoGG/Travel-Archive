import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/shell_bottom_chrome_metrics.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/home/presentation/home_editorial_widgets.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_page_preview_card.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Inter');
    for (final weight in [
      'regular',
      'medium',
      'semibold',
      'bold',
      'extrabold',
    ]) {
      font.addFont(rootBundle.load('assets/fonts/inter-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final size in [
    const Size(740, 360),
    const Size(844, 390),
    const Size(915, 412),
  ]) {
    for (final dark in [false, true]) {
      testWidgets(
        'two complete pages fit above navigation at $size dark=$dark',
        (tester) async {
          var opens = 0;
          var allBooks = 0;
          await _pump(
            tester,
            size: size,
            dark: dark,
            onOpen: () => opens++,
            onAll: () => allBooks++,
          );

          final card = tester.getRect(
            find.byKey(const Key('home-travel-book-card')),
          );
          final copy = tester.getRect(
            find.byKey(const Key('home-travel-book-landscape-copy')),
          );
          final pages = find.byType(TravelBookPagePreviewCard);
          expect(pages, findsNWidgets(2));
          final first = tester.getRect(pages.at(0));
          final second = tester.getRect(pages.at(1));
          for (final rect in [first, second]) {
            expect(rect.width / rect.height, closeTo(297 / 210, 0.001));
            expect(card.contains(rect.topLeft), isTrue);
            expect(card.contains(rect.bottomRight), isTrue);
            expect(copy.overlaps(rect), isFalse);
          }
          expect(first.overlaps(second), isFalse);
          expect(first.top, closeTo(second.top, 0.01));
          expect(first.width, closeTo(second.width, 0.001));
          expect(first.height, closeTo(second.height, 0.001));
          final context = tester.element(find.byType(HomeTravelBookCallout));
          final chrome = ShellBottomChromeScope.of(context);
          expect(
            card.bottom,
            lessThanOrEqualTo(size.height - chrome.protectedBottomInset),
          );
          for (final label in ['Kitabı aç', 'Tüm kitaplar']) {
            expect(find.text(label).hitTestable(), findsOneWidget);
            final rect = tester.getRect(
              find
                  .ancestor(
                    of: find.text(label),
                    matching: find.byWidgetPredicate(
                      (widget) => widget is ButtonStyleButton,
                    ),
                  )
                  .first,
            );
            expect(rect.height, greaterThanOrEqualTo(44));
            expect(rect.overlaps(first), isFalse);
            expect(rect.overlaps(second), isFalse);
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();
          }
          expect(opens, 1);
          expect(allBooks, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final size in [
    const Size(744, 1133),
    const Size(820, 1180),
    const Size(1024, 768),
    const Size(1280, 800),
    const Size(1374, 866),
  ]) {
    testWidgets('tablet uses two canonical pages at $size', (tester) async {
      await _pump(tester, size: size);
      expect(find.byType(TravelBookPagePreviewCard), findsNWidgets(2));
      for (final page in find.byType(TravelBookPagePreviewCard).evaluate()) {
        final size = tester.getSize(find.byWidget(page.widget));
        expect(size.width / size.height, closeTo(297 / 210, .001));
      }
      expect(tester.takeException(), isNull);
    });
  }
  for (final scale in [1.3, 2.0]) {
    testWidgets('large text keeps book and all actions separate scale=$scale', (
      tester,
    ) async {
      await _pump(
        tester,
        size: const Size(740, 360),
        scale: scale,
        title: 'Kapadokya sokaklarında unutulmaz bir sonbahar yolculuğu',
      );
      for (final label in ['Kitabı aç', 'Tüm kitaplar']) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      final copy = tester.getRect(
        find.byKey(const Key('home-travel-book-landscape-copy')),
      );
      for (final element in find.byType(TravelBookPagePreviewCard).evaluate()) {
        expect(
          copy.overlaps(tester.getRect(find.byWidget(element.widget))),
          isFalse,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('odd final page keeps blank sibling', (tester) async {
    await _pump(tester, size: const Size(844, 390), single: true);
    expect(find.byType(TravelBookPagePreviewCard), findsOneWidget);
    expect(find.byKey(const Key('travel-book-blank-page')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets('canonical landscape book appearance dark=$dark', (
      tester,
    ) async {
      await _pump(tester, size: const Size(844, 390), dark: dark);
      await expectLater(
        find.byKey(const Key('landscape-book-evidence')),
        matchesGoldenFile(
          'goldens/home_travel_book_landscape_${dark ? 'dark' : 'light'}.png',
        ),
      );
    });
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required Size size,
  bool dark = false,
  double scale = 1,
  bool single = false,
  String title = 'Seçilen 9 anı',
  VoidCallback? onOpen,
  VoidCallback? onAll,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final project = TravelBookProject(
    id: 'landscape-book',
    sourceState: 'current',
    title: title,
    themeId: 'modernMagazine',
    formatId: 'polarstepsLandscape297x210',
    themeColorId: 'oceanBlue',
    coverStyle: 'photo',
    titleAlignment: 'left',
    coverTitlePosition: 'leftBottom',
    localeTag: 'tr',
    mapPagesEnabled: true,
    showStepText: true,
    editorStateJson: const TravelBookEditorState(
      cover: TravelBookCoverConfig(title: 'Kapadokya', yearLabel: '2026'),
      titlePage: TravelBookTitlePageConfig(title: 'Kapadokya'),
      settings: TravelBookBookSettings(
        pageBackgroundColorHex: '#F5F1E8',
        textColorHex: '#26261F',
      ),
      steps: [],
    ).toJsonString(),
    editorStateVersion: 1,
    generatorVersion: 1,
    layoutEngineVersion: 1,
    draftRevision: 1,
    generatedRevision: 1,
    exportedRevision: 0,
    previewState: 'ready',
    status: 'ready',
    createdAt: 1,
    updatedAt: 1,
  );
  await tester.runAsync(
    () => tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        locale: const Locale('tr'),
        localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
        supportedLocales: MemoryMapLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            viewPadding: const EdgeInsets.only(top: 24, bottom: 16),
            padding: const EdgeInsets.only(top: 24, bottom: 16),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: RepaintBoundary(
                key: const Key('landscape-book-evidence'),
                child: HomeTravelBookCallout(
                  project: project,
                  page: _page(4),
                  secondPage: single ? null : _page(5),
                  pageCount: 21,
                  isLoading: false,
                  sectionTitle: 'Seyahat kitapları',
                  emptyTitle: 'İlk kitabın',
                  emptySubtitle: 'Anılarını bir araya getir.',
                  loadingLabel: 'Yükleniyor',
                  openBookLabel: 'Kitabı aç',
                  allBooksLabel: 'Tüm kitaplar',
                  createBookLabel: 'Kitap oluştur',
                  pageCountLabel: (count) => '$count sayfa',
                  onOpenBook: onOpen ?? () {},
                  onOpenAllBooks: onAll ?? () {},
                  onCreateBook: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final paintedPages = find.byWidgetPredicate(
    (widget) =>
        widget is CustomPaint &&
        widget.painter.runtimeType.toString() == '_StoryEditorialPainter',
  );
  // Photo decoding and raster-font loading run outside the fake test clock.
  // Wait for the real page painter, so a blank loading surface cannot pass.
  for (
    var attempt = 0;
    attempt < 100 && paintedPages.evaluate().length < (single ? 0 : 1);
    attempt++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pumpAndSettle();
  }
  expect(paintedPages, findsNWidgets(single ? 0 : 1));
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pumpAndSettle();
}

TravelBookPage _page(int number) {
  final first = number == 4;
  final template = first
      ? TravelBookTemplateId.memoryGallery3up
      : TravelBookTemplateId.memoryStoryOpener;
  return TravelBookPage(
    id: 'page-$number',
    projectId: 'landscape-book',
    pageNumber: number,
    pageKind: 'memory',
    templateId: template.name,
    isManual: false,
    specJson: TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: template,
      blocks: [
        const BackgroundBlock(colorHex: '#F5F1E8'),
        if (first)
          PhotoGridBlock(photos: [_photo(1), _photo(2), _photo(3)])
        else ...[
          const StoryHeaderBlock(
            title: 'VADİDE BİR SABAH',
            countryId: 'TR',
            countryName: 'TÜRKİYE',
            locationLabel: 'Göreme · Kapadokya',
          ),
          const TextBlock(field: 'title', generatedValue: 'VADİDE BİR SABAH'),
          const TextBlock(
            field: 'note',
            generatedValue:
                'Günün ilk ışıkları vadinin üzerine düşerken yola çıktık. '
                'Balonlar ağır ağır yükseliyordu. Kahvemizi alıp sessizce izledik; '
                'her köşede başka bir manzara, saklamak istediğimiz bir anı vardı.',
          ),
          const MemorySurfacePolicyBlock(),
          _photo(2),
        ],
      ],
    ).toJsonString(),
    createdAt: 1,
    updatedAt: 1,
  );
}

PhotoBlock _photo(int index) {
  final height = switch (index) {
    1 => 643,
    2 => 540,
    _ => 720,
  };
  return PhotoBlock(
    slot: index - 1,
    photoId: 'demo-$index',
    localPath: File('assets/onboarding/demo_goreme_0$index.jpg').absolute.path,
    width: 960,
    height: height,
    aspectRatio: 960 / height,
  );
}
