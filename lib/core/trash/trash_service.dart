import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../media/media_asset_purge_service.dart';
import '../media/media_orphan_reclamation_service.dart';
import '../operations/reversible_operation.dart';
import '../../features/memory/application/memory_photo_reversibility_service.dart';
import '../../features/memory/application/memory_reversibility_service.dart';
import '../../features/poi/application/poi_reversibility_service.dart';
import '../../features/travel_book_v2/application/travel_book_reversibility_service.dart';
import '../../features/trips/application/trip_reversibility_service.dart';

enum TrashItemKind {
  memory,
  memoryPhoto,
  trip,
  userPoi,
  travelBookProject,
  travelBookPage,
  unknown,
}

enum TrashItemState {
  restorable,
  expiredPendingPurge,
  corruptSnapshot,
  recoveryRequired,
  unknownEntityKind,
}

/// The user-facing view of the durable Trash journal.
///
/// Snapshots remain the recovery source of truth. This compact value is only
/// for rendering and intentionally contains no notes, EXIF or file paths.
class TrashItem {
  const TrashItem({
    required this.id,
    required this.kind,
    this.title,
    required this.trashedAt,
    required this.purgeAfter,
    this.state = TrashItemState.restorable,
  });

  final String id;
  final TrashItemKind kind;

  /// User-authored title when the source entity had one.
  ///
  /// Generic labels belong to the localized presentation layer; keeping this
  /// nullable prevents English fallbacks such as "Memory" leaking into other
  /// locales.
  final String? title;
  final DateTime trashedAt;
  final DateTime purgeAfter;
  final TrashItemState state;

  bool get isRestorable => state == TrashItemState.restorable;
}

enum TrashPermanentDeleteStatus { deleted, blocked, recoveryRequired }

class TrashPermanentDeleteResult {
  const TrashPermanentDeleteResult._({required this.status, this.detail});

  const TrashPermanentDeleteResult.deleted()
    : this._(status: TrashPermanentDeleteStatus.deleted);

  const TrashPermanentDeleteResult.blocked(String detail)
    : this._(status: TrashPermanentDeleteStatus.blocked, detail: detail);

  const TrashPermanentDeleteResult.recoveryRequired(String detail)
    : this._(
        status: TrashPermanentDeleteStatus.recoveryRequired,
        detail: detail,
      );

  final TrashPermanentDeleteStatus status;
  final String? detail;

  bool get isDeleted => status == TrashPermanentDeleteStatus.deleted;
}

class TrashBatchResult {
  const TrashBatchResult({
    required this.deleted,
    required this.blocked,
    required this.recoveryRequired,
  });

  final int deleted;
  final int blocked;
  final int recoveryRequired;

  bool get hasFailures => blocked > 0 || recoveryRequired > 0;

  /// Items that intentionally remain visible in Trash after this pass.
  int get remaining => blocked + recoveryRequired;
}

class TrashRestoreBatchResult {
  const TrashRestoreBatchResult({required this.restored, required this.failed});

  final int restored;
  final int failed;

  bool get hasFailures => failed > 0;
}

/// Centralizes the user-accessible Trash lifecycle. Feature services still
/// own their snapshots and restore invariants; this class is only their shared
/// list, routing and permanent-purge boundary.
class TrashService {
  TrashService({
    required AppDatabase database,
    required MemoryReversibilityService memories,
    required MemoryPhotoReversibilityService photos,
    required TripReversibilityService trips,
    required PoiReversibilityService pois,
    required TravelBookReversibilityService travelBooks,
    required MediaAssetPurgeService mediaPurge,
    MediaOrphanReclamationService? mediaReclamation,
    DateTime Function()? clock,
  }) : _database = database,
       _memories = memories,
       _photos = photos,
       _trips = trips,
       _pois = pois,
       _travelBooks = travelBooks,
       _mediaPurge = mediaPurge,
       _mediaReclamation = mediaReclamation,
       _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final MemoryReversibilityService _memories;
  final MemoryPhotoReversibilityService _photos;
  final TripReversibilityService _trips;
  final PoiReversibilityService _pois;
  final TravelBookReversibilityService _travelBooks;
  final MediaAssetPurgeService _mediaPurge;
  final MediaOrphanReclamationService? _mediaReclamation;
  final DateTime Function() _clock;

