import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/diagnostics/diagnostic_envelope.dart';
import 'package:travel_archive/core/diagnostics/diagnostic_sink.dart';
import 'package:travel_archive/core/services/provider_log_sanitizer.dart';

void main() {
  test(
    'diagnostic envelope keeps stable evidence and redacts private context',
    () {
      StackTrace stack() => StackTrace.fromString(
        '#0 package:travel_archive/core/example.dart:10:2\n'
        '#1 file:///home/user/memory_map/lib/main.dart:20:4',
      );

      final first = DiagnosticEnvelope.fromError(
        code: 'phase3_failure',
        error: StateError('api_key=private-value'),
        stackTrace: stack(),
        operationId: 'operation-1',
        context: <String, Object?>{
          'stage': 'write',
          'latitude': 39.9,
          'filePath': '/home/user/memory_map/private/photo.jpg',
          'safeCount': 3,
          'provider': 'key=secret-value',
        },
        timestamp: DateTime.utc(2026, 7, 28),
      );
      final second = DiagnosticEnvelope.fromError(
        code: 'phase3_failure',
        error: StateError('different prose'),
        stackTrace: stack(),
        operationId: 'operation-1',
        timestamp: DateTime.utc(2026, 7, 28),
      );

      expect(first.stackFingerprint, second.stackFingerprint);
      expect(first.stackFingerprint, hasLength(20));
      expect(first.redactedContext['latitude'], '<REDACTED>');
      expect(first.redactedContext['filePath'], '<REDACTED>');
      expect(first.redactedContext['safeCount'], 3);
      expect(first.redactedContext['provider'], contains('<REDACTED>'));
      expect(first.toJson().toString(), isNot(contains('private-value')));
    },
  );

  test('privacy diagnostics publishes a redacted technical envelope', () {
    final sink = LocalDiagnosticRingBuffer(maxEntries: 4);
    DiagnosticPipeline.install(sink);

    PrivacyDiagnostics.error(
      'phase3_boundary_failure',
      StateError('token=private-value'),
      StackTrace.current,
      operationId: 'operation-7',
      dataGeneration: 3,
      context: const <String, Object?>{
        'provider': 'token=secret-value',
        'safeCount': 2,
      },
    );

    final envelope = sink.snapshot().single;
    expect(envelope.operationId, 'operation-7');
    expect(envelope.dataGeneration, 3);
    expect(envelope.redactedContext['provider'], contains('<REDACTED>'));
    expect(envelope.redactedContext['safeCount'], 2);
    expect(envelope.toJson().toString(), isNot(contains('private-value')));
  });

  test('local diagnostic sink remains bounded', () {
    final sink = LocalDiagnosticRingBuffer(maxEntries: 2);
    for (var i = 0; i < 3; i++) {
      sink.add(
        DiagnosticEnvelope.fromError(
          code: 'failure-$i',
          error: StateError('failure'),
          stackTrace: StackTrace.current,
          timestamp: DateTime.utc(2026, 7, 28, 0, 0, i),
        ),
      );
    }

    expect(sink.snapshot().map((entry) => entry.code), <String>[
      'failure-1',
      'failure-2',
    ]);
  });
}
