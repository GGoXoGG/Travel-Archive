import 'dart:io';

import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_source_service.dart';
import 'travel_book_memory_selection.dart';

/// Availability state decided before Travel Book page composition.
enum TravelBookMediaAvailability { original, thumbnailFallback, unavailable }

class TravelBookMediaPreflightIssue {
  final String code;
  final String photoId;
  final String memoryId;
  final String message;

  const TravelBookMediaPreflightIssue({
    required this.code,
    required this.photoId,
    required this.memoryId,
    required this.message,
  });
}

class TravelBookPreparedPhoto {
  final SourcePhoto source;
  final TravelBookMediaAvailability availability;
  final String exportPath;
  final String previewPath;

  const TravelBookPreparedPhoto({
    required this.source,
    required this.availability,
    required this.exportPath,
    required this.previewPath,
  });
}

class TravelBookMediaPreflightResult {
  final TravelBookEditorState editorState;
  final Map<String, List<SourcePhoto>> photosByMemory;
  final Map<String, PhotoMetrics> photoMetrics;
  final Map<String, TravelBookPreparedPhoto> preparedByPhotoId;
  final List<TravelBookMediaPreflightIssue> issues;

  const TravelBookMediaPreflightResult({
    required this.editorState,
    required this.photosByMemory,
    required this.photoMetrics,
    required this.preparedByPhotoId,
    required this.issues,
  });

  Set<String> get availablePhotoIds => preparedByPhotoId.keys.toSet();
}

/// Validates media before layout is decided.
///
/// This prevents a missing original from leaving an empty rectangle in the
/// final book. When the original is gone but the thumbnail is still usable,
/// export is deliberately redirected to the thumbnail rather than publishing
/// a broken image placeholder.
class TravelBookMediaPreflightService {
  final bool verifyFileSystem;

  const TravelBookMediaPreflightService({this.verifyFileSystem = true});

