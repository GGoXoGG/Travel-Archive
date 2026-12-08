import 'package:flutter/foundation.dart';

import '../diagnostics/diagnostic_envelope.dart';
import '../diagnostics/diagnostic_sink.dart';

/// Narrow redaction helpers for provider diagnostics.
abstract final class ProviderLogSanitizer {
  static const redactedValue = '<REDACTED>';

  static final RegExp _namedValuePattern = RegExp(
    r'''(\b(?:api[_-]?key|apikey|key|token|access[_-]?token|username)\b["']?\s*(?:=|:|%3[dD])\s*["']?)([^&\s,;)\]}><"']+)''',
    caseSensitive: false,
  );
  static final RegExp _bearerPattern = RegExp(
    r'(\bbearer\s+)[A-Za-z0-9._~+/=-]+',
    caseSensitive: false,
  );

  static const Set<String> _sensitiveQueryNames = <String>{
    'key',
    'api_key',
    'apikey',
    'token',
    'access_token',
    'username',
  };

  /// Redacts common credential-bearing assignments without logging a fragment.
  static String redact(String input) {
    final withoutNamedValues = input.replaceAllMapped(
      _namedValuePattern,
      (match) => '${match.group(1)}$redactedValue',
    );
    return withoutNamedValues.replaceAllMapped(
      _bearerPattern,
      (match) => '${match.group(1)}$redactedValue',
    );
  }

  static Uri redactUri(Uri uri) {
    if (uri.queryParametersAll.isEmpty) return uri;
    final retainedPairs = <String>[];
    for (final entry in uri.queryParametersAll.entries) {
      final sensitive = _sensitiveQueryNames.contains(entry.key.toLowerCase());
      for (final value in entry.value) {
        retainedPairs.add(
          '${Uri.encodeQueryComponent(entry.key)}='
          '${Uri.encodeQueryComponent(sensitive ? redactedValue : value)}',
        );
      }
    }
    return uri.replace(query: retainedPairs.join('&'));
  }

  /// Returns a fixed endpoint class, never the full path or query string.
  static String endpointCategory(Uri uri) {
    final host = uri.host.toLowerCase();
    if (host == 'www.wikidata.org') return 'wikidata/api';
    if (host == 'commons.wikimedia.org' || host == 'upload.wikimedia.org') {
      return 'wikimedia/media';
    }
    if (host.endsWith('.wikipedia.org')) return 'wikipedia/api';
    return 'provider/other';
  }

  /// Produces a bounded category without including an exception message.
  static String errorCategory(Object error) {
    final text = error.toString();
    if (text.contains('Connection reset by peer')) return 'connection_reset';
    if (text.contains('SocketException')) return 'socket_exception';
    if (text.contains('ClientException')) return 'client_exception';
    if (text.contains('TimeoutException')) return 'timeout';
    if (text.contains('HttpException')) return 'http_exception';
    return error.runtimeType.toString();
  }

  /// Keeps actionable, application-authored validation messages while never
  /// dumping provider/SQLite exception payloads that may contain paths, SQL
  /// parameters, page JSON, or other user content.
  static String boundedErrorDetail(Object error, {int maxLength = 240}) {
    final raw = switch (error) {
      StateError() => error.message,
      ArgumentError() => error.message?.toString() ?? errorCategory(error),
      _ => errorCategory(error),
    };
    final safe = redact(raw.toString()).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (safe.length <= maxLength) return safe;
    return safe.substring(0, maxLength);
  }
}

/// Production-safe diagnostics. Callers provide only stable event codes and
/// bounded non-personal dimensions; arbitrary strings are intentionally not an
/// accepted API. Release builds emit nothing to Android/system logs.
abstract final class PrivacyDiagnostics {
  static final LocalDiagnosticRingBuffer _localSink =
      LocalDiagnosticRingBuffer();
  static bool _installed = false;

  static void installFlutterLogPolicy() {
    if (!_installed) {
      DiagnosticPipeline.install(_localSink);
      _installed = true;
    }
    debugPrint = (String? message, {int? wrapWidth}) {
      if (!kDebugMode || message == null) return;
      debugPrintSynchronously(message, wrapWidth: wrapWidth);
    };
  }

  /// Enables bounded, redacted persistence for release diagnostics. Failure to
  /// configure or write the file never blocks application startup.
  static void configureLocalSinkPath(String path) {
    _localSink.configurePath(path);
    DiagnosticPipeline.install(_localSink);
    _installed = true;
  }

  static List<DiagnosticEnvelope> snapshot() => DiagnosticPipeline.snapshot();

  static Future<void> flush() => DiagnosticPipeline.flush();

  static void error(
    String code,
    Object error,
    StackTrace? stackTrace, {
    String? operationId,
    String? route,
    String? lifecyclePhase,
    int? dataGeneration,
    int? ownerGeneration,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    assert(RegExp(r'^[a-z0-9_]{3,80}$').hasMatch(code));
    final envelope = DiagnosticEnvelope.fromError(
      code: code,
      error: error,
      stackTrace: stackTrace,
      operationId: operationId,
      route: route,
      lifecyclePhase: lifecyclePhase,
      dataGeneration: dataGeneration,
      ownerGeneration: ownerGeneration,
      context: context,
    );
    DiagnosticPipeline.record(envelope);

    if (!kDebugMode) return;
    final frames = (stackTrace?.toString() ?? '')
        .split('\n')
        .where((line) => line.contains('package:travel_archive/'))
        .take(8)
        .map(ProviderLogSanitizer.redact)
        .toList(growable: false);
    debugPrint(
      '[MM-ERROR] event=$code type=${error.runtimeType} '
      'category=${ProviderLogSanitizer.errorCategory(error)} '
      'fingerprint=${envelope.stackFingerprint} frames=${frames.length}',
    );
    for (final frame in frames) {
      debugPrint('[MM-ERROR-FRAME] $frame');
    }
  }

  static void event(String code, {String? provider, int? status, int? count}) {
    assert(RegExp(r'^[a-z0-9_]{3,80}$').hasMatch(code));
    if (!kDebugMode) return;
    final fields = <String>[
      'event=$code',
      if (provider != null) 'provider=$provider',
      if (status != null) 'status=$status',
      if (count != null) 'count=$count',
    ];
    debugPrint('[MM-DIAG] ${fields.join(' ')}');
  }
}
