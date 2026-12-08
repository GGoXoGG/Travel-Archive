import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_source_picker_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  testWidgets('Travel Book creation presents one continuous three-stage flow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/travel-book/new',
      routes: [
        GoRoute(
          path: '/travel-book/new',
          builder: (_, _) => const RepaintBoundary(
            key: ValueKey('travel-book-source-picker'),
            child: TravelBookSourcePickerScreen(),
          ),
        ),
        GoRoute(
          path: '/travel-books',
          builder: (_, _) => const Scaffold(body: Text('BOOK_LIBRARY')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          theme: AppTheme.darkTheme,
          locale: const Locale('tr'),
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final copy = MemoryMapLocalizations.of(
      tester.element(find.byType(TravelBookSourcePickerScreen)),
    );
    expect(find.text('Bu kitap neyi anlatsın?'), findsOneWidget);
    expect(find.text('Hikâye'), findsWidgets);
    expect(find.text(copy.travelBookWizardChooseMemoriesTitle), findsOneWidget);
    expect(find.text('Görünüm'), findsOneWidget);
    expect(find.text('Temayı Seç'), findsNothing);
    expect(find.text('Seçtiğim anılardan'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byKey(const ValueKey('travel-book-source-picker')),
      matchesGoldenFile('goldens/travel_book_source_picker_dark_390x844.png'),
    );
  });

  testWidgets(
    'Travel Book source step remains scrollable at 200 percent text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('en'),
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            home: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: TravelBookSourcePickerScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Scrollable), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
