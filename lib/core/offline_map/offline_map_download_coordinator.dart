import 'dart:async';

import '../operations/reversible_operation.dart';
import '../utils/id_generator.dart';
import 'offline_map_gateway.dart';
import 'offline_map_models.dart';
import 'offline_map_repository.dart';

enum OfflineMapOwnerState { ready, quiescing, rebinding, degraded, disposed }

class OfflineMapOwnerSnapshot {
  final OfflineMapOwnerState state;
  final int ownerGeneration;
  final int repositoryGeneration;
  final Object? degradedCause;

  const OfflineMapOwnerSnapshot({
    required this.state,
    required this.ownerGeneration,
    required this.repositoryGeneration,
    this.degradedCause,
  });
}

class _OfflineOperationEpoch {
  final String operationId;
  final int ownerGeneration;
  final int repositoryGeneration;
  final OfflineMapRepository repository;

  const _OfflineOperationEpoch({
    required this.operationId,
    required this.ownerGeneration,
    required this.repositoryGeneration,
    required this.repository,
  });
}

/// Serializes a logical-city operation and sequences Active Theme → Other
/// Theme. The coordinator never starts on City entry and never auto-resumes.
class OfflineMapDownloadCoordinator {
  OfflineMapDownloadCoordinator(
    OfflineMapRepository repository, {
    OperationCoordinator? operationCoordinator,
  }) : _repository = repository,
       _operationCoordinator = operationCoordinator;

  OfflineMapRepository _repository;
  final OperationCoordinator? _operationCoordinator;
  bool _acceptingOperations = true;
  bool _disposed = false;
  OfflineMapOwnerState _ownerState = OfflineMapOwnerState.ready;
  int _ownerGeneration = 0;
  int _repositoryGeneration = 0;
  Object? _degradedCause;
  Future<void> _rebindTail = Future<void>.value();
  final Map<String, Future<void>> _operations = <String, Future<void>>{};
  final Map<String, String> _operationCityIds = <String, String>{};
  final Map<String, Future<void>> _deleteOperations = <String, Future<void>>{};
  final Map<String, Future<void>> _controlOperations = <String, Future<void>>{};
  // A start/retry performs repository admission before it owns a logical
  // region. Quiesce must see that preliminary interval too.
  final Map<String, Future<void>> _dataAdmissions = <String, Future<void>>{};
  final Map<String, Future<void>> _cityCommitTails = <String, Future<void>>{};
  final Set<String> _cancelRequested = <String>{};
  final Map<String, Completer<void>> _cancelSignals =
      <String, Completer<void>>{};
  final Set<String> _pauseRequested = <String>{};
  final StreamController<OfflineMapProgress> _progress =
      StreamController<OfflineMapProgress>.broadcast();
  final StreamController<OfflineMapOwnerSnapshot> _ownerStates =
      StreamController<OfflineMapOwnerSnapshot>.broadcast();
  final Map<String, DateTime> _lastProgressAt = <String, DateTime>{};
  final Map<String, OfflineMapProgress> _latestProgressByCity =
      <String, OfflineMapProgress>{};

  Stream<OfflineMapProgress> get progress => _progress.stream;
  Stream<OfflineMapOwnerSnapshot> get ownerStates => _ownerStates.stream;
  OfflineMapProgress? latestProgressForCity(String destinationId) =>
      _latestProgressByCity[destinationId];

  OfflineMapOwnerSnapshot get ownerSnapshot => OfflineMapOwnerSnapshot(
    state: _ownerState,
    ownerGeneration: _ownerGeneration,
    repositoryGeneration: _repositoryGeneration,
    degradedCause: _degradedCause,
  );

  bool get isQuiescing =>
      _ownerState == OfflineMapOwnerState.quiescing ||
      _ownerState == OfflineMapOwnerState.rebinding;
  bool get isDegraded => _ownerState == OfflineMapOwnerState.degraded;

  /// Stops accepting new work, pauses every active native region truthfully,
  /// signals process-local observers to finish, and drains their futures.
  /// The progress stream remains open so the app-scoped owner can be rebound.
  Future<void> quiesce() async {
    if (_disposed) return;
    _acceptingOperations = false;
    _setOwnerState(OfflineMapOwnerState.quiescing);

    // Control operations can create a city commit or change native truth. Drain
    // every control operation that passed admission before taking the active
    // download snapshot; admission is already closed, so no new public control
    // work can enter after this point.
    await _drainStable(includeDataOperations: false);

    final failures = <Object>[];
    final activeLogicalIds = _operations.keys.toList(growable: false);
    for (final logicalRegionId in activeLogicalIds) {
      try {
        final destinationId = _operationCityIds[logicalRegionId];
        final record = destinationId == null
            ? null
            : await _repository.destinationForId(destinationId);
        if (record != null) {
          await _pauseRecordTruthfully(record, persistFailure: true);
        }
      } catch (error) {
        failures.add(error);
      } finally {
        _signalCancellation(logicalRegionId);
      }
    }

    // A one-shot Future snapshot is insufficient: an operation that is already
    // running can append a city commit after the snapshot. Re-sample until all
    // registries remain empty across an event-loop turn.
    await _drainStable(includeDataOperations: true);
    if (failures.isNotEmpty) {
      throw OfflineMapException(
        OfflineDestinationFailureCode.pauseFailed,
        cause: failures.first,
      );
    }
  }

