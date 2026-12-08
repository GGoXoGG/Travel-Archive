import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/database_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/geography/vnext/geo_entity_repository.dart';
import '../../../core/services/visited_geography_service.dart';

final atlasCountrySummaryServiceProvider = Provider<AtlasCountrySummaryService>(
  (ref) {
    return AtlasCountrySummaryService(
      ref.watch(databaseProvider),
      geoRepositoryLoader: () => ref.read(geoEntityRepositoryProvider.future),
    );
  },
);

class AtlasCountrySummary {
  final String countryId;
  final String countryName;
  final String status;
  final int memoryCount;
  final int locationCount;
  final int placeCount;
  final String? representativeTitle;
  final String? imageDataUrl;

  const AtlasCountrySummary({
    required this.countryId,
    required this.countryName,
    required this.status,
    required this.memoryCount,
    required this.locationCount,
    required this.placeCount,
    this.representativeTitle,
    this.imageDataUrl,
  });

  bool get hasMemories => memoryCount > 0;
}

class AtlasCountrySummaryService {
  static const int maxThumbnailBytes = 700 * 1024;

  final AppDatabase _db;
  final Future<GeoEntityRepository> Function()? _geoRepositoryLoader;

  const AtlasCountrySummaryService(
    this._db, {
    Future<GeoEntityRepository> Function()? geoRepositoryLoader,
  }) : _geoRepositoryLoader = geoRepositoryLoader;

  Future<AtlasCountrySummary?> fetchCountrySummary(String countryId) async {
    final normalizedCountryId = countryId.trim().toUpperCase();
    if (normalizedCountryId.isEmpty) return null;

    Country? country;
    VisitedGeographySnapshot? visits;
    final loader = _geoRepositoryLoader;
    if (loader != null) {
      try {
        final repository = await loader();
        country = await repository.country(normalizedCountryId);
        visits = await VisitedGeographyService(_db, repository).load();
      } catch (_) {
        // Restored user truth remains readable before a catalog is mounted.
      }
    }
    final summaryRow = await _db
        .customSelect(
          """
      SELECT COUNT(*) memory_count,
             COUNT(DISTINCT CASE WHEN destination_stable_id NOT LIKE 'country:%' THEN destination_stable_id END) location_count,
             COUNT(DISTINCT COALESCE(reference_poi_stable_id,user_poi_id)) place_count
      FROM memory_geo_links WHERE country_iso2=?
      """,
          variables: [Variable.withString(normalizedCountryId)],
        )
        .getSingle();

    final representative = await _fetchRepresentativeMemory(
      normalizedCountryId,
    );
    final imageDataUrl = await _thumbnailDataUrl(representative?.thumbnailPath);

    return AtlasCountrySummary(
      countryId: country?.id ?? normalizedCountryId,
      countryName: country?.name ?? normalizedCountryId,
      status:
          country?.status ?? await _fallbackCountryStatus(normalizedCountryId),
      memoryCount: summaryRow.read<int>('memory_count'),
      locationCount:
          visits?.destinationsInCountry(normalizedCountryId) ??
          summaryRow.read<int>('location_count'),
      placeCount:
          visits?.placesInCountry(normalizedCountryId) ??
          summaryRow.read<int>('place_count'),
      representativeTitle: representative?.displayTitle,
      imageDataUrl: imageDataUrl,
    );
  }

  Future<String> _fallbackCountryStatus(String countryId) async {
    final hasMemory = await _db
        .customSelect(
          'SELECT 1 FROM memory_geo_links WHERE country_iso2=? LIMIT 1',
          variables: [Variable.withString(countryId)],
        )
        .getSingleOrNull();
    if (hasMemory != null) return 'visited';
    // Country relations/visits are keyed by catalog stable ID, while this
    // offline fallback only has the ISO2 memory snapshot. Do not query stable
    // identity tables with ISO2. Once geo_core is mounted, repository.country()
    // above supplies the full visited/planned/wishlist projection.
    return 'default';
  }

  Future<_AtlasRepresentativeMemory?> _fetchRepresentativeMemory(
    String countryId,
  ) async {
    final row = await _db
        .customSelect(
          '''
      SELECT
        m.title AS memory_title,
        CASE WHEN g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
             THEN COALESCE(up.name,g.snapshot_name) END AS poi_name,
        ph.thumbnail_path AS thumbnail_path
      FROM memory_entries m
      INNER JOIN memory_geo_links g ON g.memory_id=m.id
      LEFT JOIN user_pois up ON up.id=g.user_poi_id
      LEFT JOIN photos ph ON ph.id = (
        SELECT ph2.id
        FROM photos ph2
        WHERE ph2.memory_entry_id = m.id
        ORDER BY
          CASE
            WHEN ph2.thumbnail_path IS NOT NULL
              AND TRIM(ph2.thumbnail_path) <> ''
            THEN 0
            ELSE 1
          END,
          ph2.created_at ASC,
          ph2.id ASC
        LIMIT 1
      )
      WHERE g.country_iso2 = ?
      ORDER BY
        CASE
          WHEN ph.thumbnail_path IS NOT NULL
            AND TRIM(ph.thumbnail_path) <> ''
          THEN 0
          ELSE 1
        END,
        m.entry_date_time DESC,
        m.id DESC
      LIMIT 1
      ''',
          variables: [Variable.withString(countryId)],
        )
        .getSingleOrNull();

    if (row == null) return null;

    return _AtlasRepresentativeMemory(
      memoryTitle: row.readNullable<String>('memory_title'),
      poiName: row.readNullable<String>('poi_name'),
      thumbnailPath: row.readNullable<String>('thumbnail_path'),
    );
  }

  Future<String?> _thumbnailDataUrl(String? thumbnailPath) async {
    final path = thumbnailPath?.trim();
    if (path == null || path.isEmpty) return null;

    final file = File(path);
    try {
      if (!await file.exists()) return null;
      final length = await file.length();
      if (length <= 0 || length > maxThumbnailBytes) return null;
      final bytes = await file.readAsBytes();
      return 'data:${_mimeType(path)};base64,${base64Encode(bytes)}';
    } catch (_) {
      return null;
    }
  }

  String _mimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

class _AtlasRepresentativeMemory {
  final String? memoryTitle;
  final String? poiName;
  final String? thumbnailPath;

  const _AtlasRepresentativeMemory({
    this.memoryTitle,
    this.poiName,
    this.thumbnailPath,
  });

  String? get displayTitle {
    final title = memoryTitle?.trim();
    if (title != null && title.isNotEmpty) return title;
    final poi = poiName?.trim();
    if (poi != null && poi.isNotEmpty) return poi;
    return null;
  }
}
