import 'dart:async';

/// Cancellation boundary for remote work owned by one POI detail surface.
///
/// Disk cache entries and host backoff remain shared, but queued requests,
/// Retry-After waits, and active abortable HTTP requests stop when the owning
/// surface is disposed.
class PoiContentRequestSession {
  final Completer<void> _cancelled = Completer<void>();

  bool get isCancelled => _cancelled.isCompleted;
  Future<void> get whenCancelled => _cancelled.future;

  void cancel() {
    if (!_cancelled.isCompleted) _cancelled.complete();
  }

  Future<bool> wait(
    Duration duration, {
    Future<void> Function(Duration)? delay,
  }) async {
    if (isCancelled) return false;
    await Future.any<void>([
      (delay ?? Future<void>.delayed)(duration),
      whenCancelled,
    ]);
    return !isCancelled;
  }
}
