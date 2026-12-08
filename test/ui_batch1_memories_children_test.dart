import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/providers/dashboard_providers.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/gallery_service.dart';
import 'package:travel_archive/core/services/memory_feed_service.dart';
import 'package:travel_archive/core/widgets/app_state_widgets.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';
import 'package:travel_archive/features/gallery/application/gallery_providers.dart';
import 'package:travel_archive/features/gallery/presentation/gallery_screen.dart';
import 'package:travel_archive/features/gallery/presentation/gallery_viewer_screen.dart';
import 'package:travel_archive/features/home/presentation/memory_feed_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:photo_view/photo_view_gallery.dart';

import 'support/vnext_user_geo_fixture.dart';

void main() {
  testWidgets('memory feed builds the shared explicit empty state', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(_testApp(db: db, home: const MemoryFeedScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No memories yet'), findsOneWidget);
    expect(find.byType(AppStateView), findsOneWidget);
    expect(find.byIcon(Icons.photo_album_outlined), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'memory feed builds sample memories and keeps memory navigation',
    (tester) async {
      await _setViewport(tester, const Size(430, 932));
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedMemory(db, withPhoto: true, withMetadata: false);

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const MemoryFeedScreen()),
          GoRoute(
            path: '/memory/:id',
            builder: (_, state) => Scaffold(
              appBar: AppBar(),
              body: Text('memory route ${state.pathParameters['id']}'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        _testRouterApp(db: db, router: router, themeMode: ThemeMode.dark),
      );
      await tester.pumpAndSettle();

      expect(find.text('City memory'), findsOneWidget);
      expect(find.byType(EditorialCard), findsWidgets);
      await expectLater(
        find.byType(MemoryFeedScreen),
        matchesGoldenFile('goldens/memory_feed_populated_dark_430x932.png'),
      );

      await tester.tap(find.text('City memory'));
      await tester.pumpAndSettle();

      expect(find.text('memory route memory-city'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      final source = find.byKey(
        const ValueKey('memory-feed-source-memory-city'),
      );
      expect(source, findsOneWidget);
      expect(
        find.ancestor(of: source, matching: find.byType(AnimatedContainer)),
        findsNothing,
      );

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('memory feed exposes retry state after an initial load failure', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          memoryFeedServiceProvider.overrideWithValue(
            _ThrowingMemoryFeedService(db),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('en'),
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          home: const MemoryFeedScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await _disposeWidgetTree(tester);
  });

  testWidgets('gallery builds the shared explicit empty state', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      _testApp(db: db, home: const GalleryScreen(), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();

    expect(find.text('No photos yet'), findsOneWidget);
    expect(find.byType(AppStateView), findsOneWidget);
    expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets('gallery refreshes when re-entered after a memory is added', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final router = GoRouter(
      initialLocation: '/gallery',
      routes: [
        GoRoute(path: '/gallery', builder: (_, _) => const GalleryScreen()),
        GoRoute(
          path: '/away',
          builder: (_, _) => const Scaffold(body: Text('Away')),
        ),
      ],
    );

    await tester.pumpWidget(_testRouterApp(db: db, router: router));
    await tester.pumpAndSettle();
    expect(find.text('No photos yet'), findsOneWidget);

    router.go('/away');
    await tester.pumpAndSettle();
    await _seedMemory(db, withPhoto: true);

    router.go('/gallery');
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('gallery-source-photo-city')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('gallery-data')), findsOneWidget);
    expect(find.text('No photos yet'), findsNothing);
    await _disposeWidgetTree(tester);
  });

  testWidgets('gallery preserves mixed photo ratios in justified rows', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedGalleryPhotos(db);
    final visualFixture = File(
      'assets/brand/memory_map_final_logo.png',
    ).absolute.path;
    await (db.update(db.photos)..where(
          (photo) => photo.id.isIn(<String>[
            'photo-newest',
            'photo-middle',
            'photo-city',
          ]),
        ))
        .write(
          PhotosCompanion(
            localPath: Value(visualFixture),
            thumbnailPath: Value(visualFixture),
          ),
        );
    await db.batch((batch) {
      batch.insertAll(db.travelBookPhotoMetrics, [
        TravelBookPhotoMetricsCompanion.insert(
          photoId: 'photo-newest',
          width: 1600,
          height: 900,
          orientation: 'landscape',
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
        TravelBookPhotoMetricsCompanion.insert(
          photoId: 'photo-middle',
          width: 900,
          height: 1600,
          orientation: 'portrait',
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
        TravelBookPhotoMetricsCompanion.insert(
          photoId: 'photo-city',
          width: 1200,
          height: 1200,
          orientation: 'square',
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      ], mode: InsertMode.insertOrReplace);
    });
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _testApp(db: db, home: const GalleryScreen(), themeMode: ThemeMode.dark),
    );
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('gallery-source-photo-newest')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('gallery-data')), findsOneWidget);
    expect(find.byType(AppStateView), findsNothing);
    expect(
      find.byKey(const ValueKey('gallery-source-photo-newest')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('gallery-source-photo-middle')),
      findsOneWidget,
    );
    // File-backed images decode outside the fake animation clock. Precache the
    // exact provider used by the grid so the golden proves rendered photos,
    // not only their justified placeholders.
    await tester.runAsync(
      () => precacheImage(
        FileImage(File(visualFixture)),
        tester.element(find.byType(GalleryScreen)),
      ),
    );
    await tester.pumpAndSettle();

    final landscape = tester.getSize(
      find.byKey(const ValueKey('gallery-source-photo-newest')),
    );
    final portrait = tester.getSize(
      find.byKey(const ValueKey('gallery-source-photo-middle')),
    );
    expect(landscape.height, closeTo(portrait.height, 0.01));
    expect(landscape.width, greaterThan(landscape.height));
    expect(portrait.width, lessThan(portrait.height));
    expect(landscape.width, greaterThan(portrait.width * 2));
    await expectLater(
      find.byType(GalleryScreen),
      matchesGoldenFile('goldens/gallery_populated_dark_430x932.png'),
    );

    // Let missing-fixture derivative recovery futures settle before teardown.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await _disposeWidgetTree(tester);
  });

  test('gallery refresh keeps stale photos visible while loading', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedMemory(db, withPhoto: true);

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    final notifier = container.read(galleryPaginationProvider.notifier);

    await Future<void>.delayed(Duration.zero);
    await notifier.refresh();
    expect(container.read(galleryPaginationProvider).photos, hasLength(1));

    final refresh = notifier.refresh(
      filterOverride: const GalleryFilterState(countryId: 'TR'),
    );
    final refreshingState = container.read(galleryPaginationProvider);

    expect(refreshingState.isInitialLoading, isTrue);
    expect(refreshingState.photos.single.photoId, 'photo-city');
    expect(refreshingState.sections.single.photos, hasLength(1));

    await refresh;
    expect(container.read(galleryPaginationProvider).isInitialLoading, isFalse);
  });

  test('gallery viewer link acknowledges only its active source', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(galleryViewerLinkProvider.notifier);

    notifier.open('photo-a');
    notifier.markSourceReady('photo-b');
    expect(
      container.read(galleryViewerLinkProvider).sourceReadyPhotoId,
      isNull,
    );

    notifier.markSourceReady('photo-a');
    expect(
      container.read(galleryViewerLinkProvider).sourceReadyPhotoId,
      'photo-a',
    );

    notifier.select('photo-b');
    expect(
      container.read(galleryViewerLinkProvider).sourceReadyPhotoId,
      isNull,
    );
    notifier.markSourceReady('photo-a');
    expect(
      container.read(galleryViewerLinkProvider).sourceReadyPhotoId,
      isNull,
    );
    notifier.markSourceReady('photo-b');
    expect(
      container.read(galleryViewerLinkProvider).sourceReadyPhotoId,
      'photo-b',
    );
  });

  testWidgets('gallery keeps filter state and opens the viewer route', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedMemory(db, withPhoto: true);

    final router = GoRouter(
      initialLocation: '/gallery',
      routes: [
        GoRoute(path: '/gallery', builder: (_, _) => const GalleryScreen()),
        GoRoute(
          path: '/gallery/view',
          builder: (_, state) => GalleryViewerScreen(
            photoId: state.uri.queryParameters['photoId'] ?? '',
          ),
        ),
      ],
    );

    await tester.pumpWidget(_testRouterApp(db: db, router: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trip'));
    await tester.pumpAndSettle();
    expect(find.text('Summer Trip'), findsOneWidget);

    await tester.tap(find.text('Summer Trip'));
    await tester.pumpAndSettle();
    expect(find.text('Summer Trip'), findsOneWidget);

    await tester.tap(find.byType(Hero).first);
    await _pumpFrames(tester);

    expect(find.text('1 / 1'), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets(
    'gallery viewer opens selected photo and toggles metadata panel',
    (tester) async {
      await _setViewport(tester, const Size(430, 932));
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedMemory(
        db,
        withPhoto: true,
        withMetadata: false,
        withTitle: false,
        photoPath: File('assets/brand/memory_map_final_logo.png').absolute.path,
      );

      await tester.pumpWidget(
        _testApp(
          db: db,
          home: const GalleryViewerScreen(photoId: 'photo-city'),
          themeMode: ThemeMode.dark,
        ),
      );
      await _pumpFrames(tester);

      expect(find.text('1 / 1'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.byTooltip('Photo info'), findsOneWidget);

      await tester.tap(find.byTooltip('Photo info'));
      await _pumpFrames(tester);

      expect(find.text('Memory'), findsWidgets);
      await expectLater(
        find.byType(GalleryViewerScreen),
        matchesGoldenFile('goldens/gallery_viewer_info_dark_430x932.png'),
      );

      await _disposeWidgetTree(tester);
    },
  );

  testWidgets('gallery restores the swiped photo without a return highlight', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedGalleryPhotos(db);

    final router = _galleryRouter();
    await tester.pumpWidget(_testRouterApp(db: db, router: router));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel(RegExp(r'City memory')), findsNWidgets(3));

    await tester.tap(_heroWithTag('gallery_photo_photo-city'));
    await _pumpUntilFound(tester, find.byType(PhotoViewGallery));

    final viewer = tester.widget<PhotoViewGallery>(
      find.byType(PhotoViewGallery),
    );
    expect(viewer.pageController?.initialPage, 2);
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.drag(find.byType(PhotoViewGallery), const Offset(420, 0));
    await _pumpFrames(tester, count: 5);
    expect(find.text('2 / 3'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(GalleryViewerScreen)),
    );
    await _pumpUntil(
      tester,
      () =>
          container.read(galleryViewerLinkProvider).sourceReadyPhotoId ==
          'photo-middle',
    );

    await tester.tap(find.byTooltip('Back'));
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('gallery-source-photo-middle')),
    );

    final source = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('gallery-source-photo-middle')),
    );
    final decoration = source.decoration! as BoxDecoration;
    final border = decoration.border! as Border;
    expect(border.top.width, 1);

    semantics.dispose();
    await _disposeWidgetTree(tester);
  });

  testWidgets('memory-scoped viewer never pages into the global gallery', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedGalleryPhotos(db);

    await tester.pumpWidget(
      _testApp(
        db: db,
        home: const GalleryViewerScreen(
          photoId: 'photo-newest',
          scopedPhotoIds: <String>['photo-middle', 'photo-newest'],
        ),
      ),
    );
    await _pumpUntilFound(tester, find.byType(PhotoViewGallery));

    expect(find.text('2 / 2'), findsOneWidget);
    await tester.drag(find.byType(PhotoViewGallery), const Offset(420, 0));
    await _pumpFrames(tester, count: 5);
    expect(find.text('1 / 2'), findsOneWidget);
    tester.view.physicalSize = const Size(832, 384);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpFrames(tester, count: 8);
    await tester.tap(find.byIcon(Icons.info_outline_rounded));
    await _pumpFrames(tester, count: 8);
    expect(tester.getSize(find.byType(PhotoViewGallery)).width, lessThan(500));
    expect(find.byTooltip('Close').hitTestable(), findsOneWidget);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpFrames(tester, count: 8);
    expect(find.byTooltip('Close').hitTestable(), findsOneWidget);

    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Close'));
    await _pumpFrames(tester, count: 8);
    expect(find.text('1 / 2'), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets('gallery viewer opens the in-app city map focused on its POI', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedMemory(db, withPhoto: true);

    final router = GoRouter(
      initialLocation: '/gallery/view?photoId=photo-city',
      routes: [
        GoRoute(
          path: '/gallery/view',
          builder: (_, state) => GalleryViewerScreen(
            photoId: state.uri.queryParameters['photoId'] ?? '',
          ),
        ),
        GoRoute(
          path: '/country/:countryId/destination/:destinationId/map',
          builder: (_, state) => Scaffold(
            body: Text(
              'in-app-map '
              '${state.pathParameters['countryId']}/'
              '${state.pathParameters['destinationId']} '
              '${state.uri.queryParameters['poiId']}',
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(_testRouterApp(db: db, router: router));
    await _pumpUntilFound(tester, find.byType(PhotoViewGallery));
    await tester.tap(find.byTooltip('Photo info'));
    await _pumpFrames(tester);
    await tester.tap(find.text('Open in maps'));
    await tester.pumpAndSettle();

    expect(find.text('in-app-map TR/city-1 poi-city'), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets('viewer waits for the grid source acknowledgement before pop', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedGalleryPhotos(db);
    final observer = _PopObserver();

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        router: _galleryRouter(observers: [observer]),
        sourceReadyDelay: const Duration(milliseconds: 140),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(_heroWithTag('gallery_photo_photo-newest'));
    await _pumpUntilFound(tester, find.byType(PhotoViewGallery));
    await _pumpFrames(tester, count: 5);
    final viewer = tester.widget<PhotoViewGallery>(
      find.byType(PhotoViewGallery),
    );
    viewer.pageController!.jumpToPage(1);
    await tester.pump();
    expect(find.text('2 / 3'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(GalleryViewerScreen)),
    );

    await tester.tap(
      find.descendant(
        of: find.byType(GalleryViewerScreen),
        matching: find.byTooltip('Back'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 80));
    expect(observer.popCount, 0);

    await _pumpUntil(
      tester,
      () =>
          container.read(galleryViewerLinkProvider).sourceReadyPhotoId ==
          'photo-middle',
    );
    await tester.pump();
    expect(observer.popCount, 1);

    await _disposeWidgetTree(tester);
  });

  testWidgets('system back closes viewer info before native route pop', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedGalleryPhotos(db);

    await tester.pumpWidget(_testRouterApp(db: db, router: _galleryRouter()));
    await tester.pumpAndSettle();
    await tester.tap(_heroWithTag('gallery_photo_photo-newest'));
    await _pumpUntilFound(tester, find.byType(PhotoViewGallery));
    await _pumpFrames(tester, count: 5);

    await tester.tap(find.byTooltip('Photo info'));
    await tester.pump();
    expect(find.byIcon(Icons.info_rounded), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(GalleryViewerScreen), findsOneWidget);
    expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(GalleryViewerScreen), findsNothing);
    expect(find.byType(GalleryScreen), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets('system back waits for the current grid source before pop', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedGalleryPhotos(db);
    final observer = _PopObserver();

    await tester.pumpWidget(
      _testRouterApp(
        db: db,
        router: _galleryRouter(observers: [observer]),
        sourceReadyDelay: const Duration(milliseconds: 500),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(_heroWithTag('gallery_photo_photo-newest'));
    await _pumpUntilFound(tester, find.byType(PhotoViewGallery));

    final viewer = tester.widget<PhotoViewGallery>(
      find.byType(PhotoViewGallery),
    );
    viewer.pageController!.jumpToPage(1);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 80));
    expect(observer.popCount, 0);

    await _pumpUntil(tester, () => observer.popCount == 1);
    await _disposeWidgetTree(tester);
  });

  testWidgets('viewer source acknowledgement wait has a bounded fallback', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedGalleryPhotos(db);
    final observer = _PopObserver();
    final router = GoRouter(
      initialLocation: '/',
      observers: [observer],
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open-deep-linked-viewer'),
                onPressed: () =>
                    context.push('/gallery/view?photoId=photo-newest'),
                child: const Text('Open viewer'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/gallery/view',
          builder: (_, state) => GalleryViewerScreen(
            photoId: state.uri.queryParameters['photoId'] ?? '',
            coordinatesSourceRestore: true,
          ),
        ),
      ],
    );

    await tester.pumpWidget(_testRouterApp(db: db, router: router));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-deep-linked-viewer')));
    await _pumpUntilFound(tester, find.byType(PhotoViewGallery));
    await _pumpFrames(tester, count: 5);

    await tester.tap(
      find.descendant(
        of: find.byType(GalleryViewerScreen),
        matching: find.byTooltip('Back'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(observer.popCount, 0);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(observer.popCount, 1);

    await _disposeWidgetTree(tester);
  });

  testWidgets('gallery viewer supports progress driven downward dismissal', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedGalleryPhotos(db);

    await tester.pumpWidget(_testRouterApp(db: db, router: _galleryRouter()));
    await tester.pumpAndSettle();

    await tester.tap(_heroWithTag('gallery_photo_photo-newest'));
    await _pumpUntilFound(tester, find.byType(PhotoViewGallery));
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(PhotoViewGallery)),
    );
    await drag.moveBy(const Offset(0, 160));
    await tester.pump();

    final dismissSurface = tester.widget<Transform>(
      find.byKey(const ValueKey('gallery-dismiss-surface')),
    );
    expect(dismissSurface.transform.getTranslation().y, greaterThan(0));

    await drag.moveBy(const Offset(0, 260));
    await drag.up();
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('gallery-source-photo-newest')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PhotoViewGallery), findsNothing);
    expect(find.byType(GalleryScreen), findsOneWidget);

    await _disposeWidgetTree(tester);
  });

  testWidgets('reduce motion disables travel based viewer dismissal', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedGalleryPhotos(db);

    await tester.pumpWidget(
      _testRouterApp(db: db, router: _galleryRouter(), reduceMotion: true),
    );
    await tester.pumpAndSettle();

    await tester.tap(_heroWithTag('gallery_photo_photo-newest'));
    await _pumpUntilFound(tester, find.byType(PhotoViewGallery));
    await tester.drag(find.byType(PhotoViewGallery), const Offset(0, 420));
    await _pumpFrames(tester, count: 4);

    expect(find.byType(PhotoViewGallery), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);

    await _disposeWidgetTree(tester);
  });
}

GoRouter _galleryRouter({List<NavigatorObserver> observers = const []}) {
  return GoRouter(
    initialLocation: '/gallery',
    observers: observers,
    routes: [
      GoRoute(path: '/gallery', builder: (_, _) => const GalleryScreen()),
      GoRoute(
        path: '/gallery/view',
        builder: (_, state) => GalleryViewerScreen(
          photoId: state.uri.queryParameters['photoId'] ?? '',
          coordinatesSourceRestore:
              state.uri.queryParameters['sourceRestore'] == 'gallery',
        ),
      ),
    ],
  );
}

Finder _heroWithTag(String tag) {
  return find.byWidgetPredicate(
    (widget) => widget is Hero && widget.tag == tag,
  );
}

Future<void> _disposeWidgetTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 8}) async {
  for (var i = 0; i < count; i += 1) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxFrames = 20,
}) async {
  for (var i = 0; i < maxFrames && finder.evaluate().isEmpty; i += 1) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(finder, findsWidgets);
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  int maxFrames = 20,
}) async {
  for (var i = 0; i < maxFrames && !condition(); i += 1) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(condition(), isTrue);
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _testApp({
  required AppDatabase db,
  required Widget home,
  ThemeMode themeMode = ThemeMode.light,
}) {
  return ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      home: home,
    ),
  );
}

Widget _testRouterApp({
  required AppDatabase db,
  required GoRouter router,
  bool reduceMotion = false,
  Duration? sourceReadyDelay,
  ThemeMode themeMode = ThemeMode.light,
}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      if (sourceReadyDelay != null)
        galleryViewerLinkProvider.overrideWith(
          () => _DelayedGalleryViewerLinkNotifier(sourceReadyDelay),
        ),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: const Locale('en'),
      localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(disableAnimations: reduceMotion),
          child: child!,
        );
      },
    ),
  );
}

