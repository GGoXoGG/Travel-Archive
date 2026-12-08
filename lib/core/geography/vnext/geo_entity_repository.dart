import 'dart:collection';

import '../../database/app_database.dart';
import 'atlas_region_catalog.dart';
import 'geo_models.dart';
import 'geo_package_manager.dart';
import 'user_geo_store.dart';

class GeoSearchProjection {
  final Map<String, Country> countries;
  final Map<String, TravelDestination> destinations;
  final Map<String, Poi> pois;
  const GeoSearchProjection({
    required this.countries,
    required this.destinations,
    required this.pois,
  });
}

abstract final class _GeoEntityType {
  static const int country = 1;
  static const int destination = 3;
  static const int poi = 4;
}

class _RedirectIndex {
  final Map<int, Map<String, String>> canonicalByType;
  final Map<int, Map<String, Set<String>>> aliasesByType;

  const _RedirectIndex({
    required this.canonicalByType,
    required this.aliasesByType,
  });

  static const empty = _RedirectIndex(
    canonicalByType: <int, Map<String, String>>{},
    aliasesByType: <int, Map<String, Set<String>>>{},
  );

  String canonical(int type, String id) => canonicalByType[type]?[id] ?? id;

  Iterable<String> aliases(int type, String canonicalId) =>
      aliasesByType[type]?[canonicalId] ?? const <String>{};
}

class _HierarchyStatusOverlay {
  final Map<String, GeoUserState> destinationStates;
  final Map<String, GeoUserState> countryStates;

  const _HierarchyStatusOverlay({
    required this.destinationStates,
    required this.countryStates,
  });

  static const empty = _HierarchyStatusOverlay(
    destinationStates: <String, GeoUserState>{},
    countryStates: <String, GeoUserState>{},
  );
}

/// Small activation-scoped LRU with in-flight de-duplication. The repository
/// itself is recreated when catalog/locale activation changes, so immutable
/// entries never survive the generations that can make them stale.
class _AsyncLru<V> {
  final int maxEntries;
  final LinkedHashMap<String, V> _values = LinkedHashMap<String, V>();
  final Map<String, Future<V>> _inflight = <String, Future<V>>{};

  _AsyncLru(this.maxEntries);

  void put(String key, V value) {
    _values.remove(key);
    _values[key] = value;
    while (_values.length > maxEntries) {
      _values.remove(_values.keys.first);
    }
  }

  Future<V> get(String key, Future<V> Function() load) {
    final cached = _values.remove(key);
    if (cached != null) {
      _values[key] = cached;
      return Future<V>.value(cached);
    }
    final active = _inflight[key];
    if (active != null) return active;
    final future = load();
    _inflight[key] = future;
    return future.then(
      (value) {
        _inflight.remove(key);
        _values[key] = value;
        while (_values.length > maxEntries) {
          _values.remove(_values.keys.first);
        }
        return value;
      },
      onError: (Object error, StackTrace stack) {
        _inflight.remove(key);
        Error.throwWithStackTrace(error, stack);
      },
    );
  }
}

/// VNext boundary: immutable core/locale rows are cached separately from the
/// small mutable user-state overlay. Reference entities are never inserted
/// into AppDatabase.
class GeoEntityRepository {
  final GeoPackageActivation activation;
  final UserGeoStore userStore;

  final _AsyncLru<List<GeoCountry>> _countries = _AsyncLru(1);
  final _AsyncLru<GeoCountry?> _country = _AsyncLru(24);
  final _AsyncLru<List<GeoDestination>> _countryDestinations = _AsyncLru(12);
  final _AsyncLru<List<GeoDestination>> _destinationSuggestions = _AsyncLru(4);
  final _AsyncLru<GeoDestination?> _destination = _AsyncLru(48);
  final _AsyncLru<GeoEntityDetailBase?> _entityDetail = _AsyncLru(48);
  final _AsyncLru<GeoEntityMetrics> _entityMetrics = _AsyncLru(48);
  final _AsyncLru<List<GeoPoiMapItem>> _destinationPois = _AsyncLru(8);
  final _AsyncLru<List<GeoPoiMapItem>> _countryPois = _AsyncLru(4);
  final _AsyncLru<GeoPoiDetailBase?> _poiDetail = _AsyncLru(64);
  final _AsyncLru<List<GeoDestination>> _destinationBatches = _AsyncLru(12);
  final _AsyncLru<List<GeoPoiMapItem>> _poiBatches = _AsyncLru(16);
  final _AsyncLru<List<GeoSearchHit>> _search = _AsyncLru(16);
  final _AsyncLru<List<GeoNearbyItem>> _nearby = _AsyncLru(12);
  final _AsyncLru<_HierarchyStatusOverlay> _hierarchyStatus = _AsyncLru(2);
  final _AsyncLru<_RedirectIndex> _redirects = _AsyncLru(1);

  GeoEntityRepository({required this.activation, required this.userStore});

