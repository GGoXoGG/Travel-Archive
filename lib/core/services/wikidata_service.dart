import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../poi_content/poi_content_models.dart';
import '../utils/search_normalizer.dart';
import 'wikimedia_request_headers.dart';

void _logWikidata(String message) {
  if (kDebugMode) {
    debugPrint(message);
  }
}

/// Result from Overpass API containing both the wikidata ID and any
/// localized name tags found directly on the OSM object.
class OverpassResolution {
  final String? wikidataId;
  final String? localizedName;
  final List<String> localizedAliases;

  const OverpassResolution({
    this.wikidataId,
    this.localizedName,
    this.localizedAliases = const <String>[],
  });

  bool get hasLocalizedName =>
      localizedName != null && localizedName!.trim().isNotEmpty;
  bool get hasWikidataId => wikidataId != null && wikidataId!.trim().isNotEmpty;
}

class OverpassLocalizedNameSet {
  final String? primaryName;
  final List<String> aliases;

  const OverpassLocalizedNameSet({
    this.primaryName,
    this.aliases = const <String>[],
  });

  bool get hasName => primaryName != null && primaryName!.trim().isNotEmpty;
}

/// Result from SPARQL resolution containing the wikidata ID and
/// optionally the rdfs:label in the target language.
class SparqlResolution {
  final String wikidataId;
  final String? label;

  const SparqlResolution({required this.wikidataId, this.label});

  bool get hasLabel => label != null && label!.trim().isNotEmpty;
}

class WikidataLocalization {
  final String languageCode;
  final String? label;
  final String? description;
  final List<String> aliases;
  final String? wikipediaTitle;
  final String? wikipediaUrl;

  const WikidataLocalization({
    required this.languageCode,
    this.label,
    this.description,
    this.aliases = const <String>[],
    this.wikipediaTitle,
    this.wikipediaUrl,
  });
}

class WikidataService {
  static final Map<String, String?> _entityIdCache = <String, String?>{};
  static final Map<String, Future<String?>> _entityIdInflight =
      <String, Future<String?>>{};
  static final Map<String, WikidataLocalization?> _localizationCache =
      <String, WikidataLocalization?>{};
  static final Map<String, Future<WikidataLocalization?>>
  _localizationInflight = <String, Future<WikidataLocalization?>>{};
  static final Map<String, WikidataPoiEntity?> _poiEntityCache =
      <String, WikidataPoiEntity?>{};
  static final Map<String, Future<WikidataPoiEntity?>> _poiEntityInflight =
      <String, Future<WikidataPoiEntity?>>{};

  @visibleForTesting
  static OverpassLocalizedNameSet extractLocalizedNamesFromTags(
    Map<String, dynamic> tags,
    String languageCode,
  ) {
    final lang = _normalizeLanguage(languageCode);
    if (lang == 'en') {
      return const OverpassLocalizedNameSet();
    }

    final primaryCandidates = <String?>[
      _trimOrNull(tags['name:$lang'] as String?),
      _trimOrNull(tags['official_name:$lang'] as String?),
      _trimOrNull(tags['short_name:$lang'] as String?),
    ];

    final primaryName = primaryCandidates.firstWhere(
      (value) => value != null && value.isNotEmpty,
      orElse: () => null,
    );

    final aliasCandidates = <String?>[
      _trimOrNull(tags['official_name:$lang'] as String?),
      _trimOrNull(tags['short_name:$lang'] as String?),
      _trimOrNull(tags['loc_name:$lang'] as String?),
      _trimOrNull(tags['alt_name:$lang'] as String?),
      _trimOrNull(tags['old_name:$lang'] as String?),
    ];

    final aliases = <String>[];
    final seen = <String>{};

    if (primaryName != null) {
      seen.add(SearchNormalizer.normalize(primaryName));
    }

    for (final candidate in aliasCandidates) {
      if (candidate == null || candidate.isEmpty) continue;
      final normalized = SearchNormalizer.normalize(candidate);
      if (normalized.isEmpty || !seen.add(normalized)) continue;
      aliases.add(candidate);
    }

    return OverpassLocalizedNameSet(primaryName: primaryName, aliases: aliases);
  }

  static Future<WikidataLocalization?> searchLocalization({
    required Iterable<String> queries,
    required String languageCode,
  }) async {
    final normalizedLanguage = _normalizeLanguage(languageCode);
    final seen = <String>{};

    for (final rawQuery in queries) {
      final trimmedQuery = rawQuery.trim();
      final normalizedQuery = SearchNormalizer.normalize(trimmedQuery);
      if (normalizedQuery.length < 3 || !seen.add(normalizedQuery)) continue;

      final entityId = await _searchEntityId(
        query: trimmedQuery,
        languageCode: normalizedLanguage,
      );
      if (entityId == null) continue;

      final localization = await fetchLocalization(
        wikidataId: entityId,
        languageCode: normalizedLanguage,
      );
      if (localization != null) {
        return localization;
      }
    }

    return null;
  }

