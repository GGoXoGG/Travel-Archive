import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:slugify/slugify.dart';

import 'search_normalizer.dart';

/// Generates deterministic, stable POI identifiers for ref.db.
///
/// Priority chain (most stable → least stable):
///   1. `wd:Q12345`   — Wikidata QID (never changes)
///   2. `otm:N12345`  — OpenTripMap XID (rarely changes)
///   3. `osm:node123` — OpenStreetMap type+id (rarely changes)
///   4. `hash:abc...`  — 5-component hash (coordinate+name based fallback)
class StablePoiId {
  StablePoiId._();

  /// Generate a stable POI ID from available identity signals.
  static String generate({
    String? wikidataId,
    String? otmXid,
    String? osmType,
    int? osmId,
    required String name,
    required String mappedType,
    required double lat,
    required double lon,
    required String travelPlaceId,
  }) {
    // 1. Wikidata QID — most stable global identifier
    final trimmedWd = wikidataId?.trim();
    if (trimmedWd != null && trimmedWd.isNotEmpty) {
      return 'wd:$trimmedWd';
    }

    // 2. OTM XID — OSM-based, very stable
    final trimmedXid = otmXid?.trim();
    if (trimmedXid != null && trimmedXid.isNotEmpty) {
      return 'otm:$trimmedXid';
    }

    // 3. OSM type + id — from Overpass
    final trimmedOsmType = osmType?.trim().toLowerCase();
    if (trimmedOsmType != null &&
        trimmedOsmType.isNotEmpty &&
        osmId != null &&
        osmId > 0) {
      return 'osm:$trimmedOsmType$osmId';
    }

    // 4. Hash fallback — 5 components for stability
    return _hashFallback(
      name: name,
      mappedType: mappedType,
      lat: lat,
      lon: lon,
      travelPlaceId: travelPlaceId,
    );
  }

  /// Determine the identity type from available signals.
  static String identityType({
    String? wikidataId,
    String? otmXid,
    String? osmType,
    int? osmId,
  }) {
    if (wikidataId != null && wikidataId.trim().isNotEmpty) return 'wikidata';
    if (otmXid != null && otmXid.trim().isNotEmpty) return 'otm';
    if (osmType != null &&
        osmType.trim().isNotEmpty &&
        osmId != null &&
        osmId > 0) {
      return 'osm';
    }
    return 'hash';
  }

  /// Generate a legacy ID matching [IdGenerator.poiId] format.
  ///
  /// Used for merge-on-match reconciliation with existing user.db data.
  static String legacyId(
    String destinationId,
    String poiName,
    double lat,
    double lon,
  ) {
    final slug = slugify(poiName, delimiter: '-');
    final latR = lat.toStringAsFixed(4);
    final lonR = lon.toStringAsFixed(4);
    return '$destinationId:$slug:$latR:$lonR';
  }

  /// Try to extract OSM type and id from an OTM XID.
  ///
  /// OTM XIDs like "N12345", "W67890", "R111" map to
  /// node/way/relation respectively.
  static ({String? type, int? id}) parseOtmXid(String? xid) {
    final trimmed = xid?.trim();
    if (trimmed == null || trimmed.length < 2) {
      return (type: null, id: null);
    }
    final prefix = trimmed[0].toUpperCase();
    final numPart = trimmed.substring(1);
    final parsed = int.tryParse(numPart);
    if (parsed == null || parsed <= 0) return (type: null, id: null);

    switch (prefix) {
      case 'N':
        return (type: 'node', id: parsed);
      case 'W':
        return (type: 'way', id: parsed);
      case 'R':
        return (type: 'relation', id: parsed);
      default:
        return (type: null, id: null);
    }
  }

  static String _hashFallback({
    required String name,
    required String mappedType,
    required double lat,
    required double lon,
    required String travelPlaceId,
  }) {
    final normalizedName = SearchNormalizer.normalize(name);
    final latBucket = lat.toStringAsFixed(4);
    final lonBucket = lon.toStringAsFixed(4);
    final input =
        '$normalizedName:$mappedType:$latBucket:$lonBucket:$travelPlaceId';
    final digest = sha256.convert(utf8.encode(input)).toString();
    return 'hash:${digest.substring(0, 16)}';
  }
}
