import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Presentation handoffs observe the actual Atlas lifecycle, not a timer.
final atlasFrameSignalProvider = Provider<ValueNotifier<bool>>((ref) {
  final signal = ValueNotifier(false);
  ref.onDispose(signal.dispose);
  return signal;
});
