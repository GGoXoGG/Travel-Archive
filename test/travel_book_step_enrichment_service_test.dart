import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:travel_archive/features/travel_book_v2/application/destination_weather_service.dart';
import 'package:travel_archive/core/geography/vnext/geo_models.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_step_enrichment_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

const paris = GeoDestination(
  stableId: 'paris',
  countryIso2: 'FR',
  name: 'Paris',
  lat: 48.8566,
  lon: 2.3522,
  destinationKind: 1,
  displayRank: 1,
);
late Directory cache;
TravelBookStepEnrichmentService serviceFor({
  http.Client? client,
  http.Client Function()? clientFactory,
  Future<GeoDestination?> Function(String)? resolveDestination,
  DateTime Function()? now,
}) => TravelBookStepEnrichmentService(
  client: client,
  clientFactory: clientFactory,
  resolveDestination: resolveDestination ?? (_) async => paris,
  now: now ?? () => DateTime(2026, 10, 1),
  cacheDirectory: () async => cache,
);

String datasetBody() => jsonEncode({
  'daily': {
    'time': ['2018-05-12', '2024-03-31', '2024-09-09'],
    'weather_code': [61, 0, 61],
    'temperature_2m_mean': [18.4, 20.0, 18.4],
  },
});

void main() {
  setUp(() async {
    cache = await Directory.systemTemp.createTemp('weather_test');
  });
  tearDown(() async {
    await cache.delete(recursive: true);
  });
  group('TravelBookStepEnrichmentService', () {
    test(
      'disabled weather never resolves destinations or requests data',
      () async {
        var resolutions = 0;
        var requests = 0;
        final service = serviceFor(
          resolveDestination: (_) async {
            resolutions++;
            return paris;
          },
          client: MockClient((_) async {
            requests++;
            return http.Response(datasetBody(), 200);
          }),
        );
        final state = _state().copyWith(
          settings: const TravelBookBookSettings(),
        );
        final result = await service.enrichState(
          state: state,
          memories: [_memory()],
          localeTag: 'en',
        );
        expect(identical(result, state), isTrue);
        expect(resolutions, 0);
        expect(requests, 0);
      },
    );
    test('fetches weather successfully', () async {
      final client = MockClient((request) async {
        if (request.url.host == 'archive-api.open-meteo.com') {
          return http.Response(
            jsonEncode({
              'daily': {
                'time': ['2024-09-09'],
                'weather_code': [61],
                'temperature_2m_mean': [18.4],
              },
            }),
            200,
          );
        }
        return http.Response('not found', 404);
      });

      final service = serviceFor(client: client);
      final enriched = await service.enrichState(
        state: _state(),
        memories: [_memory()],
        localeTag: 'en',
      );

      final meta = enriched.steps.single.stepMeta;
      expect(meta, isNotNull);
      expect(meta!.weatherCode, 61);
      expect(meta.weatherLabel, 'Slight rain');
      expect(meta.temperatureC, 18.4);
      expect(meta.altitudeM, isNull);
      expect(meta.enrichmentStatus, TravelBookStepEnrichmentStatus.complete);
    });

    test('missing coordinates become unavailable without fake data', () async {
      final service = serviceFor(resolveDestination: (_) async => null);
      final enriched = await service.enrichState(
        state: _state(),
        memories: [_memory(lat: null, lon: null)],
        localeTag: 'en',
      );

      final meta = enriched.steps.single.stepMeta;
      expect(meta, isNotNull);
      expect(meta!.weatherLabel, isNull);
      expect(meta.altitudeM, isNull);
      expect(meta.enrichmentStatus, TravelBookStepEnrichmentStatus.unavailable);
    });

    test('API failures fall back gracefully without fake metadata', () async {
      final client = MockClient((request) async => http.Response('oops', 500));
      final service = serviceFor(client: client);
      final enriched = await service.enrichState(
        state: _state(),
        memories: [_memory()],
        localeTag: 'en',
      );

      final meta = enriched.steps.single.stepMeta;
      expect(meta, isNotNull);
      expect(meta!.hasAnyData, isFalse);
      expect(meta.enrichmentStatus, TravelBookStepEnrichmentStatus.unavailable);
    });

    test(
      'A B E: canonical coordinates, generic dates and local lookup',
      () async {
        late Uri requestedUri;
        final client = MockClient((request) async {
          requestedUri = request.url;
          return http.Response(datasetBody(), 200);
        });
        final service = serviceFor(client: client);

        final result = await service.enrichState(
          state: _state(),
          memories: [_memory(date: DateTime(2018, 5, 12, 0, 30))],
          localeTag: 'en',
        );

        expect(requestedUri.queryParameters['latitude'], '48.8566');
        expect(requestedUri.queryParameters['longitude'], '2.3522');
        expect(requestedUri.toString(), isNot(contains('48.85837')));
        expect(requestedUri.toString(), isNot(contains('2.29448')));
        expect(requestedUri.toString(), isNot(contains('2018-05-12')));
        expect(result.steps.single.stepMeta!.temperatureC, 18.4);
        expect(result.steps.single.stepMeta!.weatherCode, 61);
        expect(requestedUri.queryParameters['start_date'], '2010-01-01');
        expect(requestedUri.queryParameters['end_date'], '2026-10-01');
        expect(requestedUri.queryParameters['timezone'], 'auto');
      },
    );

    test('owns one lazily-created client and closes it exactly once', () async {
      final client = _CountingClient();
      final service = serviceFor(clientFactory: () => client);

      await service.enrichState(
        state: _state(),
        memories: [_memory()],
        localeTag: 'en',
      );
      await service.enrichState(
        state: _state(),
        memories: [_memory()],
        localeTag: 'en',
      );
      service.dispose();
      service.dispose();

      expect(client.sendCalls, 1);
      expect(client.closeCalls, 1);
      await expectLater(
        service.enrichState(
          state: _state(),
          memories: [_memory()],
          localeTag: 'en',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test(
      'concurrent first requests create and reuse one owned client',
      () async {
        var created = 0;
        final client = _CountingClient();
        final service = serviceFor(
          clientFactory: () {
            created += 1;
            return client;
          },
        );

        await Future.wait([
          service.enrichState(
            state: _state(),
            memories: [_memory()],
            localeTag: 'en',
          ),
          service.enrichState(
            state: _state(),
            memories: [_memory()],
            localeTag: 'en',
          ),
        ]);

        expect(created, 1);
        expect(client.sendCalls, 1);
      },
    );

    test('does not close an externally injected client', () async {
      final client = _CountingClient();
      final service = serviceFor(client: client);
      await service.enrichState(
        state: _state(),
        memories: [_memory()],
        localeTag: 'en',
      );

      service.dispose();
      service.dispose();

      expect(client.closeCalls, 0);
    });

    test(
      'late response after dispose cannot publish an enrichment result',
      () async {
        final client = _DelayedClient();
        final service = serviceFor(clientFactory: () => client);
        final pending = service.enrichState(
          state: _state(),
          memories: [_memory()],
          localeTag: 'en',
        );
        await client.started.future;
        service.dispose();
        client.complete();

        await expectLater(pending, throwsA(isA<StateError>()));
        expect(client.closeCalls, 1);
      },
    );

    test('C F: missing destination and pre-2010 make no request', () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('oops', 500);
      });
      for (final old in [false, true]) {
        final service = serviceFor(
          client: client,
          resolveDestination: (_) async => old ? paris : null,
        );
        final result = await service.enrichState(
          state: _state(),
          memories: [_memory(date: old ? DateTime(2008, 6, 15) : null)],
          localeTag: 'en',
        );
        expect(result.steps, hasLength(1));
        expect(result.steps.single.stepMeta!.hasWeather, isFalse);
      }
      expect(requests, 0);
    });

    test(
      'D: three Paris memories share a dataset and disk cache survives service recreation',
      () async {
        var requests = 0;
        final client = MockClient((_) async {
          requests++;
          return http.Response(datasetBody(), 200);
        });
        final steps = [
          for (var i = 0; i < 3; i++)
            TravelBookEditorStepState.fromJson({
              ..._state().steps.single.toJson(),
              'memoryId': 'm$i',
            }),
        ];
        final memories = [for (var i = 0; i < 3; i++) _memory(id: 'm$i')];
        for (var i = 0; i < 2; i++) {
          final result = await serviceFor(client: client).enrichState(
            state: _state().copyWith(steps: steps),
            memories: memories,
            localeTag: 'en',
          );
          expect(
            result.steps.every((s) => s.stepMeta!.temperatureC == 18.4),
            isTrue,
          );
        }
        expect(requests, 1);
      },
    );

    test('canonical weather works without any memory coordinates', () async {
      final service = serviceFor(
        client: MockClient((_) async => http.Response(datasetBody(), 200)),
      );
      final result = await service.enrichState(
        state: _state(),
        memories: [_memory(lat: null, lon: null)],
        localeTag: 'tr',
      );
      expect(result.steps.single.stepMeta!.weatherLabel, 'Hafif yağmur');
    });

    test('malformed responses and offline failures remain optional', () async {
      for (final body in ['not json', '{}', '{"daily":{"time":[]}}']) {
        final result = await serviceFor(
          client: MockClient((_) async => http.Response(body, 200)),
        ).enrichState(state: _state(), memories: [_memory()], localeTag: 'en');
        expect(result.steps.single.stepMeta!.hasWeather, isFalse);
      }
      final result = await serviceFor(
        client: MockClient((_) async => throw const SocketException('offline')),
      ).enrichState(state: _state(), memories: [_memory()], localeTag: 'en');
      expect(result.steps.single.stepMeta!.hasWeather, isFalse);
    });

    test(
      'stale cache refresh uses generic dates and survives failure',
      () async {
        final urls = <Uri>[];
        final client = MockClient((request) async {
          urls.add(request.url);
          return http.Response(
            urls.length == 1 ? datasetBody() : 'offline',
            urls.length == 1 ? 200 : 503,
          );
        });
        await serviceFor(
          client: client,
        ).enrichState(state: _state(), memories: [_memory()], localeTag: 'en');
        final result = await serviceFor(
          client: client,
          now: () => DateTime(2026, 10, 2),
        ).enrichState(state: _state(), memories: [_memory()], localeTag: 'en');
        expect(result.steps.single.stepMeta!.temperatureC, 18.4);
        expect(urls.last.queryParameters['start_date'], '2010-01-01');
        expect(urls.last.queryParameters['end_date'], '2026-10-02');
        expect(urls, hasLength(2));
      },
    );

    test(
      'unique canonical destinations resolve before downloads, including aliases',
      () async {
        final resolved = <String>[];
        final urls = <Uri>[];
        final downloader = DestinationWeatherService(
          resolveDestination: (id) async {
            resolved.add(id);
            return id == 'rome'
                ? const GeoDestination(
                    stableId: 'rome',
                    countryIso2: 'IT',
                    name: 'Rome',
                    lat: 41.9,
                    lon: 12.5,
                    destinationKind: 1,
                    displayRank: 1,
                  )
                : paris;
          },
          client: () => MockClient((request) async {
            expect(resolved, hasLength(3));
            urls.add(request.url);
            return http.Response(datasetBody(), 200);
          }),
          now: () => DateTime(2026, 10, 1),
          cacheDirectory: () async => cache,
        );
        final datasets = await downloader.loadAll({
          'paris',
          'paris-old-id',
          'rome',
        });
        expect(urls, hasLength(2));
        expect(identical(datasets['paris'], datasets['paris-old-id']), isTrue);
      },
    );

    test(
      'calendar boundaries are selected locally with one generic request',
      () async {
        final dates = [
          DateTime(2024, 1, 1, 0, 1),
          DateTime(2024, 1, 1, 23, 59),
          DateTime(2024, 3, 31, 2, 30),
          DateTime(2024, 11, 3, 1, 30),
          DateTime.utc(2024, 6, 15, 12),
          DateTime(2024, 2, 29),
        ];
        final days = dates.map(weatherCalendarDay).toSet().toList()..sort();
        var requests = 0;
        final service = serviceFor(
          client: MockClient((_) async {
            requests++;
            return http.Response(
              jsonEncode({
                'daily': {
                  'time': days,
                  'weather_code': [for (final _ in days) 0],
                  'temperature_2m_mean': [
                    for (var i = 0; i < days.length; i++) i.toDouble(),
                  ],
                },
              }),
              200,
            );
          }),
        );
        for (final date in dates) {
          final result = await service.enrichState(
            state: _state(),
            memories: [_memory(date: date)],
            localeTag: 'en',
          );
          expect(
            result.steps.single.stepMeta!.temperatureC,
            days.indexOf(weatherCalendarDay(date)).toDouble(),
          );
        }
        expect(requests, 1);
      },
    );

    test('timeout remains optional and does not retry', () async {
      var requests = 0;
      final service = serviceFor(
        client: MockClient((_) {
          requests++;
          return Completer<http.Response>().future;
        }),
      );
      final result = await service.enrichState(
        state: _state(),
        memories: [_memory()],
        localeTag: 'en',
      );
      expect(result.steps.single.stepMeta!.hasWeather, isFalse);
      expect(requests, 1);
    });

    test('pre-2010 excludes even legacy cached weather', () async {
      final step = _state().steps.single.copyWith(
        stepMeta: const TravelBookStepMetaSnapshot(
          weatherCode: 61,
          temperatureC: 18.4,
          enrichmentStatus: TravelBookStepEnrichmentStatus.complete,
        ),
      );
      final result = await serviceFor().enrichState(
        state: _state().copyWith(steps: [step]),
        memories: [_memory(date: DateTime(2008, 6, 15))],
        localeTag: 'en',
      );
      expect(result.steps.single.stepMeta!.hasWeather, isFalse);
      expect(
        result.steps.single.stepMeta!.enrichmentStatus,
        TravelBookStepEnrichmentStatus.unavailable,
      );
    });

    test(
      'G: network boundary cannot accept private objects, coordinates or dates',
      () {
        final source = File(
          'lib/features/travel_book_v2/application/destination_weather_service.dart',
        ).readAsStringSync();
        expect(source, contains('load(String destinationId)'));
        for (final privateSource in [
          'SourceMemory',
          'poiLat',
          'poiLon',
          'Position',
          'EXIF',
          'location_service',
        ]) {
          expect(source, isNot(contains(privateSource)));
        }
        final enrichment = File(
          'lib/features/travel_book_v2/application/travel_book_step_enrichment_service.dart',
        ).readAsStringSync();
        expect(enrichment, isNot(contains('memory.poiLat')));
        expect(enrichment, isNot(contains('memory.poiLon')));
        expect(enrichment, isNot(contains('Uri.https')));
      },
    );
  });
}

TravelBookEditorState _state() {
  return const TravelBookEditorState(
    cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2024'),
    titlePage: TravelBookTitlePageConfig(title: 'Trip'),
    settings: TravelBookBookSettings(
      showWeather: true,
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
    ),
    steps: [
      TravelBookEditorStepState(
        memoryId: 'memory-1',
        title: 'Singapore',
        note: 'Departure day',
        dateLabel: 'Sep 9, 2024',
        allPhotoIds: ['p1'],
        pageGroups: [
          TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1']),
        ],
      ),
    ],
  );
}

SourceMemory _memory({
  String id = 'memory-1',
  double? lat = 48.85837,
  double? lon = 2.29448,
  DateTime? date,
}) {
  return SourceMemory(
    id: id,
    title: 'Singapore',
    note: 'Departure day',
    date: date ?? DateTime.utc(2024, 9, 9),
    poiName: 'Changi Airport',
    poiLat: lat,
    poiLon: lon,
    placeId: 'sg-place',
    placeName: 'Singapore',
    countryId: 'SG',
    countryName: 'Singapore',
  );
}

class _CountingClient extends http.BaseClient {
  int sendCalls = 0;
  int closeCalls = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    sendCalls += 1;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(datasetBody())),
      200,
    );
  }

  @override
  void close() {
    closeCalls += 1;
  }
}

class _DelayedClient extends http.BaseClient {
  final Completer<void> started = Completer<void>();
  final Completer<http.StreamedResponse> _response =
      Completer<http.StreamedResponse>();
  int closeCalls = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    started.complete();
    return _response.future;
  }

  void complete() {
    _response.complete(
      http.StreamedResponse(
        Stream<List<int>>.value(utf8.encode(datasetBody())),
        200,
      ),
    );
  }

  @override
  void close() {
    closeCalls += 1;
  }
}
