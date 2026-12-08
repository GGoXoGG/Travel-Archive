import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../../performance/performance_diagnostics.dart';

class MapPerformanceMonitor {
  // One default 10-second reporting interval at 120 Hz.
  static const int _frameSampleWindowSize = 1200;

  final String screen;
  final String mode;
  final double? deviceHz;
  final Duration summaryInterval;

  final Stopwatch _lifetime = Stopwatch()..start();
  final ListQueue<double> _uiFrameMs = ListQueue<double>(
    _frameSampleWindowSize,
  );
  final ListQueue<double> _rasterFrameMs = ListQueue<double>(
    _frameSampleWindowSize,
  );
  Timer? _summaryTimer;
  var _disposed = false;
  var _finalSummaryLogged = false;
  var _frameCallbackRegistered = false;

  int _frameCount = 0;
  int _slowFrameCount = 0;
  double _worstFrameMs = 0;
  int _styleLoadedCount = 0;
  Duration _styleLoadedTotal = Duration.zero;
  int _sourceLayerCreationCount = 0;
  Duration _sourceLayerCreationTotal = Duration.zero;
  int _poiSourceUpdateRequested = 0;
  int _poiSourceUpdateApplied = 0;
  int _poiSourceUpdateSkipped = 0;
  int _poiSourceUpdateDeferred = 0;
  Duration _poiSourceUpdateTotal = Duration.zero;
  int _lastPoiFeatureCount = 0;
  int _lastPoiPayloadBytes = 0;
  int _selectedPoiUpdateRequested = 0;
  int _selectedPoiUpdateApplied = 0;
  int _selectedPoiUpdateSkipped = 0;
  Duration _selectedPoiUpdateTotal = Duration.zero;
  int _statusUpdateRequested = 0;
  int _statusUpdateApplied = 0;
  int _statusUpdateSkipped = 0;
  int _queryRenderedFeaturesTapCount = 0;
  int _rendererBuildCount = 0;
  int _nativePlanComputed = 0;
  int _nativePlanSkipped = 0;
  int _labelPlanComputed = 0;
  int _labelPlanSkipped = 0;
  int _hotLogSuppressed = 0;
  int _citySurfaceMapBodyBuildCount = 0;
  int _cameraMoveCount = 0;
  int _cameraMoveBurstCount = 0;
  DateTime? _lastCameraMoveAt;

  MapPerformanceMonitor({
    required this.screen,
    required this.mode,
    this.deviceHz,
    this.summaryInterval = const Duration(seconds: 10),
  }) {
    if (PerformanceDiagnostics.enabled) {
      _registerFrameCallback();
      _summaryTimer = Timer.periodic(summaryInterval, (_) => logSummary());
    }
  }

  void recordStyleLoaded(Duration duration) {
    if (_disposed) return;
    _styleLoadedCount++;
    _styleLoadedTotal += _positive(duration);
  }

  void recordSourceLayerCreation(Duration duration) {
    if (_disposed) return;
    _sourceLayerCreationCount++;
    _sourceLayerCreationTotal += _positive(duration);
  }

  void recordPoiSourceUpdate({
    required Duration duration,
    required int featureCount,
    required int payloadBytes,
  }) {
    recordPoiSourceUpdateApplied(
      duration: duration,
      featureCount: featureCount,
      payloadBytes: payloadBytes,
    );
  }

  void recordPoiSourceUpdateRequested({
    required int featureCount,
    required int payloadBytes,
  }) {
    if (_disposed) return;
    _poiSourceUpdateRequested++;
    _lastPoiFeatureCount = math.max(0, featureCount);
    _lastPoiPayloadBytes = math.max(0, payloadBytes);
  }

  void recordPoiSourceUpdateApplied({
    required Duration duration,
    required int featureCount,
    required int payloadBytes,
  }) {
    if (_disposed) return;
    _poiSourceUpdateApplied++;
    _poiSourceUpdateTotal += _positive(duration);
    _lastPoiFeatureCount = math.max(0, featureCount);
    _lastPoiPayloadBytes = math.max(0, payloadBytes);
  }

