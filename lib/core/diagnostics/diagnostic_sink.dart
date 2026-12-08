import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'diagnostic_envelope.dart';
import 'diagnostic_file_writer.dart';

abstract interface class DiagnosticSink {
  void add(DiagnosticEnvelope envelope);

  List<DiagnosticEnvelope> snapshot();

  Future<void> flush();
}

/// Bounded privacy-first release sink. Records are kept in a small in-memory
/// ring and appended as redacted NDJSON when a local file is configured.
class LocalDiagnosticRingBuffer implements DiagnosticSink {
  final int maxEntries;
  final int maxFileBytes;
  final Queue<DiagnosticEnvelope> _entries = Queue<DiagnosticEnvelope>();
  DiagnosticFileWriter? _fileWriter;
  Future<void> _writeTail = Future<void>.value();

  LocalDiagnosticRingBuffer({
    this.maxEntries = 200,
    this.maxFileBytes = 512 * 1024,
  }) : assert(maxEntries > 0),
       assert(maxFileBytes > 4096);

  void configurePath(String path) {
    _fileWriter = createDiagnosticFileWriter(path);
  }

  @override
  void add(DiagnosticEnvelope envelope) {
    _entries.addLast(envelope);
    while (_entries.length > maxEntries) {
      _entries.removeFirst();
    }
    final writer = _fileWriter;
    if (writer == null) return;
    _writeTail = _writeTail
        .then((_) => writer('${jsonEncode(envelope.toJson())}\n', maxFileBytes))
        .catchError((Object _, StackTrace _) {
          // Diagnostics must never become a second application failure.
        });
  }

  @override
  List<DiagnosticEnvelope> snapshot() =>
      List<DiagnosticEnvelope>.unmodifiable(_entries);

  @override
  Future<void> flush() => _writeTail;
}

abstract final class DiagnosticPipeline {
  static DiagnosticSink _sink = LocalDiagnosticRingBuffer();

  static DiagnosticSink get sink => _sink;

  static void install(DiagnosticSink sink) {
    _sink = sink;
  }

  static void record(DiagnosticEnvelope envelope) => _sink.add(envelope);

  static List<DiagnosticEnvelope> snapshot() => _sink.snapshot();

  static Future<void> flush() => _sink.flush();
}
