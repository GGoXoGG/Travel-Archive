import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../database/database_failure.dart';
import '../media/media_reference_store.dart';
import '../operations/reversible_operation.dart';
import '../../features/travel_book_v2/application/travel_book_media_reference_service.dart';
import 'backup_archive_policy.dart';

/// Result of an additive backup import.
///
/// The import never replaces the live database. Existing rows remain
/// authoritative, incoming rows are merged into them, and duplicate entities
/// are mapped to one canonical target.
class BackupMergeReport {
  final int userPoisAdded;
  final int tripsAdded;
  final int memoriesAdded;
  final int photosAdded;
  final int travelBooksAdded;
  final int visitsAdded;
  final int duplicatesSkipped;

  const BackupMergeReport({
    this.userPoisAdded = 0,
    this.tripsAdded = 0,
    this.memoriesAdded = 0,
    this.photosAdded = 0,
    this.travelBooksAdded = 0,
    this.visitsAdded = 0,
    this.duplicatesSkipped = 0,
  });
}

/// Additively merges a fully staged and validated Travel Archive backup into the
/// current database.
///
/// Architecture:
///  * the live Drift database stays open and remains the single source of truth;
///  * incoming SQLite is opened read-only;
///  * media is copied under content-addressed names before the DB transaction;
///  * every relationship is remapped through canonical identity maps;
///  * all relational writes commit in one Drift transaction;
///  * copied files are deleted when the transaction fails;
///  * a repeated import converges to the same rows instead of multiplying data.
class BackupMergeService {
  // Legacy builds could have stored an internal content token in exif_data.
  // Read it for backward compatibility, but never write technical metadata
  // into the user's EXIF field.
  static const _legacyPhotoTokenPrefix = 'memory_map_photo_sha256:';
  static const _photoTokenPrefix = _legacyPhotoTokenPrefix;
  static const _importFilePrefix = 'import_';

  final AppDatabase _database;
  final Directory _appDirectory;
  final String _archiveFingerprint;
  final void Function(String status, double progress)? _onProgress;
  final OperationCancellationToken? _cancellationToken;

  BackupMergeService({
    required AppDatabase database,
    required Directory appDirectory,
    required String archiveFingerprint,
    void Function(String status, double progress)? onProgress,
    OperationCancellationToken? cancellationToken,
  }) : _database = database,
       _appDirectory = appDirectory,
       _archiveFingerprint = archiveFingerprint,
       _onProgress = onProgress,
       _cancellationToken = cancellationToken;

  Future<BackupMergeReport> merge({
    required File incomingDatabase,
    required Directory stagedPhotosDirectory,
    required Directory stagedThumbnailsDirectory,
  }) async {
    sqlite.Database? source;
    final copiedFiles = <File>[];
    var relationalCommitCompleted = false;
    try {
      _throwIfCancelled();
      _progress('Preparing additive import...', 0.02);
      source = sqlite.sqlite3.open(
        incomingDatabase.path,
        mode: sqlite.OpenMode.readOnly,
      );
      source.execute('PRAGMA foreign_keys = ON');

      final media = await _MediaImportPlan.prepare(
        liveDatabase: _database,
        appDirectory: _appDirectory,
        stagedPhotosDirectory: stagedPhotosDirectory,
        stagedThumbnailsDirectory: stagedThumbnailsDirectory,
        importedFilePrefix: _importFilePrefix,
        cancellationToken: _cancellationToken,
        onProgress: (value) =>
            _progress('Checking backup media...', 0.04 + (value * 0.18)),
      );
      copiedFiles.addAll(media.newlyCopiedFiles);
      _throwIfCancelled();

      late BackupMergeReport report;
      await _database.transaction(() async {
        final context = _MergeContext(
          live: _database,
          source: source!,
          archiveFingerprint: _archiveFingerprint,
          media: media,
        );

        _throwIfCancelled();
        _progress('Merging user places and state...', 0.24);
        await context.mergeUserPois();
        await context.mergeGeoEntityRelations();

        _throwIfCancelled();
        _progress('Merging trips and memories...', 0.46);
        await context.mergeTrips();
        await context.prepareMemoryIdentityFromPhotos();
        await context.mergeMemories();
        await context.mergePhotos();
        await context.mergeMemoryGeoLinks();

        _throwIfCancelled();
        _progress('Merging visits and drafts...', 0.68);
        await context.mergeVisitRecords();
        await context.mergeMemoryDraft();
        await context.mergeMemoryDraftGeoLinks();
        await context.mergeOfflineDestinationRegions();

        _throwIfCancelled();
        _progress('Merging Travel Books...', 0.82);
        await context.mergeTravelBooks();
        await context.rebuildImportedMediaReferences();

        _throwIfCancelled();
        _progress('Verifying merged data...', 0.94);
        await context.verifyLiveIntegrity();

        report = context.report;
      });
      relationalCommitCompleted = true;

      await media.removeUnusedCopiedFiles();
      try {
        _notifyAllMutableTables();
      } catch (_) {
        // The transaction is already committed and Drift's generated tables
        // have normal write notifications. A manual raw-table notification is
        // best-effort and must never roll a successful import back logically
        // or cause its committed media to be deleted.
      }
      _progress('Backup merged successfully.', 1.0);
      return report;
    } catch (_) {
      if (!relationalCommitCompleted) {
        for (final file in copiedFiles.reversed) {
          try {
            if (await file.exists()) await file.delete();
          } catch (_) {
            // A content-addressed orphan is safe and can be removed by startup
            // maintenance. Never hide the primary merge failure.
          }
        }
      }
      rethrow;
    } finally {
      source?.close();
    }
  }

  void _notifyAllMutableTables() {
    _database.notifyUserGeographyChanged();
    _database.notifyUpdates({
      TableUpdate.onTable(_database.trips),
      TableUpdate.onTable(_database.memoryEntries),
      TableUpdate.onTable(_database.photos),
      TableUpdate.onTable(_database.memoryDrafts),
      TableUpdate.onTable(_database.travelBookProjects),
      TableUpdate.onTable(_database.travelBookMemorySelections),
      TableUpdate.onTable(_database.travelBookPages),
      TableUpdate.onTable(_database.travelBookPhotoMetrics),
      TableUpdate('geo_entity_user_relations', kind: UpdateKind.update),
      TableUpdate('user_pois', kind: UpdateKind.update),
      TableUpdate('memory_geo_links', kind: UpdateKind.update),
      TableUpdate('memory_draft_geo_links', kind: UpdateKind.update),
      TableUpdate('offline_destination_regions_vnext', kind: UpdateKind.update),
      TableUpdate('patch5_visit_records', kind: UpdateKind.update),
      TableUpdate('patch5_media_assets', kind: UpdateKind.update),
      TableUpdate('patch5_media_references', kind: UpdateKind.update),
      TableUpdate('patch5_media_derivatives', kind: UpdateKind.update),
    });
  }

  void _throwIfCancelled() => _cancellationToken?.throwIfCancelled();

  void _progress(String status, double progress) {
    try {
      _onProgress?.call(status, progress.clamp(0.0, 1.0).toDouble());
    } catch (_) {
      // UI observers are not part of import correctness.
    }
  }

