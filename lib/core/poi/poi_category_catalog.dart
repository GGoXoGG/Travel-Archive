import 'package:flutter/material.dart';

/// The single product-owned POI taxonomy used by GeoDB, user-created places,
/// filters, labels, icons and map presentation.
abstract final class PoiCategoryCatalog {
  static const historicSite = 'historic_site';
  static const archaeologicalSite = 'archaeological_site';
  static const monument = 'monument';
  static const castle = 'castle';
  static const heritageSite = 'heritage_site';
  static const museum = 'museum';
  static const artsCulture = 'arts_culture';
  static const theatre = 'theatre';
  static const religious = 'religious';
  static const naturalSite = 'natural_site';
  static const park = 'park';
  static const viewpoint = 'viewpoint';
  static const publicSquare = 'public_square';
  static const market = 'market';
  static const food = 'food';
  static const activity = 'activity';
  static const landmark = 'landmark';
  static const other = 'other';

  /// Deliberate picker/filter order. This is also the complete category set.
  static const orderedKeys = <String>[
    historicSite,
    archaeologicalSite,
    monument,
    castle,
    heritageSite,
    museum,
    artsCulture,
    theatre,
    religious,
    naturalSite,
    park,
    viewpoint,
    publicSquare,
    landmark,
    market,
    food,
    activity,
    other,
  ];

  static const keySet = <String>{...orderedKeys};

  static const _legacyAliases = <String, String>{
    '': other,
    'general': other,
    'archaeological': archaeologicalSite,
    'nature': naturalSite,
    'square': publicSquare,
    'world_heritage': heritageSite,
    'art_gallery': artsCulture,
    'stadium': activity,
  };

  /// Accepts old/imported/source keys at boundaries while keeping persisted
  /// application values inside the final taxonomy.
  static String canonicalize(String value) {
    final key = value.trim().toLowerCase().replaceAll('-', '_');
    return _legacyAliases[key] ?? (keySet.contains(key) ? key : other);
  }

  /// SQLite equivalent of [canonicalize] for trusted, app-owned SQL column
  /// expressions. Keeping aggregation and filtering on this shared mapping
  /// prevents multiple raw legacy keys from rendering as duplicate "Other"
  /// categories.
  static String canonicalSqlExpression(String rawExpression) {
    final normalized =
        "LOWER(REPLACE(TRIM(COALESCE($rawExpression, '')), '-', '_'))";
    final cases = <String, String>{
      for (final key in orderedKeys) key: key,
      ..._legacyAliases,
    };
    final clauses = cases.entries
        .map((entry) => "WHEN '${entry.key}' THEN '${entry.value}'")
        .join(' ');
    return "CASE $normalized $clauses ELSE '$other' END";
  }

  /// Returns only the categories present in [values], ordered by descending
  /// POI count. Legacy, blank and unknown source values are counted under the
  /// same canonical category that the UI uses when filtering them.
  static List<String> presentKeysByCount(
    Iterable<String> values, {
    String Function(String type)? labelFor,
  }) {
    final counts = <String, int>{};
    for (final value in values) {
      final key = canonicalize(value);
      counts.update(key, (count) => count + 1, ifAbsent: () => 1);
    }

    return counts.keys.toList()..sort((left, right) {
      final countComparison = counts[right]!.compareTo(counts[left]!);
      if (countComparison != 0) return countComparison;

      final labelComparison = (labelFor?.call(left) ?? left).compareTo(
        labelFor?.call(right) ?? right,
      );
      if (labelComparison != 0) return labelComparison;

      // A final canonical-key comparison keeps the order stable even when
      // two localized labels happen to be identical.
      return left.compareTo(right);
    });
  }

  /// Whether a possibly legacy/raw value belongs to [category].
  static bool matches(String value, String category) =>
      canonicalize(value) == canonicalize(category);

  static IconData iconFor(String value, {bool outlined = false}) {
    final key = canonicalize(value);
    return switch (key) {
      historicSite =>
        outlined ? Icons.foundation_outlined : Icons.foundation_rounded,
      archaeologicalSite =>
        outlined ? Icons.architecture_outlined : Icons.architecture_rounded,
      monument =>
        outlined
            ? Icons.account_balance_outlined
            : Icons.account_balance_rounded,
      castle => outlined ? Icons.castle_outlined : Icons.castle_rounded,
      heritageSite =>
        outlined
            ? Icons.workspace_premium_outlined
            : Icons.workspace_premium_rounded,
      museum => outlined ? Icons.museum_outlined : Icons.museum_rounded,
      artsCulture => outlined ? Icons.palette_outlined : Icons.palette_rounded,
      theatre =>
        outlined ? Icons.theater_comedy_outlined : Icons.theater_comedy_rounded,
      religious =>
        outlined
            ? Icons.temple_buddhist_outlined
            : Icons.temple_buddhist_rounded,
      naturalSite =>
        outlined ? Icons.landscape_outlined : Icons.landscape_rounded,
      park => outlined ? Icons.park_outlined : Icons.park_rounded,
      viewpoint =>
        outlined ? Icons.visibility_outlined : Icons.visibility_rounded,
      publicSquare =>
        outlined ? Icons.grid_view_outlined : Icons.grid_view_rounded,
      landmark =>
        outlined ? Icons.location_city_outlined : Icons.location_city_rounded,
      market => outlined ? Icons.storefront_outlined : Icons.storefront_rounded,
      food => outlined ? Icons.restaurant_outlined : Icons.restaurant_rounded,
      activity =>
        outlined ? Icons.attractions_outlined : Icons.attractions_rounded,
      other => outlined ? Icons.place_outlined : Icons.place_rounded,
      _ => outlined ? Icons.place_outlined : Icons.place_rounded,
    };
  }
}
