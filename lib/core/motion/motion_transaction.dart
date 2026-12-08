import 'package:flutter/foundation.dart';

import '../../app/design/app_motion_scheme.dart';
import '../performance/performance_diagnostics.dart';

enum MotionTransactionOutcome { committed, cancelled, interrupted, failed }

/// Lifecycle and telemetry owner for one visible transition.
///
/// The transaction never stores entity ids, coordinates or user content.
/// Callers provide stable screen/transition classes only.
class MotionTransaction {
  MotionTransaction._({
    required this.id,
    required this.name,
    required this.source,
    required this.target,
    required this.ownership,
    required this.generation,
    required PerformanceSpan span,
  }) : _span = span;

  final int id;
  final String name;
  final String source;
  final String target;
  final AppMotionOwnership ownership;
  final int generation;
  final PerformanceSpan _span;

  double _progress = 0;
  bool _finished = false;

  double get progress => _progress;
  bool get isFinished => _finished;

  void updateProgress(double value) {
    if (_finished) return;
    _progress = value.clamp(0.0, 1.0).toDouble();
  }

  void finish(
    MotionTransactionOutcome outcome, {
    double? releaseVelocity,
    Object? error,
  }) {
    if (_finished) return;
    _finished = true;
    _span.finish(
      error: error,
      fields: <String, Object?>{
        'motionId': id,
        'generation': generation,
        'outcome': outcome.name,
        'progressPermille': (_progress * 1000).round(),
        if (releaseVelocity != null && releaseVelocity.isFinite)
          'releaseVelocityMilli': (releaseVelocity * 1000).round(),
      },
    );
    MotionTransactionRegistry._finish(this);
  }
}

abstract final class MotionTransactionRegistry {
  static int _nextId = 0;
  static int _generation = 0;
  static final Map<int, MotionTransaction> _active = <int, MotionTransaction>{};

  static Iterable<MotionTransaction> get active => _active.values;

  static MotionTransaction begin({
    required String name,
    required String source,
    required String target,
    required AppMotionOwnership ownership,
  }) {
    final id = ++_nextId;
    final generation = ++_generation;
    final span = PerformanceDiagnostics.begin(
      'motion',
      name,
      fields: <String, Object?>{
        'motionId': id,
        'generation': generation,
        'source': source,
        'target': target,
        'ownership': ownership.name,
      },
    );
    final transaction = MotionTransaction._(
      id: id,
      name: name,
      source: source,
      target: target,
      ownership: ownership,
      generation: generation,
      span: span,
    );
    _active[id] = transaction;
    return transaction;
  }

  static void interruptAll({String? exceptName}) {
    for (final transaction in _active.values.toList(growable: false)) {
      if (transaction.name == exceptName) continue;
      transaction.finish(MotionTransactionOutcome.interrupted);
    }
  }

  static void _finish(MotionTransaction transaction) {
    _active.remove(transaction.id);
  }

  @visibleForTesting
  static void reset() {
    for (final transaction in _active.values.toList(growable: false)) {
      transaction.finish(MotionTransactionOutcome.interrupted);
    }
    _active.clear();
    _nextId = 0;
    _generation = 0;
  }
}
