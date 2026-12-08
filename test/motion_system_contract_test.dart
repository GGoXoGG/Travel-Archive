import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_motion.dart';
import 'package:travel_archive/core/widgets/motion_widgets.dart';

void main() {
  group('Travel Archive motion architecture', () {
    testWidgets('directional switcher exposes a real intermediate frame', (
      tester,
    ) async {
      final key = GlobalKey<_DirectionalHarnessState>();
      await tester.pumpWidget(MaterialApp(home: _DirectionalHarness(key: key)));

      expect(find.text('first'), findsOneWidget);
      key.currentState!.showSecond(forward: true);
      await tester.pump();
      await tester.pump(AppMotion.emphasized * 0.5);

      expect(find.text('first'), findsOneWidget);
      expect(find.text('second'), findsOneWidget);
      final outgoingOpacity = tester
          .widgetList<Opacity>(find.byType(Opacity))
          .where((widget) => widget.child is IgnorePointer)
          .single;
      expect(outgoingOpacity.opacity, 0);
      expect(
        find.descendant(
          of: find.byWidget(outgoingOpacity),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
      final translations = tester
          .widgetList<FractionalTranslation>(find.byType(FractionalTranslation))
          .map((widget) => widget.translation.dx.abs())
          .toList();
      expect(translations.any((value) => value > 0), isTrue);

      await tester.pumpAndSettle();
      expect(find.text('first'), findsNothing);
      expect(find.text('second'), findsOneWidget);
    });

    test('travel book studio uses the non-ghosting directional transition', () {
      final studio = File(
        'lib/features/travel_book_v2/presentation/travel_book_studio_wizard.dart',
      ).readAsStringSync();

      expect(studio, contains('MotionDirectionalSwitcher('));
      expect(studio, contains('forward: _stepForward'));
      expect(studio, isNot(contains('AnimatedSwitcher(')));
      expect(studio, contains('EditorialIconButton('));
      expect(
        RegExp('type: MaterialType.transparency').allMatches(studio).length,
        greaterThanOrEqualTo(1),
        reason:
            'Moving Ink cards need local Material paint boundaries so their '
            'backgrounds and borders travel with their content.',
      );
    });

    testWidgets('directional switcher removes travel under reduced motion', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(
            disableAnimations: true,
            reduceMotion: true,
          );
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final key = GlobalKey<_DirectionalHarnessState>();
      await tester.pumpWidget(MaterialApp(home: _DirectionalHarness(key: key)));

      key.currentState!.showSecond(forward: false);
      await tester.pump();
      await tester.pump(AppMotion.reduced * 0.5);

      final translations = tester
          .widgetList<FractionalTranslation>(find.byType(FractionalTranslation))
          .map((widget) => widget.translation)
          .toList();
      expect(translations, isNotEmpty);
      expect(translations.every((offset) => offset == Offset.zero), isTrue);
    });

    test('all modal sheets go through the semantic motion boundary', () {
      final rawCalls = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (entity.path.endsWith('app_modal_sheet.dart')) continue;
        if (entity.readAsStringSync().contains('showModalBottomSheet(')) {
          rawCalls.add(entity.path);
        }
      }
      expect(rawCalls, isEmpty);
    });

    test('all dialogs go through the semantic motion boundary', () {
      final rawCalls = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (entity.path.endsWith('app_dialog.dart')) continue;
        final source = entity.readAsStringSync();
        if (source.contains('showDialog(') || source.contains('showDialog<')) {
          rawCalls.add(entity.path);
        }
      }
      expect(rawCalls, isEmpty);
    });

    test('feature code does not bypass the classified route system', () {
      final rawRoutes = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (entity.path.endsWith('/app/router.dart') ||
            entity.path.endsWith('\\app\\router.dart') ||
            entity.path.endsWith('/core/widgets/app_fullscreen_route.dart') ||
            entity.path.endsWith(
              '\\core\\widgets\\app_fullscreen_route.dart',
            )) {
          continue;
        }
        if (entity.readAsStringSync().contains('MaterialPageRoute')) {
          rawRoutes.add(entity.path);
        }
      }
      expect(rawRoutes, isEmpty);
    });

    test('photo routes and globe bridge use the shared motion contracts', () {
      final router = File('lib/app/router.dart').readAsStringSync();
      final memoryDetail = File(
        'lib/features/memory/presentation/memory_detail_screen.dart',
      ).readAsStringSync();
      final tripDetail = File(
        'lib/features/trips/presentation/trip_detail_screen.dart',
      ).readAsStringSync();
      final globeDart = File(
        'lib/features/globe/presentation/globe3d_screen.dart',
      ).readAsStringSync();
      final globeJs = File('assets/globe/index.html').readAsStringSync();

      expect(router, contains("path: '/gallery/view'"));
      expect(memoryDetail, contains("path: '/gallery/view'"));
      expect(tripDetail, contains("path: '/gallery/view'"));
      expect(memoryDetail, isNot(contains('MaterialPageRoute')));
      expect(tripDetail, isNot(contains('MaterialPageRoute')));
      expect(globeDart, contains('_pushMotionPreferences'));
      expect(globeDart, contains('_restoreGlobeViewState'));
      expect(globeJs, contains('setMotionPreferences'));
      expect(globeJs, contains('getViewState'));
      expect(globeJs, contains('restoreViewState'));
      expect(globeJs, contains('onGlobeFirstFrame'));
    });

    test(
      'spatial surfaces persist context without per-frame session writes',
      () {
        final nearbyMap = File(
          'lib/features/nearby/presentation/nearby_map_widget.dart',
        ).readAsStringSync();
        final nearbySheet = File(
          'lib/features/nearby/presentation/nearby_list_sheet.dart',
        ).readAsStringSync();
        final cityMap = _travelMapSource();
        final countryMap = File(
          'lib/features/country/presentation/country_map_screen.dart',
        ).readAsStringSync();

        expect(nearbyMap, contains("static const _mapKey = 'nearby'"));
        expect(nearbyMap, contains('MapCameraCommandArbiter'));
        expect(nearbyMap, contains('updateMapScene'));
        expect(nearbyMap, contains('MapDeviceCapabilityProfile'));
        expect(nearbySheet, contains('PageController'));
        expect(nearbySheet, contains('AppMotion.medium'));
        expect(nearbySheet, contains('DraggableScrollableSheet'));
        expect(cityMap, contains('mapCameraUiCommitInterval'));
        expect(cityMap, contains('MapCameraIntentKind.enter3d'));
        expect(cityMap, contains('PersistentMapHost'));
        expect(countryMap, contains('_scheduleCameraPersist'));
        // Country and City use the host-owned arbiter rather than each
        // allocating a separate command owner in their routes.
        expect(countryMap, contains('PersistentMapHost'));
        expect(countryMap, contains('MapLibreCameraDriver'));
        expect(countryMap, contains('MapCameraIntentKind.fitCountry'));
        expect(countryMap, contains('MapGeoBounds'));
        expect(countryMap, isNot(contains('CameraUpdate.newLatLngBounds')));
        expect(countryMap, contains('AppMapWidget'));
        expect(countryMap, isNot(contains('FlutterMap(')));
      },
    );

    test('memory and trip shared elements use stable geometry contracts', () {
      final memoryHero = File(
        'lib/core/widgets/memory_hero.dart',
      ).readAsStringSync();
      final memoryDetail = File(
        'lib/features/memory/presentation/memory_detail_screen.dart',
      ).readAsStringSync();
      final trips = File(
        'lib/features/trips/presentation/trips_screen.dart',
      ).readAsStringSync();
      final tripDetail = File(
        'lib/features/trips/presentation/trip_detail_screen.dart',
      ).readAsStringSync();

      expect(memoryHero, contains('return RectTween(begin: begin, end: end)'));
      expect(memoryHero, contains('memoryCoverFlightShuttleBuilder'));
      expect(memoryHero, contains('precacheMemoryDetailCover'));
      expect(memoryDetail, contains('createRectTween: memoryCoverRectTween'));
      expect(
        memoryDetail,
        contains('flightShuttleBuilder: memoryCoverFlightShuttleBuilder'),
      );
      expect(trips, contains("tag: 'trip_cover_\$tripId'"));
      expect(tripDetail, contains("tag: 'trip_cover_\${trip.id}'"));
      expect(trips, contains('MaterialRectArcTween'));
      expect(tripDetail, contains('MaterialRectArcTween'));
    });

    test(
      'top-level branch back keeps its predictive visual contract without owning pushed routes',
      () {
        final shell = File('lib/app/bottom_nav_shell.dart').readAsStringSync();

        expect(shell, contains('PopScope<void>'));
        expect(shell, contains('canPop: isHomeBranch'));
        expect(shell, contains('onPopInvokedWithResult'));
        expect(shell, contains('_switchToHomeBranch'));
        expect(shell, contains('handleStartBackGesture'));
        expect(shell, contains('handleUpdateBackGestureProgress'));
        expect(shell, contains('handleCommitBackGesture'));
        expect(shell, contains('handleCancelBackGesture'));
        expect(shell, contains('_PredictiveTabBackSurface'));
        expect(shell, contains('appShellNavigatorContainerBuilder'));
        expect(shell, contains('RepaintBoundary(child: children.first)'));
        expect(shell, contains('_HorizontalProgressClipper'));
        expect(shell, isNot(contains('required this.homeLabel')));
        expect(shell, contains('backEvent.progress'));
        expect(shell, contains('AppMotion.predictiveBackCommit'));
        expect(shell, contains('AppMotion.predictiveBackCancel'));
        expect(shell, contains('AppMotion.reduceMotionOf(context)'));
        expect(shell, contains('AppHaptics.selection()'));
        expect(shell, contains('_modalRoute?.isCurrent != true'));
        expect(
          shell,
          isNot(contains('SystemNavigator.setFrameworkHandlesBack')),
        );
      },
    );

    test('root restoration and reduced-motion Hero policy stay enabled', () {
      final app = File('lib/app/app.dart').readAsStringSync();
      final router = File('lib/app/router.dart').readAsStringSync();
      expect(app, contains("restorationScopeId: 'memory_map_app'"));
      expect(router, contains('HeroMode('));
      expect(router, contains('enabled: !AppMotion.reduceMotionOf(context)'));
      expect(router, contains('AppMotion.opacityCurve'));
      expect(router, contains("restorationScopeId: 'memory_map_router'"));
      expect(router, contains("restorationScopeId: 'memory_map_shell'"));
      expect(router, contains("restorationScopeId: 'memory_map_home_branch'"));
      expect(router, contains("restorationScopeId: 'memory_map_globe_branch'"));
      expect(
        router,
        contains("restorationScopeId: 'memory_map_memories_branch'"),
      );
      expect(
        router,
        contains("restorationScopeId: 'memory_map_nearby_branch'"),
      );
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

class _DirectionalHarness extends StatefulWidget {
  const _DirectionalHarness({super.key});

  @override
  State<_DirectionalHarness> createState() => _DirectionalHarnessState();
}

class _DirectionalHarnessState extends State<_DirectionalHarness> {
  var _second = false;
  var _forward = true;

  void showSecond({required bool forward}) {
    setState(() {
      _second = true;
      _forward = forward;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MotionDirectionalSwitcher(
        forward: _forward,
        child: KeyedSubtree(
          key: ValueKey(_second),
          child: Text(_second ? 'second' : 'first'),
        ),
      ),
    );
  }
}