  Future<_RedirectIndex> _redirectIndex() => _redirects.get('all', () async {
    final rows = await activation.worker.loadRedirects();
    if (rows.isEmpty) return _RedirectIndex.empty;
    final direct = <int, Map<String, String>>{};
    for (final row in rows) {
      direct.putIfAbsent(
        row.entityType,
        () => <String, String>{},
      )[row.oldStableId] = row.newStableId;
    }
    final canonicalByType = <int, Map<String, String>>{};
    final aliasesByType = <int, Map<String, Set<String>>>{};
    for (final entry in direct.entries) {
      final canonical = <String, String>{};
      final aliases = <String, Set<String>>{};
      for (final oldId in entry.value.keys) {
        var current = oldId;
        final seen = <String>{};
        for (var depth = 0; depth < 8; depth++) {
          if (!seen.add(current)) break;
          final next = entry.value[current];
          if (next == null || next == current) break;
          current = next;
        }
        canonical[oldId] = current;
        aliases.putIfAbsent(current, () => <String>{}).add(oldId);
      }
      canonicalByType[entry.key] = Map<String, String>.unmodifiable(canonical);
      aliasesByType[entry.key] = Map<String, Set<String>>.unmodifiable({
        for (final aliasEntry in aliases.entries)
          aliasEntry.key: Set<String>.unmodifiable(aliasEntry.value),
      });
    }
    return _RedirectIndex(
      canonicalByType: Map<int, Map<String, String>>.unmodifiable(
        canonicalByType,
      ),
      aliasesByType: Map<int, Map<String, Set<String>>>.unmodifiable(
        aliasesByType,
      ),
    );
  });

  Future<Map<String, GeoUserState>> _statesWithRedirectAliases(
    String kind,
    Iterable<String> canonicalIds,
    int entityType,
  ) async {
    final ids = canonicalIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    if (ids.isEmpty) return const <String, GeoUserState>{};
    final redirects = await _redirectIndex();
    final requested = <String>{...ids};
    for (final id in ids) {
      requested.addAll(redirects.aliases(entityType, id));
    }
    final raw = await userStore.statesFor(kind, requested);
    return <String, GeoUserState>{
      for (final id in ids)
        id: _mergeUserStates(<GeoUserState>[
          raw[id] ?? const GeoUserState(),
          for (final alias in redirects.aliases(entityType, id))
            raw[alias] ?? const GeoUserState(),
        ]),
    };
  }

  Future<Map<String, GeoUserState>> _countryStatesWithRedirectAliases(
    Iterable<GeoCountry> countries,
  ) async {
    final rows = countries.toList(growable: false);
    if (rows.isEmpty) return const <String, GeoUserState>{};
    final redirects = await _redirectIndex();
    final requested = <String>{};
    final memoryIds = <String, String>{};
    for (final country in rows) {
      requested.add(country.stableId);
      memoryIds[country.stableId] = country.iso2;
      for (final alias in redirects.aliases(
        _GeoEntityType.country,
        country.stableId,
      )) {
        requested.add(alias);
        // Country relations/visits use stable catalog identity while memory
        // links intentionally retain ISO2 snapshots per the VNext user schema.
        memoryIds[alias] = country.iso2;
      }
    }
    final raw = await userStore.statesFor(
      'country',
      requested,
      memorySubjectIds: memoryIds,
    );
    return <String, GeoUserState>{
      for (final country in rows)
        country.stableId: _mergeUserStates(<GeoUserState>[
          raw[country.stableId] ?? const GeoUserState(),
          for (final alias in redirects.aliases(
            _GeoEntityType.country,
            country.stableId,
          ))
            raw[alias] ?? const GeoUserState(),
        ]),
    };
  }

  static GeoUserState _mergeUserStates(Iterable<GeoUserState> states) {
    var favorite = false;
    var planned = false;
    var hasExplicitRelation = false;
    var relationUpdatedAt = -1;
    DateTime? visitedAt;
    for (final state in states) {
      if (state.relationUpdatedAt > relationUpdatedAt) {
        relationUpdatedAt = state.relationUpdatedAt;
        favorite = state.isFavorite;
        planned = state.isPlanned;
        hasExplicitRelation = state.hasExplicitRelation;
      }
      final candidate = state.visitedAt;
      if (candidate != null &&
          (visitedAt == null || candidate.isAfter(visitedAt))) {
        visitedAt = candidate;
      }
    }
    return GeoUserState(
      isFavorite: favorite,
      isPlanned: planned,
      hasExplicitRelation: hasExplicitRelation,
      visitedAt: visitedAt,
      relationUpdatedAt: relationUpdatedAt < 0 ? 0 : relationUpdatedAt,
    );
  }

  Future<List<GeoCountry>> immutableCountries() =>
      _countries.get('all', () async {
        final rows = await activation.worker.loadCountries();
        for (final row in rows) {
          _country
            ..put(row.iso2.trim().toUpperCase(), row)
            ..put(row.stableId.trim().toUpperCase(), row);
        }
        return rows;
      });

  /// Atlas navigation universe. Missing geometry-backed territories are
  /// appended only for older or partial packages; current full packages
  /// already contain the complete selectable catalog.
  Future<List<GeoCountry>> immutableAtlasCountries() async {
    final core = await immutableCountries();
    final atlasOnly = AtlasRegionCatalog.missingFrom(
      core,
      locale: activation.locale,
    );
    for (final row in atlasOnly) {
      _country
        ..put(row.iso2.trim().toUpperCase(), row)
        ..put(row.stableId.trim().toUpperCase(), row);
    }
    return <GeoCountry>[...core, ...atlasOnly];
  }

