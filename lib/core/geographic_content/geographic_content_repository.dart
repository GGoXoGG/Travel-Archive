import 'dart:async';
import 'dart:collection';

import 'package:flutter/widgets.dart';

import '../geography/vnext/geo_models.dart';
import '../poi_content/poi_content_models.dart';
import '../poi_content/poi_content_request_session.dart';
import '../poi_content/poi_content_store.dart';
import '../poi_content/wikimedia_commons_service.dart';
import '../services/wikidata_service.dart';
import '../services/wikipedia_service.dart';
import '../services/wikivoyage_service.dart';

typedef GeographicSummaryLoader =
    Future<WikipediaSummary?> Function({
      required int pageId,
      required String languageCode,
    });

typedef GeographicWikidataLoader =
    Future<WikidataPoiEntity?> Function({
      required String wikidataId,
      required String languageCode,
    });

typedef GeographicHeroTitleLoader =
    Future<String?> Function({
      required String wikidataQid,
      required String languageCode,
    });

class GeographicContentBundle {
  final GeoEntityDetailBase base;
  final PoiContentStatus status;
  final PoiContent? content;
  final UnmodifiableListView<PoiMediaAsset> media;

  GeographicContentBundle({
    required this.base,
    required this.status,
    this.content,
    Iterable<PoiMediaAsset> media = const <PoiMediaAsset>[],
  }) : media = UnmodifiableListView<PoiMediaAsset>(
         List<PoiMediaAsset>.unmodifiable(media),
       );

  bool get hasStory => content?.hasBody == true;
  bool get hasMedia => media.isNotEmpty;
}

/// Country and destination editorial content, rooted in immutable V3 IDs.
///
/// Text uses locale page ID -> English page ID. Media uses an exact article
/// lead-image filename (travel-oriented Wikivoyage for countries), then
/// resolves it through Commons for license metadata. Wikidata media is a final
/// identity-bound repair, never a name search.
class GeographicContentRepository {
  static const _positiveTtl = Duration(days: 30);
  static const _negativeTtl = Duration(hours: 24);

  final PoiContentStore _store;
  final WikimediaCommonsService _commons;
  final Future<GeoEntityDetailBase?> Function(GeoEntityKind kind, String id)
  _detailLoader;
  final DateTime Function() _clock;
  final GeographicSummaryLoader _summaryLoader;
  final GeographicWikidataLoader _wikidataLoader;
  final GeographicHeroTitleLoader _heroTitleLoader;
  final Map<String, Future<GeographicContentBundle>> _inflight = {};

  GeographicContentRepository({
    required PoiContentStore store,
    required WikimediaCommonsService commons,
    required Future<GeoEntityDetailBase?> Function(
      GeoEntityKind kind,
      String id,
    )
    detailLoader,
    DateTime Function()? clock,
    GeographicSummaryLoader? summaryLoader,
    GeographicWikidataLoader? wikidataLoader,
    GeographicHeroTitleLoader? heroTitleLoader,
  }) : _store = store,
       _commons = commons,
       _detailLoader = detailLoader,
       _clock = clock ?? DateTime.now,
       _summaryLoader = summaryLoader ?? WikipediaService.fetchSummaryByPageId,
       _wikidataLoader = wikidataLoader ?? WikidataService.fetchPoiEntity,
       _heroTitleLoader =
           heroTitleLoader ?? WikivoyageService.fetchLeadImageFileTitle;

  Future<GeographicContentBundle?> readCached({
    required GeoEntityKind kind,
    required String id,
    required Locale locale,
  }) async {
    final base = await _detailLoader(kind, id);
    if (base == null) return null;
    final key = _canonicalKey(base);
    final content = await _store.readContent(
      canonicalKey: key,
      requestedLanguage: _language(locale.languageCode),
    );
    final media = await _store.readMedia(key);
    if (content == null && media.isEmpty) return null;
    return GeographicContentBundle(
      base: base,
      status: content?.status ?? PoiContentStatus.ready,
      content: content?.content,
      media: media,
    );
  }

  Future<GeographicContentBundle> load({
    required GeoEntityKind kind,
    required String id,
    required Locale locale,
    bool forceRefresh = false,
    PoiContentRequestSession? session,
  }) {
    final language = _language(locale.languageCode);
    final requestKey = '${kind.name}|$id|$language|$forceRefresh';
    final active = session == null ? _inflight[requestKey] : null;
    if (active != null) return active;
    final future = _load(
      kind: kind,
      id: id,
      language: language,
      forceRefresh: forceRefresh,
      session: session,
    );
    if (session == null) _inflight[requestKey] = future;
    future.whenComplete(() {
      if (session == null && identical(_inflight[requestKey], future)) {
        _inflight.remove(requestKey);
      }
    });
    return future;
  }