  /// Removes only unreferenced content-addressed files created by an
  /// interrupted additive import. Existing user files are never touched.
  static Future<int> cleanupOrphanedImportFiles({
    required AppDatabase database,
    required Directory appDirectory,
  }) async {
    final referenced = <String>{};
    for (final row in await database.customSelect('''
      SELECT local_path AS path FROM photos
      UNION SELECT thumbnail_path AS path FROM photos WHERE thumbnail_path IS NOT NULL
      UNION SELECT cover_photo_path AS path FROM trips WHERE cover_photo_path IS NOT NULL
      UNION SELECT original_path AS path FROM patch5_media_assets
      UNION SELECT path FROM patch5_media_derivatives
    ''').get()) {
      final value = row.readNullable<String>('path');
      if (value != null && value.trim().isNotEmpty) {
        referenced.add(p.normalize(p.absolute(value)));
      }
    }

    var removed = 0;
    for (final child in const <String>[
      BackupArchivePolicy.photosDirectory,
      BackupArchivePolicy.thumbnailsDirectory,
    ]) {
      final directory = Directory(p.join(appDirectory.path, child));
      if (!await directory.exists()) continue;
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File ||
            !p.basename(entity.path).startsWith(_importFilePrefix)) {
          continue;
        }
        final normalized = p.normalize(p.absolute(entity.path));
        if (referenced.contains(normalized)) continue;
        try {
          await entity.delete();
          removed += 1;
        } catch (_) {
          // Retry on the next maintenance pass.
        }
      }
    }
    return removed;
  }
}

class _MergeContext {
  final AppDatabase live;
  final sqlite.Database source;
  final String archiveFingerprint;
  final _MediaImportPlan media;

  final Map<String, String> userPoiIds = <String, String>{};
  final Map<String, String> tripIds = <String, String>{};
  final Map<String, String> memoryIds = <String, String>{};
  final Map<String, String> photoIds = <String, String>{};
  final Map<String, String> projectIds = <String, String>{};

  int userPoisAdded = 0;
  int tripsAdded = 0;
  int memoriesAdded = 0;
  int photosAdded = 0;
  int travelBooksAdded = 0;
  int visitsAdded = 0;
  int duplicatesSkipped = 0;

  final Map<String, String> _incomingPhotoHashById = <String, String>{};
  final Map<String, Set<String>> _incomingDuplicatePhotoIds =
      <String, Set<String>>{};
  final Map<String, Set<String>> _memoryIdsByPhotoHash =
      <String, Set<String>>{};

  _MergeContext({
    required this.live,
    required this.source,
    required this.archiveFingerprint,
    required this.media,
  });

  BackupMergeReport get report => BackupMergeReport(
    userPoisAdded: userPoisAdded,
    tripsAdded: tripsAdded,
    memoriesAdded: memoriesAdded,
    photosAdded: photosAdded,
    travelBooksAdded: travelBooksAdded,
    visitsAdded: visitsAdded,
    duplicatesSkipped: duplicatesSkipped,
  );

  // Portable object identity takes precedence over similar content. Legacy
  // packs without UUIDs retain their existing heuristic deduplication. File
  // bytes may still be reused without collapsing distinct logical photo rows.
  static bool _hasPortableIdentity(String id) =>
      Uuid.isValidUUID(fromString: id);

  Future<void> mergeUserPois() async {
    if (!_sourceTableExists('user_pois')) return;
    final liveRows = await _liveRows('user_pois');
    final byId = <String, Map<String, Object?>>{
      for (final row in liveRows) row['id'] as String: row,
    };
    final byStableId = <String, Map<String, Object?>>{
      for (final row in liveRows) row['stable_id'] as String: row,
    };
    for (final row in _sourceRows('user_pois')) {
      final sourceId = row['id'] as String;
      final stableId = row['stable_id'] as String;
      final existing = byStableId[stableId];
      if (existing != null) {
        final targetId = existing['id'] as String;
        userPoiIds[sourceId] = targetId;
        if (_int(row['updated_at']) > _int(existing['updated_at'])) {
          await live.customStatement(
            '''UPDATE user_pois SET
                 destination_stable_id=?, country_iso2=?, name=?, lat=?, lon=?,
                 category_key=?, description=?, osm_type=?, osm_id=?, updated_at=?
               WHERE id=?''',
            [
              row['destination_stable_id'],
              row['country_iso2'],
              row['name'],
              row['lat'],
              row['lon'],
              row['category_key'],
              row['description'],
              row['osm_type'],
              row['osm_id'],
              row['updated_at'],
              targetId,
            ],
          );
        }
        duplicatesSkipped += 1;
        continue;
      }
      final targetId = byId.containsKey(sourceId)
          ? _stableImportedId('user_poi', sourceId)
          : sourceId;
      final inserted = <String, Object?>{...row, 'id': targetId};
      await _insert('user_pois', inserted);
      userPoiIds[sourceId] = targetId;
      byId[targetId] = inserted;
      byStableId[stableId] = inserted;
      userPoisAdded += 1;
    }
  }

  Future<void> mergeGeoEntityRelations() async {
    if (!_sourceTableExists('geo_entity_user_relations')) return;
    for (final row in _sourceRows('geo_entity_user_relations')) {
      final kind = _text(row['subject_kind']) ?? '';
      final sourceId = _text(row['subject_id']) ?? '';
      if (kind.isEmpty || sourceId.isEmpty) continue;
      final subjectId = kind == 'user_poi'
          ? (userPoiIds[sourceId] ?? sourceId)
          : sourceId;
      await live.customStatement(
        '''INSERT INTO geo_entity_user_relations
             (subject_kind,subject_id,is_favorite,is_planned,updated_at)
           VALUES(?,?,?,?,?)
           ON CONFLICT(subject_kind,subject_id) DO UPDATE SET
             is_favorite=CASE WHEN excluded.updated_at>=updated_at
                              THEN excluded.is_favorite ELSE is_favorite END,
             is_planned=CASE WHEN excluded.updated_at>=updated_at
                             THEN excluded.is_planned ELSE is_planned END,
             updated_at=MAX(updated_at,excluded.updated_at)''',
        [
          kind,
          subjectId,
          row['is_favorite'],
          row['is_planned'],
          row['updated_at'],
        ],
      );
    }
  }