class _DelayedGalleryViewerLinkNotifier extends GalleryViewerLinkNotifier {
  final Duration delay;
  final Set<Timer> _timers = <Timer>{};

  _DelayedGalleryViewerLinkNotifier(this.delay);

  @override
  GalleryViewerLinkState build() {
    final initialState = super.build();
    ref.onDispose(() {
      for (final timer in _timers) {
        timer.cancel();
      }
      _timers.clear();
    });
    return initialState;
  }

  @override
  void markSourceReady(String photoId) {
    late final Timer timer;
    timer = Timer(delay, () {
      _timers.remove(timer);
      super.markSourceReady(photoId);
    });
    _timers.add(timer);
  }
}

class _PopObserver extends NavigatorObserver {
  int popCount = 0;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    popCount += 1;
    super.didPop(route, previousRoute);
  }
}

class _ThrowingMemoryFeedService extends MemoryFeedService {
  _ThrowingMemoryFeedService(super.db);

  @override
  Future<MemoryFeedPage> getMemoryFeedPage({
    String? countryId,
    String? travelPlaceId,
    String? poiId,
    String? categoryKey,
    String? tripId,
    bool triplessOnly = false,
    int limit = 20,
    MemoryFeedCursor? cursor,
    FeedSortOrder sortOrder = FeedSortOrder.dateDesc,
    DateTime? startDate,
    DateTime? endDateExclusive,
  }) {
    throw StateError('simulated feed failure');
  }

