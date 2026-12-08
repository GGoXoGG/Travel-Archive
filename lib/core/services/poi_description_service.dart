import 'package:flutter/widgets.dart';

import '../database/app_database.dart';
import '../geography/vnext/geo_models.dart';
import '../geography/vnext/user_geo_store.dart';
import '../poi_content/poi_content_models.dart';
import 'poi_detail_models.dart';
import 'wikidata_service.dart';
import 'wikipedia_service.dart';

typedef PoiDetailBaseLoader =
    Future<GeoPoiDetailBase?> Function(String stableId);

/// Compatibility facade for callers that still consume [TripPoiDetail].
///
/// Identity and locale routing come exclusively from the active VNext
/// geography package. User-created POIs remain in [UserGeoStore]. Name-based
/// Wikipedia/Wikidata discovery and the historical OpenTripMap detail path are
/// intentionally not part of this service.
class PoiDescriptionService {
  final PoiDetailBaseLoader _detailLoader;
  final Future<String> Function() _activeLocaleLoader;
  final UserGeoStore _userStore;

  const PoiDescriptionService({
    required PoiDetailBaseLoader detailLoader,
    required Future<String> Function() activeLocaleLoader,
    required UserGeoStore userStore,
  }) : _detailLoader = detailLoader,
       _activeLocaleLoader = activeLocaleLoader,
       _userStore = userStore;

  Future<TripPoiDetail?> load(Poi poi, {required Locale locale}) async {
    if (poi.isUserCreated) return _loadUserPoi(poi);

    final base = await _detailLoader(poi.id);
    if (base == null) return _fallbackFromProjection(poi);

    final requestedLanguage = _language(locale.languageCode);
    final activeLanguage = _language(await _activeLocaleLoader());
    WikipediaSummary? summary;

    final localeRoute = base.localeWikipedia;
    if (localeRoute != null) {
      summary = await WikipediaService.fetchSummaryByPageId(
        pageId: localeRoute.pageId,
        languageCode: activeLanguage,
      );
    }

    final englishRoute = base.englishWikipedia;
    if (summary == null &&
        englishRoute != null &&
        (localeRoute == null || englishRoute.pageId != localeRoute.pageId)) {
      summary = await WikipediaService.fetchSummaryByPageId(
        pageId: englishRoute.pageId,
        languageCode: 'en',
      );
    }

    WikidataPoiEntity? entity;
    final qid = _validQid(base.wikidataQid ?? base.poi.wikidataQid);
    if (summary == null && qid != null) {
      entity = await WikidataService.fetchPoiEntity(
        wikidataId: qid,
        languageCode: requestedLanguage,
      );
    }

    final description =
        _nonEmpty(summary?.summary) ??
        _nonEmpty(entity?.requestedDescription) ??
        _nonEmpty(entity?.englishDescription) ??
        _nonEmpty(poi.description);
    final wikiTitle =
        _nonEmpty(summary?.title) ??
        _nonEmpty(entity?.requestedWikipediaTitle) ??
        _nonEmpty(entity?.englishWikipediaTitle);
    final wikiLanguage =
        summary?.languageCode ??
        (entity?.requestedWikipediaTitle != null ? requestedLanguage : 'en');

    return TripPoiDetail(
      xid: '',
      name: _nonEmpty(base.poi.name) ?? poi.name,
      description: description,
      imageUrl: summary?.imageUrl ?? poi.imageUrl,
      wikiTitle: wikiTitle,
      wikiUrl:
          summary?.pageUrl ??
          (wikiTitle == null
              ? null
              : WikipediaService.buildPageUrl(wikiTitle, wikiLanguage)),
      wikidataId: qid,
    );
  }

  Future<TripPoiDetail?> _loadUserPoi(Poi poi) async {
    final record = await _userStore.userPoi(poi.id);
    final description =
        _nonEmpty(record?.description) ?? _nonEmpty(poi.description);
    if (description == null) return null;
    return TripPoiDetail(
      xid: '',
      name: _nonEmpty(record?.name) ?? poi.name,
      description: description,
      imageUrl: poi.imageUrl,
    );
  }

  TripPoiDetail? _fallbackFromProjection(Poi poi) {
    final description = _nonEmpty(poi.description);
    if (description == null) return null;
    return TripPoiDetail(
      xid: '',
      name: poi.name,
      description: description,
      imageUrl: poi.imageUrl,
      wikidataId: _validQid(poi.wikidataId),
    );
  }

  static String _language(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized.isEmpty ? 'en' : normalized;
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static String? _validQid(String? value) {
    final normalized = value?.trim().toUpperCase();
    return normalized != null && RegExp(r'^Q[1-9][0-9]*$').hasMatch(normalized)
        ? normalized
        : null;
  }
}
