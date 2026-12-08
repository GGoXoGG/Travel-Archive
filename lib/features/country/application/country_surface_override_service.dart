import 'dart:convert';

import 'package:flutter/services.dart';

import '../data/country_surface_override.dart';

class CountrySurfaceOverrideService {
  static const _assetPath = 'assets/country_surface_overrides.tsv';

  Map<int, CountrySurfaceOverride>? _cachedByGeonameId;
  Future<Map<int, CountrySurfaceOverride>>? _loadingFuture;

  Future<Map<int, CountrySurfaceOverride>> loadAll() async {
    final cached = _cachedByGeonameId;
    if (cached != null) {
      return cached;
    }

    final pending = _loadingFuture;
    if (pending != null) {
      return pending;
    }

    final future = _loadFromAsset();
    _loadingFuture = future;
    try {
      return await future;
    } finally {
      _loadingFuture = null;
    }
  }

  static Map<int, CountrySurfaceOverride> parseTsv(String raw) {
    final lines = const LineSplitter()
        .convert(raw)
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      return const <int, CountrySurfaceOverride>{};
    }

    final rows = <int, CountrySurfaceOverride>{};
    for (final line in lines.skip(1)) {
      final columns = line.split('\t');
      final override = CountrySurfaceOverride.fromTsvColumns(columns);
      rows[override.geonameId] = override;
    }
    return rows;
  }

  Future<Map<int, CountrySurfaceOverride>> _loadFromAsset() async {
    final raw = await rootBundle.loadString(_assetPath);
    final parsed = parseTsv(raw);
    _cachedByGeonameId = parsed;
    return parsed;
  }
}
