import 'dart:collection';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../poi/poi_category_catalog.dart';

import '../../database/app_database.dart';
import 'geo_models.dart';

class GeoUserState {
  final bool isFavorite;
  final bool isPlanned;
  final DateTime? visitedAt;
  final bool hasExplicitRelation;

  /// Timestamp of the explicit favorite/planned relation row. Redirect aliases
  /// use the newest relation as authoritative so a current-ID `false` write
  /// can override an older pre-redirect `true` row without mutating history.
  final int relationUpdatedAt;

  const GeoUserState({
    this.isFavorite = false,
    this.isPlanned = false,
    this.visitedAt,
    this.hasExplicitRelation = false,
    this.relationUpdatedAt = 0,
  });
}

class UserPoiRecord {
  final String id;
  final String stableId;
  final String destinationStableId;
  final String countryIso2;
  final String name;
  final String categoryKey;
  final double lat;
  final double lon;
  final String? description;

  const UserPoiRecord({
    required this.id,
    required this.stableId,
    required this.destinationStableId,
    required this.countryIso2,
    required this.name,
    required this.lat,
    required this.lon,
    required this.categoryKey,
    this.description,
  });
}

class UserPoiNearbyCandidate {
  final UserPoiRecord poi;
  final double distanceMeters;

  const UserPoiNearbyCandidate({
    required this.poi,
    required this.distanceMeters,
  });
}

class GeoHierarchyStatusEvidence {
  final Map<String, GeoUserState> destinations;
  final Map<String, GeoUserState> referencePois;
  final Map<String, GeoUserState> userPois;

  const GeoHierarchyStatusEvidence({
    required this.destinations,
    required this.referencePois,
    required this.userPois,
  });

  static const empty = GeoHierarchyStatusEvidence(
    destinations: <String, GeoUserState>{},
    referencePois: <String, GeoUserState>{},
    userPois: <String, GeoUserState>{},
  );
}

class UserGeoStore {
  static const _userPoiProjection =
      'id, stable_id, destination_stable_id, country_iso2, name, '
      'lat, lon, category_key, description';

  static const int _stateCacheLimit = 2048;

  final AppDatabase db;
  final LinkedHashMap<String, _CachedGeoUserState> _stateCache =
      LinkedHashMap<String, _CachedGeoUserState>();

  UserGeoStore(this.db);

  Future<Map<String, GeoUserState>> statesFor(
    String kind,
    Iterable<String> ids, {
    Map<String, String> memorySubjectIds = const <String, String>{},
  }) async {
    final list = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (list.isEmpty) return const {};

    final scope = _scopeForKind(kind);
    final broadRevision = db.userGeographyBroadRevisionForScope(scope);
    final subjectRevisions = <String, int>{
      for (final id in list) id: db.userGeographySubjectRevision(kind, id),
    };
    final result = <String, GeoUserState>{};
    final staleIds = <String>[];

    for (final id in list) {
      final cacheKey = _stateCacheKey(kind, id);
      final subjectRevision = subjectRevisions[id] ?? 0;
      final cached = _stateCache.remove(cacheKey);
      if (cached != null &&
          cached.broadRevision == broadRevision &&
          cached.subjectRevision == subjectRevision) {
        _stateCache[cacheKey] = cached;
        result[id] = cached.state;
      } else {
        staleIds.add(id);
      }
    }
    if (staleIds.isEmpty) return result;

    final loaded = await _loadStatesFor(
      kind,
      staleIds,
      memorySubjectIds: memorySubjectIds,
    );
    final broadRevisionAfterLoad = db.userGeographyBroadRevisionForScope(scope);
    final changedWhileLoading =
        broadRevisionAfterLoad != broadRevision ||
        list.any(
          (id) =>
              db.userGeographySubjectRevision(kind, id) != subjectRevisions[id],
        );
    if (changedWhileLoading) {
      // Never associate rows read before a concurrent commit with the newer
      // revision. Re-enter through the normal cache path so only affected IDs
      // are re-read and a stale async completion cannot become "fresh".
      return statesFor(kind, list, memorySubjectIds: memorySubjectIds);
    }

    for (final id in staleIds) {
      final state = loaded[id] ?? const GeoUserState();
      final cacheKey = _stateCacheKey(kind, id);
      final cached = _CachedGeoUserState(
        state: state,
        broadRevision: broadRevision,
        subjectRevision: db.userGeographySubjectRevision(kind, id),
      );
      _stateCache.remove(cacheKey);
      _stateCache[cacheKey] = cached;
      result[id] = state;
    }
    while (_stateCache.length > _stateCacheLimit) {
      _stateCache.remove(_stateCache.keys.first);
    }
    return result;
  }