  Future<void> mergeMemoryGeoLinks() async {
    if (!_sourceTableExists('memory_geo_links')) return;
    for (final row in _sourceRows('memory_geo_links')) {
      final sourceMemoryId = _text(row['memory_id']);
      if (sourceMemoryId == null) continue;
      final memoryId = memoryIds[sourceMemoryId];
      if (memoryId == null) continue;
      final sourceUserPoi = _text(row['user_poi_id']);
      final userPoiId = sourceUserPoi == null
          ? null
          : (userPoiIds[sourceUserPoi] ?? sourceUserPoi);
      await live.customStatement(
        '''INSERT INTO memory_geo_links
             (memory_id,reference_poi_stable_id,user_poi_id,destination_stable_id,
              country_iso2,snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
           VALUES(?,?,?,?,?,?,?,?,?)
           ON CONFLICT(memory_id) DO UPDATE SET
             reference_poi_stable_id=COALESCE(memory_geo_links.reference_poi_stable_id,excluded.reference_poi_stable_id),
             user_poi_id=COALESCE(memory_geo_links.user_poi_id,excluded.user_poi_id),
             destination_stable_id=excluded.destination_stable_id,
             country_iso2=excluded.country_iso2,
             snapshot_name=COALESCE(memory_geo_links.snapshot_name,excluded.snapshot_name),
             snapshot_lat=COALESCE(memory_geo_links.snapshot_lat,excluded.snapshot_lat),
             snapshot_lon=COALESCE(memory_geo_links.snapshot_lon,excluded.snapshot_lon),
             snapshot_category_key=COALESCE(memory_geo_links.snapshot_category_key,excluded.snapshot_category_key)''',
        [
          memoryId,
          row['reference_poi_stable_id'],
          userPoiId,
          row['destination_stable_id'],
          row['country_iso2'],
          row['snapshot_name'],
          row['snapshot_lat'],
          row['snapshot_lon'],
          row['snapshot_category_key'],
        ],
      );
    }
  }

  Future<void> mergeMemoryDraftGeoLinks() async {
    if (!_sourceTableExists('memory_draft_geo_links')) return;
    final incoming = _sourceRows('memory_draft_geo_links');
    if (incoming.isEmpty) return;
    for (final row in incoming) {
      final draftId = _text(row['draft_id']);
      if (draftId == null ||
          !await _rowExists('memory_drafts', 'id', draftId)) {
        continue;
      }
      final sourceUserPoi = _text(row['user_poi_id']);
      final userPoiId = sourceUserPoi == null
          ? null
          : (userPoiIds[sourceUserPoi] ?? sourceUserPoi);
      await live.customStatement(
        '''INSERT INTO memory_draft_geo_links
             (draft_id,reference_poi_stable_id,user_poi_id,destination_stable_id,
              country_iso2,snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
           VALUES(?,?,?,?,?,?,?,?,?)
           ON CONFLICT(draft_id) DO UPDATE SET
             reference_poi_stable_id=excluded.reference_poi_stable_id,
             user_poi_id=excluded.user_poi_id,
             destination_stable_id=excluded.destination_stable_id,
             country_iso2=excluded.country_iso2,
             snapshot_name=excluded.snapshot_name,
             snapshot_lat=excluded.snapshot_lat,
             snapshot_lon=excluded.snapshot_lon,
             snapshot_category_key=excluded.snapshot_category_key''',
        [
          draftId,
          row['reference_poi_stable_id'],
          userPoiId,
          row['destination_stable_id'],
          row['country_iso2'],
          row['snapshot_name'],
          row['snapshot_lat'],
          row['snapshot_lon'],
          row['snapshot_category_key'],
        ],
      );
    }
  }

  Future<void> mergeOfflineDestinationRegions() async {
    if (!_sourceTableExists('offline_destination_regions_vnext')) return;
    for (final row in _sourceRows('offline_destination_regions_vnext')) {
      final id = _text(row['logical_region_id']);
      if (id == null) continue;
      final existing = await live
          .customSelect(
            'SELECT updated_at FROM offline_destination_regions_vnext WHERE logical_region_id=?',
            variables: [Variable.withString(id)],
          )
          .getSingleOrNull();
      if (existing == null) {
        await _insert('offline_destination_regions_vnext', row);
      } else if (_int(row['updated_at']) > existing.read<int>('updated_at')) {
        final columns = row.keys
            .where((key) => key != 'logical_region_id')
            .toList();
        await live.customStatement(
          'UPDATE offline_destination_regions_vnext SET ${columns.map((c) => '$c=?').join(',')} WHERE logical_region_id=?',
          [...columns.map((c) => row[c]), id],
        );
      } else {
        duplicatesSkipped += 1;
      }
    }
  }

  Future<void> mergeTrips() async {
    if (!_sourceTableExists('trips')) return;
    final liveRows = await _liveRows('trips');
    final byId = <String, Map<String, Object?>>{
      for (final row in liveRows) row['id'] as String: row,
    };
    final byIdentity = <String, Map<String, Object?>>{
      for (final row in liveRows) _tripIdentity(row): row,
    };
    for (final row in _sourceRows('trips')) {
      final sourceId = row['id'] as String;
      final match =
          byId[sourceId] ??
          (_hasPortableIdentity(sourceId)
              ? null
              : byIdentity[_tripIdentity(row)]);
      if (match != null) {
        final targetId = match['id'] as String;
        tripIds[sourceId] = targetId;
        final incomingCover = media.resolvePhotoPath(
          _text(row['cover_photo_path']),
        );
        if (_text(match['cover_photo_path']) == null && incomingCover != null) {
          await live.customStatement(
            'UPDATE trips SET cover_photo_path = ? WHERE id = ?',
            [incomingCover, targetId],
          );
          media.markUsed(incomingCover);
        }
        duplicatesSkipped += 1;
        continue;
      }
      final targetId = byId.containsKey(sourceId)
          ? _stableImportedId('trip', sourceId)
          : sourceId;
      tripIds[sourceId] = targetId;
      final cover = media.resolvePhotoPath(_text(row['cover_photo_path']));
      final inserted = <String, Object?>{
        ...row,
        'id': targetId,
        'cover_photo_path': cover,
      };
      await _insert('trips', inserted);
      if (cover != null) media.markUsed(cover);
      byId[targetId] = inserted;
      byIdentity[_tripIdentity(inserted)] = inserted;
      tripsAdded += 1;
    }
  }

  Future<void> prepareMemoryIdentityFromPhotos() async {
    if (!_sourceTableExists('photos')) return;
    final livePhotos = await _liveRows('photos');
    final liveByToken = <String, List<Map<String, Object?>>>{};
    final liveCandidatesBySize = <int, List<Map<String, Object?>>>{};
    for (final row in livePhotos) {
      final token = _text(row['exif_data']);
      if (token != null &&
          token.startsWith(BackupMergeService._legacyPhotoTokenPrefix)) {
        liveByToken.putIfAbsent(token, () => []).add(row);
        final hash = token.substring(
          BackupMergeService._legacyPhotoTokenPrefix.length,
        );
        final memoryId = _text(row['memory_entry_id']);
        if (hash.isNotEmpty && memoryId != null) {
          _memoryIdsByPhotoHash
              .putIfAbsent(hash, () => <String>{})
              .add(memoryId);
        }
      }
      final path = _text(row['local_path']);
      if (path == null) continue;
      try {
        final file = File(path);
        if (!await file.exists()) continue;
        final size = await file.length();
        liveCandidatesBySize.putIfAbsent(size, () => []).add(row);
      } catch (_) {
        // A missing/broken historic file is not a duplicate candidate.
      }
    }

    final hashedLivePaths = <String, String>{};
    for (final row in _sourceRows('photos')) {
      final sourceId = row['id'] as String;
      final staged = media.stagedPhotoFor(_text(row['local_path']));
      if (staged == null || !await staged.exists()) continue;
      final hash = await _sha256File(staged);
      _incomingPhotoHashById[sourceId] = hash;
      final token = BackupMergeService._legacyPhotoTokenPrefix + hash;
      final duplicateIds = <String>{
        for (final duplicate in liveByToken[token] ?? const [])
          duplicate['id'] as String,
      };
      final candidates =
          liveCandidatesBySize[await staged.length()] ?? const [];
      for (final candidate in candidates) {
        final path = _text(candidate['local_path']);
        if (path == null) continue;
        final candidateHash = hashedLivePaths[path] ??= await _safeHash(path);
        if (candidateHash == hash) {
          duplicateIds.add(candidate['id'] as String);
          final memoryId = _text(candidate['memory_entry_id']);
          if (memoryId != null) {
            _memoryIdsByPhotoHash
                .putIfAbsent(hash, () => <String>{})
                .add(memoryId);
          }
        }
      }
      if (duplicateIds.isNotEmpty) {
        _incomingDuplicatePhotoIds[sourceId] = duplicateIds;
      }
    }
  }

