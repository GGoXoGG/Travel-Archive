import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Privacy-bounded technical context. Domain/UI state must not depend on this
/// model; it exists only at diagnostic boundaries.
@immutable
class DiagnosticEnvelope {
  final String code;
  final String errorType;
  final String stackFingerprint;
  final String? operationId;
  final String? route;
  final String? lifecyclePhase;
  final int? dataGeneration;
  final int? ownerGeneration;
  final Map<String, Object?> redactedContext;
  final DateTime timestamp;

  const DiagnosticEnvelope({
    required this.code,
    required this.errorType,
    required this.stackFingerprint,
    required this.timestamp,
    this.operationId,
    this.route,
    this.lifecyclePhase,
    this.dataGeneration,
    this.ownerGeneration,
    this.redactedContext = const <String, Object?>{},
  });

  factory DiagnosticEnvelope.fromError({
    required String code,
    required Object error,
    required StackTrace? stackTrace,
    String? operationId,
    String? route,
    String? lifecyclePhase,
    int? dataGeneration,
    int? ownerGeneration,
    Map<String, Object?> context = const <String, Object?>{},
    DateTime? timestamp,
  }) {
    final safeFrames = _safeFrames(stackTrace);
    final fingerprintInput = <String>[
      error.runtimeType.toString(),
      ...safeFrames.take(6),
    ].join('|');
    return DiagnosticEnvelope(
      code: code,
      errorType: error.runtimeType.toString(),
      stackFingerprint: sha256
          .convert(utf8.encode(fingerprintInput))
          .toString()
          .substring(0, 20),
      operationId: _safeToken(operationId),
      route: _safeToken(route),
      lifecyclePhase: _safeToken(lifecyclePhase),
      dataGeneration: dataGeneration,
      ownerGeneration: ownerGeneration,
      redactedContext: _sanitizeContext(context),
      timestamp: (timestamp ?? DateTime.now()).toUtc(),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'code': code,
    'errorType': errorType,
    'stackFingerprint': stackFingerprint,
    if (operationId != null) 'operationId': operationId,
    if (route != null) 'route': route,
    if (lifecyclePhase != null) 'lifecyclePhase': lifecyclePhase,
    if (dataGeneration != null) 'dataGeneration': dataGeneration,
    if (ownerGeneration != null) 'ownerGeneration': ownerGeneration,
    if (redactedContext.isNotEmpty) 'context': redactedContext,
    'timestamp': timestamp.toIso8601String(),
  };

  static List<String> _safeFrames(StackTrace? stackTrace) {
    final raw = stackTrace?.toString() ?? '';
    return raw
        .split('\n')
        .where((line) => line.contains('package:travel_archive/'))
        .take(12)
        .map(_redact)
        .map(_removeAbsolutePath)
        .toList(growable: false);
  }

  static String _redact(String input) {
    var output = input.replaceAllMapped(
      RegExp(
        r'''(\b(?:api[_-]?key|apikey|key|token|access[_-]?token|username)\b["']?\s*(?:=|:|%3[dD])\s*["']?)([^&\s,;)\]}><"']+)''',
        caseSensitive: false,
      ),
      (match) => '${match.group(1)}<REDACTED>',
    );
    output = output.replaceAllMapped(
      RegExp(r'(\bbearer\s+)[A-Za-z0-9._~+/=-]+', caseSensitive: false),
      (match) => '${match.group(1)}<REDACTED>',
    );
    return output;
  }

  static String _removeAbsolutePath(String value) => value.replaceAll(
    RegExp(r'(?:file:)?/{1,3}[^\s)]+/memory_map/'),
    'package:travel_archive/',
  );

  static String? _safeToken(String? value) {
    final normalized = value?.trim();
    if (normalized == null || normalized.isEmpty) return null;
    final redacted = _redact(normalized);
    return redacted.length <= 120 ? redacted : redacted.substring(0, 120);
  }

  static Map<String, Object?> _sanitizeContext(Map<String, Object?> input) {
    final output = <String, Object?>{};
    for (final entry in input.entries.take(16)) {
      final key = entry.key.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
      if (_isSensitiveContextKey(key)) {
        output[key] = '<REDACTED>';
        continue;
      }
      final value = entry.value;
      if (value == null || value is num || value is bool) {
        output[key] = value;
      } else if (value is Enum) {
        output[key] = value.name;
      } else {
        final safe = _removeAbsolutePath(_redact(value.toString()));
        output[key] = safe.length <= 160 ? safe : safe.substring(0, 160);
      }
    }
    return Map<String, Object?>.unmodifiable(output);
  }

  static bool _isSensitiveContextKey(String key) {
    final normalized = key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return const <String>[
      'apikey',
      'token',
      'secret',
      'password',
      'credential',
      'authorization',
      'bearer',
      'latitude',
      'longitude',
      'coordinate',
      'note',
      'description',
      'title',
      'text',
      'path',
      'file',
      'uri',
      'url',
      'user',
    ].any(normalized.contains);
  }
}
