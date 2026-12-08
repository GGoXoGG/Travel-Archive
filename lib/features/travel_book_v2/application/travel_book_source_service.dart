import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/trip_dao.dart';
import '../../../core/geography/vnext/geo_entity_repository.dart';
import '../../../core/geography/vnext/geo_models.dart';
import '../domain/travel_book_country_localization.dart';
import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_source_spec.dart';

/// Resolves real Memory rows into a Travel Book source.
///
/// Trip, date-range, place and explicit-selection sources all converge here.
/// Non-Trip sources never create hidden Trip rows; their durable provenance is
/// stored as [TravelBookSourceSpec] in the project snapshot.
class TravelBookSourceService {
  static const int _sqliteVariableChunkSize = 500;
  final AppDatabase _db;
  final TripDao _tripDao;
  final Future<GeoEntityRepository> Function() _geoRepositoryLoader;

  const TravelBookSourceService(
    this._db,
    this._tripDao, {
    required Future<GeoEntityRepository> Function() geoRepositoryLoader,
  }) : _geoRepositoryLoader = geoRepositoryLoader;

  /// Public bundled destination data only; never project user POI coordinates.
  Future<GeoDestination?> resolveWeatherDestination(String id) async =>
      (await _geoRepositoryLoader()).immutableDestination(id);

  Future<TripSummary?> loadTripSummary(String tripId) =>
      _tripDao.watchTripSummary(tripId).first;

  Future<List<TripSummary>> loadTripChoices() =>
      _tripDao.watchTripSummaries().first;

  Future<List<SourceMemory>> loadAllMemories({String localeTag = 'en'}) async {
    final ids =
        await (_db.select(_db.memoryEntries)
              ..orderBy([(table) => OrderingTerm.asc(table.entryDateTime)]))
            .map((row) => row.id)
            .get();
    if (ids.isEmpty) return const <SourceMemory>[];
    return _loadMemoriesForSpec(
      TravelBookSourceSpec.selectedMemories(
        memoryIds: ids.toSet(),
        title: _allMemoriesLabel(localeTag),
      ),
      localeTag: localeTag,
    );
  }

  Future<TravelBookDateBounds?> loadDateBounds() async {
    final row = await _db
        .customSelect(
          '''SELECT MIN(entry_date_time) AS min_date,
                MAX(entry_date_time) AS max_date
         FROM memory_entries''',
          readsFrom: {_db.memoryEntries},
        )
        .getSingle();
    final minValue = row.readNullable<int>('min_date');
    final maxValue = row.readNullable<int>('max_date');
    if (minValue == null || maxValue == null) return null;
    return TravelBookDateBounds(
      first: DateTime.fromMillisecondsSinceEpoch(minValue),
      last: DateTime.fromMillisecondsSinceEpoch(maxValue),
    );
  }

