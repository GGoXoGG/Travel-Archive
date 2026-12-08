import 'dart:async';

/// Shares one in-flight load and retains only successful completions.
///
/// A failed attempt is removed immediately, so a later caller performs a real
/// retry instead of receiving a process-lifetime poisoned Future.
class SuccessOnlyAsyncCache<T> {
  Future<T>? _cached;

  Future<T> load(FutureOr<T> Function() loader) {
    final existing = _cached;
    if (existing != null) return existing;

    late final Future<T> attempt;
    attempt = Future<T>.sync(loader).then(
      (value) => value,
      onError: (Object error, StackTrace stackTrace) {
        if (identical(_cached, attempt)) {
          _cached = null;
        }
        Error.throwWithStackTrace(error, stackTrace);
      },
    );
    _cached = attempt;
    return attempt;
  }

  void clear() {
    _cached = null;
  }
}
