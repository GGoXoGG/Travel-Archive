import '../domain/travel_book_editor_state.dart';

/// Canonical photo-selection policy for one Travel Book memory.
///
/// This deliberately lives outside the composer/editor/preflight services so
/// every layer agrees on which photos the user selected. In particular:
///
/// * Manual grouping is authoritative. An intentionally empty manual grouping
///   stays empty; the engine must never resurrect photos from [allPhotoIds].
/// * Automatic/legacy state may have no persisted page groups. In that case
///   all source photos except explicit exclusions are selected.
/// * IDs are trimmed, de-duplicated, and returned in stable author/source order.
List<String> resolveTravelBookSelectedPhotoIds(TravelBookEditorStepState step) {
  final candidates = step.photoGroupingIsManual
      ? step.includedPhotoIds
      : (step.includedPhotoIds.isNotEmpty
            ? step.includedPhotoIds
            : <String>[
                for (final id in step.allPhotoIds)
                  if (!step.excludedPhotoIds.contains(id)) id,
              ]);

  final seen = <String>{};
  return List<String>.unmodifiable(<String>[
    for (final rawId in candidates)
      if (rawId.trim().isNotEmpty && seen.add(rawId.trim())) rawId.trim(),
  ]);
}
