import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/entity_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/memory/presentation/quick_memory_sheet.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  testWidgets(
    'Quick Memory does not render a false empty state while local POIs load',
    (tester) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final availability = Completer<int>();
      const availabilityArgs = (placeId: 'ankara', languageCode: 'en');

      await tester.pumpWidget(
        _testApp(
          database: database,
          overrides: [
            poisByDestinationProvider(
              'ankara',
            ).overrideWith((ref) async => const []),
            quickMemoryPoiAvailabilityProvider(
              availabilityArgs,
            ).overrideWith((ref) => availability.future),
          ],
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('quick-memory-pois-loading')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('quick-memory-empty-pois')),
        findsNothing,
      );

      availability.complete(0);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('quick-memory-pois-loading')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('quick-memory-empty-pois')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('Quick Memory exposes retry after local POI loading fails', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    const availabilityArgs = (placeId: 'ankara', languageCode: 'en');

    await tester.pumpWidget(
      _testApp(
        database: database,
        overrides: [
          poisByDestinationProvider(
            'ankara',
          ).overrideWith((ref) async => const []),
          quickMemoryPoiAvailabilityProvider(
            availabilityArgs,
          ).overrideWith((ref) => Future<int>.error(StateError('offline'))),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.byKey(const ValueKey('quick-memory-pois-load-error')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-memory-empty-pois')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('place picker navigates country level and back to the world', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    const turkey = Country(
      id: 'TR',
      name: 'Turkey',
      status: 'default',
      lat: 39,
      lon: 35,
      placeHydrationState: 'ready',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          allCountriesProvider.overrideWith((ref) async => const [turkey]),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          locale: const Locale('en'),
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          home: const Scaffold(
            body: SizedBox.expand(child: QuickMemorySheet(selectionMode: true)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose a country'), findsOneWidget);
    expect(find.text('Worldwide'), findsOneWidget);
    expect(find.text('Turkey'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

    await tester.tap(find.text('Turkey'));
    await tester.pump();
    expect(find.text('Choose a destination'), findsOneWidget);
    expect(find.text('Turkey'), findsWidgets);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    expect(find.text('Choose a country'), findsOneWidget);
    expect(find.text('Worldwide'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

Widget _testApp({
  required AppDatabase database,
  required List<dynamic> overrides,
}) {
  return ProviderScope(
    overrides: [databaseProvider.overrideWithValue(database), ...overrides],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      home: const Scaffold(
        body: SizedBox.expand(child: QuickMemorySheet(placeId: 'ankara')),
      ),
    ),
  );
}