  Future<void> mergeMemories() async {
    if (!_sourceTableExists('memory_entries')) return;
    final liveRows = await _liveRows('memory_entries');
    final byId = <String, Map<String, Object?>>{
      for (final row in liveRows) row['id'] as String: row,
    };
    final byExactIdentity = <String, Map<String, Object?>>{
      for (final row in liveRows) _memoryIdentity(row): row,
    };

    final incomingPhotosByMemory = <String, List<Map<String, Object?>>>{};
    if (_sourceTableExists('photos')) {
      for (final photo in _sourceRows('photos')) {
        incomingPhotosByMemory
            .putIfAbsent(photo['memory_entry_id'] as String, () => [])
            .add(photo);
      }
    }

    for (final row in _sourceRows('memory_entries')) {
      final sourceId = row['id'] as String;
      final mapped = <String, Object?>{
        ...row,
        'poi_id': null,
        'travel_place_id': null,
        'trip_id': _mapNullable(tripIds, row['trip_id']),
      };
      Map<String, Object?>? match = byId[sourceId];
      if (!_hasPortableIdentity(sourceId)) {
        match ??= byExactIdentity[_memoryIdentity(mapped)];
      }
      if (match == null && !_hasPortableIdentity(sourceId)) {
        final duplicateMemoryIds = <String>{};
        for (final photo in incomingPhotosByMemory[sourceId] ?? const []) {
          final hash = _incomingPhotoHashById[photo['id'] as String];
          if (hash == null) continue;
          duplicateMemoryIds.addAll(
            _memoryIdsByPhotoHash[hash] ?? const <String>{},
          );
        }
        final compatibleCandidates = duplicateMemoryIds
            .map((id) => byId[id])
            .whereType<Map<String, Object?>>()
            .where((candidate) => _memoryRowsCompatible(candidate, mapped))
            .toList(growable: false);
        if (compatibleCandidates.length == 1) {
          match = compatibleCandidates.single;
        }
      }

      if (match != null) {
        final targetId = match['id'] as String;
        memoryIds[sourceId] = targetId;
        await live.customStatement(
          '''
          UPDATE memory_entries SET
            poi_id = COALESCE(poi_id, ?),
            travel_place_id = COALESCE(travel_place_id, ?),
            trip_id = COALESCE(trip_id, ?),
            title = CASE WHEN title IS NULL OR trim(title) = '' THEN ? ELSE title END,
            note = CASE WHEN note IS NULL OR trim(note) = '' THEN ? ELSE note END,
            rating = COALESCE(rating, ?)
          WHERE id = ?
        ''',
          [
            mapped['poi_id'],
            mapped['travel_place_id'],
            mapped['trip_id'],
            mapped['title'],
            mapped['note'],
            mapped['rating'],
            targetId,
          ],
        );
        duplicatesSkipped += 1;
        _registerMemoryPhotoHashes(
          sourceMemoryId: sourceId,
          targetMemoryId: targetId,
          incomingPhotosByMemory: incomingPhotosByMemory,
        );
        continue;
      }

      final targetId = byId.containsKey(sourceId)
          ? _stableImportedId('memory', sourceId)
          : sourceId;
      memoryIds[sourceId] = targetId;
      final inserted = <String, Object?>{...mapped, 'id': targetId};
      await _insert('memory_entries', inserted);
      byId[targetId] = inserted;
      byExactIdentity[_memoryIdentity(inserted)] = inserted;
      _registerMemoryPhotoHashes(
        sourceMemoryId: sourceId,
        targetMemoryId: targetId,
        incomingPhotosByMemory: incomingPhotosByMemory,
      );
      memoriesAdded += 1;
    }
  }

  void _registerMemoryPhotoHashes({
    required String sourceMemoryId,
    required String targetMemoryId,
    required Map<String, List<Map<String, Object?>>> incomingPhotosByMemory,
  }) {
    for (final photo in incomingPhotosByMemory[sourceMemoryId] ?? const []) {
      final hash = _incomingPhotoHashById[photo['id'] as String];
      if (hash == null) continue;
      _memoryIdsByPhotoHash
          .putIfAbsent(hash, () => <String>{})
          .add(targetMemoryId);
    }
  }

