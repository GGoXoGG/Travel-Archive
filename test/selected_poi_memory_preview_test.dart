import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/map_engine/runtime/map_runtime.dart';
import 'package:travel_archive/core/map_engine/adapter/maplibre_adapter.dart';
import 'package:travel_archive/core/map_engine/native_annotations/app_map_feature.dart';
import 'package:travel_archive/core/map_engine/native_annotations/app_map_feature_geojson_builder.dart';
import 'package:travel_archive/core/performance/performance_file_image.dart';
import 'package:travel_archive/core/map_engine/selection/memory_preview/selected_poi_memory_preview_controller.dart';
import 'package:travel_archive/core/map_engine/selection/memory_preview/selected_poi_memory_preview_models.dart';
import 'package:travel_archive/core/map_engine/selection/memory_preview/selected_poi_memory_preview_positioner.dart';
import 'package:travel_archive/core/map_engine/selection/memory_preview/selected_poi_memory_preview_repository.dart';
import 'package:travel_archive/core/map_engine/selection/memory_preview/selected_poi_memory_preview_widget.dart';
import 'package:travel_archive/features/place_map/domain/poi_display.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_native_annotation_plan.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_metrics_service.dart';

const _lease = MapRuntimeLease(
  ownerGeneration: 1,
  styleGeneration: 2,
  sceneGeneration: 3,
);

SelectedPoiMemoryPreviewData _data({
  String poiId = 'poi-a',
  String photoId = 'photo-a',
  String path = '/tmp/photo.jpg',
  int width = 1600,
  int height = 1000,
  int count = 1,
}) => SelectedPoiMemoryPreviewData(
  poiStableId: poiId,
  poiName: 'Augustus Temple',
  photoCount: count,
  coverPhotoId: photoId,
  memoryId: 'memory-a',
  thumbnailPath: path,
  localPath: path,
  correctedWidth: width,
  correctedHeight: height,
  scopedPhotoIds: List<String>.generate(count, (index) => 'photo-$index'),
);

class _FakeRepository implements SelectedPoiMemoryPreviewRepository {
  _FakeRepository(this.loader);

  final Future<SelectedPoiMemoryPreviewData?> Function(String id) loader;

  @override
  Future<SelectedPoiMemoryPreviewData?> load({
    required String poiStableId,
    required String poiName,
    int mediaRevision = 0,
  }) => loader(poiStableId);
}

class _RevisionRepository implements SelectedPoiMemoryPreviewRepository {
  final Map<int, SelectedPoiMemoryPreviewData?> values;
  final List<int> requestedRevisions = <int>[];

  _RevisionRepository(this.values);

  @override
  Future<SelectedPoiMemoryPreviewData?> load({
    required String poiStableId,
    required String poiName,
    int mediaRevision = 0,
  }) async {
    requestedRevisions.add(mediaRevision);
    return values[mediaRevision];
  }
}

SelectedPoiMemoryPreviewController _controller(
  SelectedPoiMemoryPreviewRepository repository, {
  Future<Offset?> Function(double, double, MapRuntimeLease, double)? project,
  Future<bool> Function(Offset)? requestTopCorrection,
  Future<bool> Function(SelectedPoiMemoryPreviewData, int)? prepareImage,
}) {
  final controller = SelectedPoiMemoryPreviewController(
    repository: repository,
    project: project ?? (_, _, _, _) async => const Offset(200, 330),
    prepareImage: prepareImage ?? (_, _) async => true,
    requestTopCorrection: requestTopCorrection ?? (_) async => false,
  );
  controller.updateEnvironment(
    usableViewport: const Rect.fromLTWH(0, 0, 400, 700),
    devicePixelRatio: 3,
  );
  return controller;
}