  TravelBookMediaPreflightResult prepare({
    required TravelBookEditorState editorState,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final issues = <TravelBookMediaPreflightIssue>[];
    final prepared = <String, TravelBookPreparedPhoto>{};
    final normalizedPhotosByMemory = <String, List<SourcePhoto>>{};

    // Photo ids are durable foreign keys throughout page specs. An ambiguous
    // id cannot be safely assigned to a memory, so fail closed before any
    // layout decision instead of silently letting the last map entry win.
    final occurrences = <String, int>{};
    for (final photos in photosByMemory.values) {
      for (final photo in photos) {
        occurrences.update(photo.id, (value) => value + 1, ifAbsent: () => 1);
      }
    }
    final ambiguousIds = <String>{
      for (final entry in occurrences.entries)
        if (entry.value > 1) entry.key,
    };

    for (final entry in photosByMemory.entries) {
      final normalized = <SourcePhoto>[];
      for (final photo in entry.value) {
        if (ambiguousIds.contains(photo.id)) {
          issues.add(
            TravelBookMediaPreflightIssue(
              code: 'ambiguous_media_id',
              photoId: photo.id,
              memoryId: photo.memoryId,
              message:
                  'Photo id occurs more than once and cannot be safely composed.',
            ),
          );
          continue;
        }
        if (photo.memoryId != entry.key) {
          issues.add(
            TravelBookMediaPreflightIssue(
              code: 'media_memory_mismatch',
              photoId: photo.id,
              memoryId: photo.memoryId,
              message:
                  'Photo memoryId does not match its photosByMemory bucket.',
            ),
          );
          continue;
        }
        final metrics = photoMetrics[photo.id];
        final metricsUsable =
            metrics != null &&
            metrics.width > 0 &&
            metrics.height > 0 &&
            metrics.aspectRatio.isFinite &&
            metrics.aspectRatio > 0;
        final original = _usablePath(photo.localPath);
        final thumbnail = _usablePath(photo.thumbnailPath);
        final availability = !metricsUsable
            ? TravelBookMediaAvailability.unavailable
            : original != null
            ? TravelBookMediaAvailability.original
            : thumbnail != null
            ? TravelBookMediaAvailability.thumbnailFallback
            : TravelBookMediaAvailability.unavailable;
        if (availability == TravelBookMediaAvailability.unavailable) {
          issues.add(
            TravelBookMediaPreflightIssue(
              code: 'missing_media',
              photoId: photo.id,
              memoryId: photo.memoryId,
              message: metricsUsable
                  ? 'Neither the original nor thumbnail can be resolved.'
                  : 'Photo metrics are missing or invalid; media is unsafe to layout.',
            ),
          );
          continue;
        }

        final exportPath = original ?? thumbnail!;
        final previewPath = thumbnail ?? original!;
        final normalizedPhoto = SourcePhoto(
          id: photo.id,
          memoryId: photo.memoryId,
          // If only the thumbnail survives, make it the export fallback too.
          // The durable source row is untouched; this is a composition snapshot.
          localPath: exportPath,
          thumbnailPath: previewPath,
          createdAt: photo.createdAt,
        );
        normalized.add(normalizedPhoto);
        prepared[photo.id] = TravelBookPreparedPhoto(
          source: normalizedPhoto,
          availability: availability,
          exportPath: exportPath,
          previewPath: previewPath,
        );
        if (availability == TravelBookMediaAvailability.thumbnailFallback) {
          issues.add(
            TravelBookMediaPreflightIssue(
              code: 'thumbnail_fallback',
              photoId: photo.id,
              memoryId: photo.memoryId,
              message:
                  'Original media is unavailable; thumbnail fallback used.',
            ),
          );
        }
      }
      normalizedPhotosByMemory[entry.key] = List<SourcePhoto>.unmodifiable(
        normalized,
      );
    }

    final availableIds = prepared.keys.toSet();
    final availableIdsByMemory = <String, Set<String>>{
      for (final entry in normalizedPhotosByMemory.entries)
        entry.key: <String>{for (final photo in entry.value) photo.id},
    };
    final normalizedSteps = <TravelBookEditorStepState>[
      for (final step in editorState.steps)
        _sanitizeStepForMemory(
          step,
          availableIdsByMemory[step.memoryId] ?? const <String>{},
        ),
    ];

    final firstAvailablePhotoId = _firstAvailablePhotoId(
      normalizedSteps,
      availableIds,
    );
    final currentCoverId = editorState.cover.coverPhotoId;
    final coverPhotoId =
        currentCoverId != null && availableIds.contains(currentCoverId)
        ? currentCoverId
        : firstAvailablePhotoId;
    final currentProfileId = editorState.titlePage.profilePhotoId;
    final profilePhotoId =
        currentProfileId != null && availableIds.contains(currentProfileId)
        ? currentProfileId
        : coverPhotoId;

    final sanitizedState = editorState.copyWith(
      cover: TravelBookCoverConfig(
        title: editorState.cover.title,
        subtitle: editorState.cover.subtitle,
        coverPhotoId: coverPhotoId,
        backgroundColorHex: editorState.cover.backgroundColorHex,
        backgroundColorIsManual: editorState.cover.backgroundColorIsManual,
        yearLabel: editorState.cover.yearLabel,
        titlePosition: editorState.cover.titlePosition,
      ),
      titlePage: TravelBookTitlePageConfig(
        title: editorState.titlePage.title,
        author: editorState.titlePage.author,
        profilePhotoId: profilePhotoId,
        subtitle: editorState.titlePage.subtitle,
      ),
      steps: List<TravelBookEditorStepState>.unmodifiable(normalizedSteps),
    );

    return TravelBookMediaPreflightResult(
      editorState: sanitizedState,
      photosByMemory: Map<String, List<SourcePhoto>>.unmodifiable(
        normalizedPhotosByMemory,
      ),
      photoMetrics: Map<String, PhotoMetrics>.unmodifiable({
        for (final entry in photoMetrics.entries)
          if (availableIds.contains(entry.key)) entry.key: entry.value,
      }),
      preparedByPhotoId: Map<String, TravelBookPreparedPhoto>.unmodifiable(
        prepared,
      ),
      issues: List<TravelBookMediaPreflightIssue>.unmodifiable(issues),
    );
  }

  TravelBookEditorStepState _sanitizeStepForMemory(
    TravelBookEditorStepState step,
    Set<String> allowedIds,
  ) {
    final sanitizedGroups = <TravelBookPhotoPageGroup>[];
    for (final group in step.pageGroups) {
      final sanitized = group.withPhotoIds(<String>[
        for (final id in group.photoIds)
          if (allowedIds.contains(id)) id,
      ]);
      // Empty groups are not printable author intent. Keeping one after media
      // disappeared used to leave a durable ghost page boundary that the
      // editor could later reinterpret as a place to append/reinsert media.
      // An intentionally empty manual selection is already represented
      // losslessly by `photoGroupingIsManual == true` plus zero groups, so the
      // safe preflight state is to remove every emptied group immediately.
      // `withPhotoIds` also clears an exact layout lock whenever membership
      // changed, preventing stale geometry from surviving the reflow.
      if (sanitized.photoIds.isNotEmpty) sanitizedGroups.add(sanitized);
    }

    return step.copyWith(
      allPhotoIds: <String>[
        for (final id in step.allPhotoIds)
          if (allowedIds.contains(id)) id,
      ],
      pageGroups: List<TravelBookPhotoPageGroup>.unmodifiable(sanitizedGroups),
      excludedPhotoIds: <String>[
        for (final id in step.excludedPhotoIds)
          if (allowedIds.contains(id)) id,
      ],
    );
  }

  String? _usablePath(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    if (!verifyFileSystem) return value;

    // The current preview/PDF renderers ultimately open every persisted media
    // path through dart:io File. A content:// URI therefore is *not* a usable
    // render asset even if Android can resolve it elsewhere in the app. Treat
    // it as unavailable here so composition reflows instead of reserving a
    // photo slot that export is guaranteed to fail to decode. A future URI
    // materializer can convert it to a real file before this boundary.
    if (value.startsWith('content://')) return null;
    try {
      final path = value.startsWith('file://')
          ? Uri.parse(value).toFilePath()
          : value;
      final file = File(path);
      return file.existsSync() && file.lengthSync() > 0 ? path : null;
    } catch (_) {
      return null;
    }
  }

  String? _firstAvailablePhotoId(
    List<TravelBookEditorStepState> steps,
    Set<String> availableIds,
  ) {
    for (final step in steps.where((value) => value.included)) {
      final intendedIds = resolveTravelBookSelectedPhotoIds(step);
      for (final photoId in intendedIds) {
        if (availableIds.contains(photoId)) return photoId;
      }
    }
    // Do not silently resurrect an excluded/unselected asset as the cover.
    return null;
  }
}