  Future<void> mergePhotos() async {
    if (!_sourceTableExists('photos')) return;
    final liveRows = await _liveRows('photos');
    final byId = <String, Map<String, Object?>>{
      for (final row in liveRows) row['id'] as String: row,
    };
    final byContentHash = <String, List<Map<String, Object?>>>{};
    for (final row in liveRows) {
      final token = _text(row['exif_data']);
      if (token != null &&
          token.startsWith(BackupMergeService._legacyPhotoTokenPrefix)) {
        final hash = token.substring(
          BackupMergeService._legacyPhotoTokenPrefix.length,
        );
        if (hash.isNotEmpty) {
          byContentHash
              .putIfAbsent(hash, () => <Map<String, Object?>>[])
              .add(row);
        }
      }
    }

    for (final row in _sourceRows('photos')) {
      final sourceId = row['id'] as String;
      final targetMemoryId = memoryIds[row['memory_entry_id'] as String];
      if (targetMemoryId == null) continue;
      final hash = _incomingPhotoHashById[sourceId];
      final duplicateIds =
          _incomingDuplicatePhotoIds[sourceId] ?? const <String>{};
      final duplicateRows = <Map<String, Object?>>[];
      for (final duplicateId in duplicateIds) {
        final duplicate = byId[duplicateId];
        if (duplicate != null) duplicateRows.add(duplicate);
      }
      Map<String, Object?>? sameMemoryDuplicate;
      for (final candidate in duplicateRows) {
        if (candidate['memory_entry_id'] == targetMemoryId) {
          sameMemoryDuplicate = candidate;
          break;
        }
      }
      final idMatch = byId[sourceId];
      Map<String, Object?>? contentMatch;
      if (hash != null) {
        for (final candidate
            in byContentHash[hash] ?? const <Map<String, Object?>>[]) {
          if (candidate['memory_entry_id'] == targetMemoryId) {
            contentMatch = candidate;
            break;
          }
        }
      }
      final idMatchHasSameContent =
          idMatch != null && duplicateIds.contains(idMatch['id']);
      final match = _hasPortableIdentity(sourceId)
          ? idMatch
          : sameMemoryDuplicate ??
                (idMatchHasSameContent &&
                        idMatch['memory_entry_id'] == targetMemoryId
                    ? idMatch
                    : null) ??
                contentMatch;
      if (match != null) {
        photoIds[sourceId] = match['id'] as String;
        media.markUsed(_text(match['local_path']));
        media.markUsed(_text(match['thumbnail_path']));
        duplicatesSkipped += 1;
        continue;
      }

      final physicalDuplicate = duplicateRows.isNotEmpty
          ? duplicateRows.first
          : (hash == null || (byContentHash[hash]?.isEmpty ?? true)
                ? null
                : byContentHash[hash]!.first);
      final targetId = byId.containsKey(sourceId)
          ? _stableImportedId('photo', sourceId)
          : sourceId;
      final localPath = physicalDuplicate == null
          ? media.resolvePhotoPath(_text(row['local_path']))
          : _text(physicalDuplicate['local_path']);
      if (localPath == null) continue;
      final thumbnailPath = physicalDuplicate == null
          ? media.resolveThumbnailPath(_text(row['thumbnail_path']))
          : _text(physicalDuplicate['thumbnail_path']);
      final inserted = <String, Object?>{
        ...row,
        'id': targetId,
        'memory_entry_id': targetMemoryId,
        'local_path': localPath,
        'thumbnail_path': thumbnailPath,
        // Preserve the backup's real EXIF payload. Content identity belongs to
        // the import plan, not to a user metadata column.
        'exif_data': row['exif_data'],
      };
      await _insert('photos', inserted);
      media.markUsed(localPath);
      media.markUsed(thumbnailPath);
      photoIds[sourceId] = targetId;
      byId[targetId] = inserted;
      if (hash != null) {
        byContentHash
            .putIfAbsent(hash, () => <Map<String, Object?>>[])
            .add(inserted);
      }
      if (physicalDuplicate != null) {
        duplicatesSkipped += 1; // The physical bytes were reused safely.
      }
      photosAdded += 1;
    }
  }

  Future<void> mergeVisitRecords() async {
    if (!_sourceTableExists('patch5_visit_records') ||
        !await _liveTableExists('patch5_visit_records')) {
      return;
    }
    for (final row in _sourceRows('patch5_visit_records')) {
      final kind = row['subject_kind'] as String;
      final sourceSubject = row['subject_id'] as String;
      final mappedSubject = switch (kind) {
        'country' => sourceSubject,
        'place' => sourceSubject,
        'destination' => sourceSubject,
        'poi' => userPoiIds[sourceSubject] ?? sourceSubject,
        'reference_poi' => sourceSubject,
        'user_poi' => userPoiIds[sourceSubject] ?? sourceSubject,
        _ => sourceSubject,
      };
      final portableId = row['id'] as String;
      if (_hasPortableIdentity(portableId)) {
        if (await _rowExists('patch5_visit_records', 'id', portableId)) {
          duplicatesSkipped += 1;
        } else {
          await _insert('patch5_visit_records', {
            ...row,
            'subject_id': mappedSubject,
          });
          visitsAdded += 1;
        }
        continue;
      }
      final deletedAt = row['deleted_at'];
      final existing = deletedAt == null
          ? await live
                .customSelect(
                  '''
              SELECT id FROM patch5_visit_records
              WHERE subject_kind = ? AND subject_id = ? AND source = ?
                AND visited_at = ? AND deleted_at IS NULL
              LIMIT 1
            ''',
                  variables: [
                    Variable.withString(kind),
                    Variable.withString(mappedSubject),
                    Variable.withString(row['source'] as String),
                    Variable.withInt(_int(row['visited_at'])),
                  ],
                )
                .getSingleOrNull()
          : await live
                .customSelect(
                  '''
              SELECT id FROM patch5_visit_records
              WHERE subject_kind = ? AND subject_id = ? AND source = ?
                AND visited_at = ? AND deleted_at = ?
              LIMIT 1
            ''',
                  variables: [
                    Variable.withString(kind),
                    Variable.withString(mappedSubject),
                    Variable.withString(row['source'] as String),
                    Variable.withInt(_int(row['visited_at'])),
                    Variable.withInt(_int(deletedAt)),
                  ],
                )
                .getSingleOrNull();
      if (existing != null) {
        duplicatesSkipped += 1;
        continue;
      }
      final sourceId = row['id'] as String;
      final idExists = await _rowExists('patch5_visit_records', 'id', sourceId);
      await _insert('patch5_visit_records', {
        ...row,
        'id': idExists ? _stableImportedId('visit', sourceId) : sourceId,
        'subject_id': mappedSubject,
      });
      visitsAdded += 1;
    }
  }

  Future<void> mergeMemoryDraft() async {
    if (!_sourceTableExists('memory_drafts')) return;
    final current = await _liveRows('memory_drafts');
    if (current.isNotEmpty) return;
    final incoming = _sourceRows('memory_drafts');
    if (incoming.isEmpty) return;
    final row = incoming.reduce(
      (a, b) => _int(a['updated_at']) >= _int(b['updated_at']) ? a : b,
    );
    await _insert('memory_drafts', {
      ...row,
      'poi_id': null,
      'place_id': null,
      'country_id': null,
      'trip_id': _mapNullable(tripIds, row['trip_id']),
      'photo_temp_paths_json': null,
    });
  }

