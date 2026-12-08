import 'package:travel_archive/core/database/app_database.dart';

Future<void> seedReferenceMemoryGeoLink(
  AppDatabase db, {
  required String memoryId,
  required String destinationStableId,
  required String countryIso2,
  String? referencePoiStableId,
  String? snapshotName,
  double? lat,
  double? lon,
  String? categoryKey,
}) => db.customStatement(
  '''INSERT OR REPLACE INTO memory_geo_links
     (memory_id, reference_poi_stable_id, user_poi_id,
      destination_stable_id, country_iso2, snapshot_name,
      snapshot_lat, snapshot_lon, snapshot_category_key)
     VALUES (?, ?, NULL, ?, ?, ?, ?, ?, ?)''',
  [
    memoryId,
    referencePoiStableId,
    destinationStableId,
    countryIso2,
    snapshotName,
    lat,
    lon,
    categoryKey,
  ],
);

Future<void> seedUserPoi(
  AppDatabase db, {
  required String id,
  required String destinationStableId,
  required String countryIso2,
  required String name,
  required double lat,
  required double lon,
  String categoryKey = 'general',
  String? stableId,
  int? timestamp,
}) {
  final now = timestamp ?? DateTime(2024, 1, 1).millisecondsSinceEpoch;
  return db.customStatement(
    '''INSERT OR REPLACE INTO user_pois
       (id, stable_id, destination_stable_id, country_iso2, name,
        lat, lon, category_key, created_at, updated_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
    [
      id,
      stableId ?? 'user:$id',
      destinationStableId,
      countryIso2,
      name,
      lat,
      lon,
      categoryKey,
      now,
      now,
    ],
  );
}

Future<void> seedUserPoiMemoryGeoLink(
  AppDatabase db, {
  required String memoryId,
  required String userPoiId,
  required String destinationStableId,
  required String countryIso2,
  required String snapshotName,
  required double lat,
  required double lon,
  String categoryKey = 'general',
}) => db.customStatement(
  '''INSERT OR REPLACE INTO memory_geo_links
     (memory_id, reference_poi_stable_id, user_poi_id,
      destination_stable_id, country_iso2, snapshot_name,
      snapshot_lat, snapshot_lon, snapshot_category_key)
     VALUES (?, NULL, ?, ?, ?, ?, ?, ?, ?)''',
  [
    memoryId,
    userPoiId,
    destinationStableId,
    countryIso2,
    snapshotName,
    lat,
    lon,
    categoryKey,
  ],
);

Future<void> seedManualVisit(
  AppDatabase db, {
  required String id,
  required String subjectKind,
  required String subjectId,
  int? visitedAt,
}) {
  final at = visitedAt ?? DateTime(2024, 1, 1).millisecondsSinceEpoch;
  return db.customStatement(
    '''INSERT OR REPLACE INTO patch5_visit_records
       (id, subject_kind, subject_id, source, visited_at,
        created_at, updated_at, deleted_at)
       VALUES (?, ?, ?, 'manual', ?, ?, ?, NULL)''',
    [id, subjectKind, subjectId, at, at, at],
  );
}