  Future<Map<String, GeoUserState>> _loadStatesFor(
    String kind,
    List<String> list, {
    required Map<String, String> memorySubjectIds,
  }) async {
    if (kind == 'country' && memorySubjectIds.isNotEmpty) {
      return _loadCountryStates(list, memorySubjectIds);
    }
    final memoryColumn = switch (kind) {
      'reference_poi' => 'reference_poi_stable_id',
      'user_poi' => 'user_poi_id',
      'destination' => 'destination_stable_id',
      'country' => null,
      _ => null,
    };
    final wantedRows = <String>[
      for (var i = 0; i < list.length; i++) '(?${i + 2})',
    ].join(',');
    final visitKindParam = '?${list.length + 2}';
    final rawMemoryVisitedExpression = memoryColumn == null
        ? '0'
        : '''COALESCE((
             SELECT MAX(m.entry_date_time)
             FROM memory_geo_links g
             JOIN memory_entries m ON m.id=g.memory_id
             WHERE g.$memoryColumn=w.subject_id
           ),0)''';
    final memoryVisitedExpression = kind == 'destination' || kind == 'country'
        ? '''CASE WHEN r.subject_id IS NOT NULL
             THEN 0 ELSE $rawMemoryVisitedExpression END'''
        : rawMemoryVisitedExpression;

    // One statement, but unlike the former UNION+GROUP BY shape every wanted
    // ID drives narrow index probes. Combined with the targeted state cache,
    // a one-POI favorite/visit mutation normally probes only that stable ID.
    final rows = await db
        .customSelect(
          '''WITH wanted(subject_id) AS (VALUES $wantedRows)
         SELECT w.subject_id,
                COALESCE(r.is_favorite,0) AS is_favorite,
                COALESCE(r.is_planned,0) AS is_planned,
                COALESCE(r.updated_at,0) AS relation_updated_at,
                CASE WHEN r.subject_id IS NULL THEN 0 ELSE 1 END
                  AS has_explicit_relation,
                NULLIF(MAX(
                  COALESCE((SELECT MAX(v.visited_at)
                            FROM patch5_visit_records v
                            WHERE v.subject_kind=$visitKindParam
                              AND v.subject_id=w.subject_id
                              AND v.deleted_at IS NULL),0),
                  $memoryVisitedExpression
                ),0) AS visited_at
         FROM wanted w
         LEFT JOIN geo_entity_user_relations r
           ON r.subject_kind=?1 AND r.subject_id=w.subject_id''',
          variables: <Variable<Object>>[
            Variable.withString(kind),
            ...list.map(Variable.withString),
            Variable.withString(_visitKind(kind)),
          ],
        )
        .get();

    return <String, GeoUserState>{
      for (final row in rows)
        row.read<String>('subject_id'): GeoUserState(
          isFavorite: row.read<int>('is_favorite') == 1,
          isPlanned: row.read<int>('is_planned') == 1,
          visitedAt: row.readNullable<int>('visited_at') == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(
                  row.read<int>('visited_at'),
                ),
          relationUpdatedAt: row.read<int>('relation_updated_at'),
          hasExplicitRelation: row.read<int>('has_explicit_relation') == 1,
        ),
    };
  }