  void recordPoiSourceUpdateSkipped() {
    if (_disposed) return;
    _poiSourceUpdateSkipped++;
  }

  void recordPoiSourceUpdateDeferred() {
    if (_disposed) return;
    _poiSourceUpdateDeferred++;
  }

  void recordSelectedPoiUpdate(Duration duration) {
    recordSelectedPoiUpdateApplied(duration);
  }

  void recordSelectedPoiUpdateRequested() {
    if (_disposed) return;
    _selectedPoiUpdateRequested++;
  }

  void recordSelectedPoiUpdateApplied(Duration duration) {
    if (_disposed) return;
    _selectedPoiUpdateApplied++;
    _selectedPoiUpdateTotal += _positive(duration);
  }

  void recordSelectedPoiUpdateSkipped() {
    if (_disposed) return;
    _selectedPoiUpdateSkipped++;
  }

  void recordStatusUpdateRequested() {
    if (_disposed) return;
    _statusUpdateRequested++;
  }

  void recordStatusUpdateApplied() {
    if (_disposed) return;
    _statusUpdateApplied++;
  }

  void recordStatusUpdateSkipped() {
    if (_disposed) return;
    _statusUpdateSkipped++;
  }

  void recordQueryRenderedFeaturesTap() {
    if (_disposed) return;
    _queryRenderedFeaturesTapCount++;
  }

  void recordRendererBuild() {
    if (_disposed) return;
    _rendererBuildCount++;
  }

  void recordNativePlanComputed() {
    if (_disposed) return;
    _nativePlanComputed++;
  }

  void recordNativePlanSkipped() {
    if (_disposed) return;
    _nativePlanSkipped++;
  }

  void recordLabelPlanComputed() {
    if (_disposed) return;
    _labelPlanComputed++;
  }

  void recordLabelPlanSkipped() {
    if (_disposed) return;
    _labelPlanSkipped++;
  }

  void recordHotLogSuppressed([int count = 1]) {
    if (_disposed || count <= 0) return;
    _hotLogSuppressed += count;
  }

  void recordCitySurfaceMapBodyBuild() {
    if (_disposed) return;
    _citySurfaceMapBodyBuildCount++;
  }

  void recordCameraMove() {
    if (_disposed) return;
    _cameraMoveCount++;
    final now = DateTime.now();
    final previous = _lastCameraMoveAt;
    if (previous == null ||
        now.difference(previous) > const Duration(milliseconds: 250)) {
      _cameraMoveBurstCount++;
    }
    _lastCameraMoveAt = now;
  }

  void logSummary() {
    if (_disposed) return;
    if (PerformanceDiagnostics.enabled) {
      PerformanceDiagnostics.instant(
        'map',
        'window_summary',
        fields: _performanceFields(finalSummary: false),
      );
    }
    if (kDebugMode) debugPrint(_summaryLine(finalSummary: false));
  }

  @visibleForTesting
  String debugSummaryLine({bool finalSummary = false}) {
    return _summaryLine(finalSummary: finalSummary);
  }

  @visibleForTesting
  void debugRecordFrameTimings(List<FrameTiming> timings) {
    _handleTimings(timings);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _summaryTimer?.cancel();
    _summaryTimer = null;
    if (_frameCallbackRegistered) {
      SchedulerBinding.instance.removeTimingsCallback(_handleTimings);
      _frameCallbackRegistered = false;
    }
    _logFinalSummary();
  }

  void _registerFrameCallback() {
    try {
      SchedulerBinding.instance.addTimingsCallback(_handleTimings);
      _frameCallbackRegistered = true;
    } catch (_) {
      _frameCallbackRegistered = false;
    }
  }

  void _handleTimings(List<FrameTiming> timings) {
    if (_disposed || timings.isEmpty) return;
    for (final timing in timings) {
      final uiMs = timing.buildDuration.inMicroseconds / 1000.0;
      final rasterMs = timing.rasterDuration.inMicroseconds / 1000.0;
      _frameCount++;
      _addFrameSample(_uiFrameMs, uiMs);
      _addFrameSample(_rasterFrameMs, rasterMs);
      final worst = math.max(uiMs, rasterMs);
      _worstFrameMs = math.max(_worstFrameMs, worst);
      if (worst > _slowFrameThresholdMs) _slowFrameCount++;
    }
  }

