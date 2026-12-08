import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../utils/id_generator.dart';

/// Stable-ID user state. Immutable reference entities are never updated.
///
/// Runtime state is persisted solely in [geo_entity_user_relations] and
/// [patch5_visit_records]. No generated legacy geography table participates.
class PoiRelationshipState {
  /// The explicit visit toggled by the detail control. Memory-derived visited
  /// status remains part of the effective geographic projection, not this toggle.
  final bool visited;
  final bool wishlist;
  final bool planned;

  const PoiRelationshipState({
    required this.visited,
    required this.wishlist,
    required this.planned,
  });
}

class StatusPropagationService {
  final AppDatabase _db;

  StatusPropagationService({required AppDatabase database}) : _db = database;

  static const _supportedStatuses = <String>{
    'default',
    'wishlist',
    'planned',
    'visited',
  };

  Future<PropagationResult> onMemoryAdded({required String poiId}) =>
      _poiResult(poiId);

  Future<PropagationResult> onMemoryAddedStrict({required String poiId}) =>
      _poiResult(poiId);

  Future<PropagationResult> onMemoryRemoved({required String poiId}) =>
      _poiResult(poiId);

  Future<PropagationResult> onPoiStatusChanged({
    required String poiId,
    required String newStatus,
  }) async {
    final status = _normalizeStatus(newStatus);
    final kind = await _relationKindForPoi(poiId);
    await _db.transaction(() async {
      if (status == 'visited') {
        await _ensureManualVisit(Patch5VisitSubject.poi, poiId);
      } else {
        await _removeManualVisits(Patch5VisitSubject.poi, poiId);
        await _writeRelation(
          kind: kind,
          id: poiId,
          favorite: status == 'wishlist',
          planned: status == 'planned',
        );
      }
    });
    _notify(
      Patch5VisitSubject.poi,
      id: poiId,
      relationKind: kind,
      affectsHierarchy: true,
    );
    return _poiResult(poiId);
  }

  Future<PropagationResult> togglePoiStatus({
    required String poiId,
    required String status,
  }) => _mutatePoiStatus(poiId: poiId, status: status);

  /// Add-only action: preserves visit evidence and never toggles a saved POI off.
  Future<PropagationResult> addPoiToWishlist(String poiId) =>
      _mutatePoiStatus(poiId: poiId, status: 'wishlist', selected: true);

  Future<PropagationResult> _mutatePoiStatus({
    required String poiId,
    required String status,
    bool? selected,
  }) async {
    final normalized = _normalizeStatus(status);
    final kind = await _relationKindForPoi(poiId);
    bool? previousSelection;
    await _db.transaction(() async {
      if (normalized == 'visited') {
        final active = await hasManualPoiVisit(poiId);
        previousSelection = active;
        if (active) {
          await _removeManualVisits(Patch5VisitSubject.poi, poiId);
        } else {
          await _ensureManualVisit(Patch5VisitSubject.poi, poiId);
        }
      } else {
        final relation = await _relation(kind, poiId);
        switch (normalized) {
          case 'wishlist':
            previousSelection = relation.favorite;
            await _writeRelation(
              kind: kind,
              id: poiId,
              favorite: selected ?? !relation.favorite,
              planned: false,
            );
            break;
          case 'planned':
            previousSelection = relation.planned;
            await _writeRelation(
              kind: kind,
              id: poiId,
              favorite: false,
              planned: !relation.planned,
            );
            break;
          case 'default':
            await _writeRelation(
              kind: kind,
              id: poiId,
              favorite: false,
              planned: false,
            );
            break;
        }
      }
    });
    _notify(
      Patch5VisitSubject.poi,
      id: poiId,
      relationKind: kind,
      affectsHierarchy: true,
    );
    return (await _poiResult(poiId))
      ..poiRelationshipPreviouslySelected = previousSelection;
  }

