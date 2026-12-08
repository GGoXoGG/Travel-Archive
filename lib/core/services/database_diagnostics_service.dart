import '../database/app_database.dart';
import '../database/database_failure.dart';
import '../database/database_integrity.dart';
import '../geography/vnext/geo_entity_repository.dart';

class GeoPackageDiagnostics {
  final bool initialized;
  final bool readOnly;
  final int? byteLength;
  final int? lastRepairAtMillis;
  final String? lastFailureCode;
  final int schemaVersion;
  final String dataVersion;
  final String buildId;
  final int countryCount;
  final int destinationCount;
  final int poiCount;

  const GeoPackageDiagnostics({
    required this.initialized,
    required this.readOnly,
    required this.schemaVersion,
    required this.dataVersion,
    required this.buildId,
    required this.countryCount,
    required this.destinationCount,
    required this.poiCount,
    this.byteLength,
    this.lastRepairAtMillis,
    this.lastFailureCode,
  });

  static const unavailable = GeoPackageDiagnostics(
    initialized: false,
    readOnly: true,
    schemaVersion: 0,
    dataVersion: '',
    buildId: '',
    countryCount: 0,
    destinationCount: 0,
    poiCount: 0,
    lastFailureCode: 'geo_package_unavailable',
  );
}

class DatabaseContentDiagnostics {
  final int countryCount;
  final int travelPlaceCount;
  final int poiCount;
  final int memoryCount;
  final int photoCount;
  final List<String> loadedCountryIds;
  final Map<String, int> travelPlaceStatusCounts;
  final Map<String, int> countryStatusCounts;
  final int orphanTravelPlaceCount;
  final int orphanPoiCount;
  final int orphanMemoryCount;
  final int duplicateTravelPlaceNameGroupCount;
  final int duplicateGeonameIdGroupCount;

  const DatabaseContentDiagnostics({
    required this.countryCount,
    required this.travelPlaceCount,
    required this.poiCount,
    required this.memoryCount,
    required this.photoCount,
    required this.loadedCountryIds,
    required this.travelPlaceStatusCounts,
    required this.countryStatusCounts,
    required this.orphanTravelPlaceCount,
    required this.orphanPoiCount,
    required this.orphanMemoryCount,
    required this.duplicateTravelPlaceNameGroupCount,
    required this.duplicateGeonameIdGroupCount,
  });
}

class DatabaseDiagnosticsSnapshot {
  final int userSchemaVersion;
  final DatabaseIntegrityReport? userIntegrity;
  final GeoPackageDiagnostics reference;
  final DatabaseContentDiagnostics? content;
  final String? failureCode;

  const DatabaseDiagnosticsSnapshot({
    required this.userSchemaVersion,
    required this.userIntegrity,
    required this.reference,
    required this.content,
    this.failureCode,
  });

  bool get userDatabaseHealthy => userIntegrity?.isHealthy == true;
  bool get referenceDatabaseHealthy =>
      reference.initialized &&
      reference.readOnly &&
      reference.lastFailureCode == null;
}

class DatabaseDiagnosticsService {
  final AppDatabase _database;
  final Future<GeoEntityRepository> Function() _geoRepositoryLoader;

  const DatabaseDiagnosticsService({
    required AppDatabase database,
    required Future<GeoEntityRepository> Function() geoRepositoryLoader,
  }) : _database = database,
       _geoRepositoryLoader = geoRepositoryLoader;

  Future<DatabaseDiagnosticsSnapshot> collect() async {
    DatabaseIntegrityReport? userIntegrity;
    DatabaseContentDiagnostics? content;
    var geographic = GeoPackageDiagnostics.unavailable;
    String? failureCode;
    try {
      // This expensive check is intentional here: diagnostics is an explicit
      // user/debug action and is never part of the normal startup barrier.
      userIntegrity = await _database.checkIntegrity();
      content = await _collectContentDiagnostics();
    } on DatabaseFailure catch (failure) {
      failureCode = failure.operationCode;
    } catch (_) {
      failureCode = 'database_diagnostics_query_failed';
    }
    try {
      final repo = await _geoRepositoryLoader();
      final raw = await repo.activation.worker.catalogDiagnostics();
      geographic = GeoPackageDiagnostics(
        initialized: true,
        readOnly: true,
        schemaVersion: (raw['schema_version'] as num).toInt(),
        dataVersion:
            raw['catalog_revision']?.toString() ??
            repo.activation.catalogRevision,
        buildId: raw['build_id']?.toString() ?? repo.activation.buildId,
        countryCount: (raw['countries'] as num).toInt(),
        destinationCount: (raw['destinations'] as num).toInt(),
        poiCount: (raw['pois'] as num).toInt(),
      );
    } catch (_) {
      failureCode ??= 'geo_package_diagnostics_failed';
    }
    return DatabaseDiagnosticsSnapshot(
      userSchemaVersion: AppDatabase.currentSchemaVersion,
      userIntegrity: userIntegrity,
      reference: geographic,
      content: content,
      failureCode: failureCode,
    );
  }

