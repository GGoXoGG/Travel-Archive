import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/design/app_motion.dart';
import 'package:travel_archive/app/router.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/widgets/motion_widgets.dart';

void main() {
  group('motion foundation', () {
    test('exposes the approved duration and easing tokens', () {
      expect(AppMotion.instant, const Duration(milliseconds: 80));
      expect(AppMotion.fast, const Duration(milliseconds: 140));
      expect(AppMotion.standard, const Duration(milliseconds: 200));
      expect(AppMotion.emphasized, const Duration(milliseconds: 240));
      expect(AppMotion.emotional, const Duration(milliseconds: 320));
      expect(AppMotion.spatialBackCommit, const Duration(milliseconds: 210));
      expect(AppMotion.spatialBackCancel, const Duration(milliseconds: 180));
      expect(AppMotion.sharedElement, const Duration(milliseconds: 260));
      expect(AppMotion.photoHero, const Duration(milliseconds: 280));
      expect(AppMotion.mapSceneDescent, const Duration(milliseconds: 720));
      expect(AppMotion.standardEnterCurve, const Cubic(0.20, 0, 0, 1));
      expect(AppMotion.sheetSpring.stiffness, 360);
      expect(AppMotion.sheetSpring.damping, 39);
      expect(AppMotion.cameraSpring.stiffness, 260);
      expect(AppMotion.maxRevealDelay, const Duration(milliseconds: 120));
    });

    testWidgets('reduced motion removes press scale and count-up motion', (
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

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                PressableScale(
                  child: SizedBox(
                    key: ValueKey<String>('press-target'),
                    width: 80,
                    height: 48,
                  ),
                ),
                AnimatedCountText(value: 42),
              ],
            ),
          ),
        ),
      );

      expect(find.text('42'), findsOneWidget);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey<String>('press-target'))),
      );
      await tester.pump(const Duration(milliseconds: 40));

      final animatedScale = tester.widget<AnimatedScale>(
        find.byType(AnimatedScale),
      );
      expect(animatedScale.scale, 1);
      await gesture.up();
    });

    testWidgets('press scale owns the Material that paints its Ink surface', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PressableScale(
              child: Ink(
                key: const ValueKey<String>('ink-surface'),
                width: 120,
                height: 64,
                decoration: const BoxDecoration(color: Colors.orange),
                child: const Center(
                  child: Text('whole card', key: ValueKey<String>('ink-label')),
                ),
              ),
            ),
          ),
        ),
      );

      final scale = find.byType(AnimatedScale);
      final localMaterials = find.descendant(
        of: scale,
        matching: find.byType(Material),
      );
      expect(localMaterials, findsOneWidget);
      expect(find.byKey(const ValueKey<String>('ink-surface')), findsOneWidget);

      expect(
        find.ancestor(
          of: find.byKey(const ValueKey<String>('ink-surface')),
          matching: find.byType(AnimatedScale),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey<String>('ink-label')),
          matching: find.byType(AnimatedScale),
        ),
        findsOneWidget,
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey<String>('ink-surface'))),
      );
      await tester.pump(AppMotion.instant);
      expect(tester.widget<AnimatedScale>(scale).scale, lessThan(1));
      expect(
        tester.getCenter(find.byKey(const ValueKey<String>('ink-surface'))),
        tester.getCenter(find.byKey(const ValueKey<String>('ink-label'))),
      );
      await gesture.up();
    });

    testWidgets('reduced motion reveals sections on the first frame', (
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

      await tester.pumpWidget(
        const MaterialApp(
          home: AnimatedSectionReveal(child: Text('first-frame content')),
        ),
      );

      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );
      expect(find.text('first-frame content'), findsOneWidget);
    });

    testWidgets('staggering is capped after five contextual items', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: StaggeredRevealItem(
            index: AppMotion.maxStaggeredItems,
            maxAnimatedItems: 20,
            child: Text('stable item'),
          ),
        ),
      );

      expect(find.text('stable item'), findsOneWidget);
      expect(find.byType(AnimatedSectionReveal), findsNothing);
    });

    testWidgets('runtime Reduce Motion changes keep revealed content visible', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AnimatedSectionReveal(child: Text('settled content')),
        ),
      );
      await tester.pump();
      await tester.pump(AppMotion.standard);
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();

      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );
      expect(find.text('settled content'), findsOneWidget);
    });
  });

  group('route motion', () {
    test('country-to-city handoff keeps the mounted map route transparent', () {
      final routerSource = File('lib/app/router.dart').readAsStringSync();

      expect(routerSource, contains('translucent: handoff != null'));
      expect(routerSource, contains('motion: handoff == null'));
      expect(routerSource, contains('allowSnapshotting: handoff == null'));
    });

    testWidgets('app pages retain Material route transitions', (tester) async {
      late BuildContext routeContext;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) {
              routeContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      const page = AppTransitionPage<void>(
        child: SizedBox.shrink(),
        motion: AppRouteMotion.sharedElement,
      );
      final route =
          page.createRoute(routeContext) as AppMaterialPageRoute<void>;

      expect(route, isA<AppMaterialPageRoute<void>>());
      expect(route, isA<MaterialRouteTransitionMixin<void>>());
      expect(route.transitionDuration, AppMotion.sharedElement);
      expect(route.reverseTransitionDuration, AppMotion.spatialBackCommit);
    });

    test('route taxonomy keeps cancel timing out of ordinary pops', () {
      expect(
        AppRouteMotion.standard.reverseTransitionDuration,
        AppMotion.standard,
      );
      expect(AppRouteMotion.standard.usesSpatialBackCancellation, isFalse);
      expect(AppRouteMotion.form.usesSpatialBackCancellation, isFalse);
      expect(AppRouteMotion.sharedElement.usesSpatialBackCancellation, isTrue);
      expect(AppRouteMotion.media.usesSpatialBackCancellation, isTrue);
      expect(AppRouteMotion.spatial.usesSpatialBackCancellation, isTrue);
    });

    testWidgets('Android route families use distinct surface transitions', (
      tester,
    ) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          theme: AppTheme.lightTheme.copyWith(platform: TargetPlatform.android),
          home: const Text('root'),
        ),
      );

      final formRoute = AppMaterialPageRoute<void>(
        page: const AppTransitionPage<void>(
          child: Text('form'),
          motion: AppRouteMotion.form,
        ),
      );
      final result = navigatorKey.currentState!.push<void>(formRoute);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.byType(SlideTransition, skipOffstage: false), findsWidgets);
      expect(find.byType(ScaleTransition, skipOffstage: false), findsWidgets);
      expect(find.byType(FadeTransition, skipOffstage: false), findsWidgets);

      await tester.pumpAndSettle();
      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      await result;
    });

    testWidgets(
      'spatial predictive-back cancel uses the cancel token and curve',
      (tester) async {
        final navigatorKey = GlobalKey<NavigatorState>();

        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigatorKey,
            theme: AppTheme.lightTheme,
            home: const Text('root'),
          ),
        );
        final route = AppMaterialPageRoute<void>(
          page: const AppTransitionPage<void>(
            child: Text('spatial detail'),
            motion: AppRouteMotion.spatial,
          ),
        );
        final routeResult = navigatorKey.currentState!.push<void>(route);
        await tester.pumpAndSettle();

        route.handleStartBackGesture(progress: 0.5);
        expect(navigatorKey.currentState!.userGestureInProgress, isTrue);
        expect(route.animation!.value, closeTo(0.5, 0.001));

        route.handleCancelBackGesture();
        await tester.pump();
        await tester.pump(AppMotion.spatialBackCancel * 0.25);

        // The cancel curve is front-loaded. Half of the remaining controller
        // distance completes in 90 ms, so 45 ms should advance beyond a linear
        // interpolation without already completing the route.
        expect(route.animation!.value, greaterThan(0.75));
        expect(route.animation!.value, lessThan(1));
        expect(navigatorKey.currentState!.userGestureInProgress, isTrue);

        await tester.pump(AppMotion.spatialBackCancel * 0.25);
        await tester.pump(const Duration(milliseconds: 1));
        expect(route.animation!.value, 1);
        expect(navigatorKey.currentState!.userGestureInProgress, isFalse);

        navigatorKey.currentState!.pop();
        await tester.pumpAndSettle();
        await routeResult;
      },
    );

    testWidgets('classified routes shorten under reduced motion', (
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
      final navigatorKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          theme: AppTheme.lightTheme,
          home: const SizedBox.shrink(),
        ),
      );
      final route = AppMaterialPageRoute<void>(
        page: const AppTransitionPage<void>(
          child: Text('reduced detail'),
          motion: AppRouteMotion.media,
        ),
      );
      final routeResult = navigatorKey.currentState!.push<void>(route);
      await tester.pump();

      expect(route.transitionDuration, const Duration(milliseconds: 80));
      expect(route.reverseTransitionDuration, const Duration(milliseconds: 80));
      expect(
        tester
            .widgetList<HeroMode>(find.byType(HeroMode))
            .any((heroMode) => !heroMode.enabled),
        isTrue,
      );

      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      await routeResult;
    });

    test('themes keep native platform back transition builders', () {
      final builders = AppTheme.lightTheme.pageTransitionsTheme.builders;

      expect(
        builders[TargetPlatform.android],
        isA<PredictiveBackPageTransitionsBuilder>(),
      );
      expect(
        builders[TargetPlatform.iOS],
        isA<CupertinoPageTransitionsBuilder>(),
      );
    });

    testWidgets('go_router can push and pop classified app pages', (
      tester,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (_, state) => AppTransitionPage<void>(
              key: state.pageKey,
              name: state.uri.toString(),
              motion: AppRouteMotion.topLevel,
              child: const Text('root'),
            ),
          ),
          GoRoute(
            path: '/detail',
            pageBuilder: (_, state) => AppTransitionPage<void>(
              key: state.pageKey,
              name: state.uri.toString(),
              motion: AppRouteMotion.sharedElement,
              child: const Text('detail'),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
      expect(find.text('root'), findsOneWidget);

      final detailResult = router.push<void>('/detail');
      await tester.pumpAndSettle();
      expect(find.text('detail'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      await detailResult;
      expect(find.text('root'), findsOneWidget);
    });

    test('router and Android shell preserve predictive back contracts', () {
      final routerSource = File('lib/app/router.dart').readAsStringSync();
      final shellSource = File(
        'lib/app/bottom_nav_shell.dart',
      ).readAsStringSync();
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();

      expect(routerSource, contains('with MaterialRouteTransitionMixin<T>'));
      expect(routerSource, contains('AppRouteMotion.sharedElement'));
      expect(routerSource, contains('AppRouteMotion.spatial'));
      expect(shellSource, contains('canPop: isHomeBranch'));
      expect(shellSource, isNot(contains('SystemNavigator.pop')));
      expect(manifest, contains('android:enableOnBackInvokedCallback="true"'));
    });
  });
}
