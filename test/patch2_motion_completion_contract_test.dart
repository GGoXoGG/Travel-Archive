import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_motion.dart';
import 'package:travel_archive/app/router.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/performance/motion_performance_monitor.dart';
import 'package:travel_archive/core/services/app_haptics.dart';
import 'package:travel_archive/features/poi/presentation/poi_ui.dart';

void main() {
  group('Patch 2 semantic motion completion', () {
    test(
      'semantic route aliases and bounded reveal schedule stay coherent',
      () {
        expect(AppMotion.noMotion, Duration.zero);
        expect(AppMotion.routeEnter, AppMotion.emphasized);
        expect(AppMotion.routeExit, AppMotion.standard);
        expect(AppMotion.containerTransform, AppMotion.sharedElement);
        expect(AppMotion.predictiveBackCommit, AppMotion.spatialBackCommit);
        expect(AppMotion.predictiveBackCancel, AppMotion.spatialBackCancel);
        expect(AppMotion.revealDelayForIndex(0), AppMotion.revealDelay0);
        expect(AppMotion.revealDelayForIndex(1), AppMotion.revealDelay1);
        expect(AppMotion.revealDelayForIndex(9), AppMotion.revealDelay4);
        expect(
          AppMotionLocalValuePolicy.manuallyDerivedAllowlist,
          hasLength(1),
        );
      },
    );

    test('feature reveal delays cannot reintroduce raw visual timings', () {
      final violations = <String>[];
      for (final entity in Directory(
        'lib/features',
      ).listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final source = entity.readAsStringSync();
        if (RegExp(
          r'delay:\s*(?:const\s+)?Duration\(milliseconds:',
        ).hasMatch(source)) {
          violations.add(entity.path.replaceAll('\\', '/'));
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Görsel reveal gecikmeleri AppMotion.revealDelay* tokenlarını '
            'kullanmalıdır.',
      );
    });

    test('the sole direct-manipulation duration has a documented owner', () {
      final cityActions = File(
        'lib/features/travel_place/presentation/map/travel_place_map_actions.dart',
      ).readAsStringSync();

      expect(
        AppMotionLocalValuePolicy.manuallyDerivedAllowlist,
        contains(
          'lib/features/travel_place/presentation/'
          'map/travel_place_map_actions.dart:mapSettlePoiSheet',
        ),
      );
      expect(cityActions, contains('Future<void> mapSettlePoiSheet'));
      expect(cityActions, contains('milliseconds: (180 +'));
      expect(
        cityActions,
        contains('AppMotion.durationOf(context, normalDuration)'),
      );
    });

    test('only the semantic policy owns direct platform haptic calls', () {
      final bypasses = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final normalized = entity.path.replaceAll('\\', '/');
        if (normalized.endsWith('/core/services/app_haptics.dart')) continue;
        if (entity.readAsStringSync().contains('HapticFeedback.')) {
          bypasses.add(normalized);
        }
      }
      expect(bypasses, isEmpty);
    });

    test('Nearby deck uses native detents and save feedback follows commit', () {
      final nearbySheet = File(
        'lib/features/nearby/presentation/nearby_list_sheet.dart',
      ).readAsStringSync();
      final citySheet = File(
        'lib/features/travel_place/presentation/map/travel_place_map_actions.dart',
      ).readAsStringSync();
      final memoryForm = File(
        'lib/features/memory/presentation/add_memory_screen.dart',
      ).readAsStringSync();

      expect(nearbySheet, contains('nearby-results-dock'));
      expect(nearbySheet, contains('NearbyPoiPagination.pagesOf'));
      expect(nearbySheet, contains('DraggableScrollableSheet'));
      expect(nearbySheet, contains('AppHaptics.selection()'));
      expect(citySheet, contains('await mapSheetController.animateTo('));
      expect(citySheet, contains('AppHaptics.sheetDetent()'));
      expect(
        memoryForm.indexOf('AppHaptics.success()'),
        greaterThan(memoryForm.indexOf('await memoryService.createMemory(')),
      );
    });

    test(
      'city POI sheet keeps one controller attachment across route states',
      () {
        final cityMap = _travelMapSource();

        expect(cityMap, contains('final mapPoiSheetKey = GlobalKey('));
        expect(cityMap, contains('sheetKey: mapPoiSheetKey'));
        expect(cityMap, contains('Widget mapBuildCityMapPopScope'));
        expect(
          cityMap,
          contains(
            'return mapBuildCityMapPopScope(\n        child: mapBuildPreservedMap',
          ),
        );
        expect(
          cityMap,
          contains(
            'Both active and preserved city states stay below this same',
          ),
        );
      },
    );

    test('spatial endpoints retain their exact source context contracts', () {
      final globe = File(
        'lib/features/globe/presentation/globe3d_screen.dart',
      ).readAsStringSync();
      final country = File(
        'lib/features/country/presentation/country_map_screen.dart',
      ).readAsStringSync();
      final city = _travelMapSource();
      final gallery = File(
        'lib/features/gallery/presentation/gallery_screen.dart',
      ).readAsStringSync();

      expect(globe, contains('_captureGlobeViewState'));
      expect(globe, contains('_restoreGlobeViewState'));
      expect(globe, contains('_pushMotionPreferences'));
      expect(country, contains('PersistentMapHost'));
      expect(country, contains('CityMapHandoff'));
      expect(city, contains('PersistentMapHost'));
      expect(city, contains("tag: 'poi-motion-\${poi.id}'"));
      expect(city, contains('PoiMotionVisual'));
      expect(gallery, contains('_restoreViewerSource'));
      expect(gallery, contains('Scrollable.ensureVisible'));
    });

    test(
      'haptic policy routes semantic events without a platform dependency',
      () async {
        final events = <AppHapticEvent>[];
        AppHaptics.debugOverridePerformer((event) async => events.add(event));
        addTearDown(() => AppHaptics.debugOverridePerformer(null));

        await AppHaptics.selection();
        await AppHaptics.sheetDetent();
        await AppHaptics.markerSelection();
        await AppHaptics.success();
        await AppHaptics.destructive();
        await AppHaptics.undo();
        await AppHaptics.operationFailed();

        expect(events, <AppHapticEvent>[
          AppHapticEvent.selection,
          AppHapticEvent.sheetDetent,
          AppHapticEvent.markerSelection,
          AppHapticEvent.saveCommitted,
          AppHapticEvent.destructiveConfirmation,
          AppHapticEvent.undo,
          AppHapticEvent.operationFailed,
        ]);
      },
    );

    test('motion frame summary reports 60 and 120 Hz budgets honestly', () {
      final sixty = MotionPerformanceMonitor(targetHz: 60)
        ..recordTimings(<FrameTiming>[
          _frameTiming(uiMs: 8, rasterMs: 10),
          _frameTiming(uiMs: 12, rasterMs: 18),
        ]);
      final oneTwenty = MotionPerformanceMonitor(targetHz: 120)
        ..recordTimings(<FrameTiming>[
          _frameTiming(uiMs: 7, rasterMs: 8),
          _frameTiming(uiMs: 9, rasterMs: 5),
        ]);

      expect(sixty.summary.budgetMs, closeTo(16.67, 0.01));
      expect(sixty.summary.slowFrameCount, 1);
      expect(oneTwenty.summary.budgetMs, closeTo(8.33, 0.01));
      expect(oneTwenty.summary.slowFrameCount, 1);
      expect(oneTwenty.summary.toDiagnosticLine(), contains('p95RasterMs='));
    });

    testWidgets('POI detail header does not duplicate the map thumbnail', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PoiHeroCard(
              title: 'Galata Tower',
              subtitle: '41.0256, 28.9741',
              typeLabel: 'Monument',
              sourceLabel: 'Offline',
              typeIcon: Icons.account_balance_rounded,
              typeColor: Colors.orange,
              heroTag: 'poi_origin_galata',
            ),
          ),
        ),
      );

      // The map card owns the spatial thumbnail. The current detail header is
      // deliberately text-first; attributable media is rendered below in its
      // own carousel instead of duplicating the transition source here.
      expect(find.byType(Hero), findsNothing);
      expect(find.byType(PoiMotionVisual), findsNothing);
      expect(find.byType(PoiIconBadge), findsNothing);
      expect(find.text('Galata Tower'), findsOneWidget);
      expect(find.text('Monument'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('spatial predictive back commit pops exactly once', (
      tester,
    ) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          theme: AppTheme.lightTheme,
          home: const Text('source context'),
        ),
      );
      final route = AppMaterialPageRoute<void>(
        page: const AppTransitionPage<void>(
          motion: AppRouteMotion.spatial,
          child: Text('spatial destination'),
        ),
      );
      final result = navigatorKey.currentState!.push<void>(route);
      await tester.pumpAndSettle();

      route.handleStartBackGesture(progress: 0.58);
      expect(route.animation!.value, closeTo(0.58, 0.01));
      route.handleCommitBackGesture();
      await tester.pumpAndSettle();

      expect(find.text('source context'), findsOneWidget);
      expect(find.text('spatial destination'), findsNothing);
      await result;
    });
  });
}

String _travelMapSource() {
  final files =
      Directory('lib/features/travel_place/presentation/map')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((left, right) => left.path.compareTo(right.path));
  return files.map((file) => file.readAsStringSync()).join('\n');
}

FrameTiming _frameTiming({required int uiMs, required int rasterMs}) {
  final uiMicros = uiMs * Duration.microsecondsPerMillisecond;
  final rasterMicros = rasterMs * Duration.microsecondsPerMillisecond;
  return FrameTiming(
    vsyncStart: 0,
    buildStart: 0,
    buildFinish: uiMicros,
    rasterStart: 0,
    rasterFinish: rasterMicros,
    rasterFinishWallTime: uiMicros > rasterMicros ? uiMicros : rasterMicros,
  );
}
