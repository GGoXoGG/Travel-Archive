import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/shell_bottom_chrome_metrics.dart';

void main() {
  test('bottom chrome publishes its full visual footprint', () {
    final metrics = ShellBottomChromeMetrics.fromMediaQuery(
      const MediaQueryData(
        padding: EdgeInsets.only(bottom: 24),
        textScaler: TextScaler.linear(1),
      ),
    );

    expect(metrics.barHeight, 64);
    expect(metrics.createButtonDiameter, 56);
    expect(metrics.topProjection, 26);
    expect(metrics.navigationSurfaceBottomInset, 96);
    expect(metrics.protectedBottomInset, 140);
  });

  test('large text uses the accessible icon-led shell variant', () {
    final metrics = ShellBottomChromeMetrics.fromMediaQuery(
      const MediaQueryData(textScaler: TextScaler.linear(1.8)),
    );

    expect(metrics.barHeight, 96);
    expect(metrics.createButtonDiameter, 56);
    expect(metrics.topProjection, 28);
    expect(metrics.navigationSurfaceBottomInset, 104);
    expect(metrics.protectedBottomInset, 150);
  });

  test('short landscape phones use compact height at large text scales', () {
    final metrics = ShellBottomChromeMetrics.fromMediaQuery(
      const MediaQueryData(
        size: Size(800, 360),
        padding: EdgeInsets.only(bottom: 8),
        textScaler: TextScaler.linear(2),
      ),
    );

    expect(metrics.compactLandscape, isTrue);
    expect(metrics.barHeight, 96);
    expect(metrics.createButtonDiameter, 48);
    expect(metrics.topProjection, 0);
    expect(metrics.navigationSurfaceBottomInset, 108);
    expect(metrics.protectedBottomInset, 122);
  });
}