  Future<void> _drainStable({required bool includeDataOperations}) async {
    while (true) {
      final active = <Future<void>>[
        ..._controlOperations.values,
        ..._dataAdmissions.values,
        ..._cityCommitTails.values,
        if (includeDataOperations) ..._operations.values,
        if (includeDataOperations) ..._deleteOperations.values,
      ];
      if (active.isNotEmpty) {
        await Future.wait(
          active.map((future) => future.then<void>((_) {}, onError: (_, _) {})),
        );
        continue;
      }
      await Future<void>.delayed(Duration.zero);
      final isStillEmpty =
          _controlOperations.isEmpty &&
          _dataAdmissions.isEmpty &&
          _cityCommitTails.isEmpty &&
          (!includeDataOperations ||
              (_operations.isEmpty && _deleteOperations.isEmpty));
      if (isStillEmpty) return;
    }
  }

  void resumeAcceptingOperations() {
    if (_disposed || isDegraded) return;
    _acceptingOperations = true;
    _setOwnerState(OfflineMapOwnerState.ready);
  }

  Future<void> rebindRepository(OfflineMapRepository repository) {
    if (_disposed) return Future<void>.value();
    final next = _rebindTail.then((_) async {
      if (_disposed || identical(_repository, repository)) return;
      _setOwnerState(OfflineMapOwnerState.rebinding);
      try {
        await quiesce();
        if (_disposed) return;
        _setOwnerState(OfflineMapOwnerState.rebinding);
        _ownerGeneration++;
        _repositoryGeneration++;
        _repository = repository;
        _degradedCause = null;
        await _repository.reconcile();
        resumeAcceptingOperations();
      } catch (error) {
        _acceptingOperations = false;
        _degradedCause = error;
        _setOwnerState(OfflineMapOwnerState.degraded);
        rethrow;
      }
    });
    _rebindTail = next.then<void>((_) {}, onError: (_, _) {});
    return next;
  }

