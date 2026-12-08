import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_window_class.dart';

void main() {
  test('classifies short landscape phones separately from tablets', () {
    expect(
      resolveAppWindowClass(const Size(800, 360)),
      AppWindowClass.compactLandscape,
    );
    expect(
      resolveAppWindowClass(const Size(915, 412)),
      AppWindowClass.compactLandscape,
    );
    expect(
      resolveAppWindowClass(const Size(1024, 600)),
      AppWindowClass.expanded,
    );
    expect(
      resolveAppWindowClass(const Size(1280, 900)),
      AppWindowClass.expanded,
    );
  });

  test('keeps existing portrait phone sizes in the portrait class', () {
    expect(
      resolveAppWindowClass(const Size(360, 800)),
      AppWindowClass.compactPortrait,
    );
    expect(
      resolveAppWindowClass(const Size(430, 932)),
      AppWindowClass.compactPortrait,
    );
  });

  testWidgets('publishes independent width height and keyboard signals', (
    tester,
  ) async {
    late AppWindowMetrics metrics;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(700, 450),
          viewInsets: EdgeInsets.only(bottom: 220),
        ),
        child: Builder(
          builder: (context) {
            metrics = context.appWindowMetrics;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(metrics.widthClass, AppWidthClass.medium);
    expect(metrics.heightClass, AppHeightClass.compact);
    expect(metrics.isLandscape, isTrue);
    expect(metrics.keyboardVisible, isTrue);
  });

  test('distinguishes large and extra-large widths', () {
    final large = AppWindowMetrics.fromMediaQuery(
      const MediaQueryData(size: Size(1200, 900)),
    );
    final extraLarge = AppWindowMetrics.fromMediaQuery(
      const MediaQueryData(size: Size(1600, 1000)),
    );

    expect(large.widthClass, AppWidthClass.large);
    expect(extraLarge.widthClass, AppWidthClass.extraLarge);
    expect(extraLarge.heightClass, AppHeightClass.expanded);
  });
}