  static Future<String?> searchEntityIdByQueries({
    required Iterable<String> queries,
    required String languageCode,
    String? poiType,
  }) async {
    final normalizedLanguage = _normalizeLanguage(languageCode);
    final normalizedQueries = _normalizeQueries(queries);
    if (normalizedQueries.isEmpty) return null;

    const chunkSize = 3;
    for (var i = 0; i < normalizedQueries.length; i += chunkSize) {
      final chunk = normalizedQueries
          .skip(i)
          .take(chunkSize)
          .toList(growable: false);
      final results = await Future.wait(
        chunk.map(
          (query) => _searchEntityId(
            query: query,
            languageCode: normalizedLanguage,
            poiType: poiType,
          ),
        ),
      );
      for (final entityId in results) {
        if (entityId != null && entityId.trim().isNotEmpty) {
          return entityId.trim();
        }
      }
    }

    return null;
  }

  static List<String> _normalizeQueries(Iterable<String> queries) {
    final seen = <String>{};
    final results = <String>[];

    for (final rawQuery in queries) {
      final trimmedQuery = rawQuery.trim();
      final normalizedQuery = SearchNormalizer.normalize(trimmedQuery);
      if (normalizedQuery.length < 3 || !seen.add(normalizedQuery)) continue;
      results.add(trimmedQuery);
    }

    return results;
  }

  static Future<WikidataLocalization?> fetchLocalization({
    required String wikidataId,
    required String languageCode,
  }) async {
    final normalizedLanguage = _normalizeLanguage(languageCode);
    final trimmedId = wikidataId.trim();
    if (trimmedId.isEmpty) return null;

    final cacheKey = '$normalizedLanguage|$trimmedId';
    if (_localizationCache.containsKey(cacheKey)) {
      return _localizationCache[cacheKey];
    }
    final inflight = _localizationInflight[cacheKey];
    if (inflight != null) return inflight;

    final future = _loadLocalization(
      wikidataId: trimmedId,
      languageCode: normalizedLanguage,
    );
    _localizationInflight[cacheKey] = future;
    try {
      final localization = await future;
      _localizationCache[cacheKey] = localization;
      return localization;
    } finally {
      _localizationInflight.remove(cacheKey);
    }
  }

  /// Loads exact identity-bound text and media claims for a known QID.
  static Future<WikidataPoiEntity?> fetchPoiEntity({
    required String wikidataId,
    required String languageCode,
  }) async {
    final id = wikidataId.trim().toUpperCase();
    if (!RegExp(r'^Q[1-9][0-9]*$').hasMatch(id)) return null;
    final language = _normalizeLanguage(languageCode);
    final cacheKey = '$language|$id';
    if (_poiEntityCache.containsKey(cacheKey)) {
      return _poiEntityCache[cacheKey];
    }
    final inflight = _poiEntityInflight[cacheKey];
    if (inflight != null) return inflight;

    final future = _loadPoiEntity(wikidataId: id, languageCode: language);
    _poiEntityInflight[cacheKey] = future;
    try {
      final entity = await future;
      _poiEntityCache[cacheKey] = entity;
      return entity;
    } finally {
      _poiEntityInflight.remove(cacheKey);
    }
  }

