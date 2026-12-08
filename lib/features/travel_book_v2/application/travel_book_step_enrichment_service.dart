import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import '../../../core/geography/vnext/geo_models.dart';
import 'destination_weather_service.dart';

import 'package:http/http.dart' as http;

import '../domain/travel_book_editor_state.dart';
import 'travel_book_source_service.dart';

class TravelBookStepEnrichmentService {
  final http.Client? client;
  final http.Client Function()? clientFactory;

  final Future<GeoDestination?> Function(String)? resolveDestination;
  final DateTime Function() now;
  final Future<Directory> Function() cacheDirectory;

  const TravelBookStepEnrichmentService({
    this.client,
    this.clientFactory,
    this.resolveDestination,
    this.now = DateTime.now,
    this.cacheDirectory = getTemporaryDirectory,
  });

  DestinationWeatherService get _weather =>
      _state.weather ??= DestinationWeatherService(
        resolveDestination: resolveDestination ?? (_) async => null,
        client: () => _httpClient,
        now: now,
        cacheDirectory: cacheDirectory,
      );

  static final Expando<_EnrichmentClientState> _states =
      Expando<_EnrichmentClientState>();

  _EnrichmentClientState get _state =>
      _states[this] ??= _EnrichmentClientState();

  Future<TravelBookEditorState> enrichState({
    required TravelBookEditorState state,
    required List<SourceMemory> memories,
    required String localeTag,
  }) async {
    _ensureActive();
    if (!state.settings.showWeather) return state;
    final memoryById = {for (final memory in memories) memory.id: memory};
    // Resolve the unique destination set before fetching; sequential downloads
    // bound concurrency and also avoid repeated failed requests within a book.
    final ids = <String>{
      for (final step in state.steps)
        if (step.included && !_canUseCache(step.stepMeta))
          if (memoryById[step.memoryId] case final memory?)
            if (memory.date.year >= 2010 && memory.placeId != null)
              memory.placeId!,
    };
    final datasets = await _weather.loadAll(ids);
    _ensureActive();
    final nextSteps = <TravelBookEditorStepState>[];
    for (final step in state.steps) {
      final memory = memoryById[step.memoryId];
      if (!step.included || memory == null) {
        nextSteps.add(step);
        continue;
      }
      nextSteps.add(
        await enrichStep(
          step: step,
          memory: memory,
          localeTag: localeTag,
          datasets: datasets,
        ),
      );
    }
    return state.copyWith(version: 3, steps: nextSteps);
  }

  Future<TravelBookEditorStepState> enrichStep({
    required TravelBookEditorStepState step,
    required SourceMemory memory,
    required String localeTag,
    Map<String, DestinationWeatherDataset?>? datasets,
  }) async {
    _ensureActive();
    final cached = step.stepMeta;
    if (memory.date.year < 2010) {
      return step.copyWith(
        stepMeta: TravelBookStepMetaSnapshot(
          altitudeM: cached?.altitudeM,
          enrichmentStatus: TravelBookStepEnrichmentStatus.unavailable,
        ),
      );
    }
    if (_canUseCache(cached)) return step;
    final destinationId = memory.placeId;
    final dataset = destinationId == null || memory.date.year < 2010
        ? null
        : datasets != null
        ? datasets[destinationId]
        : await _weather.load(destinationId);
    final day = dataset?.on(memory.date);
    final weather = day == null
        ? null
        : _WeatherSnapshot(
            weatherCode: day.code,
            weatherLabel: _weatherLabel(day.code, localeTag),
            temperatureC: day.temperature,
          );

    _ensureActive();

    final next = TravelBookStepMetaSnapshot(
      weatherCode: weather?.weatherCode ?? cached?.weatherCode,
      weatherLabel: weather?.weatherLabel ?? cached?.weatherLabel,
      temperatureC: weather?.temperatureC ?? cached?.temperatureC,
      // Keep legacy cached altitude in state for backward compatibility, but
      // do not fetch or surface altitude in new Travel Book UI/PDF specs.
      altitudeM: cached?.altitudeM,
      enrichmentStatus: _resolveStatus(
        hasWeather:
            (weather?.hasData ?? false) || (cached?.hasWeather ?? false),
        hasDataset: dataset != null,
      ),
      enrichedAt: DateTime.now().toUtc(),
    );

    return step.copyWith(stepMeta: next);
  }

