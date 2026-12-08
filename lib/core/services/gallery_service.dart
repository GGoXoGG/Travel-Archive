import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../geography/vnext/geo_entity_repository.dart';

enum GalleryFilterType { country, place, poi, trip }

class GalleryFilterState {
  final String? countryId;
  final String? placeId;
  final String? poiId;
  final String? tripId;

  const GalleryFilterState({
    this.countryId,
    this.placeId,
    this.poiId,
    this.tripId,
  });

  const GalleryFilterState.all()
    : countryId = null,
      placeId = null,
      poiId = null,
      tripId = null;

  bool get isEmpty =>
      countryId == null && placeId == null && poiId == null && tripId == null;

  GalleryFilterType? get activeType {
    if (tripId != null) return GalleryFilterType.trip;
    if (poiId != null) return GalleryFilterType.poi;
    if (placeId != null) return GalleryFilterType.place;
    if (countryId != null) return GalleryFilterType.country;
    return null;
  }

  String? get activeId => switch (activeType) {
    GalleryFilterType.country => countryId,
    GalleryFilterType.place => placeId,
    GalleryFilterType.poi => poiId,
    GalleryFilterType.trip => tripId,
    null => null,
  };

  factory GalleryFilterState.fromQueryParameters(Map<String, String> query) {
    final tripId = _normalizedQueryValue(query['tripId']);
    final poiId = _normalizedQueryValue(query['poiId']);
    final placeId = _normalizedQueryValue(query['placeId']);
    final countryId = _normalizedQueryValue(query['countryId']);

    if (tripId != null) return GalleryFilterState(tripId: tripId);
    if (poiId != null) return GalleryFilterState(poiId: poiId);
    if (placeId != null) return GalleryFilterState(placeId: placeId);
    if (countryId != null) return GalleryFilterState(countryId: countryId);
    return const GalleryFilterState.all();
  }

  Map<String, String> toQueryParameters() {
    if (tripId != null) return {'tripId': tripId!};
    if (poiId != null) return {'poiId': poiId!};
    if (placeId != null) return {'placeId': placeId!};
    if (countryId != null) return {'countryId': countryId!};
    return const <String, String>{};
  }

  GalleryFilterState copyWith({
    String? countryId,
    String? placeId,
    String? poiId,
    String? tripId,
  }) {
    return GalleryFilterState(
      countryId: countryId,
      placeId: placeId,
      poiId: poiId,
      tripId: tripId,
    );
  }

  static String? _normalizedQueryValue(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  @override
  bool operator ==(Object other) {
    return other is GalleryFilterState &&
        other.countryId == countryId &&
        other.placeId == placeId &&
        other.poiId == poiId &&
        other.tripId == tripId;
  }

  @override
  int get hashCode => Object.hash(countryId, placeId, poiId, tripId);
}

class GalleryFilterOption {
  final String id;
  final String title;
  final String? subtitle;
  final String? placeId;
  final String? countryId;
  final int count;

  const GalleryFilterOption({
    required this.id,
    required this.title,
    required this.subtitle,
    this.placeId,
    this.countryId,
    required this.count,
  });

  GalleryFilterOption copyWith({String? title, String? subtitle}) {
    return GalleryFilterOption(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      placeId: placeId,
      countryId: countryId,
      count: count,
    );
  }
}

class GalleryPhoto {
  final String photoId;
  final String memoryId;
  final String localPath;
  final String? thumbnailPath;
  final int? width;
  final int? height;
  final DateTime photoCreatedAt;
  final DateTime memoryDate;
  final String? memoryTitle;
  final String? poiId;
  final String? poiName;
  final double? poiLat;
  final double? poiLon;
  final String? placeId;
  final String? placeName;
  final String? countryId;
  final String? countryName;
  final String? tripId;
  final String? tripTitle;

  const GalleryPhoto({
    required this.photoId,
    required this.memoryId,
    required this.localPath,
    required this.thumbnailPath,
    this.width,
    this.height,
    required this.photoCreatedAt,
    required this.memoryDate,
    required this.memoryTitle,
    required this.poiId,
    required this.poiName,
    required this.poiLat,
    required this.poiLon,
    required this.placeId,
    required this.placeName,
    required this.countryId,
    required this.countryName,
    required this.tripId,
    required this.tripTitle,
  });

  bool get hasCoordinates => poiLat != null && poiLon != null;