  Future<void> mergeTravelBooks() async {
    if (!_sourceTableExists('travel_book_projects')) return;
    final liveProjects = await _liveRows('travel_book_projects');
    final byId = <String, Map<String, Object?>>{
      for (final row in liveProjects) row['id'] as String: row,
    };
    final byIdentity = <String, Map<String, Object?>>{
      for (final row in liveProjects) _projectIdentity(row): row,
    };

    for (final row in _sourceRows('travel_book_projects')) {
      final sourceId = row['id'] as String;
      final mapped = <String, Object?>{
        ...row,
        'source_trip_id': _mapNullable(tripIds, row['source_trip_id']),
        'cover_photo_id': _mapNullable(photoIds, row['cover_photo_id']),
        'title_page_photo_id': _mapNullable(
          photoIds,
          row['title_page_photo_id'],
        ),
        'source_snapshot_json': _rewriteJsonText(
          _text(row['source_snapshot_json']),
        ),
        'editor_state_json': _rewriteJsonText(_text(row['editor_state_json'])),
      };
      final match =
          byId[sourceId] ??
          (_hasPortableIdentity(sourceId)
              ? null
              : byIdentity[_projectIdentity(mapped)]);
      if (match != null) {
        projectIds[sourceId] = match['id'] as String;
        duplicatesSkipped += 1;
        continue;
      }
      final targetId = byId.containsKey(sourceId)
          ? _stableImportedId('travel_book', sourceId)
          : sourceId;
      projectIds[sourceId] = targetId;
      final inserted = <String, Object?>{...mapped, 'id': targetId};
      await _insert('travel_book_projects', inserted);
      byId[targetId] = inserted;
      byIdentity[_projectIdentity(inserted)] = inserted;
      travelBooksAdded += 1;
    }

    if (_sourceTableExists('travel_book_memory_selections')) {
      for (final row in _sourceRows('travel_book_memory_selections')) {
        final projectId = projectIds[row['project_id'] as String];
        final memoryId = memoryIds[row['memory_id'] as String];
        if (projectId == null || memoryId == null) continue;
        await live.customStatement(
          '''
          INSERT INTO travel_book_memory_selections
            (project_id, memory_id, sort_order, is_included)
          VALUES (?, ?, ?, ?)
          ON CONFLICT(project_id, memory_id) DO UPDATE SET
            sort_order = MIN(sort_order, excluded.sort_order),
            is_included = MAX(is_included, excluded.is_included)
        ''',
          [projectId, memoryId, row['sort_order'], row['is_included']],
        );
      }
    }

    if (_sourceTableExists('travel_book_pages')) {
      final livePages = await _liveRows('travel_book_pages');
      final byPageId = <String, Map<String, Object?>>{
        for (final row in livePages) row['id'] as String: row,
      };
      final projectsWithLiveGeneratedPages = <String>{
        for (final row in livePages)
          if (!_bool(row['is_manual'])) row['project_id'] as String,
      };
      final projectsWithAddedPages = <String>{};
      final liveProjectIds = liveProjects.map((row) => row['id']).toSet();
      for (final row in _sourceRows('travel_book_pages')) {
        final projectId = projectIds[row['project_id'] as String];
        if (projectId == null) continue;
        final sourceId = row['id'] as String;
        final mapped = <String, Object?>{
          ...row,
          'project_id': projectId,
          'memory_id': _mapNullable(memoryIds, row['memory_id']),
          'spec_json':
              _rewriteJsonText(row['spec_json'] as String) ?? row['spec_json'],
        };
        // Generated pages form one projection of the project's EditorState.
        // The matching live project/state is authoritative above; combining two
        // generations would mix layouts, even when page UUIDs happen to match.
        // Manual pages remain independent UUID-addressed user content.
        if (!_bool(mapped['is_manual']) &&
            projectsWithLiveGeneratedPages.contains(projectId)) {
          duplicatesSkipped += 1;
          continue;
        }
        final existing = byPageId[sourceId];
        if (existing != null) {
          final existingManual = _bool(existing['is_manual']);
          final incomingManual = _bool(mapped['is_manual']);
          final incomingIsAuthoritative =
              (incomingManual && !existingManual) ||
              (incomingManual == existingManual &&
                  _int(mapped['updated_at']) > _int(existing['updated_at']));
          if (incomingIsAuthoritative) {
            await live.customStatement(
              '''
              UPDATE travel_book_pages SET
                page_kind = ?, template_id = ?, memory_id = ?, is_manual = ?,
                spec_json = ?, updated_at = ?
              WHERE id = ?
            ''',
              [
                mapped['page_kind'],
                mapped['template_id'],
                mapped['memory_id'],
                mapped['is_manual'],
                mapped['spec_json'],
                mapped['updated_at'],
                existing['id'],
              ],
            );
            final updated = <String, Object?>{
              ...existing,
              ...mapped,
              'id': existing['id'],
              'page_number': existing['page_number'],
            };
            byPageId[existing['id'] as String] = updated;
          }
          duplicatesSkipped += 1;
          continue;
        }

        final targetId = byPageId.containsKey(sourceId)
            ? _stableImportedId('travel_book_page', sourceId)
            : sourceId;
        final inserted = <String, Object?>{...mapped, 'id': targetId};
        await _insert('travel_book_pages', inserted);
        projectsWithAddedPages.add(projectId);
        byPageId[targetId] = inserted;
      }
      // Preserve every independent page. Resolve occupied positions by moving
      // later pages forward, retaining live-before-import order on ties.
      for (final projectId in projectsWithAddedPages.where(
        liveProjectIds.contains,
      )) {
        final pages = byPageId.values
            .where((row) => row['project_id'] == projectId)
            .toList();
        final insertionOrder = {
          for (var i = 0; i < pages.length; i++) pages[i]['id']: i,
        };
        int boundaryRank(Map<String, Object?> page) =>
            switch (page['page_kind']) {
              'cover' => 0,
              'closingSummary' || 'back' => 2,
              _ => 1,
            };
        pages.sort((a, b) {
          final boundary = boundaryRank(a).compareTo(boundaryRank(b));
          if (boundary != 0) return boundary;
          final order = _int(
            a['page_number'],
          ).compareTo(_int(b['page_number']));
          return order != 0
              ? order
              : insertionOrder[a['id']]!.compareTo(insertionOrder[b['id']]!);
        });
        int? previous;
        for (final page in pages) {
          final original = _int(page['page_number']);
          final number = previous != null && original <= previous
              ? previous + 1
              : original;
          if (number != original) {
            await live.customStatement(
              'UPDATE travel_book_pages SET page_number = ? WHERE id = ?',
              [number, page['id']],
            );
          }
          previous = number;
        }
      }
    }
    if (_sourceTableExists('travel_book_photo_metrics')) {
      for (final row in _sourceRows('travel_book_photo_metrics')) {
        final photoId = photoIds[row['photo_id'] as String];
        if (photoId == null) continue;
        await live.customStatement(
          '''
          INSERT INTO travel_book_photo_metrics
            (photo_id, width, height, orientation, dominant_color_hex, updated_at)
          VALUES (?, ?, ?, ?, ?, ?)
          ON CONFLICT(photo_id) DO UPDATE SET
            width = CASE WHEN excluded.updated_at >= updated_at THEN excluded.width ELSE width END,
            height = CASE WHEN excluded.updated_at >= updated_at THEN excluded.height ELSE height END,
            orientation = CASE WHEN excluded.updated_at >= updated_at THEN excluded.orientation ELSE orientation END,
            dominant_color_hex = CASE WHEN excluded.updated_at >= updated_at THEN excluded.dominant_color_hex ELSE dominant_color_hex END,
            updated_at = MAX(updated_at, excluded.updated_at)
        ''',
          [
            photoId,
            row['width'],
            row['height'],
            row['orientation'],
            row['dominant_color_hex'],
            row['updated_at'],
          ],
        );
      }
    }
  }