  Future<List<TrashItem>> loadActiveItems() async {
    final now = _clock().millisecondsSinceEpoch;
    final rows = await _database.customSelect(
      '''SELECT id, entity_kind, snapshot_json, trashed_at, purge_after
         FROM patch5_trash_entries
         WHERE restored_at IS NULL
         ORDER BY trashed_at DESC, id DESC''',
    ).get();
    return rows
        .map(
          (row) => _itemFromRow(
            id: row.read<String>('id'),
            kind: row.read<String>('entity_kind'),
            snapshotJson: row.read<String>('snapshot_json'),
            trashedAt: row.read<int>('trashed_at'),
            purgeAfter: row.read<int>('purge_after'),
            now: now,
          ),
        )
        .whereType<TrashItem>()
        .toList(growable: false);
  }

  Future<OperationResult<String>> restore(TrashItem item) {
    if (!item.isRestorable) {
      return Future.value(
        OperationRejected(
          operationId: item.id,
          reason:
              'This Trash entry requires recovery before it can be restored.',
        ),
      );
    }
    return switch (item.kind) {
      TrashItemKind.memory => _memories.restoreMemory(item.id),
      TrashItemKind.memoryPhoto => _photos.restoreDetachedPhoto(item.id),
      TrashItemKind.trip => _trips.restoreTrip(item.id),
      TrashItemKind.userPoi => _pois.restoreUserPoi(item.id),
      TrashItemKind.travelBookProject => _travelBooks.restoreProject(item.id),
      TrashItemKind.travelBookPage => _travelBooks.restorePage(item.id),
      TrashItemKind.unknown => Future.value(
        OperationRejected(
          operationId: item.id,
          reason: 'This Trash entry has an unsupported entity type.',
        ),
      ),
    };
  }

  Future<TrashRestoreBatchResult> restoreSelected(
    Iterable<TrashItem> items,
  ) async {
    var restored = 0;
    var failed = 0;
    for (final item in items) {
      if (!item.isRestorable) {
        failed += 1;
        continue;
      }
      final result = await restore(item);
      if (result is OperationSuccess<String>) {
        restored += 1;
      } else {
        failed += 1;
      }
    }
    return TrashRestoreBatchResult(restored: restored, failed: failed);
  }