  void _logFinalSummary() {
    if (_finalSummaryLogged) return;
    _finalSummaryLogged = true;
    if (PerformanceDiagnostics.enabled) {
      PerformanceDiagnostics.instant(
        'map',
        'final_summary',
        fields: _performanceFields(finalSummary: true),
      );
    }
    if (kDebugMode) debugPrint(_summaryLine(finalSummary: true));
  }

  Map<String, Object?> _performanceFields({required bool finalSummary}) {
    final ui = _percentiles(_uiFrameMs);
    final raster = _percentiles(_rasterFrameMs);
    return <String, Object?>{
      'screenClass': screen,
      'mode': mode,
      'deviceHz': deviceHz ?? 0,
      'final': finalSummary,
      'elapsedMs': _lifetime.elapsedMilliseconds,
      'frames': _frameCount,
      'p50UiUs': (ui.p50 * 1000).round(),
      'p90UiUs': (ui.p90 * 1000).round(),
      'p95UiUs': (ui.p95 * 1000).round(),
      'p99UiUs': (ui.p99 * 1000).round(),
      'p50RasterUs': (raster.p50 * 1000).round(),
      'p90RasterUs': (raster.p90 * 1000).round(),
      'p95RasterUs': (raster.p95 * 1000).round(),
      'p99RasterUs': (raster.p99 * 1000).round(),
      'slowFrames': _slowFrameCount,
      'worstUs': (_worstFrameMs * 1000).round(),
      'styleLoadedCount': _styleLoadedCount,
      'sourceLayerCreationCount': _sourceLayerCreationCount,
      'poiFeatures': _lastPoiFeatureCount,
      'poiPayloadBytes': _lastPoiPayloadBytes,
      'poiRequested': _poiSourceUpdateRequested,
      'poiApplied': _poiSourceUpdateApplied,
      'poiSkipped': _poiSourceUpdateSkipped,
      'poiDeferred': _poiSourceUpdateDeferred,
      'selectedRequested': _selectedPoiUpdateRequested,
      'selectedApplied': _selectedPoiUpdateApplied,
      'selectedSkipped': _selectedPoiUpdateSkipped,
      'statusRequested': _statusUpdateRequested,
      'statusApplied': _statusUpdateApplied,
      'statusSkipped': _statusUpdateSkipped,
      'rendererBuilds': _rendererBuildCount,
      'nativePlanComputed': _nativePlanComputed,
      'nativePlanSkipped': _nativePlanSkipped,
      'labelPlanComputed': _labelPlanComputed,
      'labelPlanSkipped': _labelPlanSkipped,
      'cityMapBodyBuilds': _citySurfaceMapBodyBuildCount,
      'cameraMoves': _cameraMoveCount,
      'cameraMoveBursts': _cameraMoveBurstCount,
      'tapQueries': _queryRenderedFeaturesTapCount,
    };
  }

