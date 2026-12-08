import 'dart:async';
import 'dart:collection';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../performance/performance_diagnostics.dart';
import '../performance/performance_query_interceptor.dart';
import 'database_files.dart';
import 'database_integrity.dart';
// The checked-in Drift output predates VNext. Its generated database metadata
// is patched to expose only the clean V1 generated user tables until build_runner
// can regenerate this file in a Flutter-capable checkout.
import 'daos/memory_dao.dart';
import 'daos/travel_book_dao.dart';
import 'daos/trip_dao.dart';
import 'tables/tables.dart';

export '../geography/vnext/geo_models.dart' show TravelDestination;

part 'app_database.g.dart';

abstract final class UserGeographyChangeScope {
  static const int country = 1 << 0;
  static const int destination = 1 << 1;
  static const int poi = 1 << 2;
  static const int customPoi = 1 << 3;
  static const int offline = 1 << 4;

  /// Child visit evidence (POI -> destination -> country) is derived against
  /// immutable VNext parent relationships. It is a reactive generation only,
  /// never persisted as a denormalized Country/City flag.
  static const int hierarchy = 1 << 5;

  /// A memory link/date mutation can change visited/count styling at each
  /// stable geographic level, but it does not change custom-POI membership.
  static const int memoryEvidence = country | destination | poi;
  static const int all = memoryEvidence | customPoi | offline | hierarchy;
}

class UserGeographyTarget {
  final int scope;
  final String kind;
  final String id;

  const UserGeographyTarget({
    required this.scope,
    required this.kind,
    required this.id,
  });
}

class UserGeographyChange {
  final int revision;
  final int scopes;
  const UserGeographyChange(this.revision, this.scopes);

  bool affects(int mask) => (scopes & mask) != 0;
}

class _UserGeographySubjectRevision {
  final int scope;
  final int revision;

  const _UserGeographySubjectRevision({
    required this.scope,
    required this.revision,
  });
}

