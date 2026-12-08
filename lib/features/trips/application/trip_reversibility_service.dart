import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/media/media_trash_service.dart';
import '../../../core/media/media_reference_store.dart';
import '../../../core/operations/patch5_operation_store.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/utils/id_generator.dart';

class TrashedTrip {
  final String trashEntryId;
  final String tripId;
  final DateTime purgeAfter;

  const TrashedTrip({
    required this.trashEntryId,
    required this.tripId,
    required this.purgeAfter,
  });
}

class MemoryTripAssociation {
  final String memoryId;
  final String? tripId;
  final String? previousTripId;

  const MemoryTripAssociation({
    required this.memoryId,
    required this.tripId,
    required this.previousTripId,
  });
}

class TripCoverChange {
  final String tripId;
  final String? previousCoverPath;
  final String? coverPath;

  const TripCoverChange({
    required this.tripId,
    required this.previousCoverPath,
    required this.coverPath,
  });
}

/// Reversible Trip operations. Deleting a trip deliberately detaches its
/// memories and its provenance link; it never deletes memories, books or
/// media. Travel Books remain accessible as standalone books until the Trip
/// is restored or permanently purged.
class TripReversibilityService {
  static const _retention = Duration(days: 30);

  final AppDatabase _db;
  final Patch5OperationStore _operations;
  final MediaTrashService _mediaTrash;
  final MediaReferenceStore _mediaReferences;
  final OperationCoordinator _coordinator;
  final DateTime Function() _clock;

  TripReversibilityService({
    required AppDatabase database,
    required Patch5OperationStore operations,
    required MediaTrashService mediaTrash,
    MediaReferenceStore? mediaReferences,
    OperationCoordinator? coordinator,
    DateTime Function()? clock,
  }) : _db = database,
       _operations = operations,
       _mediaTrash = mediaTrash,
       _mediaReferences = mediaReferences ?? MediaReferenceStore(database),
       _coordinator = coordinator ?? OperationCoordinator(),
       _clock = clock ?? DateTime.now;