  /// Removes the recovery snapshot only after the physical-media service has
  /// accepted a memory purge. Other kinds retain no app-owned moved files.
  Future<TrashPermanentDeleteResult> deletePermanently(TrashItem item) async {
    if (item.state == TrashItemState.corruptSnapshot) {
      return const TrashPermanentDeleteResult.recoveryRequired(
        'The Trash snapshot is corrupt and requires recovery.',
      );
    }
    if (item.kind == TrashItemKind.memory ||
        (item.kind == TrashItemKind.memoryPhoto &&
            await _hasStagedMedia(item.id))) {
      final result = await _mediaPurge.purgeExpiredTrashEntry(
        item.id,
        allowBeforeExpiry: true,
      );
      final deletion = switch (result) {
        OperationSuccess<int>() => const TrashPermanentDeleteResult.deleted(),
        OperationRejected<int>(:final reason) =>
          TrashPermanentDeleteResult.blocked(reason),
        OperationFailed<int>(:final safeMessage) =>
          TrashPermanentDeleteResult.recoveryRequired(safeMessage),
        _ => const TrashPermanentDeleteResult.recoveryRequired(
          'Content could not be permanently deleted yet.',
        ),
      };
      await _reclaimAfterDeletion(deletion);
      return deletion;
    }
    if (item.kind == TrashItemKind.travelBookProject ||
        item.kind == TrashItemKind.travelBookPage) {
      try {
        await _travelBooks.purgeExpiredEntry(item.id, allowBeforeExpiry: true);
        const deletion = TrashPermanentDeleteResult.deleted();
        await _reclaimAfterDeletion(deletion);
        return deletion;
      } catch (_) {
        return const TrashPermanentDeleteResult.recoveryRequired(
          'Content could not be permanently deleted yet.',
        );
      }
    }
    if (item.kind == TrashItemKind.trip) {
      try {
        await _trips.purgeEntry(item.id, allowBeforeExpiry: true);
        const deletion = TrashPermanentDeleteResult.deleted();
        await _reclaimAfterDeletion(deletion);
        return deletion;
      } catch (_) {
        return const TrashPermanentDeleteResult.recoveryRequired(
          'Content could not be permanently deleted yet.',
        );
      }
    }
    try {
      final entry = await _database
          .customSelect(
            '''SELECT 1 FROM patch5_trash_entries
               WHERE id = ? AND restored_at IS NULL LIMIT 1''',
            variables: [Variable.withString(item.id)],
          )
          .getSingleOrNull();
      if (entry == null) {
        return const TrashPermanentDeleteResult.blocked(
          'This Trash entry is no longer available.',
        );
      }
      await _database.customStatement(
        '''DELETE FROM patch5_trash_entries
           WHERE id = ? AND restored_at IS NULL''',
        [item.id],
      );
      const deletion = TrashPermanentDeleteResult.deleted();
      await _reclaimAfterDeletion(deletion);
      return deletion;
    } catch (_) {
      return const TrashPermanentDeleteResult.recoveryRequired(
        'Content could not be permanently deleted yet.',
      );
    }
  }

  Future<void> _reclaimAfterDeletion(
    TrashPermanentDeleteResult deletion,
  ) async {
    if (!deletion.isDeleted) return;
    // The user-visible entity is already durably gone. Reclamation is an
    // idempotent completion pass and must not turn that successful deletion
    // into a false failure if storage cleanup needs startup recovery.
    await _mediaReclamation?.reclaimUnownedAssets();
  }

