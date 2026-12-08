import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

enum GlobeBridgeMessageType {
  countrySelect,
  countryCardOpen,
  countryCardInfo,
  countryCardClose,
  globeFirstFrame,
  atlasFrameRateMode,
}

extension on GlobeBridgeMessageType {
  String get wireName => switch (this) {
    GlobeBridgeMessageType.countrySelect => 'countrySelect',
    GlobeBridgeMessageType.countryCardOpen => 'countryCardOpen',
    GlobeBridgeMessageType.countryCardInfo => 'countryCardInfo',
    GlobeBridgeMessageType.countryCardClose => 'countryCardClose',
    GlobeBridgeMessageType.globeFirstFrame => 'globeFirstFrame',
    GlobeBridgeMessageType.atlasFrameRateMode => 'atlasFrameRateMode',
  };
}

@immutable
class GlobeBridgeMessage {
  final GlobeBridgeMessageType type;
  final Map<String, Object?> payload;

  const GlobeBridgeMessage({required this.type, required this.payload});

  String? get iso2 => payload['iso2'] as String?;
  String? get mode => payload['mode'] as String?;
  int? get viewportRevision {
    final raw = payload['viewportRevision'];
    if (raw is int) return raw;
    if (raw is num && raw.isFinite && raw == raw.roundToDouble()) {
      return raw.toInt();
    }
    return null;
  }
}

/// Validates the only JS-to-Dart command surface exposed by the Globe.
///
/// The WebView navigation policy guarantees a local trusted document. This
/// contract additionally binds every command to one mount session, rejects
/// unknown fields, and makes malformed input incapable of mutating app state.
class GlobeBridgeSession {
  static const int maxCommandBytes = 4 * 1024;
  static const int maxEventsPerSecond = 20;

  final String value;
  final DateTime Function() _now;
  final bool Function() _isCurrent;
  final List<DateTime> _recentEvents = <DateTime>[];

  GlobeBridgeSession._(this.value, this._now, this._isCurrent);

  factory GlobeBridgeSession.create({
    Random? random,
    DateTime Function()? now,
    bool Function()? isCurrent,
  }) {
    final secure = random ?? Random.secure();
    final bytes = List<int>.generate(32, (_) => secure.nextInt(256));
    return GlobeBridgeSession._(
      base64UrlEncode(bytes).replaceAll('=', ''),
      now ?? DateTime.now,
      isCurrent ?? () => true,
    );
  }

  GlobeBridgeMessage? validate(
    List<dynamic> args, {
    required GlobeBridgeMessageType expectedType,
  }) {
    if (!_isCurrent() || args.length != 1) return null;
    final raw = args.single;
    if (raw is! Map) return null;
    final encoded = _boundedJson(raw);
    if (encoded == null || encoded.length > maxCommandBytes) return null;

    final envelope = <String, Object?>{};
    for (final entry in raw.entries) {
      if (entry.key is! String) return null;
      envelope[entry.key as String] = entry.value;
    }
    const allowedEnvelopeKeys = <String>{
      'version',
      'session',
      'type',
      'payload',
    };
    if (envelope.keys.any((key) => !allowedEnvelopeKeys.contains(key))) {
      return null;
    }
    if (envelope['version'] != 1 ||
        envelope['session'] != value ||
        envelope['type'] != expectedType.wireName ||
        !_takeRateLimitSlot()) {
      return null;
    }

    final payload = envelope['payload'];
    if (payload is! Map) return null;
    final normalized = <String, Object?>{};
    for (final entry in payload.entries) {
      if (entry.key is! String) return null;
      normalized[entry.key as String] = entry.value;
    }
    if (!_isValidPayload(expectedType, normalized)) return null;
    return GlobeBridgeMessage(type: expectedType, payload: normalized);
  }

  bool _takeRateLimitSlot() {
    final now = _now().toUtc();
    _recentEvents.removeWhere(
      (event) => now.difference(event) >= const Duration(seconds: 1),
    );
    if (_recentEvents.length >= maxEventsPerSecond) return false;
    _recentEvents.add(now);
    return true;
  }

  static String? _boundedJson(Object value) {
    try {
      return jsonEncode(value);
    } catch (_) {
      return null;
    }
  }

  static bool _isValidPayload(
    GlobeBridgeMessageType type,
    Map<String, Object?> payload,
  ) {
    const noPayload = <GlobeBridgeMessageType>{
      GlobeBridgeMessageType.countryCardClose,
    };
    if (noPayload.contains(type)) return payload.isEmpty;
    if (type == GlobeBridgeMessageType.globeFirstFrame) {
      final revision = payload['viewportRevision'];
      return payload.length == 1 &&
          revision is num &&
          revision.isFinite &&
          revision == revision.roundToDouble() &&
          revision > 0;
    }
    if (type == GlobeBridgeMessageType.atlasFrameRateMode) {
      const allowedModes = <String>{'interactive', 'autoRotate', 'idle'};
      return payload.length == 1 &&
          payload['mode'] is String &&
          allowedModes.contains(payload['mode']);
    }
    return payload.length == 1 &&
        payload['iso2'] is String &&
        RegExp(r'^[A-Z]{2}$').hasMatch(payload['iso2']! as String);
  }
}