  Future<GeoCountry?> immutableCountry(String id) => _country.get(
    id.trim().toUpperCase(),
    () async {
      final direct = await activation.worker.loadCountry(id);
      if (direct != null) return direct;
      final redirects = await _redirectIndex();
      final canonical = redirects.canonical(_GeoEntityType.country, id.trim());
      if (canonical == id.trim()) {
        return AtlasRegionCatalog.resolve(id, locale: activation.locale);
      }
      final resolved = await activation.worker.loadCountry(canonical);
      if (resolved != null) {
        _country.put(resolved.iso2.trim().toUpperCase(), resolved);
        _country.put(resolved.stableId.trim().toUpperCase(), resolved);
      }
      return resolved;
    },
  );

  Future<List<GeoDestination>> immutableCountryDestinations(String country) =>
      _countryDestinations.get(country.trim().toUpperCase(), () async {
        final rows = await activation.worker.loadCountryDestinations(country);
        for (final row in rows) {
          _destination.put(row.stableId, row);
        }
        return rows;
      });

  Future<List<GeoDestination>> immutableDestinationSuggestions({
    int limit = 200,
  }) => _destinationSuggestions.get('limit=$limit', () async {
    final rows = await activation.worker.loadDestinationSuggestions(
      limit: limit,
    );
    for (final row in rows) {
      _destination.put(row.stableId, row);
    }
    return rows;
  });

  Future<GeoDestination?> immutableDestination(String id) =>
      _destination.get(id.trim(), () async {
        final requested = id.trim();
        final redirects = await _redirectIndex();
        final canonical = redirects.canonical(
          _GeoEntityType.destination,
          requested,
        );
        final row = await activation.worker.loadDestination(canonical);
        if (row != null && canonical != requested) {
          _destination.put(canonical, row);
        }
        return row;
      });

  Future<List<GeoPoiMapItem>> immutableDestinationMapSet(
    String id, {
    int limit = 500,
  }) => _destinationPois.get('${id.trim()}|$limit', () async {
    final redirects = await _redirectIndex();
    final canonical = redirects.canonical(
      _GeoEntityType.destination,
      id.trim(),
    );
    return activation.worker.loadDestinationMapSet(canonical, limit: limit);
  });

  Future<List<GeoPoiMapItem>> immutableCountryPoiSet(
    String id, {
    int limit = 500,
  }) => _countryPois.get(
    '${id.trim().toUpperCase()}|$limit',
    () => activation.worker.loadCountryPoiSet(id, limit: limit),
  );

  Future<GeoPoiDetailBase?> immutablePoiDetail(String id) =>
      _poiDetail.get(id.trim(), () async {
        final requested = id.trim();
        final redirects = await _redirectIndex();
        final canonical = redirects.canonical(_GeoEntityType.poi, requested);
        final detail = await activation.worker.loadPoiDetailBase(canonical);
        if (detail != null && canonical != requested) {
          _poiDetail.put(canonical, detail);
        }
        return detail;
      });

  Future<GeoEntityDetailBase?> immutableEntityDetail(
    GeoEntityKind kind,
    String id,
  ) => _entityDetail.get(
    '${kind.name}|${id.trim()}',
    () => activation.worker.loadEntityDetail(kind, id.trim()),
  );

  Future<GeoEntityMetrics> immutableEntityMetrics(
    GeoEntityKind kind,
    String id,
  ) => _entityMetrics.get(
    '${kind.name}|${id.trim()}',
    () => activation.worker.loadEntityMetrics(kind, id.trim()),
  );

  Future<Set<String>> destinationIdentitySet(String id) async {
    final requested = id.trim();
    if (requested.isEmpty) return const <String>{};
    final redirects = await _redirectIndex();
    final canonical = redirects.canonical(
      _GeoEntityType.destination,
      requested,
    );
    return <String>{
      canonical,
      requested,
      ...redirects.aliases(_GeoEntityType.destination, canonical),
    };
  }

  Future<Set<String>> poiIdentitySet(String id) async {
    final requested = id.trim();
    if (requested.isEmpty) return const <String>{};
    final redirects = await _redirectIndex();
    final canonical = redirects.canonical(_GeoEntityType.poi, requested);
    return <String>{
      canonical,
      requested,
      ...redirects.aliases(_GeoEntityType.poi, canonical),
    };
  }

  Future<Map<String, Set<String>>> poiIdentitySets(Iterable<String> ids) async {
    final normalized = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    if (normalized.isEmpty) return const <String, Set<String>>{};
    final redirects = await _redirectIndex();
    final result = <String, Set<String>>{};
    for (final requested in normalized) {
      final canonical = redirects.canonical(_GeoEntityType.poi, requested);
      result[requested] = Set<String>.unmodifiable(<String>{
        canonical,
        requested,
        ...redirects.aliases(_GeoEntityType.poi, canonical),
      });
    }
    return Map<String, Set<String>>.unmodifiable(result);
  }

  Future<Map<String, String>> canonicalDestinationIds(
    Iterable<String> ids,
  ) async {
    final redirects = await _redirectIndex();
    return <String, String>{
      for (final raw in ids)
        if (raw.trim().isNotEmpty)
          raw.trim(): redirects.canonical(
            _GeoEntityType.destination,
            raw.trim(),
          ),
    };
  }