  Future<Map<String, GeoUserState>> _loadCountryStates(
    List<String> stableIds,
    Map<String, String> memorySubjectIds,
  ) async {
    final wantedRows = <String>[];
    final variables = <Variable<Object>>[Variable.withString('country')];
    var parameter = 2;
    for (final stableId in stableIds) {
      final iso2 = memorySubjectIds[stableId];
      if (iso2 == null || iso2.trim().isEmpty) {
        throw StateError('Missing ISO2 memory key for Country $stableId');
      }
      wantedRows.add('(?$parameter,?${parameter + 1})');
      variables
        ..add(Variable.withString(stableId))
        ..add(Variable.withString(iso2.trim().toUpperCase()));
      parameter += 2;
    }
    final visitKindParam = '?$parameter';
    variables.add(Variable.withString('country'));
    final rows = await db.customSelect(
      '''WITH wanted(subject_id,memory_country_iso2) AS (
           VALUES ${wantedRows.join(',')}
         )
         SELECT w.subject_id,
                COALESCE(r.is_favorite,0) AS is_favorite,
                COALESCE(r.is_planned,0) AS is_planned,
                COALESCE(r.updated_at,0) AS relation_updated_at,
                CASE WHEN r.subject_id IS NULL THEN 0 ELSE 1 END
                  AS has_explicit_relation,
                NULLIF(MAX(
                  COALESCE((SELECT MAX(v.visited_at)
                            FROM patch5_visit_records v
                            WHERE v.subject_kind=$visitKindParam
                              AND v.subject_id=w.subject_id
                              AND v.deleted_at IS NULL),0),
                  CASE WHEN r.subject_id IS NOT NULL THEN 0 ELSE
                    COALESCE((SELECT MAX(m.entry_date_time)
                              FROM memory_geo_links g
                              JOIN memory_entries m ON m.id=g.memory_id
                              WHERE g.country_iso2=w.memory_country_iso2),0)
                  END
                ),0) AS visited_at
         FROM wanted w
         LEFT JOIN geo_entity_user_relations r
           ON r.subject_kind=?1 AND r.subject_id=w.subject_id''',
      variables: variables,
    ).get();
    return <String, GeoUserState>{
      for (final row in rows)
        row.read<String>('subject_id'): GeoUserState(
          isFavorite: row.read<int>('is_favorite') == 1,
          isPlanned: row.read<int>('is_planned') == 1,
          visitedAt: row.readNullable<int>('visited_at') == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(
                  row.read<int>('visited_at'),
                ),
          relationUpdatedAt: row.read<int>('relation_updated_at'),
          hasExplicitRelation: row.read<int>('has_explicit_relation') == 1,
        ),
    };
  }

  static String _stateCacheKey(String kind, String id) => '$kind\u001f$id';

  String _visitKind(String kind) => switch (kind) {
    'reference_poi' => 'poi',
    'user_poi' => 'poi',
    'destination' => 'place',
    'country' => 'country',
    _ => kind,
  };