  /// Reads the same persisted relationships that [togglePoiStatus] mutates.
  /// A single SQLite statement prevents a mixed snapshot across async reads.
  Future<PoiRelationshipState> poiRelationships(String poiId) async {
    final kind = await _relationKindForPoi(poiId);
    final row = await _db
        .customSelect(
          '''SELECT
        EXISTS(SELECT 1 FROM patch5_visit_records
          WHERE subject_kind='poi' AND subject_id=? AND source='manual'
            AND deleted_at IS NULL) AS visited,
        COALESCE((SELECT is_favorite FROM geo_entity_user_relations
          WHERE subject_kind=? AND subject_id=?),0) AS wishlist,
        COALESCE((SELECT is_planned FROM geo_entity_user_relations
          WHERE subject_kind=? AND subject_id=?),0) AS planned''',
          variables: [
            Variable.withString(poiId),
            Variable.withString(kind),
            Variable.withString(poiId),
            Variable.withString(kind),
            Variable.withString(poiId),
          ],
        )
        .getSingle();
    return PoiRelationshipState(
      visited: row.read<int>('visited') == 1,
      wishlist: row.read<int>('wishlist') == 1,
      planned: row.read<int>('planned') == 1,
    );
  }

  Future<bool> hasManualPoiVisit(String poiId) =>
      _hasActiveManualVisit(Patch5VisitSubject.poi, poiId);
  Future<bool> hasManualPlaceVisit(String placeId) =>
      _hasActiveManualVisit(Patch5VisitSubject.place, placeId);
  Future<bool> hasManualCountryVisit(String countryStableId) =>
      _hasActiveManualVisit(Patch5VisitSubject.country, countryStableId);

  Future<PropagationResult> setManualPlaceVisited({
    required String placeId,
    required bool visited,
    DateTime? visitedAt,
  }) async {
    final before = await hasManualPlaceVisit(placeId);
    await _db.transaction(() async {
      if (!visited) {
        await _writeRelation(
          kind: 'destination',
          id: placeId,
          favorite: false,
          planned: false,
        );
      }
      await _setManualVisitedNoNotify(
        Patch5VisitSubject.place,
        placeId,
        visited,
        visitedAt: visitedAt?.millisecondsSinceEpoch,
      );
    });
    _notify(Patch5VisitSubject.place, id: placeId, affectsHierarchy: true);
    final result = await _placeResult(placeId);
    result
      ..manualVisitSubject = Patch5VisitSubject.place
      ..manualVisitChanged = before != visited
      ..manualVisitActive = visited;
    result.effectiveStatusPreserved =
        !visited && result.placeStatus == 'visited';
    return result;
  }

  Future<PropagationResult> setManualCountryVisited({
    required String countryStableId,
    required String countryIso2,
    required bool visited,
    DateTime? visitedAt,
  }) async {
    final before = await hasManualCountryVisit(countryStableId);
    await _db.transaction(() async {
      if (!visited) {
        await _writeRelation(
          kind: 'country',
          id: countryStableId,
          favorite: false,
          planned: false,
        );
      }
      await _setManualVisitedNoNotify(
        Patch5VisitSubject.country,
        countryStableId,
        visited,
        visitedAt: visitedAt?.millisecondsSinceEpoch,
      );
    });
    _notify(Patch5VisitSubject.country, id: countryStableId);
    final result = await _countryResult(countryStableId, countryIso2);
    result
      ..manualVisitSubject = Patch5VisitSubject.country
      ..manualVisitChanged = before != visited
      ..manualVisitActive = visited;
    result.effectiveStatusPreserved =
        !visited && result.countryStatus == 'visited';
    return result;
  }

