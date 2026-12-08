import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/operations/patch5_operation_store.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_media_reference_service.dart';

class TrashedTravelBookProject {
  final String trashEntryId;
  final String projectId;
  final DateTime purgeAfter;

  const TrashedTravelBookProject({
    required this.trashEntryId,
    required this.projectId,
    required this.purgeAfter,
  });
}

class TrashedTravelBookPage {
  final String trashEntryId;
  final String pageId;
  final String projectId;

  const TrashedTravelBookPage({
    required this.trashEntryId,
    required this.pageId,
    required this.projectId,
  });
}

/// Travel Book-specific Trash. A Book owns a durable document, not a Trip
/// resource: deleting a Trip can therefore only change its source provenance,
/// while this service controls the Book's independent delete/Undo lifecycle.
class TravelBookReversibilityService {
  static const _retention = Duration(days: 30);

  final AppDatabase _db;
  final Patch5OperationStore _operations;
  final OperationCoordinator _coordinator;
  final DateTime Function() _clock;
  final TravelBookMediaReferences? _mediaReferences;

  TravelBookReversibilityService({
    required AppDatabase database,
    required Patch5OperationStore operations,
    OperationCoordinator? coordinator,
    DateTime Function()? clock,
    TravelBookMediaReferences? mediaReferences,
  }) : _db = database,
       _operations = operations,
       _coordinator = coordinator ?? OperationCoordinator(),
       _clock = clock ?? DateTime.now,
       _mediaReferences = mediaReferences;

  Future<OperationResult<TrashedTravelBookProject>> moveProjectToTrash(
    String projectId,
  ) {
    final operationId = IdGenerator.uuid();
    final id = projectId.trim();
    if (id.isEmpty) {
      return Future.value(
        OperationRejected(
          operationId: operationId,
          failure: const OperationFailure(
            code: OperationFailureCode.invalidEntityId,
            safeArgs: <String, Object?>{'entity': 'travelBook'},
          ),
        ),
      );
    }
    return _coordinator.run(
      key: 'trash-travel-book:$id',
      operationId: operationId,
      resources: <String>['data-plane/travel-book:$id'],
      action: () => _trashProject(id, operationId),
    );
  }

