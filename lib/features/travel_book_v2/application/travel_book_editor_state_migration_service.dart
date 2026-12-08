import 'dart:convert';

import '../domain/travel_book_editor_state.dart';
import 'travel_book_memory_layout_solver.dart';

/// Deterministic, loss-averse migration for persisted Travel Book editor state.
///
/// The editor state is durable author intent. It must therefore be upgraded
/// before adaptive composition sees it; repairing only the generated pages
/// would make the same corruption return on the next save/regenerate cycle.
///
/// Migration rules deliberately prefer preservation over prettification:
/// - no photo id found anywhere in an old state is silently discarded;
/// - duplicate memberships are resolved by first authored occurrence;
/// - impossible >6-photo groups are split without reordering media;
/// - exact solver locks from an older solver generation are downgraded to the
///   broader public variant lock instead of being rebound to new geometry;
/// - future state versions fail closed so an older app cannot rewrite data it
///   does not understand.
class TravelBookEditorStateMigrationService {
  static const int currentVersion = travelBookEditorStateCurrentVersion;

  const TravelBookEditorStateMigrationService();

  TravelBookEditorState migrate(TravelBookEditorState state) {
    if (state.version > currentVersion) {
      throw UnsupportedError(
        'Travel Book editor state v${state.version} is newer than supported '
        'v$currentVersion.',
      );
    }

    final migratedSteps = <TravelBookEditorStepState>[
      for (final step in state.steps) _migrateStep(step),
    ];
    final changed =
        state.version != currentVersion ||
        !_sameStepIdentity(state.steps, migratedSteps);
    if (!changed) return state;
    return state.copyWith(
      version: currentVersion,
      steps: List<TravelBookEditorStepState>.unmodifiable(migratedSteps),
    );
  }

