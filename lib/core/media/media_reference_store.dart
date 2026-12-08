import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../utils/id_generator.dart';

/// The relationship tells us *why* a physical media asset is retained.  A
/// photo row, a Trip cover and a Travel Book selection are not interchangeable
/// ownership signals, even if they point at the same file.
enum MediaReferenceOwnerKind { memoryPhoto, tripCover, travelBook }

enum MediaDerivativeKind { thumbnail, preview }

class MediaAssetRecord {
  final String id;
  final String originalPath;
  final String state;
  final int referenceCount;

  const MediaAssetRecord({
    required this.id,
    required this.originalPath,
    required this.state,
    required this.referenceCount,
  });

  bool get isPurgeEligible => referenceCount == 0 && state == 'trashed';
}

class MediaOrphanReport {
  final List<String> safeToDelete;
  final List<String> referenced;
  final List<String> uncertain;
  final List<String> externallyOwned;

  const MediaOrphanReport({
    required this.safeToDelete,
    required this.referenced,
    required this.uncertain,
    required this.externallyOwned,
  });
}

/// Result of the last possible safety check before physical reclamation.
/// Unknown catalogue rows are unsafe by design: a stale migration must not
/// turn into user-data loss.
class MediaPurgeVerification {
  final List<String> eligible;
  final List<String> primaryPaths;
  final List<String> referenced;
  final List<String> uncertain;

  const MediaPurgeVerification({
    required this.eligible,
    required this.primaryPaths,
    required this.referenced,
    required this.uncertain,
  });

  bool get isSafe =>
      referenced.isEmpty && uncertain.isEmpty && eligible.isNotEmpty;

  String get safeMessage {
    if (referenced.isNotEmpty) {
      return 'Media is still used by another Memory, Trip or Travel Book.';
    }
    if (uncertain.isNotEmpty) {
      return 'Media ownership could not be verified, so nothing was deleted.';
    }
    return 'No eligible media was found.';
  }
}

/// A durable Travel Book reference. The owner id is deliberately scoped to a
/// project and a document slot so a Book can share a photo with a Memory or a
/// Trip cover without accidentally becoming the owner of the physical file.
class TravelBookMediaReference {
  final String ownerId;
  final String originalPath;
  final String role;

  const TravelBookMediaReference({
    required this.ownerId,
    required this.originalPath,
    required this.role,
  });
}

/// A small raw-SQL repository beside the legacy photo table.  It is designed
/// to be incrementally backfilled: old installations do not need a risky
/// one-shot media migration before they can safely delete a relationship.
class MediaReferenceStore {
  final AppDatabase _db;
  final int Function() _now;
  final String Function() _newId;

  MediaReferenceStore(
    AppDatabase database, {
    int Function()? now,
    String Function()? newId,
  }) : _db = database,
       _now = now ?? (() => DateTime.now().millisecondsSinceEpoch),
       _newId = newId ?? IdGenerator.uuid;