  bool get hasDimensions =>
      width != null && width! > 0 && height != null && height! > 0;

  double get aspectRatio {
    if (!hasDimensions) return 1;
    return width! / height!;
  }

  GalleryPhoto copyWithDimensions({required int width, required int height}) {
    return GalleryPhoto(
      photoId: photoId,
      memoryId: memoryId,
      localPath: localPath,
      thumbnailPath: thumbnailPath,
      width: width,
      height: height,
      photoCreatedAt: photoCreatedAt,
      memoryDate: memoryDate,
      memoryTitle: memoryTitle,
      poiId: poiId,
      poiName: poiName,
      poiLat: poiLat,
      poiLon: poiLon,
      placeId: placeId,
      placeName: placeName,
      countryId: countryId,
      countryName: countryName,
      tripId: tripId,
      tripTitle: tripTitle,
    );
  }

  factory GalleryPhoto.fromRow(QueryRow row) {
    return GalleryPhoto(
      photoId: row.read<String>('photo_id'),
      memoryId: row.read<String>('memory_id'),
      localPath: row.read<String>('local_path'),
      thumbnailPath: row.readNullable<String>('thumbnail_path'),
      width: row.readNullable<int>('photo_width'),
      height: row.readNullable<int>('photo_height'),
      photoCreatedAt: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('photo_created_at'),
      ),
      memoryDate: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('memory_date'),
      ),
      memoryTitle: row.readNullable<String>('memory_title'),
      poiId: row.readNullable<String>('poi_id'),
      poiName: row.readNullable<String>('poi_name'),
      poiLat: row.readNullable<double>('poi_lat'),
      poiLon: row.readNullable<double>('poi_lon'),
      placeId: row.readNullable<String>('place_id'),
      placeName: row.readNullable<String>('place_name'),
      countryId: row.readNullable<String>('country_id'),
      countryName: row.readNullable<String>('country_name'),
      tripId: row.readNullable<String>('trip_id'),
      tripTitle: row.readNullable<String>('trip_title'),
    );
  }
}

class GalleryCursor {
  final int memoryDateMillis;
  final int photoCreatedAtMillis;
  final String photoId;

  const GalleryCursor({
    required this.memoryDateMillis,
    required this.photoCreatedAtMillis,
    required this.photoId,
  });

  factory GalleryCursor.after(GalleryPhoto photo) => GalleryCursor(
    memoryDateMillis: photo.memoryDate.millisecondsSinceEpoch,
    photoCreatedAtMillis: photo.photoCreatedAt.millisecondsSinceEpoch,
    photoId: photo.photoId,
  );
}

class GalleryPhotoPage {
  final List<GalleryPhoto> photos;
  final bool hasMore;
  final GalleryCursor? nextCursor;

  const GalleryPhotoPage({
    required this.photos,
    required this.hasMore,
    required this.nextCursor,
  });
}

class GalleryService {
  final AppDatabase _db;
  final Future<GeoEntityRepository> Function()? _geoRepositoryLoader;

  const GalleryService(
    this._db, {
    Future<GeoEntityRepository> Function()? geoRepositoryLoader,
  }) : _geoRepositoryLoader = geoRepositoryLoader;