  Future<OperationResult<TrashedTravelBookProject>> _trashProject(
    String projectId,
    String operationId,
  ) async {
    final snapshot = await _loadProjectSnapshot(projectId);
    if (snapshot == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'travelBook'},
        ),
      );
    }
    final active = await _operations.findActiveByKey(
      'trash-travel-book:$projectId',
    );
    if (active != null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityBusy,
          safeArgs: <String, Object?>{'entity': 'travelBook'},
        ),
      );
    }
    final trashEntryId = IdGenerator.uuid();
    final now = _clock();
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'travel_book_project_trash',
        idempotencyKey: 'trash-travel-book:$projectId',
        payload: {'projectId': projectId, 'trashEntryId': trashEntryId},
        inverse: {
          'kind': 'restore_travel_book_project',
          'trashEntryId': trashEntryId,
        },
      );
      await _db.transaction(() async {
        await _db.customStatement(
          '''INSERT INTO patch5_trash_entries
              (id, operation_id, entity_kind, entity_id, snapshot_json,
               trashed_at, purge_after)
             VALUES (?, ?, 'travel_book_project', ?, ?, ?, ?)''',
          [
            trashEntryId,
            operationId,
            projectId,
            jsonEncode(snapshot.toJson()),
            now.millisecondsSinceEpoch,
            now.add(_retention).millisecondsSinceEpoch,
          ],
        );
        // Pages and selections cascade with the project, while their full
        // snapshots remain in Trash. Photo assets are only referenced by the
        // Book document and are deliberately not physically deleted here.
        await _db.customStatement(
          'DELETE FROM travel_book_projects WHERE id = ?',
          [projectId],
        );
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyProjectGraphChanged();
      // The Book stays a live media owner during its retention period. A
      // later Memory/Trip deletion must not make its reversible snapshot lose
      // a shared original before this Trash entry is permanently purged.
      await _operations.mark(operationId, Patch5OperationState.completed);
      return OperationSuccess(
        operationId: operationId,
        undoLabel: 'Undo',
        value: TrashedTravelBookProject(
          trashEntryId: trashEntryId,
          projectId: projectId,
          purgeAfter: now.add(_retention),
        ),
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          undoLabel: 'Undo',
          value: TrashedTravelBookProject(
            trashEntryId: trashEntryId,
            projectId: projectId,
            purgeAfter: now.add(_retention),
          ),
        );
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'travel_book_project_trash_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.deleteFailed,
          safeArgs: <String, Object?>{'entity': 'travelBook'},
        ),
      );
    }
  }

  Future<OperationResult<String>> restoreProject(String trashEntryId) async {
    final operationId = IdGenerator.uuid();
    final entry = await _entry(trashEntryId, 'travel_book_project');
    if (entry == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'trashedTravelBook'},
        ),
      );
    }
    final snapshot = _TravelBookProjectSnapshot.fromJson(entry.snapshot);
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'travel_book_project_restore',
        idempotencyKey: 'restore-travel-book:$trashEntryId',
        payload: {
          'trashEntryId': trashEntryId,
          'projectId': snapshot.project.id,
        },
      );
      await _db.transaction(() async {
        if (await _db.travelBookDao.getProject(snapshot.project.id) != null) {
          throw StateError('A Travel Book with this id already exists.');
        }
        await _db
            .into(_db.travelBookProjects)
            .insert(snapshot.project.toCompanion());
        await _db.batch((batch) {
          if (snapshot.selections.isNotEmpty) {
            batch.insertAll(
              _db.travelBookMemorySelections,
              snapshot.selections.map((selection) => selection.toCompanion()),
            );
          }
          if (snapshot.pages.isNotEmpty) {
            batch.insertAll(
              _db.travelBookPages,
              snapshot.pages.map((page) => page.toCompanion()),
            );
          }
        });
        // Reference reconstruction is part of publishing a restored Book.
        // Keeping it inside this transaction means a corrupt page spec or a
        // catalogue write failure leaves both the Trash snapshot and the
        // previously absent project in a retryable, coherent state.
        await _mediaReferences?.synchronizeProject(
          snapshot.project.id,
          requireComplete: true,
        );
        await _db.customStatement(
          'UPDATE patch5_trash_entries SET restored_at = ? WHERE id = ?',
          [_clock().millisecondsSinceEpoch, trashEntryId],
        );
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      await _operations.mark(operationId, Patch5OperationState.completed);
      await _operations.mark(entry.operationId, Patch5OperationState.undone);
      return OperationSuccess(
        operationId: operationId,
        value: snapshot.project.id,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          value: snapshot.project.id,
        );
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'travel_book_project_restore_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.restoreFailed,
          safeArgs: <String, Object?>{'entity': 'travelBook'},
        ),
      );
    }
  }

  Future<OperationResult<TrashedTravelBookPage>> removePage(
    String pageId,
  ) async {
    final operationId = IdGenerator.uuid();
    String? candidateProjectId;
    return _coordinator.runWithRevalidatedResources(
      key: 'trash-travel-book-page:$pageId',
      operationId: operationId,
      resolveResources: () async {
        final page = await _db.travelBookDao.getPage(pageId);
        candidateProjectId = page?.projectId;
        return <OperationResource>[
          OperationResource.legacy('data-plane/travel-book-page:$pageId'),
          if (candidateProjectId != null)
            OperationResource.travelBookPage(candidateProjectId!, pageId),
        ];
      },
      validateResources: (_) async {
        final page = await _db.travelBookDao.getPage(pageId);
        return page?.projectId == candidateProjectId;
      },
      action: () => _removePage(pageId, operationId),
    );
  }

  Future<OperationResult<TrashedTravelBookPage>> _removePage(
    String pageId,
    String operationId,
  ) async {
    final page = await _db.travelBookDao.getPage(pageId);
    if (page == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'travelBookPage'},
        ),
      );
    }
    if (TravelBookPageKind.values.byName(page.pageKind).isStructural) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.structuralEntity,
          safeArgs: <String, Object?>{'entity': 'travelBookPage'},
        ),
      );
    }
    final order = await _db.travelBookDao.getPagesByProject(page.projectId);
    final trashEntryId = IdGenerator.uuid();
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'travel_book_page_remove',
        idempotencyKey: 'trash-travel-book-page:$pageId',
        payload: {
          'pageId': pageId,
          'projectId': page.projectId,
          'trashEntryId': trashEntryId,
        },
        inverse: {
          'kind': 'restore_travel_book_page',
          'trashEntryId': trashEntryId,
        },
      );
      await _db.transaction(() async {
        await _db.customStatement(
          '''INSERT INTO patch5_trash_entries
              (id, operation_id, entity_kind, entity_id, snapshot_json,
               trashed_at, purge_after)
             VALUES (?, ?, 'travel_book_page', ?, ?, ?, ?)''',
          [
            trashEntryId,
            operationId,
            pageId,
            jsonEncode(
              _TravelBookPageTrashSnapshot(
                page: _TravelBookPageSnapshot.fromPage(page),
                originalOrder: order.map((item) => item.id).toList(),
              ).toJson(),
            ),
            _clock().millisecondsSinceEpoch,
            _clock().add(_retention).millisecondsSinceEpoch,
          ],
        );
        await _db.customStatement(
          'DELETE FROM travel_book_pages WHERE id = ?',
          [pageId],
        );
        await _reorderRemaining(page.projectId);
        await _markProjectDraftChanged(page.projectId);
        // Keep catalogue ownership while the page is restorable from Trash.
        // Permanent purge releases it; restore can therefore never point at a
        // file reclaimed during the retention window.
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      _notifyProjectGraphChanged();
      await _operations.mark(operationId, Patch5OperationState.completed);
      return OperationSuccess(
        operationId: operationId,
        undoLabel: 'Undo',
        value: TrashedTravelBookPage(
          trashEntryId: trashEntryId,
          pageId: pageId,
          projectId: page.projectId,
        ),
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          undoLabel: 'Undo',
          value: TrashedTravelBookPage(
            trashEntryId: trashEntryId,
            pageId: pageId,
            projectId: page.projectId,
          ),
        );
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'travel_book_page_remove_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.deleteFailed,
          safeArgs: <String, Object?>{'entity': 'travelBookPage'},
        ),
      );
    }
  }

  Future<OperationResult<String>> restorePage(String trashEntryId) async {
    final operationId = IdGenerator.uuid();
    final entry = await _entry(trashEntryId, 'travel_book_page');
    if (entry == null) {
      return OperationRejected(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.entityNotFound,
          safeArgs: <String, Object?>{'entity': 'trashedTravelBookPage'},
        ),
      );
    }
    final snapshot = _TravelBookPageTrashSnapshot.fromJson(entry.snapshot);
    var databaseCommitted = false;
    try {
      await _operations.prepare(
        id: operationId,
        kind: 'travel_book_page_restore',
        idempotencyKey: 'restore-travel-book-page:$trashEntryId',
        payload: {'trashEntryId': trashEntryId, 'pageId': snapshot.page.id},
      );
      await _db.transaction(() async {
        if (await _db.travelBookDao.getProject(snapshot.page.projectId) ==
            null) {
          throw StateError('The parent Travel Book is unavailable.');
        }
        if (await _db.travelBookDao.getPage(snapshot.page.id) != null) {
          throw StateError('A page with this id already exists.');
        }
        await _db.into(_db.travelBookPages).insert(snapshot.page.toCompanion());
        final current = await _db.travelBookDao.getPagesByProject(
          snapshot.page.projectId,
        );
        final currentIds = current.map((item) => item.id).toSet();
        final ordered = <String>[
          ...snapshot.originalOrder.where(currentIds.contains),
          ...current
              .map((item) => item.id)
              .where((id) => !snapshot.originalOrder.contains(id)),
        ];
        await _db.travelBookDao.reorderPages(ordered);
        await _markProjectDraftChanged(snapshot.page.projectId);
        // The restored page is not visible as a successful restore until its
        // complete document ownership has reached the shared media catalogue.
        // This uses the same Drift connection and transaction as page/order,
        // Trash state and operation metadata.
        await _mediaReferences?.synchronizeProject(
          snapshot.page.projectId,
          requireComplete: true,
        );
        await _db.customStatement(
          'UPDATE patch5_trash_entries SET restored_at = ? WHERE id = ?',
          [_clock().millisecondsSinceEpoch, trashEntryId],
        );
        await _operations.mark(
          operationId,
          Patch5OperationState.databaseCommitted,
        );
      });
      databaseCommitted = true;
      await _operations.mark(operationId, Patch5OperationState.completed);
      await _operations.mark(entry.operationId, Patch5OperationState.undone);
      return OperationSuccess(
        operationId: operationId,
        value: snapshot.page.id,
      );
    } catch (_) {
      if (databaseCommitted) {
        return OperationSuccess(
          operationId: operationId,
          value: snapshot.page.id,
        );
      }
      await _operations.mark(
        operationId,
        Patch5OperationState.failed,
        errorCode: 'travel_book_page_restore_failed',
      );
      return OperationFailed(
        operationId: operationId,
        failure: const OperationFailure(
          code: OperationFailureCode.restoreFailed,
          safeArgs: <String, Object?>{'entity': 'travelBookPage'},
        ),
      );
    }
  }

  Future<void> purgeExpiredEntry(
    String trashEntryId, {
    bool allowBeforeExpiry = false,
  }) async {
    final entry = await _entry(trashEntryId, null);
    if (entry == null ||
        (!allowBeforeExpiry &&
            entry.purgeAfter > _clock().millisecondsSinceEpoch)) {
      throw StateError('This Trash entry is not eligible for permanent purge.');
    }
    await _db.transaction(() async {
      if (entry.entityKind == 'travel_book_project') {
        await _mediaReferences?.forgetPurgedProject(entry.entityId);
      } else if (entry.entityKind == 'travel_book_page') {
        final snapshot = _TravelBookPageTrashSnapshot.fromJson(entry.snapshot);
        await _mediaReferences?.removePageReferences(
          projectId: snapshot.page.projectId,
          pageId: entry.entityId,
        );
      }
      await _db.customStatement(
        'DELETE FROM patch5_trash_entries WHERE id = ?',
        [trashEntryId],
      );
    });
  }

  Future<void> _reorderRemaining(String projectId) async {
    final remaining = await _db.travelBookDao.getPagesByProject(projectId);
    await _db.travelBookDao.reorderPages(
      remaining.map((page) => page.id).toList(),
    );
  }

  Future<void> _markProjectDraftChanged(String projectId) async {
    final project = await _db.travelBookDao.getProject(projectId);
    if (project == null) return;
    await _db.travelBookDao.updateProject(
      projectId,
      TravelBookProjectsCompanion(
        draftRevision: Value(project.draftRevision + 1),
        previewState: Value(TravelBookPreviewState.stale.name),
        updatedAt: Value(_clock().millisecondsSinceEpoch),
      ),
    );
  }

  void _notifyProjectGraphChanged() {
    _db.notifyUpdates({
      TableUpdate.onTable(_db.travelBookProjects),
      TableUpdate.onTable(_db.travelBookPages),
      TableUpdate.onTable(_db.travelBookMemorySelections),
      TableUpdate.onTable(_db.travelBookPhotoMetrics),
    });
  }

  Future<_TrashEntry?> _entry(String id, String? kind) async {
    final clauses = <String>['id = ?', 'restored_at IS NULL'];
    final variables = <Variable<Object>>[Variable.withString(id)];
    if (kind != null) {
      clauses.add('entity_kind = ?');
      variables.add(Variable.withString(kind));
    }
    final row = await _db
        .customSelect(
          'SELECT operation_id, entity_kind, entity_id, snapshot_json, purge_after FROM patch5_trash_entries WHERE ${clauses.join(' AND ')} LIMIT 1',
          variables: variables,
        )
        .getSingleOrNull();
    if (row == null) return null;
    return _TrashEntry(
      operationId: row.read<String>('operation_id'),
      entityKind: row.read<String>('entity_kind'),
      entityId: row.read<String>('entity_id'),
      snapshot: (jsonDecode(row.read<String>('snapshot_json')) as Map)
          .cast<String, Object?>(),
      purgeAfter: row.read<int>('purge_after'),
    );
  }

  Future<_TravelBookProjectSnapshot?> _loadProjectSnapshot(
    String projectId,
  ) async {
    final project = await _db.travelBookDao.getProject(projectId);
    if (project == null) return null;
    return _TravelBookProjectSnapshot(
      project: _TravelBookProjectRecord.fromProject(project),
      selections: (await _db.travelBookDao.getMemorySelections(
        projectId,
      )).map(_TravelBookSelectionSnapshot.fromSelection).toList(),
      pages: (await _db.travelBookDao.getPagesByProject(
        projectId,
      )).map(_TravelBookPageSnapshot.fromPage).toList(),
    );
  }
}