  Future<void> rebuildImportedMediaReferences() async {
    final references = MediaReferenceStore(live);
    for (final sourcePhoto in _sourceRowsIfExists('photos')) {
      final targetId = photoIds[sourcePhoto['id'] as String];
      if (targetId == null) continue;
      final row = await live
          .customSelect(
            '''
        SELECT local_path, thumbnail_path FROM photos WHERE id = ? LIMIT 1
      ''',
            variables: [Variable.withString(targetId)],
          )
          .getSingleOrNull();
      if (row == null) continue;
      await references.registerMemoryPhoto(
        photoId: targetId,
        localPath: row.read<String>('local_path'),
        thumbnailPath: row.readNullable<String>('thumbnail_path'),
      );
    }
    for (final sourceTrip in _sourceRowsIfExists('trips')) {
      final targetId = tripIds[sourceTrip['id'] as String];
      if (targetId == null) continue;
      final row = await live
          .customSelect(
            '''
        SELECT cover_photo_path FROM trips WHERE id = ? LIMIT 1
      ''',
            variables: [Variable.withString(targetId)],
          )
          .getSingleOrNull();
      final path = row?.readNullable<String>('cover_photo_path');
      if (path != null && path.isNotEmpty) {
        await references.registerTripCover(tripId: targetId, localPath: path);
      }
    }
    final travelBookReferences = TravelBookMediaReferenceService(
      database: live,
      references: references,
    );
    for (final projectId in projectIds.values.toSet()) {
      // Legacy page specs can predate the current template enum. Their raw
      // paths remain protected by the conservative JSON scan; one old page
      // must not abort an otherwise valid additive restore.
      await travelBookReferences.synchronizeProject(projectId);
    }
  }

  /// Runs inside the same transaction as the relational merge. Any foreign
  /// key or structural integrity failure therefore aborts the transaction
  /// before imported rows become visible to the rest of the app.
  Future<void> verifyLiveIntegrity() async {
    final quickCheck = await live.customSelect('PRAGMA quick_check(1)').get();
    final quickCheckOk =
        quickCheck.isNotEmpty &&
        quickCheck.every(
          (row) => row.data.values.any(
            (value) => value?.toString().toLowerCase() == 'ok',
          ),
        );
    if (!quickCheckOk) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.integrityCheck,
        operationCode: 'backup_merge_quick_check_failed',
        safeMessage: 'The merged backup failed a database integrity check.',
        retryable: false,
      );
    }

    final foreignKeyViolations = await live
        .customSelect('PRAGMA foreign_key_check')
        .get();
    if (foreignKeyViolations.isNotEmpty) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.integrityCheck,
        operationCode: 'backup_merge_foreign_key_failed',
        safeMessage: 'The merged backup contains inconsistent relationships.',
        retryable: false,
      );
    }
  }

  List<Map<String, Object?>> _sourceRows(String table) {
    final result = source.select('SELECT * FROM $table');
    final columns = result.columnNames;
    return result
        .map(
          (row) => <String, Object?>{
            for (final column in columns) column: row[column],
          },
        )
        .toList(growable: false);
  }

  List<Map<String, Object?>> _sourceRowsIfExists(String table) =>
      _sourceTableExists(table) ? _sourceRows(table) : const [];

  Future<List<Map<String, Object?>>> _liveRows(String table) async =>
      (await live.customSelect('SELECT * FROM $table').get())
          .map((row) => Map<String, Object?>.from(row.data))
          .toList(growable: false);

  bool _sourceTableExists(String table) => source.select(
    "SELECT 1 FROM sqlite_master WHERE type='table' AND name=? LIMIT 1",
    [table],
  ).isNotEmpty;

  Future<bool> _liveTableExists(String table) async =>
      (await live
          .customSelect(
            "SELECT 1 FROM sqlite_master WHERE type='table' AND name=? LIMIT 1",
            variables: [Variable.withString(table)],
          )
          .getSingleOrNull()) !=
      null;

  Future<bool> _rowExists(String table, String column, Object value) async =>
      (await live
          .customSelect(
            'SELECT 1 FROM $table WHERE $column = ? LIMIT 1',
            variables: [Variable<Object>(value)],
          )
          .getSingleOrNull()) !=
      null;

  Future<void> _insert(String table, Map<String, Object?> row) async {
    final columns = row.keys.toList(growable: false);
    final placeholders = List.filled(columns.length, '?').join(', ');
    await live.customStatement(
      'INSERT INTO $table (${columns.join(', ')}) VALUES ($placeholders)',
      [for (final column in columns) row[column]],
    );
  }

  String _tripIdentity(Map<String, Object?> row) => _hashValues([
    _normalizeText(_text(row['title'])),
    _int(row['created_at']),
  ]);

  String _memoryIdentity(Map<String, Object?> row) => _hashValues([
    _text(row['poi_id']),
    _text(row['travel_place_id']),
    _text(row['trip_id']),
    _normalizeText(_text(row['title'])),
    _normalizeText(_text(row['note'])),
    _int(row['entry_date_time']),
    row['rating'],
  ]);

  bool _memoryRowsCompatible(
    Map<String, Object?> liveRow,
    Map<String, Object?> incomingRow,
  ) {
    bool fieldConflicts(String column) {
      final liveValue = _text(liveRow[column]);
      final incomingValue = _text(incomingRow[column]);
      return liveValue != null &&
          incomingValue != null &&
          liveValue != incomingValue;
    }

    if (fieldConflicts('poi_id') || fieldConflicts('travel_place_id')) {
      return false;
    }
    final timeDistance =
        (_int(liveRow['entry_date_time']) -
                _int(incomingRow['entry_date_time']))
            .abs();
    if (timeDistance > const Duration(minutes: 5).inMilliseconds) {
      return false;
    }
    final liveTitle = _normalizeText(_text(liveRow['title']));
    final incomingTitle = _normalizeText(_text(incomingRow['title']));
    if (liveTitle.isNotEmpty &&
        incomingTitle.isNotEmpty &&
        liveTitle != incomingTitle) {
      return false;
    }
    final liveNote = _normalizeText(_text(liveRow['note']));
    final incomingNote = _normalizeText(_text(incomingRow['note']));
    if (liveNote.isNotEmpty &&
        incomingNote.isNotEmpty &&
        liveNote != incomingNote) {
      return false;
    }
    return true;
  }

  String _projectIdentity(Map<String, Object?> row) => _hashValues([
    _normalizeText(_text(row['title'])),
    _text(row['source_trip_id']),
    _int(row['created_at']),
    _text(row['source_snapshot_json']),
  ]);

  String _stableImportedId(String kind, String sourceId) {
    final digest = sha256
        .convert(utf8.encode('$archiveFingerprint|$kind|$sourceId'))
        .toString();
    return '${kind}_import_${digest.substring(0, 24)}';
  }

  String _hashValues(List<Object?> values) =>
      sha256.convert(utf8.encode(jsonEncode(values))).toString();

  String? _rewriteJsonText(String? raw) {
    if (raw == null || raw.trim().isEmpty) return raw;
    try {
      return jsonEncode(_rewriteJson(jsonDecode(raw)));
    } catch (_) {
      return raw;
    }
  }

  dynamic _rewriteJson(dynamic value) {
    if (value is List) {
      return value.map(_rewriteJson).toList(growable: false);
    }
    if (value is Map) {
      return value.map((rawKey, rawValue) {
        final key = rawKey.toString();
        if (rawValue is String) {
          if (key == 'localPath' || key == 'coverPhotoPath') {
            final path = media.resolvePhotoPath(rawValue);
            if (path != null) media.markUsed(path);
            return MapEntry(rawKey, path ?? rawValue);
          }
          if (key == 'thumbnailPath') {
            final path = media.resolveThumbnailPath(rawValue);
            if (path != null) media.markUsed(path);
            return MapEntry(rawKey, path ?? rawValue);
          }
          final mapped = _mapAnyId(rawValue);
          return MapEntry(rawKey, mapped ?? rawValue);
        }
        return MapEntry(rawKey, _rewriteJson(rawValue));
      });
    }
    if (value is String) return _mapAnyId(value) ?? value;
    return value;
  }

  String? _mapAnyId(String value) =>
      photoIds[value] ??
      memoryIds[value] ??
      projectIds[value] ??
      tripIds[value] ??
      userPoiIds[value];

  static String? _mapNullable(Map<String, String> map, Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return map[value] ?? value;
  }

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static int _int(Object? value) => switch (value) {
    int number => number,
    BigInt number => number.toInt(),
    num number => number.toInt(),
    String text => int.tryParse(text) ?? 0,
    _ => 0,
  };

  static bool _bool(Object? value) => switch (value) {
    bool flag => flag,
    int number => number != 0,
    BigInt number => number != BigInt.zero,
    String text => text == '1' || text.toLowerCase() == 'true',
    _ => false,
  };

  static String _normalizeText(String? value) =>
      (value ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static Future<String> _sha256File(File file) async =>
      (await sha256.bind(file.openRead()).first).toString();

  static Future<String> _safeHash(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return '';
      return await _sha256File(file);
    } catch (_) {
      return '';
    }
  }
}

