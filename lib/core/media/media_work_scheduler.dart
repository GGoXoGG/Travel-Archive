import 'dart:async';
import 'dart:isolate';

class MediaWorkSnapshot {
  final int queued;
  final int running;
  final int completed;
  final int failed;
  final int scheduledEstimatedBytes;

  const MediaWorkSnapshot({
    required this.queued,
    required this.running,
    required this.completed,
    required this.failed,
    required this.scheduledEstimatedBytes,
  });
}

typedef MediaWorkerFunction = FutureOr<Object?> Function(Object? message);
typedef MediaResultDecoder<T> = T Function(Object? result);

class MediaWorkRequest<T> {
  final Object? message;
  final MediaWorkerFunction worker;
  final MediaResultDecoder<T> decode;
  final int estimatedBytes;

  const MediaWorkRequest({
    required this.message,
    required this.worker,
    required this.decode,
    this.estimatedBytes = 1,
  });
}

abstract interface class MediaWorkExecutor {
  Future<T> run<T>(String key, MediaWorkRequest<T> request);
}

class InlineMediaWorkExecutor implements MediaWorkExecutor {
  const InlineMediaWorkExecutor();

  @override
  Future<T> run<T>(String key, MediaWorkRequest<T> request) async {
    final raw = await request.worker(request.message);
    return request.decode(raw);
  }
}

@pragma('vm:entry-point')
void _mediaWorkerMain(List<Object?> arguments) async {
  final sendPort = arguments[0]! as SendPort;
  final worker = arguments[1]! as MediaWorkerFunction;
  final message = arguments[2];
  try {
    final result = await worker(message);
    Isolate.exit(sendPort, <Object?>[true, result]);
  } catch (error, stackTrace) {
    Isolate.exit(sendPort, <Object?>[
      false,
      error.runtimeType.toString(),
      error.toString(),
      stackTrace.toString(),
    ]);
  }
}

class MediaWorkerException implements Exception {
  final String kind;
  final String message;
  final String remoteStackTrace;

  const MediaWorkerException({
    required this.kind,
    required this.message,
    required this.remoteStackTrace,
  });

  @override
  String toString() => 'MediaWorkerException($kind): $message';
}

/// Bounded scheduler for explicitly sendable worker messages.
///
/// The public contract does not accept an arbitrary zero-argument closure.
/// Callers provide a top-level/static worker tear-off plus a sendable message;
/// result decoding stays on the UI isolate. Running isolates are tracked and
/// killed on dispose, while queue and estimated-memory admission are bounded.
class MediaWorkScheduler implements MediaWorkExecutor {
  final int maxQueuedJobs;
  final int maxConcurrentJobs;
  final int maxScheduledEstimatedBytes;
  final StreamController<MediaWorkSnapshot> _snapshots =
      StreamController<MediaWorkSnapshot>.broadcast();
  final List<_QueuedMediaWork> _queue = <_QueuedMediaWork>[];
  final Map<int, _ActiveMediaWork> _active = <int, _ActiveMediaWork>{};
  final Set<Future<void>> _executions = <Future<void>>{};

  int _nextJobId = 0;
  int _running = 0;
  int _completed = 0;
  int _failed = 0;
  int _scheduledEstimatedBytes = 0;
  bool _disposed = false;

  MediaWorkScheduler({
    this.maxQueuedJobs = 32,
    this.maxConcurrentJobs = 1,
    this.maxScheduledEstimatedBytes = 128 * 1024 * 1024,
  }) : assert(maxQueuedJobs > 0),
       assert(maxConcurrentJobs > 0),
       assert(maxScheduledEstimatedBytes > 0);

  Stream<MediaWorkSnapshot> get snapshots => _snapshots.stream;

  MediaWorkSnapshot get snapshot => MediaWorkSnapshot(
    queued: _queue.length,
    running: _running,
    completed: _completed,
    failed: _failed,
    scheduledEstimatedBytes: _scheduledEstimatedBytes,
  );

  @override
  Future<T> run<T>(String key, MediaWorkRequest<T> request) {
    if (_disposed) {
      return Future<T>.error(StateError('Media work scheduler is disposed.'));
    }
    if (_queue.length >= maxQueuedJobs) {
      return Future<T>.error(StateError('Media work queue is full for $key.'));
    }
    final boundedBytes = request.estimatedBytes < 1
        ? 1
        : request.estimatedBytes;
    if (_scheduledEstimatedBytes + boundedBytes > maxScheduledEstimatedBytes) {
      return Future<T>.error(
        StateError('Media work memory budget exceeded for $key.'),
      );
    }

    final job = _QueuedMediaWork(
      id: ++_nextJobId,
      key: key,
      message: request.message,
      worker: request.worker,
      decode: (raw) => request.decode(raw),
      estimatedBytes: boundedBytes,
      completer: Completer<Object?>(),
    );
    _queue.add(job);
    _scheduledEstimatedBytes += boundedBytes;
    _emit();
    _drain();
    return job.completer.future.then<T>((value) => value as T);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;

    for (final job in _queue) {
      _releaseBudget(job.estimatedBytes);
      if (!job.completer.isCompleted) {
        job.completer.completeError(
          StateError('Media work scheduler disposed before ${job.key} ran.'),
        );
      }
    }
    _queue.clear();

    for (final active in _active.values.toList(growable: false)) {
      active.cancel(
        StateError('Media work scheduler disposed while ${active.key} ran.'),
      );
    }
    if (_executions.isNotEmpty) {
      await Future.wait(
        _executions.map(
          (future) => future.then<void>((_) {}, onError: (_, _) {}),
        ),
      );
    }
    _emit();
    await _snapshots.close();
  }