class _TrashEntry {
  final String operationId;
  final String entityKind;
  final String entityId;
  final Map<String, Object?> snapshot;
  final int purgeAfter;
  const _TrashEntry({
    required this.operationId,
    required this.entityKind,
    required this.entityId,
    required this.snapshot,
    required this.purgeAfter,
  });
}

class _TravelBookProjectSnapshot {
  final _TravelBookProjectRecord project;
  final List<_TravelBookSelectionSnapshot> selections;
  final List<_TravelBookPageSnapshot> pages;
  const _TravelBookProjectSnapshot({
    required this.project,
    required this.selections,
    required this.pages,
  });
  Map<String, Object?> toJson() => {
    'project': project.toJson(),
    'selections': selections.map((item) => item.toJson()).toList(),
    'pages': pages.map((item) => item.toJson()).toList(),
  };
  factory _TravelBookProjectSnapshot.fromJson(Map<String, Object?> json) =>
      _TravelBookProjectSnapshot(
        project: _TravelBookProjectRecord.fromJson(
          (json['project'] as Map).cast<String, Object?>(),
        ),
        selections: ((json['selections'] as List?) ?? const [])
            .map(
              (item) => _TravelBookSelectionSnapshot.fromJson(
                (item as Map).cast<String, Object?>(),
              ),
            )
            .toList(),
        pages: ((json['pages'] as List?) ?? const [])
            .map(
              (item) => _TravelBookPageSnapshot.fromJson(
                (item as Map).cast<String, Object?>(),
              ),
            )
            .toList(),
      );
}