  Future<List<TravelBookPlaceSourceOption>> loadPlaceSourceOptions({
    String localeTag = 'en',
  }) async {
    final memories = await loadAllMemories(localeTag: localeTag);
    final countries = <String, _MutablePlaceSourceOption>{};
    final places = <String, _MutablePlaceSourceOption>{};
    for (final memory in memories) {
      final countryId = memory.countryId?.trim();
      final countryName = memory.countryName?.trim();
      if (countryId != null && countryId.isNotEmpty) {
        countries
            .putIfAbsent(
              countryId,
              () => _MutablePlaceSourceOption(
                title: countryName?.isNotEmpty == true
                    ? countryName!
                    : countryId,
                countryId: countryId,
              ),
            )
            .memoryCount++;
      }
      final placeId = memory.placeId?.trim();
      final placeName = memory.placeName?.trim();
      if (placeId != null && placeId.isNotEmpty) {
        places
            .putIfAbsent(
              placeId,
              () => _MutablePlaceSourceOption(
                title: placeName?.isNotEmpty == true ? placeName! : placeId,
                countryId: countryId,
                placeId: placeId,
              ),
            )
            .memoryCount++;
      }
    }
    final result = <TravelBookPlaceSourceOption>[
      ...countries.values.map((value) => value.freeze(isCountry: true)),
      ...places.values.map((value) => value.freeze(isCountry: false)),
    ];
    result.sort((a, b) {
      if (a.isCountry != b.isCountry) return a.isCountry ? -1 : 1;
      final byCount = b.memoryCount.compareTo(a.memoryCount);
      if (byCount != 0) return byCount;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return result;
  }

  Future<ResolvedTravelBookSource> resolveSource(
    TravelBookSourceSpec sourceSpec, {
    Set<String>? selectedMemoryIds,
    String localeTag = 'en',
  }) async {
    final spec = sourceSpec.normalized();
    final locale = _normalizeLocale(localeTag);
    final trip = spec.kind == TravelBookSourceKind.trip
        ? await loadTripSummary(spec.tripId!)
        : null;
    if (spec.kind == TravelBookSourceKind.trip && trip == null) {
      throw StateError('Trip not found: ${spec.tripId}');
    }

    var memories = await _loadMemoriesForSpec(spec, localeTag: locale);
    if (selectedMemoryIds != null) {
      final selected = selectedMemoryIds
          .map((id) => id.trim())
          .where((id) => id.isNotEmpty)
          .toSet();
      final missingIds = selected.difference(
        memories.map((memory) => memory.id).toSet(),
      );
      if (missingIds.isNotEmpty) {
        final additions = await _loadMemoriesForSpec(
          TravelBookSourceSpec.selectedMemories(
            memoryIds: missingIds,
            title: spec.title,
          ),
          localeTag: locale,
        );
        memories = [...memories, ...additions];
      }
      memories = memories
          .where((memory) => selected.contains(memory.id))
          .toList(growable: false);
    }

    final photosByMemory = await loadPhotosForMemoryIds(
      memories.map((memory) => memory.id),
    );
    final summary = _buildSummary(
      spec: spec,
      trip: trip,
      memories: memories,
      photosByMemory: photosByMemory,
      localeTag: locale,
    );

    return ResolvedTravelBookSource(
      spec: spec,
      summary: summary,
      memories: memories,
      photosByMemory: photosByMemory,
    );
  }

  /// Backward-compatible Trip query.
  Future<List<SourceMemory>> loadMemories(
    String tripId, {
    String localeTag = 'en',
  }) => _loadMemoriesForSpec(
    TravelBookSourceSpec.trip(tripId: tripId),
    localeTag: localeTag,
  );

  Future<List<SourceMemory>> loadSelectedMemories(
    String tripId,
    Set<String> selectedIds, {
    String localeTag = 'en',
  }) async {
    final all = await loadMemories(tripId, localeTag: localeTag);
    if (selectedIds.isEmpty) return all;
    return all
        .where((memory) => selectedIds.contains(memory.id))
        .toList(growable: false);
  }

  Future<List<SourceMemory>> _loadMemoriesForSpec(
    TravelBookSourceSpec rawSpec, {
    required String localeTag,
  }) async {
    final spec = rawSpec.normalized();
    final locale = _normalizeLocale(localeTag);
    if (spec.kind == TravelBookSourceKind.selectedMemories &&
        spec.memoryIds.length > _sqliteVariableChunkSize) {
      final sortedIds = spec.memoryIds.toList(growable: false)..sort();
      final memories = <SourceMemory>[];
      for (
        var offset = 0;
        offset < sortedIds.length;
        offset += _sqliteVariableChunkSize
      ) {
        final candidateEnd = offset + _sqliteVariableChunkSize;
        final end = candidateEnd < sortedIds.length
            ? candidateEnd
            : sortedIds.length;
        memories.addAll(
          await _loadMemoriesForSpec(
            TravelBookSourceSpec.selectedMemories(
              memoryIds: sortedIds.sublist(offset, end).toSet(),
              title: spec.title,
            ),
            localeTag: locale,
          ),
        );
      }
      memories.sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
      return memories;
    }
    final where = <String>[];
    final variables = <Variable<Object>>[];

    switch (spec.kind) {
      case TravelBookSourceKind.trip:
        where.add('m.trip_id = ?');
        variables.add(Variable.withString(spec.tripId!));
        break;
      case TravelBookSourceKind.dateRange:
        where.add('m.entry_date_time >= ?');
        variables.add(Variable.withInt(spec.startDate!.millisecondsSinceEpoch));
        where.add('m.entry_date_time <= ?');
        variables.add(Variable.withInt(spec.endDate!.millisecondsSinceEpoch));
        break;
      case TravelBookSourceKind.place:
        if (spec.placeId != null && spec.placeId!.isNotEmpty) {
          where.add('g.destination_stable_id = ?');
          variables.add(Variable.withString(spec.placeId!));
        }
        if (spec.countryId != null && spec.countryId!.isNotEmpty) {
          where.add('g.country_iso2 = ?');
          variables.add(Variable.withString(spec.countryId!));
        }
        break;
      case TravelBookSourceKind.selectedMemories:
        final ids = spec.memoryIds.toList(growable: false)..sort();
        where.add('m.id IN (${List.filled(ids.length, '?').join(', ')})');
        variables.addAll(ids.map(Variable.withString));
        break;
    }

    final rows = await _db
        .customSelect(
          '''
      SELECT
        m.id AS memory_id,
        m.title AS memory_title,
        m.note AS memory_note,
        m.rating AS memory_rating,
        m.entry_date_time AS memory_date,
        COALESCE(up.name,g.snapshot_name) AS poi_name,
        COALESCE(up.lat,g.snapshot_lat) AS poi_lat,
        COALESCE(up.lon,g.snapshot_lon) AS poi_lon,
        g.destination_stable_id AS place_id,
        g.country_iso2 AS country_id
      FROM memory_entries m
      LEFT JOIN memory_geo_links g ON g.memory_id=m.id
      LEFT JOIN user_pois up ON up.id=g.user_poi_id
      WHERE ${where.join(' AND ')}
      ORDER BY m.entry_date_time ASC, m.id ASC
      ''',
          variables: variables,
          readsFrom: {_db.memoryEntries},
        )
        .get();

    final placeIds = rows
        .map((row) => row.readNullable<String>('place_id')?.trim())
        .whereType<String>()
        .where((id) => id.isNotEmpty && !id.startsWith('country:'))
        .toSet();
    var placeNames = const <String, String>{};
    var countryNames = const <String, String>{};
    try {
      // The geographic catalog enriches labels, but it is not the owner of
      // memories or photos. Debug installs and temporarily unavailable asset
      // packs must not block Travel Book creation from the user database.
      final repo = await _geoRepositoryLoader();
      final destinations = await repo.immutableDestinationsByIds(placeIds);
      placeNames = {for (final item in destinations) item.stableId: item.name};
      final countryRows = await repo.immutableCountries();
      countryNames = {for (final item in countryRows) item.iso2: item.name};
    } catch (_) {
      // Snapshot POI names, stable place ids and localized country codes below
      // provide a lossless-enough fallback until the catalog is available.
    }

    return rows
        .map(
          (row) => _memoryFromRow(
            row,
            localeTag: locale,
            placeNames: placeNames,
            countryNames: countryNames,
          ),
        )
        .toList(growable: false);
  }

  /// Backward-compatible Trip photo query.
  Future<Map<String, List<SourcePhoto>>> loadPhotosByMemory(
    String tripId,
  ) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT
        ph.id AS photo_id,
        ph.memory_entry_id AS memory_id,
        ph.local_path AS local_path,
        ph.thumbnail_path AS thumbnail_path,
        ph.created_at AS created_at
      FROM photos ph
      INNER JOIN memory_entries m ON ph.memory_entry_id = m.id
      WHERE m.trip_id = ?
      ORDER BY m.entry_date_time ASC, ph.created_at ASC, ph.id ASC
      ''',
          variables: [Variable.withString(tripId)],
          readsFrom: {_db.photos, _db.memoryEntries},
        )
        .get();
    return _photosFromRows(rows);
  }

  Future<Map<String, List<SourcePhoto>>> loadPhotosForMemoryIds(
    Iterable<String> rawMemoryIds,
  ) async {
    final memoryIds =
        rawMemoryIds
            .map((id) => id.trim())
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList(growable: false)
          ..sort();
    if (memoryIds.isEmpty) return const <String, List<SourcePhoto>>{};

    final rows = <QueryRow>[];
    for (
      var offset = 0;
      offset < memoryIds.length;
      offset += _sqliteVariableChunkSize
    ) {
      final candidateEnd = offset + _sqliteVariableChunkSize;
      final end = candidateEnd < memoryIds.length
          ? candidateEnd
          : memoryIds.length;
      final chunk = memoryIds.sublist(offset, end);
      rows.addAll(
        await _db
            .customSelect(
              '''
      SELECT
        ph.id AS photo_id,
        ph.memory_entry_id AS memory_id,
        ph.local_path AS local_path,
        ph.thumbnail_path AS thumbnail_path,
        ph.created_at AS created_at
      FROM photos ph
      INNER JOIN memory_entries m ON ph.memory_entry_id = m.id
      WHERE ph.memory_entry_id IN (
        ${List.filled(chunk.length, '?').join(', ')}
      )
      ORDER BY m.entry_date_time ASC, ph.created_at ASC, ph.id ASC
      ''',
              variables: chunk.map(Variable.withString).toList(growable: false),
              readsFrom: {_db.photos, _db.memoryEntries},
            )
            .get(),
      );
    }
    rows.sort((a, b) {
      final byMemory = a
          .read<String>('memory_id')
          .compareTo(b.read<String>('memory_id'));
      if (byMemory != 0) return byMemory;
      final byCreated = a
          .read<int>('created_at')
          .compareTo(b.read<int>('created_at'));
      if (byCreated != 0) return byCreated;
      return a.read<String>('photo_id').compareTo(b.read<String>('photo_id'));
    });
    return _photosFromRows(rows);
  }

  Map<String, List<SourcePhoto>> _photosFromRows(List<QueryRow> rows) {
    final result = <String, List<SourcePhoto>>{};
    for (final row in rows) {
      final memoryId = row.read<String>('memory_id');
      result
          .putIfAbsent(memoryId, () => <SourcePhoto>[])
          .add(
            SourcePhoto(
              id: row.read<String>('photo_id'),
              memoryId: memoryId,
              localPath: row.read<String>('local_path'),
              thumbnailPath: row.readNullable<String>('thumbnail_path'),
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                row.read<int>('created_at'),
              ),
            ),
          );
    }
    return result;
  }

  TripSummary _buildSummary({
    required TravelBookSourceSpec spec,
    required TripSummary? trip,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required String localeTag,
  }) {
    final dates = memories.map((memory) => memory.date).toList(growable: false)
      ..sort();
    final firstDate = dates.isEmpty ? DateTime.now() : dates.first;
    final lastDate = dates.isEmpty ? firstDate : dates.last;
    final firstPhoto = _firstPhotoForMemories(memories, photosByMemory);
    final title = trip?.title.trim().isNotEmpty == true
        ? trip!.title.trim()
        : spec.title.trim().isNotEmpty
        ? spec.title.trim()
        : TravelBookEditorialCopy.forLocale(localeTag).brandSecondary;
    final placeCount = memories
        .map((memory) => memory.placeId)
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet()
        .length;
    final photoCount = photosByMemory.values.fold<int>(
      0,
      (count, photos) => count + photos.length,
    );

    return TripSummary(
      id: trip?.id ?? _sourceIdentity(spec),
      title: title,
      coverPhotoPath:
          firstPhoto?.thumbnailPath ??
          firstPhoto?.localPath ??
          trip?.coverPhotoPath,
      createdAt: trip?.createdAt ?? firstDate,
      startDate: memories.isEmpty ? trip?.startDate : firstDate,
      endDate: memories.isEmpty ? trip?.endDate : lastDate,
      memoryCount: memories.length,
      photoCount: photoCount,
      placeCount: placeCount,
      lastMemoryAt: memories.isEmpty ? trip?.lastMemoryAt : lastDate,
    );
  }

  SourcePhoto? _firstPhotoForMemories(
    List<SourceMemory> memories,
    Map<String, List<SourcePhoto>> photosByMemory,
  ) {
    for (final memory in memories) {
      final photos = photosByMemory[memory.id];
      if (photos != null && photos.isNotEmpty) return photos.first;
    }
    return null;
  }

  String _sourceIdentity(TravelBookSourceSpec spec) {
    if (spec.kind == TravelBookSourceKind.trip) return spec.tripId!;
    final canonical = jsonEncode(spec.normalized().toJson());
    final digest = sha256.convert(utf8.encode(canonical)).toString();
    return 'source:${spec.kind.name}:${digest.substring(0, 24)}';
  }

  String _normalizeLocale(String localeTag) {
    final normalized = localeTag.trim().toLowerCase().replaceAll('_', '-');
    if (normalized.isEmpty) return 'en';
    final dash = normalized.indexOf('-');
    return dash == -1 ? normalized : normalized.substring(0, dash);
  }

  int? _normalizeMemoryRating(int? value) {
    if (value == null || value <= 0) return null;
    if (value > 5) return 5;
    return value;
  }

  SourceMemory _memoryFromRow(
    QueryRow row, {
    required String localeTag,
    required Map<String, String> placeNames,
    required Map<String, String> countryNames,
  }) {
    final placeId = row.readNullable<String>('place_id')?.trim();
    final resolvedPlaceName = placeId == null || placeId.startsWith('country:')
        ? null
        : placeNames[placeId];
    final countryId = row.readNullable<String>('country_id')?.trim();
    final countryName = TravelBookCountryLocalization.countryDisplayName(
      countryId,
      localeTag: localeTag,
      fallbackName: countryId == null ? null : countryNames[countryId],
    );

    return SourceMemory(
      id: row.read<String>('memory_id'),
      title: row.readNullable<String>('memory_title')?.trim(),
      note: row.readNullable<String>('memory_note')?.trim(),
      rating: _normalizeMemoryRating(row.readNullable<int>('memory_rating')),
      date: DateTime.fromMillisecondsSinceEpoch(row.read<int>('memory_date')),
      poiName: row.readNullable<String>('poi_name')?.trim(),
      poiLat: row.readNullable<double>('poi_lat'),
      poiLon: row.readNullable<double>('poi_lon'),
      placeId: placeId?.startsWith('country:') == true ? null : placeId,
      placeName: resolvedPlaceName,
      countryId: countryId,
      countryName: countryName,
      fallbackTitle: TravelBookEditorialCopy.forLocale(
        localeTag,
      ).summaryMemorySingular,
    );
  }

  String _allMemoriesLabel(String localeTag) {
    return switch (_normalizeLocale(localeTag).split('-').first) {
      'tr' => 'Tüm anılar',
      'es' => 'Todos los recuerdos',
      'fr' => 'Tous les souvenirs',
      'de' => 'Alle Erinnerungen',
      'pt' => 'Todas as memórias',
      'zh' => '所有回忆',
      'ja' => 'すべての思い出',
      'ko' => '모든 추억',
      _ => 'All memories',
    };
  }
}

class ResolvedTravelBookSource {
  final TravelBookSourceSpec spec;
  final TripSummary summary;
  final List<SourceMemory> memories;
  final Map<String, List<SourcePhoto>> photosByMemory;

  const ResolvedTravelBookSource({
    required this.spec,
    required this.summary,
    required this.memories,
    required this.photosByMemory,
  });

  int get photoCount => photosByMemory.values.fold<int>(
    0,
    (count, photos) => count + photos.length,
  );
}

class TravelBookDateBounds {
  final DateTime first;
  final DateTime last;

  const TravelBookDateBounds({required this.first, required this.last});
}

class TravelBookPlaceSourceOption {
  final String title;
  final String? countryId;
  final String? placeId;
  final int memoryCount;
  final bool isCountry;

  const TravelBookPlaceSourceOption({
    required this.title,
    required this.countryId,
    required this.placeId,
    required this.memoryCount,
    required this.isCountry,
  });

  TravelBookSourceSpec toSourceSpec() => TravelBookSourceSpec.place(
    title: title,
    countryId: countryId,
    placeId: isCountry ? null : placeId,
  );
}

class _MutablePlaceSourceOption {
  final String title;
  final String? countryId;
  final String? placeId;
  int memoryCount = 0;

  _MutablePlaceSourceOption({
    required this.title,
    required this.countryId,
    this.placeId,
  });

  TravelBookPlaceSourceOption freeze({required bool isCountry}) =>
      TravelBookPlaceSourceOption(
        title: title,
        countryId: countryId,
        placeId: placeId,
        memoryCount: memoryCount,
        isCountry: isCountry,
      );
}

class SourceMemory {
  final String id;
  final String? title;
  final String? note;
  final int? rating;
  final DateTime date;
  final String? poiName;
  final double? poiLat;
  final double? poiLon;
  final String? placeId;
  final String? placeName;
  final String? countryId;
  final String? countryName;
  final String fallbackTitle;

  const SourceMemory({
    required this.id,
    this.title,
    this.note,
    this.rating,
    required this.date,
    this.poiName,
    this.poiLat,
    this.poiLon,
    this.placeId,
    this.placeName,
    this.countryId,
    this.countryName,
    this.fallbackTitle = '',
  });

  String get displayTitle {
    if (title != null && title!.isNotEmpty) return title!;
    if (poiName != null && poiName!.isNotEmpty) return poiName!;
    if (placeName != null && placeName!.isNotEmpty) return placeName!;
    return fallbackTitle;
  }

  String get locationLabel {
    final parts = <String>[];
    if (placeName != null && placeName!.isNotEmpty) parts.add(placeName!);
    if (countryName != null && countryName!.isNotEmpty) parts.add(countryName!);
    return parts.join(' · ');
  }

  bool get hasCoordinates => poiLat != null && poiLon != null;
}

class SourcePhoto {
  final String id;
  final String memoryId;
  final String localPath;
  final String? thumbnailPath;
  final DateTime createdAt;

  const SourcePhoto({
    required this.id,
    required this.memoryId,
    required this.localPath,
    this.thumbnailPath,
    required this.createdAt,
  });
}
