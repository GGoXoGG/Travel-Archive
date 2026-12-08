import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'poi_content_models.dart';
import 'poi_content_request_session.dart';
import '../performance/performance_diagnostics.dart';
import '../services/provider_log_sanitizer.dart';
import '../services/wikimedia_request_headers.dart';

/// Reads only attributable, raster Commons files. The service never performs
/// a name search: every input must come from a P18 claim or the matched
/// entity's P373 category.
class WikimediaCommonsService {
  // 500 px is a standard Wikimedia derivative and is sufficient for both the
  // POI carousel and the instant full-screen preview. Higher quality remains
  // an explicit viewer action instead of part of the initial request burst.
  static const _thumbnailWidth = 500;
  static const _maxAssets = 5;
  static const _candidateLimit = 12;
  static const _mediaTtl = Duration(days: 30);

  static const _interRequestDelay = Duration(milliseconds: 250);
  static const _backoffSchedule = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];

  final http.Client _client;
  final DateTime Function() _clock;
  Future<void> _requestGate = Future<void>.value();
  final Map<String, _HostBackoff> _hostBackoffs = <String, _HostBackoff>{};

  WikimediaCommonsService({http.Client? client, DateTime Function()? clock})
    : _client = client ?? http.Client(),
      _clock = clock ?? DateTime.now;

  void dispose() => _client.close();

  Future<List<PoiMediaAsset>> resolveMedia({
    required String canonicalKey,
    required Iterable<WikidataCommonsMediaClaim> imageClaims,
    String? commonsCategory,
    String? wikidataQid,
    PoiContentRequestSession? session,
  }) async {
    if (session?.isCancelled == true) return const [];
    final p18Files = imageClaims.toList(growable: false)
      ..sort((left, right) {
        final byRank = left.rankPriority.compareTo(right.rankPriority);
        return byRank != 0 ? byRank : left.fileName.compareTo(right.fileName);
      });
    final p18 = _deduplicate(
      await _resolveFiles(
        canonicalKey: canonicalKey,
        files: p18Files.take(_maxAssets).map((claim) => claim.fileName),
        origin: 'wikidata_p18',
        session: session,
      ),
    );
    if (session?.isCancelled == true) return const [];
    var selected = _deduplicate(p18, limit: _maxAssets);

    // P18 remains first. An exact P373 category fills up to five attributable
    // candidates. Three is the product target, while four and five remain
    // lazy carousel pages and therefore do not create an eager CDN burst.
    if (selected.length < _maxAssets &&
        commonsCategory != null &&
        commonsCategory.trim().isNotEmpty) {
      final categoryAssets = await _resolveCategory(
        canonicalKey: canonicalKey,
        category: commonsCategory.trim(),
        session: session,
      );
      selected = _deduplicate([
        ...selected,
        ...categoryAssets,
      ], limit: _maxAssets);
      if (session?.isCancelled == true) return const [];
    }

    // Structured Data on Commons can link a file to the same physical QID via
    // depicts (P180). It is an identity-grounded final filler when P18/P373
    // cannot supply five usable files; it never performs a lexical search.
    final qid = wikidataQid?.trim().toUpperCase();
    if (selected.length < _maxAssets &&
        qid != null &&
        RegExp(r'^Q[1-9][0-9]*$').hasMatch(qid)) {
      final depictsAssets = await _resolveDepicts(
        canonicalKey: canonicalKey,
        wikidataQid: qid,
        session: session,
      );
      selected = _deduplicate([
        ...selected,
        ...depictsAssets,
      ], limit: _maxAssets);
      if (session?.isCancelled == true) return const [];
    }

    final result = List<PoiMediaAsset>.unmodifiable([
      for (var index = 0; index < selected.length; index++)
        _withPosition(selected[index], index),
    ]);
    PrivacyDiagnostics.event(
      'wikimedia_media_resolved',
      provider: 'wikimedia',
      count: result.length,
    );
    return result;
  }

  /// Resolves immutable VNext Commons page-id hints directly. This avoids
  /// filename/category discovery when the catalog already knows the media
  /// identity.
  Future<List<PoiMediaAsset>> resolvePageIds({
    required String canonicalKey,
    required Iterable<int> pageIds,
    PoiContentRequestSession? session,
  }) async {
    if (session?.isCancelled == true) return const [];
    final ids = pageIds.where((id) => id > 0).toSet().take(_maxAssets).toList();
    if (ids.isEmpty) return const <PoiMediaAsset>[];
    final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query',
      'pageids': ids.join('|'),
      'prop': 'imageinfo',
      'iiprop': 'url|mime|size|sha1|mediatype|extmetadata',
      'iiurlwidth': '$_thumbnailWidth',
      'iiextmetadataversion': 'latest',
      'iiextmetadatafilter':
          'Artist|Credit|ImageDescription|LicenseShortName|UsageTerms|LicenseUrl|AttributionRequired',
      'format': 'json',
    });
    final response = await _get(uri, session: session);
    if (response == null || response.statusCode != 200) return const [];
    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final query = decoded['query'] as Map<String, dynamic>?;
      final rawPages = query?['pages'];
      final pages = rawPages is Map<String, dynamic>
          ? rawPages.values
          : const Iterable<dynamic>.empty();
      final byId = <int, PoiMediaAsset>{};
      for (final rawPage in pages) {
        if (rawPage is! Map<String, dynamic>) continue;
        final pageId = rawPage['pageid'];
        if (pageId is! num) continue;
        final asset = _parseAsset(
          canonicalKey: canonicalKey,
          page: rawPage,
          origin: 'geo_vnext_commons_hint',
        );
        if (asset != null) byId[pageId.toInt()] = asset;
      }
      final selected = <PoiMediaAsset>[];
      for (final id in ids) {
        final asset = byId[id];
        if (asset != null) selected.add(_withPosition(asset, selected.length));
      }
      return List<PoiMediaAsset>.unmodifiable(selected);
    } on FormatException {
      return const [];
    }
  }

  /// Resolves exact MediaWiki lead-image file titles with the same license,
  /// attribution and commercial-use checks as POI media. No lexical search is
  /// performed.
  Future<List<PoiMediaAsset>> resolveFileTitles({
    required String canonicalKey,
    required Iterable<String> fileTitles,
    PoiContentRequestSession? session,
  }) => _resolveFiles(
    canonicalKey: canonicalKey,
    files: fileTitles,
    origin: 'wikipedia_lead_image',
    session: session,
  );

  List<PoiMediaAsset> _deduplicate(
    Iterable<PoiMediaAsset> candidates, {
    int limit = _maxAssets,
  }) {
    final deduped = <PoiMediaAsset>[];
    final fileKeys = <String>{};
    final shaKeys = <String>{};
    final originalUrls = <String>{};
    for (final asset in candidates) {
      final fileKey = asset.fileTitle.trim().toLowerCase();
      final shaKey = asset.sha1?.trim().toLowerCase();
      final originalUrl = asset.originalUrl.trim();
      if (fileKey.isNotEmpty && !fileKeys.add(fileKey)) continue;
      if (shaKey != null && shaKey.isNotEmpty && !shaKeys.add(shaKey)) {
        continue;
      }
      if (originalUrl.isNotEmpty && !originalUrls.add(originalUrl)) continue;
      deduped.add(asset);
      if (deduped.length == limit) break;
    }
    return deduped;
  }

  Future<List<PoiMediaAsset>> _resolveCategory({
    required String canonicalKey,
    required String category,
    PoiContentRequestSession? session,
  }) async {
    final normalized = category.startsWith('Category:')
        ? category
        : 'Category:$category';
    final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query',
      'generator': 'categorymembers',
      'gcmtitle': normalized,
      'gcmtype': 'file',
      'gcmlimit': '$_candidateLimit',
      ..._imageInfoParameters,
      'format': 'json',
    });
    final response = await _get(uri, session: session);
    if (response == null || response.statusCode != 200) return const [];
    return _parseAssetsResponse(
      response,
      canonicalKey: canonicalKey,
      origin: 'wikimedia_commons_category',
    );
  }

  Future<List<PoiMediaAsset>> _resolveDepicts({
    required String canonicalKey,
    required String wikidataQid,
    PoiContentRequestSession? session,
  }) async {
    final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query',
      'generator': 'search',
      'gsrsearch': 'haswbstatement:P180=$wikidataQid',
      'gsrnamespace': '6',
      'gsrlimit': '$_candidateLimit',
      ..._imageInfoParameters,
      'format': 'json',
    });
    final response = await _get(uri, session: session);
    if (response == null || response.statusCode != 200) return const [];
    return _parseAssetsResponse(
      response,
      canonicalKey: canonicalKey,
      origin: 'wikimedia_commons_depicts',
    );
  }

  Future<List<PoiMediaAsset>> _resolveFiles({
    required String canonicalKey,
    required Iterable<String> files,
    required String origin,
    PoiContentRequestSession? session,
  }) async {
    final normalized = <String>[];
    final seen = <String>{};
    for (final raw in files) {
      final title = _normalizeFileTitle(raw);
      if (title == null || !seen.add(title.toLowerCase())) continue;
      normalized.add(title);
    }
    if (normalized.isEmpty) return const [];

    final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query',
      'titles': normalized.join('|'),
      ..._imageInfoParameters,
      'format': 'json',
    });
    final response = await _get(uri, session: session);
    if (response == null || response.statusCode != 200) return const [];
    final assets = _parseAssetsResponse(
      response,
      canonicalKey: canonicalKey,
      origin: origin,
    );
    final requestedOrder = <String, int>{
      for (var index = 0; index < normalized.length; index++)
        normalized[index].toLowerCase(): index,
    };
    assets.sort(
      (left, right) => (requestedOrder[left.fileTitle.toLowerCase()] ?? 999)
          .compareTo(requestedOrder[right.fileTitle.toLowerCase()] ?? 999),
    );
    return assets;
  }

  List<PoiMediaAsset> _parseAssetsResponse(
    http.Response response, {
    required String canonicalKey,
    required String origin,
  }) {
    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final query = decoded['query'] as Map<String, dynamic>?;
      final rawPages = query?['pages'];
      final pages = rawPages is Map<String, dynamic>
          ? rawPages.values
          : const Iterable<dynamic>.empty();
      final assets = <PoiMediaAsset>[];
      for (final rawPage in pages) {
        if (rawPage is! Map<String, dynamic>) continue;
        final asset = _parseAsset(
          canonicalKey: canonicalKey,
          page: rawPage,
          origin: origin,
        );
        if (asset != null) assets.add(asset);
      }
      return assets;
    } on FormatException {
      return const [];
    }
  }

  static const Map<String, String> _imageInfoParameters = {
    'prop': 'imageinfo',
    'iiprop': 'url|mime|size|sha1|mediatype|extmetadata',
    'iiurlwidth': '$_thumbnailWidth',
    'iiextmetadataversion': 'latest',
    'iiextmetadatafilter':
        'Artist|Credit|ImageDescription|LicenseShortName|UsageTerms|LicenseUrl|AttributionRequired',
  };

  PoiMediaAsset? _parseAsset({
    required String canonicalKey,
    required Map<String, dynamic> page,
    required String origin,
  }) {
    final title = _normalizeFileTitle(page['title'] as String?);
    final infoList = page['imageinfo'] as List<dynamic>?;
    final info = infoList?.firstOrNull;
    if (title == null || info is! Map<String, dynamic>) return null;
    final mime = (info['mime'] as String?)?.trim().toLowerCase();
    final mediaType = (info['mediatype'] as String?)?.trim().toUpperCase();
    final width = info['width'];
    final height = info['height'];
    final originalUrl = info['url'] as String?;
    final thumbnailUrl = info['thumburl'] as String?;
    final sourcePageUrl = info['descriptionurl'] as String?;
    if (!_isSupportedRasterMime(mime) ||
        mediaType != 'BITMAP' ||
        width is! num ||
        height is! num ||
        width < 240 ||
        height < 180 ||
        !_isAllowedUrl(originalUrl) ||
        !_isAllowedUrl(thumbnailUrl) ||
        !_isAllowedUrl(sourcePageUrl)) {
      PrivacyDiagnostics.event(
        'wikimedia_media_rejected_structure',
        provider: 'wikimedia',
      );
      return null;
    }

    final metadata = info['extmetadata'] as Map<String, dynamic>?;
    final licenseName =
        _metadataText(metadata?['LicenseShortName']) ??
        _metadataText(metadata?['UsageTerms']);
    // This is a remote, in-app display surface. Keep every Commons license
    // that permits commercial reuse (including legacy CC 3.0, BY-ND,
    // GFDL/GPL/LGPL, FAL, public-domain and permissive notices). The asset
    // still carries its own author, source and license metadata for the UI.
    // Only terms that explicitly rule out an ad-supported product are
    // rejected here; a narrow allow-list would incorrectly discard valid
    // Commons material as license labels evolve.
    if (licenseName == null ||
        licenseName.isEmpty ||
        _isBlockedForAdSupportedDisplay(licenseName)) {
      PrivacyDiagnostics.event(
        'wikimedia_media_rejected_license',
        provider: 'wikimedia',
      );
      return null;
    }
    final now = _clock().millisecondsSinceEpoch;
    final assetKey = sha256
        .convert(utf8.encode('$canonicalKey|$title|${info['sha1'] ?? ''}'))
        .toString();
    return PoiMediaAsset(
      canonicalKey: canonicalKey,
      assetKey: assetKey,
      position: 0,
      origin: origin,
      fileTitle: title,
      thumbnailUrl: thumbnailUrl!,
      originalUrl: originalUrl!,
      sourcePageUrl: sourcePageUrl!,
      mimeType: mime!,
      width: width.toInt(),
      height: height.toInt(),
      sha1: (info['sha1'] as String?)?.trim(),
      author: _metadataText(metadata?['Artist']),
      credit: _metadataText(metadata?['Credit']),
      description: _metadataText(metadata?['ImageDescription']),
      licenseName: licenseName,
      licenseUrl: _metadataText(metadata?['LicenseUrl']),
      attributionRequired:
          (_metadataText(metadata?['AttributionRequired']) ?? '')
              .toLowerCase() !=
          'false',
      fetchedAt: now,
      expiresAt: now + _mediaTtl.inMilliseconds,
    );
  }

  Future<http.Response?> _get(
    Uri uri, {
    PoiContentRequestSession? session,
  }) async {
    // Serialize requests through a gate to avoid burst traffic.
    final previous = _requestGate;
    final release = Completer<void>();
    _requestGate = release.future;
    if (session == null) {
      await previous;
    } else {
      await Future.any<void>([previous, session.whenCancelled]);
      if (session.isCancelled) {
        PrivacyDiagnostics.event(
          'wikimedia_api_cancelled',
          provider: 'wikimedia',
        );
        release.complete();
        return null;
      }
    }
    try {
      return await _sendOnce(uri, session: session);
    } finally {
      if (session?.isCancelled == true) {
        release.complete();
      } else {
        // Small inter-request delay to stay under Wikimedia rate limits.
        unawaited(
          Future<void>.delayed(_interRequestDelay).then((_) {
            if (!release.isCompleted) release.complete();
          }),
        );
      }
    }
  }

  Future<http.Response?> _sendOnce(
    Uri uri, {
    PoiContentRequestSession? session,
  }) async {
    // Check host-level backoff before making a request. A caller can expose a
    // manual retry; this service never sleeps and retries in the background.
    final host = uri.host;
    final backoff = _hostBackoffs[host];
    if (backoff != null && backoff.retryAt.isAfter(_clock())) {
      PrivacyDiagnostics.event(
        'wikimedia_api_deferred_backoff',
        provider: 'wikimedia',
        count: backoff.retryAt.difference(_clock()).inSeconds,
      );
      return null;
    }

    PrivacyDiagnostics.event(
      'wikimedia_api_request_started',
      provider: 'wikimedia',
    );

    http.Response response;
    try {
      if (session?.isCancelled == true) return null;
      final request =
          http.AbortableRequest(
              'GET',
              uri,
              abortTrigger: session?.whenCancelled,
            )
            ..headers.addAll({
              'User-Agent': WikimediaRequestHeaders.userAgent,
              'Referer': 'https://${uri.host}/',
            });
      response = await PerformanceDiagnostics.traceAsync<http.Response>(
        'network',
        'wikimedia_api',
        () async {
          final streamed = await _client
              .send(request)
              .timeout(const Duration(seconds: 10));
          return http.Response.fromStream(streamed);
        },
        fields: const <String, Object?>{'provider': 'wikimedia'},
        resultFields: (value) => <String, Object?>{
          'status': value.statusCode,
          'bytes': value.bodyBytes.length,
        },
      );
      if (session?.isCancelled == true) return null;
    } on http.RequestAbortedException {
      PrivacyDiagnostics.event(
        'wikimedia_api_cancelled',
        provider: 'wikimedia',
      );
      return null;
    } on TimeoutException {
      PrivacyDiagnostics.event('wikimedia_api_timeout', provider: 'wikimedia');
      return null;
    } on http.ClientException {
      PrivacyDiagnostics.event(
        'wikimedia_api_client_error',
        provider: 'wikimedia',
      );
      return null;
    }

    PrivacyDiagnostics.event(
      'wikimedia_api_response',
      provider: 'wikimedia',
      status: response.statusCode,
      count: response.bodyBytes.length,
    );

    if (response.statusCode == 429 || response.statusCode == 503) {
      final failureCount = (backoff?.failureCount ?? 0) + 1;
      final retryAt = _resolveRetryAt(
        response.headers['retry-after'],
        failureCount,
      );
      _hostBackoffs[host] = _HostBackoff(
        retryAt: retryAt,
        failureCount: failureCount,
      );
      PrivacyDiagnostics.event(
        'wikimedia_api_rate_limited',
        provider: 'wikimedia',
        status: response.statusCode,
        count: retryAt.difference(_clock()).inSeconds,
      );
      return null;
    }

    // Clear backoff on success.
    if (response.statusCode == 200 && backoff != null) {
      _hostBackoffs.remove(host);
    }

    return response;
  }

  DateTime _resolveRetryAt(String? retryAfter, int failureCount) {
    final now = _clock();
    final scheduleIndex = (failureCount - 1).clamp(
      0,
      _backoffSchedule.length - 1,
    );
    final localRetryAt = now.add(_backoffSchedule[scheduleIndex]);
    final seconds = int.tryParse(retryAfter?.trim() ?? '');
    if (seconds != null) {
      final serverRetryAt = now.add(Duration(seconds: seconds.clamp(1, 300)));
      return serverRetryAt.isAfter(localRetryAt) ? serverRetryAt : localRetryAt;
    }
    try {
      final parsed = HttpDate.parse(retryAfter ?? '');
      if (parsed.isAfter(localRetryAt)) return parsed;
    } on FormatException {
      // Fall through to local schedule.
    } on HttpException {
      // HttpDate.parse uses HttpException for invalid dates.
    }
    return localRetryAt;
  }

  PoiMediaAsset _withPosition(PoiMediaAsset asset, int position) {
    return PoiMediaAsset(
      canonicalKey: asset.canonicalKey,
      assetKey: asset.assetKey,
      position: position,
      origin: asset.origin,
      fileTitle: asset.fileTitle,
      thumbnailUrl: asset.thumbnailUrl,
      originalUrl: asset.originalUrl,
      sourcePageUrl: asset.sourcePageUrl,
      mimeType: asset.mimeType,
      width: asset.width,
      height: asset.height,
      sha1: asset.sha1,
      author: asset.author,
      credit: asset.credit,
      description: asset.description,
      licenseName: asset.licenseName,
      licenseUrl: asset.licenseUrl,
      attributionRequired: asset.attributionRequired,
      thumbnailCachePath: asset.thumbnailCachePath,
      thumbnailCacheBytes: asset.thumbnailCacheBytes,
      fetchedAt: asset.fetchedAt,
      expiresAt: asset.expiresAt,
    );
  }

  static String? _normalizeFileTitle(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final title = trimmed.startsWith('File:') ? trimmed : 'File:$trimmed';
    return title.length > 5 ? title : null;
  }

  static bool _isSupportedRasterMime(String? mime) =>
      mime == 'image/jpeg' ||
      mime == 'image/png' ||
      mime == 'image/webp' ||
      mime == 'image/gif';

  static bool _isAllowedUrl(String? value) {
    final uri = value == null ? null : Uri.tryParse(value);
    return uri != null &&
        uri.scheme == 'https' &&
        (uri.host == 'upload.wikimedia.org' ||
            uri.host == 'thumb.wikimedia.org' ||
            uri.host == 'commons.wikimedia.org');
  }

  static bool _isBlockedForAdSupportedDisplay(String licenseName) {
    final normalized = licenseName
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // Match the Creative Commons NC component without treating unrelated
    // words containing the letters "nc" as non-commercial.
    final isCreativeCommonsNc = RegExp(
      r'\b(?:cc\s*[- ]?\s*)?(?:by\s*[- ]?\s*)?nc(?:\s*[- ]?[a-z0-9.]+)?\b',
    ).hasMatch(normalized);
    return isCreativeCommonsNc ||
        normalized.contains('non-commercial') ||
        normalized.contains('noncommercial') ||
        normalized.contains('fair use') ||
        normalized.contains('fair-use') ||
        normalized.contains('non-free') ||
        normalized.contains('nonfree') ||
        normalized.contains('all rights reserved');
  }

  static String? _metadataText(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final html = raw['value'] as String?;
    if (html == null) return null;
    final withoutTags = html.replaceAll(RegExp(r'<[^>]*>'), ' ');
    final normalized = withoutTags
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return normalized.isEmpty ? null : normalized;
  }
}

class _HostBackoff {
  final DateTime retryAt;
  final int failureCount;
  const _HostBackoff({required this.retryAt, required this.failureCount});
}

extension on List<dynamic> {
  dynamic get firstOrNull => isEmpty ? null : first;
}
