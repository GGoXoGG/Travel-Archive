import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/media/media_reference_store.dart';
import '../domain/travel_book_page_spec.dart';

abstract interface class TravelBookMediaReferences {
  Future<void> synchronizeProject(
    String projectId, {
    bool requireComplete = false,
  });

  Future<void> removePageReferences({
    required String projectId,
    required String pageId,
  });

  Future<void> forgetPurgedProject(String projectId);
}

/// Keeps a Travel Book document's media dependencies visible to the shared
/// media catalogue.  A Book stores photo paths in its immutable page specs,
/// so relying on `memory_entries` alone would incorrectly make shared images
/// eligible for physical deletion after a Memory is removed.
class TravelBookMediaReferenceService implements TravelBookMediaReferences {
  final AppDatabase _db;
  final MediaReferenceStore _references;

  TravelBookMediaReferenceService({
    required AppDatabase database,
    required MediaReferenceStore references,
  }) : _db = database,
       _references = references;

  @override
  Future<void> synchronizeProject(
    String projectId, {
    bool requireComplete = false,
  }) async {
    final id = projectId.trim();
    if (id.isEmpty) return;
    final project = await _db.travelBookDao.getProject(id);
    if (project == null) {
      await _references.unregisterTravelBookProject(id);
      return;
    }

    final entries = <TravelBookMediaReference>[];
    final photoIds = <String>{
      if (project.coverPhotoId?.trim().isNotEmpty == true)
        project.coverPhotoId!.trim(),
      if (project.titlePagePhotoId?.trim().isNotEmpty == true)
        project.titlePagePhotoId!.trim(),
    };
    final pathsByPhotoId = await _pathsForPhotoIds(photoIds);
    final coverPath = pathsByPhotoId[project.coverPhotoId];
    if (coverPath != null) {
      entries.add(
        TravelBookMediaReference(
          ownerId: '$id:cover',
          originalPath: coverPath,
          role: 'cover',
        ),
      );
    }
    final titlePath = pathsByPhotoId[project.titlePagePhotoId];
    if (titlePath != null) {
      entries.add(
        TravelBookMediaReference(
          ownerId: '$id:title-page',
          originalPath: titlePath,
          role: 'titlePage',
        ),
      );
    }

    final pages = await _db.travelBookDao.getPagesByProject(id);
    try {
      for (final page in pages) {
        final paths = _photoPathsFromSpec(page.specJson);
        for (var index = 0; index < paths.length; index++) {
          final path = paths[index].trim();
          if (path.isEmpty) continue;
          entries.add(
            TravelBookMediaReference(
              ownerId: '$id:page:${page.id}:$index',
              originalPath: path,
              role: 'page',
            ),
          );
        }
      }
    } on Object {
      // A legacy or corrupt page must not cause us to remove existing
      // references. Keep the previous catalogue state until the document can
      // be repaired explicitly.
      if (requireComplete) rethrow;
      return;
    }
    await _references.replaceTravelBookProjectReferences(id, entries);
  }

  /// Page deletion removes its document relationship, never the source file.
  @override
  Future<void> removePageReferences({
    required String projectId,
    required String pageId,
  }) => _references.unregisterTravelBookPage(
    projectId: projectId,
    pageId: pageId,
  );

  /// Invoked only after independent Book Trash has been permanently purged.
  @override
  Future<void> forgetPurgedProject(String projectId) =>
      _references.unregisterTravelBookProject(projectId);

  Future<Map<String, String>> _pathsForPhotoIds(Set<String> photoIds) async {
    if (photoIds.isEmpty) return const <String, String>{};
    final placeholders = List.filled(photoIds.length, '?').join(', ');
    final rows = await _db
        .customSelect(
          'SELECT id, local_path FROM photos WHERE id IN ($placeholders)',
          variables: [for (final id in photoIds) Variable.withString(id)],
        )
        .get();
    return {
      for (final row in rows)
        if (row.read<String>('local_path').trim().isNotEmpty)
          row.read<String>('id'): row.read<String>('local_path').trim(),
    };
  }

  List<String> _photoPathsFromSpec(String source) {
    try {
      final spec = TravelBookPageSpec.fromJsonString(source);
      final paths = <String>[];
      for (final block in spec.blocks) {
        switch (block) {
          case PhotoBlock():
            paths.add(block.localPath);
          case PhotoGridBlock():
            paths.addAll(block.photos.map((photo) => photo.localPath));
          default:
            break;
        }
      }
      return paths;
    } on ArgumentError {
      // A legacy template/page-kind enum may no longer be constructible even
      // though its persisted photo paths are still valid ownership evidence.
      final paths = <String>[];
      void visit(Object? value) {
        if (value is Map) {
          final localPath = value['localPath'];
          if (localPath is String && localPath.trim().isNotEmpty) {
            paths.add(localPath.trim());
          }
          for (final child in value.values) {
            visit(child);
          }
        } else if (value is List) {
          for (final child in value) {
            visit(child);
          }
        }
      }

      visit(jsonDecode(source));
      return paths;
    }
  }
}
