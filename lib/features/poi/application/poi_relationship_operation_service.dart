import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/operations/patch5_operation_store.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/performance/performance_diagnostics.dart';
import '../../../core/services/status_propagation_service.dart';
import '../../../core/utils/id_generator.dart';

class PoiRelationshipChange {
  final String undoToken;
  final String poiId;
  final bool? previouslySelected;

  const PoiRelationshipChange({
    required this.undoToken,
    required this.poiId,
    this.previouslySelected,
  });
}

/// Reversible user-state operations for immutable reference POIs and user POIs.
/// The snapshot contains user-owned evidence only; no reference POI row is ever
/// mutated or materialized in the mutable database.
class PoiRelationshipOperationService {
  final AppDatabase _db;
  final StatusPropagationService _propagation;
  final Patch5OperationStore _operations;
  final OperationCoordinator _coordinator;

  PoiRelationshipOperationService({
    required AppDatabase database,
    required StatusPropagationService propagation,
    required Patch5OperationStore operations,
    OperationCoordinator? coordinator,
  }) : _db = database,
       _propagation = propagation,
       _operations = operations,
       _coordinator = coordinator ?? OperationCoordinator();

  Future<OperationResult<PoiRelationshipChange>> toggleStatus({
    required String poiId,
    required String status,
  }) => _change(
    poiId: poiId,
    kind: 'poi_status_toggle',
    key: 'poi-relationship:$poiId',
    action: () => _propagation.togglePoiStatus(poiId: poiId, status: status),
  );

  Future<OperationResult<PoiRelationshipChange>> addToWishlist({
    required String poiId,
  }) => _change(
    poiId: poiId,
    kind: 'poi_status_toggle',
    key: 'poi-relationship:$poiId',
    action: () => _propagation.addPoiToWishlist(poiId),
  );

