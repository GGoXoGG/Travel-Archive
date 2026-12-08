import 'dart:convert';

import 'package:flutter/services.dart';

import '../data/destination_cluster.dart';

class DestinationClusterService {
  static const _assetPath = 'assets/destination_clusters.tsv';

  List<DestinationCluster>? _cached;
  Future<List<DestinationCluster>>? _loadingFuture;

  Future<List<DestinationCluster>> loadAll() async {
    final cached = _cached;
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

  Future<List<DestinationCluster>> clustersForCountry(
    String countryCode,
  ) async {
    final normalizedCountryCode = countryCode.trim().toUpperCase();
    final clusters = await loadAll();
    return clusters
        .where((cluster) => cluster.countryCode == normalizedCountryCode)
        .toList(growable: false)
      ..sort((left, right) => right.priority.compareTo(left.priority));
  }

  static List<DestinationCluster> parseTsv(String raw) {
    final lines = const LineSplitter()
        .convert(raw)
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      return const <DestinationCluster>[];
    }

    return lines
        .skip(1)
        .map((line) => DestinationCluster.fromTsvColumns(line.split('\t')))
        .toList(growable: false);
  }

  Future<List<DestinationCluster>> _loadFromAsset() async {
    final raw = await rootBundle.loadString(_assetPath);
    final parsed = parseTsv(raw);
    _cached = parsed;
    return parsed;
  }
}
