import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/home/presentation/home_screen.dart';
import 'package:travel_archive/features/memories/presentation/memories_screen.dart';
import 'package:travel_archive/features/memory/presentation/memory_detail_screen.dart';
import 'package:travel_archive/features/trips/presentation/trips_screen.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_books_library_screen.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_editor_screen.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/vnext_geo_package_fixture.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('Adaptive representative wide goldens', (tester) async {
    await tester.runAsync(() async {
      for (final font in {
        'Roboto': 'assets/fonts/inter-regular.ttf',
        'Ahem': 'assets/fonts/inter-regular.ttf',
        'Inter': 'assets/fonts/inter-regular.ttf',
        'NotoSerifDisplay': 'assets/fonts/noto-serif-display-regular.ttf',
      }.entries) {
        final loader = FontLoader(font.key)
          ..addFont(rootBundle.load(font.value));
        await loader.load();
      }
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    await _seedMemory(db);
    await _seedTravelBookProject(db);
    final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
    addTearDown(geo.close);
    await _setViewport(tester, const Size(1374, 866));
    for (final entry in <String, Widget>{
      'home': const HomeScreen(initialSmartCardRotationSeed: 0),
      'archive': const MemoriesScreen(),
      'trips': const TripsScreen(),
      'books': const TravelBooksLibraryScreen(),
      'detail': const MemoryDetailScreen(memoryId: 'memory-1'),
      'studio': const TravelBookEditorScreen(projectId: 'book-1'),
    }.entries) {
      await tester.pumpWidget(
        _app(db: db, prefs: prefs, home: entry.value, geo: geo),
      );
      await _pumpAdaptiveFrames(tester);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const ValueKey('screen-golden')),
        matchesGoldenFile('goldens/adaptive_${entry.key}_1374x866.png'),
      );
      await _disposeWidgetTree(tester);
    }
  });
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _disposeWidgetTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

Widget _app({
  required AppDatabase db,
  required SharedPreferences prefs,
  required Widget home,
  TextScaler textScaler = TextScaler.noScaling,
  ThemeData? theme,
  VNextTestGeoHarness? geo,
}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      if (geo == null)
        geoActivationProvider.overrideWith((ref) async {
          final activation = await openVNextTestGeoActivation();
          ref.onDispose(() => activation.worker.close());
          return activation;
        })
      else ...[
        geoActivationProvider.overrideWith((ref) async => geo.activation),
        geoEntityRepositoryProvider.overrideWith((ref) async => geo.repository),
      ],
      sharedPreferencesProvider.overrideWithValue(prefs),
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme ?? AppTheme.lightTheme,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: RepaintBoundary(key: const ValueKey('screen-golden'), child: home),
    ),
  );
}

Future<void> _seedMemory(AppDatabase db) async {
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-1',
          title: const Value('A quiet morning'),
          note: const Value(
            'Warm light, an empty street, and the first coffee of the trip.',
          ),
          entryDateTime: DateTime(2024, 5, 18, 9).millisecondsSinceEpoch,
          rating: const Value(4),
        ),
      );
  await seedReferenceMemoryGeoLink(
    db,
    memoryId: 'memory-1',
    destinationStableId: 'ankara',
    countryIso2: 'TR',
    referencePoiStableId: 'poi-ankara',
    snapshotName: 'Anitkabir',
    lat: 39.925,
    lon: 32.8369,
    categoryKey: 'landmark',
  );
}

Future<void> _seedTravelBookProject(AppDatabase db) async {
  final now = DateTime(2024, 6, 1).millisecondsSinceEpoch;
  await db
      .into(db.trips)
      .insert(
        TripsCompanion.insert(
          id: 'trip-1',
          title: 'Istanbul Weekend',
          createdAt: now,
        ),
      );
  await db
      .into(db.travelBookProjects)
      .insert(
        TravelBookProjectsCompanion.insert(
          id: 'book-1',
          sourceTripId: const Value('trip-1'),
          title: 'Istanbul Weekend',
          themeId: TravelBookThemeId.minimal.name,
          formatId: Value(TravelBookFormatId.polarstepsLandscape297x210.name),
          localeTag: 'en',
          status: Value(TravelBookStatus.ready.name),
          createdAt: now,
          updatedAt: now,
        ),
      );
  const specs = <TravelBookPageSpec>[
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.cover,
      templateId: TravelBookTemplateId.coverHero,
      blocks: [
        TextBlock(field: 'title', generatedValue: 'Istanbul Weekend'),
        TextBlock(
          field: 'subtitle',
          generatedValue: 'A city between continents',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.quote,
      templateId: TravelBookTemplateId.quoteSimple,
      blocks: [
        TextBlock(
          field: 'quote',
          generatedValue: 'Ferries, rain, and streets remembered.',
        ),
      ],
    ),
    TravelBookPageSpec(
      pageKind: TravelBookPageKind.back,
      templateId: TravelBookTemplateId.closingReflection,
      blocks: [
        TextBlock(
          field: 'branding',
          generatedValue: 'Made with Travel Archive',
        ),
      ],
    ),
  ];
  await db.batch((batch) {
    batch.insertAll(db.travelBookPages, [
      for (var index = 0; index < specs.length; index++)
        TravelBookPagesCompanion.insert(
          id: 'page-$index',
          projectId: 'book-1',
          pageNumber: index,
          pageKind: specs[index].pageKind.name,
          templateId: specs[index].templateId.name,
          specJson: specs[index].toJsonString(),
          createdAt: now,
          updatedAt: now,
        ),
    ]);
  });
}

Future<void> _pumpAdaptiveFrames(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}
