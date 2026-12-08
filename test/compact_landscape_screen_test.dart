import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/import/presentation/import_memories_screen.dart';
import 'package:travel_archive/features/geographic_info/presentation/geographic_information_screen.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_books_library_screen.dart';
import 'package:travel_archive/features/gallery/presentation/gallery_screen.dart';
import 'package:travel_archive/features/home/presentation/home_screen.dart';
import 'package:travel_archive/features/memories/presentation/memories_screen.dart';
import 'package:travel_archive/features/memory/presentation/create_memory_sheet.dart';
import 'package:travel_archive/features/search/presentation/search_screen.dart';
import 'package:travel_archive/features/settings/presentation/settings_screen.dart';
import 'package:travel_archive/features/stats/presentation/stats_screen.dart';
import 'package:travel_archive/features/trips/presentation/trips_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/vnext_geo_package_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final viewport in const [
    Size(800, 360),
    Size(915, 412),
    Size(392, 850),
    Size(850, 392),
    Size(600, 900),
    Size(820, 1180),
    Size(1024, 640),
    Size(1280, 800),
    Size(1374, 866),
    Size(1600, 900),
  ]) {
    testWidgets('core portrait-first screens remain usable at $viewport', (
      tester,
    ) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final prefs = await SharedPreferences.getInstance();
      addTearDown(db.close);
      await _setViewport(tester, viewport);

      for (final screen in const <Widget>[
        HomeScreen(),
        MemoriesScreen(),
        SearchScreen(),
        GalleryScreen(),
        StatsScreen(),
        TripsScreen(),
        SettingsScreen(),
        TravelBooksLibraryScreen(),
        ImportMemoriesScreen(),
        GeographicInformationScreen.country(countryId: 'TR'),
      ]) {
        await tester.pumpWidget(_app(db: db, prefs: prefs, home: screen));
        await _pumpFrames(tester);
        expect(
          tester.takeException(),
          isNull,
          reason: '${screen.runtimeType} overflowed at $viewport',
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    });
  }

  for (final size in const [Size(850, 392), Size(915, 412)]) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('Appearance options reachable at $size scale $scale', (
        tester,
      ) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final prefs = await SharedPreferences.getInstance();
        addTearDown(db.close);
        await _setViewport(tester, size);
        await tester.pumpWidget(
          _app(
            db: db,
            prefs: prefs,
            scale: scale,
            home: const SettingsScreen(),
          ),
        );
        await _pumpFrames(tester);
        await tester.tap(find.text('Appearance'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final dialog = find.byType(Dialog);
        expect(dialog, findsOneWidget);
        for (final label in ['System default', 'Light', 'Dark']) {
          final option = find.descendant(
            of: dialog,
            matching: find.text(label),
          );
          await tester.ensureVisible(option);
          await tester.pumpAndSettle();
          expect(option.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        await tester.tap(
          find.descendant(of: dialog, matching: find.text('Dark')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
      });
    }
  }

  testWidgets(
    'create chooser scrolls and keeps actions reachable in landscape',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final prefs = await SharedPreferences.getInstance();
      addTearDown(db.close);
      await _setViewport(tester, const Size(800, 360));

      await tester.pumpWidget(
        _app(
          db: db,
          prefs: prefs,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showCreateMemorySheet(context),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Create from photos'), findsOneWidget);
      expect(find.text('Add memory'), findsOneWidget);
      await tester.ensureVisible(find.text('Add memory'));
      expect(tester.takeException(), isNull);
    },
  );
}

Widget _app({
  required AppDatabase db,
  required SharedPreferences prefs,
  required Widget home,
  double scale = 1,
}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      geoActivationProvider.overrideWith((ref) async {
        final activation = await openVNextTestGeoActivation();
        ref.onDispose(() => activation.worker.close());
        return activation;
      }),
      sharedPreferencesProvider.overrideWithValue(prefs),
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var index = 0; index < 12; index += 1) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