  Future<PropagationResult> onPlaceStatusChanged({
    required String placeId,
    required String newStatus,
  }) async {
    final status = _normalizeStatus(newStatus);
    final before = await hasManualPlaceVisit(placeId);
    await _db.transaction(() async {
      if (status == 'visited' || status == 'default') {
        if (status == 'default') {
          await _writeRelation(
            kind: 'destination',
            id: placeId,
            favorite: false,
            planned: false,
          );
        }
        await _setManualVisitedNoNotify(
          Patch5VisitSubject.place,
          placeId,
          status == 'visited',
        );
      } else {
        await _removeManualVisits(Patch5VisitSubject.place, placeId);
        await _writeRelation(
          kind: 'destination',
          id: placeId,
          favorite: status == 'wishlist',
          planned: status == 'planned',
        );
      }
    });
    _notify(Patch5VisitSubject.place, id: placeId, affectsHierarchy: true);
    final result = await _placeResult(placeId);
    if (status == 'visited' || status == 'default') {
      result
        ..manualVisitSubject = Patch5VisitSubject.place
        ..manualVisitChanged = before != (status == 'visited')
        ..manualVisitActive = status == 'visited'
        ..effectiveStatusPreserved =
            status == 'default' && result.placeStatus == 'visited';
    }
    return result;
  }

  Future<PropagationResult> onCountryStatusChanged({
    required String countryStableId,
    required String countryIso2,
    required String newStatus,
  }) async {
    final status = _normalizeStatus(newStatus);
    final before = status == 'visited' || status == 'default'
        ? await hasManualCountryVisit(countryStableId)
        : false;
    await _db.transaction(() async {
      if (status == 'visited' || status == 'default') {
        if (status == 'default') {
          await _writeRelation(
            kind: 'country',
            id: countryStableId,
            favorite: false,
            planned: false,
          );
        }
        await _setManualVisitedNoNotify(
          Patch5VisitSubject.country,
          countryStableId,
          status == 'visited',
        );
      } else {
        await _removeManualVisits(Patch5VisitSubject.country, countryStableId);
        await _writeRelation(
          kind: 'country',
          id: countryStableId,
          favorite: status == 'wishlist',
          planned: status == 'planned',
        );
      }
    });
    _notify(Patch5VisitSubject.country, id: countryStableId);
    final result = await _countryResult(countryStableId, countryIso2);
    if (status == 'visited' || status == 'default') {
      result
        ..manualVisitSubject = Patch5VisitSubject.country
        ..manualVisitChanged = before != (status == 'visited')
        ..manualVisitActive = status == 'visited'
        ..effectiveStatusPreserved =
            status == 'default' && result.countryStatus == 'visited';
    }
    return result;
  }

  Future<List<Patch5VisitRecord>> getVisits({
    required Patch5VisitSubject subjectKind,
    required String subjectId,
  }) async {
    final rows = await _db
        .customSelect(
          '''SELECT id,subject_kind,subject_id,source,visited_at
         FROM patch5_visit_records
         WHERE subject_kind=? AND subject_id=? AND deleted_at IS NULL
         ORDER BY visited_at DESC,created_at DESC''',
          variables: [
            Variable.withString(subjectKind.name),
            Variable.withString(subjectId),
          ],
        )
        .get();
    return rows
        .map(
          (row) => Patch5VisitRecord(
            id: row.read<String>('id'),
            subjectKind: Patch5VisitSubject.values.byName(
              row.read<String>('subject_kind'),
            ),
            subjectId: row.read<String>('subject_id'),
            source: row.read<String>('source'),
            visitedAt: DateTime.fromMillisecondsSinceEpoch(
              row.read<int>('visited_at'),
            ),
          ),
        )
        .toList(growable: false);
  }

  Future<PropagationResult> updateVisitDate({
    required String visitId,
    required DateTime visitedAt,
  }) async {
    final row = await _visitSubject(visitId);
    if (row == null) return PropagationResult();
    await _db.customStatement(
      'UPDATE patch5_visit_records SET visited_at=?,updated_at=? WHERE id=?',
      [
        visitedAt.millisecondsSinceEpoch,
        DateTime.now().millisecondsSinceEpoch,
        visitId,
      ],
    );
    _notify(
      row.$1,
      id: row.$2,
      affectsHierarchy: row.$1 != Patch5VisitSubject.country,
    );
    return _resultForSubject(row.$1, row.$2);
  }

