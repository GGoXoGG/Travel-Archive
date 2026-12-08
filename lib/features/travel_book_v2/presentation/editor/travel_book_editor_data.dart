import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/database_providers.dart';
import '../../../../app/providers/travel_book_providers.dart';
import '../../../../core/database/app_database.dart';
import '../../application/travel_book_source_service.dart';
import '../../domain/travel_book_editor_state.dart';
import '../../domain/travel_book_source_spec.dart';

final travelBookEditorProjectProvider = StreamProvider.autoDispose
    .family<TravelBookProject?, String>((ref, projectId) {
      return ref
          .watch(travelBookProjectServiceProvider)
          .watchProject(projectId);
    });

final travelBookEditorPagesProvider = StreamProvider.autoDispose
    .family<List<TravelBookPage>, String>((ref, projectId) {
      return ref.watch(travelBookProjectServiceProvider).watchPages(projectId);
    });

@visibleForTesting
Stream<T> watchTravelBookEditorProjection<T>({
  required AppDatabase database,
  required Future<T?> Function() load,
}) async* {
  final initial = await load();
  if (initial != null) yield initial;
  await for (final _ in database.tableUpdates(
    TableUpdateQuery.onAllTables([
      database.travelBookProjects,
      database.travelBookMemorySelections,
      database.travelBookPages,
      database.travelBookPhotoMetrics,
      database.memoryEntries,
      database.photos,
      database.trips,
    ]),
  )) {
    final value = await load();
    // A project disappearing is a normal terminal state for the editor
    // projections: the nullable project provider owns the not-found UI. Keep
    // listening so an Undo can restore the same route without converting the
    // deletion into an uncaught provider error.
    if (value != null) yield value;
  }
}

final travelBookEditorSourceProvider = StreamProvider.autoDispose
    .family<TravelBookEditorSourceData, String>((ref, projectId) {
      final database = ref.watch(databaseProvider);
      // `load` runs again after table updates. Capture all dependencies while
      // this provider is alive instead of reading `ref` from that later async
      // callback, which can otherwise race auto-dispose when the editor exits.
      final projectService = ref.watch(travelBookProjectServiceProvider);
      final travelBookDao = ref.watch(travelBookDaoProvider);
      final sourceService = ref.watch(travelBookSourceServiceProvider);
      Future<TravelBookEditorSourceData?> load() async {
        final project = await projectService.getProject(projectId);
        if (project == null) return null;

        TravelBookSourceSpec? sourceSpec;
        final rawSource = project.sourceSnapshotJson?.trim();
        if (rawSource != null && rawSource.isNotEmpty) {
          try {
            sourceSpec = TravelBookSourceSpec.fromJsonString(rawSource);
          } on FormatException {
            // Legacy deleted-trip snapshots are not source specifications.
          }
        }
        final sourceTripId = project.sourceTripId?.trim();
        sourceSpec ??= sourceTripId == null || sourceTripId.isEmpty
            ? null
            : TravelBookSourceSpec.trip(
                tripId: sourceTripId,
                title: project.title,
              );
        if (sourceSpec == null) {
          return const TravelBookEditorSourceData(
            memories: <SourceMemory>[],
            photosByMemory: <String, List<SourcePhoto>>{},
          );
        }

        final selections = await travelBookDao.getMemorySelections(projectId);
        final includedIds = selections
            .where((selection) => selection.isIncluded)
            .map((selection) => selection.memoryId)
            .toSet();
        final source = await sourceService.resolveSource(
          sourceSpec,
          selectedMemoryIds: includedIds.isEmpty ? null : includedIds,
          localeTag: project.localeTag,
        );
        return TravelBookEditorSourceData(
          memories: source.memories,
          photosByMemory: source.photosByMemory,
        );
      }

      return watchTravelBookEditorProjection(database: database, load: load);
    });

final travelBookPolarstepsEditorStateProvider = StreamProvider.autoDispose
    .family<TravelBookEditorState, String>((ref, projectId) {
      final database = ref.watch(databaseProvider);
      final projectService = ref.watch(travelBookProjectServiceProvider);
      Future<TravelBookEditorState?> load() async {
        if (await projectService.getProject(projectId) == null) return null;
        try {
          return await projectService.getEditorState(projectId);
        } on StateError {
          // Only suppress the deletion race. A StateError while the project
          // still exists is a genuine editor defect and must remain visible.
          if (await projectService.getProject(projectId) == null) return null;
          rethrow;
        }
      }

      return watchTravelBookEditorProjection(database: database, load: load);
    });

class TravelBookEditorSourceData {
  final List<SourceMemory> memories;
  final Map<String, List<SourcePhoto>> photosByMemory;

  const TravelBookEditorSourceData({
    required this.memories,
    required this.photosByMemory,
  });

  int get totalPhotoCount =>
      photosByMemory.values.fold<int>(0, (sum, photos) => sum + photos.length);

  List<SourceMemory> get memoriesWithPhotos => memories
      .where(
        (memory) =>
            (photosByMemory[memory.id] ?? const <SourcePhoto>[]).isNotEmpty,
      )
      .toList(growable: false);

  SourcePhoto? firstPhotoForMemory(String memoryId) {
    final photos = photosByMemory[memoryId] ?? const <SourcePhoto>[];
    if (photos.isEmpty) return null;
    return photos.first;
  }
}
