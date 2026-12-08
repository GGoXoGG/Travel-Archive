import 'dart:convert';

import 'package:flutter/services.dart';

import '../data/admin1_label.dart';

class Admin1LabelService {
  static const _assetPath = 'assets/country_admin1_labels.tsv';

  Map<String, Admin1Label>? _cachedByKey;
  Future<Map<String, Admin1Label>>? _loadingFuture;

  Future<Map<String, Admin1Label>> loadAll() async {
    final cached = _cachedByKey;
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

  Future<Admin1Label?> getByCountryAndCode(
    String countryCode,
    String admin1Code,
  ) async {
    final rows = await loadAll();
    return rows[_key(countryCode, admin1Code)];
  }

  static Map<String, Admin1Label> parseTsv(String raw) {
    final lines = const LineSplitter()
        .convert(raw)
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      return const <String, Admin1Label>{};
    }

    final rows = <String, Admin1Label>{};
    for (final line in lines.skip(1)) {
      final columns = line.split('\t');
      final label = Admin1Label.fromTsvColumns(columns);
      rows[_key(label.countryCode, label.admin1Code)] = label;
    }
    return rows;
  }

  static String keyFor(String countryCode, String admin1Code) {
    return _key(countryCode, admin1Code);
  }

  static String _key(String countryCode, String admin1Code) {
    return '${countryCode.trim().toUpperCase()}:${admin1Code.trim()}';
  }

  Future<Map<String, Admin1Label>> _loadFromAsset() async {
    final raw = await rootBundle.loadString(_assetPath);
    final parsed = parseTsv(raw);
    _cachedByKey = parsed;
    return parsed;
  }
}
