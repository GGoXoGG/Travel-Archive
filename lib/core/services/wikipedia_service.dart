import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../utils/search_normalizer.dart';
import 'wikimedia_request_headers.dart';

class WikipediaSummary {
  final String languageCode;
  final String title;
  final String summary;
  final String? pageUrl;
  final String? imageUrl;
  final String? imageFileTitle;

  const WikipediaSummary({
    required this.languageCode,
    required this.title,
    required this.summary,
    this.pageUrl,
    this.imageUrl,
    this.imageFileTitle,
  });
}

class WikipediaService {
  static final Map<String, String?> _langLinkCache = <String, String?>{};
  static final Map<String, Future<String?>> _langLinkInflight =
      <String, Future<String?>>{};
  static final Map<String, List<String>> _titleSearchCache =
      <String, List<String>>{};
  static final Map<String, Future<List<String>>> _titleSearchInflight =
      <String, Future<List<String>>>{};
  static final Map<String, WikipediaSummary?> _summaryCache =
      <String, WikipediaSummary?>{};
  static final Map<String, Future<WikipediaSummary?>> _summaryInflight =
      <String, Future<WikipediaSummary?>>{};
  static final Map<String, WikipediaSummary?> _pageIdSummaryCache =
      <String, WikipediaSummary?>{};
  static final Map<String, Future<WikipediaSummary?>> _pageIdSummaryInflight =
      <String, Future<WikipediaSummary?>>{};
  static final Map<String, String?> _extractCache = <String, String?>{};
  static final Map<String, Future<String?>> _extractInflight =
      <String, Future<String?>>{};

  static Future<String?> resolveLocalizedTitle({
    required String wikiRefOrTitle,
    required String languageCode,
  }) async {
    final normalizedLanguage = _normalizeLanguage(languageCode);
    final parsed = _parseReference(
      wikiRefOrTitle,
      preferredLanguage: normalizedLanguage,
    );
    if (parsed == null) return null;

    if (parsed.sourceLanguageCode == normalizedLanguage) {
      return parsed.title.trim().isEmpty ? null : parsed.title.trim();
    }

    final localizedTitle = await _resolveLangLink(
      sourceLanguageCode: parsed.sourceLanguageCode,
      sourceTitle: parsed.title,
      targetLanguageCode: normalizedLanguage,
    );
    if (localizedTitle != null && localizedTitle.trim().isNotEmpty) {
      return localizedTitle.trim();
    }

    return null;
  }

  static Future<WikipediaSummary?> searchSummaries({
    required Iterable<String> queries,
    required String languageCode,
  }) async {
    final normalizedQueries = _normalizeQueries(queries);
    if (normalizedQueries.isEmpty) return null;

    const chunkSize = 3;
    for (var index = 0; index < normalizedQueries.length; index += chunkSize) {
      final chunk = normalizedQueries.skip(index).take(chunkSize).toList();
      final results = await Future.wait(
        chunk.map(
          (query) => searchSummary(query: query, languageCode: languageCode),
        ),
      );
      for (final summary in results) {
        if (summary != null) return summary;
      }
    }
    return null;
  }

