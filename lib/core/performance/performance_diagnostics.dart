import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Profile-safe, privacy-bounded performance evidence for Travel Archive.
///
/// This collector deliberately does not use `debugPrint`: the application
/// suppresses system logging outside debug builds to protect user data. All
/// records use stable operation/route classes, never entity ids, SQL text,
/// coordinates, paths, URLs, user prose, or provider payloads.
abstract final class PerformanceDiagnostics {
  static const int _maxEvents = 12000;
  static const int _maxFrameSamples = 3600;
  static const String reportFileName = 'memory_map_performance.json';

  static final Stopwatch _clock = Stopwatch();
  static final Queue<PerformanceEvent> _events = Queue<PerformanceEvent>();
  static final Queue<_FrameSample> _frames = Queue<_FrameSample>();
  static final Map<String, _Aggregate> _aggregates = <String, _Aggregate>{};
  static int _sequence = 0;
  static bool _bootstrapped = false;
  static bool _frameCallbackRegistered = false;
  static bool? _testEnabled;
  static String? _reportPath;
  static String _route = '/startup';
  static String _scenario = 'manual';
  static double _displayHz = 60;
  static Future<void> _writeTail = Future<void>.value();

  static bool get enabled => _testEnabled ?? (kDebugMode || kProfileMode);

  static String? get reportPath => _reportPath;

  static double get displayHz => _displayHz;

  static double get frameBudgetMs => 1000 / _displayHz;

  static void bootstrap({double? displayHz}) {
    if (!enabled || _bootstrapped) return;
    _bootstrapped = true;
    _clock.start();
    updateDisplayRefreshRate(
      displayHz ??
          (_testEnabled != null ? _displayHz : _platformDisplayRefreshRate()),
    );
    _record(
      category: 'session',
      name: 'bootstrap',
      phase: PerformancePhase.instant,
      fields: <String, Object?>{
        'buildMode': kProfileMode ? 'profile' : 'debug',
        'displayHz': _displayHz,
        'frameBudgetUs': (frameBudgetMs * 1000).round(),
      },
    );
    _registerFrameCallback();
  }

  static void configureReportPath(String path) {
    if (!enabled) return;
    bootstrap();
    _reportPath = path;
    instant('session', 'report_path_configured');
  }

  static void updateDisplayRefreshRate(double value) {
    if (!enabled || !value.isFinite || value < 30 || value > 240) return;
    _displayHz = value;
  }

  static void setScenario(String value) {
    if (!enabled) return;
    bootstrap();
    _scenario = _safeToken(value, fallback: 'manual');
    instant(
      'scenario',
      'changed',
      fields: <String, Object?>{'name': _scenario},
    );
  }

  static void routeChanged(String route, {required String navigation}) {
    if (!enabled) return;
    bootstrap();
    _route = sanitizeRoute(route);
    instant(
      'navigation',
      navigation,
      fields: <String, Object?>{'route': _route},
    );
  }