/// First production mutable database. The generated legacy geography types are
/// retained only as a source-compatibility ABI while presentation call sites
/// are cut over; their physical tables are intentionally not created.
@DriftDatabase(
  tables: [
    MemoryEntries,
    Photos,
    Trips,
    MemoryDrafts,
    TravelBookProjects,
    TravelBookMemorySelections,
    TravelBookPages,
    TravelBookPhotoMetrics,
  ],
  daos: [MemoryDao, TripDao, TravelBookDao],
)
class AppDatabase extends _$AppDatabase {
  static const currentSchemaVersion = 1;
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());
  AppDatabase.forTesting(super.e);
  @override
  int get schemaVersion => currentSchemaVersion;

  static bool isMalformedDatabaseError(Object error) {
    final m = error.toString().toLowerCase();
    return m.contains('database disk image is malformed') ||
        m.contains('code 11') ||
        m.contains('malformed');
  }

  static QueryExecutor _openConnection() {
    final executor = driftDatabase(name: AppDatabaseFiles.databaseName);
    return PerformanceDiagnostics.enabled
        ? executor.interceptWith(PerformanceQueryInterceptor())
        : executor;
  }

  Future<DatabaseIntegrityReport> checkIntegrity() =>
      DatabaseIntegrityChecker.checkDrift(this);

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      // Genuine user truth only.
      await m.createTable(trips);
      await customStatement(
        '''CREATE TABLE memory_entries(id TEXT NOT NULL PRIMARY KEY,poi_id TEXT,travel_place_id TEXT,trip_id TEXT REFERENCES trips(id) ON DELETE SET NULL,title TEXT,note TEXT,entry_date_time INTEGER NOT NULL,rating INTEGER)''',
      );
      await m.createTable(photos);
      await m.createTable(memoryDrafts);
      await m.createTable(travelBookProjects);
      await m.createTable(travelBookMemorySelections);
      await m.createTable(travelBookPages);
      await m.createTable(travelBookPhotoMetrics);
      await _createUserGeographyTables();
      await _createOperationTables();
      await _createUserIndexes();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys=ON');
      await customStatement('PRAGMA busy_timeout=5000');
      await customStatement('PRAGMA journal_mode=WAL');
      await customStatement('PRAGMA synchronous=NORMAL');
    },
  );

  Future<void> performIdleMaintenance({bool checkpointWal = true}) async {
    if (checkpointWal) await customStatement('PRAGMA wal_checkpoint(PASSIVE)');
  }

  final StreamController<UserGeographyChange> _userGeographyChanges =
      StreamController<UserGeographyChange>.broadcast(sync: true);
  int _userGeographyRevision = 0;
  static const int _userGeographySubjectRevisionLimit = 4096;
  final Map<int, int> _userGeographyBroadScopeRevisions = <int, int>{};
  final LinkedHashMap<String, _UserGeographySubjectRevision>
  _userGeographySubjectRevisions =
      LinkedHashMap<String, _UserGeographySubjectRevision>();

  /// Narrow post-commit revision for mutable geographic user truth.
  /// Immutable VNext package projections deliberately do not depend on it.
  int get currentUserGeographyRevision => _userGeographyRevision;

  /// Subscribes before exposing the initial revision so a commit cannot land
  /// in the gap between an initial one-shot read and the broadcast listener.
  /// This is the only stream shape Riverpod user-geo projections should watch.
  Stream<int> watchUserGeographyRevision({
    int scopes = UserGeographyChangeScope.all,
  }) {
    return Stream<int>.multi((controller) {
      final initialRevision = _userGeographyRevision;
      final subscription = _userGeographyChanges.stream.listen(
        (event) {
          if (event.affects(scopes)) controller.add(event.revision);
        },
        onError: controller.addError,
        onDone: controller.close,
      );
      controller.onCancel = () {
        unawaited(subscription.cancel());
      };
      controller.add(initialRevision);
    });
  }

  int userGeographyBroadRevisionForScope(int scopes) {
    var revision = 0;
    for (final scope in _userGeographyScopeBits) {
      if ((scopes & scope) == 0) continue;
      final candidate = _userGeographyBroadScopeRevisions[scope] ?? 0;
      if (candidate > revision) revision = candidate;
    }
    return revision;
  }

  int userGeographySubjectRevision(String kind, String id) =>
      _userGeographySubjectRevisions[_userGeographySubjectKey(kind, id)]
          ?.revision ??
      0;

  void notifyUserGeographyChanged({
    int scopes = UserGeographyChangeScope.all,
    Iterable<UserGeographyTarget> targets = const <UserGeographyTarget>[],
  }) {
    if (_userGeographyChanges.isClosed || scopes == 0) return;
    final revision = ++_userGeographyRevision;
    final normalizedTargets = <UserGeographyTarget>[
      for (final target in targets)
        if (target.id.trim().isNotEmpty && target.kind.trim().isNotEmpty)
          UserGeographyTarget(
            scope: target.scope,
            kind: target.kind.trim(),
            id: target.id.trim(),
          ),
    ];
    var targetedScopes = 0;
    for (final target in normalizedTargets) {
      if ((scopes & target.scope) == 0) continue;
      targetedScopes |= target.scope;
      final key = _userGeographySubjectKey(target.kind, target.id);
      final previous = _userGeographySubjectRevisions.remove(key);
      _userGeographySubjectRevisions[key] = _UserGeographySubjectRevision(
        // A subject such as a user POI can participate in more than one
        // reactive scope (POI state + custom-POI membership). Preserve the
        // union so LRU eviction advances every affected broad fallback and an
        // ancient cache entry cannot become valid again after its exact
        // revision is forgotten.
        scope: target.scope | (previous?.scope ?? 0),
        revision: revision,
      );
    }
    while (_userGeographySubjectRevisions.length >
        _userGeographySubjectRevisionLimit) {
      final oldestKey = _userGeographySubjectRevisions.keys.first;
      final evicted = _userGeographySubjectRevisions.remove(oldestKey);
      if (evicted == null) continue;
      // Once a per-subject revision is forgotten, all cached state in its
      // scope must observe at least that revision. Otherwise a very old cache
      // entry with subjectRevision=0 could become falsely valid again.
      for (final scope in _userGeographyScopeBits) {
        if ((evicted.scope & scope) == 0) continue;
        final current = _userGeographyBroadScopeRevisions[scope] ?? 0;
        if (evicted.revision > current) {
          _userGeographyBroadScopeRevisions[scope] = evicted.revision;
        }
      }
    }
    for (final scope in _userGeographyScopeBits) {
      if ((scopes & scope) != 0 && (targetedScopes & scope) == 0) {
        _userGeographyBroadScopeRevisions[scope] = revision;
      }
    }
    _userGeographyChanges.add(UserGeographyChange(revision, scopes));
  }

  void notifyMemoryGeographyChanged({
    String? countryId,
    String? destinationId,
    String? referencePoiId,
    String? userPoiId,
  }) {
    var scopes = 0;
    final targets = <UserGeographyTarget>[];

    void addTarget(int scope, String kind, String? rawId) {
      final id = rawId?.trim();
      if (id == null || id.isEmpty) return;
      scopes |= scope;
      targets.add(UserGeographyTarget(scope: scope, kind: kind, id: id));
    }

    // memory_geo_links intentionally stores Country ISO2 snapshots while
    // Country relation/visit identity is the catalog stable ID. Without a
    // geo_core join in AppDatabase the exact stable target is unknown here,
    // so invalidate the small Country overlay scope broadly rather than
    // pretending ISO2 is a persistent subject ID.
    if (countryId?.trim().isNotEmpty == true) {
      scopes |= UserGeographyChangeScope.country;
    }
    addTarget(
      UserGeographyChangeScope.destination,
      'destination',
      destinationId,
    );
    addTarget(UserGeographyChangeScope.poi, 'reference_poi', referencePoiId);
    addTarget(UserGeographyChangeScope.poi, 'user_poi', userPoiId);
    if (scopes != 0) {
      notifyUserGeographyChanged(scopes: scopes, targets: targets);
    }
  }

  static const List<int> _userGeographyScopeBits = <int>[
    UserGeographyChangeScope.country,
    UserGeographyChangeScope.destination,
    UserGeographyChangeScope.poi,
    UserGeographyChangeScope.customPoi,
    UserGeographyChangeScope.offline,
    UserGeographyChangeScope.hierarchy,
  ];

  static String _userGeographySubjectKey(String kind, String id) =>
      '$kind\u001f$id';

  @override
  Future<void> close() async {
    await _userGeographyChanges.close();
    await super.close();
  }

  Future<void> _createUserGeographyTables() async {
    await customStatement(
      '''CREATE TABLE geo_entity_user_relations(subject_kind TEXT NOT NULL,subject_id TEXT NOT NULL,is_favorite INTEGER NOT NULL DEFAULT 0 CHECK(is_favorite IN (0,1)),is_planned INTEGER NOT NULL DEFAULT 0 CHECK(is_planned IN (0,1)),updated_at INTEGER NOT NULL,PRIMARY KEY(subject_kind,subject_id)) WITHOUT ROWID''',
    );
    await customStatement(
      '''CREATE TABLE user_pois(id TEXT NOT NULL PRIMARY KEY,stable_id TEXT NOT NULL UNIQUE,destination_stable_id TEXT NOT NULL,country_iso2 TEXT NOT NULL,name TEXT NOT NULL,lat REAL NOT NULL CHECK(lat BETWEEN -90 AND 90),lon REAL NOT NULL CHECK(lon BETWEEN -180 AND 180),category_key TEXT NOT NULL,description TEXT,osm_type TEXT CHECK(osm_type IS NULL OR osm_type IN ('node','way','relation')),osm_id INTEGER CHECK(osm_id IS NULL OR osm_id>0),created_at INTEGER NOT NULL,updated_at INTEGER NOT NULL,CHECK((osm_type IS NULL)=(osm_id IS NULL))) WITHOUT ROWID''',
    );
    await customStatement(
      'CREATE INDEX idx_user_poi_destination ON user_pois(destination_stable_id,updated_at DESC)',
    );
    await customStatement(
      'CREATE INDEX idx_user_poi_lat_lon ON user_pois(lat,lon,id)',
    );
    await customStatement(
      '''CREATE TABLE memory_geo_links(memory_id TEXT NOT NULL PRIMARY KEY REFERENCES memory_entries(id) ON DELETE CASCADE,reference_poi_stable_id TEXT,user_poi_id TEXT REFERENCES user_pois(id) ON DELETE SET NULL,destination_stable_id TEXT NOT NULL,country_iso2 TEXT NOT NULL,snapshot_name TEXT,snapshot_lat REAL,snapshot_lon REAL,snapshot_category_key TEXT,CHECK(reference_poi_stable_id IS NULL OR user_poi_id IS NULL)) WITHOUT ROWID''',
    );
    await customStatement(
      'CREATE INDEX idx_memory_geo_reference ON memory_geo_links(reference_poi_stable_id)',
    );
    await customStatement(
      'CREATE INDEX idx_memory_geo_user_poi ON memory_geo_links(user_poi_id)',
    );
    await customStatement(
      'CREATE INDEX idx_memory_geo_destination ON memory_geo_links(destination_stable_id)',
    );
    await customStatement(
      'CREATE INDEX idx_memory_geo_country ON memory_geo_links(country_iso2)',
    );
    await customStatement(
      '''CREATE TABLE memory_draft_geo_links(draft_id TEXT NOT NULL PRIMARY KEY REFERENCES memory_drafts(id) ON DELETE CASCADE,reference_poi_stable_id TEXT,user_poi_id TEXT REFERENCES user_pois(id) ON DELETE SET NULL,destination_stable_id TEXT NOT NULL,country_iso2 TEXT NOT NULL,snapshot_name TEXT,snapshot_lat REAL,snapshot_lon REAL,snapshot_category_key TEXT,CHECK(reference_poi_stable_id IS NULL OR user_poi_id IS NULL)) WITHOUT ROWID''',
    );
    await customStatement(
      '''CREATE TABLE offline_destination_regions_vnext(logical_region_id TEXT NOT NULL PRIMARY KEY,destination_stable_id TEXT NOT NULL,destination_name_snapshot TEXT NOT NULL,bounds_json TEXT NOT NULL,bounds_hash TEXT NOT NULL,min_zoom REAL NOT NULL,max_zoom REAL NOT NULL,light_native_region_id INTEGER,dark_native_region_id INTEGER,state TEXT NOT NULL,estimated_min_bytes INTEGER NOT NULL,estimated_max_bytes INTEGER NOT NULL,actual_bytes INTEGER NOT NULL DEFAULT 0,tile_count INTEGER NOT NULL,provider TEXT NOT NULL,provider_version TEXT NOT NULL,light_style_version TEXT NOT NULL,dark_style_version TEXT NOT NULL,catalog_revision TEXT NOT NULL,created_at INTEGER NOT NULL,updated_at INTEGER NOT NULL,completed_at INTEGER,last_validated_at INTEGER,failure_code TEXT,active_theme TEXT NOT NULL DEFAULT '',theme_selection TEXT NOT NULL DEFAULT 'both',include_ideographs INTEGER NOT NULL DEFAULT 0 CHECK(include_ideographs IN (0,1))) WITHOUT ROWID''',
    );
    await customStatement(
      'CREATE INDEX idx_offline_destination_identity ON offline_destination_regions_vnext(destination_stable_id)',
    );
    await customStatement(
      'CREATE INDEX idx_offline_destination_updated ON offline_destination_regions_vnext(updated_at DESC,destination_name_snapshot)',
    );
  }

  Future<void> _createOperationTables() async {
    await customStatement(
      '''CREATE TABLE patch5_operation_journal(id TEXT NOT NULL PRIMARY KEY,kind TEXT NOT NULL,state TEXT NOT NULL,idempotency_key TEXT NOT NULL,payload_json TEXT NOT NULL,inverse_json TEXT,error_code TEXT,created_at INTEGER NOT NULL,updated_at INTEGER NOT NULL,completed_at INTEGER)''',
    );
    await customStatement(
      '''CREATE TABLE patch5_trash_entries(id TEXT NOT NULL PRIMARY KEY,operation_id TEXT NOT NULL REFERENCES patch5_operation_journal(id) ON DELETE CASCADE,entity_kind TEXT NOT NULL,entity_id TEXT NOT NULL,snapshot_json TEXT NOT NULL,trashed_at INTEGER NOT NULL,purge_after INTEGER NOT NULL,restored_at INTEGER)''',
    );
    await customStatement(
      '''CREATE TABLE patch5_visit_records(id TEXT NOT NULL PRIMARY KEY,subject_kind TEXT NOT NULL,subject_id TEXT NOT NULL,source TEXT NOT NULL,visited_at INTEGER NOT NULL,created_at INTEGER NOT NULL,updated_at INTEGER NOT NULL,deleted_at INTEGER)''',
    );
    await customStatement(
      '''CREATE TABLE patch5_media_assets(id TEXT NOT NULL PRIMARY KEY,original_path TEXT NOT NULL UNIQUE,state TEXT NOT NULL DEFAULT 'active',created_at INTEGER NOT NULL,updated_at INTEGER NOT NULL,last_verified_at INTEGER)''',
    );
    await customStatement(
      '''CREATE TABLE patch5_media_references(asset_id TEXT NOT NULL REFERENCES patch5_media_assets(id) ON DELETE CASCADE,owner_kind TEXT NOT NULL,owner_id TEXT NOT NULL,role TEXT NOT NULL,created_at INTEGER NOT NULL,PRIMARY KEY(asset_id,owner_kind,owner_id,role))''',
    );
    await customStatement(
      '''CREATE TABLE patch5_media_derivatives(id TEXT NOT NULL PRIMARY KEY,asset_id TEXT NOT NULL REFERENCES patch5_media_assets(id) ON DELETE CASCADE,derivative_kind TEXT NOT NULL,path TEXT NOT NULL UNIQUE,state TEXT NOT NULL DEFAULT 'ready',created_at INTEGER NOT NULL,updated_at INTEGER NOT NULL)''',
    );
  }

  Future<void> _createUserIndexes() async {
    await customStatement(
      'CREATE INDEX idx_memory_feed_date ON memory_entries(entry_date_time DESC,id DESC)',
    );
    await customStatement(
      'CREATE INDEX idx_memory_feed_rating ON memory_entries(rating DESC,entry_date_time DESC,id DESC)',
    );
    await customStatement(
      'CREATE INDEX idx_memory_trip ON memory_entries(trip_id)',
    );
    await customStatement(
      'CREATE INDEX idx_photos_memory_created ON photos(memory_entry_id,created_at,id)',
    );
    await customStatement(
      "CREATE UNIQUE INDEX idx_photos_fingerprint_unique ON photos(exif_data) WHERE exif_data LIKE 'memory_map_photo_%'",
    );
    await customStatement(
      'CREATE INDEX idx_trips_created_at ON trips(created_at)',
    );
    await customStatement(
      'CREATE INDEX idx_tb_projects_trip ON travel_book_projects(source_trip_id)',
    );
    await customStatement(
      'CREATE INDEX idx_tb_projects_status ON travel_book_projects(status)',
    );
    await customStatement(
      'CREATE INDEX idx_tb_selections_project ON travel_book_memory_selections(project_id)',
    );
    await customStatement(
      'CREATE INDEX idx_tb_pages_project ON travel_book_pages(project_id)',
    );
    await customStatement(
      'CREATE INDEX idx_tb_pages_order ON travel_book_pages(project_id,page_number)',
    );
    await customStatement(
      "CREATE UNIQUE INDEX idx_patch5_operation_idempotency ON patch5_operation_journal(idempotency_key) WHERE state IN ('created','prepared','executing','filesStaged','databaseCommitted','committed','undoPending','undoing','recoveryRequired')",
    );
    await customStatement(
      "CREATE INDEX idx_patch5_operation_recovery_state ON patch5_operation_journal(state) WHERE state IN ('created','prepared','executing','filesStaged','databaseCommitted','committed','undoPending','undoing','recoveryRequired')",
    );
    await customStatement(
      'CREATE INDEX idx_patch5_trash_active ON patch5_trash_entries(entity_kind,entity_id,restored_at,purge_after)',
    );
    await customStatement(
      'CREATE INDEX idx_patch5_visit_subject ON patch5_visit_records(subject_kind,subject_id,deleted_at,visited_at)',
    );
    await customStatement(
      'CREATE INDEX idx_patch5_media_reference_owner ON patch5_media_references(owner_kind,owner_id)',
    );
  }
}