  String _summaryLine({required bool finalSummary}) {
    final ui = _percentiles(_uiFrameMs);
    final raster = _percentiles(_rasterFrameMs);
    final frameTiming = _uiFrameMs.isEmpty ? 'unavailable' : 'ok';
    return 'MapPerfSummary '
        'screen=$screen mode=$mode deviceHz=${deviceHz?.toStringAsFixed(0) ?? 'unknown'} '
        'final=$finalSummary frameTiming=$frameTiming '
        'elapsedMs=${_lifetime.elapsedMilliseconds} frames=$_frameCount '
        'frameWindow=${_uiFrameMs.length} '
        'p50UiMs=${_format(ui.p50)} p90UiMs=${_format(ui.p90)} '
        'p95UiMs=${_format(ui.p95)} p99UiMs=${_format(ui.p99)} '
        'p50RasterMs=${_format(raster.p50)} p90RasterMs=${_format(raster.p90)} '
        'p95RasterMs=${_format(raster.p95)} p99RasterMs=${_format(raster.p99)} '
        'slowFrames=$_slowFrameCount worstMs=${_format(_worstFrameMs)} '
        'styleLoadedCount=$_styleLoadedCount '
        'styleLoadedAvgMs=${_avgMs(_styleLoadedTotal, _styleLoadedCount)} '
        'sourceLayerCreationCount=$_sourceLayerCreationCount '
        'sourceLayerCreationAvgMs=${_avgMs(_sourceLayerCreationTotal, _sourceLayerCreationCount)} '
        'poiFeatures=$_lastPoiFeatureCount poiPayloadBytes=$_lastPoiPayloadBytes '
        'poiRequested=$_poiSourceUpdateRequested '
        'poiApplied=$_poiSourceUpdateApplied '
        'poiSkipped=$_poiSourceUpdateSkipped '
        'poiDeferred=$_poiSourceUpdateDeferred '
        'poiSourceUpdateAvgMs=${_avgMs(_poiSourceUpdateTotal, _poiSourceUpdateApplied)} '
        'selectedRequested=$_selectedPoiUpdateRequested '
        'selectedApplied=$_selectedPoiUpdateApplied '
        'selectedSkipped=$_selectedPoiUpdateSkipped '
        'selectedPoiUpdateAvgMs=${_avgMs(_selectedPoiUpdateTotal, _selectedPoiUpdateApplied)} '
        'statusRequested=$_statusUpdateRequested '
        'statusApplied=$_statusUpdateApplied '
        'statusSkipped=$_statusUpdateSkipped '
        'rendererBuildCount=$_rendererBuildCount '
        'nativePlanComputed=$_nativePlanComputed '
        'nativePlanSkipped=$_nativePlanSkipped '
        'labelPlanComputed=$_labelPlanComputed '
        'labelPlanSkipped=$_labelPlanSkipped '
        'hotLogSuppressed=$_hotLogSuppressed '
        'citySurfaceMapBodyBuildCount=$_citySurfaceMapBodyBuildCount '
        'cameraMoves=$_cameraMoveCount cameraMoveBursts=$_cameraMoveBurstCount '
        'tapQueries=$_queryRenderedFeaturesTapCount';
  }

  double get _slowFrameThresholdMs {
    final hz = deviceHz;
    if (hz == null || hz <= 0) return 16.7;
    return 1000.0 / hz;
  }

  static Duration _positive(Duration duration) {
    return duration.isNegative ? Duration.zero : duration;
  }

  static void _addFrameSample(ListQueue<double> samples, double value) {
    if (samples.length >= _frameSampleWindowSize) {
      samples.removeFirst();
    }
    samples.addLast(value);
  }

  static _FramePercentiles _percentiles(Iterable<double> values) {
    if (values.isEmpty) return const _FramePercentiles.zero();
    final sorted = values.toList(growable: false)..sort();
    return _FramePercentiles(
      p50: _percentile(sorted, 0.50),
      p90: _percentile(sorted, 0.90),
      p95: _percentile(sorted, 0.95),
      p99: _percentile(sorted, 0.99),
    );
  }

  static double _percentile(List<double> sorted, double percentile) {
    if (sorted.isEmpty) return 0;
    final index = ((sorted.length - 1) * percentile).round();
    return sorted[index.clamp(0, sorted.length - 1)];
  }

  static String _avgMs(Duration total, int count) {
    if (count <= 0) return '0.00';
    return _format(total.inMicroseconds / 1000.0 / count);
  }

  static String _format(double value) {
    if (!value.isFinite) return '0.00';
    return value.toStringAsFixed(2);
  }
}

class _FramePercentiles {
  final double p50;
  final double p90;
  final double p95;
  final double p99;

  const _FramePercentiles({
    required this.p50,
    required this.p90,
    required this.p95,
    required this.p99,
  });

  const _FramePercentiles.zero() : this(p50: 0, p90: 0, p95: 0, p99: 0);
}
