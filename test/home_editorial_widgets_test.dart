import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/memory_feed_service.dart';
import 'package:travel_archive/features/home/domain/home_cards.dart';
import 'package:travel_archive/features/home/presentation/home_editorial_widgets.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  for (final width in [360.0, 393.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('smart card copy fits at width $width and text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: HomeSmartCardsRow(
                    insight: const HomeInsightCardData(
                      kind: HomeInsightKind.topDestination,
                      title: 'Your most active destination',
                      primaryValue: 'Ankara',
                      subtitle: 'Four memories saved',
                      visual: HomeInsightVisual.destination,
                    ),
                    suggestion: const HomeSuggestionCardData(
                      kind: HomeSuggestionKind.firstMemory,
                      title: 'Your next memory starts here',
                      headline: 'Save a special moment',
                      subtitle:
                          'Keep your favourite places and photographs together',
                      ctaLabel: 'Create your first memory',
                      visual: HomeSuggestionVisual.travelBook,
                    ),
                    onInsightTap: _noop,
                    onSuggestionTap: _noop,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final cta = find.byKey(const ValueKey('home-suggestion-cta-label'));
        expect(cta, findsOneWidget);
        expect(tester.getSize(cta).height, greaterThan(0));
      });
    }
  }

  testWidgets('home editorial widgets render with warm light theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var searchTaps = 0;
    var settingsTaps = 0;
    var insightsTaps = 0;
    var suggestionTaps = 0;
    var atlasTaps = 0;
    var createBookTaps = 0;
    var allBooksTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ListView(
            children: [
              HomeEditorialHeader(
                greeting: 'Merhaba',
                subtitle: 'Anıların seni bekliyor.',
                searchTooltip: 'Ara',
                settingsTooltip: 'Ayarlar',
                onSearch: () => searchTaps++,
                onSettings: () => settingsTaps++,
              ),
              HomeSmartCardsRow(
                insight: const HomeInsightCardData(
                  kind: HomeInsightKind.thisMonth,
                  title: 'Bu Ay',
                  primaryValue: '4',
                  primaryUnit: 'yeni anı',
                  subtitle: 'Arşivine eklendi',
                  visual: HomeInsightVisual.bars,
                  barValues: [1, 2, 3, 2, 4, 5],
                ),
                suggestion: const HomeSuggestionCardData(
                  kind: HomeSuggestionKind.importPrompt,
                  title: 'Bugünün Önerisi',
                  headline: 'Fotoğraflarından başla',
                  subtitle: 'Arşivini haritalı bir anıya dönüştür.',
                  ctaLabel: 'Aç',
                  visual: HomeSuggestionVisual.import,
                  route: '/import',
                ),
                onInsightTap: () => insightsTaps++,
                onSuggestionTap: () => suggestionTaps++,
              ),
              HomeAtlasCard(
                ctaLabel: 'Keşfet',
                countriesLabel: 'Ülke',
                destinationsLabel: 'Yerler',
                placesLabel: 'Mekan',
                exploredLabel: 'Keşfedildi',
                countriesCount: 4,
                destinationsCount: 5,
                placesCount: 5,
                exploredPercent: 2,
                countries: const [],
                onTap: () => atlasTaps++,
              ),
              HomeTravelBookCallout(
                project: null,
                page: null,
                pageCount: 0,
                isLoading: false,
                sectionTitle: 'Travel Books',
                emptyTitle: 'Your first travel book',
                emptySubtitle: 'Turn a trip into a book you can return to.',
                loadingLabel: 'Loading',
                openBookLabel: 'Open book',
                allBooksLabel: 'All books',
                createBookLabel: 'Create a book',
                pageCountLabel: (count) => '$count pages',
                onOpenBook: null,
                onOpenAllBooks: () => allBooksTaps++,
                onCreateBook: () => createBookTaps++,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Merhaba'), findsOneWidget);
    expect(find.text('Bu Ay'), findsOneWidget);
    expect(find.text('Bugünün Önerisi'), findsOneWidget);
    expect(find.text('Dünyadaki İzlerin'), findsNothing);
    await tester.tap(find.byTooltip('Ara'));
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.ensureVisible(find.text('Bu Ay'));
    await tester.tap(find.text('Bu Ay'));
    await tester.ensureVisible(find.text('Bugünün Önerisi'));
    await tester.tap(find.text('Bugünün Önerisi'));
    await tester.scrollUntilVisible(
      find.text('Keşfet'),
      80,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -24));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keşfet'));
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-travel-book-empty-state')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Travel Books'), findsOneWidget);
    expect(
      find.byKey(const Key('home-travel-book-empty-state')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('home-travel-book-featured-preview')),
      findsNothing,
    );
    final emptyBookArtwork = tester.widget<Image>(
      find.byKey(const Key('home-travel-book-empty-artwork')),
    );
    final emptyBookProvider = emptyBookArtwork.image as ResizeImage;
    expect(
      (emptyBookProvider.imageProvider as AssetImage).assetName,
      'assets/home/cards/travel_book.png',
    );
    await tester.ensureVisible(find.text('Create a book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a book'));
    await tester.ensureVisible(find.text('All books'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All books'));

    expect(searchTaps, 1);
    expect(settingsTaps, 1);
    expect(insightsTaps, 1);
    expect(suggestionTaps, 1);
    expect(atlasTaps, 1);
    expect(createBookTaps, 1);
    expect(allBooksTaps, 1);
  });

  testWidgets('home one and many memory states survive 200 percent text', (
    tester,
  ) async {
    await initializeDateFormatting('en');
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final memories = List.generate(
      8,
      (index) => FeedMemory(
        id: 'memory-$index',
        title: 'A long localized memory title number $index',
        note: 'A story that may wrap across more than one line.',
        entryDateTime: DateTime(2025, 1, index + 1),
        placeName: 'A long localized place name',
        countryName: 'Turkey',
        photoCount: 0,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: ListView(
              children: [
                HomeHeroMemoryCard(
                  memory: memories.first,
                  badgeLabel: 'Continue your latest memory',
                  viewLabel: 'Open memory',
                  emptyTitle: 'No memories yet',
                  emptySubtitle: 'Start with a photo or place.',
                  emptyCtaLabel: 'Add memory',
                  localeName: 'en',
                  onMemoryTap: () {},
                  onEmptyCta: () {},
                ),
                HomeRecentMemoriesStrip(
                  memories: memories,
                  title: 'Recent memories with a long translated heading',
                  actionLabel: 'View all memories',
                  emptyTitle: 'No recent memories',
                  emptySubtitle: 'Your newest memories appear here.',
                  localeName: 'en',
                  onViewAll: () {},
                  onMemoryTap: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final memoryHeroTags = tester
        .widgetList<Hero>(find.byType(Hero))
        .map((hero) => hero.tag)
        .whereType<String>()
        .where((tag) => tag.startsWith('memory_cover_'))
        .toList(growable: false);
    expect(memoryHeroTags.length, greaterThan(1));
    expect(memoryHeroTags.toSet(), hasLength(memoryHeroTags.length));
    expect(find.text('A long localized memory title number 0'), findsWidgets);
    expect(
      find.text('Recent memories with a long translated heading'),
      findsOneWidget,
    );
  });

  testWidgets(
    'travel book scenes follow dark theme in empty and stage states',
    (tester) async {
      Widget callout({required bool isLoading}) => MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: HomeTravelBookCallout(
            project: null,
            page: null,
            pageCount: 0,
            isLoading: isLoading,
            sectionTitle: 'Travel Books',
            emptyTitle: 'Your first travel book',
            emptySubtitle: 'Turn a trip into a book you can return to.',
            loadingLabel: 'Loading',
            openBookLabel: 'Open book',
            allBooksLabel: 'All books',
            createBookLabel: 'Create a book',
            pageCountLabel: (count) => '$count pages',
            onOpenBook: null,
            onOpenAllBooks: () {},
            onCreateBook: () {},
          ),
        ),
      );

      await tester.pumpWidget(callout(isLoading: false));
      await tester.pumpAndSettle();
      final emptyArtwork = tester.widget<Image>(
        find.byKey(const Key('home-travel-book-empty-artwork')),
      );
      expect(
        ((emptyArtwork.image as ResizeImage).imageProvider as AssetImage)
            .assetName,
        'assets/home/cards/travel_book.png',
      );

      await tester.pumpWidget(callout(isLoading: true));
      await tester.pump();
      expect(
        find.byKey(const Key('home-travel-book-stage-artwork')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty travel book card grows without narrow-screen overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: HomeTravelBookCallout(
                project: null,
                page: null,
                pageCount: 0,
                isLoading: false,
                sectionTitle: 'Travel Books',
                emptyTitle: 'Your first travel book',
                emptySubtitle:
                    'Turn a trip into a book you can return to whenever you want.',
                loadingLabel: 'Loading',
                openBookLabel: 'Open book',
                allBooksLabel: 'All books',
                createBookLabel: 'Create a book',
                pageCountLabel: (count) => '$count pages',
                onOpenBook: null,
                onOpenAllBooks: () {},
                onCreateBook: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const Key('home-travel-book-empty-state')),
      findsOneWidget,
    );
  });

  testWidgets('Turkish empty travel book copy fits the phone card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeTravelBookCallout(
              project: null,
              page: null,
              pageCount: 0,
              isLoading: false,
              sectionTitle: 'Seyahat kitapları',
              emptyTitle: 'Henüz seyahat kitabı yok',
              emptySubtitle:
                  'Bir geziyi her zaman dönebileceğin bir kitaba dönüştür.',
              loadingLabel: 'Yükleniyor',
              openBookLabel: 'Kitabı aç',
              allBooksLabel: 'Tüm kitaplar',
              createBookLabel: 'Kitap oluştur',
              pageCountLabel: (count) => '$count sayfa',
              onOpenBook: null,
              onOpenAllBooks: () {},
              onCreateBook: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final title = find.byKey(const Key('home-travel-book-empty-title'));
    final subtitle = find.byKey(const Key('home-travel-book-empty-subtitle'));
    final card = find.byKey(const Key('home-travel-book-card'));
    final state = find.byKey(const Key('home-travel-book-empty-state'));

    expect(tester.widget<Text>(title).maxLines, isNull);
    expect(tester.widget<Text>(subtitle).maxLines, isNull);
    expect(
      tester.getTopLeft(title).dx,
      closeTo(tester.getTopLeft(state).dx, 0.01),
    );
    expect(
      tester.getRect(card).contains(tester.getRect(title).topLeft),
      isTrue,
    );
    expect(
      tester.getRect(card).contains(tester.getRect(subtitle).bottomRight),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('recent memories and travel books share press depth feedback', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeRecentMemoriesStrip(
            memories: const [],
            title: 'Recent memories',
            actionLabel: 'View all',
            emptyTitle: 'No recent memories',
            emptySubtitle: 'Your newest memories appear here.',
            localeName: 'en',
            onViewAll: () {},
            onMemoryTap: (_) {},
          ),
        ),
      ),
    );

    final recentPressable = find.byKey(
      const Key('home-recent-memories-empty-pressable'),
    );
    final recentGesture = await tester.startGesture(
      tester.getCenter(recentPressable),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester
          .widget<AnimatedScale>(
            find.descendant(
              of: recentPressable,
              matching: find.byType(AnimatedScale),
            ),
          )
          .scale,
      0.965,
    );
    await recentGesture.up();
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeTravelBookCallout(
            project: null,
            page: null,
            pageCount: 0,
            isLoading: false,
            sectionTitle: 'Travel Books',
            emptyTitle: 'Your first travel book',
            emptySubtitle: 'Turn a trip into a book you can return to.',
            loadingLabel: 'Loading',
            openBookLabel: 'Open book',
            allBooksLabel: 'All books',
            createBookLabel: 'Create a book',
            pageCountLabel: (count) => '$count pages',
            onOpenBook: null,
            onOpenAllBooks: () {},
            onCreateBook: () {},
          ),
        ),
      ),
    );

    final bookPressable = find.byKey(const Key('home-travel-book-pressable'));
    final bookGesture = await tester.startGesture(
      tester.getCenter(bookPressable),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester
          .widget<AnimatedScale>(
            find.descendant(
              of: bookPressable,
              matching: find.byType(AnimatedScale),
            ),
          )
          .scale,
      0.975,
    );
    await bookGesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('populated home hero action sits at the bottom trailing corner', (
    tester,
  ) async {
    await initializeDateFormatting('en');
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeHeroMemoryCard(
            memory: FeedMemory(
              id: 'hero-action-position',
              title: 'A memory',
              entryDateTime: DateTime(2026, 8, 20),
              photoCount: 0,
            ),
            badgeLabel: 'Latest memory',
            viewLabel: 'Open memory',
            emptyTitle: 'Your first memory starts here',
            emptySubtitle: 'Begin with a photo or a place.',
            emptyCtaLabel: 'Create a memory',
            localeName: 'en',
            onMemoryTap: () {},
            onEmptyCta: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cardRect = tester.getRect(
      find.byKey(const Key('home-hero-memory-card')),
    );
    final actionRect = tester.getRect(
      find.byKey(const ValueKey('home-hero-view-memory-action')),
    );

    expect(actionRect.center.dx, greaterThan(cardRect.center.dx));
    expect(cardRect.right - actionRect.right, closeTo(AppSpacing.md, 1));
    expect(cardRect.bottom - actionRect.bottom, closeTo(AppSpacing.md, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty home hero uses the generated travel artwork', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeHeroMemoryCard(
            memory: null,
            badgeLabel: 'Latest memory',
            viewLabel: 'Open memory',
            emptyTitle: 'Your first memory starts here',
            emptySubtitle: 'Begin with a photo or a place.',
            emptyCtaLabel: 'Create a memory',
            localeName: 'en',
            onMemoryTap: null,
            onEmptyCta: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final artwork = tester.widget<Image>(
      find.byKey(const ValueKey('home-empty-memory-artwork')),
    );
    final resizedProvider = artwork.image as ResizeImage;
    expect(
      (resizedProvider.imageProvider as AssetImage).assetName,
      'assets/home/cards/empty_hero.png',
    );
    expect(resizedProvider.width, 1024);
    expect(artwork.fit, BoxFit.contain);
    expect(artwork.alignment, Alignment.center);
    final emptyHeight = tester
        .getSize(find.byKey(const Key('home-hero-memory-card')))
        .height;

    await initializeDateFormatting('en');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeHeroMemoryCard(
            memory: FeedMemory(
              id: 'memory-height-contract',
              title: 'Populated memory',
              entryDateTime: DateTime(2026, 8, 20),
              photoCount: 0,
            ),
            badgeLabel: 'Latest memory',
            viewLabel: 'Open memory',
            emptyTitle: 'Your first memory starts here',
            emptySubtitle: 'Begin with a photo or a place.',
            emptyCtaLabel: 'Create a memory',
            localeName: 'en',
            onMemoryTap: () {},
            onEmptyCta: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final populatedHeight = tester
        .getSize(find.byKey(const Key('home-hero-memory-card')))
        .height;
    expect(emptyHeight, greaterThan(0));
    expect(populatedHeight, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('home feature cards use compact landscape heights only', (
    tester,
  ) async {
    Future<void> pumpCards(Size size, {double textScale = 1}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(
              children: [
                HomeHeroMemoryCard(
                  memory: null,
                  badgeLabel: 'Latest memory',
                  viewLabel: 'Open memory',
                  emptyTitle: 'Your first memory starts here',
                  emptySubtitle: 'Begin with a photo or a place.',
                  emptyCtaLabel: 'Create a memory',
                  localeName: 'en',
                  onMemoryTap: null,
                  onEmptyCta: () {},
                ),
                HomeAtlasCard(
                  ctaLabel: 'Explore',
                  countriesLabel: 'Countries',
                  destinationsLabel: 'Destinations',
                  placesLabel: 'Places',
                  exploredLabel: 'Explored',
                  countriesCount: 0,
                  destinationsCount: 0,
                  placesCount: 0,
                  exploredPercent: 0,
                  countries: const [],
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCards(const Size(390, 844));
    expect(
      tester.getSize(find.byKey(const Key('home-hero-memory-card'))).height,
      greaterThan(0),
    );
    expect(
      tester.getSize(find.byKey(const Key('home-atlas-card'))).height,
      266,
    );
    expect(tester.takeException(), isNull);

    await pumpCards(const Size(800, 360));
    expect(
      tester.getSize(find.byKey(const Key('home-hero-memory-card'))).height,
      greaterThan(0),
    );
    expect(
      tester.getSize(find.byKey(const Key('home-atlas-card'))).height,
      220,
    );
    expect(tester.takeException(), isNull);

    await pumpCards(const Size(800, 360), textScale: 2);
    expect(
      tester.getSize(find.byKey(const Key('home-hero-memory-card'))).height,
      greaterThan(0),
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-atlas-card')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const Key('home-atlas-card'))).height,
      315,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty home hero uses its dark artwork and contrast tokens', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: HomeHeroMemoryCard(
            memory: null,
            badgeLabel: 'Latest memory',
            viewLabel: 'Open memory',
            emptyTitle: 'Your first memory starts here',
            emptySubtitle: 'Begin with a photo or a place.',
            emptyCtaLabel: 'Create a memory',
            localeName: 'en',
            onMemoryTap: null,
            onEmptyCta: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(
      find.text('Your first memory starts here'),
    );
    final subtitle = tester.widget<Text>(
      find.text('Begin with a photo or a place.'),
    );
    final artwork = tester.widget<Image>(
      find.byKey(const ValueKey('home-empty-memory-artwork')),
    );
    final resizedProvider = artwork.image as ResizeImage;
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final heroSurface = tester.widget<Material>(
      find.byKey(const Key('home-hero-material-surface')),
    );
    final heroShape = heroSurface.shape! as RoundedRectangleBorder;

    expect(
      (resizedProvider.imageProvider as AssetImage).assetName,
      'assets/home/cards/empty_hero.png',
    );
    expect(title.style?.color, const Color(0xFFF7F1E8));
    expect(subtitle.style?.color, const Color(0xFFD2C7B8));
    expect(
      button.style?.backgroundColor?.resolve(<WidgetState>{}),
      const Color(0xFFF7F1E8),
    );
    expect(
      button.style?.foregroundColor?.resolve(<WidgetState>{}),
      const Color(0xFF1D1915),
    );
    expect(heroSurface.clipBehavior, Clip.antiAlias);
    expect(heroShape.borderRadius, BorderRadius.circular(24));
    expect(heroShape.side.color, const Color(0xFF554C40));
    expect(tester.takeException(), isNull);
  });

  testWidgets('all smart card illustrations stay bounded on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const insights = [
      HomeInsightCardData(
        kind: HomeInsightKind.thisMonth,
        title: 'Bu Ay',
        primaryValue: '12',
        primaryUnit: 'yeni anı',
        subtitle: 'Arşivine eklendi',
        visual: HomeInsightVisual.bars,
        barValues: [2, 4, 3, 6, 5, 8, 9, 12],
      ),
      HomeInsightCardData(
        kind: HomeInsightKind.topDestination,
        title: 'En Aktif Şehir',
        primaryValue: 'Istanbul',
        subtitle: '18 anı',
        visual: HomeInsightVisual.destination,
      ),
      HomeInsightCardData(
        kind: HomeInsightKind.worldProgress,
        title: 'Dünya İlerlemen',
        primaryValue: '16',
        primaryUnit: 'ülke',
        subtitle: '%8 keşfedildi',
        visual: HomeInsightVisual.world,
        progressPercent: 8,
      ),
    ];
    const suggestions = [
      HomeSuggestionCardData(
        kind: HomeSuggestionKind.draft,
        title: 'Anını Tamamla',
        headline: 'Taslağın seni bekliyor',
        subtitle: 'Yarım kalan anına devam et.',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.draft,
      ),
      HomeSuggestionCardData(
        kind: HomeSuggestionKind.lastPlace,
        title: 'SON DURAK',
        headline: 'Son yere geri dön',
        subtitle: 'En son baktığın yeri tekrar aç.',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.memory,
      ),
      HomeSuggestionCardData(
        kind: HomeSuggestionKind.onThisDay,
        title: 'Geçmişten Bugün',
        headline: 'Bugünün anısı',
        subtitle: 'Bu güne yeniden bak.',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.memory,
      ),
      HomeSuggestionCardData(
        kind: HomeSuggestionKind.travelBook,
        title: 'Kitabın Hazır',
        headline: 'İlk seyahat kitabın',
        subtitle: '12 sayfa',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.travelBook,
      ),
      HomeSuggestionCardData(
        kind: HomeSuggestionKind.importPrompt,
        title: 'Bugünün Önerisi',
        headline: 'Fotoğraflardan\nbaşla',
        subtitle: 'Arşivini haritalı bir anıya dönüştür.',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.import,
      ),
      HomeSuggestionCardData(
        kind: HomeSuggestionKind.firstMemory,
        title: 'İlk Anın',
        headline: 'İlk anını ekle',
        subtitle: 'Haritanı oluşturmaya başla.',
        ctaLabel: 'Ekle',
        visual: HomeSuggestionVisual.draft,
      ),
    ];

    for (var index = 0; index < suggestions.length; index++) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            );
          },
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeSmartCardsRow(
                insight: insights[index % insights.length],
                suggestion: suggestions[index],
                onInsightTap: () {},
                onSuggestionTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.takeException(),
        isNull,
        reason: 'variant $index overflowed',
      );
    }
  });

  testWidgets('last place keeps its branded artwork when a photo path exists', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeSmartCardsRow(
            insight: const HomeInsightCardData(
              kind: HomeInsightKind.topDestination,
              title: 'En Aktif Şehir',
              primaryValue: 'Ankara',
              subtitle: '4 anı',
              visual: HomeInsightVisual.destination,
            ),
            suggestion: const HomeSuggestionCardData(
              kind: HomeSuggestionKind.lastPlace,
              title: 'SON DURAK',
              headline: 'Son yere geri dön',
              subtitle: 'En son baktığın yeri tekrar aç.',
              ctaLabel: 'Museum of Anatolian Civilizations',
              visual: HomeSuggestionVisual.memory,
              imagePath: '/tmp/a-memory-that-must-not-be-shown.jpg',
            ),
            onInsightTap: () {},
            onSuggestionTap: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    final artifact = find.byKey(
      const ValueKey('home-suggestion-artifact-lastPlace'),
    );
    expect(artifact, findsOneWidget);
    expect(
      find.descendant(of: artifact, matching: find.byType(Image)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: artifact,
        matching: find.byIcon(Icons.near_me_rounded),
      ),
      findsNothing,
    );
    final cta = find.byKey(const ValueKey('home-suggestion-cta-label'));
    final ctaText = tester.widget<Text>(cta);
    expect(ctaText.maxLines, 2);
    expect(tester.getRect(artifact).bottom, lessThan(tester.getRect(cta).top));
    expect(
      tester.getSize(cta).width,
      greaterThan(tester.getSize(artifact).width),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('active city and travel book smart cards golden', (tester) async {
    tester.view.physicalSize = const Size(704, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: RepaintBoundary(
          key: const ValueKey('home-smart-cards-golden'),
          child: const Material(
            child: HomeSmartCardsRow(
              insight: HomeInsightCardData(
                kind: HomeInsightKind.topDestination,
                title: 'En Aktif Şehir',
                primaryValue: 'Ankara',
                subtitle: '4 anı',
                visual: HomeInsightVisual.destination,
              ),
              suggestion: HomeSuggestionCardData(
                kind: HomeSuggestionKind.travelBook,
                title: 'Kitabın Hazır',
                headline: 'Seçilen 9 anı',
                subtitle: '13 sayfa',
                ctaLabel: 'Aç',
                visual: HomeSuggestionVisual.travelBook,
              ),
              onInsightTap: _noop,
              onSuggestionTap: _noop,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final imageContext = tester.element(find.byType(Image).first);
    await tester.runAsync(() async {
      for (final image in tester.widgetList<Image>(find.byType(Image))) {
        await precacheImage(image.image, imageContext);
      }
    });
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('home-smart-cards-golden')),
      matchesGoldenFile('goldens/home_smart_cards_704x300.png'),
    );
  });

  testWidgets('featured travel book uses the large preview treatment', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final project = TravelBookProject(
      id: 'book-1',
      sourceState: 'current',
      title: 'A big Istanbul weekend',
      subtitle: 'Three days by the water',
      themeId: 'modernMagazine',
      formatId: 'polarstepsLandscape297x210',
      themeColorId: 'oceanBlue',
      coverStyle: 'photo',
      titleAlignment: 'left',
      coverTitlePosition: 'leftBottom',
      localeTag: 'en',
      mapPagesEnabled: true,
      showStepText: true,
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
    final interiorPage = TravelBookPage(
      id: 'page-2',
      projectId: project.id,
      pageNumber: 2,
      pageKind: TravelBookPageKind.memory.name,
      templateId: TravelBookTemplateId.memoryStoryOpener.name,
      isManual: false,
      specJson: const TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryStoryOpener,
        blocks: [
          TextBlock(
            field: 'title',
            generatedValue: 'Galata sokaklarında bir akşam',
          ),
          StoryHeaderBlock(title: 'Galata sokaklarında bir akşam'),
          MemorySurfacePolicyBlock(),
        ],
      ).toJsonString(),
      createdAt: 1,
      updatedAt: 1,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: ListView(
              children: [
                HomeTravelBookCallout(
                  project: project,
                  page: interiorPage,
                  pageCount: 8,
                  isLoading: false,
                  sectionTitle: 'Travel Books',
                  emptyTitle: 'Your first travel book',
                  emptySubtitle: 'Turn a trip into a book you can return to.',
                  loadingLabel: 'Loading',
                  openBookLabel: 'Open book',
                  allBooksLabel: 'All books',
                  createBookLabel: 'Create a book',
                  pageCountLabel: (count) => '$count pages',
                  onOpenBook: () {},
                  onOpenAllBooks: () {},
                  onCreateBook: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(
      find.byKey(const Key('home-travel-book-featured-preview')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('home-travel-book-empty-state')), findsNothing);
    expect(
      find.byKey(const Key('home-travel-book-page-preview-page-2')),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.text('Travel Books'),
        matching: find.byKey(const Key('home-travel-book-card')),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .getSize(
            find.byKey(const Key('home-travel-book-page-preview-page-2')),
          )
          .width,
      greaterThan(190),
    );
    expect(
      find.byKey(const Key('home-travel-book-stage-artwork')),
      findsNothing,
    );
    final sectionBottom = tester
        .getBottomLeft(find.byKey(const Key('home-travel-book-section-title')))
        .dy;
    final stageRect = tester.getRect(
      find.byKey(const Key('home-travel-book-featured-preview')),
    );
    final previewRect = tester.getRect(
      find.byKey(const Key('home-travel-book-page-preview-page-2')),
    );
    final projectTitleTop = tester
        .getTopLeft(find.byKey(const Key('home-travel-book-project-title')))
        .dy;
    final topGap = stageRect.top - sectionBottom;
    final bottomGap = projectTitleTop - stageRect.bottom;
    expect(topGap, lessThanOrEqualTo(20));
    expect(bottomGap, lessThanOrEqualTo(26));
    expect((topGap - bottomGap).abs(), lessThanOrEqualTo(8));
    expect(stageRect.contains(previewRect.topLeft), isTrue);
    expect(stageRect.contains(previewRect.bottomRight), isTrue);
    expect(previewRect.center.dx - stageRect.center.dx, closeTo(0, 1));
    expect(previewRect.width / previewRect.height, closeTo(297 / 210, 0.01));
    expect(find.text('8 pages'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('8 pages')).style?.color,
      const Color(0xFF1D1915),
    );
    expect(
      tester.widget<Text>(find.text('8 pages')).style?.fontWeight,
      FontWeight.w800,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('travel books widget uses the saved current appearance', (
    tester,
  ) async {
    const state = TravelBookEditorState(
      cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
      titlePage: TravelBookTitlePageConfig(title: 'Book'),
      settings: TravelBookBookSettings(
        pageBackgroundColorHex: '#102030',
        textColorHex: '#F4EEDD',
      ),
      steps: [],
    );
    final project = TravelBookProject(
      id: 'book-current-colors',
      sourceState: 'current',
      title: 'Current colors',
      themeId: 'modernMagazine',
      formatId: 'polarstepsLandscape297x210',
      themeColorId: 'oceanBlue',
      coverStyle: 'photo',
      titleAlignment: 'left',
      coverTitlePosition: 'leftBottom',
      localeTag: 'en',
      mapPagesEnabled: true,
      showStepText: true,
      editorStateJson: state.toJsonString(),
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
    final page = TravelBookPage(
      id: 'manual-text',
      projectId: project.id,
      pageNumber: 1,
      pageKind: TravelBookPageKind.quote.name,
      templateId: TravelBookTemplateId.quoteSimple.name,
      isManual: true,
      specJson: const TravelBookPageSpec(
        pageKind: TravelBookPageKind.quote,
        templateId: TravelBookTemplateId.quoteSimple,
        blocks: [
          BackgroundBlock(colorHex: '#FFFFFF'),
          TextBlock(field: 'quote', generatedValue: 'Current text'),
        ],
      ).toJsonString(),
      createdAt: 1,
      updatedAt: 1,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeTravelBookCallout(
            project: project,
            page: page,
            pageCount: 1,
            isLoading: false,
            sectionTitle: 'Travel Books',
            emptyTitle: 'Empty',
            emptySubtitle: 'Empty',
            loadingLabel: 'Loading',
            openBookLabel: 'Open',
            allBooksLabel: 'All',
            createBookLabel: 'Create',
            pageCountLabel: (count) => '$count pages',
            onOpenBook: () {},
            onOpenAllBooks: () {},
            onCreateBook: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    final preview = find.byKey(
      const Key('home-travel-book-page-preview-manual-text'),
    );
    expect(preview, findsOneWidget);
    expect(
      tester
          .widgetList<ColoredBox>(
            find.descendant(of: preview, matching: find.byType(ColoredBox)),
          )
          .any((box) => box.color == const Color(0xFF102030)),
      isTrue,
    );
    expect(
      tester.widget<Text>(find.text('Current text')).style?.color,
      const Color(0xFFF4EEDD),
    );
  });
}

void _noop() {}