  Future<GeographicContentBundle> _load({
    required GeoEntityKind kind,
    required String id,
    required String language,
    required bool forceRefresh,
    PoiContentRequestSession? session,
  }) async {
    final base = await _detailLoader(kind, id);
    if (base == null) {
      throw StateError('Geographic entity not found: ${kind.name}:$id');
    }
    final key = _canonicalKey(base);
    final now = _clock().millisecondsSinceEpoch;
    final cachedText = await _store.readContent(
      canonicalKey: key,
      requestedLanguage: language,
    );
    final cachedMedia = await _store.readMedia(key);
    if (!forceRefresh &&
        cachedText?.status == PoiContentStatus.ready &&
        cachedText!.isFreshAt(now) &&
        cachedMedia.isNotEmpty) {
      return GeographicContentBundle(
        base: base,
        status: cachedText.status,
        content: cachedText.content,
        media: cachedMedia,
      );
    }

    WikipediaSummary? summary;
    var resolvedLanguage = language;
    if (base.localeWikipedia != null) {
      summary = await _summaryLoader(
        pageId: base.localeWikipedia!.pageId,
        languageCode: language,
      );
    }
    if (summary == null && language != 'en' && base.englishWikipedia != null) {
      summary = await _summaryLoader(
        pageId: base.englishWikipedia!.pageId,
        languageCode: 'en',
      );
      resolvedLanguage = 'en';
    }

    PoiContent? content = cachedText?.content;
    var status = cachedText?.status ?? PoiContentStatus.empty;
    if (summary != null && summary.summary.trim().isNotEmpty) {
      content = PoiContent(
        canonicalKey: key,
        requestedLanguage: language,
        resolvedLanguage: resolvedLanguage,
        languageOrigin: resolvedLanguage == language
            ? PoiContentLanguageOrigin.exact
            : PoiContentLanguageOrigin.englishFallback,
        title: summary.title,
        body: summary.summary.trim(),
        source: 'wikipedia',
        sourceUrl: summary.pageUrl,
        fetchedAt: now,
        expiresAt: now + _positiveTtl.inMilliseconds,
      );
      status = PoiContentStatus.ready;
      await _store.writeContent(
        canonicalKey: key,
        requestedLanguage: language,
        status: status,
        content: content,
        expiresAt: content.expiresAt,
      );
    } else if (content == null) {
      final expiresAt = now + _negativeTtl.inMilliseconds;
      await _store.writeContent(
        canonicalKey: key,
        requestedLanguage: language,
        status: PoiContentStatus.empty,
        expiresAt: expiresAt,
      );
      status = PoiContentStatus.empty;
    }

    var media = cachedMedia;
    if (session?.isCancelled != true &&
        (forceRefresh || media.isEmpty) &&
        summary != null) {
      final qid = _validQid(base.wikidataQid);
      String? leadImage;
      if (base.kind == GeoEntityKind.country && qid != null) {
        leadImage = await _heroTitleLoader(
          wikidataQid: qid,
          languageCode: language,
        );
      }
      final articleLead = summary.imageFileTitle?.trim();
      if ((leadImage == null || leadImage.isEmpty) &&
          _isEditorialHeroTitle(articleLead)) {
        leadImage = articleLead;
      }
      if ((leadImage == null || leadImage.isEmpty) && qid != null) {
        leadImage = await _heroTitleLoader(
          wikidataQid: qid,
          languageCode: language,
        );
      }
      if (leadImage != null && leadImage.isNotEmpty) {
        media = await _commons.resolveFileTitles(
          canonicalKey: key,
          fileTitles: <String>[leadImage],
          session: session,
        );
      }
      if (media.isEmpty && session?.isCancelled != true) {
        if (qid != null) {
          final entity = await _wikidataLoader(
            wikidataId: qid,
            languageCode: 'en',
          );
          if (entity != null && session?.isCancelled != true) {
            media = await _commons.resolveMedia(
              canonicalKey: key,
              imageClaims: entity.imageClaims,
              commonsCategory: base.kind == GeoEntityKind.country
                  ? null
                  : entity.commonsCategory,
              wikidataQid: base.kind == GeoEntityKind.country ? null : qid,
              session: session,
            );
          }
        }
      }
      if (media.isNotEmpty) await _store.replaceMedia(key, media);
    }

    return GeographicContentBundle(
      base: base,
      status: status,
      content: content,
      media: media,
    );
  }

  static String _canonicalKey(GeoEntityDetailBase base) =>
      'geo:${base.kind.name}:${base.stableId}';

  static String _language(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized.isEmpty ? 'en' : normalized;
  }

  static String? _validQid(String? value) {
    final qid = value?.trim().toUpperCase();
    return qid != null && RegExp(r'^Q[1-9][0-9]*$').hasMatch(qid) ? qid : null;
  }

  static bool _isEditorialHeroTitle(String? value) {
    final title = value?.trim().toLowerCase();
    if (title == null || title.isEmpty || title.endsWith('.svg')) return false;
    return !RegExp(
      r'(^|[ _-])(flag|map|locator|logo|emblem|seal|icon|diagram|symbol)([ _.-]|$)|coat[ _-]of[ _-]arms|orthographic',
    ).hasMatch(title);
  }
}
