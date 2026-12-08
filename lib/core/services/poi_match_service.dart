import '../database/app_database.dart';
import '../geography/vnext/geo_entity_repository.dart';
import '../geography/vnext/geo_models.dart';
import '../geography/vnext/user_geo_store.dart';

/// Stable-ID-only POI matcher.
///
/// There is no remote discovery branch and no reference-row copying.
/// Candidates come from the immutable VNext worker plus user-owned POIs.
class PoiMatchService {
  final Future<GeoEntityRepository> Function() _repositoryLoader;
  final UserGeoStore _userStore;

  const PoiMatchService({
    required Future<GeoEntityRepository> Function() repositoryLoader,
    required UserGeoStore userStore,
  }) : _repositoryLoader = repositoryLoader,
       _userStore = userStore;

  Future<List<PoiMatchCandidate>> findCandidates(
    double lat,
    double lon, {
    int radiusMeters = 1000,
    int limit = 40,
    String? languageCode,
  }) async {
    final repository = await _repositoryLoader();
    final results = await Future.wait<Object>([
      repository.immutableNearby(
        lat: lat,
        lon: lon,
        radiusMeters: radiusMeters.toDouble(),
        limit: limit,
      ),
      _userStore.nearbyUserPoiCandidates(
        lat: lat,
        lon: lon,
        radiusMeters: radiusMeters.toDouble(),
        limit: limit,
      ),
    ]);
    final references = results[0] as List<GeoNearbyItem>;
    final userCandidates = results[1] as List<UserPoiNearbyCandidate>;
    final candidates = <PoiMatchCandidate>[
      for (final poi in references)
        PoiMatchCandidate(
          poiId: poi.stableId,
          placeId: poi.destinationStableId,
          name: poi.name,
          type: poi.categoryKey,
          lat: poi.lat,
          lon: poi.lon,
          distanceMeters: poi.distanceMeters,
          isLocal: true,
        ),
      for (final candidate in userCandidates)
        PoiMatchCandidate(
          poiId: candidate.poi.id,
          placeId: candidate.poi.destinationStableId,
          name: candidate.poi.name,
          type: candidate.poi.categoryKey,
          lat: candidate.poi.lat,
          lon: candidate.poi.lon,
          distanceMeters: candidate.distanceMeters,
          isLocal: true,
        ),
    ]..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return candidates.take(limit).toList(growable: false);
  }

  Future<ResolvedPoiSelection> resolvePoiById(String poiId) async {
    final repository = await _repositoryLoader();
    final poi = await repository.poi(poiId);
    if (poi == null) throw StateError('POI is not present in VNext/user data');
    final place = poi.travelPlaceId.trim().isEmpty
        ? null
        : await repository.destination(poi.travelPlaceId);
    return ResolvedPoiSelection(
      poiId: poi.id,
      poiName: poi.name,
      poiType: poi.type,
      placeId: poi.travelPlaceId,
      placeName: place?.name,
    );
  }

  Future<ResolvedPoiSelection> resolveCandidate(
    PoiMatchCandidate candidate,
  ) async {
    final id = candidate.poiId?.trim();
    if (id != null && id.isNotEmpty) return resolvePoiById(id);
    final destinationId = candidate.placeId?.trim();
    final country = candidate.placeCountryCode?.trim().toUpperCase();
    if (destinationId == null ||
        destinationId.isEmpty ||
        country == null ||
        country.isEmpty) {
      throw StateError('A custom place requires a VNext destination identity');
    }
    final userPoi = await _userStore.createUserPoi(
      destinationStableId: destinationId,
      countryIso2: country,
      name: candidate.name,
      lat: candidate.lat,
      lon: candidate.lon,
      categoryKey: candidate.type,
    );
    final repository = await _repositoryLoader();
    final place = await repository.destination(destinationId);
    return ResolvedPoiSelection(
      poiId: userPoi.id,
      poiName: userPoi.name,
      poiType: userPoi.categoryKey,
      placeId: userPoi.destinationStableId,
      placeName: place?.name,
    );
  }

  Future<ResolvedPoiSelection> ensurePlacePoiById(String placeId) async {
    final repository = await _repositoryLoader();
    final place = await repository.destination(placeId);
    if (place == null) throw StateError('Destination not found');
    return ensurePlacePoi(place);
  }

  Future<ResolvedPoiSelection> ensurePlacePoi(TravelDestination place) async =>
      ResolvedPoiSelection(
        poiId: 'destination:${place.id}',
        poiName: place.name,
        poiType: 'destination_memory_anchor',
        placeId: place.id,
        placeName: place.name,
      );

  Future<ResolvedPoiSelection> ensureCountryPoiById(String countryId) async {
    final repository = await _repositoryLoader();
    final country = await repository.country(countryId);
    if (country == null) throw StateError('Country not found');
    return ensureCountryPoi(country);
  }

  Future<ResolvedPoiSelection> ensureCountryPoi(Country country) async =>
      ResolvedPoiSelection(
        poiId: 'country:${country.id}',
        poiName: country.name,
        poiType: 'country_memory_anchor',
        placeName: country.name,
      );
}

class PoiMatchCandidate {
  final String? poiId;
  final String? placeId;
  final String? placeName;
  final String? placeGeonameId;
  final String? placeCountryCode;
  final String name;
  final String type;
  final double lat;
  final double lon;
  final double distanceMeters;
  final bool isLocal;

  const PoiMatchCandidate({
    this.poiId,
    this.placeId,
    this.placeName,
    this.placeGeonameId,
    this.placeCountryCode,
    required this.name,
    required this.type,
    required this.lat,
    required this.lon,
    required this.distanceMeters,
    required this.isLocal,
  });
}

class ResolvedPoiSelection {
  final String poiId;
  final String poiName;
  final String poiType;
  final String? placeId;
  final String? placeName;
  const ResolvedPoiSelection({
    required this.poiId,
    required this.poiName,
    required this.poiType,
    this.placeId,
    this.placeName,
  });
}