  Future<bool> _hasStagedMedia(String trashEntryId) async {
    final row = await _database
        .customSelect(
          'SELECT snapshot_json FROM patch5_trash_entries WHERE id = ? LIMIT 1',
          variables: [Variable.withString(trashEntryId)],
        )
        .getSingleOrNull();
    if (row == null) return false;
    try {
      final snapshot = (jsonDecode(row.read<String>('snapshot_json')) as Map)
          .cast<String, Object?>();
      return snapshot['files'] is List &&
          (snapshot['files'] as List).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Explicitly deletes the items the user selected. Unlike maintenance-style
  /// Empty Trash, a future/unknown kind is allowed through the individual
  /// verified delete boundary because the user selected and confirmed it.
  Future<TrashBatchResult> deleteSelected(Iterable<TrashItem> items) =>
      _deleteItems(items, skipUnknownKinds: false);

  /// Empty Trash remains fail-closed for future entity kinds that this build
  /// does not understand.
  Future<TrashBatchResult> empty(Iterable<TrashItem> items) =>
      _deleteItems(items, skipUnknownKinds: true);

  Future<TrashBatchResult> _deleteItems(
    Iterable<TrashItem> items, {
    required bool skipUnknownKinds,
  }) async {
    var deleted = 0;
    var blocked = 0;
    var recoveryRequired = 0;
    for (final item in items) {
      // Unknown/future kinds are intentionally not part of bulk cleanup.
      // They require the item's explicit, confirmed permanent-delete action
      // so maintenance or "Empty Trash" cannot discard recoverable data.
      if (skipUnknownKinds && item.kind == TrashItemKind.unknown) {
        recoveryRequired += 1;
        continue;
      }
      final result = await deletePermanently(item);
      if (result.isDeleted) {
        deleted += 1;
      } else if (result.status == TrashPermanentDeleteStatus.blocked) {
        blocked += 1;
      } else {
        recoveryRequired += 1;
      }
    }
    return TrashBatchResult(
      deleted: deleted,
      blocked: blocked,
      recoveryRequired: recoveryRequired,
    );
  }

  /// Expiry makes an item unavailable immediately. This maintenance pass is
  /// idempotent and may be retried at every safe application entry point.
  Future<void> purgeExpired() async {
    final now = _clock().millisecondsSinceEpoch;
    final rows = await _database
        .customSelect(
          '''SELECT id, entity_kind, snapshot_json, trashed_at, purge_after
         FROM patch5_trash_entries
         WHERE restored_at IS NULL AND purge_after <= ?
         ORDER BY purge_after ASC''',
          variables: [Variable.withInt(now)],
        )
        .get();
    for (final row in rows) {
      final item = _itemFromRow(
        id: row.read<String>('id'),
        kind: row.read<String>('entity_kind'),
        snapshotJson: row.read<String>('snapshot_json'),
        trashedAt: row.read<int>('trashed_at'),
        purgeAfter: row.read<int>('purge_after'),
        now: now,
      );
      if (item != null && item.kind != TrashItemKind.unknown) {
        await deletePermanently(item);
      }
    }
  }

  TrashItem? _itemFromRow({
    required String id,
    required String kind,
    required String snapshotJson,
    required int trashedAt,
    required int purgeAfter,
    required int now,
  }) {
    final itemKind = switch (kind) {
      'memory' => TrashItemKind.memory,
      'memory_photo' => TrashItemKind.memoryPhoto,
      'trip' => TrashItemKind.trip,
      'user_poi' => TrashItemKind.userPoi,
      'travel_book_project' => TrashItemKind.travelBookProject,
      'travel_book_page' => TrashItemKind.travelBookPage,
      _ => TrashItemKind.unknown,
    };
    if (itemKind == TrashItemKind.unknown) {
      return TrashItem(
        id: id,
        kind: itemKind,
        title: null,
        trashedAt: DateTime.fromMillisecondsSinceEpoch(trashedAt),
        purgeAfter: DateTime.fromMillisecondsSinceEpoch(purgeAfter),
        state: TrashItemState.unknownEntityKind,
      );
    }
    Map<String, Object?> snapshot = const {};
    try {
      snapshot = (jsonDecode(snapshotJson) as Map).cast<String, Object?>();
    } catch (_) {
      return TrashItem(
        id: id,
        kind: itemKind,
        title: null,
        trashedAt: DateTime.fromMillisecondsSinceEpoch(trashedAt),
        purgeAfter: DateTime.fromMillisecondsSinceEpoch(purgeAfter),
        state: TrashItemState.corruptSnapshot,
      );
    }
    final title = switch (itemKind) {
      TrashItemKind.memory => _nullableString(snapshot['title']),
      TrashItemKind.memoryPhoto => null,
      TrashItemKind.trip => _nullableString(snapshot['title']),
      TrashItemKind.userPoi => _nullableString(snapshot['name']),
      TrashItemKind.travelBookProject => _nullableString(
        (snapshot['project'] as Map?)?['title'],
      ),
      TrashItemKind.travelBookPage || TrashItemKind.unknown => null,
    };
    return TrashItem(
      id: id,
      kind: itemKind,
      title: title,
      trashedAt: DateTime.fromMillisecondsSinceEpoch(trashedAt),
      purgeAfter: DateTime.fromMillisecondsSinceEpoch(purgeAfter),
      state: purgeAfter <= now
          ? TrashItemState.expiredPendingPurge
          : TrashItemState.restorable,
    );
  }

  String? _nullableString(Object? value) {
    final normalized = value is String ? value.trim() : '';
    return normalized.isEmpty ? null : normalized;
  }
}