class _TravelBookProjectRecord {
  final Map<String, Object?> value;
  const _TravelBookProjectRecord(this.value);
  String get id => value['id']! as String;
  factory _TravelBookProjectRecord.fromProject(TravelBookProject item) =>
      _TravelBookProjectRecord({
        'id': item.id,
        'sourceTripId': item.sourceTripId,
        'sourceState': item.sourceState,
        'sourceSnapshotJson': item.sourceSnapshotJson,
        'title': item.title,
        'subtitle': item.subtitle,
        'themeId': item.themeId,
        'formatId': item.formatId,
        'themeColorId': item.themeColorId,
        'coverPhotoId': item.coverPhotoId,
        'coverStyle': item.coverStyle,
        'titleAlignment': item.titleAlignment,
        'coverTitlePosition': item.coverTitlePosition,
        'bookAuthor': item.bookAuthor,
        'titlePagePhotoId': item.titlePagePhotoId,
        'localeTag': item.localeTag,
        'mapPagesEnabled': item.mapPagesEnabled,
        'showStepText': item.showStepText,
        'editorStateJson': item.editorStateJson,
        'editorStateVersion': item.editorStateVersion,
        'generatorVersion': item.generatorVersion,
        'layoutEngineVersion': item.layoutEngineVersion,
        'draftRevision': item.draftRevision,
        'generatedRevision': item.generatedRevision,
        'exportedRevision': item.exportedRevision,
        'lastGeneratedSpecJsonHash': item.lastGeneratedSpecJsonHash,
        'previewState': item.previewState,
        'status': item.status,
        'createdAt': item.createdAt,
        'updatedAt': item.updatedAt,
        'lastGeneratedAt': item.lastGeneratedAt,
      });
  factory _TravelBookProjectRecord.fromJson(Map<String, Object?> value) =>
      _TravelBookProjectRecord(value);
  Map<String, Object?> toJson() => value;
  TravelBookProjectsCompanion toCompanion() =>
      TravelBookProjectsCompanion.insert(
        id: id,
        sourceTripId: Value(value['sourceTripId'] as String?),
        sourceState: Value(value['sourceState']! as String),
        sourceSnapshotJson: Value(value['sourceSnapshotJson'] as String?),
        title: value['title']! as String,
        subtitle: Value(value['subtitle'] as String?),
        themeId: value['themeId']! as String,
        formatId: Value(value['formatId']! as String),
        themeColorId: Value(value['themeColorId']! as String),
        coverPhotoId: Value(value['coverPhotoId'] as String?),
        coverStyle: Value(value['coverStyle']! as String),
        titleAlignment: Value(value['titleAlignment']! as String),
        coverTitlePosition: Value(value['coverTitlePosition']! as String),
        bookAuthor: Value(value['bookAuthor'] as String?),
        titlePagePhotoId: Value(value['titlePagePhotoId'] as String?),
        localeTag: value['localeTag']! as String,
        mapPagesEnabled: Value(value['mapPagesEnabled']! as bool),
        showStepText: Value(value['showStepText']! as bool),
        editorStateJson: Value(value['editorStateJson'] as String?),
        editorStateVersion: Value(value['editorStateVersion']! as int),
        generatorVersion: Value(value['generatorVersion']! as int),
        layoutEngineVersion: Value(value['layoutEngineVersion']! as int),
        draftRevision: Value(value['draftRevision']! as int),
        generatedRevision: Value(value['generatedRevision']! as int),
        exportedRevision: Value(value['exportedRevision']! as int),
        lastGeneratedSpecJsonHash: Value(
          value['lastGeneratedSpecJsonHash'] as String?,
        ),
        previewState: Value(value['previewState']! as String),
        status: Value(value['status']! as String),
        createdAt: value['createdAt']! as int,
        updatedAt: value['updatedAt']! as int,
        lastGeneratedAt: Value(value['lastGeneratedAt'] as int?),
      );
}