  Future<Map<String, String>> canonicalPoiIds(Iterable<String> ids) async {
    final redirects = await _redirectIndex();
    return <String, String>{
      for (final raw in ids)
        if (raw.trim().isNotEmpty)
          raw.trim(): redirects.canonical(_GeoEntityType.poi, raw.trim()),
    };
  }

  Future<List<GeoDestination>> immutableDestinationsByIds(
    Iterable<String> ids,
  ) {
    final normalized =
        ids.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList()
          ..sort();
    if (normalized.isEmpty) return Future.value(const <GeoDestination>[]);
    final key = normalized.join('\u001f');
    return _destinationBatches.get(key, () async {
      final redirects = await _redirectIndex();
      final canonical = normalized
          .map((id) => redirects.canonical(_GeoEntityType.destination, id))
          .toSet()
          .toList(growable: false);
      final rows = await activation.worker.loadDestinationsByIds(canonical);
      for (final row in rows) {
        _destination.put(row.stableId, row);
      }
      return rows;
    });
  }

  Future<List<GeoPoiMapItem>> immutablePoisByIds(Iterable<String> ids) {
    final normalized =
        ids.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList()
          ..sort();
    if (normalized.isEmpty) return Future.value(const <GeoPoiMapItem>[]);
    final key = normalized.join('\u001f');
    return _poiBatches.get(key, () async {
      final redirects = await _redirectIndex();
      final canonical = normalized
          .map((id) => redirects.canonical(_GeoEntityType.poi, id))
          .toSet()
          .toList(growable: false);
      return activation.worker.loadPoisByIds(canonical);
    });
  }

