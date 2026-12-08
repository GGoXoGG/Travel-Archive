import '../database/app_database.dart';
import '../geography/vnext/geo_entity_repository.dart';

/// One visited universe for dashboard totals, Atlas summaries and drilldowns.
/// Visits and memories are independent evidence; their union counts a place
/// once. Parent membership comes from the repository so explicit parent
/// overrides and catalog redirects retain their existing semantics.
class VisitedGeographyService {
  final AppDatabase _db;
  final GeoEntityRepository _repository;

  const VisitedGeographyService(this._db, this._repository);

  Future<VisitedGeographySnapshot> load({List<Country>? countries}) async {
    final rows = await _db.customSelect('''
      SELECT CASE WHEN g.user_poi_id IS NULL THEN 'reference_poi' ELSE 'user_poi' END AS kind,
             COALESCE(g.reference_poi_stable_id,u.id,g.user_poi_id) AS id,
             COALESCE(u.name,g.snapshot_name,'') AS name,
             COALESCE(u.category_key,g.snapshot_category_key,'other') AS category,
             COALESCE(u.destination_stable_id,g.destination_stable_id) AS destination,
             COALESCE(u.country_iso2,g.country_iso2) AS country,
             COUNT(*) AS memory_count
      FROM memory_geo_links g
      LEFT JOIN user_pois u ON u.id=g.user_poi_id OR u.stable_id=g.user_poi_id
      WHERE g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
      GROUP BY 1,2,3,4,5,6
      UNION ALL
      SELECT CASE WHEN u.id IS NULL THEN 'reference_poi' ELSE 'user_poi' END,
             COALESCE(u.id,v.subject_id),COALESCE(u.name,''),
             COALESCE(u.category_key,'other'),u.destination_stable_id,u.country_iso2,0
      FROM patch5_visit_records v
      LEFT JOIN user_pois u ON u.id=v.subject_id OR u.stable_id=v.subject_id
      WHERE v.subject_kind='poi' AND v.deleted_at IS NULL
      GROUP BY v.subject_id
    ''').get();

    final rawReferenceIds = rows
        .where((row) => row.read<String>('kind') == 'reference_poi')
        .map((row) => row.read<String>('id'))
        .toSet();
    final canonicalPois = await _repository.canonicalPoiIds(rawReferenceIds);
    final pois = {
      for (final poi in await _repository.immutablePoisByIds(rawReferenceIds))
        poi.stableId: poi,
    };
    final rawDestinationIds = {
      ...pois.values.map((poi) => poi.destinationStableId),
      ...rows
          .map((row) => row.readNullable<String>('destination'))
          .whereType<String>(),
    };
    final canonicalDestinations = await _repository.canonicalDestinationIds(
      rawDestinationIds,
    );
    final visitedDestinationIds = (await _repository.visitedDestinationIds())
        .where((id) => !id.startsWith('country:'))
        .toSet();
    final destinations = {
      for (final destination in await _repository.immutableDestinationsByIds({
        ...rawDestinationIds,
        ...visitedDestinationIds,
      }))
        destination.stableId: destination,
    };
    final countryRows = countries ?? await _repository.countries();
    final countryNames = {
      for (final country in countryRows) country.id: country.name,
    };
    final places = <String, VisitedGeographyPlace>{};
    for (final row in rows) {
      final kind = row.read<String>('kind');
      final rawId = row.read<String>('id');
      final id = kind == 'reference_poi'
          ? canonicalPois[rawId] ?? rawId
          : rawId;
      final key = '$kind:$id';
      final previous = places[key];
      final poi = kind == 'reference_poi' ? pois[id] : null;
      final memoryCount = row.read<int>('memory_count');
      // A visit without a resolvable subject must not resurrect a deleted
      // user POI (including old stable-ID aliases). Memories can still supply
      // their saved display snapshot when catalog content is unavailable.
      if (kind == 'reference_poi' && poi == null && memoryCount == 0) continue;
      final rawDestination =
          poi?.destinationStableId ?? row.readNullable<String>('destination');
      final destinationId =
          canonicalDestinations[rawDestination] ??
          rawDestination ??
          previous?.destinationId;
      final destination = destinations[destinationId];
      final countryId =
          destination?.countryIso2 ??
          row.readNullable<String>('country') ??
          previous?.countryId;
      final name = row.read<String>('name');
      places[key] = VisitedGeographyPlace(
        id: id,
        name: poi?.name ?? (name.isEmpty ? previous?.name ?? id : name),
        category:
            poi?.categoryKey ??
            previous?.category ??
            row.read<String>('category'),
        destinationId: destinationId,
        destinationName: destination?.name ?? previous?.destinationName,
        countryId: countryId,
        countryName: countryNames[countryId],
        memoryCount: (previous?.memoryCount ?? 0) + memoryCount,
      );
    }
    return VisitedGeographySnapshot(
      places: places.values.toList(growable: false),
      destinationIds: visitedDestinationIds,
      countryIds: {
        for (final country in countryRows)
          if (country.status == 'visited') country.id,
      },
      destinationCountries: {
        for (final id in visitedDestinationIds)
          if (destinations[id] != null) id: destinations[id]!.countryIso2,
      },
    );
  }
}

class VisitedGeographySnapshot {
  final List<VisitedGeographyPlace> places;
  final Set<String> destinationIds;
  final Set<String> countryIds;
  final Map<String, String> destinationCountries;

  VisitedGeographySnapshot({
    required this.places,
    required this.destinationIds,
    required this.countryIds,
    required this.destinationCountries,
  });

  // Build each index once, rather than scanning every visited POI for every
  // row of the country/destination explorers.
  late final _placesByCountry = _counts(places.map((place) => place.countryId));
  late final _placesByDestination = _counts(
    places.map((place) => place.destinationId),
  );
  late final _destinationsByCountry = _counts(destinationCountries.values);

  int placesInCountry(String id) => _placesByCountry[id] ?? 0;
  int placesInDestination(String id) => _placesByDestination[id] ?? 0;
  int destinationsInCountry(String id) => _destinationsByCountry[id] ?? 0;

  static Map<String, int> _counts(Iterable<String?> ids) {
    final result = <String, int>{};
    for (final id in ids) {
      if (id != null) result[id] = (result[id] ?? 0) + 1;
    }
    return result;
  }
}

class VisitedGeographyPlace {
  final String id;
  final String name;
  final String category;
  final String? destinationId;
  final String? destinationName;
  final String? countryId;
  final String? countryName;
  final int memoryCount;

  const VisitedGeographyPlace({
    required this.id,
    required this.name,
    required this.category,
    required this.destinationId,
    required this.destinationName,
    required this.countryId,
    required this.countryName,
    required this.memoryCount,
  });
}
