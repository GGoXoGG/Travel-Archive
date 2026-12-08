import 'dart:async';

import 'package:flutter/widgets.dart';

import '../database/app_database.dart';
import '../geography/vnext/geo_models.dart';
import '../services/wikidata_service.dart';
import '../services/wikipedia_service.dart';
import 'poi_content_models.dart';
import 'poi_content_request_session.dart';
import 'poi_content_store.dart';
import 'wikimedia_commons_service.dart';

/// VNext POI content pipeline.
///
/// Identity and routing always start from immutable geo_core/locale data.
/// Wikipedia text and Commons media are fetched independently and cached in
/// the disposable geo_cache.db. Wikidata is repair/fallback identity only.
class PoiContentRepository {
  static const Duration _positiveTtl = Duration(days: 30);
  static const Duration _negativeRetry = Duration(hours: 24);

  final PoiContentStore _store;
  final WikimediaCommonsService _commons;
  final Future<GeoPoiDetailBase?> Function(String stableId) _detailLoader;
  final DateTime Function() _clock;
  final Map<String, Future<PoiContentBundle>> _inflight = {};

  PoiContentRepository({
    required PoiContentStore store,
    required WikimediaCommonsService commons,
    required Future<GeoPoiDetailBase?> Function(String stableId) detailLoader,
    DateTime Function()? clock,
  }) : _store = store,
       _commons = commons,
       _detailLoader = detailLoader,
       _clock = clock ?? DateTime.now;

  Future<PoiContentBundle?> readCached(
    Poi poi, {
    required Locale locale,
  }) async {
    final canonical = _canonical(poi, null);
    final content = await _store.readContent(
      canonicalKey: canonical.canonicalKey,
      requestedLanguage: _language(locale.languageCode),
    );
    final media = await _store.readMedia(canonical.canonicalKey);
    if (content == null && media.isEmpty) return null;
    return PoiContentBundle(
      canonicalPoi: canonical,
      status: content?.status ?? PoiContentStatus.ready,
      content: content?.content,
      media: media,
      retryAt: content?.retryAt,
      failureCode: content?.failureCode,
    );
  }

  Future<PoiContentBundle> load(
    Poi poi, {
    required Locale locale,
    bool forceRefresh = false,
    PoiContentRequestSession? session,
  }) {
    final language = _language(locale.languageCode);
    final key = '${poi.id}|$language|$forceRefresh';
    final current = session == null ? _inflight[key] : null;
    if (current != null) return current;
    final future = _load(
      poi,
      language: language,
      forceRefresh: forceRefresh,
      session: session,
    );
    if (session == null) _inflight[key] = future;
    future.whenComplete(() {
      if (session == null && identical(_inflight[key], future)) {
        _inflight.remove(key);
      }
    });
    return future;
  }

  Future<PoiContentBundle> _load(
    Poi poi, {
    required String language,
    required bool forceRefresh,
    PoiContentRequestSession? session,
  }) async {
    if (poi.isUserCreated) return _loadUserPoi(poi, language);

    final base = await _detailLoader(poi.id);
    final canonical = _canonical(poi, base);
    await _store.upsertCanonicalPoi(canonical);
    if (base == null) {
      return PoiContentBundle(
        canonicalPoi: canonical,
        status: PoiContentStatus.empty,
      );
    }

    final now = _clock().millisecondsSinceEpoch;
    final cached = await _store.readContent(
      canonicalKey: canonical.canonicalKey,
      requestedLanguage: language,
    );
    final cachedMedia = await _store.readMedia(canonical.canonicalKey);
    if (!forceRefresh && cached != null) {
      if (cached.status == PoiContentStatus.ready && cached.isFreshAt(now)) {
        return PoiContentBundle(
          canonicalPoi: canonical,
          status: cached.status,
          content: cached.content,
          media: cachedMedia,
        );
      }
      if (cached.retryBlockedAt(now)) {
        return PoiContentBundle(
          canonicalPoi: canonical,
          status: cached.status,
          content: cached.content,
          media: cachedMedia,
          retryAt: cached.retryAt,
          failureCode: cached.failureCode,
        );
      }
    }

    // Text and media resolve independently; a failure in one path does not
    // erase usable cached data from the other path.
    final textFuture = _resolveText(
      base,
      canonicalKey: canonical.canonicalKey,
      requestedLanguage: language,
      cached: cached,
    );
    final mediaFuture = _resolveMedia(
      base,
      canonicalKey: canonical.canonicalKey,
      cached: cachedMedia,
      session: session,
    );
    final results = await Future.wait<Object?>([textFuture, mediaFuture]);
    final storedText = results[0] as StoredPoiContent;
    final media = results[1] as List<PoiMediaAsset>;
    return PoiContentBundle(
      canonicalPoi: canonical,
      status: storedText.status,
      content: storedText.content,
      media: media,
      retryAt: storedText.retryAt,
      failureCode: storedText.failureCode,
    );
  }

