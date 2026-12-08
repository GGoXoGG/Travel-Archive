import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../geography/vnext/geo_entity_repository.dart';
import '../geography/vnext/geo_models.dart';
import 'stat_destination_resolver.dart';
import 'visited_geography_service.dart';

class StatDrilldownService {
  final AppDatabase _db;
  final Future<GeoEntityRepository> Function() _geoRepositoryLoader;

  const StatDrilldownService(
    this._db, {
    required Future<GeoEntityRepository> Function() geoRepositoryLoader,
  }) : _geoRepositoryLoader = geoRepositoryLoader;

  Stream<T> _watchProjection<T>(Future<T> Function() load) async* {
    yield await load();
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.memoryEntries, _db.photos, _db.trips]),
    )) {
      yield await load();
    }
  }

  Stream<List<PhotoGalleryItem>> watchPhotos() => _watchProjection(getPhotos);
  Stream<List<PlaceExplorerItem>> watchPlaces({required String mode}) =>
      _watchProjection(() => getPlaces(mode: mode));
  Stream<List<DestinationExplorerItem>> watchDestinations({
    required String mode,
  }) => _watchProjection(() => getDestinations(mode: mode));
  Stream<List<CountryExplorerItem>> watchCountries({required String mode}) =>
      _watchProjection(() => getCountries(mode: mode));
  Stream<MemoryDetailData?> watchMemoryDetail(String memoryId) =>
      _watchProjection(() => getMemoryDetail(memoryId));

  Future<List<PhotoGalleryItem>> getPhotos() async {
    final rows = await _db.customSelect('''
      SELECT ph.id AS photo_id, ph.local_path, ph.thumbnail_path, ph.created_at,
             pm.width AS photo_width, pm.height AS photo_height,
             m.id AS memory_id, m.title AS memory_title, m.note AS memory_note,
             m.entry_date_time,
             COALESCE(g.reference_poi_stable_id,g.user_poi_id) AS poi_id,
             COALESCE(up.name,g.snapshot_name) AS poi_name,
             g.destination_stable_id AS place_id, g.country_iso2 AS country_id
      FROM photos ph
      INNER JOIN memory_entries m ON ph.memory_entry_id=m.id
      LEFT JOIN travel_book_photo_metrics pm ON pm.photo_id=ph.id
      LEFT JOIN memory_geo_links g ON g.memory_id=m.id
      LEFT JOIN user_pois up ON up.id=g.user_poi_id
      ORDER BY m.entry_date_time DESC,ph.created_at DESC
    ''').get();
    final names = await _geoDisplayNamesForRows(rows);
    return rows
        .map(
          (row) => PhotoGalleryItem(
            photoId: row.read<String>('photo_id'),
            memoryId: row.read<String>('memory_id'),
            localPath: row.read<String>('local_path'),
            thumbnailPath: row.readNullable<String>('thumbnail_path'),
            width: row.readNullable<int>('photo_width'),
            height: row.readNullable<int>('photo_height'),
            memoryDate: DateTime.fromMillisecondsSinceEpoch(
              row.read<int>('entry_date_time'),
            ),
            memoryTitle: row.readNullable<String>('memory_title'),
            memoryNote: row.readNullable<String>('memory_note'),
            poiId: row.readNullable<String>('poi_id'),
            poiName: row.readNullable<String>('poi_name'),
            placeName: names.destinations[row.readNullable<String>('place_id')],
            countryName:
                names.countries[row.readNullable<String>('country_id')],
          ),
        )
        .toList(growable: false);
  }

  Future<List<PlaceExplorerItem>> getPlaces({required String mode}) async {
    final relationMode =
        mode == StatDestinationResolver.placesModePlanned ||
        mode == StatDestinationResolver.placesModeWishlist;
    late final List<QueryRow> rows;
    if (relationMode) {
      // Read all compact relation rows, then canonicalize redirect aliases and
      // choose the newest explicit relation in Dart. Filtering `is_favorite=1`
      // in SQL would let a stale old-ID true row resurrect after the canonical
      // entity was explicitly toggled false.
      rows = await _db.customSelect('''
        WITH counts AS (
          SELECT reference_poi_stable_id AS subject_id,COUNT(*) AS memory_count
            FROM memory_geo_links WHERE reference_poi_stable_id IS NOT NULL GROUP BY reference_poi_stable_id
          UNION ALL
          SELECT user_poi_id,COUNT(*) FROM memory_geo_links WHERE user_poi_id IS NOT NULL GROUP BY user_poi_id
        )
        SELECT r.subject_kind,r.subject_id AS poi_id,r.is_favorite,r.is_planned,
               r.updated_at AS relation_updated_at,
               COALESCE(up.name,'') AS user_name,COALESCE(up.category_key,'') AS user_type,
               up.destination_stable_id AS user_destination,up.country_iso2 AS user_country,
               COALESCE(c.memory_count,0) AS memory_count
        FROM geo_entity_user_relations r
        LEFT JOIN counts c ON c.subject_id=r.subject_id
        LEFT JOIN user_pois up ON r.subject_kind='user_poi' AND (up.id=r.subject_id OR up.stable_id=r.subject_id)
        WHERE r.subject_kind IN ('reference_poi','user_poi')
        ORDER BY r.updated_at DESC,r.subject_id
      ''').get();
    } else {
      final repo = await _geoRepositoryLoader();
      final visits = await VisitedGeographyService(_db, repo).load();
      final items = visits.places
          .map(
            (place) => PlaceExplorerItem(
              poiId: place.id,
              name: place.name,
              type: place.category,
              status: 'visited',
              placeId: place.destinationId,
              placeName: place.destinationName,
              countryId: place.countryId,
              countryName: place.countryName,
              memoryCount: place.memoryCount,
            ),
          )
          .toList();
      items.sort((a, b) {
        final memory = b.memoryCount.compareTo(a.memoryCount);
        if (memory != 0) return memory;
        final name = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return name != 0 ? name : a.poiId.compareTo(b.poiId);
      });
      return items;
    }
    return _projectPlaces(rows, mode);
  }

  Future<List<PlaceExplorerItem>> _projectPlaces(
    List<QueryRow> rows,
    String mode,
  ) async {
    final repo = await _geoRepositoryLoader();
    final rawRefIds = rows
        .where((row) => row.read<String>('subject_kind') == 'reference_poi')
        .map((row) => row.read<String>('poi_id'))
        .toSet();
    final canonicalRefIds = await repo.canonicalPoiIds(rawRefIds);
    final refs = await repo.immutablePoisByIds(rawRefIds);
    final refMap = <String, GeoPoiMapItem>{
      for (final poi in refs) poi.stableId: poi,
    };

    final relationMode =
        mode == StatDestinationResolver.placesModePlanned ||
        mode == StatDestinationResolver.placesModeWishlist;
    final latestRelation =
        <String, ({int updatedAt, bool favorite, bool planned})>{};
    if (relationMode) {
      for (final row in rows) {
        final rawId = row.read<String>('poi_id');
        final kind = row.read<String>('subject_kind');
        final id = kind == 'reference_poi'
            ? (canonicalRefIds[rawId] ?? rawId)
            : rawId;
        final updatedAt = row.read<int>('relation_updated_at');
        final current = latestRelation[id];
        if (current == null || updatedAt > current.updatedAt) {
          latestRelation[id] = (
            updatedAt: updatedAt,
            favorite: row.read<int>('is_favorite') != 0,
            planned: row.read<int>('is_planned') != 0,
          );
        }
      }
    }

    final destinationIds = <String>{
      ...refs.map((poi) => poi.destinationStableId),
      ...rows
          .map((row) => row.readNullable<String>('user_destination'))
          .whereType<String>(),
    };
    final destinations = await repo.immutableDestinationsByIds(destinationIds);
    final destinationMap = <String, GeoDestination>{
      for (final destination in destinations) destination.stableId: destination,
    };
    final countryRows = await repo.immutableCountries();
    final countryNames = <String, String>{
      for (final country in countryRows) country.iso2: country.name,
    };

    final out = <String, PlaceExplorerItem>{};
    for (final row in rows) {
      final rawId = row.read<String>('poi_id');
      final kind = row.read<String>('subject_kind');
      final id = kind == 'reference_poi'
          ? (canonicalRefIds[rawId] ?? rawId)
          : rawId;
      if (relationMode) {
        final relation = latestRelation[id];
        final included = switch (mode) {
          StatDestinationResolver.placesModePlanned =>
            relation?.planned ?? false,
          StatDestinationResolver.placesModeWishlist =>
            relation?.favorite ?? false,
          _ => true,
        };
        if (!included) continue;
      }

      final ref = kind == 'reference_poi' ? refMap[id] : null;
      final destinationId =
          ref?.destinationStableId ??
          row.readNullable<String>('user_destination');
      final destination = destinationId == null
          ? null
          : destinationMap[destinationId];
      final countryId =
          destination?.countryIso2 ?? row.readNullable<String>('user_country');
      final userName = row.read<String>('user_name');
      final userType = row.read<String>('user_type');
      final previous = out[id];
      out[id] = PlaceExplorerItem(
        poiId: id,
        name:
            ref?.name ??
            (userName.trim().isEmpty ? previous?.name ?? id : userName),
        type:
            ref?.categoryKey ??
            (userType.trim().isEmpty ? previous?.type ?? 'other' : userType),
        status: _modeStatus(mode),
        placeId: destinationId ?? previous?.placeId,
        placeName: destination?.name ?? previous?.placeName,
        countryId: countryId ?? previous?.countryId,
        countryName: countryId == null
            ? previous?.countryName
            : countryNames[countryId] ?? previous?.countryName,
        memoryCount:
            (previous?.memoryCount ?? 0) + row.read<int>('memory_count'),
      );
    }
    final items = out.values.toList(growable: false);
    items.sort((left, right) {
      final memory = right.memoryCount.compareTo(left.memoryCount);
      if (memory != 0) return memory;
      final name = left.name.toLowerCase().compareTo(right.name.toLowerCase());
      return name != 0 ? name : left.poiId.compareTo(right.poiId);
    });
    return items;
  }

  Future<List<DestinationExplorerItem>> getDestinations({
    required String mode,
  }) async {
    final repo = await _geoRepositoryLoader();
    final memoryRows = await _db.customSelect('''
      SELECT destination_stable_id AS id,country_iso2,COUNT(*) memory_count,
             COUNT(DISTINCT COALESCE(reference_poi_stable_id,user_poi_id)) place_count
      FROM memory_geo_links WHERE destination_stable_id NOT LIKE 'country:%'
      GROUP BY destination_stable_id,country_iso2
    ''').get();
    final canonicalIds = await repo.canonicalDestinationIds(
      memoryRows.map((row) => row.read<String>('id')),
    );
    final aggregates =
        <String, ({String? countryIso2, int memoryCount, int placeCount})>{};
    for (final row in memoryRows) {
      final rawId = row.read<String>('id');
      final id = canonicalIds[rawId] ?? rawId;
      final previous = aggregates[id];
      final country =
          row.readNullable<String>('country_iso2') ?? previous?.countryIso2;
      aggregates[id] = (
        countryIso2: country,
        memoryCount:
            (previous?.memoryCount ?? 0) + row.read<int>('memory_count'),
        placeCount: (previous?.placeCount ?? 0) + row.read<int>('place_count'),
      );
    }

    VisitedGeographySnapshot? visits;
    late final Set<String> ids;
    if (mode == StatDestinationResolver.destinationsModeVisited) {
      visits = await VisitedGeographyService(_db, repo).load();
      ids = visits.destinationIds;
    } else {
      ids = aggregates.keys.toSet();
    }
    if (ids.isEmpty) return const <DestinationExplorerItem>[];

    final places = await repo.destinationsByIds(ids);
    final countries = await repo.immutableCountries();
    final countryNames = {
      for (final country in countries) country.iso2: country.name,
    };
    final out = <DestinationExplorerItem>[];
    for (final id in ids) {
      final place = places[id];
      final aggregate = aggregates[id];
      final countryId = place?.countryId ?? aggregate?.countryIso2;
      out.add(
        DestinationExplorerItem(
          placeId: place?.id ?? id,
          name: place?.name ?? id,
          status: mode == StatDestinationResolver.destinationsModeVisited
              ? 'visited'
              : (place?.status ?? 'default'),
          countryId: countryId,
          countryName: countryId == null ? null : countryNames[countryId],
          memoryCount: aggregate?.memoryCount ?? 0,
          placeCount:
              visits?.placesInDestination(id) ?? aggregate?.placeCount ?? 0,
        ),
      );
    }
    out.sort((a, b) {
      final memory = b.memoryCount.compareTo(a.memoryCount);
      if (memory != 0) return memory;
      final places = b.placeCount.compareTo(a.placeCount);
      if (places != 0) return places;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return out;
  }

  Future<List<CountryExplorerItem>> getCountries({required String mode}) async {
    final repo = await _geoRepositoryLoader();
    final countries = await repo.countries();
    final memoryRows = await _db.customSelect('''
      SELECT country_iso2,
             COUNT(*) memory_count,
             COUNT(DISTINCT CASE WHEN destination_stable_id NOT LIKE 'country:%' THEN destination_stable_id END) destination_count,
             COUNT(DISTINCT COALESCE(reference_poi_stable_id,user_poi_id)) place_count
      FROM memory_geo_links GROUP BY country_iso2
    ''').get();
    final byCountry = {
      for (final r in memoryRows) r.read<String>('country_iso2'): r,
    };
    final visits = mode == StatDestinationResolver.countriesModeMemory
        ? null
        : await VisitedGeographyService(_db, repo).load(countries: countries);
    Iterable<Country> selected = countries;
    if (mode != StatDestinationResolver.countriesModeMemory) {
      selected = selected.where((c) => c.status == mode);
    } else {
      selected = selected.where((c) => byCountry.containsKey(c.id));
    }
    final out = selected.map((c) {
      final r = byCountry[c.id];
      return CountryExplorerItem(
        countryId: c.id,
        name: c.name,
        status: c.status,
        destinationCount:
            visits?.destinationsInCountry(c.id) ??
            r?.read<int>('destination_count') ??
            0,
        placeCount:
            visits?.placesInCountry(c.id) ?? r?.read<int>('place_count') ?? 0,
        memoryCount: r?.read<int>('memory_count') ?? 0,
      );
    }).toList();
    out.sort((a, b) {
      final x = b.memoryCount.compareTo(a.memoryCount);
      if (x != 0) return x;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return out;
  }

  Future<MemoryDetailData?> getMemoryDetail(String memoryId) async {
    final row = await _db
        .customSelect(
          '''
      SELECT m.id memory_id,m.title memory_title,m.note memory_note,m.entry_date_time,m.trip_id,m.rating memory_rating,
             t.title trip_title,COALESCE(g.reference_poi_stable_id,g.user_poi_id) poi_id,
             COALESCE(up.name,g.snapshot_name) poi_name,COALESCE(up.category_key,g.snapshot_category_key) poi_type,
             g.destination_stable_id place_id,g.country_iso2 country_id
      FROM memory_entries m LEFT JOIN trips t ON t.id=m.trip_id
      LEFT JOIN memory_geo_links g ON g.memory_id=m.id LEFT JOIN user_pois up ON up.id=g.user_poi_id
      WHERE m.id=? LIMIT 1
    ''',
          variables: [Variable.withString(memoryId)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    final names = await _geoDisplayNamesForRows([row]);
    final photos = await _db
        .customSelect(
          '''SELECT ph.id photo_id,ph.local_path,ph.thumbnail_path,ph.created_at,pm.width photo_width,pm.height photo_height FROM photos ph LEFT JOIN travel_book_photo_metrics pm ON pm.photo_id=ph.id WHERE ph.memory_entry_id=? ORDER BY ph.created_at,ph.id''',
          variables: [Variable.withString(memoryId)],
        )
        .get();
    return MemoryDetailData(
      memoryId: row.read<String>('memory_id'),
      tripId: row.readNullable<String>('trip_id'),
      tripTitle: row.readNullable<String>('trip_title'),
      title: row.readNullable<String>('memory_title'),
      note: row.readNullable<String>('memory_note'),
      entryDateTime: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('entry_date_time'),
      ),
      rating: row.readNullable<int>('memory_rating'),
      poiId: row.readNullable<String>('poi_id'),
      poiName: row.readNullable<String>('poi_name'),
      poiType: row.readNullable<String>('poi_type'),
      placeId: row.readNullable<String>('place_id'),
      placeName: names.destinations[row.readNullable<String>('place_id')],
      countryId: row.readNullable<String>('country_id'),
      countryName: names.countries[row.readNullable<String>('country_id')],
      photos: photos.map(MemoryDetailPhoto.fromRow).toList(growable: false),
    );
  }

  Future<_GeoDisplayNameMaps> _geoDisplayNamesForRows(
    Iterable<QueryRow> rows,
  ) async {
    final repo = await _geoRepositoryLoader();
    final destinationIds = rows
        .map((r) => r.readNullable<String>('place_id'))
        .whereType<String>()
        .where((id) => !id.startsWith('country:'))
        .toSet();
    final countryIds = rows
        .map((r) => r.readNullable<String>('country_id'))
        .whereType<String>()
        .toSet();
    final dests = await repo.immutableDestinationsByIds(destinationIds);
    final countries = await repo.immutableCountries();
    return _GeoDisplayNameMaps(
      destinations: {for (final d in dests) d.stableId: d.name},
      countries: {
        for (final c in countries)
          if (countryIds.isEmpty || countryIds.contains(c.iso2)) c.iso2: c.name,
      },
    );
  }

  String _modeStatus(String mode) => switch (mode) {
    StatDestinationResolver.placesModePlanned => 'planned',
    StatDestinationResolver.placesModeWishlist => 'wishlist',
    _ => 'visited',
  };
}

class _GeoDisplayNameMaps {
  final Map<String, String> destinations, countries;
  const _GeoDisplayNameMaps({
    required this.destinations,
    required this.countries,
  });
}

class PhotoGalleryItem {
  final String photoId;
  final String memoryId;
  final String localPath;
  final String? thumbnailPath;
  final DateTime memoryDate;
  final String? memoryTitle;
  final String? memoryNote;
  final String? poiId;
  final String? poiName;
  final String? placeName;
  final String? countryName;
  final int? width;
  final int? height;

  const PhotoGalleryItem({
    required this.photoId,
    required this.memoryId,
    required this.localPath,
    required this.thumbnailPath,
    required this.memoryDate,
    this.memoryTitle,
    this.memoryNote,
    this.poiId,
    this.poiName,
    this.placeName,
    this.countryName,
    this.width,
    this.height,
  });

  double get aspectRatio {
    final resolvedWidth = width;
    final resolvedHeight = height;
    if (resolvedWidth == null ||
        resolvedHeight == null ||
        resolvedWidth <= 0 ||
        resolvedHeight <= 0) {
      return 1;
    }
    return resolvedWidth / resolvedHeight;
  }

  PhotoGalleryItem copyWithDimensions({
    required int width,
    required int height,
  }) {
    return PhotoGalleryItem(
      photoId: photoId,
      memoryId: memoryId,
      localPath: localPath,
      thumbnailPath: thumbnailPath,
      memoryDate: memoryDate,
      memoryTitle: memoryTitle,
      memoryNote: memoryNote,
      poiId: poiId,
      poiName: poiName,
      placeName: placeName,
      countryName: countryName,
      width: width,
      height: height,
    );
  }

  factory PhotoGalleryItem.fromRow(QueryRow row) {
    return PhotoGalleryItem(
      photoId: row.read<String>('photo_id'),
      memoryId: row.read<String>('memory_id'),
      localPath: row.read<String>('local_path'),
      thumbnailPath: row.readNullable<String>('thumbnail_path'),
      memoryDate: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('entry_date_time'),
      ),
      memoryTitle: row.readNullable<String>('memory_title'),
      memoryNote: row.readNullable<String>('memory_note'),
      poiId: row.readNullable<String>('poi_id'),
      poiName: row.readNullable<String>('poi_name'),
      placeName: row.readNullable<String>('place_name'),
      countryName: row.readNullable<String>('country_name'),
    );
  }

  String get displayTitle => memoryTitle?.trim().isNotEmpty == true
      ? memoryTitle!.trim()
      : (poiName?.trim().isNotEmpty == true ? poiName!.trim() : 'Memory');

  String get locationLabel {
    final parts = <String>[];
    if (placeName?.isNotEmpty == true) parts.add(placeName!);
    if (countryName?.isNotEmpty == true) parts.add(countryName!);
    return parts.join(', ');
  }
}

class PlaceExplorerItem {
  final String poiId;
  final String name;
  final String type;
  final String status;
  final String? placeId;
  final String? placeName;
  final String? countryId;
  final String? countryName;
  final int memoryCount;

  const PlaceExplorerItem({
    required this.poiId,
    required this.name,
    required this.type,
    required this.status,
    required this.placeId,
    required this.placeName,
    required this.countryId,
    required this.countryName,
    required this.memoryCount,
  });

  factory PlaceExplorerItem.fromRow(QueryRow row) {
    return PlaceExplorerItem(
      poiId: row.read<String>('poi_id'),
      name: row.read<String>('poi_name'),
      type: row.read<String>('poi_type'),
      status: row.read<String>('poi_status'),
      placeId: row.readNullable<String>('place_id'),
      placeName: row.readNullable<String>('place_name'),
      countryId: row.readNullable<String>('country_id'),
      countryName: row.readNullable<String>('country_name'),
      memoryCount: row.read<int>('memory_count'),
    );
  }
}

class DestinationExplorerItem {
  final String placeId;
  final String name;
  final String status;
  final String? countryId;
  final String? countryName;
  final int memoryCount;
  final int placeCount;

  const DestinationExplorerItem({
    required this.placeId,
    required this.name,
    required this.status,
    required this.countryId,
    required this.countryName,
    required this.memoryCount,
    required this.placeCount,
  });

  factory DestinationExplorerItem.fromRow(QueryRow row) {
    return DestinationExplorerItem(
      placeId: row.read<String>('place_id'),
      name: row.read<String>('place_name'),
      status: row.read<String>('place_status'),
      countryId: row.readNullable<String>('country_id'),
      countryName: row.readNullable<String>('country_name'),
      memoryCount: row.read<int>('memory_count'),
      placeCount: row.read<int>('place_count'),
    );
  }
}

class CountryExplorerItem {
  final String countryId;
  final String name;
  final String status;
  final int destinationCount;
  final int placeCount;
  final int memoryCount;

  const CountryExplorerItem({
    required this.countryId,
    required this.name,
    required this.status,
    required this.destinationCount,
    required this.placeCount,
    required this.memoryCount,
  });

  factory CountryExplorerItem.fromRow(QueryRow row) {
    return CountryExplorerItem(
      countryId: row.read<String>('country_id'),
      name: row.read<String>('country_name'),
      status: row.read<String>('country_status'),
      destinationCount: row.read<int>('destination_count'),
      placeCount: row.read<int>('place_count'),
      memoryCount: row.read<int>('memory_count'),
    );
  }
}

class MemoryDetailData {
  final String memoryId;
  final String? tripId;
  final String? tripTitle;
  final String? title;
  final String? note;
  final DateTime entryDateTime;
  final int? rating;
  final String? poiId;
  final String? poiName;
  final String? poiType;
  final String? placeId;
  final String? placeName;
  final String? countryId;
  final String? countryName;
  final List<MemoryDetailPhoto> photos;

  const MemoryDetailData({
    required this.memoryId,
    required this.tripId,
    required this.tripTitle,
    required this.title,
    required this.note,
    required this.entryDateTime,
    required this.rating,
    required this.poiId,
    required this.poiName,
    required this.poiType,
    required this.placeId,
    required this.placeName,
    required this.countryId,
    required this.countryName,
    required this.photos,
  });

  factory MemoryDetailData.fromRow(
    QueryRow row, {
    required List<MemoryDetailPhoto> photos,
  }) {
    return MemoryDetailData(
      memoryId: row.read<String>('memory_id'),
      tripId: row.readNullable<String>('trip_id'),
      tripTitle: row.readNullable<String>('trip_title'),
      title: row.readNullable<String>('memory_title'),
      note: row.readNullable<String>('memory_note'),
      entryDateTime: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('entry_date_time'),
      ),
      rating: row.readNullable<int>('memory_rating'),
      poiId: row.readNullable<String>('poi_id'),
      poiName: row.readNullable<String>('poi_name'),
      poiType: row.readNullable<String>('poi_type'),
      placeId: row.readNullable<String>('place_id'),
      placeName: row.readNullable<String>('place_name'),
      countryId: row.readNullable<String>('country_id'),
      countryName: row.readNullable<String>('country_name'),
      photos: photos,
    );
  }

  String get displayTitle {
    if (title?.trim().isNotEmpty == true) return title!.trim();
    if (poiName?.trim().isNotEmpty == true) return poiName!.trim();
    return '';
  }

  String get locationLabel {
    final parts = <String>[];
    if (poiName?.isNotEmpty == true) parts.add(poiName!);
    if (placeName?.isNotEmpty == true) parts.add(placeName!);
    if (countryName?.isNotEmpty == true) parts.add(countryName!);
    return parts.join(' • ');
  }
}

class MemoryDetailPhoto {
  final String photoId;
  final String localPath;
  final String? thumbnailPath;
  final DateTime createdAt;
  final int? width;
  final int? height;

  const MemoryDetailPhoto({
    required this.photoId,
    required this.localPath,
    required this.thumbnailPath,
    required this.createdAt,
    this.width,
    this.height,
  });

  factory MemoryDetailPhoto.fromRow(QueryRow row) {
    return MemoryDetailPhoto(
      photoId: row.read<String>('photo_id'),
      localPath: row.read<String>('local_path'),
      thumbnailPath: row.readNullable<String>('thumbnail_path'),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('created_at'),
      ),
      width: row.readNullable<int>('photo_width'),
      height: row.readNullable<int>('photo_height'),
    );
  }

  double? get aspectRatio {
    final resolvedWidth = width;
    final resolvedHeight = height;
    if (resolvedWidth == null ||
        resolvedHeight == null ||
        resolvedWidth <= 0 ||
        resolvedHeight <= 0) {
      return null;
    }
    return resolvedWidth / resolvedHeight;
  }
}
