import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../../core/geography/vnext/geo_models.dart';

/// The network boundary accepts only destination IDs. Coordinates are loaded
/// from the immutable public catalog; callers cannot supply coordinates/dates.
class DestinationWeatherService {
  DestinationWeatherService({
    required this.resolveDestination,
    required this.client,
    this.now = DateTime.now,
    this.cacheDirectory = getTemporaryDirectory,
  });

  final Future<GeoDestination?> Function(String) resolveDestination;
  final http.Client Function() client;
  final DateTime Function() now;
  final Future<Directory> Function() cacheDirectory;
  final _datasets = <String, DestinationWeatherDataset>{};
  final _pending = <String, Future<DestinationWeatherDataset?>>{};
  static const startDate = '2010-01-01';

  Future<Map<String, DestinationWeatherDataset?>> loadAll(
    Set<String> ids,
  ) async {
    final resolved = <String, GeoDestination>{};
    for (final id in ids) {
      final destination = await _resolve(id);
      if (destination != null) resolved[id] = destination;
    }
    final byCanonicalId = <String, DestinationWeatherDataset?>{};
    for (final destination in resolved.values) {
      if (!byCanonicalId.containsKey(destination.stableId)) {
        byCanonicalId[destination.stableId] = await _loadResolved(destination);
      }
    }
    return {for (final id in ids) id: byCanonicalId[resolved[id]?.stableId]};
  }

  Future<GeoDestination?> _resolve(String id) async {
    try {
      if (id.trim().isEmpty) return null;
      final destination = await resolveDestination(id);
      if (destination == null ||
          destination.stableId.isEmpty ||
          !destination.lat.isFinite ||
          !destination.lon.isFinite ||
          destination.lat.abs() > 90 ||
          destination.lon.abs() > 180) {
        return null;
      }
      return destination;
    } catch (_) {
      return null;
    }
  }

  Future<DestinationWeatherDataset?> load(String destinationId) async {
    final destination = await _resolve(destinationId);
    return destination == null ? null : _loadResolved(destination);
  }

  Future<DestinationWeatherDataset?> _loadResolved(
    GeoDestination destination,
  ) async {
    final end = weatherCalendarDay(now());
    final key =
        '${destination.stableId}|${destination.lat}|${destination.lon}|$startDate';
    final pending = _pending[key];
    if (pending != null) return await pending;
    final operation = _load(destination, key, end);
    _pending[key] = operation;
    try {
      return await operation;
    } finally {
      _pending.remove(key);
    }
  }

  Future<DestinationWeatherDataset?> _load(
    GeoDestination destination,
    String key,
    String end,
  ) async {
    File? file;
    var cached = _datasets[key];
    try {
      final directory = await cacheDirectory();
      file = File(
        '${directory.path}/destination_weather_v1/${sha256.convert(utf8.encode(key))}.json',
      );
      if (cached == null && await file.exists()) {
        final json =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        cached = DestinationWeatherDataset.parse(
          json['daily'],
          json['end'] as String,
        );
      }
    } catch (_) {
      // Corrupt/unavailable disk cache must not block enrichment.
    }
    if (cached != null && cached.requestedEnd.compareTo(end) >= 0) {
      _datasets[key] = cached;
      return cached;
    }
    try {
      final uri = Uri.https('archive-api.open-meteo.com', '/v1/archive', {
        'latitude': destination.lat.toStringAsFixed(4),
        'longitude': destination.lon.toStringAsFixed(4),
        'start_date': startDate,
        'end_date': end,
        'daily': 'temperature_2m_mean,weather_code',
        'timezone': 'auto',
      });
      final response = await client()
          .get(uri, headers: const {'User-Agent': 'TravelArchive/1.0'})
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return cached;
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final dataset = DestinationWeatherDataset.parse(payload['daily'], end);
      _datasets[key] = dataset;
      try {
        if (file != null) {
          await file.parent.create(recursive: true);
          final temporary = File('${file.path}.tmp');
          await temporary.writeAsString(
            jsonEncode({'end': end, 'daily': dataset.toJson()}),
            flush: true,
          );
          await temporary.rename(file.path);
        }
      } catch (_) {
        // The in-memory result remains usable if disk persistence fails.
      }
      return dataset;
    } catch (_) {
      return cached;
    }
  }
}

String weatherCalendarDay(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

class DestinationWeatherDataset {
  DestinationWeatherDataset._(this.requestedEnd, this._days);
  final String requestedEnd;
  final Map<String, ({int? code, double? temperature})> _days;

  /// Local-only lookup, deliberately separate from the downloader API.
  ({int? code, double? temperature})? on(DateTime date) =>
      date.year < 2010 ? null : _days[weatherCalendarDay(date)];

  static DestinationWeatherDataset parse(dynamic value, String end) {
    final daily = value as Map<String, dynamic>;
    final times = daily['time'] as List;
    final codes = daily['weather_code'] as List;
    final temperatures = daily['temperature_2m_mean'] as List;
    if (times.isEmpty ||
        times.length != codes.length ||
        times.length != temperatures.length) {
      throw const FormatException('Invalid daily weather arrays');
    }
    final days = <String, ({int? code, double? temperature})>{};
    String? previous;
    for (var i = 0; i < times.length; i++) {
      final day = times[i] as String;
      final parsed = DateTime.tryParse(day);
      if (parsed == null ||
          weatherCalendarDay(parsed) != day ||
          day.compareTo(DestinationWeatherService.startDate) < 0 ||
          day.compareTo(end) > 0 ||
          (previous != null && day.compareTo(previous) <= 0)) {
        throw const FormatException('Invalid weather date');
      }
      final code = codes[i] as int?;
      final temperature = (temperatures[i] as num?)?.toDouble();
      if (temperature != null && !temperature.isFinite) {
        throw const FormatException('Invalid temperature');
      }
      days[day] = (code: code, temperature: temperature);
      previous = day;
    }
    return DestinationWeatherDataset._(end, days);
  }

  Map<String, dynamic> toJson() => {
    'time': _days.keys.toList(),
    'weather_code': _days.values.map((day) => day.code).toList(),
    'temperature_2m_mean': _days.values.map((day) => day.temperature).toList(),
  };
}
