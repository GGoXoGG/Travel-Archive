import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/home/presentation/home_editorial_widgets.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_add_poi_flow.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_basics.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'short suggestion dialog keeps manual action reachable scale=$scale',
      (tester) async {
        tester.view.physicalSize = const Size(832, 384);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        TravelMapPoiSuggestionChoice? choice;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            locale: const Locale('tr'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    choice = await showDialog<TravelMapPoiSuggestionChoice>(
                      context: context,
                      builder: (_) => Dialog(
                        child: TravelMapPoiSuggestionSheet(
                          suggestions: List.generate(
                            3,
                            (i) => TravelMapPoiSuggestion(
                              title: 'Uzun isimli mekân önerisi $i',
                              type: 'museum',
                              latitude: 40,
                              longitude: 32,
                              distanceMeters: 70,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final context = tester.element(
          find.byType(TravelMapPoiSuggestionSheet),
        );
        final action = find.text(
          MemoryMapLocalizations.of(context).addPoiTitle,
        );
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        expect(action.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(choice, isNotNull);
        expect(choice!.suggestion, isNull);
      },
    );

    testWidgets(
      'landscape book card keeps navigation actions reachable scale=$scale',
      (tester) async {
        tester.view.physicalSize = const Size(832, 384);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var creates = 0;
        var allBooks = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: HomeTravelBookCallout(
                  project: null,
                  page: null,
                  pageCount: 0,
                  isLoading: false,
                  sectionTitle: 'Seyahat kitapları',
                  emptyTitle: 'İlk seyahat kitabın',
                  emptySubtitle: 'Anılarını bir kitapta bir araya getir.',
                  loadingLabel: 'Yükleniyor',
                  openBookLabel: 'Kitabı aç',
                  allBooksLabel: 'Tüm kitaplar',
                  createBookLabel: 'Kitap oluştur',
                  pageCountLabel: (count) => '$count sayfa',
                  onOpenBook: null,
                  onOpenAllBooks: () => allBooks++,
                  onCreateBook: () => creates++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('home-travel-book-landscape')),
          findsOneWidget,
        );
        for (final label in ['Kitap oluştur', 'Tüm kitaplar']) {
          await tester.ensureVisible(find.text(label));
          await tester.pumpAndSettle();
          expect(find.text(label).hitTestable(), findsOneWidget);
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }
        expect(creates, 1);
        expect(allBooks, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
