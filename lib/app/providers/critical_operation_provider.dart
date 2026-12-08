import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppCriticalOperationKind { backup, restore, travelBookExport }

@immutable
class AppCriticalOperation {
  final int id;
  final AppCriticalOperationKind kind;
  final String title;
  final String detail;
  final double progress;
  final VoidCallback? onCancel;

  const AppCriticalOperation({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    required this.progress,
    required this.onCancel,
  });

  bool get isCancellable => onCancel != null;
}

/// A short-lived ownership token for a full-screen critical operation.
///
/// Only the caller that started an operation can update or finish it, so a
/// late callback from an old backup/export can never hide a newer operation.
class AppCriticalOperationLease {
  final AppCriticalOperationController _controller;
  final int _id;
  bool _closed = false;

  AppCriticalOperationLease._(this._controller, this._id);

  void update({String? detail, double? progress}) {
    if (_closed) return;
    _controller.update(_id, detail: detail, progress: progress);
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _controller.finish(_id);
  }
}

class AppCriticalOperationController extends Notifier<AppCriticalOperation?> {
  var _nextId = 0;

  @override
  AppCriticalOperation? build() => null;

  AppCriticalOperationLease begin({
    required AppCriticalOperationKind kind,
    required String title,
    required String detail,
    double progress = 0,
    VoidCallback? onCancel,
  }) {
    if (state != null) {
      throw StateError('A critical application operation is already active.');
    }
    final id = ++_nextId;
    state = AppCriticalOperation(
      id: id,
      kind: kind,
      title: title,
      detail: detail,
      progress: progress.clamp(0, 1),
      onCancel: onCancel,
    );
    return AppCriticalOperationLease._(this, id);
  }

  void update(int id, {String? detail, double? progress}) {
    final current = state;
    if (current == null || current.id != id) return;
    state = AppCriticalOperation(
      id: current.id,
      kind: current.kind,
      title: current.title,
      detail: detail ?? current.detail,
      progress: progress == null ? current.progress : progress.clamp(0, 1),
      onCancel: current.onCancel,
    );
  }

  void finish(int id) {
    if (state?.id == id) state = null;
  }
}

final appCriticalOperationProvider =
    NotifierProvider<AppCriticalOperationController, AppCriticalOperation?>(
      AppCriticalOperationController.new,
    );
