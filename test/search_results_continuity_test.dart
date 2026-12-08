import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/search_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/search/presentation/search_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

typedef _SearchResults = Map<String, List<dynamic>>;

void main() {
  testWidgets('keeps existing search results visible while a new query loads', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final pendingResults = Completer<_SearchResults>();
    final router = GoRouter(
      initialLocation: '/',
      routes: [GoRoute(path: '/', builder: (_, _) => const SearchScreen())],
    );
    addTearDown(db.close);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchResultsProvider.overrideWith((ref) {
            final query = ref.watch(searchQueryProvider);
            if (query == 'Museum') {
              return Future<_SearchResults>.value(
                _countryResults(const [
                  ('TR', 'Turkey'),
                  ('DE', 'Germany'),
                  ('ES', 'Spain'),
                  ('IT', 'Italy'),
                ]),
              );
            }
            if (query == 'Paris') return pendingResults.future;
            return Future<_SearchResults>.value(const {});
          }),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.light,
          locale: const Locale('en'),
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Museum');
    // Wait for the local search debounce to fire
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Turkey'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_rounded), findsNothing);

    await tester.enterText(find.byType(TextField), 'Paris');
    // Wait for the local search debounce to fire
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(find.text('Turkey'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    pendingResults.complete(
      _countryResults(const [
        ('FR', 'France'),
        ('PT', 'Portugal'),
        ('GR', 'Greece'),
        ('JP', 'Japan'),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('France'), findsOneWidget);
    expect(find.text('Turkey'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('search explains error and removable recent states', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final router = GoRouter(
      initialLocation: '/',
      routes: [GoRoute(path: '/', builder: (_, _) => const SearchScreen())],
    );
    addTearDown(db.close);
    addTearDown(router.dispose);

    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchResultsProvider.overrideWith((ref) {
            final query = ref.watch(searchQueryProvider);
            if (query == 'Error') {
              return Future<_SearchResults>.error(StateError('raw failure'));
            }
            return Future<_SearchResults>.value(const {});
          }),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          locale: const Locale('en'),
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'NoResult');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    // Wait for the local search debounce to fire
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Recent searches'), findsNothing);
    expect(find.text('raw failure'), findsNothing);

    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Recent searches'), findsOneWidget);
    expect(find.text('NoResult'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove recent search'));
    await tester.pumpAndSettle();
    expect(find.text('NoResult'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Error');
    // Wait for the local search debounce to fire
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('raw failure'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  });
}

_SearchResults _countryResults(List<(String, String)> countries) {
  return {
    'countries': countries
        .map(
          (country) => Country(
            id: country.$1,
            name: country.$2,
            status: 'default',
            visitedAt: null,
            lat: 0,
            lon: 0,
            placeHydrationState: 'idle',
            placesHydratedAt: null,
          ),
        )
        .toList(),
  };
}
