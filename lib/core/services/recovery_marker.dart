import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';

/// Durable crash hints only. The database journal remains authoritative.
///
/// Markers are written *before* interruptible work starts so a process death
/// can only create a conservative false positive, never hide recoverable work.
class RecoveryMarker {
  static const _name = '.memory_map_recovery_required';
  static Future<Directory>? _documentsDirectory;

  static Future<Directory> _directory() =>
      _documentsDirectory ??= getApplicationDocumentsDirectory();

  static Future<File> _file() async =>
      File(p.join((await _directory()).path, _name));

  static Future<bool> exists() async => (await _file()).exists();

  static Future<void> write(String reason) async {
    final file = await _file();
    await file.writeAsString(
      '${DateTime.now().toUtc().toIso8601String()}\n$reason\n',
      flush: true,
    );
  }

  static Future<void> clear() async {
    final file = await _file();
    if (await file.exists()) await file.delete();
  }
}

/// Fast-path hint for startup operation recovery.
///
/// Android stores this in a tiny native SharedPreferences file, so a proven
/// clean startup can decide whether SQLite must be opened without first
/// resolving a Dart filesystem path. The database journal remains the only
/// authoritative recovery truth.
///
/// On platforms without the native channel the protocol intentionally never
/// becomes initialized, so startup falls back to the authoritative DB probe.
class OperationRecoveryMarker {
  static const MethodChannel _channel = MethodChannel('memory_map/performance');
  static bool? _knownRequired;
  static Future<void>? _markInFlight;

  static Future<bool> isRequired() async {
    final cached = _knownRequired;
    if (cached != null) return cached;
    try {
      final required =
          await _channel.invokeMethod<bool>('operationRecoveryMarkerRead') ??
          true;
      _knownRequired = required;
      return required;
    } on MissingPluginException {
      return true;
    }
  }

  static Future<void> markRequired() async {
    if (_knownRequired == true) return;
    final active = _markInFlight;
    if (active != null) return active;

    final operation = _commitRequired();
    _markInFlight = operation;
    try {
      await operation;
    } finally {
      if (identical(_markInFlight, operation)) _markInFlight = null;
    }
  }

  static Future<void> _commitRequired() async {
    try {
      final committed =
          await _channel.invokeMethod<bool>('operationRecoveryMarkerSet') ??
          false;
      if (!committed) {
        throw StateError(
          'Operation recovery marker was not durably committed.',
        );
      }
      _knownRequired = true;
    } on MissingPluginException {
      // Non-Android/test environments cannot advertise protocol readiness, so
      // they conservatively probe SQLite on every process start instead.
    }
  }

  static Future<void> clearRequired() async {
    try {
      final committed =
          await _channel.invokeMethod<bool>('operationRecoveryMarkerClear') ??
          false;
      if (committed) _knownRequired = false;
    } on MissingPluginException {
      // See [markRequired]. A missing protocol cannot produce a false clean.
    }
  }

  static Future<bool> isProtocolInitialized() async {
    try {
      return await _channel.invokeMethod<bool>(
            'operationRecoveryProtocolRead',
          ) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> markProtocolInitialized() async {
    try {
      await _channel.invokeMethod<bool>('operationRecoveryProtocolSet');
    } on MissingPluginException {
      // Leave the protocol logically uninitialized and keep probing SQLite.
    }
  }
}
