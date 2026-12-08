import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/wikipedia_service.dart';

void main() {
  test(
    'decodes a title-free page-ID response into a two-paragraph summary',
    () {
      final body = jsonEncode(<String, Object?>{
        'query': <String, Object?>{
          'pages': <Object?>[
            <String, Object?>{
              'pageid': 75012351,
              'title': 'Shirley Heights, Antigua and Barbuda',
              'extract':
                  'First paragraph.\n\nSecond paragraph.\n\nThird paragraph.',
              'fullurl': 'https://en.wikipedia.org/wiki/Shirley_Heights',
              'thumbnail': <String, Object?>{
                'source': 'https://upload.wikimedia.org/example.jpg',
              },
              'pageimage': 'Example.jpg',
            },
          ],
        },
      });

      final summary = WikipediaService.decodePageIdSummaryForTesting(
        body,
        languageCode: 'en',
      );

      expect(summary, isNotNull);
      expect(summary!.title, 'Shirley Heights, Antigua and Barbuda');
      expect(summary.summary, 'First paragraph.\n\nSecond paragraph.');
      expect(summary.pageUrl, contains('Shirley_Heights'));
      expect(summary.imageUrl, contains('example.jpg'));
      expect(summary.imageFileTitle, 'Example.jpg');
    },
  );

  test('rejects missing page-ID responses', () {
    final body = jsonEncode(<String, Object?>{
      'query': <String, Object?>{
        'pages': <Object?>[
          <String, Object?>{'pageid': 1, 'title': 'Missing', 'missing': true},
        ],
      },
    });

    expect(
      WikipediaService.decodePageIdSummaryForTesting(body, languageCode: 'en'),
      isNull,
    );
  });
}
