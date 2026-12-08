import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/performance/map_performance_monitor.dart';

void main() {
  test('summary includes Phase B counters and handles empty frame timings', () {
    final monitor = MapPerformanceMonitor(
      screen: 'TravelPlace',
      mode: 'travelPlace',
      summaryInterval: const Duration(hours: 1),
    );

    monitor.recordPoiSourceUpdateRequested(featureCount: 2, payloadBytes: 100);
    monitor.recordPoiSourceUpdateSkipped();
    monitor.recordPoiSourceUpdateDeferred();
    monitor.recordSelectedPoiUpdateRequested();
    monitor.recordSelectedPoiUpdateApplied(const Duration(milliseconds: 1));
    monitor.recordStatusUpdateRequested();
    monitor.recordStatusUpdateApplied();
    monitor.recordQueryRenderedFeaturesTap();
    monitor.recordRendererBuild();
    monitor.recordNativePlanComputed();
    monitor.recordNativePlanSkipped();
    monitor.recordLabelPlanComputed();
    monitor.recordLabelPlanSkipped();
    monitor.recordHotLogSuppressed();
    monitor.recordHotLogSuppressed(2);
    monitor.recordCitySurfaceMapBodyBuild();

    final summary = monitor.debugSummaryLine();
    monitor.dispose();

    expect(summary, contains('frameTiming=unavailable'));
    expect(summary, contains('poiRequested=1'));
    expect(summary, contains('poiSkipped=1'));
    expect(summary, contains('poiDeferred=1'));
    expect(summary, contains('selectedRequested=1'));
    expect(summary, contains('selectedApplied=1'));
    expect(summary, contains('statusRequested=1'));
    expect(summary, contains('statusApplied=1'));
    expect(summary, contains('rendererBuildCount=1'));
    expect(summary, contains('nativePlanComputed=1'));
    expect(summary, contains('nativePlanSkipped=1'));
    expect(summary, contains('labelPlanComputed=1'));
    expect(summary, contains('labelPlanSkipped=1'));
    expect(summary, contains('hotLogSuppressed=3'));
    expect(summary, contains('citySurfaceMapBodyBuildCount=1'));
    expect(summary, contains('tapQueries=1'));
  });

  test('dispose is safe and idempotent', () {
    final monitor = MapPerformanceMonitor(
      screen: 'TravelPlace',
      mode: 'travelPlace',
      summaryInterval: const Duration(hours: 1),
    );

    monitor.dispose();
    monitor.dispose();

    expect(
      monitor.debugSummaryLine(finalSummary: true),
      contains('MapPerfSummary'),
    );
  });

  test('frame percentiles use a bounded rolling window', () {
    final monitor = MapPerformanceMonitor(
      screen: 'TravelPlace',
      mode: 'travelPlace',
      summaryInterval: const Duration(hours: 1),
    );

    monitor.debugRecordFrameTimings([
      for (var i = 0; i < 5; i++) _frameTiming(uiMs: 999, rasterMs: 999),
      for (var i = 0; i < 1200; i++) _frameTiming(uiMs: 1, rasterMs: 2),
    ]);

    final summary = monitor.debugSummaryLine();
    monitor.dispose();

    expect(summary, contains('frames=1205'));
    expect(summary, contains('frameWindow=1200'));
    expect(summary, contains('p99UiMs=1.00'));
    expect(summary, contains('p99RasterMs=2.00'));
    expect(summary, contains('slowFrames=5'));
    expect(summary, contains('worstMs=999.00'));
  });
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
