import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:travel_archive/core/poi_content/poi_content_models.dart';
import 'package:travel_archive/core/poi_content/poi_content_request_session.dart';
import 'package:travel_archive/core/poi_content/wikimedia_commons_service.dart';

void main() {
  test('keeps licensed P18 raster media and strips metadata markup', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'commons.wikimedia.org');
      expect(request.url.queryParameters['iiurlwidth'], '500');
      expect(
        request.headers['user-agent'],
        'TravelArchive/1.0.0 (https://travelarchive.app/; support@travelarchive.app)',
      );
      return http.Response(
        jsonEncode({
          'query': {
            'pages': {
              '1': {
                'title': 'File:Alaedin Camii.JPG',
                'imageinfo': [
                  {
                    'url': 'https://upload.wikimedia.org/original.jpg',
                    'thumburl': 'https://upload.wikimedia.org/thumb.jpg',
                    'descriptionurl':
                        'https://commons.wikimedia.org/wiki/File:Alaedin_Camii.JPG',
                    'mime': 'image/jpeg',
                    'mediatype': 'BITMAP',
                    'width': 2560,
                    'height': 1920,
                    'sha1': 'abc',
                    'extmetadata': {
                      'Artist': {'value': '<b>Christian Mathis</b>'},
                      'Credit': {'value': 'Own work'},
                      'LicenseShortName': {'value': 'CC BY-SA 3.0'},
                      'LicenseUrl': {
                        'value':
                            'https://creativecommons.org/licenses/by-sa/3.0',
                      },
                      'AttributionRequired': {'value': 'true'},
                    },
                  },
                ],
              },
            },
          },
        }),
        200,
      );
    });
    final service = WikimediaCommonsService(
      client: client,
      clock: () => DateTime.fromMillisecondsSinceEpoch(1000),
    );
    addTearDown(service.dispose);

    final media = await service.resolveMedia(
      canonicalKey: 'wikidata:Q2620007',
      imageClaims: const [
        WikidataCommonsMediaClaim(
          fileName: 'Alaedin Camii.JPG',
          rank: 'preferred',
        ),
      ],
    );

    expect(media, hasLength(1));
    expect(media.single.origin, 'wikidata_p18');
    expect(media.single.author, 'Christian Mathis');
    expect(media.single.licenseName, 'CC BY-SA 3.0');
    expect(media.single.thumbnailUrl, 'https://upload.wikimedia.org/thumb.jpg');
  });

  test('accepts the current exact Commons thumbnail host', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'query': {
            'pages': {
              '1': _page(
                title: 'File:Rome Skyline.jpg',
                sha1: 'rome-skyline',
                thumbnailUrl:
                    'https://thumb.wikimedia.org/wikipedia/commons/thumb/'
                    'f/f5/Rome_Skyline.jpg/500px-Rome_Skyline.jpg',
              ),
            },
          },
        }),
        200,
      );
    });
    final service = WikimediaCommonsService(client: client);
    addTearDown(service.dispose);

    final media = await service.resolveMedia(
      canonicalKey: 'wikidata:Q220',
      imageClaims: const [
        WikidataCommonsMediaClaim(
          fileName: 'Rome Skyline.jpg',
          rank: 'preferred',
        ),
      ],
    );

    expect(media, hasLength(1));
    expect(Uri.parse(media.single.thumbnailUrl).host, 'thumb.wikimedia.org');
  });

  test('rejects lookalike Commons thumbnail hosts', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'query': {
            'pages': {
              '1': _page(
                title: 'File:Unsafe.jpg',
                sha1: 'unsafe',
                thumbnailUrl:
                    'https://thumb.wikimedia.org.evil.example/unsafe.jpg',
              ),
            },
          },
        }),
        200,
      );
    });
    final service = WikimediaCommonsService(client: client);
    addTearDown(service.dispose);

    final media = await service.resolveMedia(
      canonicalKey: 'wikidata:Q220',
      imageClaims: const [
        WikidataCommonsMediaClaim(fileName: 'Unsafe.jpg', rank: 'preferred'),
      ],
    );

    expect(media, isEmpty);
  });

  test('keeps at most five identity-grounded media candidates', () async {
    final client = MockClient((request) async {
      final pages = <String, Object?>{};
      for (var index = 0; index < 5; index++) {
        pages['$index'] = _page(
          title: 'File:Candidate $index.jpg',
          sha1: 'candidate-$index',
        );
      }
      return http.Response(
        jsonEncode({
          'query': {'pages': pages},
        }),
        200,
      );
    });
    final service = WikimediaCommonsService(client: client);
    addTearDown(service.dispose);

    final media = await service.resolveMedia(
      canonicalKey: 'wikidata:Q42',
      imageClaims: [
        for (var index = 0; index < 6; index++)
          WikidataCommonsMediaClaim(
            fileName: 'Candidate $index.jpg',
            rank: 'normal',
          ),
      ],
    );

    expect(media, hasLength(5));
    expect(media.map((asset) => asset.position), [0, 1, 2, 3, 4]);
  });

  test('keeps commercially usable Commons license labels', () async {
    const permittedLicenses = [
      'CC BY 3.0',
      'CC BY-SA 3.0',
      'CC BY-ND 4.0',
      'GFDL 1.3',
      'GPL 3.0',
      'LGPL 3.0',
      'Free Art License 1.3',
      'Public domain',
      'MIT License',
      'BSD 3-Clause',
      'Apache License 2.0',
      'OGL v3.0',
      'ODbL 1.0',
    ];
    var license = permittedLicenses.first;
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'query': {
            'pages': {
              '1': _page(
                title: 'File:Licensed.jpg',
                sha1: 'licensed-media',
                license: license,
              ),
            },
          },
        }),
        200,
      );
    });
    final service = WikimediaCommonsService(client: client);
    addTearDown(service.dispose);

    for (final permittedLicense in permittedLicenses) {
      license = permittedLicense;
      final media = await service.resolveMedia(
        canonicalKey: 'wikidata:Q42',
        imageClaims: const [
          WikidataCommonsMediaClaim(fileName: 'Licensed.jpg', rank: 'normal'),
        ],
      );

      expect(media, hasLength(1), reason: permittedLicense);
      expect(media.single.licenseName, permittedLicense);
    }
  });

  test(
    'rejects only explicitly commercial-incompatible Commons labels',
    () async {
      const blockedLicenses = [
        'CC BY-NC 4.0',
        'CC BY-NC-SA 4.0',
        'CC BY-NC-ND 4.0',
        'Non-commercial use only',
        'Fair use',
        'Non-free content',
        'All rights reserved',
      ];
      var license = blockedLicenses.first;
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'query': {
              'pages': {
                '1': _page(
                  title: 'File:Restricted.jpg',
                  sha1: 'restricted-media',
                  license: license,
                ),
              },
            },
          }),
          200,
        );
      });
      final service = WikimediaCommonsService(client: client);
      addTearDown(service.dispose);

      for (final blockedLicense in blockedLicenses) {
        license = blockedLicense;
        final media = await service.resolveMedia(
          canonicalKey: 'wikidata:Q42',
          imageClaims: const [
            WikidataCommonsMediaClaim(
              fileName: 'Restricted.jpg',
              rank: 'normal',
            ),
          ],
        );

        expect(media, isEmpty, reason: blockedLicense);
      }
    },
  );

  test('keeps only one exact Commons file when titles share a SHA-1', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'query': {
            'pages': {
              '1': _page(title: 'File:First.jpg', sha1: 'same-file'),
              '2': _page(
                title: 'File:Renamed duplicate.jpg',
                sha1: 'same-file',
              ),
            },
          },
        }),
        200,
      );
    });
    final service = WikimediaCommonsService(client: client);
    addTearDown(service.dispose);

    final media = await service.resolveMedia(
      canonicalKey: 'wikidata:Q42',
      imageClaims: const [
        WikidataCommonsMediaClaim(fileName: 'First.jpg', rank: 'normal'),
        WikidataCommonsMediaClaim(
          fileName: 'Renamed duplicate.jpg',
          rank: 'normal',
        ),
      ],
    );

    expect(media, hasLength(1));
    expect(media.single.fileTitle, 'File:First.jpg');
  });

  test(
    'fills two P18 images to three from the exact Commons category in one request',
    () async {
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        final isP18 = request.url.queryParameters['titles'] != null;
        if (isP18) {
          return http.Response(
            jsonEncode({
              'query': {
                'pages': {
                  '1': _page(title: 'File:Primary one.jpg', sha1: 'one'),
                  '2': _page(title: 'File:Primary two.jpg', sha1: 'two'),
                },
              },
            }),
            200,
          );
        }
        expect(request.url.queryParameters['generator'], 'categorymembers');
        expect(request.url.queryParameters['gcmtitle'], 'Category:Exact place');
        return http.Response(
          jsonEncode({
            'query': {
              'pages': {'3': _page(title: 'File:Context.jpg', sha1: 'context')},
            },
          }),
          200,
        );
      });
      final service = WikimediaCommonsService(client: client);
      addTearDown(service.dispose);

      final media = await service.resolveMedia(
        canonicalKey: 'wikidata:Q42',
        imageClaims: const [
          WikidataCommonsMediaClaim(
            fileName: 'Primary one.jpg',
            rank: 'preferred',
          ),
          WikidataCommonsMediaClaim(
            fileName: 'Primary two.jpg',
            rank: 'normal',
          ),
        ],
        commonsCategory: 'Category:Exact place',
      );

      expect(requests, 2);
      expect(media, hasLength(3));
      expect(media.last.origin, 'wikimedia_commons_category');
    },
  );

  test(
    'uses exact Commons depicts statements when P18 and P373 are insufficient',
    () async {
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        if (request.url.queryParameters['titles'] != null) {
          return http.Response(
            jsonEncode({
              'query': {
                'pages': {
                  '1': _page(title: 'File:Primary.jpg', sha1: 'primary'),
                },
              },
            }),
            200,
          );
        }
        expect(request.url.queryParameters['generator'], 'search');
        expect(
          request.url.queryParameters['gsrsearch'],
          'haswbstatement:P180=Q243',
        );
        expect(request.url.queryParameters['gsrnamespace'], '6');
        return http.Response(
          jsonEncode({
            'query': {
              'pages': {
                '2': _page(title: 'File:Depicts one.jpg', sha1: 'depicts-one'),
                '3': _page(title: 'File:Depicts two.jpg', sha1: 'depicts-two'),
              },
            },
          }),
          200,
        );
      });
      final service = WikimediaCommonsService(client: client);
      addTearDown(service.dispose);

      final media = await service.resolveMedia(
        canonicalKey: 'wikidata:Q243',
        imageClaims: const [
          WikidataCommonsMediaClaim(fileName: 'Primary.jpg', rank: 'preferred'),
        ],
        wikidataQid: 'Q243',
      );

      expect(requests, 2);
      expect(media, hasLength(3));
      expect(
        media.skip(1).map((asset) => asset.origin),
        everyElement('wikimedia_commons_depicts'),
      );
    },
  );

  test('does not automatically retry Commons metadata after 429', () async {
    var requests = 0;
    final service = WikimediaCommonsService(
      client: MockClient((_) async {
        requests++;
        return http.Response('', 429, headers: const {'retry-after': '15'});
      }),
    );
    addTearDown(service.dispose);

    final result = await service.resolveMedia(
      canonicalKey: 'wikidata:Q42',
      imageClaims: const [
        WikidataCommonsMediaClaim(fileName: 'Cancel.jpg', rank: 'normal'),
      ],
    );

    expect(result, isEmpty);
    expect(requests, 1);
  });

  test(
    'aborts an active Commons metadata request with its POI session',
    () async {
      final requestStarted = Completer<void>();
      var requests = 0;
      final service = WikimediaCommonsService(
        client: MockClient.streaming((request, _) async {
          requests++;
          if (!requestStarted.isCompleted) requestStarted.complete();
          final abortTrigger = (request as http.AbortableRequest).abortTrigger;
          await abortTrigger;
          throw http.RequestAbortedException(request.url);
        }),
      );
      addTearDown(service.dispose);
      final session = PoiContentRequestSession();

      final result = service.resolveMedia(
        canonicalKey: 'wikidata:Q42',
        imageClaims: const [
          WikidataCommonsMediaClaim(fileName: 'Cancel.jpg', rank: 'normal'),
        ],
        session: session,
      );
      await requestStarted.future;
      session.cancel();

      expect(await result.timeout(const Duration(seconds: 1)), isEmpty);
      expect(requests, 1);
    },
  );
}

Map<String, Object?> _page({
  required String title,
  required String sha1,
  String license = 'CC BY-SA 4.0',
  String? thumbnailUrl,
}) => {
  'title': title,
  'imageinfo': [
    {
      'url': 'https://upload.wikimedia.org/$sha1.jpg',
      'thumburl':
          thumbnailUrl ?? 'https://upload.wikimedia.org/thumb-$sha1.jpg',
      'descriptionurl': 'https://commons.wikimedia.org/wiki/$title',
      'mime': 'image/jpeg',
      'mediatype': 'BITMAP',
      'width': 2560,
      'height': 1920,
      'sha1': sha1,
      'extmetadata': {
        'LicenseShortName': {'value': license},
        'AttributionRequired': {'value': 'true'},
      },
    },
  ],
};