  static PerformanceSpan begin(
    String category,
    String name, {
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    if (!enabled) return PerformanceSpan.disabled();
    bootstrap();
    final safeCategory = _safeToken(category, fallback: 'other');
    final safeName = _safeToken(name, fallback: 'operation');
    final safeFields = _sanitizeFields(fields);
    final task = developer.TimelineTask(filterKey: 'memory_map.performance')
      ..start(
        '$safeCategory.$safeName',
        arguments: Map<String, Object?>.of(safeFields),
      );
    return PerformanceSpan._(
      category: safeCategory,
      name: safeName,
      startedUs: _clock.elapsedMicroseconds,
      task: task,
      startFields: safeFields,
    );
  }

  static Future<T> traceAsync<T>(
    String category,
    String name,
    Future<T> Function() operation, {
    Map<String, Object?> fields = const <String, Object?>{},
    Map<String, Object?> Function(T value)? resultFields,
  }) async {
    final span = begin(category, name, fields: fields);
    try {
      final value = await operation();
      span.finish(
        fields: resultFields?.call(value) ?? const <String, Object?>{},
      );
      return value;
    } catch (error) {
      span.finish(error: error);
      rethrow;
    }
  }

  static T traceSync<T>(
    String category,
    String name,
    T Function() operation, {
    Map<String, Object?> fields = const <String, Object?>{},
    Map<String, Object?> Function(T value)? resultFields,
  }) {
    final span = begin(category, name, fields: fields);
    try {
      final value = operation();
      span.finish(
        fields: resultFields?.call(value) ?? const <String, Object?>{},
      );
      return value;
    } catch (error) {
      span.finish(error: error);
      rethrow;
    }
  }

  static void instant(
    String category,
    String name, {
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    if (!enabled) return;
    bootstrap();
    final safeCategory = _safeToken(category, fallback: 'other');
    final safeName = _safeToken(name, fallback: 'event');
    final safeFields = _sanitizeFields(fields);
    developer.Timeline.instantSync(
      '$safeCategory.$safeName',
      arguments: Map<String, Object?>.of(safeFields),
    );
    _record(
      category: safeCategory,
      name: safeName,
      phase: PerformancePhase.instant,
      fields: safeFields,
    );
  }

  static void counter(
    String category,
    String name,
    num value, {
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    if (!enabled) return;
    bootstrap();
    _record(
      category: category,
      name: name,
      phase: PerformancePhase.counter,
      fields: <String, Object?>{...fields, 'value': value},
    );
  }

  static Future<void> flush({String reason = 'manual'}) {
    if (!enabled || _reportPath == null) return Future<void>.value();
    final safeReason = _safeToken(reason, fallback: 'manual');
    instant(
      'session',
      'flush',
      fields: <String, Object?>{'reason': safeReason},
    );
    final report = snapshot();
    final path = _reportPath!;
    _writeTail = _writeTail
        .then((_) async {
          final file = File(path);
          await file.parent.create(recursive: true);
          final temporary = File('$path.tmp');
          await temporary.writeAsString(jsonEncode(report), flush: true);
          if (await file.exists()) await file.delete();
          await temporary.rename(path);
        })
        .catchError((Object _, StackTrace _) {
          // Diagnostics must never become an application failure.
        });
    return _writeTail;
  }

  static Map<String, Object?> snapshot() {
    final frameSummary = _frameSummary();
    final aggregates = _aggregates.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return <String, Object?>{
      'schema': 1,
      'session': <String, Object?>{
        'buildMode': kProfileMode ? 'profile' : 'debug',
        'elapsedUs': _clock.elapsedMicroseconds,
        'displayHz': _displayHz,
        'frameBudgetUs': (frameBudgetMs * 1000).round(),
        'scenario': _scenario,
        'currentRoute': _route,
        'eventCapacity': _maxEvents,
        'droppedEvents': math.max(0, _sequence - _events.length),
      },
      'frames': frameSummary,
      'aggregates': <String, Object?>{
        for (final entry in aggregates) entry.key: entry.value.toJson(),
      },
      'events': _events.map((event) => event.toJson()).toList(growable: false),
    };
  }

  static Map<String, Object?> _frameSummary() {
    final uiValues = _frames.map((frame) => frame.uiUs).toList()..sort();
    final rasterValues = _frames.map((frame) => frame.rasterUs).toList()
      ..sort();
    final totalValues = _frames.map((frame) => frame.totalUs).toList()..sort();
    final budgetUs = (frameBudgetMs * 1000).round();
    return <String, Object?>{
      'sampleCount': _frames.length,
      'slowFrameCount': _frames
          .where((frame) => frame.worstUs > budgetUs)
          .length,
      'uiUs': _percentiles(uiValues),
      'rasterUs': _percentiles(rasterValues),
      'totalUs': _percentiles(totalValues),
    };
  }

  static Map<String, int> _percentiles(List<int> sorted) {
    int percentile(double p) {
      if (sorted.isEmpty) return 0;
      final index = ((sorted.length - 1) * p).round();
      return sorted[index.clamp(0, sorted.length - 1)];
    }

    return <String, int>{
      'p50': percentile(.50),
      'p90': percentile(.90),
      'p95': percentile(.95),
      'p99': percentile(.99),
      'worst': sorted.isEmpty ? 0 : sorted.last,
    };
  }

  static void _registerFrameCallback() {
    if (_frameCallbackRegistered) return;
    try {
      SchedulerBinding.instance.addTimingsCallback(_recordFrameTimings);
      _frameCallbackRegistered = true;
    } catch (_) {
      _frameCallbackRegistered = false;
    }
  }

  static void _recordFrameTimings(List<ui.FrameTiming> timings) {
    if (!enabled) return;
    final budgetUs = (frameBudgetMs * 1000).round();
    for (final timing in timings) {
      final sample = _FrameSample(
        uiUs: timing.buildDuration.inMicroseconds,
        rasterUs: timing.rasterDuration.inMicroseconds,
        totalUs: timing.totalSpan.inMicroseconds,
      );
      _frames.addLast(sample);
      while (_frames.length > _maxFrameSamples) {
        _frames.removeFirst();
      }
      if (sample.worstUs > budgetUs) {
        _record(
          category: 'frame',
          name: 'slow',
          phase: PerformancePhase.frame,
          durationUs: sample.worstUs,
          fields: <String, Object?>{
            'uiUs': sample.uiUs,
            'rasterUs': sample.rasterUs,
            'totalUs': sample.totalUs,
            'budgetUs': budgetUs,
          },
        );
      }
    }
  }

  static void _finishSpan(
    PerformanceSpan span, {
    required Map<String, Object?> fields,
    Object? error,
  }) {
    if (!enabled || !span._enabled || span._finished) return;
    span._finished = true;
    final finishFields = _sanitizeFields(<String, Object?>{
      ...span._startFields,
      ...fields,
      if (error != null) 'outcome': 'error',
      if (error != null) 'errorType': error.runtimeType.toString(),
    });
    span._task?.finish(arguments: Map<String, Object?>.of(finishFields));
    final durationUs = math.max(
      0,
      _clock.elapsedMicroseconds - span._startedUs,
    );
    _record(
      category: span._category,
      name: span._name,
      phase: PerformancePhase.complete,
      durationUs: durationUs,
      fields: finishFields,
    );
    final aggregate = _aggregates.putIfAbsent(
      '${span._category}.${span._name}',
      _Aggregate.new,
    );
    aggregate.add(durationUs, failed: error != null);
  }

  static void _record({
    required String category,
    required String name,
    required PerformancePhase phase,
    int? durationUs,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    final event = PerformanceEvent(
      sequence: ++_sequence,
      elapsedUs: _clock.elapsedMicroseconds,
      category: _safeToken(category, fallback: 'other'),
      name: _safeToken(name, fallback: 'event'),
      phase: phase,
      route: _route,
      scenario: _scenario,
      durationUs: durationUs,
      fields: _sanitizeFields(fields),
    );
    _events.addLast(event);
    while (_events.length > _maxEvents) {
      _events.removeFirst();
    }
  }

  static Map<String, Object?> _sanitizeFields(Map<String, Object?> input) {
    final result = <String, Object?>{};
    for (final entry in input.entries.take(24)) {
      final key = entry.key.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
      if (_sensitiveKey(key)) {
        result[key] = '<REDACTED>';
        continue;
      }
      final value = entry.value;
      if (value == null || value is bool || value is num) {
        result[key] = value;
      } else if (value is Enum) {
        result[key] = value.name;
      } else {
        result[key] = _safeToken(value.toString(), fallback: 'value', max: 96);
      }
    }
    return Map<String, Object?>.unmodifiable(result);
  }

  static bool _sensitiveKey(String key) {
    final separated = key
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (match) => '${match.group(1)}_${match.group(2)}',
        )
        .toLowerCase();
    final tokens = separated
        .split(RegExp(r'[^a-z0-9]+'))
        .where((token) => token.isNotEmpty);
    const sensitiveTokens = <String>{
      'id',
      'qid',
      'identity',
      'name',
      'title',
      'text',
      'note',
      'description',
      'query',
      'sql',
      'statement',
      'path',
      'file',
      'uri',
      'url',
      'latitude',
      'longitude',
      'coordinate',
      'token',
      'secret',
      'key',
      'user',
    };
    return tokens.any(sensitiveTokens.contains);
  }

  static String sanitizeRoute(String raw) {
    final uri = Uri.tryParse(raw);
    final segments =
        uri?.pathSegments ?? raw.split('/').where((e) => e.isNotEmpty);
    const staticSegments = <String>{
      'home',
      'globe',
      'memories',
      'nearby',
      'stats',
      'search',
      'country',
      'place',
      'map',
      'info',
      'poi',
      'memory',
      'edit',
      'new',
      'quick',
      'destination',
      'create-memory',
      'quick-memory',
      'settings',
      'about',
      'trash',
      'offline-maps',
      'on-this-day',
      'feed',
      'trips',
      'trip',
      'book',
      'travel-books',
      'gallery',
      'backup',
      'share-map',
      'import',
      'onboarding',
    };
    final safe = <String>[];
    for (final segment in segments) {
      safe.add(staticSegments.contains(segment) ? segment : ':id');
    }
    final keys = uri == null ? <String>[] : uri.queryParameters.keys.toList()
      ..sort();
    return '/${safe.join('/')}${keys.isEmpty ? '' : '?${keys.join('&')}'}';
  }

  static String _safeToken(
    String value, {
    required String fallback,
    int max = 64,
  }) {
    final safe = value
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9_.:/?-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    if (safe.isEmpty) return fallback;
    return safe.length <= max ? safe : safe.substring(0, max);
  }

  static double _platformDisplayRefreshRate() {
    for (final view in ui.PlatformDispatcher.instance.views) {
      final value = view.display.refreshRate;
      if (value.isFinite && value >= 30 && value <= 240) return value;
    }
    return 60;
  }

  @visibleForTesting
  static void resetForTesting({bool enabled = true, double displayHz = 60}) {
    if (_frameCallbackRegistered) {
      try {
        SchedulerBinding.instance.removeTimingsCallback(_recordFrameTimings);
      } catch (error) {
        assert(() {
          developer.log(
            'Performance callback was already detached during test reset.',
            name: 'memory_map.performance',
            error: error.runtimeType,
          );
          return true;
        }());
      }
    }
    _events.clear();
    _frames.clear();
    _aggregates.clear();
    _sequence = 0;
    _bootstrapped = false;
    _frameCallbackRegistered = false;
    _reportPath = null;
    _route = '/startup';
    _scenario = 'manual';
    _displayHz = displayHz;
    _testEnabled = enabled;
    _clock
      ..reset()
      ..stop();
  }

  @visibleForTesting
  static void recordFrameForTesting({
    required int uiUs,
    required int rasterUs,
    required int totalUs,
  }) {
    if (!enabled) return;
    bootstrap(displayHz: _displayHz);
    final sample = _FrameSample(
      uiUs: uiUs,
      rasterUs: rasterUs,
      totalUs: totalUs,
    );
    _frames.addLast(sample);
  }
}

enum PerformancePhase { instant, complete, counter, frame }

@immutable
class PerformanceEvent {
  final int sequence;
  final int elapsedUs;
  final String category;
  final String name;
  final PerformancePhase phase;
  final String route;
  final String scenario;
  final int? durationUs;
  final Map<String, Object?> fields;

  const PerformanceEvent({
    required this.sequence,
    required this.elapsedUs,
    required this.category,
    required this.name,
    required this.phase,
    required this.route,
    required this.scenario,
    required this.durationUs,
    required this.fields,
  });

  Map<String, Object?> toJson() => <String, Object?>{
    'seq': sequence,
    'elapsedUs': elapsedUs,
    'category': category,
    'name': name,
    'phase': phase.name,
    'route': route,
    'scenario': scenario,
    if (durationUs != null) 'durationUs': durationUs,
    if (fields.isNotEmpty) 'fields': fields,
  };
}

class PerformanceSpan {
  final bool _enabled;
  final String _category;
  final String _name;
  final int _startedUs;
  final developer.TimelineTask? _task;
  final Map<String, Object?> _startFields;
  bool _finished = false;

  PerformanceSpan._({
    required String category,
    required String name,
    required int startedUs,
    required developer.TimelineTask task,
    required Map<String, Object?> startFields,
  }) : _enabled = true,
       _category = category,
       _name = name,
       _startedUs = startedUs,
       _task = task,
       _startFields = startFields;

  PerformanceSpan.disabled()
    : _enabled = false,
      _category = '',
      _name = '',
      _startedUs = 0,
      _task = null,
      _startFields = const <String, Object?>{};

  void finish({
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
  }) => PerformanceDiagnostics._finishSpan(this, fields: fields, error: error);
}

class _FrameSample {
  final int uiUs;
  final int rasterUs;
  final int totalUs;
  const _FrameSample({
    required this.uiUs,
    required this.rasterUs,
    required this.totalUs,
  });

  int get worstUs => math.max(uiUs, rasterUs);
}

class _Aggregate {
  int count = 0;
  int failureCount = 0;
  int totalUs = 0;
  int worstUs = 0;
  final List<int> _samples = <int>[];

  void add(int durationUs, {required bool failed}) {
    count++;
    if (failed) failureCount++;
    totalUs += durationUs;
    worstUs = math.max(worstUs, durationUs);
    if (_samples.length < 512) _samples.add(durationUs);
  }

  Map<String, Object?> toJson() {
    final sorted = _samples.toList()..sort();
    int percentile(double p) => sorted.isEmpty
        ? 0
        : sorted[((sorted.length - 1) * p).round().clamp(0, sorted.length - 1)];
    return <String, Object?>{
      'count': count,
      'failureCount': failureCount,
      'averageUs': count == 0 ? 0 : totalUs ~/ count,
      'p50Us': percentile(.50),
      'p90Us': percentile(.90),
      'p95Us': percentile(.95),
      'p99Us': percentile(.99),
      'worstUs': worstUs,
    };
  }
}