  Future<PoiContentBundle> _loadUserPoi(Poi poi, String language) async {
    final canonical = _canonical(poi, null);
    final body = poi.description?.trim();
    if (body == null || body.isEmpty) {
      return PoiContentBundle(
        canonicalPoi: canonical,
        status: PoiContentStatus.empty,
      );
    }
    final now = _clock().millisecondsSinceEpoch;
    return PoiContentBundle(
      canonicalPoi: canonical,
      status: PoiContentStatus.ready,
      content: PoiContent(
        canonicalKey: canonical.canonicalKey,
        requestedLanguage: language,
        resolvedLanguage: language,
        languageOrigin: PoiContentLanguageOrigin.legacy,
        title: poi.name,
        body: body,
        source: 'user',
        fetchedAt: now,
        expiresAt: now + _positiveTtl.inMilliseconds,
      ),
    );
  }

  Future<StoredPoiContent> _resolveText(
    GeoPoiDetailBase base, {
    required String canonicalKey,
    required String requestedLanguage,
    StoredPoiContent? cached,
  }) async {
    final now = _clock().millisecondsSinceEpoch;
    try {
      final localeRoute = base.localeWikipedia;
      if (localeRoute != null) {
        final summary = await WikipediaService.fetchSummaryByPageId(
          pageId: localeRoute.pageId,
          languageCode: requestedLanguage,
        );
        final body = summary?.summary.trim();
        if (summary != null && body != null && body.isNotEmpty) {
          final content = _wikipediaContent(
            canonicalKey,
            requestedLanguage,
            requestedLanguage,
            summary,
            now,
          );
          await _store.writeContent(
            canonicalKey: canonicalKey,
            requestedLanguage: requestedLanguage,
            status: PoiContentStatus.ready,
            content: content,
            expiresAt: content.expiresAt,
          );
          return StoredPoiContent(
            status: PoiContentStatus.ready,
            content: content,
            expiresAt: content.expiresAt,
          );
        }
      }

      final englishRoute = base.englishWikipedia;
      if (englishRoute != null &&
          (localeRoute == null || englishRoute.pageId != localeRoute.pageId)) {
        final summary = await WikipediaService.fetchSummaryByPageId(
          pageId: englishRoute.pageId,
          languageCode: 'en',
        );
        final body = summary?.summary.trim();
        if (summary != null && body != null && body.isNotEmpty) {
          final content = _wikipediaContent(
            canonicalKey,
            requestedLanguage,
            'en',
            summary,
            now,
          );
          await _store.writeContent(
            canonicalKey: canonicalKey,
            requestedLanguage: requestedLanguage,
            status: PoiContentStatus.ready,
            content: content,
            expiresAt: content.expiresAt,
          );
          return StoredPoiContent(
            status: PoiContentStatus.ready,
            content: content,
            expiresAt: content.expiresAt,
          );
        }
      }

      // QID fallback is reached only after immutable locale/English routing
      // has no usable text.
      final qid = _validQid(base.wikidataQid);
      if (qid != null) {
        final entity = await WikidataService.fetchPoiEntity(
          wikidataId: qid,
          languageCode: requestedLanguage,
        );
        final body = entity?.requestedDescription?.trim().isNotEmpty == true
            ? entity!.requestedDescription!.trim()
            : entity?.englishDescription?.trim();
        if (body != null && body.isNotEmpty) {
          final content = PoiContent(
            canonicalKey: canonicalKey,
            requestedLanguage: requestedLanguage,
            resolvedLanguage:
                entity?.requestedDescription?.trim().isNotEmpty == true
                ? requestedLanguage
                : 'en',
            languageOrigin:
                entity?.requestedDescription?.trim().isNotEmpty == true
                ? PoiContentLanguageOrigin.exact
                : PoiContentLanguageOrigin.englishFallback,
            body: body,
            source: 'wikidata',
            fetchedAt: now,
            expiresAt: now + _positiveTtl.inMilliseconds,
          );
          await _store.writeContent(
            canonicalKey: canonicalKey,
            requestedLanguage: requestedLanguage,
            status: PoiContentStatus.ready,
            content: content,
            expiresAt: content.expiresAt,
          );
          return StoredPoiContent(
            status: PoiContentStatus.ready,
            content: content,
            expiresAt: content.expiresAt,
          );
        }
      }

      final expires = now + _positiveTtl.inMilliseconds;
      await _store.writeContent(
        canonicalKey: canonicalKey,
        requestedLanguage: requestedLanguage,
        status: PoiContentStatus.empty,
        expiresAt: expires,
      );
      return StoredPoiContent(
        status: PoiContentStatus.empty,
        expiresAt: expires,
      );
    } catch (_) {
      final retryAt = now + _negativeRetry.inMilliseconds;
      await _store.writeContent(
        canonicalKey: canonicalKey,
        requestedLanguage: requestedLanguage,
        status: PoiContentStatus.retryableError,
        content: cached?.content,
        expiresAt: cached?.expiresAt ?? now,
        retryAt: retryAt,
        failureCode: 'content_unavailable',
      );
      return StoredPoiContent(
        status: PoiContentStatus.retryableError,
        content: cached?.content,
        expiresAt: cached?.expiresAt ?? now,
        retryAt: retryAt,
        failureCode: 'content_unavailable',
      );
    }
  }

