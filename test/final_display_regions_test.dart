import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_display_regions.dart';

void main() {
  const hinge = ui.DisplayFeature(
    bounds: Rect.fromLTWH(410, 0, 21, 701),
    type: ui.DisplayFeatureType.hinge,
    state: ui.DisplayFeatureState.postureHalfOpened,
  );
  test('both usable book regions are exposed exactly', () {
    final result = AppDisplayRegions.resolve(const Size(841, 701), [hinge]);
    expect(result.regions, const [
      Rect.fromLTWH(0, 0, 410, 701),
      Rect.fromLTWH(431, 0, 410, 701),
    ]);
  });
  test('flat fold does not discard usable space', () {
    const fold = ui.DisplayFeature(
      bounds: Rect.fromLTWH(410, 0, 0, 701),
      type: ui.DisplayFeatureType.fold,
      state: ui.DisplayFeatureState.postureFlat,
    );
    expect(AppDisplayRegions.resolve(const Size(841, 701), [fold]).regions, [
      const Rect.fromLTWH(0, 0, 841, 701),
    ]);
  });
  test('half-open zero-width vertical fold separates both regions', () {
    const fold = ui.DisplayFeature(
      bounds: Rect.fromLTWH(410, 0, 0, 701),
      type: ui.DisplayFeatureType.fold,
      state: ui.DisplayFeatureState.postureHalfOpened,
    );
    expect(
      AppDisplayRegions.resolve(const Size(841, 701), [fold]).regions,
      const [Rect.fromLTWH(0, 0, 410, 701), Rect.fromLTWH(410, 0, 431, 701)],
    );
  });
  for (final tabletop in [false, true]) {
    testWidgets('useful regions and navigation at tabletop=$tabletop', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(841, 701);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final feature = tabletop
          ? const ui.DisplayFeature(
              bounds: Rect.fromLTWH(0, 340, 841, 21),
              type: ui.DisplayFeatureType.hinge,
              state: ui.DisplayFeatureState.postureHalfOpened,
            )
          : hinge;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(841, 701),
              displayFeatures: [feature],
            ),
            child: const AppRegionShell(
              supportsMultipleRegions: true,
              navigationWidth: 96,
              navigation: ColoredBox(
                key: Key('navigation'),
                color: Colors.green,
              ),
              content: AppMultiRegionContent(
                primary: ColoredBox(key: Key('primary'), color: Colors.blue),
                supporting: ColoredBox(
                  key: Key('supporting'),
                  color: Colors.orange,
                ),
              ),
            ),
          ),
        ),
      );
      final primary = tester.getRect(find.byKey(const Key('primary')));
      final nav = tester.getRect(find.byKey(const Key('navigation')));
      expect(primary.overlaps(feature.bounds), isFalse);
      expect(nav.overlaps(feature.bounds), isFalse);
      if (!tabletop) {
        final supporting = tester.getRect(find.byKey(const Key('supporting')));
        expect(supporting, const Rect.fromLTWH(96, 0, 314, 701));
        expect(primary, const Rect.fromLTWH(431, 0, 410, 701));
        expect(supporting.overlaps(feature.bounds), isFalse);
        expect(nav.width + supporting.width + primary.width + 21, 841);
      } else {
        expect(nav.top, primary.top);
        expect(nav.bottom, primary.bottom);
        expect(primary.width, 745);
      }
    });
  }
  testWidgets('flat book flat retains content state and avoids hinge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(841, 701);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final contentKey = GlobalKey();
    State? original;
    for (final features in [
      <ui.DisplayFeature>[],
      [hinge],
      <ui.DisplayFeature>[],
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(841, 701),
              displayFeatures: features,
            ),
            child: AppRegionShell(
              navigationWidth: 96,
              navigation: const ColoredBox(
                key: Key('nav'),
                color: Colors.green,
              ),
              content: _Counter(key: contentKey),
            ),
          ),
        ),
      );
      original ??= tester.state(find.byType(_Counter));
      expect(tester.state(find.byType(_Counter)), same(original));
      if (features.isNotEmpty) {
        expect(
          tester.getRect(find.byKey(const Key('nav'))).overlaps(hinge.bounds),
          isFalse,
        );
        expect(
          tester.getRect(find.byType(_Counter)).overlaps(hinge.bounds),
          isFalse,
        );
      }
    }
  });
}

class _Counter extends StatefulWidget {
  const _Counter({super.key});
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  Widget build(BuildContext context) => const ColoredBox(color: Colors.blue);
}