  Future<PropagationResult> removeVisit(String visitId) async {
    final row = await _visitSubject(visitId);
    if (row == null) return PropagationResult();
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      'UPDATE patch5_visit_records SET deleted_at=?,updated_at=? WHERE id=?',
      [now, now, visitId],
    );
    _notify(
      row.$1,
      id: row.$2,
      affectsHierarchy: row.$1 != Patch5VisitSubject.country,
    );
    return _resultForSubject(row.$1, row.$2);
  }

  /// Recovery is idempotent in V1 because visible status is derived from
  /// canonical memory/visit/relation evidence instead of copied onto geography
  /// rows. Re-reading the projection is therefore the reconciliation step.
  Future<void> reconcilePending({
    required Patch5VisitSubject subject,
    required String subjectId,
  }) async {
    await _resultForSubject(subject, subjectId);
    _notify(subject, id: subjectId);
  }

  Future<(Patch5VisitSubject, String)?> _visitSubject(String visitId) async {
    final row = await _db
        .customSelect(
          '''SELECT subject_kind,subject_id FROM patch5_visit_records
         WHERE id=? AND deleted_at IS NULL LIMIT 1''',
          variables: [Variable.withString(visitId)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    return (
      Patch5VisitSubject.values.byName(row.read<String>('subject_kind')),
      row.read<String>('subject_id'),
    );
  }

  Future<PropagationResult> _resultForSubject(
    Patch5VisitSubject kind,
    String id,
  ) {
    return switch (kind) {
      Patch5VisitSubject.poi => _poiResult(id),
      Patch5VisitSubject.place => _placeResult(id),
      Patch5VisitSubject.country => _countryResultDirectOnly(id),
    };
  }

  Future<PropagationResult> _placeResult(String placeId) async {
    final result = PropagationResult()
      ..placeStatus = await _effectiveStatus(
        relationKind: 'destination',
        visitKind: Patch5VisitSubject.place,
        id: placeId,
        memoryPredicate: 'destination_stable_id',
      );
    result.newStatus = result.placeStatus ?? 'default';
    return result;
  }

  Future<PropagationResult> _countryResultDirectOnly(
    String countryStableId,
  ) async {
    final result = PropagationResult()
      ..countryStatus = await _effectiveStatus(
        relationKind: 'country',
        visitKind: Patch5VisitSubject.country,
        id: countryStableId,
        memoryPredicate: 'country_iso2',
        memoryId: '__no_country_memory__',
      );
    result.newStatus = result.countryStatus ?? 'default';
    return result;
  }

  Future<PropagationResult> _countryResult(
    String countryStableId,
    String countryIso2,
  ) async {
    final result = PropagationResult()
      ..countryStatus = await _effectiveStatus(
        relationKind: 'country',
        visitKind: Patch5VisitSubject.country,
        id: countryStableId,
        memoryPredicate: 'country_iso2',
        memoryId: countryIso2,
      );
    result.newStatus = result.countryStatus ?? 'default';
    return result;
  }

  Future<PropagationResult> _poiResult(String poiId) async {
    final relationKind = await _relationKindForPoi(poiId);
    final result = PropagationResult()
      ..poiStatus = await _effectiveStatus(
        relationKind: relationKind,
        visitKind: Patch5VisitSubject.poi,
        id: poiId,
        memoryPredicate: relationKind == 'user_poi'
            ? 'user_poi_id'
            : 'reference_poi_stable_id',
      );
    result.newStatus = result.poiStatus ?? 'default';
    return result;
  }

  Future<String> _relationKindForPoi(String id) async {
    final row = await _db
        .customSelect(
          'SELECT 1 FROM user_pois WHERE id=? OR stable_id=? LIMIT 1',
          variables: [Variable.withString(id), Variable.withString(id)],
        )
        .getSingleOrNull();
    return row == null ? 'reference_poi' : 'user_poi';
  }

  Future<String> _effectiveStatus({
    required String relationKind,
    required Patch5VisitSubject visitKind,
    required String id,
    required String memoryPredicate,
    String? memoryId,
  }) async {
    final memory = await _db
        .customSelect(
          'SELECT 1 FROM memory_geo_links WHERE $memoryPredicate=? LIMIT 1',
          variables: [Variable.withString(memoryId ?? id)],
        )
        .getSingleOrNull();
    if (await _hasAnyVisit(visitKind, id)) return 'visited';
    final relation = await _relation(relationKind, id);
    final parentOverride =
        relationKind == 'destination' || relationKind == 'country';
    if (memory != null && !(parentOverride && relation.exists)) {
      return 'visited';
    }
    if (relation.planned) return 'planned';
    if (relation.favorite) return 'wishlist';
    return 'default';
  }

  Future<_Relations> _relation(String kind, String id) async {
    final row = await _db
        .customSelect(
          '''SELECT is_favorite,is_planned FROM geo_entity_user_relations
         WHERE subject_kind=? AND subject_id=? LIMIT 1''',
          variables: [Variable.withString(kind), Variable.withString(id)],
        )
        .getSingleOrNull();
    return row == null
        ? const _Relations()
        : _Relations(
            exists: true,
            favorite: row.read<int>('is_favorite') == 1,
            planned: row.read<int>('is_planned') == 1,
          );
  }

  Future<void> _writeRelation({
    required String kind,
    required String id,
    required bool favorite,
    required bool planned,
  }) => _db.customStatement(
    '''INSERT INTO geo_entity_user_relations
         (subject_kind,subject_id,is_favorite,is_planned,updated_at)
       VALUES(?,?,?,?,?)
       ON CONFLICT(subject_kind,subject_id) DO UPDATE SET
         is_favorite=excluded.is_favorite,
         is_planned=excluded.is_planned,
         updated_at=excluded.updated_at''',
    [
      kind,
      id,
      favorite ? 1 : 0,
      planned ? 1 : 0,
      DateTime.now().millisecondsSinceEpoch,
    ],
  );

  Future<bool> _hasActiveManualVisit(Patch5VisitSubject kind, String id) async {
    final row = await _db
        .customSelect(
          '''SELECT 1 FROM patch5_visit_records
         WHERE subject_kind=? AND subject_id=? AND source='manual'
           AND deleted_at IS NULL LIMIT 1''',
          variables: [Variable.withString(kind.name), Variable.withString(id)],
        )
        .getSingleOrNull();
    return row != null;
  }

  Future<bool> _hasAnyVisit(Patch5VisitSubject kind, String id) async {
    final row = await _db
        .customSelect(
          '''SELECT 1 FROM patch5_visit_records
         WHERE subject_kind=? AND subject_id=? AND deleted_at IS NULL LIMIT 1''',
          variables: [Variable.withString(kind.name), Variable.withString(id)],
        )
        .getSingleOrNull();
    return row != null;
  }

  Future<void> _setManualVisitedNoNotify(
    Patch5VisitSubject kind,
    String id,
    bool visited, {
    int? visitedAt,
  }) async {
    if (visited) {
      await _ensureManualVisit(kind, id, visitedAt: visitedAt);
    } else {
      await _removeManualVisits(kind, id);
    }
  }

  Future<void> _ensureManualVisit(
    Patch5VisitSubject kind,
    String id, {
    int? visitedAt,
  }) async {
    if (await _hasActiveManualVisit(kind, id)) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      '''INSERT INTO patch5_visit_records
         (id,subject_kind,subject_id,source,visited_at,created_at,updated_at)
         VALUES(?,?,?,'manual',?,?,?)''',
      [IdGenerator.uuid(), kind.name, id, visitedAt ?? now, now, now],
    );
  }

  Future<void> _removeManualVisits(Patch5VisitSubject kind, String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      '''UPDATE patch5_visit_records SET deleted_at=?,updated_at=?
         WHERE subject_kind=? AND subject_id=? AND source='manual'
           AND deleted_at IS NULL''',
      [now, now, kind.name, id],
    );
  }

  void _notify(
    Patch5VisitSubject subject, {
    String? id,
    String? relationKind,
    bool affectsHierarchy = false,
  }) {
    final primaryScope = switch (subject) {
      Patch5VisitSubject.poi => UserGeographyChangeScope.poi,
      Patch5VisitSubject.place => UserGeographyChangeScope.destination,
      Patch5VisitSubject.country => UserGeographyChangeScope.country,
    };
    // Destination/POI visit evidence also changes derived parent visited state.
    // Keep that as a separate broad hierarchy generation rather than writing
    // denormalized parent flags into user truth.
    final scopes =
        primaryScope |
        (affectsHierarchy ? UserGeographyChangeScope.hierarchy : 0);
    final stableId = id?.trim();
    final targets = <UserGeographyTarget>[];
    if (stableId != null && stableId.isNotEmpty) {
      switch (subject) {
        case Patch5VisitSubject.poi:
          final kind = relationKind?.trim();
          if (kind != null && kind.isNotEmpty) {
            targets.add(
              UserGeographyTarget(
                scope: primaryScope,
                kind: kind,
                id: stableId,
              ),
            );
          } else {
            // Visit-date/removal paths know the stable ID but not whether it is
            // reference- or user-owned. Target both cache namespaces rather
            // than invalidating every POI in the active City.
            targets
              ..add(
                UserGeographyTarget(
                  scope: primaryScope,
                  kind: 'reference_poi',
                  id: stableId,
                ),
              )
              ..add(
                UserGeographyTarget(
                  scope: primaryScope,
                  kind: 'user_poi',
                  id: stableId,
                ),
              );
          }
        case Patch5VisitSubject.place:
          targets.add(
            UserGeographyTarget(
              scope: primaryScope,
              kind: 'destination',
              id: stableId,
            ),
          );
        case Patch5VisitSubject.country:
          targets.add(
            UserGeographyTarget(
              scope: primaryScope,
              kind: 'country',
              id: stableId,
            ),
          );
      }
    }
    _db.notifyUserGeographyChanged(scopes: scopes, targets: targets);
  }

  String _normalizeStatus(String status) {
    final value = status.trim().toLowerCase();
    if (!_supportedStatuses.contains(value)) {
      throw ArgumentError.value(status, 'status', 'Unsupported status');
    }
    return value;
  }
}