  /// Active child state that must bubble through the immutable VNext hierarchy.
  /// Memory evidence is intentionally omitted here: memory_geo_links already
  /// stores destination + country stable identity and is handled directly by
  /// [statesFor].
  Future<Set<String>> manualVisitIds(String subjectKind) async {
    final rows = await db
        .customSelect(
          """SELECT DISTINCT subject_id
         FROM patch5_visit_records
         WHERE subject_kind=? AND source='manual' AND deleted_at IS NULL""",
          variables: [Variable.withString(subjectKind)],
        )
        .get();
    return rows
        .map((row) => row.read<String>('subject_id').trim())
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Future<Set<String>> memoryDestinationIds() async {
    final rows = await db.customSelect('''SELECT DISTINCT destination_stable_id
         FROM memory_geo_links
         WHERE destination_stable_id NOT LIKE 'country:%' ''').get();
    return rows
        .map((row) => row.read<String>('destination_stable_id'))
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Future<GeoHierarchyStatusEvidence> hierarchyStatusEvidence() async {
    final visitRows = await db.customSelect(
      '''SELECT v.subject_kind,v.subject_id,v.visited_at,
                u.id AS canonical_user_poi_id
         FROM patch5_visit_records v
         LEFT JOIN user_pois u
           ON v.subject_kind='poi'
          AND (u.id=v.subject_id OR u.stable_id=v.subject_id)
         WHERE v.deleted_at IS NULL
           AND v.subject_kind IN ('place','poi')''',
    ).get();
    final relationRows = await db.customSelect(
      '''SELECT r.subject_kind,r.subject_id,r.is_favorite,r.is_planned,
                r.updated_at,u.id AS canonical_user_poi_id
         FROM geo_entity_user_relations r
         LEFT JOIN user_pois u
           ON r.subject_kind='user_poi'
          AND (u.id=r.subject_id OR u.stable_id=r.subject_id)
         WHERE r.subject_kind IN ('destination','reference_poi','user_poi')''',
    ).get();
    if (visitRows.isEmpty && relationRows.isEmpty) {
      return GeoHierarchyStatusEvidence.empty;
    }

    final destinations = <String, GeoUserState>{};
    final referencePois = <String, GeoUserState>{};
    final userPois = <String, GeoUserState>{};

    void merge(
      Map<String, GeoUserState> target,
      String id, {
      bool favorite = false,
      bool planned = false,
      DateTime? visitedAt,
      int relationUpdatedAt = 0,
      bool hasExplicitRelation = false,
    }) {
      if (id.isEmpty) return;
      final current = target[id];
      final currentVisitedAt = current?.visitedAt;
      target[id] = GeoUserState(
        isFavorite: favorite || (current?.isFavorite ?? false),
        isPlanned: planned || (current?.isPlanned ?? false),
        visitedAt:
            currentVisitedAt == null ||
                (visitedAt != null && visitedAt.isAfter(currentVisitedAt))
            ? visitedAt
            : currentVisitedAt,
        relationUpdatedAt: relationUpdatedAt > (current?.relationUpdatedAt ?? 0)
            ? relationUpdatedAt
            : (current?.relationUpdatedAt ?? 0),
        hasExplicitRelation:
            hasExplicitRelation || (current?.hasExplicitRelation ?? false),
      );
    }

    for (final row in visitRows) {
      final kind = row.read<String>('subject_kind');
      final subjectId = row.read<String>('subject_id');
      final visitedAt = DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('visited_at'),
      );
      if (kind == 'place') {
        merge(destinations, subjectId, visitedAt: visitedAt);
        continue;
      }
      final canonicalUserPoiId = row.readNullable<String>(
        'canonical_user_poi_id',
      );
      if (canonicalUserPoiId != null) {
        merge(userPois, canonicalUserPoiId, visitedAt: visitedAt);
      } else {
        merge(referencePois, subjectId, visitedAt: visitedAt);
      }
    }

    for (final row in relationRows) {
      final kind = row.read<String>('subject_kind');
      final subjectId = row.read<String>('subject_id');
      final favorite = row.read<int>('is_favorite') == 1;
      final planned = row.read<int>('is_planned') == 1;
      final updatedAt = row.read<int>('updated_at');
      if (kind == 'destination') {
        merge(
          destinations,
          subjectId,
          favorite: favorite,
          planned: planned,
          relationUpdatedAt: updatedAt,
          hasExplicitRelation: true,
        );
        continue;
      }
      final canonicalUserPoiId = row.readNullable<String>(
        'canonical_user_poi_id',
      );
      if (kind == 'user_poi' && canonicalUserPoiId != null) {
        merge(
          userPois,
          canonicalUserPoiId,
          favorite: favorite,
          planned: planned,
          relationUpdatedAt: updatedAt,
          hasExplicitRelation: true,
        );
      } else {
        merge(
          referencePois,
          subjectId,
          favorite: favorite,
          planned: planned,
          relationUpdatedAt: updatedAt,
          hasExplicitRelation: true,
        );
      }
    }
    return GeoHierarchyStatusEvidence(
      destinations: Map<String, GeoUserState>.unmodifiable(destinations),
      referencePois: Map<String, GeoUserState>.unmodifiable(referencePois),
      userPois: Map<String, GeoUserState>.unmodifiable(userPois),
    );
  }

  Future<UserPoiRecord?> userPoi(String id) async {
    final row = await db
        .customSelect(
          '''SELECT $_userPoiProjection FROM user_pois
         WHERE id=? OR stable_id=? LIMIT 1''',
          variables: [Variable.withString(id), Variable.withString(id)],
        )
        .getSingleOrNull();
    return row == null ? null : _user(row);
  }

  Future<List<UserPoiRecord>> userPoisByIds(Iterable<String> ids) async {
    final list = ids.where((id) => id.isNotEmpty).toSet().toList();
    if (list.isEmpty) return const <UserPoiRecord>[];
    final placeholders = List.filled(list.length, '?').join(',');
    final rows = await db
        .customSelect(
          '''SELECT $_userPoiProjection FROM user_pois
         WHERE id IN ($placeholders) OR stable_id IN ($placeholders)''',
          variables: [
            ...list.map(Variable.withString),
            ...list.map(Variable.withString),
          ],
        )
        .get();
    return rows.map(_user).toList(growable: false);
  }

  Future<List<UserPoiRecord>> searchUserPois(
    String query, {
    int limit = 20,
  }) async {
    final normalized = query.trim();
    if (normalized.length < 2) return const <UserPoiRecord>[];
    final rows = await db
        .customSelect(
          '''SELECT $_userPoiProjection FROM user_pois
         WHERE name LIKE ? COLLATE NOCASE
         ORDER BY updated_at DESC LIMIT ?''',
          variables: [
            Variable.withString('%$normalized%'),
            Variable.withInt(limit),
          ],
        )
        .get();
    return rows.map(_user).toList(growable: false);
  }

  Future<List<UserPoiRecord>> userPoisForDestinations(
    Iterable<String> ids,
  ) async {
    final list = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (list.isEmpty) return const <UserPoiRecord>[];
    final placeholders = List.filled(list.length, '?').join(',');
    final rows = await db.customSelect(
      '''SELECT $_userPoiProjection FROM user_pois
         WHERE destination_stable_id IN ($placeholders)
         ORDER BY updated_at DESC''',
      variables: list.map(Variable.withString).toList(growable: false),
    ).get();
    return rows.map(_user).toList(growable: false);
  }

  Future<UserPoiRecord> createUserPoi({
    required String destinationStableId,
    required String countryIso2,
    required String name,
    required double lat,
    required double lon,
    required String categoryKey,
    String? description,
    String? osmType,
    int? osmId,
  }) async {
    final id = const Uuid().v4();
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      '''INSERT INTO user_pois(
           id,stable_id,destination_stable_id,country_iso2,name,lat,lon,
           category_key,description,osm_type,osm_id,created_at,updated_at
         ) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)''',
      [
        id,
        'user:$id',
        destinationStableId,
        countryIso2.toUpperCase(),
        name,
        lat,
        lon,
        PoiCategoryCatalog.canonicalize(categoryKey),
        description,
        osmType,
        osmId,
        now,
        now,
      ],
    );
    _notifyUserTruthChanged(
      UserGeographyChangeScope.poi | UserGeographyChangeScope.customPoi,
      targets: [
        UserGeographyTarget(
          scope: UserGeographyChangeScope.poi,
          kind: 'user_poi',
          id: id,
        ),
      ],
    );
    return (await userPoi(id))!;
  }

