import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/operations/patch5_operation_store.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/services/status_propagation_service.dart';
import '../../../core/utils/id_generator.dart';

class TrashedUserPoi {
  final String trashEntryId;
  final String poiId;
  final DateTime purgeAfter;

  const TrashedUserPoi({
    required this.trashEntryId,
    required this.poiId,
    required this.purgeAfter,
  });
}

/// Reversible deletion for user-owned POIs only. Immutable reference POIs live
/// in geo_core and can never enter this destructive user-data workflow.
class PoiReversibilityService {
  static const _retention = Duration(days: 30);

  final AppDatabase _db;
  final Patch5OperationStore _operations;
  final StatusPropagationService _statusPropagation;
  final OperationCoordinator _coordinator;
  final DateTime Function() _clock;

  PoiReversibilityService({
    required AppDatabase database,
    required Patch5OperationStore operations,
    required StatusPropagationService statusPropagation,
    OperationCoordinator? coordinator,
    DateTime Function()? clock,
  }) : _db = database,
       _operations = operations,
       _statusPropagation = statusPropagation,
       _coordinator = coordinator ?? OperationCoordinator(),
       _clock = clock ?? DateTime.now;

  Future<OperationResult<TrashedUserPoi>> moveUserPoiToTrash(String poiId) {
    final operationId = IdGenerator.uuid();
    final normalized = poiId.trim();
    if (normalized.isEmpty) {
      return Future.value(
        OperationRejected(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.invalidEntityId,
            safeArgs: <String, Object?>{'entity': 'poi'},
          ),
        ),
      );
    }
    return _coordinator.run(
      key: 'trash-user-poi:$normalized',
      operationId: operationId,
      resources: <String>['data-plane/poi:$normalized'],
      action: () => _move(normalized, operationId),
    );
  }

  Future<OperationResult<TrashedUserPoi>> _move(
    String poiId,
    String operationId,
  ) async {
    final snapshot = await _loadSnapshot(poiId);
    if (snapshot == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'userPoi'},
        ),
      );
    }
    final active = await _operations.findActiveByKey('trash-user-poi:$poiId');
    if (active != null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityBusy,
          safeArgs: <String, Object?>{'entity': 'userPoi'},
        ),
      );
    }
    final now = _clock();
    final entryId = IdGenerator.uuid();
    final purgeAfter = now.add(_retention);
    final value = TrashedUserPoi(
      trashEntryId: entryId,
      poiId: snapshot.id,
      purgeAfter: purgeAfter,
    );
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'user_poi_trash',
        idempotencyKey: 'trash-user-poi:$poiId',
        payload: {'poiId': snapshot.id, 'trashEntryId': entryId},
        inverse: {'kind': 'restore_user_poi', 'trashEntryId': entryId},
      );
      await _db.transaction(() async {
        await _db.customStatement(
          '''INSERT INTO patch5_trash_entries
             (id,operation_id,entity_kind,entity_id,snapshot_json,trashed_at,purge_after)
             VALUES(?,?,'user_poi',?,?,?,?)''',
          [
            entryId,
            operationId,
            snapshot.id,
            jsonEncode(snapshot.toJson()),
            now.millisecondsSinceEpoch,
            purgeAfter.millisecondsSinceEpoch,
          ],
        );
        // Preserve historical memory identity/snapshots. The FK also uses SET
        // NULL, but doing it explicitly makes the durable intent unambiguous.
        await _db.customStatement(
          '''UPDATE memory_geo_links
             SET snapshot_name=COALESCE(snapshot_name,?),
                 snapshot_lat=COALESCE(snapshot_lat,?),
                 snapshot_lon=COALESCE(snapshot_lon,?),
                 snapshot_category_key=COALESCE(snapshot_category_key,?),
                 user_poi_id=NULL
             WHERE user_poi_id=?''',
          [
            snapshot.name,
            snapshot.lat,
            snapshot.lon,
            snapshot.categoryKey,
            snapshot.id,
          ],
        );
        if (snapshot.memoryIds.isNotEmpty) {
          final marks = List.filled(snapshot.memoryIds.length, '?').join(',');
          // Temporary DTO compatibility only: geography ownership lives in
          // memory_geo_links, but checked-in pre-codegen models still expose
          // MemoryEntry.poiId to parts of the presentation layer.
          await _db.customStatement(
            'UPDATE memory_entries SET poi_id=NULL WHERE id IN ($marks)',
            snapshot.memoryIds,
          );
        }
        await _db.customStatement(
          "DELETE FROM geo_entity_user_relations WHERE subject_kind='user_poi' AND subject_id=?",
          [snapshot.id],
        );
        await _db.customStatement(
          "DELETE FROM patch5_visit_records WHERE subject_kind='poi' AND subject_id=?",
          [snapshot.id],
        );
        await _db.customStatement('DELETE FROM user_pois WHERE id=?', [
          snapshot.id,
        ]);
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyUserPoiChanged(snapshot.id);
      await _operations.mark(operationId, Patch5OperationState.completed);
      return OperationSuccess(
        operationId: operationId,
        undoLabel: 'Undo',
        value: value,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          undoLabel: 'Undo',
          value: value,
        );
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'user_poi_trash_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.deleteFailed,
          safeArgs: <String, Object?>{'entity': 'userPoi'},
        ),
      );
    }
  }

  Future<OperationResult<String>> restoreUserPoi(String trashEntryId) async {
    final operationId = IdGenerator.uuid();
    final entry = await _db
        .customSelect(
          '''SELECT operation_id,snapshot_json FROM patch5_trash_entries
         WHERE id=? AND entity_kind='user_poi' AND restored_at IS NULL LIMIT 1''',
          variables: [Variable.withString(trashEntryId)],
        )
        .getSingleOrNull();
    if (entry == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'trashedPoi'},
        ),
      );
    }
    final snapshot = _UserPoiSnapshot.fromJson(
      (jsonDecode(entry.read<String>('snapshot_json')) as Map)
          .cast<String, Object?>(),
    );
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'user_poi_restore',
        idempotencyKey: 'restore-user-poi:$trashEntryId',
        payload: {'poiId': snapshot.id, 'trashEntryId': trashEntryId},
      );
      await _db.transaction(() async {
        await _insertUserPoi(snapshot);
        await _restoreRelation(snapshot);
        await _restoreVisits(snapshot);
        if (snapshot.memoryIds.isNotEmpty) {
          final marks = List.filled(snapshot.memoryIds.length, '?').join(',');
          await _db.customStatement(
            '''UPDATE memory_geo_links SET user_poi_id=?
               WHERE memory_id IN ($marks) AND user_poi_id IS NULL''',
            [snapshot.id, ...snapshot.memoryIds],
          );
          await _db.customStatement(
            'UPDATE memory_entries SET poi_id=? WHERE id IN ($marks)',
            [snapshot.id, ...snapshot.memoryIds],
          );
        }
        await _db.customStatement(
          'UPDATE patch5_trash_entries SET restored_at=? WHERE id=?',
          [_clock().millisecondsSinceEpoch, trashEntryId],
        );
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyUserPoiChanged(snapshot.id);
      await _statusPropagation.onMemoryAdded(poiId: snapshot.id);
      await _operations.mark(operationId, Patch5OperationState.completed);
      await _operations.mark(
        entry.read<String>('operation_id'),
        Patch5OperationState.undone,
      );
      return OperationSuccess(operationId: operationId, value: snapshot.id);
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(operationId: operationId, value: snapshot.id);
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'user_poi_restore_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.restoreFailed,
          safeArgs: <String, Object?>{'entity': 'userPoi'},
        ),
      );
    }
  }

  Future<int> purgeExpiredTrash() async {
    final now = _clock().millisecondsSinceEpoch;
    final rows = await _db
        .customSelect(
          '''SELECT id FROM patch5_trash_entries
         WHERE entity_kind='user_poi' AND restored_at IS NULL AND purge_after<=?''',
          variables: [Variable.withInt(now)],
        )
        .get();
    for (final row in rows) {
      await _db.customStatement('DELETE FROM patch5_trash_entries WHERE id=?', [
        row.read<String>('id'),
      ]);
    }
    return rows.length;
  }

  Future<_UserPoiSnapshot?> _loadSnapshot(String poiId) async {
    final row = await _db
        .customSelect(
          '''SELECT id,stable_id,destination_stable_id,country_iso2,name,lat,lon,
                category_key,description,osm_type,osm_id,created_at,updated_at
         FROM user_pois WHERE id=? OR stable_id=? LIMIT 1''',
          variables: [Variable.withString(poiId), Variable.withString(poiId)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    final id = row.read<String>('id');
    final memoryRows = await _db
        .customSelect(
          'SELECT memory_id FROM memory_geo_links WHERE user_poi_id=?',
          variables: [Variable.withString(id)],
        )
        .get();
    final relation = await _db
        .customSelect(
          '''SELECT is_favorite,is_planned,updated_at FROM geo_entity_user_relations
         WHERE subject_kind='user_poi' AND subject_id=? LIMIT 1''',
          variables: [Variable.withString(id)],
        )
        .getSingleOrNull();
    final visits = await _db
        .customSelect(
          '''SELECT id,source,visited_at,created_at,updated_at,deleted_at
         FROM patch5_visit_records WHERE subject_kind='poi' AND subject_id=?''',
          variables: [Variable.withString(id)],
        )
        .get();
    return _UserPoiSnapshot(
      id: id,
      stableId: row.read<String>('stable_id'),
      destinationStableId: row.read<String>('destination_stable_id'),
      countryIso2: row.read<String>('country_iso2'),
      name: row.read<String>('name'),
      lat: row.read<double>('lat'),
      lon: row.read<double>('lon'),
      categoryKey: row.read<String>('category_key'),
      description: row.readNullable<String>('description'),
      osmType: row.readNullable<String>('osm_type'),
      osmId: row.readNullable<int>('osm_id'),
      createdAt: row.read<int>('created_at'),
      updatedAt: row.read<int>('updated_at'),
      memoryIds: memoryRows
          .map((item) => item.read<String>('memory_id'))
          .toList(growable: false),
      relation: relation?.data.cast<String, Object?>(),
      visits: visits
          .map((item) => item.data.cast<String, Object?>())
          .toList(growable: false),
    );
  }

  Future<void> _insertUserPoi(_UserPoiSnapshot value) => _db.customStatement(
    '''INSERT INTO user_pois
       (id,stable_id,destination_stable_id,country_iso2,name,lat,lon,category_key,
        description,osm_type,osm_id,created_at,updated_at)
       VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)''',
    [
      value.id,
      value.stableId,
      value.destinationStableId,
      value.countryIso2,
      value.name,
      value.lat,
      value.lon,
      value.categoryKey,
      value.description,
      value.osmType,
      value.osmId,
      value.createdAt,
      value.updatedAt,
    ],
  );

  void _notifyUserPoiChanged(String id) {
    _db.notifyUpdates({
      const TableUpdate('user_pois', kind: UpdateKind.update),
      const TableUpdate('memory_geo_links', kind: UpdateKind.update),
      TableUpdate.onTable(_db.memoryEntries),
      const TableUpdate('geo_entity_user_relations', kind: UpdateKind.update),
      const TableUpdate('patch5_visit_records', kind: UpdateKind.update),
    });
    _db.notifyUserGeographyChanged(
      scopes:
          UserGeographyChangeScope.poi |
          UserGeographyChangeScope.customPoi |
          UserGeographyChangeScope.hierarchy,
      targets: [
        UserGeographyTarget(
          scope: UserGeographyChangeScope.poi,
          kind: 'user_poi',
          id: id,
        ),
        UserGeographyTarget(
          scope: UserGeographyChangeScope.customPoi,
          kind: 'user_poi',
          id: id,
        ),
      ],
    );
  }

  Future<void> _restoreRelation(_UserPoiSnapshot value) async {
    final relation = value.relation;
    if (relation == null) return;
    await _db.customStatement(
      '''INSERT OR REPLACE INTO geo_entity_user_relations
         (subject_kind,subject_id,is_favorite,is_planned,updated_at)
         VALUES('user_poi',?,?,?,?)''',
      [
        value.id,
        relation['is_favorite'],
        relation['is_planned'],
        relation['updated_at'],
      ],
    );
  }

  Future<void> _restoreVisits(_UserPoiSnapshot value) async {
    for (final visit in value.visits) {
      await _db.customStatement(
        '''INSERT OR REPLACE INTO patch5_visit_records
           (id,subject_kind,subject_id,source,visited_at,created_at,updated_at,deleted_at)
           VALUES(?,'poi',?,?,?,?,?,?)''',
        [
          visit['id'],
          value.id,
          visit['source'],
          visit['visited_at'],
          visit['created_at'],
          visit['updated_at'],
          visit['deleted_at'],
        ],
      );
    }
  }
}

class _UserPoiSnapshot {
  final String id;
  final String stableId;
  final String destinationStableId;
  final String countryIso2;
  final String name;
  final double lat;
  final double lon;
  final String categoryKey;
  final String? description;
  final String? osmType;
  final int? osmId;
  final int createdAt;
  final int updatedAt;
  final List<String> memoryIds;
  final Map<String, Object?>? relation;
  final List<Map<String, Object?>> visits;

  const _UserPoiSnapshot({
    required this.id,
    required this.stableId,
    required this.destinationStableId,
    required this.countryIso2,
    required this.name,
    required this.lat,
    required this.lon,
    required this.categoryKey,
    required this.description,
    required this.osmType,
    required this.osmId,
    required this.createdAt,
    required this.updatedAt,
    required this.memoryIds,
    required this.relation,
    required this.visits,
  });

  Map<String, Object?> toJson() => {
    'id': id,
    'stableId': stableId,
    'destinationStableId': destinationStableId,
    'countryIso2': countryIso2,
    'name': name,
    'lat': lat,
    'lon': lon,
    'categoryKey': categoryKey,
    'description': description,
    'osmType': osmType,
    'osmId': osmId,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    'memoryIds': memoryIds,
    'relation': relation,
    'visits': visits,
  };

  factory _UserPoiSnapshot.fromJson(Map<String, Object?> json) =>
      _UserPoiSnapshot(
        id: json['id']! as String,
        stableId: json['stableId']! as String,
        destinationStableId: json['destinationStableId']! as String,
        countryIso2: json['countryIso2']! as String,
        name: json['name']! as String,
        lat: (json['lat']! as num).toDouble(),
        lon: (json['lon']! as num).toDouble(),
        categoryKey: json['categoryKey']! as String,
        description: json['description'] as String?,
        osmType: json['osmType'] as String?,
        osmId: json['osmId'] as int?,
        createdAt: json['createdAt']! as int,
        updatedAt: json['updatedAt']! as int,
        memoryIds: ((json['memoryIds'] as List?) ?? const []).cast<String>(),
        relation: (json['relation'] as Map?)?.cast<String, Object?>(),
        visits: ((json['visits'] as List?) ?? const [])
            .map((item) => (item as Map).cast<String, Object?>())
            .toList(growable: false),
      );
}