  Future<OperationResult<PoiRelationshipChange>> updateVisitDate({
    required String visitId,
    required DateTime visitedAt,
  }) async {
    final subject = await _subjectForVisit(visitId);
    if (subject == null || subject.kind != Patch5VisitSubject.poi) {
      return OperationRejected(
        operationId: IdGenerator.uuid(),
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'poiVisit'},
        ),
      );
    }
    return _change(
      poiId: subject.id,
      kind: 'poi_visit_date',
      key: 'poi-visit:$visitId',
      action: () =>
          _propagation.updateVisitDate(visitId: visitId, visitedAt: visitedAt),
    );
  }

  Future<OperationResult<PoiRelationshipChange>> removeVisit(
    String visitId,
  ) async {
    final subject = await _subjectForVisit(visitId);
    if (subject == null || subject.kind != Patch5VisitSubject.poi) {
      return OperationRejected(
        operationId: IdGenerator.uuid(),
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'poiVisit'},
        ),
      );
    }
    return _change(
      poiId: subject.id,
      kind: 'poi_visit_remove',
      key: 'poi-visit:$visitId',
      action: () => _propagation.removeVisit(visitId),
    );
  }

  Future<OperationResult<PoiRelationshipChange>> _change({
    required String poiId,
    required String kind,
    required String key,
    required Future<PropagationResult> Function() action,
  }) {
    final operationId = IdGenerator.uuid();
    return _coordinator.run(
      key: key,
      operationId: operationId,
      resources: <String>['data-plane/poi:$poiId'],
      action: () async {
        final performanceSpan = PerformanceDiagnostics.begin(
          'user_action',
          'poi_relationship_change',
          fields: <String, Object?>{'operationKind': kind},
        );
        final totalWatch = Stopwatch()..start();
        final snapshotWatch = Stopwatch()..start();
        final snapshot = await _snapshot(poiId);
        snapshotWatch.stop();
        final active = await _operations.findActiveByKey(key);
        if (active != null) {
          performanceSpan.finish(
            fields: const <String, Object?>{'outcome': 'busy'},
          );
          return OperationRejected(
            operationId: operationId,
            failure: const OperationFailure(
              code: OperationFailureCode.entityBusy,
              safeArgs: <String, Object?>{'entity': 'poiRelationship'},
            ),
          );
        }
        var databaseCommitted = false;
        bool? previouslySelected;
        try {
          final prepareWatch = Stopwatch()..start();
          await _operations.prepare(
            id: operationId,
            kind: kind,
            idempotencyKey: key,
            payload: {'poiId': poiId},
            inverse: snapshot.toJson(),
          );
          prepareWatch.stop();
          final propagationWatch = Stopwatch()..start();
          final propagationResult = await action();
          previouslySelected =
              propagationResult.poiRelationshipPreviouslySelected;
          propagationWatch.stop();
          databaseCommitted = true;
          await _operations.mark(
            operationId,
            Patch5OperationState.databaseCommitted,
          );
          await _operations.mark(operationId, Patch5OperationState.completed);
          totalWatch.stop();
          if (kDebugMode || kProfileMode) {
            debugPrint(
              '[POIPerf] relationship kind=$kind '
              'snapshotMs=${snapshotWatch.elapsedMilliseconds} '
              'journalPrepareMs=${prepareWatch.elapsedMilliseconds} '
              'propagationMs=${propagationWatch.elapsedMilliseconds} '
              'totalMs=${totalWatch.elapsedMilliseconds}',
            );
          }
          performanceSpan.finish(
            fields: <String, Object?>{
              'snapshotMs': snapshotWatch.elapsedMilliseconds,
              'journalPrepareMs': prepareWatch.elapsedMilliseconds,
              'propagationMs': propagationWatch.elapsedMilliseconds,
              'outcome': 'completed',
            },
          );
          return OperationSuccess(
            operationId: operationId,
            undoLabel: 'Undo',
            value: PoiRelationshipChange(
              undoToken: operationId,
              poiId: poiId,
              previouslySelected: previouslySelected,
            ),
          );
        } catch (error) {
          performanceSpan.finish(
            error: error,
            fields: <String, Object?>{
              'databaseCommitted': databaseCommitted,
              'snapshotMs': snapshotWatch.elapsedMilliseconds,
            },
          );
          if (databaseCommitted) {
            return OperationSuccess(
              operationId: operationId,
              undoLabel: 'Undo',
              value: PoiRelationshipChange(
                undoToken: operationId,
                poiId: poiId,
                previouslySelected: previouslySelected,
              ),
            );
          }
          await _operations.mark(
            operationId,
            Patch5OperationState.failed,
            errorCode: 'poi_relationship_failed',
          );
          return OperationFailed(
            operationId: operationId,
            failure: const OperationFailure(
              code: OperationFailureCode.relationshipUpdateFailed,
              safeArgs: <String, Object?>{'entity': 'poi'},
            ),
          );
        }
      },
    );
  }

  Future<OperationResult<String>> undo(String operationId) async {
    final record = await _db
        .customSelect(
          '''SELECT inverse_json FROM patch5_operation_journal
         WHERE id = ? AND state = 'completed' LIMIT 1''',
          variables: [Variable.withString(operationId)],
        )
        .getSingleOrNull();
    final raw = record?.readNullable<String>('inverse_json');
    if (raw == null) {
      return OperationRejected(
        operationId: IdGenerator.uuid(),
        failure: const OperationFailure(
          code: OperationFailureCode.resourceChanged,
          safeArgs: <String, Object?>{'entity': 'poiRelationship'},
        ),
      );
    }
    final snapshot = _PoiRelationshipSnapshot.fromJson(
      (jsonDecode(raw) as Map).cast<String, Object?>(),
    );
    final undoOperationId = IdGenerator.uuid();
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: undoOperationId,
        kind: 'poi_relationship_undo',
        idempotencyKey: 'undo-poi-relationship:$operationId',
        payload: {'sourceOperationId': operationId, 'poiId': snapshot.poiId},
      );
      await _db.transaction(() async {
        await _restoreSnapshot(snapshot);
        await _operations.mark(
          undoOperationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _db.notifyUserGeographyChanged(
        scopes:
            UserGeographyChangeScope.poi | UserGeographyChangeScope.hierarchy,
        targets: [
          UserGeographyTarget(
            scope: UserGeographyChangeScope.poi,
            kind: snapshot.relationKind,
            id: snapshot.poiId,
          ),
        ],
      );
      // Recompute effective state from the restored user-owned evidence. This
      // is read-only and does not manufacture a visit or reference row.
      await _propagation.onMemoryAdded(poiId: snapshot.poiId);
      await _operations.mark(undoOperationId, Patch5OperationState.completed);
      await _operations.mark(operationId, Patch5OperationState.undone);
      return OperationSuccess(
        operationId: undoOperationId,
        value: snapshot.poiId,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: undoOperationId,
          value: snapshot.poiId,
        );
      }
      await _operations.mark(
        undoOperationId,
        Patch5OperationState.failed,
        errorCode: 'poi_relationship_undo_failed',
      );
      return OperationFailed(
        operationId: undoOperationId,
        failure: const OperationFailure(
          code: OperationFailureCode.restoreFailed,
          safeArgs: <String, Object?>{'entity': 'poiRelationship'},
        ),
      );
    }
  }

  Future<_PoiRelationshipSnapshot> _snapshot(String poiId) async {
    final userPoi = await _db
        .customSelect(
          'SELECT id FROM user_pois WHERE id = ? OR stable_id = ? LIMIT 1',
          variables: [Variable.withString(poiId), Variable.withString(poiId)],
        )
        .getSingleOrNull();
    final relationKind = userPoi == null ? 'reference_poi' : 'user_poi';
    final relationId = userPoi?.read<String>('id') ?? poiId;
    final relation = await _db
        .customSelect(
          '''SELECT is_favorite,is_planned,updated_at
         FROM geo_entity_user_relations
         WHERE subject_kind=? AND subject_id=? LIMIT 1''',
          variables: [
            Variable.withString(relationKind),
            Variable.withString(relationId),
          ],
        )
        .getSingleOrNull();
    final visits = await _db
        .customSelect(
          '''SELECT id,source,visited_at,created_at,updated_at,deleted_at
         FROM patch5_visit_records
         WHERE subject_kind='poi' AND subject_id=?''',
          variables: [Variable.withString(relationId)],
        )
        .get();
    return _PoiRelationshipSnapshot(
      poiId: relationId,
      relationKind: relationKind,
      relation: relation?.data.cast<String, Object?>(),
      visits: visits
          .map((row) => row.data.cast<String, Object?>())
          .toList(growable: false),
    );
  }

  Future<void> _restoreSnapshot(_PoiRelationshipSnapshot snapshot) async {
    await _db.customStatement(
      'DELETE FROM geo_entity_user_relations WHERE subject_kind=? AND subject_id=?',
      [snapshot.relationKind, snapshot.poiId],
    );
    final relation = snapshot.relation;
    if (relation != null) {
      await _db.customStatement(
        '''INSERT INTO geo_entity_user_relations
           (subject_kind,subject_id,is_favorite,is_planned,updated_at)
           VALUES(?,?,?,?,?)''',
        [
          snapshot.relationKind,
          snapshot.poiId,
          relation['is_favorite'],
          relation['is_planned'],
          relation['updated_at'],
        ],
      );
    }
    await _db.customStatement(
      "DELETE FROM patch5_visit_records WHERE subject_kind='poi' AND subject_id=?",
      [snapshot.poiId],
    );
    for (final visit in snapshot.visits) {
      await _db.customStatement(
        '''INSERT INTO patch5_visit_records
           (id,subject_kind,subject_id,source,visited_at,created_at,updated_at,deleted_at)
           VALUES(?,'poi',?,?,?,?,?,?)''',
        [
          visit['id'],
          snapshot.poiId,
          visit['source'],
          visit['visited_at'],
          visit['created_at'],
          visit['updated_at'],
          visit['deleted_at'],
        ],
      );
    }
  }

  Future<({Patch5VisitSubject kind, String id})?> _subjectForVisit(
    String visitId,
  ) async {
    final row = await _db
        .customSelect(
          '''SELECT subject_kind,subject_id FROM patch5_visit_records
         WHERE id=? AND deleted_at IS NULL LIMIT 1''',
          variables: [Variable.withString(visitId)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    return (
      kind: Patch5VisitSubject.values.byName(row.read<String>('subject_kind')),
      id: row.read<String>('subject_id'),
    );
  }
}

class _PoiRelationshipSnapshot {
  final String poiId;
  final String relationKind;
  final Map<String, Object?>? relation;
  final List<Map<String, Object?>> visits;

  const _PoiRelationshipSnapshot({
    required this.poiId,
    required this.relationKind,
    required this.relation,
    required this.visits,
  });

  Map<String, Object?> toJson() => {
    'poiId': poiId,
    'relationKind': relationKind,
    'relation': relation,
    'visits': visits,
  };

  factory _PoiRelationshipSnapshot.fromJson(Map<String, Object?> json) =>
      _PoiRelationshipSnapshot(
        poiId: json['poiId']! as String,
        relationKind: (json['relationKind'] as String?) ?? 'reference_poi',
        relation: (json['relation'] as Map?)?.cast<String, Object?>(),
        visits: ((json['visits'] as List?) ?? const [])
            .map((item) => (item as Map).cast<String, Object?>())
            .toList(growable: false),
      );
}