  Future<List<UserPoiNearbyCandidate>> nearbyUserPoiCandidates({
    required double lat,
    required double lon,
    required double radiusMeters,
    int limit = 100,
  }) async {
    final radius = radiusMeters
        .clamp(0.0, GeoNearbyContract.maxRadiusMeters)
        .toDouble();
    final bounds = GeoMath.conservativeBounds(lat, lon, radius);
    final minLat = bounds.minLat;
    final maxLat = bounds.maxLat;
    final minLon = bounds.minLon;
    final maxLon = bounds.maxLon;

    late final List<QueryRow> rows;
    if (minLon < -180) {
      rows = await db
          .customSelect(
            '''SELECT $_userPoiProjection FROM user_pois
           WHERE lat BETWEEN ? AND ? AND (lon>=? OR lon<=?)''',
            variables: [
              Variable.withReal(minLat),
              Variable.withReal(maxLat),
              Variable.withReal(minLon + 360),
              Variable.withReal(maxLon),
            ],
          )
          .get();
    } else if (maxLon > 180) {
      rows = await db
          .customSelect(
            '''SELECT $_userPoiProjection FROM user_pois
           WHERE lat BETWEEN ? AND ? AND (lon>=? OR lon<=?)''',
            variables: [
              Variable.withReal(minLat),
              Variable.withReal(maxLat),
              Variable.withReal(minLon),
              Variable.withReal(maxLon - 360),
            ],
          )
          .get();
    } else {
      rows = await db
          .customSelect(
            '''SELECT $_userPoiProjection FROM user_pois
           WHERE lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?''',
            variables: [
              Variable.withReal(minLat),
              Variable.withReal(maxLat),
              Variable.withReal(minLon),
              Variable.withReal(maxLon),
            ],
          )
          .get();
    }

    final candidates = <UserPoiNearbyCandidate>[];
    for (final row in rows) {
      final poi = _user(row);
      final distance = GeoMath.distanceMeters(lat, lon, poi.lat, poi.lon);
      if (distance <= radius) {
        candidates.add(
          UserPoiNearbyCandidate(poi: poi, distanceMeters: distance),
        );
      }
    }
    candidates.sort((a, b) {
      final distance = a.distanceMeters.compareTo(b.distanceMeters);
      return distance != 0 ? distance : a.poi.id.compareTo(b.poi.id);
    });
    return candidates.take(limit).toList(growable: false);
  }