  Future<List<GeoSearchHit>> immutableSearch(String query, {int limit = 40}) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return Future.value(const <GeoSearchHit>[]);
    return _search.get(
      '$limit|$normalized',
      () => activation.worker.search(query, limit: limit),
    );
  }

  Future<List<GeoNearbyItem>> immutableNearby({
    required double lat,
    required double lon,
    required double radiusMeters,
    int limit = 100,
  }) {
    final radius = radiusMeters
        .clamp(0.0, GeoNearbyContract.maxRadiusMeters)
        .toDouble();
    return _nearby.get(
      '${lat.toStringAsFixed(6)}|${lon.toStringAsFixed(6)}|${radius.toStringAsFixed(1)}|$limit',
      () => activation.worker.queryNearby(
        lat: lat,
        lon: lon,
        radiusMeters: radius,
        limit: limit,
      ),
    );
  }

  Future<_HierarchyStatusOverlay> _hierarchyStatusOverlay() async {
    final revision = userStore.db.userGeographyBroadRevisionForScope(
      UserGeographyChangeScope.hierarchy,
    );
    final overlay = await _hierarchyStatus.get(
      'revision=$revision',
      _buildHierarchyStatusOverlay,
    );
    if (revision !=
        userStore.db.userGeographyBroadRevisionForScope(
          UserGeographyChangeScope.hierarchy,
        )) {
      // A visit changed while immutable parent resolution was in flight. Never
      // let the older overlay become the value associated with the new UI
      // generation; re-enter through the revision-keyed cache instead.
      return _hierarchyStatusOverlay();
    }
    return overlay;
  }

  Future<_HierarchyStatusOverlay> _buildHierarchyStatusOverlay() async {
    final evidence = await userStore.hierarchyStatusEvidence();
    if (evidence.destinations.isEmpty &&
        evidence.referencePois.isEmpty &&
        evidence.userPois.isEmpty) {
      return _HierarchyStatusOverlay.empty;
    }

    final redirects = await _redirectIndex();
    final destinationAliases = <String, List<GeoUserState>>{};
    final referencePoiAliases = <String, List<GeoUserState>>{};

    for (final entry in evidence.destinations.entries) {
      destinationAliases
          .putIfAbsent(
            redirects.canonical(_GeoEntityType.destination, entry.key),
            () => <GeoUserState>[],
          )
          .add(entry.value);
    }
    for (final entry in evidence.referencePois.entries) {
      referencePoiAliases
          .putIfAbsent(
            redirects.canonical(_GeoEntityType.poi, entry.key),
            () => <GeoUserState>[],
          )
          .add(entry.value);
    }
    final destinationStates = <String, GeoUserState>{
      for (final entry in destinationAliases.entries)
        entry.key: _mergeUserStates(entry.value),
    };
    final referencePoiStates = <String, GeoUserState>{
      for (final entry in referencePoiAliases.entries)
        entry.key: _mergeUserStates(entry.value),
    };

    void mergeChildState(String destinationId, GeoUserState child) {
      if (destinationId.isEmpty) return;
      final direct = destinationStates[destinationId];
      if (direct?.hasExplicitRelation == true) return;
      destinationStates[destinationId] = _mergeChildContributions(
        direct ?? const GeoUserState(),
        child,
      );
    }

    final referencePoisFuture = immutablePoisByIds(referencePoiStates.keys);
    final userPoisFuture = userStore.userPoisByIds(evidence.userPois.keys);
    final referencePois = await referencePoisFuture;
    final userPois = await userPoisFuture;
    for (final poi in referencePois) {
      final state = referencePoiStates[poi.stableId];
      if (state != null) mergeChildState(poi.destinationStableId, state);
    }
    for (final poi in userPois) {
      final state =
          evidence.userPois[poi.id] ?? evidence.userPois[poi.stableId];
      if (state != null) mergeChildState(poi.destinationStableId, state);
    }

    final destinations = await immutableDestinationsByIds(
      destinationStates.keys,
    );
    final countryStates = <String, GeoUserState>{};
    for (final destination in destinations) {
      final state = destinationStates[destination.stableId];
      if (state == null) continue;
      countryStates[destination.countryIso2] = _mergeChildContributions(
        countryStates[destination.countryIso2] ?? const GeoUserState(),
        state,
      );
    }
    return _HierarchyStatusOverlay(
      destinationStates: Map<String, GeoUserState>.unmodifiable(
        destinationStates,
      ),
      countryStates: Map<String, GeoUserState>.unmodifiable(countryStates),
    );
  }

  Future<Set<String>> visitedDestinationIds() async {
    final hierarchyFuture = _hierarchyStatusOverlay();
    final memoryFuture = userStore.memoryDestinationIds();
    final redirectsFuture = _redirectIndex();
    final hierarchy = await hierarchyFuture;
    final memory = await memoryFuture;
    final redirects = await redirectsFuture;
    final candidates = <String>{
      for (final id in memory)
        redirects.canonical(_GeoEntityType.destination, id),
      for (final entry in hierarchy.destinationStates.entries)
        if (entry.value.visitedAt != null) entry.key,
    };
    final direct = await _statesWithRedirectAliases(
      'destination',
      candidates,
      _GeoEntityType.destination,
    );
    return <String>{
      for (final id in candidates)
        if (_withHierarchyState(
              direct[id] ?? const GeoUserState(),
              hierarchy.destinationStates[id],
            ).visitedAt !=
            null)
          id,
    };
  }

  Future<int> visitedDestinationCount() async =>
      (await visitedDestinationIds()).length;

  static GeoUserState _mergeHierarchyStates(
    GeoUserState direct,
    GeoUserState hierarchy,
  ) {
    if (direct.hasExplicitRelation && direct.visitedAt == null) return direct;
    return _mergeChildContributions(
      direct,
      hierarchy,
      hasExplicitRelation: direct.hasExplicitRelation,
    );
  }

  static GeoUserState _mergeChildContributions(
    GeoUserState first,
    GeoUserState second, {
    bool hasExplicitRelation = false,
  }) {
    final firstVisitedAt = first.visitedAt;
    final secondVisitedAt = second.visitedAt;
    final visitedAt = firstVisitedAt == null
        ? secondVisitedAt
        : secondVisitedAt == null || firstVisitedAt.isAfter(secondVisitedAt)
        ? firstVisitedAt
        : secondVisitedAt;
    return GeoUserState(
      isFavorite: first.isFavorite || second.isFavorite,
      isPlanned: first.isPlanned || second.isPlanned,
      hasExplicitRelation: hasExplicitRelation,
      visitedAt: visitedAt,
      relationUpdatedAt: first.relationUpdatedAt > second.relationUpdatedAt
          ? first.relationUpdatedAt
          : second.relationUpdatedAt,
    );
  }

  static GeoUserState _withHierarchyState(
    GeoUserState direct,
    GeoUserState? hierarchy,
  ) => hierarchy == null ? direct : _mergeHierarchyStates(direct, hierarchy);

  Future<List<Country>> countries() async {
    final rows = await immutableCountries();
    final statesFuture = _countryStatesWithRedirectAliases(rows);
    final hierarchyFuture = _hierarchyStatusOverlay();
    final states = await statesFuture;
    final hierarchy = await hierarchyFuture;
    return rows
        .map((e) {
          final state = _withHierarchyState(
            states[e.stableId] ?? const GeoUserState(),
            hierarchy.countryStates[e.iso2],
          );
          return Country(
            id: e.iso2,
            name: e.name,
            status: _status(state),
            visitedAt: state.visitedAt?.millisecondsSinceEpoch,
            lat: e.lat,
            lon: e.lon,
            placeHydrationState: 'vnext',
            placesHydratedAt: null,
          );
        })
        .toList(growable: false);
  }

  Future<List<Country>> atlasCountries() async {
    final rows = await immutableAtlasCountries();
    final statesFuture = _countryStatesWithRedirectAliases(rows);
    final hierarchyFuture = _hierarchyStatusOverlay();
    final states = await statesFuture;
    final hierarchy = await hierarchyFuture;
    return rows
        .map((e) {
          final state = _withHierarchyState(
            states[e.stableId] ?? const GeoUserState(),
            hierarchy.countryStates[e.iso2],
          );
          return Country(
            id: e.iso2,
            name: e.name,
            status: _status(state),
            visitedAt: state.visitedAt?.millisecondsSinceEpoch,
            lat: e.lat,
            lon: e.lon,
            placeHydrationState: 'vnext-atlas-region',
            placesHydratedAt: null,
          );
        })
        .toList(growable: false);
  }

  Future<Country?> country(String id) async {
    final e = await immutableCountry(id);
    if (e == null) return null;
    final directFuture = _countryStatesWithRedirectAliases([e]);
    final hierarchyFuture = _hierarchyStatusOverlay();
    final direct = (await directFuture)[e.stableId] ?? const GeoUserState();
    final hierarchy = await hierarchyFuture;
    final state = _withHierarchyState(direct, hierarchy.countryStates[e.iso2]);
    return Country(
      id: e.iso2,
      name: e.name,
      status: _status(state),
      visitedAt: state.visitedAt?.millisecondsSinceEpoch,
      lat: e.lat,
      lon: e.lon,
      placeHydrationState: 'vnext',
      placesHydratedAt: null,
    );
  }

  Future<List<TravelDestination>> destinations(String country) async {
    final rows = (await immutableCountryDestinations(country))
        .where((e) => e.overrideAction != 2 && e.overrideAction != 3)
        .toList(growable: false);
    final statesFuture = _statesWithRedirectAliases(
      'destination',
      rows.map((e) => e.stableId),
      _GeoEntityType.destination,
    );
    final hierarchyFuture = _hierarchyStatusOverlay();
    final states = await statesFuture;
    final hierarchy = await hierarchyFuture;
    return rows
        .map(
          (e) => _place(
            e,
            _withHierarchyState(
              states[e.stableId] ?? const GeoUserState(),
              hierarchy.destinationStates[e.stableId],
            ),
          ),
        )
        .toList(growable: false);
  }

  Future<List<TravelDestination>> destinationSuggestions({
    int limit = 200,
  }) async {
    final rows = await immutableDestinationSuggestions(limit: limit);
    final statesFuture = _statesWithRedirectAliases(
      'destination',
      rows.map((e) => e.stableId),
      _GeoEntityType.destination,
    );
    final hierarchyFuture = _hierarchyStatusOverlay();
    final states = await statesFuture;
    final hierarchy = await hierarchyFuture;
    return rows
        .map(
          (e) => _place(
            e,
            _withHierarchyState(
              states[e.stableId] ?? const GeoUserState(),
              hierarchy.destinationStates[e.stableId],
            ),
          ),
        )
        .toList(growable: false);
  }

  Future<TravelDestination?> destination(String id) async {
    final e = await immutableDestination(id);
    if (e == null) return null;
    final directFuture = _statesWithRedirectAliases('destination', [
      e.stableId,
    ], _GeoEntityType.destination);
    final hierarchyFuture = _hierarchyStatusOverlay();
    final direct = (await directFuture)[e.stableId] ?? const GeoUserState();
    final hierarchy = await hierarchyFuture;
    return _place(
      e,
      _withHierarchyState(direct, hierarchy.destinationStates[e.stableId]),
    );
  }

  Future<TravelDestination> projectDestination(
    GeoDestination destination,
  ) async {
    final directFuture = _statesWithRedirectAliases('destination', [
      destination.stableId,
    ], _GeoEntityType.destination);
    final hierarchyFuture = _hierarchyStatusOverlay();
    final direct =
        (await directFuture)[destination.stableId] ?? const GeoUserState();
    final hierarchy = await hierarchyFuture;
    return _place(
      destination,
      _withHierarchyState(
        direct,
        hierarchy.destinationStates[destination.stableId],
      ),
    );
  }

  Future<Map<String, GeoUserState>> referencePoiStates(Iterable<String> ids) =>
      _statesWithRedirectAliases('reference_poi', ids, _GeoEntityType.poi);

  Future<List<Poi>> projectDestinationPois(
    String destinationId,
    List<GeoPoiMapItem> referencePois,
  ) async {
    // Reference-state and custom-POI reads are independent. Start both before
    // awaiting either so City first-useful-scene latency is not the sum of two
    // mutable-DB round trips. User-POI state necessarily waits for its IDs.
    final referenceStatesFuture = referencePoiStates(
      referencePois.map((e) => e.stableId),
    );
    final redirects = await _redirectIndex();
    final canonicalDestinationId = redirects.canonical(
      _GeoEntityType.destination,
      destinationId.trim(),
    );
    final userDestinationIds = <String>{
      canonicalDestinationId,
      ...redirects.aliases(_GeoEntityType.destination, canonicalDestinationId),
    };
    final userPoisFuture = userStore.userPoisForDestinations(
      userDestinationIds,
    );
    final userPois = await userPoisFuture;
    final userStatesFuture = userStore.statesFor(
      'user_poi',
      userPois.map((e) => e.id),
    );
    final referenceStates = await referenceStatesFuture;
    final userStates = await userStatesFuture;
    return <Poi>[
      for (final poi in referencePois)
        _poi(poi, referenceStates[poi.stableId] ?? const GeoUserState()),
      for (final poi in userPois)
        _userPoi(poi, userStates[poi.id] ?? const GeoUserState()),
    ];
  }

  Future<TravelDestination?> nearestDestination(
    double lat,
    double lon, {
    double maxMeters = 75000,
  }) async {
    final e = await activation.worker.loadNearestDestination(
      lat,
      lon,
      maxMeters: maxMeters,
    );
    if (e == null) return null;
    _destination.put(e.stableId, e);
    final directFuture = _statesWithRedirectAliases('destination', [
      e.stableId,
    ], _GeoEntityType.destination);
    final hierarchyFuture = _hierarchyStatusOverlay();
    final direct = (await directFuture)[e.stableId] ?? const GeoUserState();
    final hierarchy = await hierarchyFuture;
    return _place(
      e,
      _withHierarchyState(direct, hierarchy.destinationStates[e.stableId]),
    );
  }

  Future<Map<String, TravelDestination>> destinationsByIds(
    Iterable<String> ids,
  ) async {
    final requested = ids
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    if (requested.isEmpty) return const <String, TravelDestination>{};
    final canonicalRequested = await canonicalDestinationIds(requested);
    final rows = await immutableDestinationsByIds(requested);
    final statesFuture = _statesWithRedirectAliases(
      'destination',
      rows.map((e) => e.stableId),
      _GeoEntityType.destination,
    );
    final hierarchyFuture = _hierarchyStatusOverlay();
    final states = await statesFuture;
    final hierarchy = await hierarchyFuture;
    final canonical = <String, TravelDestination>{
      for (final e in rows)
        e.stableId: _place(
          e,
          _withHierarchyState(
            states[e.stableId] ?? const GeoUserState(),
            hierarchy.destinationStates[e.stableId],
          ),
        ),
    };
    final out = <String, TravelDestination>{...canonical};
    for (final entry in canonicalRequested.entries) {
      final place = canonical[entry.value];
      if (place != null) out[entry.key] = place;
    }
    return out;
  }

  Future<List<Poi>> poisForDestination(String id, {int limit = 500}) async {
    final reference = await immutableDestinationMapSet(id, limit: limit);
    return projectDestinationPois(id, reference);
  }

  Future<List<Poi>> poisForCountry(String id, {int limit = 500}) async {
    final rows = await immutableCountryPoiSet(id, limit: limit);
    final states = await _statesWithRedirectAliases(
      'reference_poi',
      rows.map((e) => e.stableId),
      _GeoEntityType.poi,
    );
    return rows
        .map((e) => _poi(e, states[e.stableId] ?? const GeoUserState()))
        .toList(growable: false);
  }

  Future<Poi?> poi(String id) async {
    final base = await immutablePoiDetail(id);
    if (base != null) {
      final canonicalId = base.poi.stableId;
      final state =
          (await _statesWithRedirectAliases('reference_poi', [
            canonicalId,
          ], _GeoEntityType.poi))[canonicalId] ??
          const GeoUserState();
      return _poi(base.poi, state);
    }
    final user = await userStore.userPoi(id);
    if (user == null) return null;
    final state =
        (await userStore.statesFor('user_poi', [user.id]))[user.id] ??
        const GeoUserState();
    return _userPoi(user, state);
  }

  Future<Map<String, Poi>> poisByIds(Iterable<String> ids) async {
    final requested = ids
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    if (requested.isEmpty) return const <String, Poi>{};
    final redirects = await _redirectIndex();
    final canonicalRequested = <String, String>{
      for (final id in requested)
        id: redirects.canonical(_GeoEntityType.poi, id),
    };
    final refs = await immutablePoisByIds(requested);
    final refStates = await _statesWithRedirectAliases(
      'reference_poi',
      refs.map((e) => e.stableId),
      _GeoEntityType.poi,
    );
    final refByCanonical = <String, Poi>{
      for (final e in refs)
        e.stableId: _poi(e, refStates[e.stableId] ?? const GeoUserState()),
    };
    final unresolvedUserIds = requested.where(
      (id) => !refByCanonical.containsKey(canonicalRequested[id]),
    );
    final users = await userStore.userPoisByIds(unresolvedUserIds);
    final userStates = await userStore.statesFor(
      'user_poi',
      users.map((e) => e.id),
    );
    final out = <String, Poi>{...refByCanonical};
    for (final entry in canonicalRequested.entries) {
      final poi = refByCanonical[entry.value];
      if (poi != null) out[entry.key] = poi;
    }
    for (final e in users) {
      final poi = _userPoi(e, userStates[e.id] ?? const GeoUserState());
      out[e.id] = poi;
      out[e.stableId] = poi;
    }
    return out;
  }

  Future<GeoSearchProjection> projectSearchHits(
    List<GeoSearchHit> hits, {
    List<UserPoiRecord> userPois = const <UserPoiRecord>[],
  }) async {
    final countryHits = hits
        .where((e) => e.entityType == 'country')
        .toList(growable: false);
    final destinationHits = hits
        .where((e) => e.entityType == 'destination')
        .toList(growable: false);
    final poiHits = hits
        .where((e) => e.entityType == 'poi')
        .toList(growable: false);
    final hierarchyFuture = _hierarchyStatusOverlay();
    final countryRowsFuture = Future.wait<GeoCountry?>(
      countryHits.map((hit) => immutableCountry(hit.stableId)),
    );
    final countryRows = (await countryRowsFuture)
        .whereType<GeoCountry>()
        .toList(growable: false);
    final overlays = await Future.wait<Map<String, GeoUserState>>(
      <Future<Map<String, GeoUserState>>>[
        _countryStatesWithRedirectAliases(countryRows),
        _statesWithRedirectAliases(
          'destination',
          destinationHits.map((e) => e.stableId),
          _GeoEntityType.destination,
        ),
        _statesWithRedirectAliases(
          'reference_poi',
          poiHits.map((e) => e.stableId),
          _GeoEntityType.poi,
        ),
        userStore.statesFor('user_poi', userPois.map((e) => e.id)),
      ],
    );
    final hierarchy = await hierarchyFuture;
    final countryStates = overlays[0],
        destinationStates = overlays[1],
        poiStates = overlays[2],
        userStates = overlays[3];
    final countryRowsByStableId = <String, GeoCountry>{
      for (final country in countryRows) country.stableId: country,
    };
    return GeoSearchProjection(
      countries: {
        for (final hit in countryHits)
          hit.stableId: (() {
            final country = countryRowsByStableId[hit.stableId];
            final iso2 = country?.iso2 ?? hit.countryIso2 ?? hit.stableId;
            final stableId = country?.stableId ?? hit.stableId;
            final state = _withHierarchyState(
              countryStates[stableId] ?? const GeoUserState(),
              hierarchy.countryStates[iso2],
            );
            return Country(
              id: iso2,
              name: hit.name,
              status: _status(state),
              visitedAt: state.visitedAt?.millisecondsSinceEpoch,
              lat: hit.lat ?? 0,
              lon: hit.lon ?? 0,
              placeHydrationState: 'vnext',
              placesHydratedAt: null,
            );
          })(),
      },
      destinations: {
        for (final hit in destinationHits)
          hit.stableId: (() {
            final state = _withHierarchyState(
              destinationStates[hit.stableId] ?? const GeoUserState(),
              hierarchy.destinationStates[hit.stableId],
            );
            return TravelDestination(
              id: hit.stableId,
              countryId: hit.countryIso2 ?? '',
              name: hit.name,
              source: 'geo_vnext',
              hydrationState: 'hydrated',
              status: _status(state),
              visitedAt: state.visitedAt?.millisecondsSinceEpoch,
              lat: hit.lat ?? 0,
              lon: hit.lon ?? 0,
              geonameId: null,
              featureCode: '',
              adminLevel: 0,
              parentId: null,
              population: 0,
              importanceScore: 0,
              isLoaded: true,
              lastSeededAt: null,
              poiHydrationState: 'vnext',
              poisHydratedAt: null,
              isCapital: false,
              userPromoted: false,
            );
          })(),
      },
      pois: {
        for (final hit in poiHits)
          hit.stableId: Poi(
            id: hit.stableId,
            travelPlaceId: hit.parentStableId ?? '',
            name: hit.name,
            source: 'geo_vnext',
            hydrationState: 'hydrated',
            type: hit.categoryKey ?? 'other',
            status: _status(poiStates[hit.stableId] ?? const GeoUserState()),
            lat: hit.lat ?? 0,
            lon: hit.lon ?? 0,
            isPredefined: true,
            isUserCreated: false,
            otmXid: null,
            description: null,
            imageUrl: null,
            detailsHydratedAt: null,
            wikidataId: null,
            lastLocalizationFailedAt: null,
          ),
        for (final user in userPois)
          user.id: _userPoi(user, userStates[user.id] ?? const GeoUserState()),
      },
    );
  }

  static TravelDestination _place(GeoDestination e, GeoUserState s) =>
      TravelDestination(
        id: e.stableId,
        countryId: e.countryIso2,
        name: e.name,
        source: 'geo_vnext',
        hydrationState: 'hydrated',
        status: _status(s),
        visitedAt: s.visitedAt?.millisecondsSinceEpoch,
        lat: e.lat,
        lon: e.lon,
        geonameId: null,
        featureCode: e.featureCode,
        adminLevel: e.adminLevel,
        parentId: e.admin1StableId,
        population: e.population,
        importanceScore: e.scoreDelta,
        isLoaded: true,
        lastSeededAt: null,
        poiHydrationState: 'vnext',
        poisHydratedAt: null,
        isCapital: e.isCapital,
        userPromoted: false,
      );
  static Poi _poi(GeoPoiMapItem e, GeoUserState s) => Poi(
    id: e.stableId,
    travelPlaceId: e.destinationStableId,
    name: e.name,
    source: 'geo_vnext',
    hydrationState: 'hydrated',
    type: e.categoryKey,
    status: _status(s),
    lat: e.lat,
    lon: e.lon,
    isPredefined: true,
    isUserCreated: false,
    otmXid: null,
    description: null,
    imageUrl: null,
    detailsHydratedAt: null,
    wikidataId: e.wikidataQid,
    lastLocalizationFailedAt: null,
  );
  static Poi _userPoi(UserPoiRecord e, GeoUserState s) => Poi(
    id: e.id,
    travelPlaceId: e.destinationStableId,
    name: e.name,
    source: 'user',
    hydrationState: 'hydrated',
    type: e.categoryKey,
    status: _status(s),
    lat: e.lat,
    lon: e.lon,
    isPredefined: false,
    isUserCreated: true,
    otmXid: null,
    description: e.description,
    imageUrl: null,
    detailsHydratedAt: null,
    wikidataId: null,
    lastLocalizationFailedAt: null,
  );
  static String _status(GeoUserState s) => s.visitedAt != null
      ? 'visited'
      : s.isPlanned
      ? 'planned'
      : s.isFavorite
      ? 'wishlist'
      : 'default';
}
