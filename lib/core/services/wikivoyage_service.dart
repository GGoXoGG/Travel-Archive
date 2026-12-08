import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../services/provider_log_sanitizer.dart';
import 'wikimedia_request_headers.dart';

/// Resolves a travel-oriented cover without lexical search.
///
/// An immutable Wikidata QID selects an exact Wikivoyage sitelink. That exact
/// article supplies the lead-image filename; Commons still owns file, license,
/// attribution, format, and quality validation.
class WikivoyageService {
  static Future<String?> fetchLeadImageFileTitle({
    required String wikidataQid,
    required String languageCode,
  }) async {
    final qid = wikidataQid.trim().toUpperCase();
    if (!RegExp(r'^Q[1-9][0-9]*$').hasMatch(qid)) return null;
    final language = _language(languageCode);
    final entityUri = Uri.https('www.wikidata.org', '/w/api.php', {
      'action': 'wbgetentities',
      'format': 'json',
      'ids': qid,
      'props': 'sitelinks',
      'sitefilter': '${language}wikivoyage|enwikivoyage',
    });
    final entityResponse = await _getWithRateLimit(entityUri);
    if (entityResponse == null || entityResponse.statusCode != 200) return null;
    final route = decodeSitelinkForTesting(
      entityResponse.body,
      qid: qid,
      preferredLanguage: language,
    );
    if (route == null) return null;
    final pageUri =
        Uri.https('${route.languageCode}.wikivoyage.org', '/w/api.php', {
          'action': 'query',
          'format': 'json',
          'formatversion': '2',
          'titles': route.title,
          'prop': 'pageimages',
          'piprop': 'name',
        });
    final pageResponse = await _getWithRateLimit(pageUri);
    if (pageResponse == null || pageResponse.statusCode != 200) return null;
    return decodeLeadImageForTesting(pageResponse.body);
  }

  @visibleForTesting
  static WikivoyageRoute? decodeSitelinkForTesting(
    String body, {
    required String qid,
    required String preferredLanguage,
  }) {
    try {
      final root = jsonDecode(body) as Map<String, dynamic>;
      final entities = root['entities'] as Map<String, dynamic>?;
      final entity = entities?[qid] as Map<String, dynamic>?;
      final links = entity?['sitelinks'] as Map<String, dynamic>?;
      final preferred = _language(preferredLanguage);
      for (final language in <String>[preferred, if (preferred != 'en') 'en']) {
        final value = links?['${language}wikivoyage'] as Map<String, dynamic>?;
        final title = (value?['title'] as String?)?.trim();
        if (title != null && title.isNotEmpty) {
          return WikivoyageRoute(languageCode: language, title: title);
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  @visibleForTesting
  static String? decodeLeadImageForTesting(String body) {
    try {
      final root = jsonDecode(body) as Map<String, dynamic>;
      final query = root['query'] as Map<String, dynamic>?;
      final pages = query?['pages'] as List<dynamic>?;
      if (pages == null || pages.isEmpty) return null;
      final page = pages.first as Map<String, dynamic>;
      if (page['missing'] == true || page['invalid'] == true) return null;
      final title = (page['pageimage'] as String?)?.trim();
      return title == null || title.isEmpty ? null : title;
    } on FormatException {
      return null;
    }
  }

  static String _language(String value) {
    final language = value.trim().toLowerCase().split(RegExp('[-_]')).first;
    return RegExp(r'^[a-z]{2,3}$').hasMatch(language) ? language : 'en';
  }
}

/// Shared HTTP helper with 429 retry for all Wikivoyage API endpoints.
Future<http.Response?> _getWithRateLimit(Uri uri) async {
  final previous = _wikivoyageGate;
  final release = Completer<void>();
  _wikivoyageGate = release.future;
  await previous;
  try {
    return await _wikivoyageGetWithRetry(uri);
  } finally {
    Future<void>.delayed(
      const Duration(milliseconds: 400),
    ).then((_) => release.complete());
  }
}

Future<void> _wikivoyageGate = Future<void>.value();

Future<http.Response?> _wikivoyageGetWithRetry(Uri uri) async {
  const maxAttempts = 2;
  for (var attempt = 0; attempt < maxAttempts; attempt++) {
    http.Response response;
    try {
      response = await http
          .get(
            uri,
            headers: {
              'User-Agent': WikimediaRequestHeaders.userAgent,
              'Referer': 'https://${uri.host}/',
            },
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      PrivacyDiagnostics.event(
        'wikivoyage_api_timeout',
        provider: 'wikivoyage',
      );
      return null;
    } on http.ClientException {
      PrivacyDiagnostics.event(
        'wikivoyage_api_client_error',
        provider: 'wikivoyage',
      );
      return null;
    }

    if (response.statusCode == 429 || response.statusCode == 503) {
      PrivacyDiagnostics.event(
        'wikivoyage_api_rate_limited',
        provider: 'wikivoyage',
        status: response.statusCode,
      );
      if (attempt < maxAttempts - 1) {
        final retryAfter = int.tryParse(
          response.headers['retry-after']?.trim() ?? '',
        );
        final waitSeconds = (retryAfter ?? (3 * (attempt + 1))).clamp(1, 30);
        await Future<void>.delayed(Duration(seconds: waitSeconds));
        continue;
      }
      return null;
    }

    return response;
  }
  return null;
}

class WikivoyageRoute {
  final String languageCode;
  final String title;

  const WikivoyageRoute({required this.languageCode, required this.title});
}
