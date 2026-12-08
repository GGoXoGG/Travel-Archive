import 'package:flutter/foundation.dart';

import '../services/provider_log_sanitizer.dart';

final Map<String, int> _citySurfaceV2LastLogAt = <String, int>{};

void citySurfaceV2Log(String message) {
  if (kDebugMode || kProfileMode) {
    debugPrint('[CitySurfaceV2] ${ProviderLogSanitizer.redact(message)}');
  }
}

void citySurfaceV2LogThrottled(
  String key,
  String Function() message, {
  Duration minInterval = const Duration(milliseconds: 750),
}) {
  if (!kDebugMode && !kProfileMode) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  final last = _citySurfaceV2LastLogAt[key];
  if (last != null && now - last < minInterval.inMilliseconds) return;
  _citySurfaceV2LastLogAt[key] = now;
  debugPrint('[CitySurfaceV2] ${ProviderLogSanitizer.redact(message())}');
}