  TravelBookStepEnrichmentStatus _resolveStatus({
    required bool hasWeather,
    required bool hasDataset,
  }) {
    if (!hasDataset) return TravelBookStepEnrichmentStatus.unavailable;
    if (hasWeather) return TravelBookStepEnrichmentStatus.complete;
    return TravelBookStepEnrichmentStatus.failed;
  }

  bool _canUseCache(TravelBookStepMetaSnapshot? cached) =>
      cached != null &&
      cached.hasAnyData &&
      (cached.enrichmentStatus == TravelBookStepEnrichmentStatus.complete ||
          cached.enrichmentStatus == TravelBookStepEnrichmentStatus.partial ||
          cached.enrichmentStatus ==
              TravelBookStepEnrichmentStatus.unavailable);

  String? _weatherLabel(int? weatherCode, String localeTag) {
    if (weatherCode == null) return null;
    final normalizedLocale = localeTag.trim().toLowerCase();
    final labels = normalizedLocale.startsWith('tr')
        ? _weatherLabelsTr
        : _weatherLabelsEn;
    return labels[weatherCode] ?? _weatherLabelsEn[weatherCode];
  }

  http.Client get _httpClient {
    _ensureActive();
    return client ??
        (_state.ownedClient ??= (clientFactory?.call() ?? http.Client()));
  }

  void dispose() {
    final state = _state;
    if (state.disposed) return;
    state.disposed = true;
    state.ownedClient?.close();
    state.ownedClient = null;
  }

  void _ensureActive() {
    if (_state.disposed) {
      throw StateError('TravelBookStepEnrichmentService is disposed.');
    }
  }
}

class _EnrichmentClientState {
  DestinationWeatherService? weather;
  http.Client? ownedClient;
  bool disposed = false;
}

class _WeatherSnapshot {
  final int? weatherCode;
  final String? weatherLabel;
  final double? temperatureC;

  const _WeatherSnapshot({
    required this.weatherCode,
    required this.weatherLabel,
    required this.temperatureC,
  });

  bool get hasData =>
      weatherCode != null ||
      (weatherLabel != null && weatherLabel!.trim().isNotEmpty) ||
      temperatureC != null;
}

const _weatherLabelsEn = <int, String>{
  0: 'Clear sky',
  1: 'Mainly clear',
  2: 'Partly cloudy',
  3: 'Overcast',
  45: 'Fog',
  48: 'Depositing rime fog',
  51: 'Light drizzle',
  53: 'Drizzle',
  55: 'Dense drizzle',
  56: 'Light freezing drizzle',
  57: 'Freezing drizzle',
  61: 'Slight rain',
  63: 'Rain',
  65: 'Heavy rain',
  66: 'Light freezing rain',
  67: 'Freezing rain',
  71: 'Slight snow',
  73: 'Snow',
  75: 'Heavy snow',
  77: 'Snow grains',
  80: 'Rain showers',
  81: 'Heavy rain showers',
  82: 'Violent rain showers',
  85: 'Snow showers',
  86: 'Heavy snow showers',
  95: 'Thunderstorm',
  96: 'Thunderstorm with hail',
  99: 'Strong hailstorm',
};

const _weatherLabelsTr = <int, String>{
  0: 'Açık',
  1: 'Çoğunlukla açık',
  2: 'Parçalı bulutlu',
  3: 'Kapalı',
  45: 'Sis',
  48: 'Kırağı sisi',
  51: 'Hafif çiseleme',
  53: 'Çiseleme',
  55: 'Yoğun çiseleme',
  56: 'Hafif donan çiseleme',
  57: 'Donan çiseleme',
  61: 'Hafif yağmur',
  63: 'Yağmur',
  65: 'Kuvvetli yağmur',
  66: 'Hafif donan yağmur',
  67: 'Donan yağmur',
  71: 'Hafif kar',
  73: 'Kar',
  75: 'Yoğun kar',
  77: 'Kar taneleri',
  80: 'Sağanak yağmur',
  81: 'Kuvvetli sağanak',
  82: 'Şiddetli sağanak',
  85: 'Kar sağanağı',
  86: 'Yoğun kar sağanağı',
  95: 'Fırtına',
  96: 'Dolu eşliğinde fırtına',
  99: 'Şiddetli dolu fırtınası',
};
