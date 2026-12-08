import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_display_regions.dart';
import 'package:travel_archive/app/design/app_window_class.dart';
import 'package:travel_archive/app/shell_bottom_chrome_metrics.dart';
import 'package:travel_archive/features/home/presentation/home_editorial_widgets.dart';

const _window = Size(841, 701);
const _book = ui.DisplayFeature(
  bounds: Rect.fromLTWH(410, 0, 21, 701),
  type: ui.DisplayFeatureType.hinge,
  state: ui.DisplayFeatureState.postureHalfOpened,
);
const _tabletop = ui.DisplayFeature(
  bounds: Rect.fromLTWH(0, 340, 841, 21),
  type: ui.DisplayFeatureType.hinge,
  state: ui.DisplayFeatureState.postureHalfOpened,
);

void main() {
  Future<void> pump(
    WidgetTester tester, {
    List<ui.DisplayFeature> features = const [],
    required Widget child,
  }) async {
    tester.view.physicalSize = _window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: _window, displayFeatures: features),
          child: child,
        ),
      ),
    );
  }

  testWidgets('right route metrics are 410x701; shell remains global', (
    tester,
  ) async {
    await pump(
      tester,
      features: [_book],
      child: _shell(const _Probe(name: 'route')),
    );
    final context = tester.element(find.byType(_Probe));
    expect(context.globalAppWindowMetrics.size, _window);
    expect(context.appWindowMetrics.size, const Size(410, 701));
    expect(context.appWindowMetrics.widthClass, AppWidthClass.compact);
    expect(context.adaptiveCapabilities.supportsGeneralTwoPane, isFalse);
    expect(context.appWindowMetrics.isLandscape, isFalse);
    expect(context.appWindowClass, AppWindowClass.compactPortrait);
    expect(
      ShellChromeScope.of(context).navigationMode,
      AppNavigationMode.sideRail,
    );
    expect(
      tester.getRect(find.byType(_Probe)),
      const Rect.fromLTWH(431, 0, 410, 701),
    );
    expect(tester.getRect(find.byType(_Probe)).overlaps(_book.bounds), isFalse);
  });

  testWidgets('nested route wrapper retains shell effective geometry', (
    tester,
  ) async {
    for (final feature in [_book, _tabletop]) {
      await pump(
        tester,
        features: [feature],
        child: _shell(const AppContinuousRegion(child: _Probe(name: 'route'))),
      );
      final context = tester.element(find.byType(_Probe));
      expect(
        context.appWindowMetrics.size,
        feature == _book ? const Size(410, 701) : const Size(745, 340),
      );
      expect(
        context.appWindowMetrics.size,
        tester.getSize(find.byType(_Probe)),
      );
      expect(
        tester.getRect(find.byType(_Probe)).overlaps(feature.bounds),
        isFalse,
      );
    }
  });

  testWidgets('multi-region children get independent continuous metrics', (
    tester,
  ) async {
    await pump(
      tester,
      features: [_book],
      child: _shell(
        const AppMultiRegionContent(
          primary: _Probe(name: 'right'),
          supporting: _Probe(name: 'left'),
        ),
        multi: true,
      ),
    );
    for (final name in ['left', 'right']) {
      final finder = find.byKey(ValueKey(name));
      final context = tester.element(finder);
      final rect = tester.getRect(finder);
      expect(context.globalAppWindowMetrics.size, _window);
      expect(context.appWindowMetrics.size, rect.size);
      expect(context.appWindowMetrics.width, name == 'left' ? 314 : 410);
      expect(context.adaptiveCapabilities.supportsGeneralTwoPane, isFalse);
      expect(AppMultiRegionScope.activeOf(context), isTrue);
      expect(AppRegionScope.of(context), [Offset.zero & rect.size]);
      expect(rect.overlaps(_book.bounds), isFalse);
    }
  });

  for (final feature in [
    _tabletop,
    const ui.DisplayFeature(
      bounds: Rect.fromLTWH(0, 340, 841, 0),
      type: ui.DisplayFeatureType.fold,
      state: ui.DisplayFeatureState.postureHalfOpened,
    ),
  ]) {
    testWidgets('tabletop ${feature.type} uses short effective height', (
      tester,
    ) async {
      await pump(
        tester,
        features: [feature],
        child: _shell(const _Probe(name: 'route')),
      );
      final context = tester.element(find.byType(_Probe));
      expect(context.globalAppWindowMetrics.height, 701);
      expect(
        context.appWindowMetrics.height,
        feature.bounds.height == 0 ? 361 : 340,
      );
      expect(context.appWindowMetrics.heightClass, AppHeightClass.compact);
      expect(context.adaptiveCapabilities.isShortWindow, isTrue);
      expect(context.adaptiveCapabilities.supportsGeneralTwoPane, isFalse);
      expect(
        context.appWindowMetrics.size,
        tester.getSize(find.byType(_Probe)),
      );
      expect(
        tester.getRect(find.byType(_Probe)).overlaps(feature.bounds),
        isFalse,
      );
      expect(
        ShellChromeScope.of(context).navigationMode,
        AppNavigationMode.sideRail,
      );
    });
  }

  for (final shell in [false, true]) {
    testWidgets('flat effective and global metrics agree shell=$shell', (
      tester,
    ) async {
      const probe = _Probe(name: 'route');
      await pump(
        tester,
        child: shell ? _shell(probe) : const AppContinuousRegion(child: probe),
      );
      final context = tester.element(find.byType(_Probe));
      final effective = context.appWindowMetrics;
      final global = context.globalAppWindowMetrics;
      expect(effective.size, global.size);
      expect(effective.size, _window);
      expect(effective.widthClass, global.widthClass);
      expect(effective.heightClass, global.heightClass);
      expect(effective.isLandscape, global.isLandscape);
      expect(context.adaptiveCapabilities.supportsGeneralTwoPane, isTrue);
    });
  }

  testWidgets('pushed continuous routes preserve all OS MediaQuery geometry', (
    tester,
  ) async {
    for (final feature in [_book, _tabletop]) {
      final media = MediaQueryData(
        size: _window,
        displayFeatures: [feature],
        padding: const EdgeInsets.fromLTRB(5, 24, 7, 0),
        viewPadding: const EdgeInsets.fromLTRB(5, 24, 7, 16),
        viewInsets: const EdgeInsets.only(bottom: 180),
        systemGestureInsets: const EdgeInsets.all(12),
      );
      await pump(
        tester,
        child: MediaQuery(
          data: media,
          child: const AppContinuousRegion(child: _Probe(name: 'route')),
        ),
      );
      final context = tester.element(find.byType(_Probe));
      expect(MediaQuery.of(context), media);
      expect(context.globalAppWindowMetrics.size, _window);
      expect(
        context.appWindowMetrics.size,
        feature == _book ? const Size(410, 701) : const Size(841, 340),
      );
      expect(context.appWindowMetrics.keyboardVisible, isTrue);
    }
  });

  testWidgets('retained navigator and both child States survive all postures', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final route = MaterialPageRoute<void>(
      builder: (_) => const AppMultiRegionContent(
        primary: _Probe(name: 'right'),
        supporting: _Probe(name: 'left'),
      ),
    );
    final navigator = Navigator(
      key: navigatorKey,
      onGenerateRoute: (_) => route,
    );
    NavigatorState? originalNavigator;
    State? rightState;
    State? leftState;
    for (final features in [
      <ui.DisplayFeature>[],
      [_book],
      [_tabletop],
      <ui.DisplayFeature>[],
    ]) {
      await pump(
        tester,
        features: features,
        child: _shell(navigator, multi: true),
      );
      await tester.pumpAndSettle();
      final right = find.byWidgetPredicate(
        (w) => w is _Probe && w.name == 'right',
      );
      final left = find.byWidgetPredicate(
        (w) => w is _Probe && w.name == 'left',
        skipOffstage: false,
      );
      originalNavigator ??= navigatorKey.currentState;
      rightState ??= tester.state(right);
      leftState ??= tester.state(left);
      expect(navigatorKey.currentState, same(originalNavigator));
      expect(tester.state(right), same(rightState));
      expect(tester.state(left), same(leftState));
      expect(find.byType(_Probe, skipOffstage: false), findsNWidgets(2));
      expect(ModalRoute.of(tester.element(right)), same(route));
      expect(
        (tester.state(right) as _ProbeState).observedSize,
        tester.element(right).appWindowMetrics.size,
      );
      expect(
        tester.element(right).appWindowMetrics.size,
        features.isEmpty
            ? _window
            : features.first == _book
            ? const Size(410, 701)
            : const Size(745, 340),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'Home real adaptive lead turns off normal two-pane in book region',
    (tester) async {
      const lead = HomeAdaptiveLead(
        primary: SizedBox(height: 60),
        supporting: SizedBox(height: 60),
      );
      for (final features in [
        <ui.DisplayFeature>[],
        [_book],
      ]) {
        await pump(tester, features: features, child: _shell(lead));
        final context = tester.element(find.byType(HomeAdaptiveLead));
        final flex = tester.widget<Flex>(
          find.byKey(const ValueKey('home-adaptive-lead')),
        );
        expect(
          context.adaptiveCapabilities.supportsGeneralTwoPane,
          features.isEmpty,
        );
        expect(
          flex.direction,
          features.isEmpty ? Axis.horizontal : Axis.vertical,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}

Widget _shell(Widget content, {bool multi = false}) => Builder(
  builder: (context) {
    final chrome = ShellChromeMetrics.fromMediaQuery(MediaQuery.of(context));
    return ShellChromeScope(
      metrics: chrome,
      child: AppRegionShell(
        navigation: const SizedBox.expand(),
        navigationWidth: chrome.leadingNavigationExtent,
        supportsMultipleRegions: multi,
        content: content,
      ),
    );
  },
);

class _Probe extends StatefulWidget {
  const _Probe({required this.name});
  final String name;
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  Size? observedSize;
  @override
  Widget build(BuildContext context) {
    // Register the real adaptive dependency so retained widgets rebuild when
    // only their effective region changes, even though MediaQuery.size does not.
    observedSize = context.appWindowMetrics.size;
    return SizedBox.expand(key: ValueKey(widget.name));
  }
}