  @override
  Future<List<FeedMemory>> getMemoryFeed({
    String? countryId,
    String? travelPlaceId,
    String? poiId,
    String? categoryKey,
    String? tripId,
    bool triplessOnly = false,
    int limit = 20,
    int offset = 0,
    FeedSortOrder sortOrder = FeedSortOrder.dateDesc,
    DateTime? startDate,
    DateTime? endDateExclusive,
  }) {
    throw StateError('simulated feed failure');
  }
}

Future<void> _seedMemory(
  AppDatabase db, {
  required bool withPhoto,
  bool withMetadata = true,
  bool withTitle = true,
  String? photoPath,
}) async {
  final memoryDate = DateTime(2024, 5, 19, 12).millisecondsSinceEpoch;
  await db
      .into(db.trips)
      .insert(
        TripsCompanion.insert(
          id: 'trip-1',
          title: 'Summer Trip',
          createdAt: memoryDate,
        ),
      );
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-city',
          poiId: withMetadata ? const Value('poi-city') : const Value.absent(),
          tripId: withMetadata ? const Value('trip-1') : const Value.absent(),
          title: withTitle ? const Value('City memory') : const Value(null),
          entryDateTime: memoryDate,
        ),
      );

  if (withMetadata) {
    await seedReferenceMemoryGeoLink(
      db,
      memoryId: 'memory-city',
      referencePoiStableId: 'poi-city',
      destinationStableId: 'city-1',
      countryIso2: 'TR',
      snapshotName: 'Museum',
      lat: 41.01,
      lon: 29.01,
      categoryKey: 'museum',
    );
  }

  if (!withPhoto) return;

  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'photo-city',
          memoryEntryId: 'memory-city',
          localPath:
              photoPath ?? '/test-fixtures/travel-archive/missing-photo.jpg',
          createdAt: memoryDate,
        ),
      );
  await db
      .into(db.travelBookPhotoMetrics)
      .insertOnConflictUpdate(
        TravelBookPhotoMetricsCompanion.insert(
          photoId: 'photo-city',
          width: 1200,
          height: 1200,
          orientation: 'square',
          updatedAt: memoryDate,
        ),
      );
}

