import 'package:flutter/widgets.dart';

import '../database/app_database.dart';
import '../geography/vnext/geo_entity_repository.dart';
import '../utils/search_normalizer.dart';
import 'poi_detail_models.dart';
import 'poi_description_service.dart';

/// Locale-pack backed display resolver. Geographic DTOs returned by the VNext
/// repository are already localized with English fallback, so there are no
/// secondary localized-name tables or provider fallbacks here.
class LocalizedContentService {
  final PoiDescriptionService _poiDescriptionService;
  final Future<GeoEntityRepository> Function() _geoRepositoryLoader;

  const LocalizedContentService({
    required PoiDescriptionService poiDescriptionService,
    required Future<GeoEntityRepository> Function() geoRepositoryLoader,
  }) : _poiDescriptionService = poiDescriptionService,
       _geoRepositoryLoader = geoRepositoryLoader;

  String countryDisplayName(Country country, Locale locale) => country.name;

  String countryDisplayNameByCode(
    String countryId,
    Locale locale, {
    String? fallbackName,
  }) => _nonEmpty(fallbackName) ?? countryId.toUpperCase();

  Future<String> resolvePlaceDisplayName(
    TravelDestination place,
    Locale locale,
  ) async => place.name;

  Future<Map<String, String>> resolvePlaceDisplayNames(
    Iterable<TravelDestination> places,
    Locale locale,
  ) async => {for (final place in places) place.id: place.name};

  Future<String> resolvePlaceDisplayNameById(
    String placeId,
    Locale locale, {
    String? fallbackName,
  }) async {
    final place = await (await _geoRepositoryLoader()).destination(placeId);
    return _nonEmpty(place?.name) ?? _nonEmpty(fallbackName) ?? placeId;
  }

  Future<String> resolvePoiDisplayName(Poi poi, Locale locale) async =>
      poi.name;

  Future<Map<String, String>> resolvePoiDisplayNames(
    Iterable<Poi> pois,
    Locale locale,
  ) async => {for (final poi in pois) poi.id: poi.name};

  Future<String> resolvePoiDisplayNameById(
    String poiId,
    Locale locale, {
    String? fallbackName,
  }) async {
    final poi = await (await _geoRepositoryLoader()).poi(poiId);
    return _nonEmpty(poi?.name) ?? _nonEmpty(fallbackName) ?? poiId;
  }

  String locationLabel({
    String? placeName,
    String? countryId,
    String? countryName,
    required Locale locale,
  }) {
    final parts = <String>[];
    final place = _nonEmpty(placeName);
    if (place != null) parts.add(place);
    final country = _nonEmpty(countryName) ?? _nonEmpty(countryId);
    if (country != null) parts.add(country);
    return parts.join(', ');
  }

  bool matchesQuery(
    String query, {
    required String primary,
    Iterable<String?> alternates = const [],
  }) => SearchNormalizer.matches(query, <String?>[
    primary,
    ...alternates.whereType<String>(),
  ]);

  Future<TripPoiDetail?> loadPoiDetail(Poi poi, {required Locale locale}) =>
      _poiDescriptionService.load(poi, locale: locale);

  String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
