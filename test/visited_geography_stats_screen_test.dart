import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/features/stats/presentation/countries_screen.dart';
import 'package:travel_archive/features/stats/presentation/destinations_screen.dart';
import 'package:travel_archive/features/stats/presentation/places_screen.dart';
import 'package:travel_archive/features/stats/presentation/stats_ui.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

import 'support/vnext_geo_package_fixture.dart';

void main() {
  for (final screen in <(String, Widget)>[
    ('places', const PlacesScreen(mode: 'visited')),
    ('destinations', const DestinationsScreen(mode: 'visited')),
    ('countries', const CountriesScreen(mode: 'visited')),
  ]) {
    testWidgets(
      '${screen.$1} updates while open after a manual-only POI visit',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final harness = (await tester.runAsync(
          () => openVNextTestGeoHarness(db),
        ))!;
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            geoEntityRepositoryProvider.overrideWith(
              (ref) async => harness.repository,
            ),
            sharedPreferencesProvider.overrideWithValue(preferences),
          ],
        );
        final router = GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => screen.$2)],
        );
        addTearDown(() async {
          container.dispose();
          router.dispose();
          await harness.close();
          await db.close();
        });
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              locale: const Locale('en'),
              localizationsDelegates:
                  MemoryMapLocalizations.localizationsDelegates,
              supportedLocales: MemoryMapLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        Future<void> waitFor(String state) async {
          final finder = find.byKey(ValueKey('${screen.$1}-$state'));
          for (var i = 0; i < 60 && finder.evaluate().isEmpty; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 20));
          }
          expect(finder, findsOneWidget);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        await waitFor('empty');
        final service = StatusPropagationService(database: db);
        await tester.runAsync(
          () => service.togglePoiStatus(poiId: 'poi-1', status: 'visited'),
        );
        await waitFor('data');
        expect(find.byType(StatsExplorerRow), findsOneWidget);
        expect(
          await tester.runAsync(
            () async =>
                (await db
                        .customSelect(
                          'SELECT COUNT(*) AS n FROM memory_entries',
                        )
                        .getSingle())
                    .read<int>('n'),
          ),
          0,
        );
        await tester.runAsync(
          () => service.togglePoiStatus(poiId: 'poi-1', status: 'visited'),
        );
        await waitFor('empty');
        expect(find.byType(StatsExplorerRow), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  }
}
