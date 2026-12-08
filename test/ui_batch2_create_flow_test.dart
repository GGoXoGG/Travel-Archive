import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/app/providers/location_providers.dart';
import 'package:travel_archive/app/providers/operations_providers.dart';
import 'package:travel_archive/app/providers/search_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/photo_library_service.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';
import 'package:travel_archive/core/widgets/app_search_field.dart';
import 'package:travel_archive/features/home/presentation/quick_add_memory_screen.dart';
import 'package:travel_archive/features/import/presentation/import_memories_screen.dart';
import 'package:travel_archive/features/memory/presentation/add_memory_screen.dart';
import 'package:travel_archive/features/memory/presentation/create_flow_ui.dart';
import 'package:travel_archive/features/memory/presentation/create_memory_sheet.dart';
import 'package:travel_archive/features/memory/presentation/memory_detail_screen.dart';
import 'package:travel_archive/features/memory/presentation/photo_viewer_screen.dart';
import 'package:travel_archive/features/search/domain/search_suggestion_engine.dart';
import 'package:travel_archive/features/search/presentation/search_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:photo_manager/photo_manager.dart';
import 'support/vnext_geo_package_fixture.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  testWidgets(
    'import shows modern permission state when media access is denied',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        _testApp(
          db: db,
          photoLibraryService: _FakePhotoLibraryService(
            permissionGranted: false,
          ),
          home: const ImportMemoriesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final copy = MemoryMapLocalizations.of(
        tester.element(find.byType(ImportMemoriesScreen)),
      );
      expect(find.text(copy.importPermissionTitle), findsOneWidget);
      expect(find.text(copy.commonContinue), findsOneWidget);
      expect(find.byType(CreateFlowStateCard), findsOneWidget);
      expect(find.byType(EditorialPrimaryButton), findsOneWidget);

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('import shows modern no-media state without crashing', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      _testApp(
        db: db,
        photoLibraryService: _FakePhotoLibraryService(permissionGranted: true),
        home: const ImportMemoriesScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No photos found in this album.'), findsOneWidget);
    expect(find.byType(CreateFlowStateCard), findsWidgets);
    expect(find.byType(EditorialPrimaryButton), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'limited photo access prioritizes selection and offers settings',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final photoLibrary = _FakePhotoLibraryService(
        permissionGranted: true,
        access: PhotoLibraryAccess.limited,
      );

      await tester.pumpWidget(
        _testApp(
          db: db,
          photoLibraryService: photoLibrary,
          home: const ImportMemoriesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final settingsButton = find.widgetWithText(
        OutlinedButton,
        'Photo access settings',
      );
      expect(settingsButton, findsOneWidget);
      await tester.ensureVisible(settingsButton);
      await tester.tap(settingsButton);
      await tester.pumpAndSettle();
      expect(photoLibrary.openFullAccessSettingsRequested, isTrue);

      final manageButton = find.widgetWithText(
        FilledButton,
        'Manage photo selection',
      );
      expect(manageButton, findsOneWidget);
      await tester.ensureVisible(manageButton);
      await tester.tap(manageButton);
      await tester.pumpAndSettle();
      expect(photoLibrary.manageLimitedAccessRequested, isTrue);

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('import picker preserves landscape and portrait proportions', (
    tester,
  ) async {
    const photoChannel = MethodChannel('com.fluttercandies/photo_manager');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(photoChannel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(photoChannel, null));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      _testApp(
        db: db,
        photoLibraryService: _MixedOrientationPhotoLibraryService(),
        home: const ImportMemoriesScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final landscape = find.byKey(
      const ValueKey('import-asset:asset-landscape'),
    );
    final portrait = find.byKey(const ValueKey('import-asset:asset-portrait'));
    expect(landscape, findsOneWidget);
    expect(portrait, findsOneWidget);
    final landscapeSize = tester.getSize(landscape);
    final portraitSize = tester.getSize(portrait);
    expect(landscapeSize.height, closeTo(portraitSize.height, 0.01));
    expect(landscapeSize.width, greaterThan(landscapeSize.height));
    expect(portraitSize.width, lessThan(portraitSize.height));

    await _disposeWidgetTree(tester);
  });

  testWidgets('import selection keeps the create header geometry stable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const photoChannel = MethodChannel('com.fluttercandies/photo_manager');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(photoChannel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(photoChannel, null));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      _testApp(
        db: db,
        photoLibraryService: _MixedOrientationPhotoLibraryService(),
        home: const ImportMemoriesScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final copy = MemoryMapLocalizations.of(
      tester.element(find.byType(ImportMemoriesScreen)),
    );
    final title = find.text(copy.importTitle);
    final clearSelection = find.byTooltip(copy.importClear).hitTestable();
    final initialRect = tester.getRect(title);
    expect(find.text(copy.importChoosePhotosSubtitle), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('import-asset:asset-landscape')),
    );
    await tester.pumpAndSettle();

    expect(tester.getRect(title), initialRect);
    expect(clearSelection, findsOneWidget);

    await expectLater(
      find.byType(ImportMemoriesScreen),
      matchesGoldenFile('goldens/import_selection_430x932.png'),
    );

    await tester.tap(clearSelection);
    await tester.pumpAndSettle();

    expect(tester.getRect(title), initialRect);
    expect(clearSelection, findsNothing);

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'import selection stays usable across phone tablet dark and 200 percent text',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const cases = <({Size size, ThemeMode mode, double scale})>[
        (size: Size(360, 800), mode: ThemeMode.light, scale: 1),
        (size: Size(430, 932), mode: ThemeMode.dark, scale: 1),
        (size: Size(800, 1280), mode: ThemeMode.light, scale: 2),
      ];

      for (final testCase in cases) {
        await tester.binding.setSurfaceSize(testCase.size);
        await tester.pumpWidget(
          _testApp(
            db: db,
            photoLibraryService: _FakePhotoLibraryService(
              permissionGranted: true,
            ),
            themeMode: testCase.mode,
            textScale: testCase.scale,
            home: const ImportMemoriesScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Choose your photos'), findsWidgets);
        expect(find.text('No photos found in this album.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets(
    'search builds premium initial state and clearable search field',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final router = GoRouter(
        initialLocation: '/',
        routes: [GoRoute(path: '/', builder: (_, _) => const SearchScreen())],
      );

      await tester.pumpWidget(_testRouterApp(db: db, router: router));

      final copy = MemoryMapLocalizations.of(
        tester.element(find.byType(SearchScreen)),
      );
      expect(find.text(copy.searchTitle), findsNothing);
      expect(
        find.byKey(const ValueKey('search-compact-header')),
        findsOneWidget,
      );
      final initialBackButtonTopLeft = tester.getTopLeft(
        find.byIcon(Icons.arrow_back_rounded),
      );

      await tester.pumpAndSettle();

      expect(find.text(copy.searchQuickSearch), findsWidgets);
      expect(find.text(copy.searchDiscoveryTip), findsNothing);
      expect(find.byIcon(Icons.lightbulb_outline), findsNothing);
      expect(find.byType(AppSearchField), findsOneWidget);
      expect(find.text('Istanbul'), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration?.hintText, copy.searchHint);
      expect(field.decoration?.labelText, isNull);

      await tester.enterText(find.byType(TextField), 'Museum');
      await tester.pump();

      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
        isTrue,
      );
      expect(
        find.byKey(const ValueKey('search-compact-header')),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.byIcon(Icons.arrow_back_rounded)),
        initialBackButtonTopLeft,
      );
      expect(
        find.text('Search countries, cities, and places worth remembering.'),
        findsNothing,
      );

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('add memory create mode renders modern sections and save CTA', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
    addTearDown(geo.close);

    await tester.pumpWidget(
      _testApp(
        db: db,
        home: const AddMemoryScreen(poiId: 'poi-1'),
        geo: geo,
      ),
    );
    await _pumpUntil(tester, find.text('Hagia Sophia'));

    expect(find.text('Add Memory'), findsWidgets);
    expect(find.text('Hagia Sophia'), findsOneWidget);
    expect(find.byType(CreateFlowSectionCard), findsWidgets);
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('Story'), findsOneWidget);
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Title (optional)'), findsNothing);
    expect(find.text('Change'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    final saveButton = tester.widget<EditorialPrimaryButton>(
      find.widgetWithText(EditorialPrimaryButton, 'Save'),
    );
    expect(saveButton.onPressed, isNotNull);

    await tester.ensureVisible(find.text('Details'));
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('Change'), findsNWidgets(2));

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'add memory edit mode loads existing memory without optional data',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedMemory(db, withPoi: false);

      await tester.pumpWidget(
        _testApp(
          db: db,
          home: const AddMemoryScreen.edit(memoryId: 'memory-1'),
        ),
      );
      await _pumpUntil(tester, find.text('Loose note'));

      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Loose note'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('edit memory stages existing photo removal and supports undo', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedMemory(db, withPoi: false);
    final root = Directory(
      '${Directory.systemTemp.path}/memory_edit_photo_${DateTime.now().microsecondsSinceEpoch}',
    )..createSync();
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    final original = File('${root.path}/portrait.png');
    File('assets/brand/memory_map_final_logo.png').copySync(original.path);
    await db
        .into(db.photos)
        .insert(
          PhotosCompanion.insert(
            id: 'existing-photo',
            memoryEntryId: 'memory-1',
            localPath: original.path,
            createdAt: 1,
          ),
        );

    await tester.pumpWidget(
      _testApp(
        db: db,
        home: const AddMemoryScreen.edit(memoryId: 'memory-1'),
      ),
    );

    final photo = find.byKey(
      const ValueKey('existing-memory-photo-existing-photo'),
    );
    for (var attempt = 0; attempt < 20 && photo.evaluate().isEmpty; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(photo, findsOneWidget);
    await tester.tap(find.byTooltip('Remove').first);
    await tester.pump();

    expect(photo, findsNothing);
    expect(
      find.text('This photo will be removed when you save.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(photo, findsOneWidget);
    await tester.pump(const Duration(seconds: 6));

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'memory detail renders modern missing-metadata memory and edit action',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedMemory(db, withPoi: false);

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const MemoryDetailScreen(memoryId: 'memory-1'),
          ),
          GoRoute(
            path: '/memory/:id/edit',
            builder: (_, _) => const Scaffold(body: Text('edit route')),
          ),
        ],
      );

      await tester.pumpWidget(_testRouterApp(db: db, router: router));
      final title = find.text('Loose memory');
      for (
        var attempt = 0;
        attempt < 20 && title.evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(title, findsOneWidget);
      expect(find.text('Loose note'), findsOneWidget);
      expect(find.byType(EditorialCard), findsWidgets);
      expect(find.byTooltip('Edit'), findsOneWidget);

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets(
    'memory detail prioritizes the linked place over obsolete link actions',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedMemory(db, withPoi: true, rating: 4);
      final geo = (await tester.runAsync(() => openVNextTestGeoHarness(db)))!;
      addTearDown(geo.close);

      await tester.pumpWidget(
        _testApp(
          db: db,
          home: const MemoryDetailScreen(memoryId: 'memory-1'),
          geo: geo,
        ),
      );
      await _pumpUntil(tester, find.text('Hagia Sophia'));

      expect(find.text('Hagia Sophia'), findsOneWidget);
      expect(find.text('Loose memory'), findsOneWidget);
      expect(find.text('Istanbul, Turkey'), findsOneWidget);
      final memoryTitle = tester.widget<Text>(
        find.byKey(const Key('memory-detail-memory-title')),
      );
      final poiTitle = tester.widget<Text>(
        find.byKey(const Key('memory-detail-poi-title')),
      );
      expect(memoryTitle.data, 'Loose memory');
      expect(poiTitle.data, 'Hagia Sophia');
      expect(
        memoryTitle.style!.fontSize!,
        greaterThan(poiTitle.style!.fontSize!),
      );
      final copy = MemoryMapLocalizations.of(
        tester.element(find.byType(MemoryDetailScreen)),
      );
      expect(find.text(copy.memoryDetailRating), findsOneWidget);
      expect(find.text('Notes'), findsOneWidget);
      expect(find.text('Selected location'), findsNothing);
      expect(find.text('Open place'), findsNothing);
      expect(find.text('Remove place'), findsNothing);

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets(
    'photo viewer opens selected index and handles broken image path',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        _testApp(
          db: db,
          home: const PhotoViewerScreen(
            initialIndex: 1,
            photos: [
              PhotoViewerItem(id: 'a', localPath: '/missing-a.jpg'),
              PhotoViewerItem(id: 'b', localPath: '/missing-b.jpg'),
            ],
          ),
        ),
      );
      await tester.pump();

      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('photo viewer preserves attribution for sourced media', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      _testApp(
        db: db,
        home: const PhotoViewerScreen(
          initialIndex: 0,
          photos: [
            PhotoViewerItem(
              id: 'commons-example',
              localPath: '/missing-commons.jpg',
              attribution: PhotoViewerAttribution(
                title: 'File:Example.jpg',
                sourceLabel: 'Wikimedia Commons',
                sourcePageUrl:
                    'https://commons.wikimedia.org/wiki/File:Example.jpg',
                author: 'Example photographer',
                licenseName: 'CC BY-SA 4.0',
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.info_outline_rounded));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Photo information'), findsOneWidget);
    expect(find.text('File'), findsOneWidget);
    expect(find.text('Example.jpg'), findsOneWidget);
    expect(find.text('File:Example.jpg'), findsNothing);
    expect(find.text('Source'), findsOneWidget);
    expect(find.text('Example photographer'), findsOneWidget);
    expect(find.text('CC BY-SA 4.0'), findsOneWidget);
    expect(find.text('View on Wikimedia Commons'), findsOneWidget);
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(
      tester.getSize(sheet).width,
      MediaQuery.sizeOf(tester.element(sheet)).width,
    );

    await _disposeWidgetTree(tester);
  });

  testWidgets('quick add renders compact modern create surface', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      _testApp(
        db: db,
        home: const QuickAddMemoryScreen(
          poiId: 'poi-1',
          poiName: 'Museum',
          placeName: 'Istanbul',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add Memory'), findsOneWidget);
    expect(find.text('Museum'), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-memory-context')), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-memory-composer')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('quick-memory-capture-dock')),
      findsOneWidget,
    );
    expect(find.text('Quick rating'), findsNothing);
    expect(find.text('Add details'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('quick-memory-content-required')),
      findsNothing,
    );

    var saveButton = tester.widget<EditorialPrimaryButton>(
      find.byKey(const ValueKey('quick-memory-save')),
    );
    expect(saveButton.onPressed, isNotNull);

    await tester.enterText(find.byType(TextField), 'A small memory');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      find.byKey(const ValueKey('quick-memory-content-required')),
      findsNothing,
    );
    saveButton = tester.widget<EditorialPrimaryButton>(
      find.byKey(const ValueKey('quick-memory-save')),
    );
    expect(saveButton.onPressed, isNotNull);

    await _disposeWidgetTree(tester);
  });

  testWidgets('create sheet returns exactly photos and place actions', (
    tester,
  ) async {
    final selections = <CreateMemoryAction>[];

    await tester.pumpWidget(
      _plainApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Column(
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      final action = await showCreateMemorySheet(context);
                      if (action != null) selections.add(action);
                    },
                    child: const Text('open'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create from photos'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Search'), findsNothing);
    expect(find.text('Nearby'), findsNothing);
    expect(find.text('Explore'), findsNothing);
    await tester.tap(find.text('Add memory'));
    await tester.pumpAndSettle();

    expect(selections, [CreateMemoryAction.photos, CreateMemoryAction.manual]);

    await _disposeWidgetTree(tester);
  });

  testWidgets('memory edit with media visual baseline', (tester) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedMemory(db, withPoi: false);
    final root = Directory(
      '${Directory.systemTemp.path}/memory_edit_golden_${DateTime.now().microsecondsSinceEpoch}',
    )..createSync();
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    final photo = File('${root.path}/memory-map.png');
    File('assets/travel_book/flags/tr.png').copySync(photo.path);
    await db
        .into(db.photos)
        .insert(
          PhotosCompanion.insert(
            id: 'golden-photo',
            memoryEntryId: 'memory-1',
            localPath: photo.path,
            createdAt: 1,
          ),
        );

    await tester.pumpWidget(
      _testApp(
        db: db,
        themeMode: ThemeMode.dark,
        home: const AddMemoryScreen.edit(memoryId: 'memory-1'),
      ),
    );
    await _pumpUntil(
      tester,
      find.byKey(const ValueKey('existing-memory-photo-golden-photo')),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(
      find.byType(AddMemoryScreen),
      matchesGoldenFile('goldens/memory_edit_with_photo_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('photo viewer chrome and loading visual baseline', (
    tester,
  ) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final root = Directory(
      '${Directory.systemTemp.path}/photo_viewer_golden_${DateTime.now().microsecondsSinceEpoch}',
    )..createSync();
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    final photo = File('${root.path}/memory-map.png');
    File('assets/brand/memory_map_final_logo.png').copySync(photo.path);
    await tester.pumpWidget(
      _testApp(
        db: db,
        themeMode: ThemeMode.dark,
        home: PhotoViewerScreen(
          initialIndex: 0,
          photos: [
            PhotoViewerItem(id: 'brand-reference', localPath: photo.path),
          ],
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    for (var frame = 0; frame < 8; frame += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await expectLater(
      find.byType(PhotoViewerScreen),
      matchesGoldenFile('goldens/photo_viewer_loading_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('quick add memory visual baseline', (tester) async {
    await _setViewport(tester, const Size(430, 932));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      _testApp(
        db: db,
        themeMode: ThemeMode.dark,
        home: QuickAddMemoryScreen(
          poiId: 'poi-1',
          poiName: 'Museum',
          placeName: 'Istanbul',
          // The localized date affects the height of the context card.
          initialDate: DateTime(2026, 11, 24),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(QuickAddMemoryScreen),
      matchesGoldenFile('goldens/quick_add_memory_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });

  testWidgets('create memory choice sheet visual baseline', (tester) async {
    await _setViewport(tester, const Size(430, 932));
    await tester.pumpWidget(
      _plainApp(
        themeMode: ThemeMode.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showCreateMemorySheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(Overlay).first,
      matchesGoldenFile('goldens/create_memory_sheet_dark_430x932.png'),
    );
    await _disposeWidgetTree(tester);
  });
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  int maxPumps = 24,
}) async {
  for (var index = 0; index < maxPumps; index += 1) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _disposeWidgetTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

Widget _testApp({
  required AppDatabase db,
  required Widget home,
  PhotoLibraryService? photoLibraryService,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1,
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
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
      if (photoLibraryService != null)
        photoLibraryServiceProvider.overrideWithValue(photoLibraryService),
    ],
    child: _plainApp(home: home, themeMode: themeMode, textScale: textScale),
  );
}

Widget _testRouterApp({required AppDatabase db, required GoRouter router}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      searchQuickSuggestionsProvider.overrideWith(
        (_, _) => const [
          SearchSuggestion(
            query: 'Istanbul',
            source: SearchSuggestionSource.popular,
          ),
        ],
      ),
      geoActivationProvider.overrideWith((ref) async {
        final activation = await openVNextTestGeoActivation();
        ref.onDispose(() => activation.worker.close());
        return activation;
      }),
      connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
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
  );
}

Widget _plainApp({
  required Widget home,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: themeMode,
    locale: const Locale('en'),
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child ?? const SizedBox.shrink(),
    ),
    home: home,
  );
}

Future<void> _seedMemory(
  AppDatabase db, {
  required bool withPoi,
  int? rating,
}) async {
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-1',
          poiId: withPoi ? const Value('poi-1') : const Value.absent(),
          title: const Value('Loose memory'),
          note: const Value('Loose note'),
          rating: rating == null ? const Value.absent() : Value(rating),
          entryDateTime: DateTime(2024, 6, 1, 12).millisecondsSinceEpoch,
        ),
      );
  if (withPoi) {
    await seedReferenceMemoryGeoLink(
      db,
      memoryId: 'memory-1',
      referencePoiStableId: 'poi-1',
      destinationStableId: 'istanbul',
      countryIso2: 'TR',
      snapshotName: 'Museum',
      lat: 41.0086,
      lon: 28.9802,
      categoryKey: 'museum',
    );
  }
}

class _FakePhotoLibraryService extends PhotoLibraryService {
  final bool permissionGranted;
  final PhotoLibraryAccess? access;
  bool manageLimitedAccessRequested = false;
  bool openFullAccessSettingsRequested = false;

  _FakePhotoLibraryService({required this.permissionGranted, this.access});

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<PhotoLibraryAccess> accessLevel() async =>
      access ??
      (permissionGranted ? PhotoLibraryAccess.full : PhotoLibraryAccess.denied);

  @override
  Future<void> manageLimitedAccess() async {
    manageLimitedAccessRequested = true;
  }

  @override
  Future<void> openFullAccessSettings() async {
    openFullAccessSettingsRequested = true;
  }

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<List<AssetPathEntity>> fetchAlbums() async => const [];
}

class _MixedOrientationPhotoLibraryService extends PhotoLibraryService {
  static final AssetPathEntity _album = AssetPathEntity(
    id: 'mixed-album',
    name: 'Recent',
  );
  static final List<AssetEntity> _assets = [
    AssetEntity(
      id: 'asset-landscape',
      typeInt: AssetType.image.index,
      width: 1600,
      height: 900,
      createDateSecond: 1,
    ),
    AssetEntity(
      id: 'asset-portrait',
      typeInt: AssetType.image.index,
      width: 900,
      height: 1600,
      createDateSecond: 2,
    ),
  ];

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<PhotoLibraryAccess> accessLevel() async => PhotoLibraryAccess.full;

  @override
  Future<List<AssetPathEntity>> fetchAlbums() async => [_album];

  @override
  Future<int> getAlbumCount(AssetPathEntity album) async => _assets.length;

  @override
  Future<List<AssetEntity>> fetchAssetsPage(
    AssetPathEntity album, {
    int start = 0,
    int size = 120,
  }) async => start == 0 ? _assets : const [];
}