  Future<OperationResult<TrashedTrip>> moveTripToTrash(String tripId) {
    final normalizedId = tripId.trim();
    final operationId = IdGenerator.uuid();
    if (normalizedId.isEmpty) {
      return Future.value(
        OperationRejected(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.invalidEntityId,
            safeArgs: <String, Object?>{'entity': 'trip'},
          ),
        ),
      );
    }
    return _coordinator.run(
      key: 'trash-trip:$normalizedId',
      operationId: operationId,
      resources: <String>[
        'data-plane/trip:$normalizedId',
        'data-plane/trip-membership',
      ],
      action: () => _moveTripToTrash(normalizedId, operationId),
    );
  }

  Future<OperationResult<TrashedTrip>> _moveTripToTrash(
    String tripId,
    String operationId,
  ) async {
    final snapshot = await _loadSnapshot(tripId);
    if (snapshot == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'trip'},
        ),
      );
    }
    final trashEntryId = IdGenerator.uuid();
    final now = _clock();
    final purgeAfter = now.add(_retention);
    var databaseCommitted = false;
    final trashedTrip = TrashedTrip(
      trashEntryId: trashEntryId,
      tripId: tripId,
      purgeAfter: purgeAfter,
    );
    try {
      final existing = await _operations.findActiveByKey('trash-trip:$tripId');
      if (existing != null) {
        return OperationRejected(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.entityBusy,
            safeArgs: <String, Object?>{'entity': 'trip'},
          ),
        );
      }
      await _operations.prepare(
        id: operationId,
        kind: 'trip_trash',
        idempotencyKey: 'trash-trip:$tripId',
        payload: {'tripId': tripId, 'trashEntryId': trashEntryId},
        inverse: {'kind': 'restore_trip', 'trashEntryId': trashEntryId},
      );
      await _operations.updatePayload(operationId, {
        'tripId': tripId,
        'trashEntryId': trashEntryId,
        // A Trip cover can be a shared photo. Deleting a Trip changes only
        // relationships, never the physical asset.
        'files': const <Map<String, Object?>>[],
      });
      await _operations.mark(operationId, Patch5OperationState.filesStaged);
      final encoded = snapshot.toJson(const <MediaTrashFile>[]);
      await _db.transaction(() async {
        await _db.customStatement(
          '''INSERT INTO patch5_trash_entries
              (id, operation_id, entity_kind, entity_id, snapshot_json,
               trashed_at, purge_after)
             VALUES (?, ?, 'trip', ?, ?, ?, ?)''',
          [
            trashEntryId,
            operationId,
            tripId,
            jsonEncode(encoded),
            now.millisecondsSinceEpoch,
            purgeAfter.millisecondsSinceEpoch,
          ],
        );
        await _detachBooksFromTrip(snapshot, deletedAt: now);
        await _db.customStatement('DELETE FROM trips WHERE id = ?', [tripId]);
        // Commit the recovery boundary together with the trip deletion. A
        // process death here must never make recovery put the cover file back
        // while the trip row remains gone.
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyTripGraphChanged();
      await _operations.mark(operationId, Patch5OperationState.completed);
      return OperationSuccess(
        operationId: operationId,
        undoLabel: 'Undo',
        value: trashedTrip,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          undoLabel: 'Undo',
          value: trashedTrip,
        );
      }
      final safeToFail = await _rollbackFilesIfPossible(
        files: const [],
        databaseCommitted: databaseCommitted,
      );
      await _operations.mark(
        operationId,
        safeToFail
            ? Patch5OperationState.failed
            : Patch5OperationState.recoveryRequired,
        errorCode: 'trip_trash_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.deleteFailed,
          safeArgs: <String, Object?>{'entity': 'trip'},
        ),
        recoveryRequired: !safeToFail,
      );
    }
  }

  Future<OperationResult<String>> restoreTrip(String trashEntryId) async {
    final operationId = IdGenerator.uuid();
    final entry = await _db
        .customSelect(
          '''SELECT operation_id, snapshot_json FROM patch5_trash_entries
         WHERE id = ? AND entity_kind = 'trip' AND restored_at IS NULL
         LIMIT 1''',
          variables: [Variable.withString(trashEntryId)],
        )
        .getSingleOrNull();
    if (entry == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'trashedTrip'},
        ),
      );
    }
    final snapshot = _TripTrashSnapshot.fromJson(
      (jsonDecode(entry.read<String>('snapshot_json')) as Map)
          .cast<String, Object?>(),
    );
    var databaseCommitted = false;
    try {
      final existing = await _operations.findActiveByKey(
        'restore-trip:$trashEntryId',
      );
      if (existing != null) {
        return OperationRejected(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.entityBusy,
            safeArgs: <String, Object?>{'entity': 'trip'},
          ),
        );
      }
      await _operations.prepare(
        id: operationId,
        kind: 'trip_restore',
        idempotencyKey: 'restore-trip:$trashEntryId',
        payload: {
          'trashEntryId': trashEntryId,
          'tripId': snapshot.tripId,
          'files': snapshot.files.map((file) => file.toJson()).toList(),
        },
      );
      // No Trip-owned file is restored here. The former cover can be shared
      // by memories or a book and must remain untouched.
      await _operations.mark(operationId, Patch5OperationState.filesStaged);
      await _db.transaction(() async {
        await _insertTrip(snapshot);
        await _restoreMemoryAssociations(snapshot);
        await _restoreBooks(snapshot);
        await _db.customStatement(
          'UPDATE patch5_trash_entries SET restored_at = ? WHERE id = ?',
          [_clock().millisecondsSinceEpoch, trashEntryId],
        );
        // Keep the journal and relational restore in one commit so recovery
        // only finalizes this operation; it never reverses committed files.
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyTripGraphChanged();
      await _operations.mark(operationId, Patch5OperationState.completed);
      await _operations.mark(
        entry.read<String>('operation_id'),
        Patch5OperationState.undone,
      );
      return OperationSuccess(operationId: operationId, value: snapshot.tripId);
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          value: snapshot.tripId,
        );
      }
      final safeToFail = await _rollbackRestoredFilesIfPossible(
        files: snapshot.files,
        filesRestored: false,
        databaseCommitted: databaseCommitted,
      );
      await _operations.mark(
        operationId,
        safeToFail
            ? Patch5OperationState.failed
            : Patch5OperationState.recoveryRequired,
        errorCode: 'trip_restore_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.restoreFailed,
          safeArgs: <String, Object?>{'entity': 'trip'},
        ),
        recoveryRequired: !safeToFail,
      );
    }
  }

  Future<OperationResult<MemoryTripAssociation>> setMemoryTrip({
    required String memoryId,
    String? tripId,
  }) async {
    final operationId = IdGenerator.uuid();
    final normalizedMemoryId = memoryId.trim();
    final normalizedTripId = tripId?.trim();
    if (normalizedMemoryId.isEmpty) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.invalidEntityId,
          safeArgs: <String, Object?>{'entity': 'memory'},
        ),
      );
    }
    return _coordinator.run(
      key: 'memory-trip:$normalizedMemoryId',
      operationId: operationId,
      resources: <String>[
        'data-plane/memory:$normalizedMemoryId',
        'data-plane/trip-membership',
        if (normalizedTripId != null && normalizedTripId.isNotEmpty)
          'data-plane/trip:$normalizedTripId',
      ],
      action: () async {
        final memory = await _db
            .customSelect(
              'SELECT trip_id FROM memory_entries WHERE id = ? LIMIT 1',
              variables: [Variable.withString(normalizedMemoryId)],
            )
            .getSingleOrNull();
        if (memory == null) {
          return OperationRejected(
            operationId: operationId,
            failure: const OperationFailure(
              code: OperationFailureCode.entityNotFound,
              safeArgs: <String, Object?>{'entity': 'memory'},
            ),
          );
        }
        if (normalizedTripId != null && normalizedTripId.isNotEmpty) {
          final trip = await _db
              .customSelect(
                'SELECT id FROM trips WHERE id = ? LIMIT 1',
                variables: [Variable.withString(normalizedTripId)],
              )
              .getSingleOrNull();
          if (trip == null) {
            return OperationRejected(
              operationId: operationId,
              failure: const OperationFailure(
                code: OperationFailureCode.entityNotFound,
                safeArgs: <String, Object?>{'entity': 'trip'},
              ),
            );
          }
        }
        final previousTripId = memory.readNullable<String>('trip_id');
        if (previousTripId == normalizedTripId ||
            (normalizedTripId?.isEmpty == true && previousTripId == null)) {
          return OperationSuccess(
            operationId: operationId,
            value: MemoryTripAssociation(
              memoryId: normalizedMemoryId,
              tripId: previousTripId,
              previousTripId: previousTripId,
            ),
          );
        }
        final successValue = MemoryTripAssociation(
          memoryId: normalizedMemoryId,
          tripId: normalizedTripId?.isEmpty == true ? null : normalizedTripId,
          previousTripId: previousTripId,
        );
        var databaseCommitted = false;
        try {
          await _operations.prepare(
            id: operationId,
            kind: 'memory_trip_assignment',
            idempotencyKey: 'memory-trip:$normalizedMemoryId',
            payload: {
              'memoryId': normalizedMemoryId,
              'tripId': normalizedTripId,
            },
            inverse: {'tripId': previousTripId},
          );
          await _db.transaction(() async {
            await _db.customStatement(
              'UPDATE memory_entries SET trip_id = ? WHERE id = ?',
              [
                normalizedTripId?.isEmpty == true ? null : normalizedTripId,
                normalizedMemoryId,
              ],
            );
            await _markTravelBookProjectsStaleForMemory(normalizedMemoryId);
            await _operations.mark(
              operationId,
              Patch5OperationState.databaseCommitted,
            );
          });
          databaseCommitted = true;
          await _operations.mark(operationId, Patch5OperationState.completed);
          _db.notifyUpdates({TableUpdate.onTable(_db.memoryEntries)});
          _db.notifyUserGeographyChanged(
            scopes: UserGeographyChangeScope.memoryEvidence,
          );
          return OperationSuccess(
            operationId: operationId,
            undoLabel: 'Undo',
            value: successValue,
          );
        } catch (_) {
          if (databaseCommitted) {
            _db.notifyUpdates({TableUpdate.onTable(_db.memoryEntries)});
            _db.notifyUserGeographyChanged(
              scopes: UserGeographyChangeScope.memoryEvidence,
            );
            return OperationSuccess(
              operationId: operationId,
              undoLabel: 'Undo',
              value: successValue,
            );
          }
          await _operations.mark(
            operationId,
            Patch5OperationState.failed,
            errorCode: 'memory_trip_assignment_failed',
          );
          return OperationFailed(
            operationId: operationId,
            failure: const OperationFailure(
              code: OperationFailureCode.relationshipUpdateFailed,
              safeArgs: <String, Object?>{
                'entity': 'memory',
                'relation': 'trip',
              },
            ),
          );
        }
      },
    );
  }

  /// Replays the inverse association captured by [setMemoryTrip]. It is safe
  /// only while the Memory still has the trip assigned by that forward action;
  /// a later user move is never silently overwritten.
  Future<OperationResult<MemoryTripAssociation>> undoMemoryTripAssociation(
    MemoryTripAssociation change,
  ) async {
    final current = await _db
        .customSelect(
          'SELECT trip_id FROM memory_entries WHERE id = ? LIMIT 1',
          variables: [Variable.withString(change.memoryId)],
        )
        .getSingleOrNull();
    if (current == null ||
        current.readNullable<String>('trip_id') != change.tripId) {
      return OperationRejected(
        operationId: IdGenerator.uuid(),
        failure: const OperationFailure(
          code: OperationFailureCode.resourceChanged,
          safeArgs: <String, Object?>{'entity': 'memory'},
        ),
      );
    }
    return setMemoryTrip(
      memoryId: change.memoryId,
      tripId: change.previousTripId,
    );
  }

  Future<OperationResult<TripCoverChange>> setTripCover({
    required String tripId,
    String? coverPath,
  }) {
    final operationId = IdGenerator.uuid();
    final normalizedTripId = tripId.trim();
    final normalizedPath = coverPath?.trim();
    if (normalizedTripId.isEmpty) {
      return Future.value(
        OperationRejected(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.invalidEntityId,
            safeArgs: <String, Object?>{'entity': 'trip'},
          ),
        ),
      );
    }
    return _coordinator.run(
      key: 'trip-cover:$normalizedTripId',
      operationId: operationId,
      resources: <String>['data-plane/trip:$normalizedTripId'],
      action: () => _setTripCover(
        tripId: normalizedTripId,
        coverPath: normalizedPath?.isEmpty == true ? null : normalizedPath,
        operationId: operationId,
      ),
    );
  }

  Future<OperationResult<TripCoverChange>> _setTripCover({
    required String tripId,
    required String? coverPath,
    required String operationId,
  }) async {
    final trip = await _db
        .customSelect(
          'SELECT cover_photo_path FROM trips WHERE id = ? LIMIT 1',
          variables: [Variable.withString(tripId)],
        )
        .getSingleOrNull();
    if (trip == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'trip'},
        ),
      );
    }
    final previous = trip.readNullable<String>('cover_photo_path');
    if (previous == coverPath) {
      return OperationSuccess(
        operationId: operationId,
        value: TripCoverChange(
          tripId: tripId,
          previousCoverPath: previous,
          coverPath: coverPath,
        ),
      );
    }
    var databaseCommitted = false;
    final successValue = TripCoverChange(
      tripId: tripId,
      previousCoverPath: previous,
      coverPath: coverPath,
    );
    try {
      await _operations.prepare(
        id: operationId,
        kind: coverPath == null ? 'trip_cover_remove' : 'trip_cover_replace',
        idempotencyKey: 'trip-cover:$tripId',
        payload: {'tripId': tripId, 'coverPath': coverPath},
        inverse: {'coverPath': previous},
      );
      await _db.transaction(() async {
        // Publish a typed table update as well as persisting the value. A raw
        // statement left Trip watchers showing the old cover until the route
        // or app was opened again, which made a durable choice look unstable.
        await (_db.update(_db.trips)..where((row) => row.id.equals(tripId)))
            .write(TripsCompanion(coverPhotoPath: Value(coverPath)));
        await _mediaReferences.unregisterTripCover(tripId);
        if (coverPath != null) {
          await _mediaReferences.registerTripCover(
            tripId: tripId,
            localPath: coverPath,
          );
        }
        // Replacing a cover merely releases one relation. The old original is
        // a candidate only after all Memory/Book relations are verified.
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      await _operations.mark(operationId, Patch5OperationState.completed);
      return OperationSuccess(
        operationId: operationId,
        undoLabel: 'Undo',
        value: successValue,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          undoLabel: 'Undo',
          value: successValue,
        );
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'trip_cover_change_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.mutationFailed,
          safeArgs: <String, Object?>{'entity': 'tripCover'},
        ),
      );
    }
  }

  Future<OperationResult<TripCoverChange>> undoTripCoverChange(
    TripCoverChange change,
  ) => setTripCover(tripId: change.tripId, coverPath: change.previousCoverPath);

  Future<void> purgeExpiredTrash() async {
    final rows = await _db
        .customSelect(
          '''SELECT id, operation_id FROM patch5_trash_entries
         WHERE entity_kind = 'trip' AND restored_at IS NULL AND purge_after <= ?''',
          variables: [Variable.withInt(_clock().millisecondsSinceEpoch)],
        )
        .get();
    for (final row in rows) {
      await purgeEntry(row.read<String>('id'));
    }
  }

  Future<void> purgeEntry(
    String trashEntryId, {
    bool allowBeforeExpiry = false,
  }) async {
    final entry = await _db
        .customSelect(
          '''SELECT entity_id, snapshot_json, purge_after
             FROM patch5_trash_entries
             WHERE id = ? AND entity_kind = 'trip' AND restored_at IS NULL
             LIMIT 1''',
          variables: [Variable.withString(trashEntryId)],
        )
        .getSingleOrNull();
    if (entry == null ||
        (!allowBeforeExpiry &&
            entry.read<int>('purge_after') > _clock().millisecondsSinceEpoch)) {
      throw StateError('This Trash entry is not eligible for permanent purge.');
    }
    final snapshot = _TripTrashSnapshot.fromJson(
      (jsonDecode(entry.read<String>('snapshot_json')) as Map)
          .cast<String, Object?>(),
    );
    await _db.transaction(() async {
      await _markBooksPermanentlyStandalone(snapshot);
      await _mediaReferences.unregisterTripCover(
        entry.read<String>('entity_id'),
      );
      await _db.customStatement(
        'DELETE FROM patch5_trash_entries WHERE id = ?',
        [trashEntryId],
      );
    });
  }

  Future<_TripTrashSnapshot?> _loadSnapshot(String tripId) async {
    final trip = await _db
        .customSelect(
          '''SELECT id, title, cover_photo_path, created_at
         FROM trips WHERE id = ? LIMIT 1''',
          variables: [Variable.withString(tripId)],
        )
        .getSingleOrNull();
    if (trip == null) return null;
    final memoryRows = await _db
        .customSelect(
          'SELECT id FROM memory_entries WHERE trip_id = ?',
          variables: [Variable.withString(tripId)],
        )
        .get();
    final projects = await _db
        .customSelect(
          '''SELECT id, title, subtitle, theme_id, format_id, theme_color_id,
                cover_photo_id, cover_style, title_alignment,
                cover_title_position, book_author, title_page_photo_id,
                locale_tag, map_pages_enabled, show_step_text,
                editor_state_json, editor_state_version, generator_version,
                layout_engine_version, draft_revision, generated_revision,
                exported_revision, last_generated_spec_json_hash, preview_state,
                status, created_at, updated_at, last_generated_at
         FROM travel_book_projects WHERE source_trip_id = ?''',
          variables: [Variable.withString(tripId)],
        )
        .get();
    final bookSnapshots = <_TravelBookSnapshot>[];
    for (final project in projects) {
      final projectId = project.read<String>('id');
      final selections = await _db
          .customSelect(
            '''SELECT memory_id, sort_order, is_included
           FROM travel_book_memory_selections WHERE project_id = ?''',
            variables: [Variable.withString(projectId)],
          )
          .get();
      final pages = await _db
          .customSelect(
            '''SELECT id, page_number, page_kind, template_id, memory_id,
                  is_manual, spec_json, created_at, updated_at
           FROM travel_book_pages WHERE project_id = ?''',
            variables: [Variable.withString(projectId)],
          )
          .get();
      bookSnapshots.add(
        _TravelBookSnapshot(
          project: _rowToProject(project),
          selections: selections
              .map(
                (row) => {
                  'memoryId': row.read<String>('memory_id'),
                  'sortOrder': row.read<int>('sort_order'),
                  'included': row.read<int>('is_included') == 1,
                },
              )
              .toList(growable: false),
          pages: pages
              .map(
                (row) => {
                  'id': row.read<String>('id'),
                  'pageNumber': row.read<int>('page_number'),
                  'pageKind': row.read<String>('page_kind'),
                  'templateId': row.read<String>('template_id'),
                  'memoryId': row.readNullable<String>('memory_id'),
                  'isManual': row.read<int>('is_manual') == 1,
                  'specJson': row.read<String>('spec_json'),
                  'createdAt': row.read<int>('created_at'),
                  'updatedAt': row.read<int>('updated_at'),
                },
              )
              .toList(growable: false),
        ),
      );
    }
    return _TripTrashSnapshot(
      tripId: trip.read<String>('id'),
      title: trip.read<String>('title'),
      coverPhotoPath: trip.readNullable<String>('cover_photo_path'),
      createdAt: trip.read<int>('created_at'),
      memoryIds: memoryRows.map((row) => row.read<String>('id')).toList(),
      books: bookSnapshots,
    );
  }

  Map<String, Object?> _rowToProject(QueryRow row) => {
    'id': row.read<String>('id'),
    'title': row.read<String>('title'),
    'subtitle': row.readNullable<String>('subtitle'),
    'themeId': row.read<String>('theme_id'),
    'formatId': row.read<String>('format_id'),
    'themeColorId': row.read<String>('theme_color_id'),
    'coverPhotoId': row.readNullable<String>('cover_photo_id'),
    'coverStyle': row.read<String>('cover_style'),
    'titleAlignment': row.read<String>('title_alignment'),
    'coverTitlePosition': row.read<String>('cover_title_position'),
    'bookAuthor': row.readNullable<String>('book_author'),
    'titlePagePhotoId': row.readNullable<String>('title_page_photo_id'),
    'localeTag': row.read<String>('locale_tag'),
    'mapPagesEnabled': row.read<int>('map_pages_enabled') == 1,
    'showStepText': row.read<int>('show_step_text') == 1,
    'editorStateJson': row.readNullable<String>('editor_state_json'),
    'editorStateVersion': row.read<int>('editor_state_version'),
    'generatorVersion': row.read<int>('generator_version'),
    'layoutEngineVersion': row.read<int>('layout_engine_version'),
    'draftRevision': row.read<int>('draft_revision'),
    'generatedRevision': row.read<int>('generated_revision'),
    'exportedRevision': row.read<int>('exported_revision'),
    'lastGeneratedSpecJsonHash': row.readNullable<String>(
      'last_generated_spec_json_hash',
    ),
    'previewState': row.read<String>('preview_state'),
    'status': row.read<String>('status'),
    'createdAt': row.read<int>('created_at'),
    'updatedAt': row.read<int>('updated_at'),
    'lastGeneratedAt': row.readNullable<int>('last_generated_at'),
  };

  Future<void> _insertTrip(_TripTrashSnapshot snapshot) {
    return _db.customStatement(
      'INSERT INTO trips (id, title, cover_photo_path, created_at) VALUES (?, ?, ?, ?)',
      [
        snapshot.tripId,
        snapshot.title,
        snapshot.coverPhotoPath,
        snapshot.createdAt,
      ],
    );
  }

  Future<void> _restoreMemoryAssociations(_TripTrashSnapshot snapshot) async {
    if (snapshot.memoryIds.isEmpty) return;
    final placeholders = List.filled(snapshot.memoryIds.length, '?').join(',');
    await _db.customStatement(
      // A user may have assigned a detached memory to another trip while the
      // original trip was in Trash. Undo restores only the association that
      // deletion cleared; it must not overwrite a newer user decision.
      'UPDATE memory_entries SET trip_id = ? '
      'WHERE id IN ($placeholders) AND trip_id IS NULL',
      [snapshot.tripId, ...snapshot.memoryIds],
    );
  }

  Future<void> _restoreBooks(_TripTrashSnapshot snapshot) async {
    for (final book in snapshot.books) {
      final project = book.project;
      await _db.customStatement(
        '''UPDATE travel_book_projects
           SET source_trip_id = ?, source_state = 'linked',
               source_snapshot_json = NULL, updated_at = ?
           WHERE id = ? AND source_trip_id IS NULL
             AND source_state = 'source_deleted' ''',
        [snapshot.tripId, _clock().millisecondsSinceEpoch, project['id']],
      );
    }
  }

  Future<void> _detachBooksFromTrip(
    _TripTrashSnapshot snapshot, {
    required DateTime deletedAt,
  }) async {
    final sourceSnapshot = jsonEncode({
      'sourceTripId': snapshot.tripId,
      'sourceTitle': snapshot.title,
      'deletedAt': deletedAt.toUtc().toIso8601String(),
    });
    await _db.customStatement(
      '''UPDATE travel_book_projects
         SET source_trip_id = NULL, source_state = 'source_deleted',
             source_snapshot_json = ?, updated_at = ?
         WHERE source_trip_id = ?''',
      [sourceSnapshot, deletedAt.millisecondsSinceEpoch, snapshot.tripId],
    );
  }

  Future<void> _markBooksPermanentlyStandalone(
    _TripTrashSnapshot snapshot,
  ) async {
    if (snapshot.books.isEmpty) return;
    final ids = snapshot.books
        .map((book) => book.project['id'] as String?)
        .whereType<String>()
        .toList(growable: false);
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    await _db.customStatement(
      '''UPDATE travel_book_projects
         SET source_state = 'standalone', updated_at = ?
         WHERE id IN ($placeholders) AND source_trip_id IS NULL''',
      [_clock().millisecondsSinceEpoch, ...ids],
    );
  }

  Future<void> _markTravelBookProjectsStaleForMemory(String memoryId) {
    return _db.customStatement(
      '''UPDATE travel_book_projects SET preview_state = 'stale', updated_at = ?
         WHERE id IN (
           SELECT project_id FROM travel_book_memory_selections WHERE memory_id = ?
           UNION SELECT project_id FROM travel_book_pages WHERE memory_id = ?
         )''',
      [_clock().millisecondsSinceEpoch, memoryId, memoryId],
    );
  }

  void _notifyTripGraphChanged() {
    _db.notifyUpdates({
      TableUpdate.onTable(_db.trips),
      TableUpdate.onTable(_db.memoryEntries),
      TableUpdate.onTable(_db.travelBookProjects),
    });
  }

  Future<bool> _rollbackFilesIfPossible({
    required List<MediaTrashFile> files,
    required bool databaseCommitted,
  }) async {
    if (databaseCommitted) return false;
    if (files.isEmpty) return true;
    try {
      await _mediaTrash.restore(files);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _rollbackRestoredFilesIfPossible({
    required List<MediaTrashFile> files,
    required bool filesRestored,
    required bool databaseCommitted,
  }) async {
    if (databaseCommitted || !filesRestored || files.isEmpty) {
      return !databaseCommitted;
    }
    try {
      await _mediaTrash.returnToTrash(files);
      return true;
    } catch (_) {
      return false;
    }
  }
}

class _TripTrashSnapshot {
  final String tripId;
  final String title;
  final String? coverPhotoPath;
  final int createdAt;
  final List<String> memoryIds;
  final List<_TravelBookSnapshot> books;
  final List<MediaTrashFile> files;

  const _TripTrashSnapshot({
    required this.tripId,
    required this.title,
    required this.coverPhotoPath,
    required this.createdAt,
    required this.memoryIds,
    required this.books,
    this.files = const [],
  });

  Map<String, Object?> toJson(List<MediaTrashFile> stagedFiles) => {
    'tripId': tripId,
    'title': title,
    'coverPhotoPath': coverPhotoPath,
    'createdAt': createdAt,
    'memoryIds': memoryIds,
    'books': books.map((book) => book.toJson()).toList(),
    'files': stagedFiles.map((file) => file.toJson()).toList(),
  };

  factory _TripTrashSnapshot.fromJson(Map<String, Object?> json) {
    List<Map<String, Object?>> mapList(String key) =>
        ((json[key] as List?) ?? const [])
            .map((value) => (value as Map).cast<String, Object?>())
            .toList(growable: false);
    return _TripTrashSnapshot(
      tripId: json['tripId']! as String,
      title: json['title']! as String,
      coverPhotoPath: json['coverPhotoPath'] as String?,
      createdAt: json['createdAt']! as int,
      memoryIds: ((json['memoryIds'] as List?) ?? const []).cast<String>(),
      books: mapList('books').map(_TravelBookSnapshot.fromJson).toList(),
      files: mapList('files').map(MediaTrashFile.fromJson).toList(),
    );
  }
}

class _TravelBookSnapshot {
  final Map<String, Object?> project;
  final List<Map<String, Object?>> selections;
  final List<Map<String, Object?>> pages;

  const _TravelBookSnapshot({
    required this.project,
    required this.selections,
    required this.pages,
  });

  Map<String, Object?> toJson() => {
    'project': project,
    'selections': selections,
    'pages': pages,
  };

  factory _TravelBookSnapshot.fromJson(Map<String, Object?> json) {
    List<Map<String, Object?>> list(String key) =>
        ((json[key] as List?) ?? const [])
            .map((value) => (value as Map).cast<String, Object?>())
            .toList(growable: false);
    return _TravelBookSnapshot(
      project: (json['project']! as Map).cast<String, Object?>(),
      selections: list('selections'),
      pages: list('pages'),
    );
  }
}