class _MediaImportPlan {
  final Directory _stagedPhotos;
  final Map<String, String> _photoPathsByLeaf;
  final Map<String, String> _thumbnailPathsByLeaf;
  final Set<String> _usedPaths = <String>{};
  final List<File> newlyCopiedFiles;

  _MediaImportPlan({
    required Directory stagedPhotos,
    required Map<String, String> photoPathsByLeaf,
    required Map<String, String> thumbnailPathsByLeaf,
    required this.newlyCopiedFiles,
  }) : _stagedPhotos = stagedPhotos,
       _photoPathsByLeaf = photoPathsByLeaf,
       _thumbnailPathsByLeaf = thumbnailPathsByLeaf;

  static Future<_MediaImportPlan> prepare({
    required AppDatabase liveDatabase,
    required Directory appDirectory,
    required Directory stagedPhotosDirectory,
    required Directory stagedThumbnailsDirectory,
    required String importedFilePrefix,
    OperationCancellationToken? cancellationToken,
    required void Function(double progress) onProgress,
  }) async {
    final liveOriginalByHash = <String, String>{};
    final liveThumbnailByHash = <String, String>{};
    final liveRows = await liveDatabase.customSelect('''
      SELECT local_path, thumbnail_path, exif_data FROM photos
    ''').get();
    for (final row in liveRows) {
      final token = row.readNullable<String>('exif_data');
      final path = row.readNullable<String>('local_path');
      if (token != null &&
          token.startsWith(BackupMergeService._photoTokenPrefix) &&
          path != null) {
        liveOriginalByHash[token.substring(
              BackupMergeService._photoTokenPrefix.length,
            )] =
            path;
      }
    }

    final photos = await _directFiles(stagedPhotosDirectory);
    final thumbnails = await _directFiles(stagedThumbnailsDirectory);
    final total = math.max(1, photos.length + thumbnails.length);
    var processed = 0;
    final copied = <File>[];
    final photoMap = <String, String>{};
    final thumbnailMap = <String, String>{};

    Future<void> planDirectory({
      required List<File> files,
      required String childDirectory,
      required Map<String, String> paths,
      required Map<String, String> existingByHash,
    }) async {
      final destinationDirectory = Directory(
        p.join(appDirectory.path, childDirectory),
      );
      await destinationDirectory.create(recursive: true);
      for (final staged in files) {
        cancellationToken?.throwIfCancelled();
        final hash = await _hash(staged);
        final existing = existingByHash[hash];
        if (existing != null && await File(existing).exists()) {
          paths[p.basename(staged.path)] = existing;
        } else {
          final extension = _safeExtension(p.extension(staged.path));
          final name = '$importedFilePrefix$hash$extension';
          final destination = File(p.join(destinationDirectory.path, name));
          if (await destination.exists()) {
            if (await _hash(destination) != hash) {
              throw FileSystemException(
                'Content-addressed import collision',
                destination.path,
              );
            }
          } else {
            final partial = File('${destination.path}.part');
            if (await partial.exists()) await partial.delete();
            await staged.openRead().pipe(
              partial.openWrite(mode: FileMode.writeOnly),
            );
            if (await partial.length() != await staged.length() ||
                await _hash(partial) != hash) {
              await partial.delete();
              throw FileSystemException(
                'Imported media copy verification failed',
                destination.path,
              );
            }
            await partial.rename(destination.path);
            copied.add(destination);
          }
          paths[p.basename(staged.path)] = destination.path;
          existingByHash[hash] = destination.path;
        }
        processed += 1;
        onProgress(processed / total);
      }
    }

    await planDirectory(
      files: photos,
      childDirectory: BackupArchivePolicy.photosDirectory,
      paths: photoMap,
      existingByHash: liveOriginalByHash,
    );
    await planDirectory(
      files: thumbnails,
      childDirectory: BackupArchivePolicy.thumbnailsDirectory,
      paths: thumbnailMap,
      existingByHash: liveThumbnailByHash,
    );

    return _MediaImportPlan(
      stagedPhotos: stagedPhotosDirectory,
      photoPathsByLeaf: photoMap,
      thumbnailPathsByLeaf: thumbnailMap,
      newlyCopiedFiles: copied,
    );
  }

  File? stagedPhotoFor(String? originalPath) {
    if (originalPath == null || originalPath.trim().isEmpty) return null;
    final file = File(p.join(_stagedPhotos.path, p.basename(originalPath)));
    return file;
  }

  String? resolvePhotoPath(String? originalPath) {
    if (originalPath == null || originalPath.trim().isEmpty) return null;
    return _photoPathsByLeaf[p.basename(originalPath)];
  }

  String? resolveThumbnailPath(String? originalPath) {
    if (originalPath == null || originalPath.trim().isEmpty) return null;
    return _thumbnailPathsByLeaf[p.basename(originalPath)];
  }

  void markUsed(String? path) {
    if (path == null || path.trim().isEmpty) return;
    _usedPaths.add(p.normalize(p.absolute(path)));
  }

  Future<void> removeUnusedCopiedFiles() async {
    for (final file in newlyCopiedFiles) {
      if (_usedPaths.contains(p.normalize(p.absolute(file.path)))) continue;
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {
        // Startup maintenance will retry.
      }
    }
  }

  static Future<List<File>> _directFiles(Directory directory) async {
    if (!await directory.exists()) return const [];
    final result = <File>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is File) result.add(entity);
    }
    result.sort((a, b) => a.path.compareTo(b.path));
    return result;
  }

  static String _safeExtension(String value) {
    final normalized = value.toLowerCase();
    if (RegExp(r'^\.[a-z0-9]{1,10}$').hasMatch(normalized)) {
      return normalized;
    }
    return '.bin';
  }

  static Future<String> _hash(File file) async =>
      (await sha256.bind(file.openRead()).first).toString();
}
