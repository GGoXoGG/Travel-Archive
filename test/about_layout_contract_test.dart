import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/settings/presentation/about_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  const locales = <Locale>[
    Locale('en'),
    Locale('tr'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('ru'),
    Locale('zh'),
  ];

  testWidgets(
    'About facts share a surface and adapt to text size in every locale',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final locale in locales) {
        await tester.pumpWidget(_app(locale));
        await tester.pumpAndSettle();
        final group = find.byKey(const ValueKey('about-trust-group'));
        expect(group, findsOneWidget);
        for (final id in [
          'no-account',
          'no-tracking',
          'offline',
          'local-storage',
        ]) {
          expect(
            find.descendant(
              of: group,
              matching: find.byKey(ValueKey('about-trust-$id')),
            ),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(_app(const Locale('tr'), scale: 2));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -1800));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('About shows the website and both contact channels', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const Locale('tr')));
    await tester.pumpAndSettle();
    expect(find.text('Yedeğiniz de size ait'), findsNothing);
    expect(find.text('Bir yedeğiniz olsun'), findsNothing);
    expect(find.text('Kullanım koşulları'), findsNothing);
    await tester.drag(find.byType(ListView).first, const Offset(0, -1500));
    await tester.pumpAndSettle();
    for (final label in [
      'Web sitesi',
      'Gizlilik politikası',
      'Gizlilik talepleri',
      'Uygulama desteği',
    ]) {
      final tile = tester.widget<ListTile>(
        find.widgetWithText(ListTile, label),
      );
      expect(tile.enabled, isTrue, reason: label);
      expect(tile.onTap, isNotNull, reason: label);
    }
    expect(find.text('travelarchive.app'), findsOneWidget);
    expect(find.text('privacy@travelarchive.app'), findsOneWidget);
    expect(find.text('support@travelarchive.app'), findsOneWidget);
  });

  testWidgets('About uses the shared child title and hides build number', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const Locale('en')));
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('About Travel Archive'));
    expect(title.style?.fontSize, 22);
    expect(find.text('1.0.0'), findsOneWidget);
    expect(find.textContaining('Build 1'), findsNothing);
  });

  for (final goldenCase in <({String name, Size size, ThemeData theme})>[
    (
      name: 'about_privacy_360x800.png',
      size: const Size(360, 800),
      theme: AppTheme.lightTheme,
    ),
    (
      name: 'about_privacy_dark_430x932.png',
      size: const Size(430, 932),
      theme: AppTheme.darkTheme,
    ),
    (
      name: 'about_privacy_tablet_800x1280.png',
      size: const Size(800, 1280),
      theme: AppTheme.lightTheme,
    ),
  ]) {
    testWidgets('About golden ${goldenCase.name}', (tester) async {
      tester.view.physicalSize = goldenCase.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_goldenApp(goldenCase.theme));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/brand/memory_map_final_logo.png'),
          tester.element(find.byType(AboutScreen)),
        ),
      );
      await tester.pump();

      await expectLater(
        find.byKey(const ValueKey('screen-golden')),
        matchesGoldenFile('goldens/${goldenCase.name}'),
      );
    });
  }
}

Widget _app(Locale locale, {double scale = 1}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  theme: AppTheme.lightTheme,
  locale: locale,
  localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
  supportedLocales: MemoryMapLocalizations.supportedLocales,
  home: const AboutScreen(),
);

Widget _goldenApp(ThemeData theme) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: theme,
  locale: const Locale('en'),
  localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
  supportedLocales: MemoryMapLocalizations.supportedLocales,
  home: const RepaintBoundary(
    key: ValueKey('screen-golden'),
    child: AboutScreen(),
  ),
);
