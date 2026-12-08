import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'performance_diagnostics.dart';

/// Lightweight frame-timing collector for route, Hero and sheet motion.
///
/// It is intentionally independent from map instrumentation: the map monitor
/// remains the source for renderer/source/camera counters, while this monitor
/// records app-wide UI and raster pacing during profile/debug validation.
class MotionPerformanceMonitor {
  static const _windowSize = 600;

  MotionPerformanceMonitor({this.targetHz = 60});

  final double targetHz;
  final ListQueue<double> _uiSamples = ListQueue<double>(_windowSize);
  final ListQueue<double> _rasterSamples = ListQueue<double>(_windowSize);
  int _frameCount = 0;
  int _slowFrameCount = 0;
  double _worstFrameMs = 0;

  double get frameBudgetMs => 1000 / targetHz;

  void recordTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      final uiMs = timing.buildDuration.inMicroseconds / 1000.0;
      final rasterMs = timing.rasterDuration.inMicroseconds / 1000.0;
      _add(_uiSamples, uiMs);
      _add(_rasterSamples, rasterMs);
      _frameCount++;
      final frameMs = math.max(uiMs, rasterMs);
      _worstFrameMs = math.max(_worstFrameMs, frameMs);
      if (frameMs > frameBudgetMs) _slowFrameCount++;
    }
  }

  MotionFrameSummary get summary => MotionFrameSummary(
    targetHz: targetHz,
    frameCount: _frameCount,
    slowFrameCount: _slowFrameCount,
    worstFrameMs: _worstFrameMs,
    ui: MotionFramePercentiles.from(_uiSamples),
    raster: MotionFramePercentiles.from(_rasterSamples),
  );

  static void _add(ListQueue<double> samples, double value) {
    if (samples.length >= _windowSize) samples.removeFirst();
    samples.addLast(value);
  }
}

@immutable
class MotionFramePercentiles {
  final double p50;
  final double p90;
  final double p95;
  final double p99;

  const MotionFramePercentiles({
    required this.p50,
    required this.p90,
    required this.p95,
    required this.p99,
  });

  factory MotionFramePercentiles.from(Iterable<double> values) {
    final sorted = values.toList(growable: false)..sort();
    if (sorted.isEmpty) {
      return const MotionFramePercentiles(p50: 0, p90: 0, p95: 0, p99: 0);
    }
    return MotionFramePercentiles(
      p50: _percentile(sorted, 0.50),
      p90: _percentile(sorted, 0.90),
      p95: _percentile(sorted, 0.95),
      p99: _percentile(sorted, 0.99),
    );
  }

  static double _percentile(List<double> values, double percentile) {
    final index = ((values.length - 1) * percentile).round();
    return values[index.clamp(0, values.length - 1)];
  }
}

@immutable
class MotionFrameSummary {
  final double targetHz;
  final int frameCount;
  final int slowFrameCount;
  final double worstFrameMs;
  final MotionFramePercentiles ui;
  final MotionFramePercentiles raster;

  const MotionFrameSummary({
    required this.targetHz,
    required this.frameCount,
    required this.slowFrameCount,
    required this.worstFrameMs,
    required this.ui,
    required this.raster,
  });

  double get budgetMs => 1000 / targetHz;

  String toDiagnosticLine() =>
      'MotionPerfSummary '
      'targetHz=${targetHz.toStringAsFixed(0)} '
      'budgetMs=${budgetMs.toStringAsFixed(2)} frames=$frameCount '
      'p50UiMs=${ui.p50.toStringAsFixed(2)} '
      'p90UiMs=${ui.p90.toStringAsFixed(2)} '
      'p95UiMs=${ui.p95.toStringAsFixed(2)} '
      'p99UiMs=${ui.p99.toStringAsFixed(2)} '
      'p50RasterMs=${raster.p50.toStringAsFixed(2)} '
      'p90RasterMs=${raster.p90.toStringAsFixed(2)} '
      'p95RasterMs=${raster.p95.toStringAsFixed(2)} '
      'p99RasterMs=${raster.p99.toStringAsFixed(2)} '
      'slowFrames=$slowFrameCount worstMs=${worstFrameMs.toStringAsFixed(2)}';

  Map<String, Object?> toDiagnosticFields() => <String, Object?>{
    'targetHz': targetHz,
    'budgetUs': (budgetMs * 1000).round(),
    'frames': frameCount,
    'p50UiUs': (ui.p50 * 1000).round(),
    'p90UiUs': (ui.p90 * 1000).round(),
    'p95UiUs': (ui.p95 * 1000).round(),
    'p99UiUs': (ui.p99 * 1000).round(),
    'p50RasterUs': (raster.p50 * 1000).round(),
    'p90RasterUs': (raster.p90 * 1000).round(),
    'p95RasterUs': (raster.p95 * 1000).round(),
    'p99RasterUs': (raster.p99 * 1000).round(),
    'slowFrames': slowFrameCount,
    'worstUs': (worstFrameMs * 1000).round(),
  };
}

/// Registers frame collection only in debug/profile modes. It adds no release
/// callback and is disposed with the app tree, so it cannot retain a route or
/// animation controller after teardown.
class MotionPerformanceScope extends StatefulWidget {
  final Widget child;

  /// Optional explicit budget for deterministic tests/benchmarks. Production
  /// debug/profile instrumentation defaults to the actual display refresh rate.
  final double? targetHz;
  final Duration summaryInterval;

  const MotionPerformanceScope({
    super.key,
    required this.child,
    this.targetHz,
    this.summaryInterval = const Duration(seconds: 10),
  });

  @override
  State<MotionPerformanceScope> createState() => _MotionPerformanceScopeState();
}

class _MotionPerformanceScopeState extends State<MotionPerformanceScope> {
  late final MotionPerformanceMonitor _monitor;
  Timer? _timer;
  var _registered = false;

  @override
  void initState() {
    super.initState();
    final displayHz = _resolvedDisplayRefreshRate();
    _monitor = MotionPerformanceMonitor(targetHz: widget.targetHz ?? displayHz);
    PerformanceDiagnostics.updateDisplayRefreshRate(_monitor.targetHz);
    if (kDebugMode || kProfileMode) {
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
      _registered = true;
      _timer = Timer.periodic(widget.summaryInterval, (_) {
        final summary = _monitor.summary;
        PerformanceDiagnostics.instant(
          'frame',
          'window_summary',
          fields: summary.toDiagnosticFields(),
        );
        if (kDebugMode) debugPrint(summary.toDiagnosticLine());
      });
    }
  }

  @visibleForTesting
  static double resolveDisplayRefreshRate(Iterable<double?> candidates) {
    for (final candidate in candidates) {
      if (candidate != null && candidate.isFinite && candidate >= 30) {
        return candidate;
      }
    }
    return 60;
  }

  double _resolvedDisplayRefreshRate() {
    final views = ui.PlatformDispatcher.instance.views;
    return resolveDisplayRefreshRate(
      views.map((view) => view.display.refreshRate),
    );
  }

  void _onTimings(List<FrameTiming> timings) => _monitor.recordTimings(timings);

  @override
  void dispose() {
    _timer?.cancel();
    if (_registered) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
