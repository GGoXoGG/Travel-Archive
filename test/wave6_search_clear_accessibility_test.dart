import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/app/providers/operations_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/photo_library_service.dart';
import 'package:travel_archive/features/import/presentation/import_memories_screen.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_page_inspector.dart';
import 'package:travel_archive/features/trips/presentation/trip_detail_screen.dart';
import 'package:travel_archive/features/trips/presentation/trips_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:photo_manager/photo_manager.dart';
import 'support/vnext_geo_package_fixture.dart';

void main() {
  testWidgets(
    'Trips search clear is a single localized, reachable action at 200% RTL',
    (tester) async {
      final textScale = ValueNotifier<double>(2);
      addTearDown(textScale.dispose);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db
          .into(db.trips)
          .insert(
            TripsCompanion.insert(
              id: 'trip-1',
              title: 'Alpine journey',
              createdAt: DateTime(2026, 7, 26).millisecondsSinceEpoch,
            ),
          );

      await tester.pumpWidget(
        _app(db: db, home: const TripsScreen(), textScale: textScale),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Alpine');
      await tester.pump();

      final clear = find.byTooltip('Clear search');
      expect(clear, findsOneWidget);
      final semanticClear = find.bySemanticsLabel('Clear search');
      expect(semanticClear, findsOneWidget);
      final semantics = tester.getSemantics(semanticClear);
      expect(semantics.getSemanticsData().flagsCollection.isButton, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(find.byTooltip('Clear search'), findsNothing);
      expect(tester.takeException(), isNull);
      await _disposeWidgetTree(tester);
    },
  );

  testWidgets(
    'Import manual search clear is localized, clears the query and stays usable at 200% RTL',
    (tester) async {
      final textScale = ValueNotifier<double>(2);
      addTearDown(textScale.dispose);
      const photoChannel = MethodChannel('com.fluttercandies/photo_manager');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(photoChannel, (call) async {
        if (call.method == 'fetchEntityProperties') return null;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(photoChannel, null));

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        _app(
          db: db,
          home: const ImportMemoriesScreen(),
          photoLibraryService: _SingleAssetPhotoLibraryService(),
          textScale: textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      textScale.value = 1;
      await tester.pumpAndSettle();
      await tester.binding.setSurfaceSize(const Size(1200, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpAndSettle();

      final asset = find.byKey(const ValueKey('import-asset:asset-1'));
      final importCopy = MemoryMapLocalizations.of(tester.element(asset));
      await tester.ensureVisible(asset);
      await tester.tap(asset);
      await tester.pump();
      await tester.tap(find.text(importCopy.importUsePhotos(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose manually'));
      // Manual place search can keep an animated loading indicator alive while
      // the local catalog request is pending; wait for the route transition,
      // not for every animation in the subtree to become idle.
      await tester.pump(const Duration(milliseconds: 500));
      textScale.value = 2;
      await tester.pump();
      final scaleException = tester.takeException();
      expect(scaleException, isNull);

      final queryField = find.byType(TextField).last;
      await tester.enterText(queryField, 'Istanbul');
      await tester.pump();

      final clear = find.byTooltip('Clear search');
      expect(clear, findsOneWidget);
      final semanticClearWidget = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Clear search',
      );
      expect(semanticClearWidget, findsOneWidget);
      expect(
        tester.widget<Semantics>(semanticClearWidget).properties.button,
        isTrue,
      );

      await tester.tap(clear);
      await tester.pump();

      expect(tester.widget<TextField>(queryField).controller!.text, isEmpty);
      expect(find.byTooltip('Clear search'), findsNothing);
      expect(tester.takeException(), isNull);
      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('Trip rename dialog submits, cancels and can be opened again', (
    tester,
  ) async {
    final textScale = ValueNotifier<double>(1);
    addTearDown(textScale.dispose);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db
        .into(db.trips)
        .insert(
          TripsCompanion.insert(
            id: 'trip-dialog',
            title: 'Original title',
            createdAt: DateTime(2026, 7, 26).millisecondsSinceEpoch,
          ),
        );

    await tester.pumpWidget(
      _app(
        db: db,
        home: const TripDetailScreen(tripId: 'trip-dialog'),
        textScale: textScale,
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Edit'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Renamed trip');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Renamed trip'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Renamed trip'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Trip detail adds an existing memory and persists membership', (
    tester,
  ) async {
    const performanceChannel = MethodChannel('memory_map/performance');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(performanceChannel, (_) async => true);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(performanceChannel, null),
    );
    final textScale = ValueNotifier<double>(1);
    addTearDown(textScale.dispose);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db
        .into(db.trips)
        .insert(
          TripsCompanion.insert(
            id: 'trip-add-memory',
            title: 'Summer route',
            createdAt: DateTime(2026, 8, 20).millisecondsSinceEpoch,
          ),
        );
    await db
        .into(db.memoryEntries)
        .insert(
          MemoryEntriesCompanion.insert(
            id: 'available-memory',
            title: const Value('Available memory'),
            entryDateTime: DateTime(2026, 8, 19).millisecondsSinceEpoch,
          ),
        );

    await tester.pumpWidget(
      _app(
        db: db,
        home: const TripDetailScreen(tripId: 'trip-add-memory'),
        textScale: textScale,
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Add memory'),
      280,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Add memory'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a memory'), findsOneWidget);
    expect(find.text('Available memory'), findsOneWidget);
    await tester.tap(find.text('Available memory'));
    MemoryEntry? memory;
    for (var attempt = 0; attempt < 30; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
      memory = await (db.select(
        db.memoryEntries,
      )..where((row) => row.id.equals('available-memory'))).getSingle();
      if (memory.tripId == 'trip-add-memory') break;
    }
    expect(memory?.tripId, 'trip-add-memory');
    final undo = find.text('Undo');
    for (var attempt = 0; attempt < 20 && undo.evaluate().isEmpty; attempt++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.tap(undo);
    for (var attempt = 0; attempt < 30; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
      memory = await (db.select(
        db.memoryEntries,
      )..where((row) => row.id.equals('available-memory'))).getSingle();
      if (memory.tripId == null) break;
    }
    expect(memory?.tripId, isNull);
    await tester.pump(const Duration(seconds: 6));

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'Travel Book text editor dialog cancels and can be opened again',
    (tester) async {
      final textScale = ValueNotifier<double>(1);
      addTearDown(textScale.dispose);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      const spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryStoryOpener,
        blocks: [
          StoryHeaderBlock(title: 'Original field'),
          TextBlock(field: 'title', generatedValue: 'Original field'),
          TextBlock(field: 'brandPrimary', generatedValue: 'TRAVEL ARCHIVE'),
          TextBlock(field: 'brandSecondary', generatedValue: 'TRAVEL BOOK'),
        ],
      );
      final page = TravelBookPage(
        id: 'page-dialog',
        projectId: 'project-dialog',
        pageNumber: 0,
        pageKind: TravelBookPageKind.memory.name,
        templateId: TravelBookTemplateId.memoryStoryOpener.name,
        isManual: false,
        specJson: spec.toJsonString(),
        createdAt: 0,
        updatedAt: 0,
      );
      await db
          .into(db.travelBookProjects)
          .insert(
            TravelBookProjectsCompanion.insert(
              id: page.projectId,
              title: 'Dialog project',
              themeId: TravelBookThemeId.minimal.name,
              localeTag: 'en',
              createdAt: 0,
              updatedAt: 0,
            ),
          );
      await db.into(db.travelBookPages).insert(page.toCompanion(false));

      await tester.pumpWidget(
        _app(
          db: db,
          textScale: textScale,
          home: Scaffold(
            body: TravelBookPageInspectorSheet(
              projectId: page.projectId,
              page: page,
              initialSpec: spec,
              themeId: TravelBookThemeId.minimal,
              localeTag: 'en',
              memories: const [],
              photosByMemory: const {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final previewRatios = tester
          .widgetList<AspectRatio>(find.byType(AspectRatio))
          .map((widget) => widget.aspectRatio);
      expect(previewRatios, contains(closeTo(297 / 210, 0.001)));
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('brandPrimary'), findsNothing);
      expect(find.text('brandSecondary'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Edit'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Edit'), findsOneWidget);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Original field'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Saved override');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final saved = await (db.select(
        db.travelBookPages,
      )..where((row) => row.id.equals(page.id))).getSingle();
      expect(saved.specJson, contains('Saved override'));

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _disposeWidgetTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

Widget _app({
  required AppDatabase db,
  required Widget home,
  PhotoLibraryService? photoLibraryService,
  required ValueListenable<double> textScale,
}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      geoActivationProvider.overrideWith((ref) async {
        final activation = await openVNextTestGeoActivation();
        ref.onDispose(() => activation.worker.close());
        return activation;
      }),
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
      if (photoLibraryService != null)
        photoLibraryServiceProvider.overrideWithValue(photoLibraryService),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      builder: (context, child) => ValueListenableBuilder<double>(
        valueListenable: textScale,
        builder: (context, scale, _) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
      home: home,
    ),
  );
}

class _SingleAssetPhotoLibraryService extends PhotoLibraryService {
  static final AssetPathEntity _album = AssetPathEntity(
    id: 'album-1',
    name: 'Camera',
  );
  static final AssetEntity _asset = AssetEntity(
    id: 'asset-1',
    typeInt: AssetType.image.index,
    width: 400,
    height: 300,
    createDateSecond: 1721996800,
  );

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<PhotoLibraryAccess> accessLevel() async => PhotoLibraryAccess.full;

  @override
  Future<List<AssetPathEntity>> fetchAlbums() async => [_album];

  @override
  Future<int> getAlbumCount(AssetPathEntity album) async => 1;

  @override
  Future<List<AssetEntity>> fetchAssetsPage(
    AssetPathEntity album, {
    int start = 0,
    int size = 120,
  }) async => start == 0 ? [_asset] : const [];

  @override
  Future<List<PhotoMeta>> readMetaBatch(
    List<AssetEntity> assets, {
    void Function(int processed, int total)? onProgress,
  }) async {
    onProgress?.call(1, 1);
    return [
      PhotoMeta(
        assetId: _asset.id,
        takenAt: DateTime(2026, 7, 26, 12).millisecondsSinceEpoch,
      ),
    ];
  }
}
