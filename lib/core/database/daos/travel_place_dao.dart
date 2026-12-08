import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/tables.dart';
import '../../models/geography_metadata.dart';
import '../../utils/search_normalizer.dart';

part 'travel_place_dao.g.dart';

@DriftAccessor(tables: [TravelPlaces, Countries, TravelPlaceLocalizedNames])
class TravelPlaceDao extends DatabaseAccessor<AppDatabase>
    with _$TravelPlaceDaoMixin {
  TravelPlaceDao(super.db);

  // ─── Read ───

  /// All TravelPlaces for a country
  Future<List<TravelPlace>> getByCountry(String countryId) =>
      (select(travelPlaces)..where((t) => t.countryId.equals(countryId))).get();

  Stream<List<TravelPlace>> watchByCountry(String countryId) => (select(
    travelPlaces,
  )..where((t) => t.countryId.equals(countryId))).watch();

  /// Filter by admin level (1=state, 2=district, 3=settlement)
  Future<List<TravelPlace>> getByCountryAndLevel(
    String countryId,
    int adminLevel,
  ) =>
      (select(travelPlaces)
            ..where(
              (t) =>
                  t.countryId.equals(countryId) &
                  t.adminLevel.equals(adminLevel),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.population)]))
          .get();

  Stream<List<TravelPlace>> watchByCountryAndLevel(
    String countryId,
    int adminLevel,
  ) =>
      (select(travelPlaces)
            ..where(
              (t) =>
                  t.countryId.equals(countryId) &
                  t.adminLevel.equals(adminLevel),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.population)]))
          .watch();

  Stream<List<TravelPlace>> watchByCountryLevelAndSource(
    String countryId,
    int adminLevel,
    String source,
  ) =>
      (select(travelPlaces)
            ..where(
              (t) =>
                  t.countryId.equals(countryId) &
                  t.adminLevel.equals(adminLevel) &
                  t.source.equals(source),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.population)]))
          .watch();

  /// Children by parentId
  Future<List<TravelPlace>> getChildren(String parentId) =>
      (select(travelPlaces)
            ..where((t) => t.parentId.equals(parentId))
            ..orderBy([(t) => OrderingTerm.desc(t.population)]))
          .get();

  /// Single place
  Future<TravelPlace?> getPlace(String id) =>
      (select(travelPlaces)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<TravelPlace>> getPlacesByIds(Iterable<String> ids) {
    final values = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
    if (values.isEmpty) return Future.value(const <TravelPlace>[]);
    return (select(travelPlaces)..where((t) => t.id.isIn(values))).get();
  }

  Stream<TravelPlace?> watchPlace(String id) =>
      (select(travelPlaces)..where((t) => t.id.equals(id))).watchSingleOrNull();

  /// Lookup by geonameId (for idempotent ingestion)
  Future<TravelPlace?> getByGeonameId(String geonameId) => (select(
    travelPlaces,
  )..where((t) => t.geonameId.equals(geonameId))).getSingleOrNull();

  Future<int> countMemoriesForPlace(String placeId) async {
    final row = await customSelect(
      '''
          SELECT COUNT(DISTINCT m.id) AS count
          FROM memory_entries m
          INNER JOIN pois p ON m.poi_id = p.id
          WHERE p.travel_place_id = ?
          ''',
      variables: [Variable.withString(placeId)],
      readsFrom: {db.memoryEntries, db.pois},
    ).getSingle();
    return row.read<int>('count');
  }

  /// Search
  Future<List<TravelPlace>> search(String query, {String? languageCode}) async {
    final normalized = query.trim().toLowerCase();
    final normalizedQuery = SearchNormalizer.normalize(query);
    if (normalizedQuery.isEmpty) return const [];

    final directMatches =
        await (select(travelPlaces)
              ..where((t) => t.name.lower().like('%$normalized%'))
              ..limit(80))
            .get();

    final locale = _normalizeLocale(languageCode);
    final localizedRows =
        await (select(travelPlaceLocalizedNames)..where(
              (t) =>
                  t.normalizedName.like('%$normalizedQuery%') |
                  t.name.lower().like('%$normalized%'),
            ))
            .get();

    final ids = {
      ...directMatches.map((place) => place.id),
      ...localizedRows.map((row) => row.travelPlaceId),
    }.toList(growable: false);

    if (ids.isEmpty) return const [];

    final places =
        await (select(travelPlaces)
              ..where((t) => t.id.isIn(ids))
              ..limit(80))
            .get();

    final localizedByPlace = <String, List<TravelPlaceLocalizedName>>{};
    for (final row in localizedRows) {
      localizedByPlace
          .putIfAbsent(row.travelPlaceId, () => <TravelPlaceLocalizedName>[])
          .add(row);
    }

    places.sort((left, right) {
      final leftRank = _searchRank(
        normalizedQuery,
        locale,
        left.name,
        localizedByPlace[left.id] ?? const <TravelPlaceLocalizedName>[],
      );
      final rightRank = _searchRank(
        normalizedQuery,
        locale,
        right.name,
        localizedByPlace[right.id] ?? const <TravelPlaceLocalizedName>[],
      );
      if (leftRank != rightRank) return leftRank.compareTo(rightRank);
      return right.population.compareTo(left.population);
    });

    return places.take(30).toList(growable: false);
  }

  /// Check if a country has been loaded (any admin1 place marked as loaded)
  Future<bool> isCountryLoaded(String countryId) async {
    final row =
        await (select(travelPlaces)
              ..where(
                (t) => t.countryId.equals(countryId) & t.isLoaded.equals(true),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  Future<bool> isCountryLocaleFresh(
    String countryId,
    String locale, {
    required int maxAgeMs,
  }) async {
    final normalizedLocale = _normalizeLocale(locale);
    if (normalizedLocale == 'en') return true;

    final totalRow = await customSelect(
      'SELECT COUNT(*) AS c FROM travel_places WHERE country_id = ? AND geoname_id IS NOT NULL',
      variables: [Variable<String>(countryId)],
      readsFrom: {travelPlaces},
    ).getSingle();
    final total = totalRow.read<int>('c');
    if (total == 0) return false;

    final cutoff = DateTime.now().millisecondsSinceEpoch - maxAgeMs;
    final localizedRow = await customSelect(
      '''
      SELECT COUNT(DISTINCT l.travel_place_id) AS c
      FROM travel_place_localized_names l
      INNER JOIN travel_places p ON p.id = l.travel_place_id
      WHERE p.country_id = ?
        AND p.geoname_id IS NOT NULL
        AND l.locale = ?
        AND l.is_primary = 1
        AND l.fetched_at >= ?
      ''',
      variables: [
        Variable<String>(countryId),
        Variable<String>(normalizedLocale),
        Variable<int>(cutoff),
      ],
      readsFrom: {travelPlaceLocalizedNames, travelPlaces},
    ).getSingle();

    return localizedRow.read<int>('c') >= total;
  }

  // ─── Write ───

  Future<void> insertPlace(TravelPlacesCompanion place) async {
    final existing = place.id.present ? await getPlace(place.id.value) : null;
    final preserved = _preservePoiCacheState(place, existing);
    await into(travelPlaces).insert(
      preserved,
      onConflict: DoUpdate(
        (old) => TravelPlacesCompanion(
          countryId: preserved.countryId,
          name: preserved.name,
          source: preserved.source,
          hydrationState: preserved.hydrationState,
          lat: preserved.lat,
          lon: preserved.lon,
          geonameId: preserved.geonameId,
          featureCode: preserved.featureCode,
          adminLevel: preserved.adminLevel,
          population: preserved.population,
          importanceScore: preserved.importanceScore,
          isCapital: preserved.isCapital,
          lastSeededAt: preserved.lastSeededAt,
          poiHydrationState: preserved.poiHydrationState,
          poisHydratedAt: preserved.poisHydratedAt,
        ),
      ),
    );
  }

  /// Idempotent upsert — uses geonameId as conflict key.
  /// Updates name, population, coordinates on conflict.
  Future<void> upsertByGeonameId(TravelPlacesCompanion place) async {
    await into(travelPlaces).insert(
      place,
      onConflict: DoUpdate(
        (old) => TravelPlacesCompanion(
          name: place.name,
          lat: place.lat,
          lon: place.lon,
          population: place.population,
          importanceScore: place.importanceScore,
          featureCode: place.featureCode,
          source: const Value(TravelPlaceSource.geonames),
          hydrationState: const Value(GeographyHydrationState.hydrated),
          lastSeededAt: place.lastSeededAt,
        ),
        target: [travelPlaces.geonameId],
      ),
    );
  }

  Future<void> upsertPlaces(List<TravelPlacesCompanion> places) async {
    for (final place in places) {
      await insertPlace(place);
    }
  }

  /// Mark all places of a country as loaded
  Future<void> markCountryLoaded(String countryId) async {
    await (update(travelPlaces)..where((t) => t.countryId.equals(countryId)))
        .write(const TravelPlacesCompanion(isLoaded: Value(true)));
  }

  Future<bool> isPoiHydrationFresh(
    String placeId, {
    required int maxAgeMs,
  }) async {
    final place = await getPlace(placeId);
    if (place == null) return false;

    final hydratedAt = place.poisHydratedAt;
    if (hydratedAt == null) return false;
    if (place.poiHydrationState == GeographyHydrationState.none) return false;

    final now = DateTime.now().millisecondsSinceEpoch;
    return (now - hydratedAt) < maxAgeMs;
  }

  Future<void> updatePoiHydration(
    String placeId, {
    required String state,
    int? hydratedAt,
  }) async {
    await (update(travelPlaces)..where((t) => t.id.equals(placeId))).write(
      TravelPlacesCompanion(
        lastSeededAt: Value(hydratedAt),
        poiHydrationState: Value(state),
        poisHydratedAt: Value(hydratedAt),
      ),
    );
  }

  TravelPlacesCompanion _preservePoiCacheState(
    TravelPlacesCompanion place,
    TravelPlace? existing,
  ) {
    if (existing == null) return place;
    return place.copyWith(
      lastSeededAt: place.lastSeededAt.present
          ? place.lastSeededAt
          : Value(existing.lastSeededAt),
      poiHydrationState: place.poiHydrationState.present
          ? place.poiHydrationState
          : Value(existing.poiHydrationState),
      poisHydratedAt: place.poisHydratedAt.present
          ? place.poisHydratedAt
          : Value(existing.poisHydratedAt),
    );
  }

  Future<void> updateStatus(String id, String status) async {
    final visitedAt = status == 'visited'
        ? DateTime.now().millisecondsSinceEpoch
        : null;
    await (update(travelPlaces)..where((t) => t.id.equals(id))).write(
      TravelPlacesCompanion(status: Value(status), visitedAt: Value(visitedAt)),
    );
  }

  Future<TravelPlaceLocalizedName?> getLocalizedName(
    String placeId,
    String locale,
  ) async {
    final rows =
        await (select(travelPlaceLocalizedNames)
              ..where(
                (t) =>
                    t.travelPlaceId.equals(placeId) &
                    t.locale.equals(_normalizeLocale(locale)),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.isPrimary),
                (t) => OrderingTerm.desc(t.fetchedAt),
              ])
              ..limit(1))
            .get();
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Stream<TravelPlaceLocalizedName?> watchLocalizedName(
    String placeId,
    String locale,
  ) {
    return (select(travelPlaceLocalizedNames)
          ..where(
            (t) =>
                t.travelPlaceId.equals(placeId) &
                t.locale.equals(_normalizeLocale(locale)),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.isPrimary),
            (t) => OrderingTerm.desc(t.fetchedAt),
          ])
          ..limit(1))
        .watch()
        .map((rows) => rows.isEmpty ? null : rows.first);
  }

  Future<Map<String, String>> getLocalizedNames(
    Iterable<String> placeIds,
    String locale,
  ) async {
    final ids = placeIds.where((id) => id.trim().isNotEmpty).toList();
    if (ids.isEmpty) return const {};

    final rows =
        await (select(travelPlaceLocalizedNames)
              ..where(
                (t) =>
                    t.locale.equals(_normalizeLocale(locale)) &
                    t.travelPlaceId.isIn(ids),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.isPrimary),
                (t) => OrderingTerm.desc(t.fetchedAt),
              ]))
            .get();

    final resolved = <String, String>{};
    for (final row in rows) {
      final trimmed = row.name.trim();
      if (trimmed.isEmpty || resolved.containsKey(row.travelPlaceId)) {
        continue;
      }
      resolved[row.travelPlaceId] = trimmed;
    }

    return resolved;
  }

  Future<void> upsertLocalizedName({
    required String placeId,
    required String locale,
    required String name,
    String source = TravelPlaceSource.geonames,
    int? fetchedAt,
    bool isPrimary = true,
  }) async {
    final normalizedLocale = _normalizeLocale(locale);
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;
    final normalizedName = SearchNormalizer.normalize(trimmedName);
    if (normalizedName.isEmpty) return;

    if (isPrimary) {
      await (update(travelPlaceLocalizedNames)..where(
            (t) =>
                t.travelPlaceId.equals(placeId) &
                t.locale.equals(normalizedLocale) &
                t.isPrimary.equals(true),
          ))
          .write(
            const TravelPlaceLocalizedNamesCompanion(isPrimary: Value(false)),
          );
    }

    await (delete(travelPlaceLocalizedNames)..where(
          (t) =>
              t.travelPlaceId.equals(placeId) &
              t.locale.equals(normalizedLocale) &
              t.normalizedName.equals(normalizedName),
        ))
        .go();

    await into(travelPlaceLocalizedNames).insert(
      TravelPlaceLocalizedNamesCompanion.insert(
        travelPlaceId: placeId,
        locale: normalizedLocale,
        name: trimmedName,
        normalizedName: Value(normalizedName),
        isPrimary: Value(isPrimary),
        source: Value(source),
        fetchedAt: fetchedAt ?? DateTime.now().millisecondsSinceEpoch,
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<void> upsertLocalizedAliases({
    required String placeId,
    required String locale,
    required String primaryName,
    Iterable<String> aliases = const <String>[],
    String source = TravelPlaceSource.geonames,
    int? fetchedAt,
  }) async {
    final effectiveFetchedAt =
        fetchedAt ?? DateTime.now().millisecondsSinceEpoch;
    await upsertLocalizedName(
      placeId: placeId,
      locale: locale,
      name: primaryName,
      source: source,
      fetchedAt: effectiveFetchedAt,
      isPrimary: true,
    );

    final seenNormalized = <String>{SearchNormalizer.normalize(primaryName)};
    final allAliases = <String>{
      ...aliases
          .map((alias) => alias.trim())
          .where((alias) => alias.isNotEmpty),
      ...SearchNormalizer.alternateSpellings(primaryName),
    };

    for (final alias in allAliases) {
      final normalizedAlias = SearchNormalizer.normalize(alias);
      if (normalizedAlias.isEmpty || seenNormalized.contains(normalizedAlias)) {
        continue;
      }
      seenNormalized.add(normalizedAlias);
      await upsertLocalizedName(
        placeId: placeId,
        locale: locale,
        name: alias,
        source: source,
        fetchedAt: effectiveFetchedAt,
        isPrimary: false,
      );
    }
  }

  /// User promotes a place → always visible on map
  Future<void> promotePlace(String id) async {
    await (update(travelPlaces)..where((t) => t.id.equals(id))).write(
      const TravelPlacesCompanion(userPromoted: Value(true)),
    );
  }

  /// Find the nearest TravelPlace to given coordinates.
  /// Uses approximate rectangular distance for speed.
  Future<TravelPlace?> findNearestPlace(double lat, double lon) async {
    // Search within ~50km bounding box
    const delta = 0.5; // ~50km
    final places =
        await (select(travelPlaces)
              ..where(
                (t) =>
                    t.lat.isBetweenValues(lat - delta, lat + delta) &
                    t.lon.isBetweenValues(lon - delta, lon + delta),
              )
              ..limit(20))
            .get();

    if (places.isEmpty) return null;

    // Find closest by simple distance
    TravelPlace? closest;
    double minDist = double.infinity;
    for (final p in places) {
      final d = (p.lat - lat) * (p.lat - lat) + (p.lon - lon) * (p.lon - lon);
      if (d < minDist) {
        minDist = d;
        closest = p;
      }
    }
    return closest;
  }

  /// Insert a minimal TravelPlace (for nearby quick-memory creation)
  Future<void> insertMinimalPlace({
    required String id,
    required String countryId,
    required String name,
    required double lat,
    required double lon,
    String? geonameId,
    String featureCode = 'PPL',
    int adminLevel = 1,
    int population = 0,
    bool isCapital = false,
    String source = TravelPlaceSource.unknown,
    String hydrationState = GeographyHydrationState.stub,
  }) async {
    final roundedLat = (lat * 1000000).roundToDouble() / 1000000;
    final roundedLon = (lon * 1000000).roundToDouble() / 1000000;
    final companion = TravelPlacesCompanion.insert(
      id: id,
      countryId: countryId,
      name: name,
      source: Value(source),
      hydrationState: Value(hydrationState),
      lat: roundedLat,
      lon: roundedLon,
      geonameId: Value(geonameId),
      featureCode: Value(featureCode),
      adminLevel: Value(adminLevel),
      population: Value(population),
      isCapital: Value(isCapital),
    );
    await into(travelPlaces).insert(
      companion,
      onConflict: DoUpdate(
        (old) => TravelPlacesCompanion(
          countryId: companion.countryId,
          name: companion.name,
          source: companion.source,
          hydrationState: companion.hydrationState,
          lat: companion.lat,
          lon: companion.lon,
          geonameId: companion.geonameId,
          featureCode: companion.featureCode,
          adminLevel: companion.adminLevel,
          population: companion.population,
          isCapital: companion.isCapital,
        ),
      ),
    );
  }

  String _normalizeLocale(String? locale) {
    final normalized = locale?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return 'en';
    return normalized;
  }

  int _searchRank(
    String normalizedQuery,
    String locale,
    String canonicalName,
    List<TravelPlaceLocalizedName> localizedRows,
  ) {
    var best = _rankString(
      normalizedQuery,
      SearchNormalizer.normalize(canonicalName),
      base: 30,
    );

    for (final row in localizedRows) {
      final base = row.locale == locale
          ? (row.isPrimary ? 0 : 10)
          : (row.isPrimary ? 20 : 25);
      final rank = _rankString(normalizedQuery, row.normalizedName, base: base);
      if (rank < best) best = rank;
    }

    return best;
  }

  int _rankString(String query, String candidate, {required int base}) {
    if (candidate.isEmpty) return 1000;
    if (candidate == query) return base;
    if (candidate.startsWith(query)) return base + 100;
    if (candidate.contains(query)) return base + 200;
    return 1000;
  }
}