Future<void> _seedGalleryPhotos(AppDatabase db) async {
  await _seedMemory(db, withPhoto: true);
  final baseTime = DateTime(2024, 5, 19, 12).millisecondsSinceEpoch;

  await db.batch((batch) {
    batch.insert(
      db.photos,
      PhotosCompanion.insert(
        id: 'photo-middle',
        memoryEntryId: 'memory-city',
        localPath: '/test-fixtures/travel-archive/missing-middle.jpg',
        createdAt: baseTime + 1,
      ),
    );
    batch.insert(
      db.travelBookPhotoMetrics,
      TravelBookPhotoMetricsCompanion.insert(
        photoId: 'photo-middle',
        width: 1200,
        height: 1200,
        orientation: 'square',
        updatedAt: baseTime + 1,
      ),
    );
    batch.insert(
      db.photos,
      PhotosCompanion.insert(
        id: 'photo-newest',
        memoryEntryId: 'memory-city',
        localPath: '/test-fixtures/travel-archive/missing-newest.jpg',
        createdAt: baseTime + 2,
      ),
    );
    batch.insert(
      db.travelBookPhotoMetrics,
      TravelBookPhotoMetricsCompanion.insert(
        photoId: 'photo-newest',
        width: 1200,
        height: 1200,
        orientation: 'square',
        updatedAt: baseTime + 2,
      ),
    );
  });
}