  void _drain() {
    while (!_disposed && _running < maxConcurrentJobs && _queue.isNotEmpty) {
      final job = _queue.removeAt(0);
      _running += 1;
      _emit();
      late final Future<void> execution;
      execution = _execute(job).whenComplete(() {
        _executions.remove(execution);
      });
      _executions.add(execution);
      unawaited(execution);
    }
  }

  Future<void> _execute(_QueuedMediaWork job) async {
    final resultPort = ReceivePort();
    final errorPort = ReceivePort();
    final exitPort = ReceivePort();
    final resultCompleter = Completer<Object?>();
    StreamSubscription<Object?>? resultSubscription;
    StreamSubscription<Object?>? errorSubscription;
    StreamSubscription<Object?>? exitSubscription;
    Isolate? isolate;
    Object? decoded;
    Object? failure;
    StackTrace? failureStackTrace;
    var completed = false;

    try {
      resultSubscription = resultPort.listen((message) {
        if (resultCompleter.isCompleted) return;
        final envelope = message as List<Object?>;
        if (envelope.first == true) {
          resultCompleter.complete(envelope.length > 1 ? envelope[1] : null);
          return;
        }
        resultCompleter.completeError(
          MediaWorkerException(
            kind: envelope.length > 1 ? '${envelope[1]}' : 'worker_error',
            message: envelope.length > 2 ? '${envelope[2]}' : 'Worker failed.',
            remoteStackTrace: envelope.length > 3 ? '${envelope[3]}' : '',
          ),
        );
      });
      errorSubscription = errorPort.listen((message) {
        if (resultCompleter.isCompleted) return;
        final values = message is List ? message : <Object?>[message];
        resultCompleter.completeError(
          MediaWorkerException(
            kind: 'isolate_error',
            message: values.isNotEmpty ? '${values[0]}' : 'Isolate failed.',
            remoteStackTrace: values.length > 1 ? '${values[1]}' : '',
          ),
        );
      });
      exitSubscription = exitPort.listen((_) {
        if (resultCompleter.isCompleted) return;
        // Result and exit use separate ports. Give the result one event turn
        // to arrive before treating the exit as an abnormal worker failure.
        Future<void>.delayed(Duration.zero).then((_) {
          if (resultCompleter.isCompleted) return;
          resultCompleter.completeError(
            const MediaWorkerException(
              kind: 'isolate_exited_without_result',
              message: 'Media isolate exited without a result envelope.',
              remoteStackTrace: '',
            ),
          );
        });
      });
      isolate = await Isolate.spawn<List<Object?>>(
        _mediaWorkerMain,
        <Object?>[resultPort.sendPort, job.worker, job.message],
        onError: errorPort.sendPort,
        onExit: exitPort.sendPort,
        errorsAreFatal: true,
        debugName: 'media:${job.key}',
      );
      if (_disposed) {
        isolate.kill(priority: Isolate.immediate);
        throw StateError(
          'Media work scheduler disposed while ${job.key} started.',
        );
      }

      final active = _ActiveMediaWork(
        key: job.key,
        isolate: isolate,
        resultCompleter: resultCompleter,
      );
      _active[job.id] = active;

      final value = await resultCompleter.future;
      decoded = job.decode(value);
      completed = true;
      _completed += 1;
    } catch (error, stackTrace) {
      _failed += 1;
      failure = error;
      failureStackTrace = stackTrace;
    } finally {
      _active.remove(job.id);
      isolate?.kill(priority: Isolate.immediate);
      await resultSubscription?.cancel();
      await errorSubscription?.cancel();
      await exitSubscription?.cancel();
      resultPort.close();
      errorPort.close();
      exitPort.close();
      _running -= 1;
      _releaseBudget(job.estimatedBytes);
      _emit();
      // Complete successful callers only after the scheduler state is
      // settled, so a completed Future never observes itself as still running.
      if (completed && !job.completer.isCompleted) {
        job.completer.complete(decoded);
      } else if (failure case final currentFailure?) {
        if (!job.completer.isCompleted) {
          job.completer.completeError(currentFailure, failureStackTrace);
        }
      }
      _drain();
    }
  }

  void _releaseBudget(int bytes) {
    _scheduledEstimatedBytes -= bytes;
    if (_scheduledEstimatedBytes < 0) _scheduledEstimatedBytes = 0;
  }

  void _emit() {
    if (!_snapshots.isClosed) _snapshots.add(snapshot);
  }
}

class _QueuedMediaWork {
  final int id;
  final String key;
  final Object? message;
  final MediaWorkerFunction worker;
  final Object? Function(Object? result) decode;
  final int estimatedBytes;
  final Completer<Object?> completer;

  const _QueuedMediaWork({
    required this.id,
    required this.key,
    required this.message,
    required this.worker,
    required this.decode,
    required this.estimatedBytes,
    required this.completer,
  });
}

class _ActiveMediaWork {
  final String key;
  final Isolate isolate;
  final Completer<Object?> resultCompleter;

  const _ActiveMediaWork({
    required this.key,
    required this.isolate,
    required this.resultCompleter,
  });

  void cancel(Object error) {
    isolate.kill(priority: Isolate.immediate);
    if (!resultCompleter.isCompleted) resultCompleter.completeError(error);
  }
}
