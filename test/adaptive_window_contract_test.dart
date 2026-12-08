import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/shell_bottom_chrome_metrics.dart';

void main() {
  const windows = [
    Size(320, 568),
    Size(360, 800),
    Size(392, 850),
    Size(430, 932),
    Size(568, 320),
    Size(800, 360),
    Size(850, 392),
    Size(915, 412),
    Size(599, 900),
    Size(600, 900),
    Size(744, 1133),
    Size(768, 1024),
    Size(820, 1180),
    Size(839, 900),
    Size(840, 900),
    Size(841, 701),
    Size(1024, 640),
    Size(1024, 768),
    Size(1180, 820),
    Size(1199, 900),
    Size(1200, 900),
    Size(1280, 800),
    Size(1374, 866),
    Size(1599, 900),
    Size(1600, 900),
    Size(500, 900),
  ];
  for (final size in windows) {
    test('window and directional chrome $size', () {
      final media = MediaQueryData(size: size);
      final capabilities = AppAdaptiveCapabilities(
        AppWindowMetrics.fromMediaQuery(media),
      );
      final rail = size.width >= 600 && size.height >= 480;
      expect(capabilities.usesSideRail, rail);
      expect(
        capabilities.supportsGeneralTwoPane,
        size.width >= 840 && size.height >= 480,
      );
      expect(
        capabilities.supportsGeneralThreeRegion,
        size.width >= 1200 && size.height >= 480,
      );
      final chrome = ShellChromeMetrics.fromMediaQuery(media);
      expect(chrome.leadingNavigationExtent, rail ? 96 : 0);
      expect(chrome.bottomNavigationExtent, rail ? isZero : greaterThan(0));
    });
  }
  for (final role in AppContentRole.values) {
    testWidgets('content role $role respects local parent', (tester) async {
      tester.view.physicalSize = const Size(1800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppContentFrame(
            role: role,
            child: const SizedBox(
              width: double.infinity,
              key: ValueKey('content'),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('content'))).width,
        role.maxWidth.clamp(0, 1800),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
