import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/home/presentation/home_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Home hides On This Day when no matching memory exists', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(_app(db: db, prefs: prefs));
    await tester.pumpAndSettle();

    expect(find.text('On this day', skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
    await _disposeApp(tester, db);
  });

  testWidgets(
    'Home shows one dedicated On This Day surface when content exists',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final memoryDate = DateTime(now.year - 1, now.month, now.day, 9);
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'memory-on-this-day',
              title: const Value('A remembered morning'),
              entryDateTime: memoryDate.millisecondsSinceEpoch,
            ),
          );

      await tester.pumpWidget(_app(db: db, prefs: prefs));
      await tester.pumpAndSettle();

      expect(find.text('On this day', skipOffstage: false), findsOneWidget);
      expect(
        find.text('A remembered morning', skipOffstage: false),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
      await _disposeApp(tester, db);
    },
  );

  testWidgets('On This Day card remains usable at 200 percent text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    await db
        .into(db.memoryEntries)
        .insert(
          MemoryEntriesCompanion.insert(
            id: 'memory-large-text',
            title: const Value('A long remembered morning beside the water'),
            entryDateTime: DateTime(
              now.year - 2,
              now.month,
              now.day,
              9,
            ).millisecondsSinceEpoch,
          ),
        );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: _app(db: db, prefs: prefs),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('On this day', skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _disposeApp(tester, db);
  });
}

Future<void> _disposeApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
  await db.close();
}

Widget _app({required AppDatabase db, required SharedPreferences prefs}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      sharedPreferencesProvider.overrideWithValue(prefs),
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      home: const HomeScreen(),
    ),
  );
}
