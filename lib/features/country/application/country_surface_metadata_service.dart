import 'dart:convert';

import 'package:flutter/services.dart';

import '../data/country_surface_metadata.dart';

class CountrySurfaceMetadataService {
  static const _assetPath = 'assets/country_surface_metadata.tsv';

  Map<int, CountrySurfaceMetadata>? _cachedByGeonameId;
  Future<Map<int, CountrySurfaceMetadata>>? _loadingFuture;

  Future<Map<int, CountrySurfaceMetadata>> loadAll() async {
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

  Future<CountrySurfaceMetadata?> getByGeonameId(int geonameId) async {
    final rows = await loadAll();
    return rows[geonameId];
  }

  static Map<int, CountrySurfaceMetadata> parseTsv(String raw) {
    final lines = const LineSplitter()
        .convert(raw)
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      return const <int, CountrySurfaceMetadata>{};
    }

    final rows = <int, CountrySurfaceMetadata>{};
    for (final line in lines.skip(1)) {
      final columns = line.split('\t');
      final metadata = CountrySurfaceMetadata.fromTsvColumns(columns);
      rows[metadata.geonameId] = metadata;
    }
    return rows;
  }

  Future<Map<int, CountrySurfaceMetadata>> _loadFromAsset() async {
    final raw = await rootBundle.loadString(_assetPath);
    final parsed = parseTsv(raw);
    _cachedByGeonameId = parsed;
    return parsed;
  }
}