  /// Compatibility name retained for the debug screen; VNext packages are
  /// immutable and are never reinstalled/copied by the application. Calling
  /// this simply re-runs activation-backed validation/diagnostics.
  Future<DatabaseDiagnosticsSnapshot> reinstallReferenceDatabase() => collect();

  Future<DatabaseContentDiagnostics> _collectContentDiagnostics() async {
    final base = await _database.customSelect('''
      SELECT
        (SELECT COUNT(DISTINCT country_iso2) FROM memory_geo_links) country_count,
        (SELECT COUNT(DISTINCT destination_stable_id) FROM memory_geo_links WHERE destination_stable_id NOT LIKE 'country:%') destination_count,
        (SELECT COUNT(*) FROM user_pois) user_poi_count,
        (SELECT COUNT(*) FROM memory_entries) memory_count,
        (SELECT COUNT(*) FROM photos) photo_count,
        (SELECT COUNT(*) FROM memory_entries m LEFT JOIN memory_geo_links g ON g.memory_id=m.id WHERE g.memory_id IS NULL) orphan_memory_count,
        (SELECT COUNT(*) FROM memory_geo_links g LEFT JOIN memory_entries m ON m.id=g.memory_id WHERE m.id IS NULL) orphan_link_count,
        (SELECT COUNT(*) FROM (SELECT destination_stable_id,LOWER(name) FROM user_pois GROUP BY destination_stable_id,LOWER(name) HAVING COUNT(*)>1)) duplicate_user_poi_names
    ''').getSingle();
    final loaded = await _database
        .customSelect(
          'SELECT DISTINCT country_iso2 FROM memory_geo_links UNION SELECT DISTINCT country_iso2 FROM user_pois ORDER BY country_iso2',
        )
        .get();
    final destinationStates = await _database.customSelect('''
      SELECT CASE WHEN EXISTS(
        SELECT 1 FROM patch5_visit_records v
        WHERE v.subject_kind='place' AND v.subject_id=r.subject_id AND v.deleted_at IS NULL
      ) THEN 'visited' WHEN r.is_planned=1 THEN 'planned' WHEN r.is_favorite=1 THEN 'wishlist' ELSE 'default' END status,
      COUNT(*) c FROM geo_entity_user_relations r WHERE r.subject_kind='destination' GROUP BY status
    ''').get();
    final countryStates = await _database.customSelect('''
      SELECT CASE WHEN EXISTS(
        SELECT 1 FROM patch5_visit_records v
        WHERE v.subject_kind='country' AND v.subject_id=r.subject_id AND v.deleted_at IS NULL
      ) THEN 'visited' WHEN r.is_planned=1 THEN 'planned' WHEN r.is_favorite=1 THEN 'wishlist' ELSE 'default' END status,
      COUNT(*) c FROM geo_entity_user_relations r WHERE r.subject_kind='country' GROUP BY status
    ''').get();
    return DatabaseContentDiagnostics(
      countryCount: base.read<int>('country_count'),
      travelPlaceCount: base.read<int>('destination_count'),
      poiCount: base.read<int>('user_poi_count'),
      memoryCount: base.read<int>('memory_count'),
      photoCount: base.read<int>('photo_count'),
      loadedCountryIds: loaded
          .map((r) => r.read<String>('country_iso2'))
          .toList(growable: false),
      travelPlaceStatusCounts: {
        for (final r in destinationStates)
          r.read<String>('status'): r.read<int>('c'),
      },
      countryStatusCounts: {
        for (final r in countryStates)
          r.read<String>('status'): r.read<int>('c'),
      },
      orphanTravelPlaceCount: 0,
      orphanPoiCount: base.read<int>('orphan_link_count'),
      orphanMemoryCount: base.read<int>('orphan_memory_count'),
      duplicateTravelPlaceNameGroupCount: base.read<int>(
        'duplicate_user_poi_names',
      ),
      duplicateGeonameIdGroupCount: 0,
    );
  }
}
