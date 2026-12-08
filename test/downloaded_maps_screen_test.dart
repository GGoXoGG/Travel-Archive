import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/app/providers/offline_map_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/offline_map/offline_map_models.dart';
import 'package:travel_archive/features/offline_maps/presentation/downloaded_maps_screen.dart';
import 'package:travel_archive/features/settings/presentation/settings_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Settings links to downloaded maps without rendering city controls',
    (tester) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final preferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        _testApp(
          database: database,
          preferences: preferences,
          child: const SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Downloaded maps'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Downloaded maps'), findsOneWidget);
      expect(find.text('Choose a destination to download'), findsNothing);
      expect(find.text('No destinations downloaded yet.'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('About Travel Archive'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('About Travel Archive'), findsOneWidget);
      expect(find.text('1.0.0 (1)'), findsNothing);
      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('Downloaded maps owns the empty state and destination chooser', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _testApp(
        database: database,
        preferences: preferences,
        child: const DownloadedMapsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Downloaded maps'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Downloaded maps')).style?.fontSize,
      22,
    );
    expect(find.text('No destinations downloaded yet.'), findsOneWidget);
    expect(find.text('Choose a destination to download'), findsWidgets);
    await _disposeWidgetTree(tester);
  });

  testWidgets('Downloaded maps supports dark RTL tablet and large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          sharedPreferencesProvider.overrideWithValue(preferences),
          connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('en'),
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
          ),
          home: const DownloadedMapsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No destinations downloaded yet.'), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'active destination keeps progress visible and uses a specific delete warning',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final preferences = await SharedPreferences.getInstance();
      final now = DateTime(2026, 8, 4);
      const bounds = OfflineDestinationBounds(
        south: 40.8,
        west: 28.8,
        north: 41.2,
        east: 29.2,
      );
      final destination = OfflineDestinationRecord(
        logicalRegionId: 'city-istanbul',
        destinationId: 'istanbul',
        destinationName: 'Istanbul',
        bounds: bounds,
        boundsHash: bounds.deterministicHash,
        minZoom: 10,
        maxZoom: 13,
        state: OfflineDestinationState.downloadingActiveTheme,
        estimatedMinBytes: 20 * 1024 * 1024,
        estimatedMaxBytes: 40 * 1024 * 1024,
        tileCount: 200,
        provider: 'openfreemap',
        providerVersion: '1',
        lightStyleVersion: '1',
        darkStyleVersion: '1',
        createdAt: now,
        updatedAt: now,
        activeTheme: OfflineThemeVariant.light,
      );
      const progress = OfflineMapProgress(
        logicalRegionId: 'city-istanbul',
        destinationId: 'istanbul',
        state: OfflineDestinationState.downloadingActiveTheme,
        theme: OfflineThemeVariant.light,
        completedResourceCount: 50,
        requiredResourceCount: 100,
        completedResourceSize: 10 * 1024 * 1024,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(database),
            sharedPreferencesProvider.overrideWithValue(preferences),
            connectivityStatusProvider.overrideWith(
              (ref) => Stream.value(true),
            ),
            offlineDestinationsProvider.overrideWith(
              (ref) => Stream.value([destination]),
            ),
            offlineMapProgressProvider.overrideWith(
              (ref, destinationId) => Stream.value(progress),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('en'),
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            home: const RepaintBoundary(
              key: ValueKey('downloaded-maps-golden'),
              child: DownloadedMapsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Istanbul'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await expectLater(
        find.byKey(const ValueKey('downloaded-maps-golden')),
        matchesGoldenFile('goldens/downloaded_maps_progress_430x932.png'),
      );

      await tester.tap(find.text('Istanbul'));
      await tester.pumpAndSettle();
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Delete map'), findsOneWidget);

      await tester.ensureVisible(find.text('Delete map'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete map'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Istanbul map?'), findsOneWidget);
      expect(
        find.text(
          'The current download will stop and its offline map data will be removed from this device.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await _disposeWidgetTree(tester);
    },
  );
}

Future<void> _disposeWidgetTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

Widget _testApp({
  required AppDatabase database,
  required SharedPreferences preferences,
  required Widget child,
}) => ProviderScope(
  overrides: [
    databaseProvider.overrideWithValue(database),
    sharedPreferencesProvider.overrideWithValue(preferences),
    connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
  ],
  child: MaterialApp(
    theme: AppTheme.lightTheme,
    locale: const Locale('en'),
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    home: child,
  ),
);