  static Future<WikipediaSummary?> searchSummary({
    required String query,
    required String languageCode,
  }) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.length < 3) return null;

    final normalizedLanguage = _normalizeLanguage(languageCode);
    final bestTitle = await _searchBestTitle(
      query: trimmedQuery,
      languageCode: normalizedLanguage,
    );
    if (bestTitle == null) return null;

    final summary = await _fetchSummaryForTitle(
      languageCode: normalizedLanguage,
      title: bestTitle,
    );
    if (summary == null) return null;
    return _maybeEnrichSummary(summary);
  }

  static Future<WikipediaSummary?> fetchSummary({
    required String wikiRefOrTitle,
    required String languageCode,
  }) async {
    final normalizedLanguage = _normalizeLanguage(languageCode);
    final parsed = _parseReference(
      wikiRefOrTitle,
      preferredLanguage: normalizedLanguage,
    );
    if (parsed == null) return null;

    final direct = await _fetchSummaryForTitle(
      languageCode: normalizedLanguage,
      title: parsed.title,
    );
    if (direct != null) {
      return _maybeEnrichSummary(direct);
    }

    if (parsed.sourceLanguageCode != normalizedLanguage) {
      final localizedTitle = await _resolveLangLink(
        sourceLanguageCode: parsed.sourceLanguageCode,
        sourceTitle: parsed.title,
        targetLanguageCode: normalizedLanguage,
      );
      if (localizedTitle != null) {
        final localized = await _fetchSummaryForTitle(
          languageCode: normalizedLanguage,
          title: localizedTitle,
        );
        if (localized != null) {
          return _maybeEnrichSummary(localized);
        }
      }
    }

    return null;
  }

  /// Fetches an exact immutable Wikipedia page route without title search.
  static Future<WikipediaSummary?> fetchSummaryByPageId({
    required int pageId,
    required String languageCode,
  }) async {
    if (pageId <= 0) return null;
    final language = _normalizeLanguage(languageCode);
    final cacheKey = '$language|$pageId';
    if (_pageIdSummaryCache.containsKey(cacheKey)) {
      return _pageIdSummaryCache[cacheKey];
    }
    final inflight = _pageIdSummaryInflight[cacheKey];
    if (inflight != null) return inflight;

    final future = _loadSummaryByPageId(pageId: pageId, languageCode: language);
    _pageIdSummaryInflight[cacheKey] = future;
    try {
      final summary = await future;
      _pageIdSummaryCache[cacheKey] = summary;
      return summary;
    } finally {
      _pageIdSummaryInflight.remove(cacheKey);
    }
  }

  static Future<WikipediaSummary?> _loadSummaryByPageId({
    required int pageId,
    required String languageCode,
  }) async {
    final uri =
        Uri.https('$languageCode.wikipedia.org', '/w/api.php', <String, String>{
          'action': 'query',
          'pageids': '$pageId',
          'prop': 'extracts|info|pageimages',
          'inprop': 'url',
          'explaintext': '1',
          'exintro': '1',
          'piprop': 'thumbnail|name',
          'pithumbsize': '1280',
          'format': 'json',
          'formatversion': '2',
          'redirects': '1',
        });

    http.Response response;
    try {
      response = await http
          .get(
            uri,
            headers: const {'User-Agent': WikimediaRequestHeaders.userAgent},
          )
          .timeout(const Duration(seconds: 8));
    } on TimeoutException {
      return null;
    } on http.ClientException {
      return null;
    }
    if (response.statusCode != 200) return null;
    return decodePageIdSummaryForTesting(
      response.body,
      languageCode: languageCode,
    );
  }

  @visibleForTesting
  static WikipediaSummary? decodePageIdSummaryForTesting(
    String responseBody, {
    required String languageCode,
  }) {
    try {
      final data = jsonDecode(responseBody) as Map<String, dynamic>;
      final query = data['query'] as Map<String, dynamic>?;
      final rawPages = query?['pages'];
      final pages = rawPages is List<dynamic>
          ? rawPages
          : rawPages is Map<String, dynamic>
          ? rawPages.values.toList(growable: false)
          : const <dynamic>[];
      for (final rawPage in pages) {
        if (rawPage is! Map) continue;
        final page = rawPage.cast<String, dynamic>();
        if (page['missing'] == true || page.containsKey('invalid')) continue;
        final title = (page['title'] as String?)?.trim();
        final extract = (page['extract'] as String?)?.trim();
        if (title == null ||
            title.isEmpty ||
            extract == null ||
            extract.isEmpty) {
          continue;
        }
        final paragraphs = extract
            .split(RegExp(r'\n\s*\n'))
            .map((part) => part.trim())
            .where((part) => part.isNotEmpty)
            .take(2)
            .toList(growable: false);
        if (paragraphs.isEmpty) continue;
        final thumbnail = page['thumbnail'] as Map<String, dynamic>?;
        return WikipediaSummary(
          languageCode: _normalizeLanguage(languageCode),
          title: title,
          summary: paragraphs.join('\n\n'),
          pageUrl: (page['fullurl'] as String?)?.trim(),
          imageUrl: (thumbnail?['source'] as String?)?.trim(),
          imageFileTitle: (page['pageimage'] as String?)?.trim(),
        );
      }
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
    return null;
  }

  static String? buildPageUrl(String title, String languageCode) {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) return null;
    final normalizedLanguage = _normalizeLanguage(languageCode);
    return _buildWikiPageUri(
      languageCode: normalizedLanguage,
      title: trimmedTitle,
    ).toString();
  }

  static _ParsedWikiReference? _parseReference(
    String raw, {
    required String preferredLanguage,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final url = Uri.tryParse(trimmed);
    if (url != null && url.host.contains('wikipedia.org')) {
      final hostParts = url.host.split('.');
      final sourceLanguageCode = hostParts.isNotEmpty
          ? _normalizeLanguage(hostParts.first)
          : preferredLanguage;
      final segments = url.pathSegments;
      if (segments.length >= 2 && segments.first == 'wiki') {
        return _ParsedWikiReference(
          sourceLanguageCode: sourceLanguageCode,
          title: _decodeWikiPathTitle(segments.sublist(1).join('/')),
        );
      }
      return null;
    }

    final colonIndex = trimmed.indexOf(':');
    if (colonIndex > 0 && colonIndex < trimmed.length - 1) {
      final possibleLanguage = _normalizeLanguage(
        trimmed.substring(0, colonIndex),
      );
      final title = trimmed.substring(colonIndex + 1).trim();
      if (title.isNotEmpty) {
        return _ParsedWikiReference(
          sourceLanguageCode: possibleLanguage,
          title: title,
        );
      }
    }

    return _ParsedWikiReference(
      sourceLanguageCode: preferredLanguage,
      title: trimmed,
    );
  }

  static Future<WikipediaSummary?> _fetchSummaryForTitle({
    required String languageCode,
    required String title,
  }) async {
    final cacheKey = '$languageCode|${title.trim()}';
    if (_summaryCache.containsKey(cacheKey)) {
      return _summaryCache[cacheKey];
    }
    final inflight = _summaryInflight[cacheKey];
    if (inflight != null) return inflight;

    final future = _loadSummaryForTitle(
      languageCode: languageCode,
      title: title,
    );
    _summaryInflight[cacheKey] = future;
    try {
      final summary = await future;
      _summaryCache[cacheKey] = summary;
      return summary;
    } finally {
      _summaryInflight.remove(cacheKey);
    }
  }

  static Future<WikipediaSummary?> _loadSummaryForTitle({
    required String languageCode,
    required String title,
  }) async {
    final uri = Uri(
      scheme: 'https',
      host: '$languageCode.wikipedia.org',
      pathSegments: <String>['api', 'rest_v1', 'page', 'summary', title],
    );

    http.Response response;
    try {
      response = await http
          .get(
            uri,
            headers: const {'User-Agent': WikimediaRequestHeaders.userAgent},
          )
          .timeout(const Duration(seconds: 8));
    } on TimeoutException {
      return null;
    } on http.ClientException {
      return null;
    }

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['type'] ==
        'https://mediawiki.org/wiki/HyperSwitch/errors/not_found') {
      return null;
    }

    final extract = (data['extract'] as String?)?.trim();
    final resolvedTitle = (data['title'] as String?)?.trim();
    if (extract == null ||
        extract.isEmpty ||
        resolvedTitle == null ||
        resolvedTitle.isEmpty) {
      return null;
    }

    final contentUrls = data['content_urls'] as Map<String, dynamic>?;
    final desktop = contentUrls?['desktop'] as Map<String, dynamic>?;
    final thumbnail = data['thumbnail'] as Map<String, dynamic>?;

    return WikipediaSummary(
      languageCode: languageCode,
      title: resolvedTitle,
      summary: extract,
      pageUrl: desktop?['page'] as String?,
      imageUrl: thumbnail?['source'] as String?,
    );
  }

  static Future<WikipediaSummary> _maybeEnrichSummary(
    WikipediaSummary summary,
  ) async {
    final currentLength = summary.summary.trim().length;
    if (currentLength >= 320) return summary;

    final extract = await _fetchExtractForTitle(
      languageCode: summary.languageCode,
      title: summary.title,
    );
    if (extract == null || extract.trim().length <= currentLength) {
      return summary;
    }

    return WikipediaSummary(
      languageCode: summary.languageCode,
      title: summary.title,
      summary: extract.trim(),
      pageUrl: summary.pageUrl,
      imageUrl: summary.imageUrl,
      imageFileTitle: summary.imageFileTitle,
    );
  }

  static Future<String?> _fetchExtractForTitle({
    required String languageCode,
    required String title,
  }) async {
    final cacheKey = '$languageCode|${title.trim()}';
    if (_extractCache.containsKey(cacheKey)) {
      return _extractCache[cacheKey];
    }
    final inflight = _extractInflight[cacheKey];
    if (inflight != null) return inflight;

    final future = _loadExtractForTitle(
      languageCode: languageCode,
      title: title,
    );
    _extractInflight[cacheKey] = future;
    try {
      final extract = await future;
      _extractCache[cacheKey] = extract;
      return extract;
    } finally {
      _extractInflight.remove(cacheKey);
    }
  }

  static Future<String?> _loadExtractForTitle({
    required String languageCode,
    required String title,
  }) async {
    final uri =
        Uri.https('$languageCode.wikipedia.org', '/w/api.php', <String, String>{
          'action': 'query',
          'prop': 'extracts',
          'redirects': '1',
          'titles': title,
          'explaintext': '1',
          'format': 'json',
        });

    http.Response response;
    try {
      response = await http
          .get(
            uri,
            headers: const {'User-Agent': WikimediaRequestHeaders.userAgent},
          )
          .timeout(const Duration(seconds: 8));
    } on TimeoutException {
      return null;
    } on http.ClientException {
      return null;
    }

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final query = data['query'] as Map<String, dynamic>?;
    final pages = query?['pages'] as Map<String, dynamic>?;
    if (pages == null || pages.isEmpty) return null;

    for (final value in pages.values) {
      final page = value as Map<String, dynamic>;
      final extract = (page['extract'] as String?)?.trim();
      if (extract == null || extract.isEmpty) continue;

      final paragraphs = extract
          .split(RegExp(r'\n\s*\n'))
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .take(2)
          .toList(growable: false);
      if (paragraphs.isEmpty) continue;
      return paragraphs.join('\n\n');
    }

    return null;
  }

  static Future<String?> _resolveLangLink({
    required String sourceLanguageCode,
    required String sourceTitle,
    required String targetLanguageCode,
  }) async {
    final cacheKey =
        '$sourceLanguageCode|${sourceTitle.trim()}|$targetLanguageCode';
    if (_langLinkCache.containsKey(cacheKey)) {
      return _langLinkCache[cacheKey];
    }
    final inflight = _langLinkInflight[cacheKey];
    if (inflight != null) return inflight;

    final future = _loadLangLink(
      sourceLanguageCode: sourceLanguageCode,
      sourceTitle: sourceTitle,
      targetLanguageCode: targetLanguageCode,
    );
    _langLinkInflight[cacheKey] = future;
    try {
      final title = await future;
      _langLinkCache[cacheKey] = title;
      return title;
    } finally {
      _langLinkInflight.remove(cacheKey);
    }
  }

  static Future<String?> _loadLangLink({
    required String sourceLanguageCode,
    required String sourceTitle,
    required String targetLanguageCode,
  }) async {
    final uri = Uri.https(
      '$sourceLanguageCode.wikipedia.org',
      '/w/api.php',
      <String, String>{
        'action': 'query',
        'prop': 'langlinks',
        'titles': sourceTitle,
        'lllang': targetLanguageCode,
        'redirects': '1',
        'format': 'json',
      },
    );

    http.Response response;
    try {
      response = await http
          .get(
            uri,
            headers: const {'User-Agent': WikimediaRequestHeaders.userAgent},
          )
          .timeout(const Duration(seconds: 8));
    } on TimeoutException {
      return null;
    } on http.ClientException {
      return null;
    }

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final query = data['query'] as Map<String, dynamic>?;
    final pages = query?['pages'] as Map<String, dynamic>?;
    if (pages == null || pages.isEmpty) return null;

    for (final entry in pages.values) {
      final page = entry as Map<String, dynamic>;
      final langlinks = page['langlinks'] as List<dynamic>?;
      if (langlinks == null || langlinks.isEmpty) continue;
      final first = langlinks.first as Map<String, dynamic>;
      final title = (first['*'] as String?)?.trim();
      if (title != null && title.isNotEmpty) {
        return title;
      }
    }

    return null;
  }

  static Future<String?> _searchBestTitle({
    required String query,
    required String languageCode,
  }) async {
    final exact = await _searchTitles(
      query: 'intitle:$query',
      languageCode: languageCode,
    );
    final fuzzy = exact.isNotEmpty
        ? exact
        : await _searchTitles(query: query, languageCode: languageCode);

    final normalizedQuery = SearchNormalizer.normalize(query);
    String? fallbackTitle;

    for (final title in fuzzy) {
      fallbackTitle ??= title;
      final normalizedTitle = SearchNormalizer.normalize(title);
      if (normalizedTitle == normalizedQuery) {
        return title;
      }
      if (normalizedTitle.startsWith(normalizedQuery) ||
          normalizedQuery.startsWith(normalizedTitle) ||
          normalizedTitle.contains(normalizedQuery)) {
        return title;
      }
    }

    return fallbackTitle;
  }

  static Future<List<String>> _searchTitles({
    required String query,
    required String languageCode,
  }) async {
    final cacheKey = '$languageCode|${query.trim()}';
    if (_titleSearchCache.containsKey(cacheKey)) {
      return _titleSearchCache[cacheKey]!;
    }
    final inflight = _titleSearchInflight[cacheKey];
    if (inflight != null) return inflight;

    final future = _loadSearchTitles(query: query, languageCode: languageCode);
    _titleSearchInflight[cacheKey] = future;
    try {
      final titles = await future;
      _titleSearchCache[cacheKey] = titles;
      return titles;
    } finally {
      _titleSearchInflight.remove(cacheKey);
    }
  }

  static Future<List<String>> _loadSearchTitles({
    required String query,
    required String languageCode,
  }) async {
    final uri =
        Uri.https('$languageCode.wikipedia.org', '/w/api.php', <String, String>{
          'action': 'query',
          'list': 'search',
          'srsearch': query,
          'srlimit': '5',
          'format': 'json',
        });

    http.Response response;
    try {
      response = await http
          .get(
            uri,
            headers: const {'User-Agent': WikimediaRequestHeaders.userAgent},
          )
          .timeout(const Duration(seconds: 8));
    } on TimeoutException {
      return const <String>[];
    } on http.ClientException {
      return const <String>[];
    }

    if (response.statusCode != 200) return const <String>[];

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final queryData = data['query'] as Map<String, dynamic>?;
    final search = queryData?['search'] as List<dynamic>?;
    if (search == null || search.isEmpty) return const <String>[];

    return search
        .map((item) => (item as Map<String, dynamic>)['title'] as String?)
        .whereType<String>()
        .map((title) => title.trim())
        .where((title) => title.isNotEmpty)
        .toList(growable: false);
  }

  static List<String> _normalizeQueries(Iterable<String> queries) {
    final seen = <String>{};
    final normalizedQueries = <String>[];
    for (final rawQuery in queries) {
      final trimmedQuery = rawQuery.trim();
      final normalizedQuery = SearchNormalizer.normalize(trimmedQuery);
      if (normalizedQuery.length < 3 || !seen.add(normalizedQuery)) continue;
      normalizedQueries.add(trimmedQuery);
    }
    return normalizedQueries;
  }

  static String _normalizeLanguage(String languageCode) {
    final normalized = languageCode.trim().toLowerCase();
    if (normalized.isEmpty) return 'en';
    return normalized;
  }

  static Uri _buildWikiPageUri({
    required String languageCode,
    required String title,
  }) {
    return Uri(
      scheme: 'https',
      host: '$languageCode.wikipedia.org',
      pathSegments: <String>['wiki', title],
    );
  }

  static String _decodeWikiPathTitle(String rawTitle) {
    if (rawTitle.isEmpty) return rawTitle;
    try {
      return Uri.decodeComponent(rawTitle);
    } catch (e) {
      debugPrint('[Wiki decode] failed for "$rawTitle": $e');
      return rawTitle;
    }
  }
}

class _ParsedWikiReference {
  final String sourceLanguageCode;
  final String title;

  const _ParsedWikiReference({
    required this.sourceLanguageCode,
    required this.title,
  });
}