  Stream<void> watchProjectionChanges() => _db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          _db.photos,
          _db.memoryEntries,
          _db.trips,
        ]),
      )
      .map((_) {});

  Future<List<String>> _destinationIdentitySet(String id) async {
    final normalized = id.trim();
    final loader = _geoRepositoryLoader;
    if (loader == null) return <String>[normalized];
    final ids = await (await loader()).destinationIdentitySet(normalized);
    final ordered = ids.toList(growable: false)..sort();
    return ordered;
  }

  Future<List<String>> _poiIdentitySet(String id) async {
    final normalized = id.trim();
    final loader = _geoRepositoryLoader;
    if (loader == null) return <String>[normalized];
    final ids = await (await loader()).poiIdentitySet(normalized);
    final ordered = ids.toList(growable: false)..sort();
    return ordered;
  }

  Future<GalleryPhotoPage> getPhotos({
    GalleryFilterState filter = const GalleryFilterState.all(),
    int limit = 100,
    GalleryCursor? cursor,
    @Deprecated('Use keyset cursor pagination.') int? offset,
  }) async {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
    if (offset != null && offset > 0 && cursor == null) {
      final page = await getPhotos(filter: filter, limit: offset);
      cursor = page.photos.isEmpty
          ? null
          : GalleryCursor.after(page.photos.last);
    }
    final where = <String>[];
    final vars = <Variable<Object>>[];
    if (filter.countryId != null) {
      where.add('g.country_iso2=?');
      vars.add(Variable.withString(filter.countryId!));
    } else if (filter.placeId != null) {
      final ids = await _destinationIdentitySet(filter.placeId!);
      final placeholders = List.filled(ids.length, '?').join(',');
      where.add('g.destination_stable_id IN ($placeholders)');
      vars.addAll(ids.map(Variable.withString));
    } else if (filter.poiId != null) {
      final ids = await _poiIdentitySet(filter.poiId!);
      final placeholders = List.filled(ids.length, '?').join(',');
      where.add('''(
        g.reference_poi_stable_id IN ($placeholders)
        OR g.user_poi_id IN ($placeholders)
        OR up.stable_id IN ($placeholders)
      )''');
      final poiVars = ids.map(Variable.withString).toList(growable: false);
      vars.addAll(<Variable<Object>>[...poiVars, ...poiVars, ...poiVars]);
    } else if (filter.tripId != null) {
      where.add('m.trip_id=?');
      vars.add(Variable.withString(filter.tripId!));
    }
    if (cursor != null) {
      where.add('''(
        m.entry_date_time < ?
        OR (m.entry_date_time=? AND ph.created_at<?)
        OR (m.entry_date_time=? AND ph.created_at=? AND ph.id<?)
      )''');
      vars.addAll([
        Variable.withInt(cursor.memoryDateMillis),
        Variable.withInt(cursor.memoryDateMillis),
        Variable.withInt(cursor.photoCreatedAtMillis),
        Variable.withInt(cursor.memoryDateMillis),
        Variable.withInt(cursor.photoCreatedAtMillis),
        Variable.withString(cursor.photoId),
      ]);
    }
    vars.add(Variable.withInt(limit + 1));
    final rows = await _db.customSelect('''
      SELECT ph.id photo_id,ph.local_path,ph.thumbnail_path,
             metrics.width photo_width,metrics.height photo_height,
             ph.created_at photo_created_at,m.id memory_id,
             m.entry_date_time memory_date,m.title memory_title,
             m.trip_id,t.title trip_title,
             COALESCE(g.reference_poi_stable_id,g.user_poi_id) poi_id,
             CASE WHEN g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
                  THEN COALESCE(up.name,g.snapshot_name) END poi_name,
             COALESCE(up.lat,g.snapshot_lat) poi_lat,
             COALESCE(up.lon,g.snapshot_lon) poi_lon,
             g.destination_stable_id place_id,g.country_iso2 country_id
      FROM photos ph
      LEFT JOIN travel_book_photo_metrics metrics ON metrics.photo_id=ph.id
      INNER JOIN memory_entries m ON m.id=ph.memory_entry_id
      LEFT JOIN trips t ON t.id=m.trip_id
      LEFT JOIN memory_geo_links g ON g.memory_id=m.id
      LEFT JOIN user_pois up ON up.id=g.user_poi_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY m.entry_date_time DESC,ph.created_at DESC,ph.id DESC
      LIMIT ?
    ''', variables: vars).get();
    final hasMore = rows.length > limit;
    final visible = (hasMore ? rows.take(limit) : rows).toList(growable: false);
    final photos = await _projectPhotos(visible);
    return GalleryPhotoPage(
      photos: photos,
      hasMore: hasMore,
      nextCursor: photos.isEmpty ? null : GalleryCursor.after(photos.last),
    );
  }

  Future<GalleryPhoto?> getPhotoById(String photoId) async {
    final id = photoId.trim();
    if (id.isEmpty) return null;
    final rows = await _db
        .customSelect(
          '''
      SELECT ph.id photo_id,ph.local_path,ph.thumbnail_path,
             metrics.width photo_width,metrics.height photo_height,
             ph.created_at photo_created_at,m.id memory_id,
             m.entry_date_time memory_date,m.title memory_title,
             m.trip_id,t.title trip_title,
             COALESCE(g.reference_poi_stable_id,g.user_poi_id) poi_id,
             CASE WHEN g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
                  THEN COALESCE(up.name,g.snapshot_name) END poi_name,
             COALESCE(up.lat,g.snapshot_lat) poi_lat,
             COALESCE(up.lon,g.snapshot_lon) poi_lon,
             g.destination_stable_id place_id,g.country_iso2 country_id
      FROM photos ph
      LEFT JOIN travel_book_photo_metrics metrics ON metrics.photo_id=ph.id
      INNER JOIN memory_entries m ON m.id=ph.memory_entry_id
      LEFT JOIN trips t ON t.id=m.trip_id
      LEFT JOIN memory_geo_links g ON g.memory_id=m.id
      LEFT JOIN user_pois up ON up.id=g.user_poi_id
      WHERE ph.id=? LIMIT 1
    ''',
          variables: [Variable.withString(id)],
        )
        .get();
    if (rows.isEmpty) return null;
    return (await _projectPhotos(rows)).first;
  }

  Future<List<GalleryPhoto>> _projectPhotos(List<QueryRow> rows) async {
    if (rows.isEmpty) return const <GalleryPhoto>[];
    final repo = await _tryRepository();
    final destIds = rows
        .map((r) => r.readNullable<String>('place_id'))
        .whereType<String>()
        .where((id) => !id.startsWith('country:'))
        .toSet();
    final dests = repo == null
        ? const <String, TravelDestination>{}
        : await repo.destinationsByIds(destIds);
    final countries = repo == null
        ? const <String, Country>{}
        : {for (final c in await repo.countries()) c.id: c};
    return rows
        .map((r) {
          final placeId = r.readNullable<String>('place_id');
          final countryId = r.readNullable<String>('country_id');
          return GalleryPhoto(
            photoId: r.read<String>('photo_id'),
            memoryId: r.read<String>('memory_id'),
            localPath: r.read<String>('local_path'),
            thumbnailPath: r.readNullable<String>('thumbnail_path'),
            width: r.readNullable<int>('photo_width'),
            height: r.readNullable<int>('photo_height'),
            photoCreatedAt: DateTime.fromMillisecondsSinceEpoch(
              r.read<int>('photo_created_at'),
            ),
            memoryDate: DateTime.fromMillisecondsSinceEpoch(
              r.read<int>('memory_date'),
            ),
            memoryTitle: r.readNullable<String>('memory_title'),
            poiId: r.readNullable<String>('poi_id'),
            poiName: r.readNullable<String>('poi_name'),
            poiLat: r.readNullable<double>('poi_lat'),
            poiLon: r.readNullable<double>('poi_lon'),
            placeId: placeId,
            placeName: placeId == null ? null : dests[placeId]?.name,
            countryId: countryId,
            countryName: countryId == null ? null : countries[countryId]?.name,
            tripId: r.readNullable<String>('trip_id'),
            tripTitle: r.readNullable<String>('trip_title'),
          );
        })
        .toList(growable: false);
  }

  Future<List<GalleryFilterOption>> getFilterOptions(
    GalleryFilterType type,
  ) async {
    final repo = await _tryRepository();
    switch (type) {
      case GalleryFilterType.trip:
        final rows = await _db.customSelect('''
          SELECT t.id option_id,t.title option_title,COUNT(DISTINCT ph.id) photo_count
          FROM photos ph INNER JOIN memory_entries m ON m.id=ph.memory_entry_id
          INNER JOIN trips t ON t.id=m.trip_id
          GROUP BY t.id,t.title ORDER BY photo_count DESC,t.title COLLATE NOCASE
        ''').get();
        return rows
            .map(
              (r) => GalleryFilterOption(
                id: r.read<String>('option_id'),
                title: r.read<String>('option_title'),
                subtitle: null,
                count: r.read<int>('photo_count'),
              ),
            )
            .toList(growable: false);
      case GalleryFilterType.country:
        final rows = await _db.customSelect('''
          SELECT g.country_iso2 option_id,COUNT(DISTINCT ph.id) photo_count
          FROM photos ph INNER JOIN memory_entries m ON m.id=ph.memory_entry_id
          INNER JOIN memory_geo_links g ON g.memory_id=m.id
          WHERE g.country_iso2 IS NOT NULL GROUP BY g.country_iso2 ORDER BY photo_count DESC
        ''').get();
        final countries = repo == null
            ? const <String, Country>{}
            : {for (final c in await repo.countries()) c.id: c};
        return rows
            .map((r) {
              final id = r.read<String>('option_id');
              return GalleryFilterOption(
                id: id,
                title: countries[id]?.name ?? id,
                subtitle: null,
                countryId: id,
                count: r.read<int>('photo_count'),
              );
            })
            .toList(growable: false);
      case GalleryFilterType.place:
        final rows = await _db.customSelect('''
          SELECT g.destination_stable_id option_id,g.country_iso2 country_id,
                 COUNT(DISTINCT ph.id) photo_count
          FROM photos ph INNER JOIN memory_entries m ON m.id=ph.memory_entry_id
          INNER JOIN memory_geo_links g ON g.memory_id=m.id
          WHERE g.destination_stable_id IS NOT NULL AND g.destination_stable_id NOT LIKE 'country:%'
          GROUP BY g.destination_stable_id,g.country_iso2 ORDER BY photo_count DESC
        ''').get();
        final dests = repo == null
            ? const <String, TravelDestination>{}
            : await repo.destinationsByIds(
                rows.map((r) => r.read<String>('option_id')),
              );
        final countries = repo == null
            ? const <String, Country>{}
            : {for (final c in await repo.countries()) c.id: c};
        return rows
            .map((r) {
              final id = r.read<String>('option_id');
              final d = dests[id];
              final countryId =
                  d?.countryId ?? r.readNullable<String>('country_id');
              return GalleryFilterOption(
                id: id,
                title: d?.name ?? id,
                subtitle: countryId == null ? null : countries[countryId]?.name,
                placeId: id,
                countryId: countryId,
                count: r.read<int>('photo_count'),
              );
            })
            .toList(growable: false);
      case GalleryFilterType.poi:
        final rows = await _db.customSelect('''
          SELECT COALESCE(g.reference_poi_stable_id,g.user_poi_id) option_id,
                 COALESCE(up.name,g.snapshot_name) fallback_name,
                 g.destination_stable_id place_id,g.country_iso2 country_id,
                 COUNT(DISTINCT ph.id) photo_count
          FROM photos ph INNER JOIN memory_entries m ON m.id=ph.memory_entry_id
          INNER JOIN memory_geo_links g ON g.memory_id=m.id
          LEFT JOIN user_pois up ON up.id=g.user_poi_id
          WHERE g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
          GROUP BY option_id,fallback_name,g.destination_stable_id,g.country_iso2
          ORDER BY photo_count DESC
        ''').get();
        final pois = repo == null
            ? const <String, Poi>{}
            : await repo.poisByIds(
                rows.map((r) => r.read<String>('option_id')),
              );
        final dests = repo == null
            ? const <String, TravelDestination>{}
            : await repo.destinationsByIds(
                rows
                    .map((r) => r.readNullable<String>('place_id'))
                    .whereType<String>(),
              );
        final countries = repo == null
            ? const <String, Country>{}
            : {for (final c in await repo.countries()) c.id: c};
        return rows
            .map((r) {
              final id = r.read<String>('option_id');
              final poi = pois[id];
              final placeId =
                  poi?.travelPlaceId ?? r.readNullable<String>('place_id');
              final d = placeId == null ? null : dests[placeId];
              final countryId =
                  d?.countryId ?? r.readNullable<String>('country_id');
              return GalleryFilterOption(
                id: id,
                title:
                    poi?.name ?? r.readNullable<String>('fallback_name') ?? id,
                subtitle: _joinSubtitleParts([
                  d?.name,
                  countryId == null ? null : countries[countryId]?.name,
                ]),
                placeId: placeId,
                countryId: countryId,
                count: r.read<int>('photo_count'),
              );
            })
            .toList(growable: false);
    }
  }

  Future<GeoEntityRepository?> _tryRepository() async {
    final loader = _geoRepositoryLoader;
    if (loader == null) return null;
    try {
      return await loader();
    } catch (_) {
      return null;
    }
  }

  Future<GalleryFilterOption?> resolveSelectedFilter(
    GalleryFilterState filter,
  ) async {
    final type = filter.activeType;
    final id = filter.activeId;
    if (type == null || id == null) return null;
    for (final option in await getFilterOptions(type)) {
      if (option.id == id) return option;
    }
    return null;
  }

  String? _joinSubtitleParts(List<String?> parts) {
    final values = parts
        .map((p) => p?.trim())
        .whereType<String>()
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    return values.isEmpty ? null : values.join(' • ');
  }
}