  TravelBookEditorStepState _migrateStep(TravelBookEditorStepState step) {
    // Build the lossless universe first. Old versions did not always keep
    // allPhotoIds/pageGroups/excludedPhotoIds perfectly synchronized.
    final allPhotoIds = _dedupe(<String>[
      ...step.allPhotoIds,
      for (final group in step.pageGroups) ...group.photoIds,
      ...step.excludedPhotoIds,
    ]);
    final allSet = allPhotoIds.toSet();
    final excluded = _dedupe(<String>[
      for (final id in step.excludedPhotoIds)
        if (allSet.contains(id)) id,
    ]);
    final excludedSet = excluded.toSet();

    final seenIncluded = <String>{};
    final groups = <TravelBookPhotoPageGroup>[];
    for (final source in step.pageGroups) {
      final ids = <String>[
        for (final id in source.photoIds)
          if (allSet.contains(id) &&
              !excludedSet.contains(id) &&
              seenIncluded.add(id))
            id,
      ];

      // Empty groups are an editor affordance, not a printable page. Preserve
      // at most one authored empty group only when the entire memory currently
      // has no included media; otherwise ghost groups are discarded.
      if (ids.isEmpty) continue;

      final wasChanged = !_sameStrings(ids, source.photoIds);
      final requiresSplit =
          ids.length > TravelBookPhotoPageGroup.maxPhotosPerPage;
      for (
        var cursor = 0;
        cursor < ids.length;
        cursor += TravelBookPhotoPageGroup.maxPhotosPerPage
      ) {
        final candidateEnd = cursor + TravelBookPhotoPageGroup.maxPhotosPerPage;
        final end = candidateEnd < ids.length ? candidateEnd : ids.length;
        final chunk = List<String>.unmodifiable(ids.sublist(cursor, end));
        final firstChunk = cursor == 0;
        final keepVariant = firstChunk && !requiresSplit && !wasChanged;
        final variant = keepVariant ? source.layoutVariantOverride : null;
        final planId = keepVariant
            ? _migratedPlanId(source.layoutPlanIdOverride)
            : null;
        final sourceHero = source.heroPhotoIdOverride?.trim();
        groups.add(
          TravelBookPhotoPageGroup(
            id: firstChunk
                ? source.id
                : '${source.id}__migrated_${cursor ~/ TravelBookPhotoPageGroup.maxPhotosPerPage + 1}',
            photoIds: chunk,
            layoutVariantOverride: variant,
            layoutPlanIdOverride: planId,
            // Hero intent follows the photo rather than the old page boundary.
            // When an oversized legacy group must be split, preserve the hero
            // on whichever migrated chunk actually contains it.
            heroPhotoIdOverride:
                sourceHero != null &&
                    sourceHero.isNotEmpty &&
                    chunk.contains(sourceHero)
                ? sourceHero
                : null,
          ),
        );
      }
    }

    // Manual page groups are the author's *selection*, not merely a legacy
    // pagination hint. A photo intentionally omitted from a manual grouping
    // must stay omitted; resurrecting it here causes exactly the historical
    // failure where a removed/moved photo reappears as a new page at the end
    // of the book. Only old non-manual/generated explicit groups are repaired
    // from allPhotoIds. A genuinely implicit automatic state (no groups) stays
    // implicit and is derived by runtime composition.
    final shouldRecoverOmittedLegacyPhotos =
        !step.photoGroupingIsManual && step.pageGroups.isNotEmpty;
    final omitted = shouldRecoverOmittedLegacyPhotos
        ? <String>[
            for (final id in allPhotoIds)
              if (!excludedSet.contains(id) && seenIncluded.add(id)) id,
          ]
        : const <String>[];
    for (
      var cursor = 0;
      cursor < omitted.length;
      cursor += TravelBookPhotoPageGroup.maxPhotosPerPage
    ) {
      final candidateEnd = cursor + TravelBookPhotoPageGroup.maxPhotosPerPage;
      final end = candidateEnd < omitted.length ? candidateEnd : omitted.length;
      groups.add(
        TravelBookPhotoPageGroup(
          id: '${step.memoryId}__migrated_recovered_${cursor ~/ TravelBookPhotoPageGroup.maxPhotosPerPage + 1}',
          photoIds: List<String>.unmodifiable(omitted.sublist(cursor, end)),
        ),
      );
    }

    final hasIncludedMedia = allPhotoIds.any((id) => !excludedSet.contains(id));
    if (groups.isEmpty && !hasIncludedMedia && step.pageGroups.isNotEmpty) {
      groups.add(
        TravelBookPhotoPageGroup(
          id: step.pageGroups.first.id,
          photoIds: const <String>[],
        ),
      );
    }

    return step.copyWith(
      allPhotoIds: List<String>.unmodifiable(allPhotoIds),
      pageGroups: List<TravelBookPhotoPageGroup>.unmodifiable(groups),
      excludedPhotoIds: List<String>.unmodifiable(excluded),
      // An old manually-authored plan remains manual. Automatic state is kept
      // automatic so the new engine may re-score its recovered grouping.
      photoGroupingIsManual: step.photoGroupingIsManual,
      narrativePlacement: step.narrativePlacement,
    );
  }

  String? _migratedPlanId(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    // Pre-versioned ids, old solver generations, and topology-only
    // `vN:label` values are not exact physical locks. Keep this definition in
    // one place with the solver so migration, composition and validation cannot
    // disagree about what durable exact author intent means.
    if (!const TravelBookMemoryLayoutSolver().isCurrentExactPlanId(value)) {
      return null;
    }
    return value;
  }

  List<String> _dedupe(List<String> values) {
    final seen = <String>{};
    return <String>[
      for (final raw in values)
        if (raw.trim().isNotEmpty && seen.add(raw.trim())) raw.trim(),
    ];
  }

  bool _sameStepIdentity(
    List<TravelBookEditorStepState> a,
    List<TravelBookEditorStepState> b,
  ) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (jsonEncode(a[index].toJson()) != jsonEncode(b[index].toJson())) {
        return false;
      }
    }
    return true;
  }

  bool _sameStrings(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }
}
