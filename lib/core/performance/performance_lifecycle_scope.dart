import 'dart:async';
import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'performance_diagnostics.dart';

/// Flushes profile evidence at lifecycle boundaries and samples process memory
/// at a deliberately low frequency to avoid perturbing frame measurements.
class PerformanceLifecycleScope extends StatefulWidget {
  final Widget child;

  const PerformanceLifecycleScope({super.key, required this.child});

  @override
  State<PerformanceLifecycleScope> createState() =>
      _PerformanceLifecycleScopeState();
}

class _PerformanceLifecycleScopeState extends State<PerformanceLifecycleScope>
    with WidgetsBindingObserver {
  Timer? _memoryTimer;
  PerformanceSpan? _pointerSpan;
  int _pointerGeneration = 0;
  PointerDeviceKind? _pointerKind;
  int _pointerButtons = 0;

  @override
  void initState() {
    super.initState();
    if (!PerformanceDiagnostics.enabled) return;
    WidgetsBinding.instance.addObserver(this);
    _memoryTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      PerformanceDiagnostics.counter(
        'memory',
        'rss_bytes',
        ProcessInfo.currentRss,
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!PerformanceDiagnostics.enabled) return;
    PerformanceDiagnostics.instant(
      'lifecycle',
      state.name,
      fields: <String, Object?>{'state': state.name},
    );
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(PerformanceDiagnostics.flush(reason: state.name));
    }
  }

  @override
  void dispose() {
    _memoryTimer?.cancel();
    _pointerSpan?.finish(fields: const <String, Object?>{'outcome': 'dispose'});
    if (PerformanceDiagnostics.enabled) {
      WidgetsBinding.instance.removeObserver(this);
      unawaited(PerformanceDiagnostics.flush(reason: 'scope_dispose'));
    }
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!PerformanceDiagnostics.enabled) return;
    _pointerSpan?.finish(
      fields: const <String, Object?>{'outcome': 'superseded'},
    );
    _pointerGeneration += 1;
    _pointerKind = event.kind;
    _pointerButtons = event.buttons;
  }

  void _onPointerEnd({required bool cancelled}) {
    if (!PerformanceDiagnostics.enabled || _pointerKind == null) return;
    _pointerGeneration += 1;
    final generation = _pointerGeneration;
    if (cancelled) {
      _pointerKind = null;
      _pointerButtons = 0;
      return;
    }
    _pointerSpan = PerformanceDiagnostics.begin(
      'input',
      'pointer_to_next_frame',
      fields: <String, Object?>{
        'pointerKind': _pointerKind!.name,
        'buttons': _pointerButtons,
      },
    );
    _pointerKind = null;
    _pointerButtons = 0;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      if (generation != _pointerGeneration) return;
      _pointerSpan?.finish(
        fields: const <String, Object?>{'outcome': 'next_frame'},
      );
      _pointerSpan = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!PerformanceDiagnostics.enabled) return widget.child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerUp: (_) => _onPointerEnd(cancelled: false),
      onPointerCancel: (_) => _onPointerEnd(cancelled: true),
      child: widget.child,
    );
  }
}