  static Future<WikidataPoiEntity?> _loadPoiEntity({
    required String wikidataId,
    required String languageCode,
  }) async {
    final languages = <String>[
      languageCode,
      if (languageCode != 'en') 'en',
    ].join('|');
    final uri = Uri.https('www.wikidata.org', '/w/api.php', <String, String>{
      'action': 'wbgetentities',
      'ids': wikidataId,
      'props': 'labels|descriptions|sitelinks|claims',
      'languages': languages,
      'format': 'json',
      'origin': '*',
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
    return decodePoiEntityForTesting(
      response.body,
      wikidataId: wikidataId,
      languageCode: languageCode,
    );
  }

  @visibleForTesting
  static WikidataPoiEntity? decodePoiEntityForTesting(
    String responseBody, {
    required String wikidataId,
    required String languageCode,
  }) {
    try {
      final data = jsonDecode(responseBody) as Map<String, dynamic>;
      final entities = data['entities'] as Map<String, dynamic>?;
      final rawEntity = entities?[wikidataId];
      if (rawEntity is! Map || rawEntity['missing'] == true) return null;
      final entity = rawEntity.cast<String, dynamic>();
      final language = _normalizeLanguage(languageCode);
      final labels = entity['labels'] as Map<String, dynamic>?;
      final descriptions = entity['descriptions'] as Map<String, dynamic>?;
      final sitelinks = entity['sitelinks'] as Map<String, dynamic>?;
      final claims = entity['claims'] as Map<String, dynamic>?;

      String? localizedValue(Map<String, dynamic>? values, String key) {
        final raw = values?[key];
        if (raw is! Map) return null;
        return _trimOrNull(raw['value'] as String?);
      }

      String? sitelinkTitle(String key) {
        final raw = sitelinks?[key];
        if (raw is! Map) return null;
        return _trimOrNull(raw['title'] as String?);
      }

      final imageClaims = <WikidataCommonsMediaClaim>[];
      for (final rawClaim in claims?['P18'] as List<dynamic>? ?? const []) {
        if (rawClaim is! Map) continue;
        final claim = rawClaim.cast<String, dynamic>();
        final mainsnak = claim['mainsnak'];
        if (mainsnak is! Map) continue;
        final dataValue = mainsnak['datavalue'];
        if (dataValue is! Map) continue;
        final fileName = _trimOrNull(dataValue['value'] as String?);
        if (fileName == null) continue;
        imageClaims.add(
          WikidataCommonsMediaClaim(
            fileName: fileName,
            rank: _trimOrNull(claim['rank'] as String?) ?? 'normal',
          ),
        );
      }

      String? stringClaim(String property) {
        final values = claims?[property] as List<dynamic>?;
        if (values == null) return null;
        for (final rawClaim in values) {
          if (rawClaim is! Map) continue;
          final mainsnak = rawClaim['mainsnak'];
          if (mainsnak is! Map) continue;
          final dataValue = mainsnak['datavalue'];
          if (dataValue is! Map) continue;
          final value = dataValue['value'];
          if (value is String && value.trim().isNotEmpty) return value.trim();
        }
        return null;
      }

      double? latitude;
      double? longitude;
      final coordinates = claims?['P625'] as List<dynamic>?;
      if (coordinates != null) {
        for (final rawClaim in coordinates) {
          if (rawClaim is! Map) continue;
          final mainsnak = rawClaim['mainsnak'];
          if (mainsnak is! Map) continue;
          final dataValue = mainsnak['datavalue'];
          if (dataValue is! Map) continue;
          final value = dataValue['value'];
          if (value is! Map) continue;
          latitude = (value['latitude'] as num?)?.toDouble();
          longitude = (value['longitude'] as num?)?.toDouble();
          if (latitude != null && longitude != null) break;
        }
      }

      return WikidataPoiEntity(
        id: wikidataId,
        requestedLanguage: language,
        requestedLabel: localizedValue(labels, language),
        requestedDescription: localizedValue(descriptions, language),
        englishDescription: localizedValue(descriptions, 'en'),
        requestedWikipediaTitle: sitelinkTitle('${language}wiki'),
        englishWikipediaTitle: sitelinkTitle('enwiki'),
        imageClaims: List<WikidataCommonsMediaClaim>.unmodifiable(imageClaims),
        commonsCategory: stringClaim('P373'),
        latitude: latitude,
        longitude: longitude,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static Future<WikidataLocalization?> _loadLocalization({
    required String wikidataId,
    required String languageCode,
  }) async {
    final normalizedLanguage = _normalizeLanguage(languageCode);

    final queryLanguages = <String>[
      normalizedLanguage,
      if (normalizedLanguage != 'en') 'en',
    ].join('|');
    final uri = Uri.https('www.wikidata.org', '/w/api.php', <String, String>{
      'action': 'wbgetentities',
      'ids': wikidataId,
      'props': 'labels|descriptions|aliases|sitelinks',
      'languages': queryLanguages,
      'format': 'json',
      'origin': '*',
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
    final entities = data['entities'] as Map<String, dynamic>?;
    final entity = entities?[wikidataId] as Map<String, dynamic>?;
    if (entity == null) return null;

    final labels = entity['labels'] as Map<String, dynamic>?;
    final localizedLabel =
        (labels?[normalizedLanguage] as Map<String, dynamic>?)?['value']
            as String?;

    final descriptions = entity['descriptions'] as Map<String, dynamic>?;
    final localizedDescription =
        (descriptions?[normalizedLanguage] as Map<String, dynamic>?)?['value']
            as String?;

    final aliases = entity['aliases'] as Map<String, dynamic>?;
    final aliasValues = <String>{
      ..._readAliases(aliases?[normalizedLanguage] as List<dynamic>?),
      ..._readAliases(aliases?['en'] as List<dynamic>?),
    }.toList(growable: false);

    final sitelinks = entity['sitelinks'] as Map<String, dynamic>?;
    final localizedWikiKey = '${normalizedLanguage}wiki';
    final localizedWiki =
        sitelinks?[localizedWikiKey] as Map<String, dynamic>? ??
        sitelinks?['enwiki'] as Map<String, dynamic>?;
    final hasRequestedWiki = sitelinks?[localizedWikiKey] != null;
    final wikipediaTitle = (localizedWiki?['title'] as String?)?.trim();
    final wikipediaUrl = wikipediaTitle == null || wikipediaTitle.isEmpty
        ? null
        : _buildWikiPageUri(
            languageCode: hasRequestedWiki ? normalizedLanguage : 'en',
            title: wikipediaTitle,
          ).toString();

    if ((localizedLabel == null || localizedLabel.trim().isEmpty) &&
        (localizedDescription == null || localizedDescription.trim().isEmpty) &&
        (wikipediaTitle == null || wikipediaTitle.isEmpty)) {
      return null;
    }

    return WikidataLocalization(
      languageCode: normalizedLanguage,
      label: localizedLabel?.trim(),
      description: localizedDescription?.trim(),
      aliases: aliasValues,
      wikipediaTitle: wikipediaTitle,
      wikipediaUrl: wikipediaUrl,
    );
  }

  /// Batch-fetch localized labels for multiple wikidataIds in one API call.
  /// Wikidata supports up to 50 IDs per request.
  static Future<Map<String, WikidataLocalization>> fetchBatchLocalizations({
    required List<String> wikidataIds,
    required String languageCode,
  }) async {
    final normalizedLanguage = _normalizeLanguage(languageCode);
    final validIds = wikidataIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (validIds.isEmpty) return const {};

    final results = <String, WikidataLocalization>{};
    final missingIds = <String>[];
    for (final id in validIds) {
      final cacheKey = '$normalizedLanguage|$id';
      final cached = _localizationCache[cacheKey];
      if (cached != null) {
        results[id] = cached;
      } else {
        missingIds.add(id);
      }
    }
    if (missingIds.isEmpty) return results;

    const chunkSize = 50;

    for (var i = 0; i < missingIds.length; i += chunkSize) {
      if (i > 0) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      final chunk = missingIds.skip(i).take(chunkSize).toList(growable: false);
      final batchResults = await _fetchBatchChunk(chunk, normalizedLanguage);
      for (final entry in batchResults.entries) {
        _localizationCache['$normalizedLanguage|${entry.key}'] = entry.value;
      }
      results.addAll(batchResults);
    }
    return results;
  }

  static Future<Map<String, WikidataLocalization>> _fetchBatchChunk(
    List<String> ids,
    String languageCode,
  ) async {
    final queryLanguages = <String>[
      languageCode,
      if (languageCode != 'en') 'en',
    ].join('|');
    final uri = Uri.https('www.wikidata.org', '/w/api.php', <String, String>{
      'action': 'wbgetentities',
      'ids': ids.join('|'),
      'props': 'labels|aliases|sitelinks',
      'languages': queryLanguages,
      'format': 'json',
      'origin': '*',
    });

    _logWikidata(
      '[Wikidata] Fetching ${ids.length} entities, lang=$queryLanguages',
    );

    const maxRetries = 3;
    for (var attempt = 0; attempt < maxRetries; attempt++) {
      http.Response response;
      try {
        response = await http
            .get(
              uri,
              headers: const {'User-Agent': WikimediaRequestHeaders.userAgent},
            )
            .timeout(const Duration(seconds: 12));
      } on TimeoutException {
        _logWikidata('[Wikidata] TIMEOUT after 12s (attempt ${attempt + 1})');
        if (attempt < maxRetries - 1) {
          await Future<void>.delayed(
            Duration(milliseconds: 1000 * (attempt + 1)),
          );
          continue;
        }
        return const {};
      } on http.ClientException catch (e) {
        _logWikidata('[Wikidata] ClientException: $e (attempt ${attempt + 1})');
        if (attempt < maxRetries - 1) {
          await Future<void>.delayed(
            Duration(milliseconds: 1000 * (attempt + 1)),
          );
          continue;
        }
        return const {};
      }

      if (response.statusCode == 429) {
        final waitSec = (attempt + 1) * 2;
        _logWikidata(
          '[Wikidata] Rate-limited (429), waiting ${waitSec}s before retry ${attempt + 2}/$maxRetries',
        );
        await Future<void>.delayed(Duration(seconds: waitSec));
        continue;
      }

      if (response.statusCode != 200) {
        _logWikidata(
          '[Wikidata] Non-200 response ${response.statusCode}: ${response.body.substring(0, (response.body.length).clamp(0, 200))}',
        );
        return const {};
      }

      _logWikidata('[Wikidata] Response OK, bodyLen=${response.body.length}');

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final entities = data['entities'] as Map<String, dynamic>? ?? {};

      final results = <String, WikidataLocalization>{};
      for (final id in ids) {
        final entity = entities[id] as Map<String, dynamic>?;
        if (entity == null) continue;

        final labels = entity['labels'] as Map<String, dynamic>?;
        final localizedLabel =
            (labels?[languageCode] as Map<String, dynamic>?)?['value']
                as String?;

        final aliases = entity['aliases'] as Map<String, dynamic>?;
        final aliasValues = <String>{
          ..._readAliases(aliases?[languageCode] as List<dynamic>?),
          ..._readAliases(aliases?['en'] as List<dynamic>?),
        }.toList(growable: false);

        final sitelinks = entity['sitelinks'] as Map<String, dynamic>?;
        final localizedWikiKey = '${languageCode}wiki';
        final localizedWiki =
            sitelinks?[localizedWikiKey] as Map<String, dynamic>? ??
            sitelinks?['enwiki'] as Map<String, dynamic>?;
        final hasRequestedWiki = sitelinks?[localizedWikiKey] != null;
        final wikipediaTitle = (localizedWiki?['title'] as String?)?.trim();
        final wikipediaUrl = wikipediaTitle == null || wikipediaTitle.isEmpty
            ? null
            : _buildWikiPageUri(
                languageCode: hasRequestedWiki ? languageCode : 'en',
                title: wikipediaTitle,
              ).toString();

        if ((localizedLabel == null || localizedLabel.trim().isEmpty) &&
            (wikipediaTitle == null || wikipediaTitle.isEmpty) &&
            aliasValues.isEmpty) {
          continue;
        }

        results[id] = WikidataLocalization(
          languageCode: languageCode,
          label: localizedLabel?.trim(),
          aliases: aliasValues,
          wikipediaTitle: wikipediaTitle,
          wikipediaUrl: wikipediaUrl,
        );
      }
      _logWikidata('[Wikidata] Returning ${results.length} localizations');
      return results;
    }

    _logWikidata('[Wikidata] All $maxRetries attempts failed');
    return const {};
  }

  /// Resolve OTM XIDs (which are OSM IDs like N123, W456, R789) to
  /// Wikidata entity IDs using a single SPARQL query.
  ///
  /// When [languageCode] is provided, also fetches `rdfs:label` in that
  /// language so the caller can skip wbgetentities for labeled items.
  static Future<Map<String, SparqlResolution>> resolveWikidataIdsByOsmXids(
    List<String> xids, {
    String? languageCode,
  }) async {
    if (xids.isEmpty) return const {};

    // Parse XIDs into OSM type buckets
    final nodes = <String, String>{}; // osmId → xid
    final ways = <String, String>{};
    final relations = <String, String>{};

    for (final xid in xids) {
      final trimmed = xid.trim();
      if (trimmed.isEmpty) continue;
      final prefix = trimmed[0].toUpperCase();
      final osmId = trimmed.substring(1);
      if (osmId.isEmpty) continue;
      switch (prefix) {
        case 'N':
          nodes[osmId] = trimmed;
        case 'W':
          ways[osmId] = trimmed;
        case 'R':
          relations[osmId] = trimmed;
      }
    }

    if (nodes.isEmpty && ways.isEmpty && relations.isEmpty) return const {};

    // Build SPARQL UNION query
    final unions = <String>[];
    if (nodes.isNotEmpty) {
      final values = nodes.keys.map((id) => '"$id"').join(' ');
      unions.add(
        '{ VALUES ?osmId { $values } ?item wdt:P11693 ?osmId . BIND("N" AS ?prefix) }',
      );
    }
    if (ways.isNotEmpty) {
      final values = ways.keys.map((id) => '"$id"').join(' ');
      unions.add(
        '{ VALUES ?osmId { $values } ?item wdt:P10689 ?osmId . BIND("W" AS ?prefix) }',
      );
    }
    if (relations.isNotEmpty) {
      final values = relations.keys.map((id) => '"$id"').join(' ');
      unions.add(
        '{ VALUES ?osmId { $values } ?item wdt:P402 ?osmId . BIND("R" AS ?prefix) }',
      );
    }

    // Optionally fetch rdfs:label in target language
    final lang = languageCode?.trim().toLowerCase();
    final wantLabel = lang != null && lang.isNotEmpty && lang != 'en';
    final optionalLabel = wantLabel
        ? ' OPTIONAL { ?item rdfs:label ?label . FILTER(LANG(?label) = "$lang") }'
        : '';

    final sparql =
        'SELECT ?item ?osmId ?prefix${wantLabel ? ' ?label' : ''} WHERE { ${unions.join(" UNION ")}$optionalLabel }';

    final uri = Uri.https('query.wikidata.org', '/sparql', {
      'query': sparql,
      'format': 'json',
    });

    http.Response response;
    try {
      response = await http
          .get(
            uri,
            headers: const {
              'User-Agent': WikimediaRequestHeaders.userAgent,
              'Accept': 'application/sparql-results+json',
            },
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      return const {};
    } on http.ClientException {
      return const {};
    } catch (_) {
      return const {};
    }

    if (response.statusCode != 200) return const {};

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }

    final bindings =
        (json['results'] as Map<String, dynamic>?)?['bindings']
            as List<dynamic>?;
    if (bindings == null) return const {};

    final results = <String, SparqlResolution>{};
    for (final binding in bindings) {
      final b = binding as Map<String, dynamic>;
      final itemUri = (b['item'] as Map<String, dynamic>?)?['value'] as String?;
      final osmId = (b['osmId'] as Map<String, dynamic>?)?['value'] as String?;
      final prefix =
          (b['prefix'] as Map<String, dynamic>?)?['value'] as String?;
      if (itemUri == null || osmId == null || prefix == null) continue;

      // Extract Qxxx from URI like http://www.wikidata.org/entity/Q12345
      final wikidataId = itemUri.split('/').last;
      final xid = '$prefix$osmId';

      // Extract optional label
      final labelValue =
          (b['label'] as Map<String, dynamic>?)?['value'] as String?;
      final label = (labelValue != null && labelValue.trim().isNotEmpty)
          ? labelValue.trim()
          : null;

      results[xid] = SparqlResolution(wikidataId: wikidataId, label: label);
    }

    return results;
  }

  /// Fallback: use Overpass API to get `wikidata` tags from OSM objects
  /// for XIDs that SPARQL couldn't resolve (no reverse-link in Wikidata).
  ///
  /// Also harvests `name:$lang` and `alt_name:$lang` tags from the same
  /// response to enable direct localization without Wikidata.
  static Future<Map<String, OverpassResolution>> resolveWikidataIdsByOverpass(
    List<String> xids, {
    String? languageCode,
  }) async {
    if (xids.isEmpty) return const {};

    // Group by type
    final nodeIds = <String>[];
    final wayIds = <String>[];
    final relationIds = <String>[];
    final xidByTypeAndId = <String, String>{}; // "N123" stored for lookup

    for (final xid in xids) {
      final trimmed = xid.trim();
      if (trimmed.length < 2) continue;
      final prefix = trimmed[0].toUpperCase();
      final osmId = trimmed.substring(1);
      switch (prefix) {
        case 'N':
          nodeIds.add(osmId);
          xidByTypeAndId['N$osmId'] = trimmed;
        case 'W':
          wayIds.add(osmId);
          xidByTypeAndId['W$osmId'] = trimmed;
        case 'R':
          relationIds.add(osmId);
          xidByTypeAndId['R$osmId'] = trimmed;
      }
    }

    // Build Overpass query
    final parts = <String>[];
    if (nodeIds.isNotEmpty) {
      parts.add('node(id:${nodeIds.join(",")});');
    }
    if (wayIds.isNotEmpty) {
      parts.add('way(id:${wayIds.join(",")});');
    }
    if (relationIds.isNotEmpty) {
      parts.add('relation(id:${relationIds.join(",")});');
    }
    if (parts.isEmpty) return const {};

    final query = '[out:json][timeout:15];(${parts.join()});out tags;';

    final uri = Uri.parse('https://overpass-api.de/api/interpreter');

    http.Response response;
    try {
      response = await http
          .post(
            uri,
            body: {'data': query},
            headers: const {'User-Agent': WikimediaRequestHeaders.userAgent},
          )
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      return const {};
    } on http.ClientException {
      return const {};
    } catch (_) {
      return const {};
    }

    if (response.statusCode != 200) return const {};

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }

    final elements = json['elements'] as List<dynamic>? ?? [];
    final results = <String, OverpassResolution>{};
    final lang = languageCode?.trim().toLowerCase();

    for (final element in elements) {
      final e = element as Map<String, dynamic>;
      final type = e['type'] as String?;
      final id = e['id'];
      final tags = e['tags'] as Map<String, dynamic>?;
      if (type == null || id == null || tags == null) continue;

      final prefix = switch (type) {
        'node' => 'N',
        'way' => 'W',
        'relation' => 'R',
        _ => null,
      };
      if (prefix == null) continue;

      final xid = xidByTypeAndId['$prefix$id'];
      if (xid == null) continue;

      // Extract wikidata ID
      final wikidataTag = tags['wikidata'] as String?;
      final wikidataId = (wikidataTag != null && wikidataTag.trim().isNotEmpty)
          ? wikidataTag.trim()
          : null;

      // Extract localized name tags for the requested language.
      final localizedNames = (lang == null || lang.isEmpty || lang == 'en')
          ? const OverpassLocalizedNameSet()
          : extractLocalizedNamesFromTags(tags, lang);
      final localizedName = localizedNames.primaryName;
      final aliases = localizedNames.aliases;

      // Only include if we found something useful
      if (wikidataId != null || localizedName != null) {
        results[xid] = OverpassResolution(
          wikidataId: wikidataId,
          localizedName: localizedName,
          localizedAliases: aliases,
        );
      }
    }

    return results;
  }

  static String? _trimOrNull(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _readAliases(List<dynamic>? rawAliases) {
    if (rawAliases == null || rawAliases.isEmpty) return const <String>[];
    return rawAliases
        .map((entry) => (entry as Map<String, dynamic>)['value'] as String?)
        .whereType<String>()
        .map((alias) => alias.trim())
        .where((alias) => alias.isNotEmpty)
        .toList(growable: false);
  }

  static String _normalizeLanguage(String languageCode) {
    final normalized = languageCode.trim().toLowerCase();
    if (normalized.isEmpty) return 'en';
    return normalized;
  }

  /// Public wrapper for name-based Wikidata entity ID search.
  /// Used as 3rd fallback when SPARQL + Overpass can't resolve an XID.
  static Future<String?> searchEntityIdByName(String name) async {
    if (name.trim().isEmpty) return null;
    return searchEntityIdByQueries(
      queries: <String>[name.trim()],
      languageCode: 'en',
    );
  }

  static Future<String?> _searchEntityId({
    required String query,
    required String languageCode,
    String? poiType,
  }) async {
    final normalizedLanguage = _normalizeLanguage(languageCode);
    final normalizedQuery = SearchNormalizer.normalize(query);
    final cacheKey =
        '$normalizedLanguage|${poiType?.trim().toLowerCase() ?? ''}|$normalizedQuery';
    if (_entityIdCache.containsKey(cacheKey)) {
      return _entityIdCache[cacheKey];
    }
    final inflight = _entityIdInflight[cacheKey];
    if (inflight != null) return inflight;

    final future = _loadEntityId(
      query: query,
      languageCode: normalizedLanguage,
      poiType: poiType,
    );
    _entityIdInflight[cacheKey] = future;
    try {
      final entityId = await future;
      _entityIdCache[cacheKey] = entityId;
      return entityId;
    } finally {
      _entityIdInflight.remove(cacheKey);
    }
  }

  static Future<String?> _loadEntityId({
    required String query,
    required String languageCode,
    String? poiType,
  }) async {
    final response = await _searchEntities(
      query: query,
      languageCode: languageCode,
    );
    final entityId = _bestEntityId(response, query, poiType: poiType);
    if (entityId != null) return entityId;
    if (languageCode == 'en') return null;

    final englishResponse = await _searchEntities(
      query: query,
      languageCode: 'en',
    );
    return _bestEntityId(englishResponse, query, poiType: poiType);
  }

  static Future<List<Map<String, dynamic>>> _searchEntities({
    required String query,
    required String languageCode,
  }) async {
    final uri = Uri.https('www.wikidata.org', '/w/api.php', <String, String>{
      'action': 'wbsearchentities',
      'search': query.trim(),
      'language': languageCode,
      'uselang': languageCode,
      'format': 'json',
      'type': 'item',
      'limit': '5',
      'origin': '*',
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
      return const <Map<String, dynamic>>[];
    } on http.ClientException {
      return const <Map<String, dynamic>>[];
    }

    if (response.statusCode != 200) {
      return const <Map<String, dynamic>>[];
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final search = data['search'] as List<dynamic>?;
    if (search == null || search.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    return search.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  static String? _bestEntityId(
    List<Map<String, dynamic>> results,
    String query, {
    String? poiType,
  }) {
    if (results.isEmpty) return null;

    final normalizedQuery = SearchNormalizer.normalize(query);
    final originalQueryLower = query.trim().toLowerCase();
    final queryTokens = normalizedQuery
        .split(' ')
        .where((token) => token.length >= 3)
        .toList(growable: false);
    Map<String, dynamic>? best;
    var bestRank = 1000;

    for (final result in results) {
      final label = (result['label'] as String?)?.trim();
      final description = (result['description'] as String?)?.trim();
      final aliases = _readSearchAliases(result['aliases']);
      final matchTexts = <String>[?label, ...aliases, ?description];
      final rank = _rankMatch(
        normalizedQuery: normalizedQuery,
        originalQueryLower: originalQueryLower,
        queryTokens: queryTokens,
        label: label,
        aliases: aliases,
        description: description,
        matchTexts: matchTexts,
        poiType: poiType,
      );
      if (rank < bestRank) {
        bestRank = rank;
        best = result;
      }
    }

    return (best?['id'] as String?)?.trim();
  }

  static List<String> _readSearchAliases(Object? rawAliases) {
    if (rawAliases is! List) return const <String>[];
    return rawAliases
        .whereType<String>()
        .map((alias) => alias.trim())
        .where((alias) => alias.isNotEmpty)
        .toList(growable: false);
  }

  static int _rankMatch({
    required String normalizedQuery,
    required String originalQueryLower,
    required List<String> queryTokens,
    required String? label,
    required List<String> aliases,
    required String? description,
    required List<String> matchTexts,
    String? poiType,
  }) {
    if (normalizedQuery.isEmpty) return 1000;

    final normalizedLabel = SearchNormalizer.normalize(label ?? '');
    final originalLabelLower = (label ?? '').trim().toLowerCase();
    final normalizedAliases = aliases
        .map(SearchNormalizer.normalize)
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
    final originalAliasesLower = aliases
        .map((a) => a.trim().toLowerCase())
        .where((a) => a.isNotEmpty)
        .toList(growable: false);
    final normalizedDescription = SearchNormalizer.normalize(description ?? '');
    final normalizedMatchTexts = matchTexts
        .map(SearchNormalizer.normalize)
        .where((value) => value.isNotEmpty)
        .toList(growable: false);

    // Dual match: normalized + original (avoids charMap transliteration loss)
    if (normalizedLabel == normalizedQuery ||
        normalizedAliases.contains(normalizedQuery) ||
        originalLabelLower == originalQueryLower ||
        originalAliasesLower.contains(originalQueryLower)) {
      return 0;
    }
    if (normalizedLabel.startsWith(normalizedQuery) ||
        normalizedAliases.any((alias) => alias.startsWith(normalizedQuery)) ||
        originalLabelLower.startsWith(originalQueryLower) ||
        originalAliasesLower.any((a) => a.startsWith(originalQueryLower))) {
      return 1;
    }
    if (normalizedLabel.contains(normalizedQuery) ||
        normalizedAliases.any((alias) => alias.contains(normalizedQuery)) ||
        originalLabelLower.contains(originalQueryLower) ||
        originalAliasesLower.any((a) => a.contains(originalQueryLower))) {
      return 2;
    }

    if (queryTokens.isNotEmpty) {
      final tokenCoverage = queryTokens.where((token) {
        return normalizedMatchTexts.any((value) => value.contains(token));
      }).length;
      if (tokenCoverage == queryTokens.length) {
        return normalizedDescription.contains(normalizedQuery) ? 3 : 4;
      }
      if (tokenCoverage >= 2) {
        return 5;
      }
    }

    if (normalizedDescription.contains(normalizedQuery)) {
      return 6;
    }
    if (normalizedMatchTexts.any(
      (value) =>
          value.startsWith(normalizedQuery) || value.contains(normalizedQuery),
    )) {
      return 7;
    }

    // Type-based bonus: if description contains POI type keywords, prefer it
    if (poiType != null && poiType.isNotEmpty) {
      final typeKeywords = _typeKeywords(poiType);
      final descLower = (description ?? '').toLowerCase();
      if (typeKeywords.any((kw) => descLower.contains(kw))) {
        return 7;
      }
    }

    return 8;
  }

  static const _typeKeywordMap = <String, List<String>>{
    'mosque': [
      'mosque',
      'cami',
      'moschee',
      'mosquée',
      'mezquita',
      'モスク',
      '清真寺',
    ],
    'museum': ['museum', 'müze', 'musée', 'museo', 'museu', '博物館', '博物馆'],
    'church': [
      'church',
      'kilise',
      'kirche',
      'église',
      'iglesia',
      'igreja',
      '教会',
      '教堂',
    ],
    'cathedral': [
      'cathedral',
      'katedral',
      'dom',
      'cathédrale',
      'catedral',
      '大聖堂',
      '大教堂',
    ],
    'palace': [
      'palace',
      'saray',
      'palast',
      'palais',
      'palacio',
      'palácio',
      '宮殿',
      '宫殿',
    ],
    'castle': [
      'castle',
      'kale',
      'burg',
      'schloss',
      'château',
      'castillo',
      'castelo',
      '城',
    ],
    'temple': ['temple', 'tapınak', 'tempel', 'templo', '寺院', '寺庙', '사찰'],
    'park': ['park', 'parc', 'parque', '公園', '公园', '공원'],
    'tower': ['tower', 'kule', 'turm', 'tour', 'torre', '塔'],
    'bridge': [
      'bridge',
      'köprü',
      'brücke',
      'pont',
      'puente',
      'ponte',
      '橋',
      '桥',
    ],
    'square': [
      'square',
      'meydan',
      'platz',
      'place',
      'plaza',
      'praça',
      '広場',
      '广场',
    ],
    'monument': ['monument', 'anıt', 'denkmal', 'monumento', '記念碑', '纪念碑'],
  };

  static List<String> _typeKeywords(String poiType) {
    final lower = poiType.trim().toLowerCase();
    for (final entry in _typeKeywordMap.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return const <String>[];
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
}