void main() {
  group('orientation and geometry', () {
    test('Android native screen pixels normalize across DPR matrix', () {
      for (final dpr in <double>[1, 2, 2.625, 3, 3.75, 4]) {
        final logical =
            MapProjectionCoordinates.nativeScreenPointToFlutterLogical(
              nativePoint: Point<double>(255.5 * dpr, 492.25 * dpr),
              devicePixelRatio: dpr,
              platform: MapProjectionPlatform.android,
            );
        expect(logical.dx, closeTo(255.5, 0.001), reason: 'DPR $dpr x');
        expect(logical.dy, closeTo(492.25, 0.001), reason: 'DPR $dpr y');
      }
    });

    test('field Android DPR 3.75 fixtures match Flutter logical points', () {
      for (final fixture in <(Point<double>, Offset)>[
        (const Point<double>(958.4, 1845.6), const Offset(255.5733, 492.16)),
        (const Point<double>(933.4, 1819.7), const Offset(248.9067, 485.2533)),
      ]) {
        final logical =
            MapProjectionCoordinates.nativeScreenPointToFlutterLogical(
              nativePoint: fixture.$1,
              devicePixelRatio: 3.75,
              platform: MapProjectionPlatform.android,
            );
        expect(logical.dx, closeTo(fixture.$2.dx, 0.01));
        expect(logical.dy, closeTo(fixture.$2.dy, 0.01));
      }
    });

    test('iOS and web projection units are already logical', () {
      for (final platform in <MapProjectionPlatform>[
        MapProjectionPlatform.ios,
        MapProjectionPlatform.web,
      ]) {
        expect(
          MapProjectionCoordinates.nativeScreenPointToFlutterLogical(
            nativePoint: const Point<double>(248.9, 485.25),
            devicePixelRatio: 4,
            platform: platform,
          ),
          const Offset(248.9, 485.25),
        );
      }
    });

    test('complete native-to-overlay chain handles non-zero map origin', () {
      final mapLocal =
          MapProjectionCoordinates.nativeScreenPointToFlutterLogical(
            nativePoint: const Point<double>(750, 1200),
            devicePixelRatio: 3.75,
            platform: MapProjectionPlatform.android,
          );
      final coordinates = MapPreviewCoordinateSpace(
        mapRectInGlobal: const Rect.fromLTWH(12, 90, 384, 700),
        overlayRectInGlobal: const Rect.fromLTWH(0, 0, 420, 832),
      );
      final overlayAnchor = coordinates.mapLocalToOverlayLocal(mapLocal);
      expect(overlayAnchor, const Offset(212, 410));
      final placement = SelectedPoiMemoryPreviewPositioner.position(
        markerAnchor: overlayAnchor,
        cardSize: const Size(128, 84),
        occlusionModel: const MapOverlayOcclusionModel(
          overlayViewport: Rect.fromLTWH(0, 0, 420, 832),
        ),
      );
      expect(placement, isNotNull);
      expect(
        placement!.anchorDistance,
        lessThanOrEqualTo(
          SelectedPoiMemoryPreviewPositioner.maximumAnchorDistance,
        ),
      );
    });

    test('authoritative aspect thresholds and extreme ratios', () {
      final cases = <double, SelectedPoiMemoryPreviewOrientation>{
        0.70: SelectedPoiMemoryPreviewOrientation.portrait,
        0.849: SelectedPoiMemoryPreviewOrientation.portrait,
        0.85: SelectedPoiMemoryPreviewOrientation.square,
        1.00: SelectedPoiMemoryPreviewOrientation.square,
        1.15: SelectedPoiMemoryPreviewOrientation.square,
        1.151: SelectedPoiMemoryPreviewOrientation.landscape,
        2.40: SelectedPoiMemoryPreviewOrientation.landscape,
        0.40: SelectedPoiMemoryPreviewOrientation.portrait,
      };
      for (final entry in cases.entries) {
        expect(
          SelectedPoiMemoryPreviewOrientation.fromAspectRatio(entry.key),
          entry.value,
          reason: '${entry.key}',
        );
      }
    });

    test('corrected dimensions drive EXIF-visible orientation and sizes', () {
      expect(
        _data(width: 3024, height: 4032).orientation,
        SelectedPoiMemoryPreviewOrientation.portrait,
      );
      expect(_data(width: 3024, height: 4032).cardSize, const Size(88, 118));
      expect(_data(width: 4032, height: 3024).cardSize, const Size(128, 84));
      expect(_data(width: 1000, height: 1000).cardSize, const Size(96, 96));
    });

    test('decode target is physically bounded and badge caps at 99+', () {
      expect(_data().targetDecodeLongSide(0.5), 256);
      expect(_data().targetDecodeLongSide(3), 384);
      expect(_data().targetDecodeLongSide(8), 384);
      expect(selectedPoiMemoryPreviewBadgeText(2), '2');
      expect(selectedPoiMemoryPreviewBadgeText(104), '99+');
    });

    test('safe placement clamps horizontally and keeps tail off corners', () {
      final placement = SelectedPoiMemoryPreviewPositioner.position(
        markerAnchor: const Offset(8, 320),
        cardSize: const Size(128, 84),
        usableViewport: const Rect.fromLTWH(0, 0, 400, 700),
      )!;
      expect(placement.cardRect.left, 12);
      expect(placement.tailCenterX, 18);
    });

    test('large top overflow uses below-marker fallback', () {
      final placement = SelectedPoiMemoryPreviewPositioner.position(
        markerAnchor: const Offset(200, 40),
        cardSize: const Size(88, 118),
        usableViewport: const Rect.fromLTWH(0, 0, 400, 700),
      )!;
      expect(placement.side, SelectedPoiMemoryPreviewPlacementSide.below);
      expect(placement.requiredTopCorrection, 0);
    });

    test('popup occlusion selects an attached free-side placement', () {
      final placement = SelectedPoiMemoryPreviewPositioner.position(
        markerAnchor: const Offset(200, 330),
        cardSize: const Size(128, 84),
        occlusionModel: const MapOverlayOcclusionModel(
          overlayViewport: Rect.fromLTWH(0, 0, 400, 700),
          occlusions: <MapOverlayOcclusion>[
            MapOverlayOcclusion(
              MapOverlayOcclusionKind.selectedPoiPopup,
              Rect.fromLTWH(110, 190, 180, 120),
            ),
          ],
        ),
      );
      expect(placement, isNotNull);
      expect(placement!.side, SelectedPoiMemoryPreviewPlacementSide.below);
      expect(placement.anchorDistance, lessThanOrEqualTo(34));
    });

    test('card matrix stays attached at horizontal edges', () {
      for (final card in <Size>[
        const Size(128, 84),
        const Size(88, 118),
        const Size(96, 96),
      ]) {
        for (final x in <double>[8, 200, 392]) {
          final placement = SelectedPoiMemoryPreviewPositioner.position(
            markerAnchor: Offset(x, 360),
            cardSize: card,
            usableViewport: const Rect.fromLTWH(0, 0, 400, 700),
          );
          expect(placement, isNotNull, reason: '$card at x=$x');
          expect(placement!.anchorDistance, lessThanOrEqualTo(34));
        }
      }
    });

    test(
      'production positioning matrix avoids chrome and sheet occlusions',
      () {
        const viewport = Rect.fromLTWH(0, 0, 400, 700);
        const model = MapOverlayOcclusionModel(
          overlayViewport: viewport,
          occlusions: <MapOverlayOcclusion>[
            MapOverlayOcclusion(
              MapOverlayOcclusionKind.topChrome,
              Rect.fromLTWH(0, 0, 400, 92),
            ),
            MapOverlayOcclusion(
              MapOverlayOcclusionKind.bottomSheet,
              Rect.fromLTWH(0, 570, 400, 130),
            ),
          ],
        );
        for (final dpr in <double>[1, 3.75]) {
          for (final entry in <(Offset, Size)>[
            (const Offset(200, 350), const Size(128, 84)),
            (const Offset(18, 350), const Size(88, 118)),
            (const Offset(382, 350), const Size(96, 96)),
            (const Offset(200, 105), const Size(128, 84)),
            (const Offset(200, 545), const Size(96, 96)),
          ]) {
            final native = Point<double>(entry.$1.dx * dpr, entry.$1.dy * dpr);
            final marker =
                MapProjectionCoordinates.nativeScreenPointToFlutterLogical(
                  nativePoint: native,
                  devicePixelRatio: dpr,
                  platform: MapProjectionPlatform.android,
                );
            final placement = SelectedPoiMemoryPreviewPositioner.position(
              markerAnchor: marker,
              cardSize: entry.$2,
              occlusionModel: model,
            );
            expect(placement, isNotNull, reason: 'DPR=$dpr marker=$marker');
            expect(
              placement!.anchorDistance,
              lessThanOrEqualTo(
                SelectedPoiMemoryPreviewPositioner.maximumAnchorDistance,
              ),
            );
            for (final occupied in model.occupiedRects) {
              expect(
                placement.cardRect.overlaps(occupied),
                isFalse,
                reason: 'DPR=$dpr card=${entry.$2} occupied=$occupied',
              );
            }
          }
        }
      },
    );
  });

  group('async and camera lifecycle', () {
    test('A completion after B is stale and only B appears', () async {
      final a = Completer<SelectedPoiMemoryPreviewData?>();
      final b = Completer<SelectedPoiMemoryPreviewData?>();
      final controller = _controller(
        _FakeRepository((id) => id == 'a' ? a.future : b.future),
      );
      addTearDown(controller.dispose);

      controller.select(
        poiStableId: 'a',
        poiName: 'A',
        latitude: 1,
        longitude: 1,
        lease: _lease,
        cameraStable: true,
      );
      controller.select(
        poiStableId: 'b',
        poiName: 'B',
        latitude: 2,
        longitude: 2,
        lease: _lease,
        cameraStable: true,
      );
      a.complete(_data(poiId: 'a', photoId: 'a-photo'));
      await Future<void>.delayed(Duration.zero);
      expect(controller.state.data, isNull);
      b.complete(_data(poiId: 'b', photoId: 'b-photo'));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(controller.state.data?.poiStableId, 'b');
      expect(controller.staleRequestDiscarded, 1);
    });

    test('clear and scene generation invalidate pending results', () async {
      final pending = Completer<SelectedPoiMemoryPreviewData?>();
      final controller = _controller(_FakeRepository((_) => pending.future));
      addTearDown(controller.dispose);
      controller.select(
        poiStableId: 'a',
        poiName: 'A',
        latitude: 1,
        longitude: 1,
        lease: _lease,
        cameraStable: true,
      );
      controller.clear();
      pending.complete(_data());
      await Future<void>.delayed(Duration.zero);
      expect(controller.state.data, isNull);

      final pendingScene = Completer<SelectedPoiMemoryPreviewData?>();
      final sceneController = _controller(
        _FakeRepository((_) => pendingScene.future),
      );
      addTearDown(sceneController.dispose);
      sceneController.select(
        poiStableId: 'a',
        poiName: 'A',
        latitude: 1,
        longitude: 1,
        lease: _lease,
        cameraStable: true,
      );
      sceneController.select(
        poiStableId: 'a',
        poiName: 'A',
        latitude: 1,
        longitude: 1,
        lease: const MapRuntimeLease(
          ownerGeneration: 1,
          styleGeneration: 2,
          sceneGeneration: 4,
        ),
        cameraStable: false,
      );
      pendingScene.complete(_data());
      await Future<void>.delayed(Duration.zero);
      expect(sceneController.state.visible, isFalse);
    });

    test('camera callbacks do not project per frame', () async {
      var projections = 0;
      final controller = _controller(
        _FakeRepository((_) async => _data()),
        project: (_, _, _, _) async {
          projections++;
          return const Offset(200, 330);
        },
      );
      addTearDown(controller.dispose);
      controller.select(
        poiStableId: 'poi-a',
        poiName: 'A',
        latitude: 1,
        longitude: 1,
        lease: _lease,
        cameraStable: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(projections, 1);
      for (var frame = 0; frame < 600; frame++) {
        controller.onCameraGestureStarted();
      }
      expect(projections, 1);
      expect(controller.state.interactive, isFalse);
      await controller.onCameraSettled();
      expect(projections, 2);
    });

    test(
      'background invalidates coordinates and resume waits for settle',
      () async {
        final controller = _controller(_FakeRepository((_) async => _data()));
        addTearDown(controller.dispose);
        controller.select(
          poiStableId: 'poi-a',
          poiName: 'A',
          latitude: 1,
          longitude: 1,
          lease: _lease,
          cameraStable: true,
        );
        await Future<void>.delayed(const Duration(milliseconds: 5));
        controller.onBackground();
        expect(controller.state.visible, isFalse);
        controller.onResume();
        expect(controller.state.visible, isFalse);
        await controller.onCameraSettled();
        expect(controller.state.visible, isTrue);
      },
    );

    test(
      'small top overflow requests one semantic correction then reanchors',
      () async {
        var anchor = const Offset(200, 95);
        double? correction;
        final controller = _controller(
          _FakeRepository((_) async => _data()),
          project: (_, _, _, _) async => anchor,
          requestTopCorrection: (value) async {
            correction = -value.dy;
            return true;
          },
        );
        addTearDown(controller.dispose);
        controller.select(
          poiStableId: 'poi-a',
          poiName: 'A',
          latitude: 1,
          longitude: 1,
          lease: _lease,
          cameraStable: true,
        );
        await Future<void>.delayed(const Duration(milliseconds: 5));
        expect(correction, closeTo(30, 0.01));
        expect(controller.state.visible, isFalse);
        anchor = const Offset(200, 125);
        await controller.onCameraSettled();
        expect(controller.state.visible, isTrue);
        expect(controller.projectionCount, 2);
      },
    );

    test('invalid thumbnail preparation fails silently', () async {
      final controller = _controller(
        _FakeRepository((_) async => _data()),
        prepareImage: (_, _) async => false,
      );
      addTearDown(controller.dispose);
      controller.select(
        poiStableId: 'poi-a',
        poiName: 'A',
        latitude: 1,
        longitude: 1,
        lease: _lease,
        cameraStable: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(controller.state.canRender, isFalse);
      expect(controller.projectionCount, 0);
    });

    test('same selection refreshes on authoritative media revision', () async {
      final repository =
          _RevisionRepository(<int, SelectedPoiMemoryPreviewData?>{
            0: null,
            1: _data(count: 3, photoId: 'cover-a'),
            2: _data(count: 4, photoId: 'cover-b'),
            3: null,
          });
      final controller = _controller(repository);
      addTearDown(controller.dispose);
      controller.select(
        poiStableId: 'poi-a',
        poiName: 'A',
        latitude: 1,
        longitude: 1,
        lease: _lease,
        cameraStable: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(controller.state.data, isNull);

      controller.refreshSelected(mediaRevision: 1);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(controller.state.data?.photoCount, 3);
      expect(controller.state.data?.coverPhotoId, 'cover-a');

      controller.refreshSelected(mediaRevision: 2);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(controller.state.data?.photoCount, 4);
      expect(controller.state.data?.coverPhotoId, 'cover-b');

      controller.refreshSelected(mediaRevision: 3);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(controller.state.data, isNull);
      expect(repository.requestedRevisions, <int>[0, 1, 2, 3]);
    });
  });

  test(
    'database repository admits only memory-owned photos deterministically',
    () async {
      final temp = await Directory.systemTemp.createTemp('preview-repo-test-');
      final image = File('${temp.path}/photo.png');
      await image.writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
      );
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(() async {
        await database.close();
        await temp.delete(recursive: true);
      });
      await database.customStatement(
        'INSERT INTO memory_entries(id,entry_date_time) VALUES (?,?)',
        ['memory-old', 100],
      );
      await database.customStatement(
        '''INSERT INTO memory_geo_links(memory_id,reference_poi_stable_id,
         destination_stable_id,country_iso2) VALUES (?,?,?,?)''',
        ['memory-old', 'poi-a', 'destination-a', 'TR'],
      );
      await database.customStatement(
        '''INSERT INTO photos(id,memory_entry_id,local_path,thumbnail_path,created_at)
         VALUES (?,?,?,?,?)''',
        ['photo-first', 'memory-old', image.path, image.path, 10],
      );
      await database.customStatement(
        '''INSERT INTO photos(id,memory_entry_id,local_path,thumbnail_path,created_at)
         VALUES (?,?,?,?,?)''',
        ['photo-second', 'memory-old', image.path, image.path, 20],
      );
      final repository = DatabaseSelectedPoiMemoryPreviewRepository(
        database: database,
        metrics: TravelBookPhotoMetricsService(database.travelBookDao),
      );
      final result = await repository.load(poiStableId: 'poi-a', poiName: 'A');
      expect(result?.photoCount, 2);
      expect(result?.coverPhotoId, 'photo-first');
      expect(result?.scopedPhotoIds, ['photo-first', 'photo-second']);

      await database.customStatement(
        '''INSERT INTO photos(id,memory_entry_id,local_path,thumbnail_path,created_at)
         VALUES (?,?,?,?,?)''',
        ['photo-third', 'memory-old', image.path, image.path, 30],
      );
      // Same revision is an intentional cache hit; a new revision invalidates
      // metadata and re-runs stable-ID deduplication across both link paths.
      expect(
        (await repository.load(poiStableId: 'poi-a', poiName: 'A'))?.photoCount,
        2,
      );
      final revised = await repository.load(
        poiStableId: 'poi-a',
        poiName: 'A',
        mediaRevision: 1,
      );
      expect(revised?.photoCount, 3);
      expect(revised?.coverPhotoId, 'photo-first');
      expect(revised?.scopedPhotoIds.toSet().length, 3);
      expect(
        await repository.load(
          poiStableId: 'provider-only',
          poiName: 'Provider',
        ),
        isNull,
      );
    },
  );

  group('widget contract', () {
    late Directory temp;
    late String imagePath;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('memory-preview-test-');
      imagePath = '${temp.path}/thumb.png';
      await File(imagePath).writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
      );
    });
    tearDown(() => temp.delete(recursive: true));

    Future<SelectedPoiMemoryPreviewController> pumpPreview(
      WidgetTester tester, {
      required SelectedPoiMemoryPreviewData? data,
      VoidCallback? onTap,
      bool disableAnimations = false,
    }) async {
      final controller = _controller(_FakeRepository((_) async => data));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(400, 700),
              devicePixelRatio: 3,
              disableAnimations: disableAnimations,
            ),
            child: Stack(
              children: [
                SelectedPoiMemoryPreviewOverlay(
                  controller: controller,
                  onTap: onTap ?? () {},
                  semanticsLabel: (value) =>
                      '${value.poiName}, ${value.photoCount} memory photos',
                  semanticsHint: 'Open memories',
                ),
              ],
            ),
          ),
        ),
      );
      controller.select(
        poiStableId: 'poi-a',
        poiName: 'A',
        latitude: 1,
        longitude: 1,
        lease: _lease,
        cameraStable: true,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      return controller;
    }

    testWidgets('no user memory or provider-only result renders no preview', (
      tester,
    ) async {
      final controller = await pumpPreview(tester, data: null);
      addTearDown(controller.dispose);
      expect(find.byType(PerformanceFileImage), findsNothing);
    });

    testWidgets('landscape portrait and square use authoritative card sizes', (
      tester,
    ) async {
      for (final entry in <(int, int, Size)>[
        (1600, 1000, const Size(128, 84)),
        (1000, 1600, const Size(88, 118)),
        (1000, 1000, const Size(96, 96)),
      ]) {
        final controller = await pumpPreview(
          tester,
          data: _data(path: imagePath, width: entry.$1, height: entry.$2),
        );
        expect(find.byType(PerformanceFileImage), findsOneWidget);
        expect(controller.state.data!.cardSize, entry.$3);
        controller.dispose();
      }
    });

    testWidgets('count badge, semantics, tap, and reduced motion are wired', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      final controller = await pumpPreview(
        tester,
        data: _data(path: imagePath, count: 104),
        onTap: () => taps++,
        disableAnimations: true,
      );
      addTearDown(controller.dispose);
      expect(find.text('99+'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == 'Augustus Temple, 104 memory photos' &&
              widget.properties.hint == 'Open memories' &&
              widget.properties.button == true,
        ),
        findsOneWidget,
      );
      await tester.tap(find.byType(PerformanceFileImage));
      expect(taps, 1);
      semantics.dispose();
    });
  });

  test('static architecture keeps preview out of raw/native photo paths', () {
    final featureDir = Directory(
      'lib/core/map_engine/selection/memory_preview',
    );
    final source = featureDir
        .listSync()
        .whereType<File>()
        .map((file) => file.readAsStringSync())
        .join('\n');
    expect(source, isNot(contains('MapLibreMapController')));
    expect(source, isNot(contains('onCameraMove')));
    expect(source, isNot(contains('memorymap-city-reference-source')));
    expect(source, isNot(contains('poiContentRepositoryProvider')));
    expect(source, isNot(contains('wikipedia_pages')));
    expect(source, isNot(contains('wikidata')));
    expect(source, isNot(contains('addImage(')));
    expect(source, contains('memory_geo_links'));
    expect(source, contains('JOIN photos'));
  });

  test('City and Nearby consume the same neutral preview implementation', () {
    final cityHost = File(
      'lib/features/travel_place/presentation/map/travel_place_map_host.dart',
    ).readAsStringSync();
    final nearby = File(
      'lib/features/nearby/presentation/nearby_map_widget.dart',
    ).readAsStringSync();
    const shared = 'map_engine/selection/memory_preview';

    expect(cityHost, contains(shared));
    expect(nearby, contains(shared));
    final legacy = Directory(
      'lib/features/travel_place/presentation/map/selected_poi_memory_preview',
    );
    expect(legacy.existsSync() ? legacy.listSync() : [], isEmpty);
  });

  test('preview activation mutates only the sparse selected source', () {
    final selected = _poi('selected', 'Selected');
    final reference = _poi('reference', 'Reference');
    final normal = buildTravelMapCityEngineV2AnnotationPlan(
      pois: [selected, reference],
      selectedPoi: selected,
      zoom: 16,
    );
    final preview = buildTravelMapCityEngineV2AnnotationPlan(
      pois: [selected, reference],
      selectedPoi: selected,
      zoom: 16,
      selectedMemoryPreviewActive: true,
    );
    String payload(Iterable<AppMapFeature> features) => jsonEncode(
      AppMapFeatureGeoJsonBuilder.buildFeatureCollection(features),
    );
    expect(
      payload(preview.referenceFeatures),
      payload(normal.referenceFeatures),
    );
    expect(payload(preview.userFeatures), payload(normal.userFeatures));
    expect(
      normal.selectedFeatures.single.labelMode,
      AppMapFeatureLabelMode.selected,
    );
    expect(
      preview.selectedFeatures.single.labelMode,
      AppMapFeatureLabelMode.selectedMemoryPreview,
    );
  });
}

PoiDisplay _poi(String id, String name) => PoiDisplay.fromPoi(
  poi: Poi(
    id: id,
    travelPlaceId: 'city',
    name: name,
    source: 'geo_vnext',
    hydrationState: 'hydrated',
    type: 'museum',
    status: 'default',
    lat: 41,
    lon: 29,
    isPredefined: true,
    isUserCreated: false,
  ),
  displayName: name,
  nameSource: PoiDisplayNameSource.canonical,
);