class _TravelBookSelectionSnapshot {
  final String projectId;
  final String memoryId;
  final int sortOrder;
  final bool isIncluded;
  const _TravelBookSelectionSnapshot({
    required this.projectId,
    required this.memoryId,
    required this.sortOrder,
    required this.isIncluded,
  });
  factory _TravelBookSelectionSnapshot.fromSelection(
    TravelBookMemorySelection item,
  ) => _TravelBookSelectionSnapshot(
    projectId: item.projectId,
    memoryId: item.memoryId,
    sortOrder: item.sortOrder,
    isIncluded: item.isIncluded,
  );
  factory _TravelBookSelectionSnapshot.fromJson(Map<String, Object?> json) =>
      _TravelBookSelectionSnapshot(
        projectId: json['projectId']! as String,
        memoryId: json['memoryId']! as String,
        sortOrder: json['sortOrder']! as int,
        isIncluded: json['isIncluded']! as bool,
      );
  Map<String, Object?> toJson() => {
    'projectId': projectId,
    'memoryId': memoryId,
    'sortOrder': sortOrder,
    'isIncluded': isIncluded,
  };
  TravelBookMemorySelectionsCompanion toCompanion() =>
      TravelBookMemorySelectionsCompanion.insert(
        projectId: projectId,
        memoryId: memoryId,
        sortOrder: sortOrder,
        isIncluded: Value(isIncluded),
      );
}

