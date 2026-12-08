import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/wikivoyage_service.dart';

void main() {
  test('prefers the exact local Wikivoyage sitelink, then English', () {
    final body = jsonEncode({
      'entities': {
        'Q43': {
          'sitelinks': {
            'trwikivoyage': {'title': 'Türkiye'},
            'enwikivoyage': {'title': 'Turkey'},
          },
        },
      },
    });

    final local = WikivoyageService.decodeSitelinkForTesting(
      body,
      qid: 'Q43',
      preferredLanguage: 'tr',
    );
    final fallback = WikivoyageService.decodeSitelinkForTesting(
      body,
      qid: 'Q43',
      preferredLanguage: 'de',
    );

    expect(local?.languageCode, 'tr');
    expect(local?.title, 'Türkiye');
    expect(fallback?.languageCode, 'en');
    expect(fallback?.title, 'Turkey');
  });

  test('decodes only the exact article lead image filename', () {
    final body = jsonEncode({
      'query': {
        'pages': [
          {
            'pageid': 36939,
            'title': 'Turkey',
            'pageimage': 'Bodrum_Castle_(2017).jpg',
          },
        ],
      },
    });

    expect(
      WikivoyageService.decodeLeadImageForTesting(body),
      'Bodrum_Castle_(2017).jpg',
    );
  });
}