enum Patch5VisitSubject { poi, place, country }

class Patch5VisitRecord {
  final String id;
  final Patch5VisitSubject subjectKind;
  final String subjectId;
  final String source;
  final DateTime visitedAt;
  const Patch5VisitRecord({
    required this.id,
    required this.subjectKind,
    required this.subjectId,
    required this.source,
    required this.visitedAt,
  });
}

class _Relations {
  final bool exists;
  final bool favorite;
  final bool planned;
  const _Relations({
    this.exists = false,
    this.favorite = false,
    this.planned = false,
  });
}

enum PropagationBlockedKind {
  statusDowngrade,
  placeHasMemories,
  countryHasVisitedChildren,
}

class PropagationResult {
  /// Captured inside the toggle transaction, never inferred from primary status.
  bool? poiRelationshipPreviouslySelected;
  String? poiName;
  String? poiStatus;
  bool poiUpdated = false;
  bool placeUpdated = false;
  String? placeName;
  String? placeStatus;
  bool countryUpdated = false;
  String? countryName;
  String? countryStatus;
  Patch5VisitSubject? manualVisitSubject;
  bool manualVisitChanged = false;
  bool? manualVisitActive;
  bool effectiveStatusPreserved = false;
  bool blocked = false;
  PropagationBlockedKind? blockedKind;
  String? blockedCurrentStatus;
  String? blockedTargetStatus;
  String? blockedPlaceName;
  String? blockedReason;
  String newStatus = 'visited';

  String? get message {
    if (blocked) return blockedReason;
    final parts = <String>[];
    if (poiUpdated && poiName != null) {
      parts.add('$poiName → ${poiStatus ?? newStatus}');
    }
    if (placeUpdated && placeName != null) {
      parts.add('$placeName → ${placeStatus ?? newStatus}');
    }
    if (countryUpdated && countryName != null) {
      parts.add('$countryName → ${countryStatus ?? newStatus}');
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