  // Raw V1 geo tables publish a narrow post-commit revision directly from
  // AppDatabase; immutable catalog projections never depend on this signal.
  void _notifyUserTruthChanged(
    int scopes, {
    Iterable<UserGeographyTarget> targets = const <UserGeographyTarget>[],
  }) => db.notifyUserGeographyChanged(scopes: scopes, targets: targets);

  int _scopeForKind(String kind) => switch (kind) {
    'country' => UserGeographyChangeScope.country,
    'destination' => UserGeographyChangeScope.destination,
    'reference_poi' || 'user_poi' => UserGeographyChangeScope.poi,
    _ => UserGeographyChangeScope.all,
  };

  UserPoiRecord _user(QueryRow row) => UserPoiRecord(
    id: row.read<String>('id'),
    stableId: row.read<String>('stable_id'),
    destinationStableId: row.read<String>('destination_stable_id'),
    countryIso2: row.read<String>('country_iso2'),
    name: row.read<String>('name'),
    lat: row.read<double>('lat'),
    lon: row.read<double>('lon'),
    categoryKey: row.read<String>('category_key'),
    description: row.readNullable<String>('description'),
  );
}

class _CachedGeoUserState {
  final GeoUserState state;
  final int broadRevision;
  final int subjectRevision;

  const _CachedGeoUserState({
    required this.state,
    required this.broadRevision,
    required this.subjectRevision,
  });
}