  Future<void> retryRebindReconciliation() async {
    if (_disposed) return;
    if (!isDegraded) return;
    _setOwnerState(OfflineMapOwnerState.rebinding);
    try {
      await _repository.reconcile();
      _degradedCause = null;
      _ownerGeneration++;
      resumeAcceptingOperations();
    } catch (error) {
      _degradedCause = error;
      _setOwnerState(OfflineMapOwnerState.degraded);
      rethrow;
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    try {
      await quiesce();
    } catch (_) {
      // Disposal must still detach the process-local progress owner. Native
      // pause failures are persisted by [quiesce] and reconciled on the next
      // app start; surfacing an unhandled Future from Riverpod disposal would
      // only create a second lifecycle failure.
    } finally {
      _disposed = true;
      _ownerGeneration++;
      _setOwnerState(OfflineMapOwnerState.disposed);
      if (!_progress.isClosed) await _progress.close();
      if (!_ownerStates.isClosed) await _ownerStates.close();
    }
  }

  Future<void> start({
    required OfflineMapDownloadPlan plan,
    required OfflineThemeVariant activeTheme,
    required OfflineThemeSelection themeSelection,
    required bool allowMobileData,
  }) => _runDataOperation(
    destinationId: plan.coverage.destinationId,
    key: 'offline-map-start',
    action: (epoch) => _startOnce(
      plan: plan,
      activeTheme: activeTheme,
      themeSelection: themeSelection,
      allowMobileData: allowMobileData,
      epoch: epoch,
    ),
  );

  Future<void> _startOnce({
    required OfflineMapDownloadPlan plan,
    required OfflineThemeVariant activeTheme,
    required OfflineThemeSelection themeSelection,
    required bool allowMobileData,
    required _OfflineOperationEpoch epoch,
  }) async {
    _ensureDataOperationCurrent(epoch);
    final existing = await epoch.repository.destinationForId(
      plan.coverage.destinationId,
    );
    _ensureDataOperationCurrent(epoch);
    final effectiveSelection = existing == null
        ? themeSelection
        : existing.themeSelection.union(themeSelection);
    await epoch.repository.validateStart(
      plan,
      allowMobileData: allowMobileData,
      themeSelection: effectiveSelection,
    );
    _ensureDataOperationCurrent(epoch);
    if (existing != null &&
        existing.state != OfflineDestinationState.completed &&
        (existing.lightNativeRegionId != null ||
            existing.darkNativeRegionId != null)) {
      if (existing.themeSelection.union(themeSelection) !=
          existing.themeSelection) {
        await epoch.repository.createOrReplacePendingRecord(
          plan,
          themeSelection,
        );
        _ensureDataOperationCurrent(epoch);
      }
      return _retryOnce(
        destinationId: existing.destinationId,
        activeTheme: activeTheme,
        allowMobileData: allowMobileData,
        epoch: epoch,
      );
    }
    final record = await epoch.repository.createOrReplacePendingRecord(
      plan,
      themeSelection,
    );
    _ensureDataOperationCurrent(epoch);
    if (record.state == OfflineDestinationState.completed) return;
    return _singleFlight(record.logicalRegionId, record.destinationId, epoch, (
      operationEpoch,
    ) async {
      final current = await _require(record.destinationId, operationEpoch);
      await _runFromRecord(
        current,
        activeTheme: activeTheme,
        epoch: operationEpoch,
      );
    });
  }

  Future<void> retry({
    required String destinationId,
    required OfflineThemeVariant activeTheme,
    required bool allowMobileData,
  }) => _runDataOperation(
    destinationId: destinationId,
    key: 'offline-map-retry',
    action: (epoch) => _retryOnce(
      destinationId: destinationId,
      activeTheme: activeTheme,
      allowMobileData: allowMobileData,
      epoch: epoch,
    ),
  );

  Future<void> _retryOnce({
    required String destinationId,
    required OfflineThemeVariant activeTheme,
    required bool allowMobileData,
    required _OfflineOperationEpoch epoch,
  }) async {
    _ensureDataOperationCurrent(epoch);
    final record = await _require(destinationId, epoch);
    await epoch.repository.validateStartForEstimate(
      _estimate(record),
      tileCount: record.tileCount,
      allowMobileData: allowMobileData,
    );
    _ensureDataOperationCurrent(epoch);
    return _singleFlight(record.logicalRegionId, record.destinationId, epoch, (
      operationEpoch,
    ) async {
      final current = await _require(destinationId, operationEpoch);
      final lightStatus = await operationEpoch.repository.nativeStatus(
        current.lightNativeRegionId,
      );
      final darkStatus = await operationEpoch.repository.nativeStatus(
        current.darkNativeRegionId,
      );
      final lightRemoved =
          lightStatus?.isComplete == true ||
          await operationEpoch.repository.deleteNativeIfPresent(
            current.lightNativeRegionId,
          );
      final darkRemoved =
          darkStatus?.isComplete == true ||
          await operationEpoch.repository.deleteNativeIfPresent(
            current.darkNativeRegionId,
          );
      if (!lightRemoved || !darkRemoved) {
        await _saveIfCurrent(
          operationEpoch,
          current.copyWith(
            state: OfflineDestinationState.failed,
            failureCode: OfflineDestinationFailureCode.deleteFailed,
            clearActiveTheme: true,
          ),
        );
        throw const OfflineMapException(
          OfflineDestinationFailureCode.deleteFailed,
        );
      }
      await _saveIfCurrent(
        operationEpoch,
        current.copyWith(
          clearLightNativeRegionId: lightStatus?.isComplete != true,
          clearDarkNativeRegionId: darkStatus?.isComplete != true,
          state: OfflineDestinationState.ready,
          clearFailureCode: true,
          clearActiveTheme: true,
        ),
      );
      await _runFromRecord(
        await _require(destinationId, operationEpoch),
        activeTheme: activeTheme,
        epoch: operationEpoch,
      );
    });
  }

  Future<void> pause(String destinationId) async {
    _ensureAccepting();
    final epoch = _captureEpoch();
    await _runControlOperation(
      destinationId: destinationId,
      key: 'offline-map-pause',
      action: () async {
        final record = await _require(destinationId, epoch);
        _pauseRequested.add(record.logicalRegionId);
        await _pauseRecordTruthfully(
          record,
          persistFailure: true,
          epoch: epoch,
        );
      },
    );
  }

  Future<void> resume({
    required String destinationId,
    required OfflineThemeVariant activeTheme,
    required bool allowMobileData,
  }) async {
    _ensureAccepting();
    final epoch = _captureEpoch();
    final record = await _require(destinationId, epoch);
    await epoch.repository.validateStartForEstimate(
      _estimate(record),
      tileCount: record.tileCount,
      allowMobileData: allowMobileData,
    );
    _ensureEpochCurrent(epoch);
    if (_operations.containsKey(record.logicalRegionId)) {
      await _runControlOperation(
        destinationId: destinationId,
        key: 'offline-map-resume',
        action: () async {
          final current = await _require(destinationId, epoch);
          _pauseRequested.remove(current.logicalRegionId);
          await _resumeRecordTruthfully(current, activeTheme, epoch: epoch);
        },
      );
      return;
    }
    return retry(
      destinationId: destinationId,
      activeTheme: activeTheme,
      allowMobileData: allowMobileData,
    );
  }

  Future<void> cancel(String destinationId) {
    _ensureAccepting();
    return _runControlOperation(
      destinationId: destinationId,
      key: 'offline-map-cancel',
      action: () => _cancelOnce(destinationId),
    );
  }

  Future<void> _cancelOnce(String destinationId) async {
    final epoch = _captureEpoch();
    final record = await _require(destinationId, epoch);
    _signalCancellation(record.logicalRegionId);
    final lightStatus = await epoch.repository.nativeStatus(
      record.lightNativeRegionId,
    );
    final darkStatus = await epoch.repository.nativeStatus(
      record.darkNativeRegionId,
    );
    _ensureEpochCurrent(epoch);
    final lightRemoved = lightStatus?.isComplete == true
        ? true
        : await epoch.repository.deleteNativeIfPresent(
            record.lightNativeRegionId,
          );
    final darkRemoved = darkStatus?.isComplete == true
        ? true
        : await epoch.repository.deleteNativeIfPresent(
            record.darkNativeRegionId,
          );
    _ensureEpochCurrent(epoch);
    final completedSelectedThemes = record.themeSelection.themes.where(
      (theme) => switch (theme) {
        OfflineThemeVariant.light => lightStatus?.isComplete == true,
        OfflineThemeVariant.dark => darkStatus?.isComplete == true,
      },
    );
    final hasCompletedTheme = completedSelectedThemes.isNotEmpty;
    final hasAllSelectedThemes =
        completedSelectedThemes.length == record.themeSelection.themes.length;
    if (!hasCompletedTheme) {
      if (!lightRemoved || !darkRemoved) {
        await _saveIfCurrent(
          epoch,
          record.copyWith(
            state: OfflineDestinationState.failed,
            failureCode: OfflineDestinationFailureCode.deleteFailed,
            clearActiveTheme: true,
          ),
        );
        return;
      }
      // A cancelled first theme has no durable city pack. Removing metadata
      // prevents Settings from showing a misleading repair item and lets the
      // next explicit City action start cleanly.
      await _removeMetadataIfCurrent(epoch, record);
      return;
    }
    await _saveIfCurrent(
      epoch,
      record.copyWith(
        clearLightNativeRegionId:
            lightStatus?.isComplete != true && lightRemoved,
        clearDarkNativeRegionId: darkStatus?.isComplete != true && darkRemoved,
        state: hasAllSelectedThemes
            ? OfflineDestinationState.completed
            : hasCompletedTheme
            ? OfflineDestinationState.partial
            : OfflineDestinationState.ready,
        failureCode: OfflineDestinationFailureCode.downloadCancelled,
        clearActiveTheme: true,
      ),
    );
  }

  Future<void> delete(String destinationId) {
    final existing = _deleteOperations[destinationId];
    if (existing != null) return existing;
    _ensureAccepting();

    final operation = _runExclusiveCityOperation(
      destinationId: destinationId,
      key: 'offline-map-delete',
      quiesce: () async {
        final record = await _require(destinationId);
        _signalCancellation(record.logicalRegionId);
      },
      action: () => _deleteOnce(destinationId),
    );
    _deleteOperations[destinationId] = operation;
    return operation.whenComplete(() {
      if (identical(_deleteOperations[destinationId], operation)) {
        _deleteOperations.remove(destinationId);
      }
    });
  }

  Future<void> _deleteOnce(String destinationId) async {
    var record = await _require(destinationId);
    final logicalRegionId = record.logicalRegionId;
    _signalCancellation(logicalRegionId);

    try {
      // If a download is currently mutating the same logical pack, stop the
      // process-local observer and wait for its finally block before beginning
      // verified destructive work. Do not call the public cancel flow here:
      // cancel may remove metadata for an incomplete first theme, while explicit
      // deletion must retain that metadata until physical storage is verified.
      final activeOperation = _operations[record.logicalRegionId];
      if (activeOperation != null) {
        for (final id in [
          record.lightNativeRegionId,
          record.darkNativeRegionId,
        ].whereType<int>()) {
          await _repository.deleteNativeIfPresent(id);
        }
        try {
          await activeOperation;
        } catch (_) {
          // Deletion owns the final state from this point onward.
        }
        record = await _require(destinationId);
      }

      await _repository.save(
        record.copyWith(
          state: OfflineDestinationState.deleting,
          clearActiveTheme: true,
        ),
      );

      var metadataRemoved = false;
      try {
        await _repository.deleteNativeAndVerify(record.lightNativeRegionId);
        await _repository.deleteNativeAndVerify(record.darkNativeRegionId);
        await _repository.removeMetadata(record.logicalRegionId);
        metadataRemoved = true;
        await _repository.reconcile();
      } on Object {
        // Once metadata is gone, the logical city is deleted from the app's
        // source of truth. A best-effort reconcile failure must not resurrect a
        // phantom card or mask a completed delete with a missing-record error.
        if (metadataRemoved) return;
        final latest = await _repository.destinationForId(destinationId);
        if (latest != null) {
          await _repository.save(
            latest.copyWith(
              state: OfflineDestinationState.failed,
              failureCode: OfflineDestinationFailureCode.deleteFailed,
            ),
          );
        }
        rethrow;
      }
    } finally {
      _latestProgressByCity.remove(destinationId);
      _cancelRequested.remove(logicalRegionId);
      _pauseRequested.remove(logicalRegionId);
      _cancelSignals.remove(logicalRegionId);
    }
  }

  Future<void> repair({
    required String destinationId,
    required OfflineThemeVariant activeTheme,
    required bool allowMobileData,
  }) => retry(
    destinationId: destinationId,
    activeTheme: activeTheme,
    allowMobileData: allowMobileData,
  );

  Future<void> _runFromRecord(
    OfflineDestinationRecord initial, {
    required OfflineThemeVariant activeTheme,
    required _OfflineOperationEpoch epoch,
  }) async {
    _ensureEpochCurrent(epoch);
    _cancelRequested.remove(initial.logicalRegionId);
    _pauseRequested.remove(initial.logicalRegionId);
    final orderedThemes = initial.themeSelection.orderedFor(activeTheme);
    var record = initial;
    try {
      for (final theme in orderedThemes) {
        if (_cancelRequested.contains(record.logicalRegionId)) return;
        final existingId = _idFor(record, theme);
        _ensureEpochCurrent(epoch);
        final existingStatus = await epoch.repository.nativeStatus(existingId);
        if (existingStatus?.isComplete == true) continue;
        if (existingId != null) {
          // A native region that survived an earlier failed session has no
          // event subscription. Resume it rather than creating duplicate data.
          await epoch.repository.resumeNative(existingId);
          await _monitorPersistedRegion(record, theme, existingId, epoch);
        } else {
          record = await _downloadTheme(record, theme, epoch);
        }
        record = await _require(record.destinationId, epoch);
        if (_pauseRequested.contains(record.logicalRegionId) ||
            _cancelRequested.contains(record.logicalRegionId)) {
          return;
        }
      }
      final latest = await _require(record.destinationId, epoch);
      final total = await _combinedNativeBytes(latest, epoch);
      await _saveIfCurrent(
        epoch,
        latest.copyWith(
          state: OfflineDestinationState.completed,
          actualBytes: total,
          completedAt: DateTime.now(),
          clearFailureCode: true,
          clearActiveTheme: true,
        ),
      );
    } on OfflineMapException catch (error) {
      await _persistRunFailure(initial.destinationId, error.code, epoch);
    } catch (_) {
      await _persistRunFailure(
        initial.destinationId,
        OfflineDestinationFailureCode.downloadFailed,
        epoch,
      );
    }
  }

  Future<OfflineDestinationRecord> _downloadTheme(
    OfflineDestinationRecord record,
    OfflineThemeVariant theme,
    _OfflineOperationEpoch epoch,
  ) async {
    _ensureEpochCurrent(epoch);
    final stage = theme == record.activeTheme
        ? OfflineDestinationState.downloadingActiveTheme
        : (record.lightNativeRegionId == null &&
              record.darkNativeRegionId == null)
        ? OfflineDestinationState.downloadingActiveTheme
        : OfflineDestinationState.downloadingOtherTheme;
    await _saveIfCurrent(
      epoch,
      record.copyWith(state: stage, activeTheme: theme, clearFailureCode: true),
    );
    final completion = Completer<void>();
    NativeOfflineRegion? created;
    final region = await epoch.repository.createNativeRegion(
      record: record,
      theme: theme,
      onEvent: (event) {
        final id = created?.id;
        if (event.isSuccess) {
          if (!completion.isCompleted) completion.complete();
          return;
        }
        final error = event.errorCode;
        if (error != null) {
          if (!completion.isCompleted) {
            completion.completeError(
              OfflineMapException(_mapNativeError(error)),
            );
          }
          return;
        }
        // The plugin may emit a terminal event before createOfflineRegion
        // returns. Progress needs the native id only for association, whereas
        // terminal events must never be discarded or the logical operation
        // could wait forever.
        if (id == null) return;
        _emitProgress(record, theme, stage, event, epoch);
      },
    );
    created = region;
    final withId = _withRegionId(
      record,
      theme,
      region.id,
    ).copyWith(state: stage, activeTheme: theme);
    await _saveIfCurrent(epoch, withId);
    if (_cancelRequested.contains(record.logicalRegionId)) {
      await epoch.repository.deleteNativeIfPresent(region.id);
      throw const OfflineMapException(
        OfflineDestinationFailureCode.downloadCancelled,
      );
    }
    if (_pauseRequested.contains(record.logicalRegionId)) {
      await _pauseRecordTruthfully(withId, persistFailure: true);
    }
    final cancellation = _cancelSignals
        .putIfAbsent(record.logicalRegionId, Completer<void>.new)
        .future
        .then<void>((_) {
          throw const OfflineMapException(
            OfflineDestinationFailureCode.downloadCancelled,
          );
        });
    await Future.any<void>([completion.future, cancellation]);
    if (_cancelRequested.contains(record.logicalRegionId)) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.downloadCancelled,
      );
    }
    _ensureEpochCurrent(epoch);
    final status = await epoch.repository.nativeStatus(region.id);
    if (status?.isComplete != true) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.downloadFailed,
      );
    }
    return await _require(record.destinationId, epoch);
  }

  Future<void> _monitorPersistedRegion(
    OfflineDestinationRecord record,
    OfflineThemeVariant theme,
    int nativeId,
    _OfflineOperationEpoch epoch,
  ) async {
    while (true) {
      if (_pauseRequested.contains(record.logicalRegionId) ||
          _cancelRequested.contains(record.logicalRegionId)) {
        return;
      }
      _ensureEpochCurrent(epoch);
      final status = await epoch.repository.nativeStatus(nativeId);
      if (status == null) {
        throw const OfflineMapException(
          OfflineDestinationFailureCode.nativeRegionMissing,
        );
      }
      _emitProgress(
        record,
        theme,
        theme == record.activeTheme
            ? OfflineDestinationState.downloadingActiveTheme
            : OfflineDestinationState.downloadingOtherTheme,
        NativeOfflineDownloadEvent.progress(
          completedResourceCount: status.completedResourceCount,
          requiredResourceCount: status.requiredResourceCount,
          completedResourceSize: status.completedResourceSize,
        ),
        epoch,
      );
      if (status.isComplete) return;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }

  Future<void> _persistRunFailure(
    String destinationId,
    OfflineDestinationFailureCode code,
    _OfflineOperationEpoch epoch,
  ) async {
    if (!_isEpochCurrent(epoch)) return;
    final record = await epoch.repository.destinationForId(destinationId);
    if (record == null || _cancelRequested.contains(record.logicalRegionId)) {
      return;
    }
    final light = await epoch.repository.nativeStatus(
      record.lightNativeRegionId,
    );
    final dark = await epoch.repository.nativeStatus(record.darkNativeRegionId);
    final completedSelectedThemes = record.themeSelection.themes.where(
      (theme) => switch (theme) {
        OfflineThemeVariant.light => light?.isComplete == true,
        OfflineThemeVariant.dark => dark?.isComplete == true,
      },
    );
    final partial =
        completedSelectedThemes.isNotEmpty &&
        completedSelectedThemes.length < record.themeSelection.themes.length;
    await _saveIfCurrent(
      epoch,
      record.copyWith(
        state: partial
            ? OfflineDestinationState.partial
            : OfflineDestinationState.failed,
        failureCode: partial
            ? OfflineDestinationFailureCode.partialThemeCoverage
            : code,
        clearActiveTheme: true,
      ),
    );
  }

  Future<int> _combinedNativeBytes(
    OfflineDestinationRecord record,
    _OfflineOperationEpoch epoch,
  ) async {
    _ensureEpochCurrent(epoch);
    final light = await epoch.repository.nativeStatus(
      record.lightNativeRegionId,
    );
    final dark = await epoch.repository.nativeStatus(record.darkNativeRegionId);
    return (light?.completedResourceSize ?? 0) +
        (dark?.completedResourceSize ?? 0);
  }

  OfflineDestinationRecord _withRegionId(
    OfflineDestinationRecord record,
    OfflineThemeVariant theme,
    int nativeId,
  ) => switch (theme) {
    OfflineThemeVariant.light => record.copyWith(lightNativeRegionId: nativeId),
    OfflineThemeVariant.dark => record.copyWith(darkNativeRegionId: nativeId),
  };

  int? _idFor(OfflineDestinationRecord record, OfflineThemeVariant theme) =>
      switch (theme) {
        OfflineThemeVariant.light => record.lightNativeRegionId,
        OfflineThemeVariant.dark => record.darkNativeRegionId,
      };

  OfflineMapSizeEstimate _estimate(OfflineDestinationRecord record) =>
      OfflineMapSizeEstimate(
        estimatedMinBytes: record.estimatedMinBytes,
        estimatedMaxBytes: record.estimatedMaxBytes,
        confidence: OfflineEstimateConfidence.conservative,
        modelVersion: 'persisted',
      );

  void _emitProgress(
    OfflineDestinationRecord record,
    OfflineThemeVariant theme,
    OfflineDestinationState state,
    NativeOfflineDownloadEvent event,
    _OfflineOperationEpoch epoch,
  ) {
    if (!_isEpochCurrent(epoch)) return;
    final now = DateTime.now();
    final key = '${record.logicalRegionId}:${theme.name}';
    final previous = _lastProgressAt[key];
    if (previous != null &&
        now.difference(previous) < const Duration(milliseconds: 180)) {
      return;
    }
    _lastProgressAt[key] = now;
    if (!_progress.isClosed) {
      final progress = OfflineMapProgress(
        logicalRegionId: record.logicalRegionId,
        destinationId: record.destinationId,
        state: state,
        theme: theme,
        completedResourceCount: event.completedResourceCount,
        requiredResourceCount: event.requiredResourceCount,
        completedResourceSize: event.completedResourceSize,
      );
      _latestProgressByCity[record.destinationId] = progress;
      _progress.add(progress);
    }
  }

  OfflineDestinationFailureCode _mapNativeError(String value) {
    final lower = value.toLowerCase();
    if (lower.contains('tilecount') || lower.contains('tile count')) {
      return OfflineDestinationFailureCode.tileLimitExceeded;
    }
    if (lower.contains('network') || lower.contains('connection')) {
      return OfflineDestinationFailureCode.networkUnavailable;
    }
    if (lower.contains('regiondeleted')) {
      return OfflineDestinationFailureCode.downloadCancelled;
    }
    return OfflineDestinationFailureCode.downloadFailed;
  }

  Future<void> _pauseRecordTruthfully(
    OfflineDestinationRecord record, {
    required bool persistFailure,
    _OfflineOperationEpoch? epoch,
  }) async {
    final repository = epoch?.repository ?? _repository;
    if (epoch != null) _ensureEpochCurrent(epoch);
    final failures = <Object>[];
    for (final id in <int?>[
      record.lightNativeRegionId,
      record.darkNativeRegionId,
    ].whereType<int>()) {
      try {
        await repository.pauseNative(id);
      } catch (error) {
        failures.add(error);
      }
    }
    if (failures.isNotEmpty) {
      if (persistFailure) {
        final failed = record.copyWith(
          state: OfflineDestinationState.failed,
          failureCode: OfflineDestinationFailureCode.pauseFailed,
          clearActiveTheme: true,
        );
        if (epoch == null) {
          await repository.save(failed);
        } else {
          await _saveIfCurrent(epoch, failed);
        }
      }
      throw OfflineMapException(
        OfflineDestinationFailureCode.pauseFailed,
        cause: failures.first,
      );
    }
    final paused = record.copyWith(
      state: OfflineDestinationState.paused,
      failureCode: OfflineDestinationFailureCode.downloadPaused,
      clearActiveTheme: true,
    );
    if (epoch == null) {
      await repository.save(paused);
    } else {
      await _saveIfCurrent(epoch, paused);
    }
  }

  Future<void> _resumeRecordTruthfully(
    OfflineDestinationRecord record,
    OfflineThemeVariant fallbackTheme, {
    _OfflineOperationEpoch? epoch,
  }) async {
    final repository = epoch?.repository ?? _repository;
    if (epoch != null) _ensureEpochCurrent(epoch);
    final failures = <Object>[];
    for (final id in <int?>[
      record.lightNativeRegionId,
      record.darkNativeRegionId,
    ].whereType<int>()) {
      try {
        await repository.resumeNative(id);
      } catch (error) {
        failures.add(error);
      }
    }
    if (failures.isNotEmpty) {
      final failed = record.copyWith(
        state: OfflineDestinationState.failed,
        failureCode: OfflineDestinationFailureCode.resumeFailed,
        clearActiveTheme: true,
      );
      if (epoch == null) {
        await repository.save(failed);
      } else {
        await _saveIfCurrent(epoch, failed);
      }
      throw OfflineMapException(
        OfflineDestinationFailureCode.resumeFailed,
        cause: failures.first,
      );
    }
    final resumedTheme = record.activeTheme ?? fallbackTheme;
    final resumedState =
        record.lightNativeRegionId != null && record.darkNativeRegionId != null
        ? OfflineDestinationState.downloadingOtherTheme
        : OfflineDestinationState.downloadingActiveTheme;
    final resumed = record.copyWith(
      state: resumedState,
      activeTheme: resumedTheme,
      clearFailureCode: true,
    );
    if (epoch == null) {
      await repository.save(resumed);
    } else {
      await _saveIfCurrent(epoch, resumed);
    }
  }

  Future<void> _runDataOperation({
    required String destinationId,
    required String key,
    required Future<void> Function(_OfflineOperationEpoch epoch) action,
  }) {
    _ensureAccepting();
    final operationId = IdGenerator.uuid();
    final epoch = _captureEpoch(operationId: operationId);
    late final Future<void> tracked;
    final execution = Future<void>.sync(() async {
      _ensureDataOperationCurrent(epoch);
      final coordinator = _operationCoordinator;
      if (coordinator == null) {
        await action(epoch);
        return;
      }
      final result = await coordinator.run<void>(
        key: '$key:$destinationId',
        operationId: operationId,
        resources: <String>['data-plane/offline-map:$destinationId/download'],
        action: () async {
          _ensureDataOperationCurrent(epoch);
          await action(epoch);
          // A quiesce may truthfully pause and complete the action while new
          // admissions are closed. Only repository ownership must still match
          // at this point; accepting new work is no longer a requirement.
          _ensureEpochCurrent(epoch);
          return OperationSuccess<void>(value: null, operationId: operationId);
        },
      );
      _throwIfRejected(result);
    });
    tracked = execution.whenComplete(() {
      if (identical(_dataAdmissions[operationId], tracked)) {
        _dataAdmissions.remove(operationId);
      }
    });
    _dataAdmissions[operationId] = tracked;
    return tracked;
  }

  Future<void> _runControlOperation({
    required String destinationId,
    required String key,
    required Future<void> Function() action,
  }) {
    _ensureAccepting();
    final operationId = IdGenerator.uuid();
    final admission = Completer<void>();
    late final Future<void> tracked;
    final execution = admission.future.then((_) async {
      final coordinator = _operationCoordinator;
      if (coordinator == null) {
        await action();
        return;
      }
      final result = await coordinator.run<void>(
        key: '$key:$destinationId',
        operationId: operationId,
        resources: <String>['data-plane/offline-map:$destinationId/control'],
        action: () async {
          await action();
          return OperationSuccess<void>(value: null, operationId: operationId);
        },
      );
      _throwIfRejected(result);
    });
    tracked = execution.whenComplete(() {
      if (identical(_controlOperations[operationId], tracked)) {
        _controlOperations.remove(operationId);
      }
    });
    _controlOperations[operationId] = tracked;
    admission.complete();
    return tracked;
  }

  Future<void> _runExclusiveCityOperation({
    required String destinationId,
    required String key,
    required Future<void> Function() quiesce,
    required Future<void> Function() action,
  }) async {
    final coordinator = _operationCoordinator;
    if (coordinator == null) {
      await quiesce();
      return action();
    }
    final operationId = IdGenerator.uuid();
    final result = await coordinator.runExclusive<void>(
      key: '$key:$destinationId',
      operationId: operationId,
      resources: <String>['data-plane/offline-map:$destinationId'],
      quiesce: quiesce,
      action: () async {
        await action();
        return OperationSuccess<void>(value: null, operationId: operationId);
      },
    );
    _throwIfRejected(result);
  }

  void _throwIfRejected(OperationResult<void> result) {
    if (result is OperationRejected<void>) {
      throw OfflineMapException(
        OfflineDestinationFailureCode.providerUnavailable,
        cause: result.failure.code,
      );
    }
    if (result is OperationFailed<void>) {
      throw OfflineMapException(
        OfflineDestinationFailureCode.providerUnavailable,
        cause: result.failure.code,
      );
    }
    if (result is OperationCancelled<void>) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.downloadCancelled,
      );
    }
  }

  void _ensureAccepting() {
    if (_disposed || _ownerState == OfflineMapOwnerState.disposed) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.providerUnavailable,
      );
    }
    if (isDegraded) {
      throw OfflineMapException(
        OfflineDestinationFailureCode.providerUnavailable,
        cause: _degradedCause,
      );
    }
    if (!_acceptingOperations) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.downloadPaused,
      );
    }
  }

  Future<OfflineDestinationRecord> _require(
    String destinationId, [
    _OfflineOperationEpoch? epoch,
  ]) async {
    if (epoch != null) _ensureEpochCurrent(epoch);
    final repository = epoch?.repository ?? _repository;
    final record = await repository.destinationForId(destinationId);
    if (record == null) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.nativeRegionMissing,
      );
    }
    return record;
  }

  void _signalCancellation(String logicalRegionId) {
    _cancelRequested.add(logicalRegionId);
    final signal = _cancelSignals.putIfAbsent(
      logicalRegionId,
      Completer<void>.new,
    );
    if (!signal.isCompleted) signal.complete();
  }

  Future<void> _singleFlight(
    String logicalRegionId,
    String destinationId,
    _OfflineOperationEpoch epoch,
    Future<void> Function(_OfflineOperationEpoch epoch) task,
  ) {
    final existing = _operations[logicalRegionId];
    if (existing != null) return existing;
    // Admission is complete once the logical region owns a tracked data-plane
    // operation. Keeping the same future in both registries makes quiesce wait
    // for the download before it has a chance to pause and cancel it.
    _dataAdmissions.remove(epoch.operationId);
    _latestProgressByCity.remove(destinationId);
    _cancelSignals.remove(logicalRegionId);
    _operationCityIds[logicalRegionId] = destinationId;
    final operation = Future<void>.sync(() => task(epoch));
    _operations[logicalRegionId] = operation;
    return operation.whenComplete(() {
      _operations.remove(logicalRegionId);
      _operationCityIds.remove(logicalRegionId);
      _pauseRequested.remove(logicalRegionId);
      _cancelRequested.remove(logicalRegionId);
      _cancelSignals.remove(logicalRegionId);
    });
  }

  _OfflineOperationEpoch _captureEpoch({String? operationId}) =>
      _OfflineOperationEpoch(
        operationId: operationId ?? IdGenerator.uuid(),
        ownerGeneration: _ownerGeneration,
        repositoryGeneration: _repositoryGeneration,
        repository: _repository,
      );

  Future<void> _commitCity(
    _OfflineOperationEpoch epoch,
    String destinationId,
    Future<void> Function(OfflineMapRepository repository) mutation,
  ) {
    final previous = _cityCommitTails[destinationId] ?? Future<void>.value();
    final next = previous.then((_) async {
      _ensureEpochCurrent(epoch);
      await mutation(epoch.repository);
      _ensureEpochCurrent(epoch);
    });
    final tail = next.then<void>((_) {}, onError: (_, _) {});
    _cityCommitTails[destinationId] = tail;
    return next.whenComplete(() {
      if (identical(_cityCommitTails[destinationId], tail)) {
        _cityCommitTails.remove(destinationId);
      }
    });
  }

  Future<void> _removeMetadataIfCurrent(
    _OfflineOperationEpoch epoch,
    OfflineDestinationRecord record,
  ) => _commitCity(
    epoch,
    record.destinationId,
    (repository) => repository.removeMetadata(record.logicalRegionId),
  );

  bool _isEpochCurrent(_OfflineOperationEpoch epoch) =>
      !_disposed &&
      epoch.ownerGeneration == _ownerGeneration &&
      epoch.repositoryGeneration == _repositoryGeneration &&
      identical(epoch.repository, _repository);

  void _ensureEpochCurrent(_OfflineOperationEpoch epoch) {
    if (!_isEpochCurrent(epoch)) {
      throw const OfflineMapException(
        OfflineDestinationFailureCode.downloadCancelled,
      );
    }
  }

  void _ensureDataOperationCurrent(_OfflineOperationEpoch epoch) {
    _ensureAccepting();
    _ensureEpochCurrent(epoch);
  }

  Future<void> _saveIfCurrent(
    _OfflineOperationEpoch epoch,
    OfflineDestinationRecord record,
  ) => _commitCity(
    epoch,
    record.destinationId,
    (repository) => repository.save(record),
  );

  void _setOwnerState(OfflineMapOwnerState state) {
    _ownerState = state;
    if (!_ownerStates.isClosed) _ownerStates.add(ownerSnapshot);
  }
}