class _TravelBookPageSnapshot {
  final String id;
  final String projectId;
  final int pageNumber;
  final String pageKind;
  final String templateId;
  final String? memoryId;
  final bool isManual;
  final String specJson;
  final int createdAt;
  final int updatedAt;
  const _TravelBookPageSnapshot({
    required this.id,
    required this.projectId,
    required this.pageNumber,
    required this.pageKind,
    required this.templateId,
    required this.memoryId,
    required this.isManual,
    required this.specJson,
    required this.createdAt,
    required this.updatedAt,
  });
  factory _TravelBookPageSnapshot.fromPage(TravelBookPage item) =>
      _TravelBookPageSnapshot(
        id: item.id,
        projectId: item.projectId,
        pageNumber: item.pageNumber,
        pageKind: item.pageKind,
        templateId: item.templateId,
        memoryId: item.memoryId,
        isManual: item.isManual,
        specJson: item.specJson,
        createdAt: item.createdAt,
        updatedAt: item.updatedAt,
      );
  factory _TravelBookPageSnapshot.fromJson(Map<String, Object?> json) =>
      _TravelBookPageSnapshot(
        id: json['id']! as String,
        projectId: json['projectId']! as String,
        pageNumber: json['pageNumber']! as int,
        pageKind: json['pageKind']! as String,
        templateId: json['templateId']! as String,
        memoryId: json['memoryId'] as String?,
        isManual: json['isManual']! as bool,
        specJson: json['specJson']! as String,
        createdAt: json['createdAt']! as int,
        updatedAt: json['updatedAt']! as int,
      );
  Map<String, Object?> toJson() => {
    'id': id,
    'projectId': projectId,
    'pageNumber': pageNumber,
    'pageKind': pageKind,
    'templateId': templateId,
    'memoryId': memoryId,
    'isManual': isManual,
    'specJson': specJson,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
  TravelBookPagesCompanion toCompanion() => TravelBookPagesCompanion.insert(
    id: id,
    projectId: projectId,
    pageNumber: pageNumber,
    pageKind: pageKind,
    templateId: templateId,
    memoryId: Value(memoryId),
    isManual: Value(isManual),
    specJson: specJson,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

class _TravelBookPageTrashSnapshot {
  final _TravelBookPageSnapshot page;
  final List<String> originalOrder;
  const _TravelBookPageTrashSnapshot({
    required this.page,
    required this.originalOrder,
  });
  Map<String, Object?> toJson() => {
    'page': page.toJson(),
    'originalOrder': originalOrder,
  };
  factory _TravelBookPageTrashSnapshot.fromJson(Map<String, Object?> json) =>
      _TravelBookPageTrashSnapshot(
        page: _TravelBookPageSnapshot.fromJson(
          (json['page'] as Map).cast<String, Object?>(),
        ),
        originalOrder: ((json['originalOrder'] as List?) ?? const [])
            .cast<String>(),
      );
}
