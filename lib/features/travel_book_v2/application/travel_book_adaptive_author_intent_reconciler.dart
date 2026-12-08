import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_adaptive_memory_page_validator.dart';
import 'travel_book_memory_layout_solver.dart';

/// Minimal persisted-page snapshot needed to import author edits made on the
/// old page-level editing path into the canonical Adaptive V4 editor state.
///
/// Keeping this value independent from Drift rows means composition/domain
/// code never needs to know about the database representation.
class TravelBookAdaptiveAuthorIntentPage {
  final int pageNumber;
  final String? memoryId;
  final bool isManual;
  final TravelBookPageSpec spec;

  const TravelBookAdaptiveAuthorIntentPage({
    required this.pageNumber,
    required this.memoryId,
    required this.isManual,
    required this.spec,
  });
}

class TravelBookAdaptiveAuthorIntentReconciliation {
  final TravelBookEditorState state;
  final List<String> diagnostics;
  final int importedTextOverrideCount;
  final int importedPhotoOverrideCount;

  /// True when the persisted printed memory sequence proved that the author
  /// had reordered chapters/pages on the legacy page-level path and that order
  /// was assimilated into canonical EditorState.
  final bool importedMemoryOrder;

  const TravelBookAdaptiveAuthorIntentReconciliation({
    required this.state,
    this.diagnostics = const <String>[],
    this.importedTextOverrideCount = 0,
    this.importedPhotoOverrideCount = 0,
    this.importedMemoryOrder = false,
  });

  bool get changed =>
      importedTextOverrideCount > 0 ||
      importedPhotoOverrideCount > 0 ||
      importedMemoryOrder;
}

class TravelBookAdaptiveAuthorIntentNormalization {
  final TravelBookEditorState state;
  final List<String> diagnostics;
  final int downgradedPlanLockCount;
  final int clearedLayoutLockCount;
  final int clearedHeroOverrideCount;

  const TravelBookAdaptiveAuthorIntentNormalization({
    required this.state,
    this.diagnostics = const <String>[],
    this.downgradedPlanLockCount = 0,
    this.clearedLayoutLockCount = 0,
    this.clearedHeroOverrideCount = 0,
  });

  bool get changed =>
      downgradedPlanLockCount > 0 ||
      clearedLayoutLockCount > 0 ||
      clearedHeroOverrideCount > 0;
}

/// Imports legacy page-level author edits *before* adaptive composition.
///
/// Older Travel Book editor code could persist TextBlock.userOverride and
/// PhotoBlock(source: "user") directly in generated pages. Replaying those
/// edits after pagination is unsafe: a longer note can require another page,
/// and replacing a photo can invalidate the exact no-crop geometry. Adaptive
/// V4 therefore treats the durable [TravelBookEditorState] as the only author
/// intent source and assimilates legacy page edits into that state first.
///
/// The operation is deliberately deterministic and idempotent. Once the
/// reconciled state is saved, a second reconciliation sees the same semantic
/// state and produces no further mutation.
class TravelBookAdaptiveAuthorIntentReconciler {
  final TravelBookMemoryLayoutSolver _layoutSolver;

  const TravelBookAdaptiveAuthorIntentReconciler({
    TravelBookMemoryLayoutSolver layoutSolver =
        const TravelBookMemoryLayoutSolver(),
  }) : _layoutSolver = layoutSolver;