  Future<List<PoiMediaAsset>> _resolveMedia(
    GeoPoiDetailBase base, {
    required String canonicalKey,
    required List<PoiMediaAsset> cached,
    PoiContentRequestSession? session,
  }) async {
    try {
      if (session?.isCancelled == true) return cached;
      if (base.commonsPageIds.isNotEmpty) {
        final media = await _commons.resolvePageIds(
          canonicalKey: canonicalKey,
          pageIds: base.commonsPageIds,
          session: session,
        );
        if (media.isNotEmpty) {
          await _store.replaceMedia(canonicalKey, media);
          return media;
        }
      }

      // Media repair may consult QID only when immutable Commons hints are
      // missing/stale. This never blocks the text route above.
      final qid = _validQid(base.wikidataQid);
      if (session?.isCancelled == true) return cached;
      if (qid != null) {
        final entity = await WikidataService.fetchPoiEntity(
          wikidataId: qid,
          languageCode: 'en',
        );
        if (entity != null) {
          if (session?.isCancelled == true) return cached;
          final media = await _commons.resolveMedia(
            canonicalKey: canonicalKey,
            imageClaims: entity.imageClaims,
            commonsCategory: entity.commonsCategory,
            wikidataQid: qid,
            session: session,
          );
          if (media.isNotEmpty) {
            await _store.replaceMedia(canonicalKey, media);
            return media;
          }
        }
      }
    } catch (_) {
      return cached;
    }
    return cached;
  }

  PoiContent _wikipediaContent(
    String canonicalKey,
    String requestedLanguage,
    String resolvedLanguage,
    WikipediaSummary summary,
    int now,
  ) => PoiContent(
    canonicalKey: canonicalKey,
    requestedLanguage: requestedLanguage,
    resolvedLanguage: resolvedLanguage,
    languageOrigin: requestedLanguage == resolvedLanguage
        ? PoiContentLanguageOrigin.exact
        : PoiContentLanguageOrigin.englishFallback,
    title: summary.title,
    body: summary.summary.trim(),
    source: 'wikipedia',
    sourceUrl: summary.pageUrl,
    fetchedAt: now,
    expiresAt: now + _positiveTtl.inMilliseconds,
  );

  CanonicalPoi _canonical(Poi poi, GeoPoiDetailBase? base) {
    final now = _clock().millisecondsSinceEpoch;
    return CanonicalPoi(
      poiId: poi.id,
      canonicalKey: 'poi:${poi.id}',
      wikidataId: _validQid(base?.wikidataQid ?? poi.wikidataId),
      resolutionSource: poi.isUserCreated ? 'user' : 'geo_vnext',
      resolvedAt: now,
    );
  }

  String _language(String raw) {
    final value = raw.trim().toLowerCase();
    return value.isEmpty ? 'en' : value;
  }

  String? _validQid(String? raw) {
    final value = raw?.trim().toUpperCase();
    if (value == null || !RegExp(r'^Q[1-9][0-9]*$').hasMatch(value)) {
      return null;
    }
    return value;
  }
}
