import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/wikidata_service.dart';

void main() {
  test('decodes identity-bound Wikidata text, media, and coordinates', () {
    final body = jsonEncode(<String, Object?>{
      'entities': <String, Object?>{
        'Q123': <String, Object?>{
          'labels': <String, Object?>{
            'tr': <String, Object?>{'value': 'Örnek Mekân'},
          },
          'descriptions': <String, Object?>{
            'tr': <String, Object?>{'value': 'Yerel açıklama'},
            'en': <String, Object?>{'value': 'English description'},
          },
          'sitelinks': <String, Object?>{
            'trwiki': <String, Object?>{'title': 'Örnek Mekân'},
            'enwiki': <String, Object?>{'title': 'Example place'},
          },
          'claims': <String, Object?>{
            'P18': <Object?>[
              <String, Object?>{
                'rank': 'preferred',
                'mainsnak': <String, Object?>{
                  'datavalue': <String, Object?>{'value': 'Example.jpg'},
                },
              },
            ],
            'P373': <Object?>[
              <String, Object?>{
                'mainsnak': <String, Object?>{
                  'datavalue': <String, Object?>{'value': 'Example category'},
                },
              },
            ],
            'P625': <Object?>[
              <String, Object?>{
                'mainsnak': <String, Object?>{
                  'datavalue': <String, Object?>{
                    'value': <String, Object?>{
                      'latitude': 39.93,
                      'longitude': 32.85,
                    },
                  },
                },
              },
            ],
          },
        },
      },
    });

    final entity = WikidataService.decodePoiEntityForTesting(
      body,
      wikidataId: 'Q123',
      languageCode: 'tr',
    );

    expect(entity, isNotNull);
    expect(entity!.requestedLabel, 'Örnek Mekân');
    expect(entity.requestedDescription, 'Yerel açıklama');
    expect(entity.englishDescription, 'English description');
    expect(entity.requestedWikipediaTitle, 'Örnek Mekân');
    expect(entity.englishWikipediaTitle, 'Example place');
    expect(entity.imageClaims.single.fileName, 'Example.jpg');
    expect(entity.imageClaims.single.rank, 'preferred');
    expect(entity.commonsCategory, 'Example category');
    expect(entity.latitude, 39.93);
    expect(entity.longitude, 32.85);
  });

  test('rejects a missing Wikidata entity', () {
    final body = jsonEncode(<String, Object?>{
      'entities': <String, Object?>{
        'Q404': <String, Object?>{'missing': true},
      },
    });

    expect(
      WikidataService.decodePoiEntityForTesting(
        body,
        wikidataId: 'Q404',
        languageCode: 'en',
      ),
      isNull,
    );
  });
}