  /// Revalidates durable layout locks against the exact media geometry that
  /// survived media preflight. This is intentionally a state transformation,
  /// not merely a renderer warning: leaving an impossible exact lock persisted
  /// would make every subsequent regenerate rediscover the same stale intent.
  ///
  /// Loss policy is conservative. If only the exact plan id became invalid but
  /// its broader public variant still has a valid no-crop plan, the variant is
  /// preserved. Only when the variant itself is physically impossible is the
  /// whole layout lock cleared. Photo order/group membership and narrative
  /// placement are never changed here.
  TravelBookAdaptiveAuthorIntentNormalization normalizeForMedia({
    required TravelBookEditorState state,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    var downgradedPlanLocks = 0;
    var clearedLocks = 0;
    var clearedHeroes = 0;
    final diagnostics = <String>[];
    final nextSteps = <TravelBookEditorStepState>[];

    for (final step in state.steps) {
      var stepChanged = false;
      final nextGroups = <TravelBookPhotoPageGroup>[];
      for (final sourceGroup in step.pageGroups) {
        var group = sourceGroup;

        // Hero is durable author intent, but it is a *physical* promise too:
        // the selected photo must survive media preflight and there must still
        // be an editorially usable no-crop arrangement where that photo is
        // genuinely dominant. Never preserve the hero string while silently
        // rendering it in an equal/smaller tile.
        final sourceHero = group.heroPhotoIdOverride?.trim();
        if (sourceHero != null && sourceHero.isNotEmpty) {
          final heroMetrics = photoMetrics[sourceHero];
          final heroValid =
              group.photoIds.contains(sourceHero) &&
              heroMetrics != null &&
              heroMetrics.aspectRatio.isFinite &&
              heroMetrics.aspectRatio > 0;
          if (!heroValid) {
            final hadExactPlan =
                group.layoutPlanIdOverride?.trim().isNotEmpty == true;
            group = group.withHeroPhotoOverride(null);
            stepChanged = true;
            clearedHeroes += 1;
            if (hadExactPlan) {
              downgradedPlanLocks += 1;
              diagnostics.add(
                'author_layout_plan_downgraded_after_hero_clear:${step.memoryId}:${sourceGroup.id}',
              );
            }
            diagnostics.add(
              'author_hero_cleared_missing_geometry:${step.memoryId}:${sourceGroup.id}:$sourceHero',
            );
          }
        }

        if (group.photoIds.isEmpty) {
          if (group.heroPhotoIdOverride != null) {
            final hadExactPlan =
                group.layoutPlanIdOverride?.trim().isNotEmpty == true;
            group = group.withHeroPhotoOverride(null);
            stepChanged = true;
            clearedHeroes += 1;
            if (hadExactPlan) downgradedPlanLocks += 1;
            diagnostics.add(
              'author_hero_cleared_empty_page:${step.memoryId}:${sourceGroup.id}',
            );
          }
          if (group.hasLayoutOverride) {
            group = group.withLayoutPlanOverride(variant: null, planId: null);
            stepChanged = true;
            clearedLocks += 1;
            diagnostics.add(
              'author_layout_lock_cleared_empty_page:${step.memoryId}:${sourceGroup.id}',
            );
          }
          nextGroups.add(group);
          continue;
        }

        List<double>? ratiosFor(TravelBookPhotoPageGroup candidate) {
          final result = <double>[];
          for (final photoId in _layoutOrderForGroup(candidate)) {
            final metrics = photoMetrics[photoId];
            if (metrics == null ||
                !metrics.aspectRatio.isFinite ||
                metrics.aspectRatio <= 0) {
              return null;
            }
            result.add(metrics.aspectRatio);
          }
          return result.isEmpty ? null : result;
        }

        var ratios = ratiosFor(group);
        if (ratios == null) {
          // This should normally be impossible after media preflight, but this
          // public normalizer also fails closed when called independently. A
          // hero cannot be promised if the geometry of *another* page photo is
          // unknown because dominance cannot be proven against that photo.
          if (group.heroPhotoIdOverride != null) {
            final hadExactPlan =
                group.layoutPlanIdOverride?.trim().isNotEmpty == true;
            group = group.withHeroPhotoOverride(null);
            stepChanged = true;
            clearedHeroes += 1;
            if (hadExactPlan) {
              downgradedPlanLocks += 1;
              diagnostics.add(
                'author_layout_plan_downgraded_after_hero_clear:${step.memoryId}:${sourceGroup.id}',
              );
            }
            diagnostics.add(
              'author_hero_cleared_incomplete_page_geometry:${step.memoryId}:${sourceGroup.id}',
            );
          }
          if (group.hasLayoutOverride) {
            group = group.withLayoutPlanOverride(variant: null, planId: null);
            stepChanged = true;
            clearedLocks += 1;
            diagnostics.add(
              'author_layout_lock_cleared_missing_geometry:${step.memoryId}:${sourceGroup.id}',
            );
          }
          nextGroups.add(group);
          continue;
        }

        // Revalidate hero dominance even when there is no explicit layout lock.
        // File replacement can keep the same photo id while changing its aspect
        // ratio enough that an old hero promise is no longer physically
        // achievable. Preserve hero identity when possible and release geometry
        // intent first; clear hero only when *no* strict editor layout can honor
        // it for the current media set.
        if (group.heroPhotoIdOverride != null) {
          final heroPlans = _layoutSolver.editorHeroCompatiblePlans(
            aspectRatios: ratios,
          );
          if (heroPlans.isEmpty) {
            final hadExactPlan =
                group.layoutPlanIdOverride?.trim().isNotEmpty == true;
            final clearedHero = group.heroPhotoIdOverride!;
            group = group.withHeroPhotoOverride(null);
            stepChanged = true;
            clearedHeroes += 1;
            if (hadExactPlan) {
              downgradedPlanLocks += 1;
              diagnostics.add(
                'author_layout_plan_downgraded_after_hero_clear:${step.memoryId}:${sourceGroup.id}',
              );
            }
            diagnostics.add(
              'author_hero_cleared_no_dominant_layout:${step.memoryId}:${sourceGroup.id}:$clearedHero',
            );
            // Hero promotion changes aspect-ratio order. Recompute before
            // validating any remaining broad layout lock.
            ratios = ratiosFor(group)!;
          }
        }

        if (!group.hasLayoutOverride) {
          nextGroups.add(group);
          continue;
        }

        if (group.photoIds.length == 1) {
          final variant = group.layoutVariantOverride;
          final isSinglePhotoVariant =
              variant == TravelBookLayoutVariant.singlePhotoCard ||
              variant == TravelBookLayoutVariant.singlePhotoStory ||
              variant == TravelBookLayoutVariant.singlePhotoStoryReversed;
          if (isSinglePhotoVariant) {
            if (group.layoutPlanIdOverride?.trim().isNotEmpty == true) {
              group = group.withLayoutPlanOverride(
                variant: variant,
                planId: null,
              );
              stepChanged = true;
              downgradedPlanLocks += 1;
              diagnostics.add(
                'author_single_photo_plan_normalized:${step.memoryId}:${sourceGroup.id}',
              );
            }
            nextGroups.add(group);
            continue;
          }
        }

        final hasHero = group.heroPhotoIdOverride?.trim().isNotEmpty == true;
        final runtimeBase = _layoutSolver.compatiblePlans(aspectRatios: ratios);
        final runtimePlans = hasHero
            ? runtimeBase
                  .where(_layoutSolver.isLeadSlotDominant)
                  .toList(growable: false)
            : runtimeBase;
        final editorPlans = hasHero
            ? _layoutSolver.editorHeroCompatiblePlans(aspectRatios: ratios)
            : _layoutSolver.editorCompatiblePlans(aspectRatios: ratios);
        final requestedVariant = group.layoutVariantOverride;
        final requestedPlanId = group.layoutPlanIdOverride?.trim();
        final hasExactPlanRequest =
            requestedPlanId != null && requestedPlanId.isNotEmpty;

        // A current exact physical lock is the strongest geometry intent, but
        // when hero identity is also present that exact plan must still make
        // slot zero physically dominant. Variant-only locks likewise stay only
        // inside the strict hero-compatible editor subset. This prevents a
        // source dimension change from producing a persisted hero/layout pair
        // that production composition can never satisfy.
        final exactPlanCompatible =
            hasExactPlanRequest &&
            _layoutSolver.isCurrentExactPlanId(requestedPlanId) &&
            runtimePlans.any(
              (plan) =>
                  _layoutSolver.matchesPlanId(plan, requestedPlanId) &&
                  (requestedVariant == null ||
                      plan.variant == requestedVariant),
            );
        final variantCompatible =
            requestedVariant == null ||
            editorPlans.any((plan) => plan.variant == requestedVariant);

        if (hasExactPlanRequest && exactPlanCompatible) {
          nextGroups.add(group);
          continue;
        }
        if (!hasExactPlanRequest && variantCompatible) {
          nextGroups.add(group);
          continue;
        }

        if (hasExactPlanRequest &&
            !exactPlanCompatible &&
            variantCompatible &&
            requestedVariant != null) {
          nextGroups.add(
            group.withLayoutPlanOverride(
              variant: requestedVariant,
              planId: null,
            ),
          );
          stepChanged = true;
          downgradedPlanLocks += 1;
          diagnostics.add(
            'author_layout_plan_downgraded_to_variant:${step.memoryId}:${group.id}',
          );
          continue;
        }

        nextGroups.add(
          group.withLayoutPlanOverride(variant: null, planId: null),
        );
        stepChanged = true;
        clearedLocks += 1;
        diagnostics.add(
          hasHero
              ? 'author_layout_lock_cleared_hero_incompatible:${step.memoryId}:${group.id}'
              : 'author_layout_lock_cleared_incompatible:${step.memoryId}:${group.id}',
        );
      }

      nextSteps.add(
        stepChanged
            ? step.copyWith(
                pageGroups: List<TravelBookPhotoPageGroup>.unmodifiable(
                  nextGroups,
                ),
              )
            : step,
      );
    }

    return TravelBookAdaptiveAuthorIntentNormalization(
      state: downgradedPlanLocks == 0 && clearedLocks == 0 && clearedHeroes == 0
          ? state
          : state.copyWith(
              steps: List<TravelBookEditorStepState>.unmodifiable(nextSteps),
            ),
      diagnostics: List<String>.unmodifiable(diagnostics),
      downgradedPlanLockCount: downgradedPlanLocks,
      clearedLayoutLockCount: clearedLocks,
      clearedHeroOverrideCount: clearedHeroes,
    );
  }

  TravelBookAdaptiveAuthorIntentReconciliation reconcile({
    required TravelBookEditorState state,
    required List<TravelBookAdaptiveAuthorIntentPage> persistedPages,
  }) {
    if (state.steps.isEmpty || persistedPages.isEmpty) {
      return TravelBookAdaptiveAuthorIntentReconciliation(state: state);
    }

    final pagesByMemory = <String, List<TravelBookAdaptiveAuthorIntentPage>>{};
    for (final page in persistedPages) {
      final memoryId = page.memoryId?.trim();
      if (page.isManual ||
          memoryId == null ||
          memoryId.isEmpty ||
          !TravelBookAdaptiveMemoryPageValidator.adaptiveTemplates.contains(
            page.spec.templateId,
          )) {
        continue;
      }
      pagesByMemory
          .putIfAbsent(memoryId, () => <TravelBookAdaptiveAuthorIntentPage>[])
          .add(page);
    }
    for (final pages in pagesByMemory.values) {
      pages.sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    }

    // Legacy page reordering lived only in persisted pageNumber values. Import
    // that sequence before per-memory reconciliation so source synchronization
    // cannot snap chapters back to chronological order on the next regenerate.
    final orderedPersistedPages = <TravelBookAdaptiveAuthorIntentPage>[
      for (final page in persistedPages)
        if (!page.isManual &&
            page.memoryId?.trim().isNotEmpty == true &&
            TravelBookAdaptiveMemoryPageValidator.adaptiveTemplates.contains(
              page.spec.templateId,
            ))
          page,
    ]..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    final stateIds = state.steps.map((step) => step.memoryId).toSet();
    final persistedMemoryOrder = <String>[];
    final persistedSeen = <String>{};
    for (final page in orderedPersistedPages) {
      final memoryId = page.memoryId!.trim();
      if (stateIds.contains(memoryId) && persistedSeen.add(memoryId)) {
        persistedMemoryOrder.add(memoryId);
      }
    }
    var importedMemoryOrder = false;
    var workingSteps = List<TravelBookEditorStepState>.from(state.steps);
    // EditorState is the durable source once the author has explicitly chosen
    // an order. Persisted page numbers are consulted only to migrate books
    // created before that provenance flag existed; otherwise a freshly saved
    // order would immediately be overwritten by the previous generation.
    if (!state.memoryOrderIsManual && persistedMemoryOrder.length >= 2) {
      final persistedSet = persistedMemoryOrder.toSet();
      final currentComparable = <String>[
        for (final step in workingSteps)
          if (persistedSet.contains(step.memoryId)) step.memoryId,
      ];
      if (!_stringListsEqual(currentComparable, persistedMemoryOrder)) {
        final byId = <String, TravelBookEditorStepState>{
          for (final step in workingSteps) step.memoryId: step,
        };
        final emitted = <String>{};
        workingSteps = <TravelBookEditorStepState>[
          for (final id in persistedMemoryOrder)
            if (emitted.add(id) && byId[id] != null) byId[id]!,
          for (final step in state.steps)
            if (emitted.add(step.memoryId)) step,
        ];
        importedMemoryOrder = true;
      }
    }

    var textOverrideCount = 0;
    var photoOverrideCount = 0;
    final diagnostics = <String>[];
    final nextSteps = <TravelBookEditorStepState>[];

    for (final step in workingSteps) {
      final pages = pagesByMemory[step.memoryId];
      if (pages == null || pages.isEmpty) {
        nextSteps.add(step);
        continue;
      }

      var next = step;
      final importedFields = <String>[];

      final titleOverride = _firstNonEmptyUserTextOverride(pages, 'title');
      if (titleOverride != null) {
        final valueChanged = titleOverride != next.title;
        final provenanceChanged = !next.titleIsManual;
        if (valueChanged || provenanceChanged) {
          next = next.copyWith(title: titleOverride, titleIsManual: true);
          textOverrideCount += 1;
          importedFields.add('title');
        }
      }

      final locationOverride = _firstUserTextOverride(pages, 'locationLabel');
      if (locationOverride.found) {
        final valueChanged =
            locationOverride.value != (next.locationLabel ?? '');
        final provenanceChanged = !next.locationLabelIsManual;
        if (valueChanged || provenanceChanged) {
          next = next.copyWith(
            locationLabel: locationOverride.value,
            locationLabelIsManual: true,
          );
          textOverrideCount += 1;
          importedFields.add('locationLabel');
        }
      }

      final dateOverride = _firstUserTextOverride(pages, 'date');
      if (dateOverride.found) {
        final valueChanged = dateOverride.value != next.dateLabel;
        final provenanceChanged = !next.dateLabelIsManual;
        if (valueChanged || provenanceChanged) {
          next = next.copyWith(
            dateLabel: dateOverride.value,
            dateLabelIsManual: true,
          );
          textOverrideCount += 1;
          importedFields.add('date');
        }
      }

      if (_hasUserTextOverride(pages, 'note')) {
        final note = _reconstructDisplayedNarrative(pages);
        final valueChanged = note != (next.note ?? '');
        final provenanceChanged = !next.noteIsManual;
        if (valueChanged || provenanceChanged) {
          next = next.copyWith(note: note, noteIsManual: true);
          textOverrideCount += 1;
          importedFields.add('note');
        }
      }

      if (importedFields.isNotEmpty) {
        diagnostics.add(
          'legacy_author_text_override_imported:${step.memoryId}:'
          '${importedFields.join(',')}',
        );
      }

      // As above, page-level overrides are a legacy migration source, not a
      // competing source of truth. Once Studio owns a manual grouping, reading
      // the previous generation back into it can resurrect stale slot order.
      if (!next.photoGroupingIsManual && _hasUserPhotoOrLayoutOverride(pages)) {
        final rebuilt = _rebuildPhotoGroups(step: next, pages: pages);
        if (rebuilt != null && rebuilt.ignoredLayoutLockCount > 0) {
          diagnostics.add(
            'legacy_author_layout_lock_ignored:${step.memoryId}:'
            '${rebuilt.ignoredLayoutLockCount}',
          );
        }
        if (rebuilt != null &&
            rebuilt.importedOverrideCount > 0 &&
            !_groupsEqual(next.pageGroups, rebuilt.groups)) {
          final selected = <String>{
            for (final group in rebuilt.groups) ...group.photoIds,
          };
          next = next.copyWith(
            pageGroups: rebuilt.groups,
            photoGroupingIsManual: true,
            excludedPhotoIds: <String>[
              for (final id in next.excludedPhotoIds)
                if (!selected.contains(id)) id,
            ],
          );
          photoOverrideCount += rebuilt.importedOverrideCount;
          diagnostics.add(
            'legacy_author_photo_override_imported:${step.memoryId}:'
            '${selected.length}',
          );
        } else if (rebuilt != null &&
            rebuilt.importedOverrideCount > 0 &&
            !next.photoGroupingIsManual) {
          // Even when page membership happens to be identical, a valid
          // page-level user replacement/layout lock is explicit author intent.
          // Freeze that grouping so a later source refresh cannot absorb media.
          next = next.copyWith(photoGroupingIsManual: true);
          photoOverrideCount += rebuilt.importedOverrideCount;
          diagnostics.add(
            'legacy_author_photo_grouping_locked:${step.memoryId}',
          );
        }
      }

      nextSteps.add(next);
    }

    if (importedMemoryOrder) {
      diagnostics.add(
        'legacy_author_memory_order_imported:${persistedMemoryOrder.join(',')}',
      );
    }
    final nextState = state.copyWith(
      memoryOrderIsManual: importedMemoryOrder
          ? true
          : state.memoryOrderIsManual,
      steps: List<TravelBookEditorStepState>.unmodifiable(nextSteps),
    );
    return TravelBookAdaptiveAuthorIntentReconciliation(
      state: nextState,
      diagnostics: List<String>.unmodifiable(diagnostics),
      importedTextOverrideCount: textOverrideCount,
      importedPhotoOverrideCount: photoOverrideCount,
      importedMemoryOrder: importedMemoryOrder,
    );
  }

  String? _firstNonEmptyUserTextOverride(
    List<TravelBookAdaptiveAuthorIntentPage> pages,
    String field,
  ) {
    for (final page in pages) {
      for (final block in page.spec.blocks) {
        if (block is! TextBlock ||
            block.field != field ||
            block.userOverride == null) {
          continue;
        }
        final normalized = _normalizeSingleLine(block.userOverride!);
        if (normalized.isNotEmpty) return normalized;
      }
    }
    return null;
  }

  ({bool found, String value}) _firstUserTextOverride(
    List<TravelBookAdaptiveAuthorIntentPage> pages,
    String field,
  ) {
    for (final page in pages) {
      for (final block in page.spec.blocks) {
        if (block is! TextBlock ||
            block.field != field ||
            block.userOverride == null) {
          continue;
        }
        return (found: true, value: _normalizeSingleLine(block.userOverride!));
      }
    }
    return (found: false, value: '');
  }

  bool _hasUserTextOverride(
    List<TravelBookAdaptiveAuthorIntentPage> pages,
    String field,
  ) {
    for (final page in pages) {
      for (final block in page.spec.blocks) {
        if (block is TextBlock &&
            block.field == field &&
            block.userOverride != null) {
          return true;
        }
      }
    }
    return false;
  }

  String _reconstructDisplayedNarrative(
    List<TravelBookAdaptiveAuthorIntentPage> pages,
  ) {
    final chunks = <String>[];
    for (final page in pages) {
      for (final block in page.spec.blocks) {
        if (block is! TextBlock || block.field != 'note') continue;
        final normalized = _normalizeNarrativeChunk(block.displayValue);
        if (normalized.isNotEmpty) chunks.add(normalized);
      }
    }
    return chunks.join('\n\n');
  }

  bool _hasUserPhotoOrLayoutOverride(
    List<TravelBookAdaptiveAuthorIntentPage> pages,
  ) {
    for (final page in pages) {
      for (final photo in _photosInSpec(page.spec)) {
        if (photo.source == 'user') return true;
      }
      final layout = _firstPhotoLayout(page.spec);
      if (layout?.userLocked == true) return true;
    }
    return false;
  }

  _RebuiltPhotoGroups? _rebuildPhotoGroups({
    required TravelBookEditorStepState step,
    required List<TravelBookAdaptiveAuthorIntentPage> pages,
  }) {
    final allowed = step.allPhotoIds.map((id) => id.trim()).toSet();
    final globallySeen = <String>{};
    final rebuilt = <TravelBookPhotoPageGroup>[];
    var importedOverrideCount = 0;
    var ignoredLayoutLockCount = 0;
    var groupOrdinal = 0;

    for (final page in pages) {
      final ordered = _photosInSpec(page.spec)
        ..sort((a, b) => a.slot.compareTo(b.slot));
      final layout = _firstPhotoLayout(page.spec);
      final ids = <String>[];
      final retainedPhotos = <PhotoBlock>[];
      var hasRetainedUserPhotoOverride = false;
      for (final photo in ordered) {
        final id = photo.photoId.trim();
        if (id.isEmpty || !allowed.contains(id) || !globallySeen.add(id)) {
          continue;
        }
        ids.add(id);
        retainedPhotos.add(photo);
        if (photo.source == 'user') hasRetainedUserPhotoOverride = true;
      }
      if (ids.isEmpty) continue;

      // A persisted lock is importable only when it names an exact plan that
      // the *current* solver can produce for the exact retained media/order.
      // Merely carrying `solverVersion == current` is insufficient: arbitrary
      // or stale plan ids would otherwise become durable editor state and be
      // re-rejected on every regenerate.
      final hasExactLayoutLock =
          retainedPhotos.length == ordered.length &&
          _isExactLayoutLockCompatible(
            spec: page.spec,
            layout: layout,
            photos: retainedPhotos,
          );
      if (layout?.userLocked == true && !hasExactLayoutLock) {
        ignoredLayoutLockCount += 1;
      }
      if (hasRetainedUserPhotoOverride || hasExactLayoutLock) {
        importedOverrideCount += 1;
      }

      for (
        var offset = 0;
        offset < ids.length;
        offset += TravelBookPhotoPageGroup.maxPhotosPerPage
      ) {
        final candidateEnd = offset + TravelBookPhotoPageGroup.maxPhotosPerPage;
        final end = candidateEnd < ids.length ? candidateEnd : ids.length;
        final chunk = List<String>.unmodifiable(ids.sublist(offset, end));
        final preservesWholePage = offset == 0 && end == ids.length;
        final exactExisting = _matchingExistingGroup(step.pageGroups, chunk);
        final canPreserveLayoutLock = preservesWholePage && hasExactLayoutLock;

        rebuilt.add(
          TravelBookPhotoPageGroup(
            id:
                exactExisting?.id ??
                '${step.memoryId}__recovered_${page.pageNumber}_$groupOrdinal',
            photoIds: chunk,
            layoutVariantOverride: canPreserveLayoutLock
                ? page.spec.layoutVariant
                : exactExisting?.layoutVariantOverride,
            layoutPlanIdOverride: canPreserveLayoutLock
                ? layout!.planId
                : exactExisting?.layoutPlanIdOverride,
            heroPhotoIdOverride:
                exactExisting?.heroPhotoIdOverride != null &&
                    chunk.contains(exactExisting!.heroPhotoIdOverride)
                ? exactExisting.heroPhotoIdOverride
                : null,
          ),
        );
        groupOrdinal += 1;
      }
    }

    if (rebuilt.isEmpty) return null;
    return _RebuiltPhotoGroups(
      groups: List<TravelBookPhotoPageGroup>.unmodifiable(rebuilt),
      importedOverrideCount: importedOverrideCount,
      ignoredLayoutLockCount: ignoredLayoutLockCount,
    );
  }

  bool _isExactLayoutLockCompatible({
    required TravelBookPageSpec spec,
    required PhotoLayoutBlock? layout,
    required List<PhotoBlock> photos,
  }) {
    if (layout?.userLocked != true || photos.isEmpty) return false;
    if (layout!.solverVersion !=
        TravelBookMemoryLayoutSolver.currentSolverVersion) {
      return false;
    }
    final planId = layout.planId?.trim();
    if (!_layoutSolver.isCurrentExactPlanId(planId)) return false;
    final plans = _layoutSolver.compatiblePlans(
      aspectRatios: <double>[for (final photo in photos) photo.aspectRatio],
    );
    for (final plan in plans) {
      if (!_layoutSolver.matchesPlanId(plan, planId)) continue;
      final persistedVariant = spec.layoutVariant;
      if (persistedVariant != null && plan.variant != persistedVariant) {
        continue;
      }
      return true;
    }
    return false;
  }

  List<PhotoBlock> _photosInSpec(TravelBookPageSpec spec) {
    final photos = <PhotoBlock>[];
    for (final block in spec.blocks) {
      if (block is PhotoBlock) {
        photos.add(block);
      } else if (block is PhotoGridBlock) {
        photos.addAll(block.photos);
      }
    }
    return photos;
  }

  PhotoLayoutBlock? _firstPhotoLayout(TravelBookPageSpec spec) {
    for (final block in spec.blocks) {
      if (block is PhotoLayoutBlock) return block;
    }
    return null;
  }

  TravelBookPhotoPageGroup? _matchingExistingGroup(
    List<TravelBookPhotoPageGroup> groups,
    List<String> ids,
  ) {
    for (final group in groups) {
      if (_stringListsEqual(group.photoIds, ids)) return group;
    }
    return null;
  }

  bool _groupsEqual(
    List<TravelBookPhotoPageGroup> left,
    List<TravelBookPhotoPageGroup> right,
  ) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      final a = left[index];
      final b = right[index];
      if (a.id != b.id ||
          !_stringListsEqual(a.photoIds, b.photoIds) ||
          a.layoutVariantOverride != b.layoutVariantOverride ||
          a.layoutPlanIdOverride != b.layoutPlanIdOverride ||
          a.heroPhotoIdOverride != b.heroPhotoIdOverride) {
        return false;
      }
    }
    return true;
  }

  List<String> _layoutOrderForGroup(TravelBookPhotoPageGroup group) {
    final hero = group.heroPhotoIdOverride?.trim();
    if (hero == null || hero.isEmpty || !group.photoIds.contains(hero)) {
      return group.photoIds;
    }
    return <String>[
      hero,
      for (final id in group.photoIds)
        if (id != hero) id,
    ];
  }

  bool _stringListsEqual(List<String> left, List<String> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  String _normalizeSingleLine(String value) =>
      value.replaceAll(RegExp(r'\s+'), ' ').trim();

  String _normalizeNarrativeChunk(String value) => value
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trimRight())
      .join('\n')
      .trim();
}

class _RebuiltPhotoGroups {
  final List<TravelBookPhotoPageGroup> groups;
  final int importedOverrideCount;
  final int ignoredLayoutLockCount;

  const _RebuiltPhotoGroups({
    required this.groups,
    required this.importedOverrideCount,
    required this.ignoredLayoutLockCount,
  });
}