  Future<String> ensureAsset({required String originalPath}) async {
    final normalized = originalPath.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        originalPath,
        'originalPath',
        'must not be empty',
      );
    }
    final existing = await _db
        .customSelect(
          'SELECT id FROM patch5_media_assets WHERE original_path = ? LIMIT 1',
          variables: [Variable.withString(normalized)],
        )
        .getSingleOrNull();
    if (existing != null) {
      final id = existing.read<String>('id');
      // A previously purged catalogue row may be reused only after a new,
      // explicit relationship is registered. This keeps identity stable while
      // never treating a missing historical file as an active reference.
      await _db.customStatement(
        '''UPDATE patch5_media_assets
           SET state = 'active', updated_at = ?, last_verified_at = ?
           WHERE id = ? AND state = 'purged' ''',
        [_now(), _now(), id],
      );
      return id;
    }

    final id = _newId();
    final now = _now();
    await _db.customStatement(
      '''INSERT OR IGNORE INTO patch5_media_assets
           (id, original_path, state, created_at, updated_at, last_verified_at)
         VALUES (?, ?, 'active', ?, ?, ?)''',
      [id, normalized, now, now, now],
    );
    final resolved = await _db
        .customSelect(
          'SELECT id FROM patch5_media_assets WHERE original_path = ? LIMIT 1',
          variables: [Variable.withString(normalized)],
        )
        .getSingle();
    return resolved.read<String>('id');
  }

  Future<void> link({
    required String assetId,
    required MediaReferenceOwnerKind ownerKind,
    required String ownerId,
    String role = 'primary',
  }) {
    return _db.customStatement(
      '''INSERT OR IGNORE INTO patch5_media_references
           (asset_id, owner_kind, owner_id, role, created_at)
         VALUES (?, ?, ?, ?, ?)''',
      [assetId, ownerKind.name, ownerId, role, _now()],
    );
  }

  Future<void> unlink({
    required String assetId,
    required MediaReferenceOwnerKind ownerKind,
    required String ownerId,
    String? role,
  }) async {
    final values = <Object?>[assetId, ownerKind.name, ownerId];
    var sql = '''DELETE FROM patch5_media_references
        WHERE asset_id = ? AND owner_kind = ? AND owner_id = ?''';
    if (role != null) {
      sql += ' AND role = ?';
      values.add(role);
    }
    await _db.customStatement(sql, values);
  }

  Future<void> registerMemoryPhoto({
    required String photoId,
    required String localPath,
    String? thumbnailPath,
  }) async {
    final assetId = await ensureAsset(originalPath: localPath);
    await link(
      assetId: assetId,
      ownerKind: MediaReferenceOwnerKind.memoryPhoto,
      ownerId: photoId,
    );
    if (thumbnailPath != null && thumbnailPath.trim().isNotEmpty) {
      await _upsertDerivative(
        assetId: assetId,
        kind: MediaDerivativeKind.thumbnail,
        path: thumbnailPath.trim(),
      );
    }
  }

  Future<void> registerTripCover({
    required String tripId,
    required String localPath,
  }) async {
    final assetId = await ensureAsset(originalPath: localPath);
    await link(
      assetId: assetId,
      ownerKind: MediaReferenceOwnerKind.tripCover,
      ownerId: tripId,
      role: 'cover',
    );
  }

  Future<void> unregisterTripCover(String tripId) async {
    await _db.customStatement(
      '''DELETE FROM patch5_media_references
         WHERE owner_kind = ? AND owner_id = ? AND role = 'cover' ''',
      [MediaReferenceOwnerKind.tripCover.name, tripId],
    );
  }

  /// Replaces the document-level references for one Travel Book atomically.
  ///
  /// The physical asset rows are intentionally retained when a Book enters
  /// Trash: Undo must still be able to render the document. They are removed
  /// only by the Book's explicit, verified permanent purge path.
  Future<void> replaceTravelBookProjectReferences(
    String projectId,
    Iterable<TravelBookMediaReference> references,
  ) async {
    final normalizedProjectId = projectId.trim();
    if (normalizedProjectId.isEmpty) return;
    final entries = references
        .where(
          (reference) =>
              reference.ownerId.trim().isNotEmpty &&
              reference.originalPath.trim().isNotEmpty,
        )
        .toList(growable: false);
    await _db.transaction(() async {
      await _db.customStatement(
        '''DELETE FROM patch5_media_references
           WHERE owner_kind = ?
             AND substr(owner_id, 1, ?) = ?''',
        [
          MediaReferenceOwnerKind.travelBook.name,
          normalizedProjectId.length + 1,
          '$normalizedProjectId:',
        ],
      );
      for (final reference in entries) {
        final assetId = await ensureAsset(originalPath: reference.originalPath);
        await link(
          assetId: assetId,
          ownerKind: MediaReferenceOwnerKind.travelBook,
          ownerId: reference.ownerId.trim(),
          role: reference.role,
        );
      }
    });
  }

  Future<void> unregisterTravelBookProject(String projectId) {
    final normalized = projectId.trim();
    if (normalized.isEmpty) return Future.value();
    return _db.customStatement(
      '''DELETE FROM patch5_media_references
         WHERE owner_kind = ?
           AND substr(owner_id, 1, ?) = ?''',
      [
        MediaReferenceOwnerKind.travelBook.name,
        normalized.length + 1,
        '$normalized:',
      ],
    );
  }

  Future<void> unregisterTravelBookPage({
    required String projectId,
    required String pageId,
  }) {
    final prefix = '${projectId.trim()}:page:${pageId.trim()}:';
    return _db.customStatement(
      '''DELETE FROM patch5_media_references
         WHERE owner_kind = ?
           AND substr(owner_id, 1, ?) = ?''',
      [MediaReferenceOwnerKind.travelBook.name, prefix.length, prefix],
    );
  }

  /// Records all legacy photo rows sharing [path] before deciding whether the
  /// file may enter Trash. This makes the decision conservative during the
  /// incremental migration period.
  Future<bool> hasLiveReferencesOutsideMemory({
    required String path,
    required String memoryId,
    Set<String> excludedPhotoIds = const <String>{},
  }) async {
    final excludedIds = excludedPhotoIds
        .where((id) => id.trim().isNotEmpty)
        .map((id) => id.trim())
        .toSet()
        .toList(growable: false);
    final photoExclusion = excludedIds.isEmpty
        ? 'memory_entry_id <> ?'
        : 'id NOT IN (${List.filled(excludedIds.length, '?').join(', ')})';
    final photo = await _db
        .customSelect(
          '''SELECT 1 FROM photos
         WHERE local_path = ? AND $photoExclusion
         LIMIT 1''',
          variables: [
            Variable.withString(path),
            if (excludedIds.isEmpty) Variable.withString(memoryId),
            for (final id in excludedIds) Variable.withString(id),
          ],
        )
        .getSingleOrNull();
    if (photo != null) return true;
    final cover = await _db
        .customSelect(
          'SELECT 1 FROM trips WHERE cover_photo_path = ? LIMIT 1',
          variables: [Variable.withString(path)],
        )
        .getSingleOrNull();
    if (cover != null) return true;
    if (await _isRetainedByTrash(path)) return true;
    final catalogueExclusion = excludedIds.isEmpty
        ? '''r.owner_kind = ? AND r.owner_id IN (
             SELECT id FROM photos WHERE memory_entry_id = ?
           )'''
        : '''r.owner_kind = ? AND r.owner_id IN (
             ${List.filled(excludedIds.length, '?').join(', ')}
           )''';
    final asset = await _db
        .customSelect(
          '''SELECT a.id FROM patch5_media_assets AS a
         INNER JOIN patch5_media_references AS r ON r.asset_id = a.id
         WHERE a.original_path = ?
           AND NOT ($catalogueExclusion)
         LIMIT 1''',
          variables: [
            Variable.withString(path),
            Variable.withString(MediaReferenceOwnerKind.memoryPhoto.name),
            if (excludedIds.isEmpty) Variable.withString(memoryId),
            for (final id in excludedIds) Variable.withString(id),
          ],
        )
        .getSingleOrNull();
    return asset != null;
  }

  /// Trash snapshots are durable media owners until their Undo window ends.
  /// This conservative fallback protects page/project snapshots that predate
  /// or temporarily outlive their catalogue reference backfill.
  Future<bool> _isRetainedByTrash(String path) async {
    final rows = await _db
        .customSelect(
          '''SELECT snapshot_json FROM patch5_trash_entries
             WHERE restored_at IS NULL AND purge_after > ?''',
          variables: [Variable.withInt(_now())],
        )
        .get();
    for (final row in rows) {
      try {
        if (_jsonContainsString(
          jsonDecode(row.read<String>('snapshot_json')),
          path,
        )) {
          return true;
        }
      } on FormatException {
        // A corrupt snapshot is fail-closed: its unknown media is handled by
        // the Trash recovery surface, never guessed here.
        return true;
      }
    }
    return false;
  }

  bool _jsonContainsString(Object? value, String target) {
    if (value is String) return value.trim() == target;
    if (value is List) {
      return value.any((item) => _jsonContainsString(item, target));
    }
    if (value is Map) {
      return value.values.any((item) => _jsonContainsString(item, target));
    }
    return false;
  }

  Future<void> markTrashedByPath(String path) {
    return _db.customStatement(
      '''UPDATE patch5_media_assets
         SET state = 'trashed', updated_at = ? WHERE original_path = ?''',
      [_now(), path],
    );
  }

  Future<void> markActiveByPath(String path) {
    return _db.customStatement(
      '''UPDATE patch5_media_assets
         SET state = 'active', updated_at = ?, last_verified_at = ?
         WHERE original_path = ?''',
      [_now(), _now(), path],
    );
  }

  Future<List<MediaAssetRecord>> purgeEligibleAssets() async {
    final rows = await _db.customSelect('''
      SELECT a.id, a.original_path, a.state, COUNT(r.asset_id) AS reference_count
      FROM patch5_media_assets AS a
      LEFT JOIN patch5_media_references AS r ON r.asset_id = a.id
      GROUP BY a.id
      HAVING a.state = 'trashed' AND COUNT(r.asset_id) = 0
      ORDER BY a.updated_at ASC
    ''').get();
    return rows
        .map(
          (row) => MediaAssetRecord(
            id: row.read<String>('id'),
            originalPath: row.read<String>('original_path'),
            state: row.read<String>('state'),
            referenceCount: row.read<int>('reference_count'),
          ),
        )
        .toList(growable: false);
  }

  /// Verifies every physical original associated with a Trash operation. It
  /// deliberately fails closed for an unbackfilled/unknown path and for a
  /// row whose relationship count changed after a previous UI refresh.
  Future<MediaPurgeVerification> verifyPurgeCandidates(
    Iterable<String> paths,
  ) async {
    final eligible = <String>[];
    final primaryPaths = <String>{};
    final referenced = <String>[];
    final uncertain = <String>[];
    for (final raw in paths) {
      final path = raw.trim();
      if (path.isEmpty) continue;
      final row = await _db
          .customSelect(
            '''SELECT a.original_path, a.state,
                  COUNT(r.asset_id) AS reference_count,
                  d.state AS derivative_state
           FROM patch5_media_assets AS a
           LEFT JOIN patch5_media_derivatives AS d ON d.asset_id = a.id
             AND d.path = ?
           LEFT JOIN patch5_media_references AS r ON r.asset_id = a.id
           WHERE a.original_path = ? OR d.path = ?
           GROUP BY a.id, d.state''',
            variables: [
              Variable.withString(path),
              Variable.withString(path),
              Variable.withString(path),
            ],
          )
          .getSingleOrNull();
      if (row == null ||
          row.read<String>('state') != 'trashed' ||
          (row.readNullable<String>('derivative_state') != null &&
              row.readNullable<String>('derivative_state') != 'ready')) {
        uncertain.add(path);
      } else if (row.read<int>('reference_count') != 0) {
        referenced.add(path);
      } else {
        eligible.add(path);
        primaryPaths.add(row.read<String>('original_path'));
      }
    }
    return MediaPurgeVerification(
      eligible: eligible,
      primaryPaths: primaryPaths.toList(growable: false),
      referenced: referenced,
      uncertain: uncertain,
    );
  }

  /// Marks catalogue rows purged only after their Trash directory has been
  /// removed. The update is intentionally idempotent for startup recovery.
  Future<void> markPurged(Iterable<String> originalPaths) async {
    final paths = originalPaths
        .where((path) => path.trim().isNotEmpty)
        .toList();
    if (paths.isEmpty) return;
    for (final path in paths) {
      await _db.customStatement(
        '''UPDATE patch5_media_assets SET state = 'purged', updated_at = ?
           WHERE original_path = ? AND state = 'trashed'
             AND NOT EXISTS (
               SELECT 1 FROM patch5_media_references r
               WHERE r.asset_id = patch5_media_assets.id
             )''',
        [_now(), path],
      );
    }
  }

  /// Includes derivative paths from durable purge intents. Completion is safe
  /// only while the owning asset is purged and has no new live references.
  Future<bool> arePurged(Iterable<String> paths) async {
    for (final raw in paths) {
      final row = await _db
          .customSelect(
            '''SELECT a.state, COUNT(r.asset_id) AS reference_count
           FROM patch5_media_assets a
           LEFT JOIN patch5_media_derivatives d ON d.asset_id=a.id AND d.path=?
           LEFT JOIN patch5_media_references r ON r.asset_id=a.id
           WHERE a.original_path=? OR d.path=? GROUP BY a.id''',
            variables: [
              Variable.withString(raw),
              Variable.withString(raw),
              Variable.withString(raw),
            ],
          )
          .getSingleOrNull();
      if (row == null ||
          row.read<String>('state') != 'purged' ||
          row.read<int>('reference_count') != 0) {
        return false;
      }
    }
    return true;
  }

  Future<bool> areTrashedAndUnreferenced(Iterable<String> originalPaths) async {
    for (final raw in originalPaths) {
      final row = await _db
          .customSelect(
            '''SELECT a.state, COUNT(r.asset_id) AS reference_count
               FROM patch5_media_assets a
               LEFT JOIN patch5_media_references r ON r.asset_id = a.id
               WHERE a.original_path = ? GROUP BY a.id''',
            variables: [Variable.withString(raw)],
          )
          .getSingleOrNull();
      if (row == null ||
          row.read<String>('state') != 'trashed' ||
          row.read<int>('reference_count') != 0) {
        return false;
      }
    }
    return originalPaths.isNotEmpty;
  }

  /// Derivatives are disposable. A partial file is never treated as a usable
  /// thumbnail, and cleanup can be retried after a crash without touching the
  /// original asset.
  Future<void> markDerivativePartial(String path) {
    return _db.customStatement(
      '''UPDATE patch5_media_derivatives SET state = 'partial', updated_at = ?
         WHERE path = ?''',
      [_now(), path],
    );
  }

  Future<List<String>> partialDerivativePaths() async {
    final rows = await _db
        .customSelect(
          "SELECT path FROM patch5_media_derivatives WHERE state = 'partial'",
        )
        .get();
    return rows.map((row) => row.read<String>('path')).toList(growable: false);
  }

  Future<void> forgetDerivative(String path) {
    return _db.customStatement(
      'DELETE FROM patch5_media_derivatives WHERE path = ?',
      [path],
    );
  }

  /// Conservative orphan inspection. A path outside the app directory or a
  /// path missing from the catalogue is intentionally *uncertain*; callers
  /// may present it to developers but must never auto-delete it.
  Future<MediaOrphanReport> inspectOrphans({
    required Directory appMediaDirectory,
  }) async {
    final safe = <String>[];
    final referenced = <String>[];
    final uncertain = <String>[];
    final external = <String>[];
    if (!await appMediaDirectory.exists()) {
      return MediaOrphanReport(
        safeToDelete: safe,
        referenced: referenced,
        uncertain: uncertain,
        externallyOwned: external,
      );
    }
    await for (final entity in appMediaDirectory.list(recursive: true)) {
      if (entity is! File) continue;
      final path = entity.path;
      final row = await _db
          .customSelect(
            '''SELECT a.state, COUNT(r.asset_id) AS reference_count
           FROM patch5_media_assets a
           LEFT JOIN patch5_media_references r ON r.asset_id = a.id
           WHERE a.original_path = ?
           GROUP BY a.id''',
            variables: [Variable.withString(path)],
          )
          .getSingleOrNull();
      if (row == null) {
        uncertain.add(path);
      } else if (row.read<int>('reference_count') > 0) {
        referenced.add(path);
      } else if (row.read<String>('state') == 'trashed') {
        safe.add(path);
      } else {
        uncertain.add(path);
      }
    }
    return MediaOrphanReport(
      safeToDelete: safe,
      referenced: referenced,
      uncertain: uncertain,
      externallyOwned: external,
    );
  }

  Future<void> _upsertDerivative({
    required String assetId,
    required MediaDerivativeKind kind,
    required String path,
  }) async {
    final now = _now();
    await _db.customStatement(
      '''INSERT INTO patch5_media_derivatives
           (id, asset_id, derivative_kind, path, state, created_at, updated_at)
         VALUES (?, ?, ?, ?, 'ready', ?, ?)
         ON CONFLICT(path) DO UPDATE SET
           asset_id = excluded.asset_id,
           derivative_kind = excluded.derivative_kind,
           state = 'ready', updated_at = excluded.updated_at''',
      [_newId(), assetId, kind.name, path, now, now],
    );
  }
}
