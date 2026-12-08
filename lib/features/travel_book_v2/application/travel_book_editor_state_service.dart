import 'package:intl/intl.dart';

import '../../../core/database/daos/trip_dao.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_types.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_theme.dart';
import 'travel_book_color_utils.dart';
import 'travel_book_editor_state_migration_service.dart';
import 'travel_book_memory_composition_options_service.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_photo_grouping_service.dart';
import 'travel_book_source_service.dart';
import 'travel_book_memory_selection.dart';

/// One concrete, no-crop layout choice exposed to the editor.
///
/// [planId] is the durable solver arrangement identifier. The enum [variant]
/// remains useful for presentation/family labels, but it is not specific enough
/// on its own for five- and six-photo pages where one variant can have multiple
/// physical partitions.
class TravelBookCompatiblePhotoLayoutOption {
  static const String singlePhotoCardPlanId = 'single-photo-card-v1';
  static const String singlePhotoStoryReversedPlanId =
      'single-photo-story-reversed-v1';
  static const String singlePhotoStoryPlanId = 'single-photo-story-v1';

  static String? planIdForSingleVariant(TravelBookLayoutVariant? variant) =>
      switch (variant) {
        TravelBookLayoutVariant.singlePhotoCard => singlePhotoCardPlanId,
        TravelBookLayoutVariant.singlePhotoStory => singlePhotoStoryPlanId,
        TravelBookLayoutVariant.singlePhotoStoryReversed =>
          singlePhotoStoryReversedPlanId,
        _ => null,
      };

  final String planId;
  final TravelBookLayoutVariant? variant;

  /// Photo ids in the exact slot order used by [rects].
  final List<String> slotPhotoIds;

  /// Canonical normalized solver geometry for a visual editor miniature.
  final List<TravelBookNormalizedRect> rects;
  final double stageAspectRatio;
  final double usedAreaRatio;
  final double totalCost;
  final TravelBookPageSpec? previewSpec;
  final TravelBookThemePack? previewTheme;

  const TravelBookCompatiblePhotoLayoutOption({
    required this.planId,
    required this.variant,
    required this.slotPhotoIds,
    required this.rects,
    required this.stageAspectRatio,
    required this.usedAreaRatio,
    required this.totalCost,
    this.previewSpec,
    this.previewTheme,
  });
}

class TravelBookEditorStateService {
  const TravelBookEditorStateService();

  TravelBookEditorState excludeGeneratedTemplate(
    TravelBookEditorState state,
    TravelBookTemplateId templateId,
  ) => state.copyWith(
    excludedGeneratedTemplateIds: Set<TravelBookTemplateId>.unmodifiable({
      ...state.excludedGeneratedTemplateIds,
      templateId,
    }),
  );

  TravelBookEditorState includeGeneratedTemplate(
    TravelBookEditorState state,
    TravelBookTemplateId templateId,
  ) => state.copyWith(
    excludedGeneratedTemplateIds: Set<TravelBookTemplateId>.unmodifiable(
      state.excludedGeneratedTemplateIds.where((value) => value != templateId),
    ),
  );

  TravelBookEditorState createInitialState({
    required TripSummary trip,
    required TravelBookGenerationPrefs prefs,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final orderedMemories = List<SourceMemory>.from(memories)
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        if (byDate != 0) return byDate;
        return a.id.compareTo(b.id);
      });
    final availablePhotoIds = _availablePhotoIds(photosByMemory);
    final coverPhotoId =
        _validPhotoId(prefs.coverPhotoId, availablePhotoIds) ??
        _firstAvailablePhotoId(orderedMemories, photosByMemory);
    final profilePhotoId =
        _validPhotoId(prefs.titlePagePhotoId, availablePhotoIds) ??
        coverPhotoId;
    final dateFormatter = _dateFormatterForLocale(prefs.localeTag);
    final editorialCopy = TravelBookEditorialCopy.forLocale(prefs.localeTag);
    final yearLabel = (trip.startDate ?? trip.endDate ?? trip.createdAt).year
        .toString();
    final firstMemoryDate = orderedMemories.isEmpty
        ? null
        : orderedMemories.first.date;

    return TravelBookEditorState(
      cover: TravelBookCoverConfig(
        title: trip.title,
        subtitle: prefs.subtitle,
        coverPhotoId: coverPhotoId,
        backgroundColorHex:
            normalizeTravelBookHex(prefs.coverBackgroundColorHex ?? '') ??
            '#FFFFFF',
        backgroundColorIsManual: prefs.coverBackgroundColorIsManual,
        yearLabel: yearLabel,
        titlePosition: prefs.coverTitlePosition,
      ),
      titlePage: TravelBookTitlePageConfig(
        title: trip.title,
        author: prefs.bookAuthor,
        profilePhotoId: profilePhotoId,
        subtitle: _tripRangeLabel(trip, dateFormatter),
      ),
      settings: TravelBookBookSettings(
        formatId: prefs.formatId,
        themeColorId: prefs.themeColorId,
        pageBackgroundColorHex: prefs.pageBackgroundColorHex,
        textColorHex: prefs.textColorHex,
        allowLowContrastText: prefs.allowLowContrastText,
        showStepText: prefs.showStepText,
        showWeather: prefs.showWeather,
        closingPageTitle: editorialCopy.defaultClosingPageTitle,
        closingReflectionText: editorialCopy.defaultClosingReflectionText,
      ),
      steps: [
        for (var index = 0; index < orderedMemories.length; index++)
          _buildStepState(
            memory: orderedMemories[index],
            dateFormatter: dateFormatter,
            photos:
                photosByMemory[orderedMemories[index].id] ??
                const <SourcePhoto>[],
            photoMetrics: photoMetrics,
            firstMemoryDate: firstMemoryDate,
            fallbackDayNumber: index + 1,
          ),
      ],
    );
  }

  TravelBookEditorState syncWithSource({
    required TravelBookEditorState state,
    required TripSummary trip,
    required TravelBookGenerationPrefs prefs,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    // Forward-compatibility is fail-closed. A build that does not understand a
    // newer durable editor schema must never partially synchronize and then
    // persist it, because unknown author-intent fields could be erased even if
    // the numeric version itself were kept. Migration uses the same policy.
    if (state.version > travelBookEditorStateCurrentVersion) {
      throw UnsupportedError(
        'Travel Book editor state v${state.version} is newer than supported '
        'v$travelBookEditorStateCurrentVersion.',
      );
    }
    if (state.version < travelBookEditorStateCurrentVersion) {
      // syncWithSource is a public durable-state boundary too. ProjectService
      // normally migrates on load, but callers must not be able to bypass
      // structural migration and merely stamp an old malformed state with the
      // current version number. Re-enter once with the canonical migrated state
      // so >6-photo groups, stale exact locks and legacy membership are repaired
      // before any source merge occurs.
      return syncWithSource(
        state: const TravelBookEditorStateMigrationService().migrate(state),
        trip: trip,
        prefs: prefs,
        memories: memories,
        photosByMemory: photosByMemory,
        photoMetrics: photoMetrics,
      );
    }
    final seeded = createInitialState(
      trip: trip,
      prefs: prefs,
      memories: memories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
    );
    final existingByMemoryId = {
      for (final step in state.steps) step.memoryId: step,
    };
    final availablePhotoIds = _availablePhotoIds(photosByMemory);

    final syncedByMemoryId = <String, TravelBookEditorStepState>{};
    for (final seededStep in seeded.steps) {
      final existing = existingByMemoryId[seededStep.memoryId];
      syncedByMemoryId[seededStep.memoryId] = existing == null
          ? seededStep
          : _syncStep(
              existing: existing,
              seeded: seededStep,
              photoMetrics: photoMetrics,
            );
    }

    // Source chronology is authoritative only while the author has never
    // changed memory/chapter order. Once the order is manual, preserve every
    // surviving authored step in-place and append newly discovered source
    // memories in canonical source order. This prevents regeneration from
    // undoing an explicit chapter/page reorder while still making new memories
    // available without data loss.
    final syncedSteps = <TravelBookEditorStepState>[];
    final emitted = <String>{};
    if (state.memoryOrderIsManual) {
      for (final existing in state.steps) {
        final synced = syncedByMemoryId[existing.memoryId];
        if (synced != null && emitted.add(existing.memoryId)) {
          syncedSteps.add(synced);
        }
      }
    }
    for (final seededStep in seeded.steps) {
      final synced = syncedByMemoryId[seededStep.memoryId];
      if (synced != null && emitted.add(seededStep.memoryId)) {
        syncedSteps.add(synced);
      }
    }

    return state.copyWith(
      // Source synchronization is also a durable schema boundary. Never
      // downgrade a future editor-state version, but bring older states to the
      // current schema before they are persisted again.
      version: state.version < travelBookEditorStateCurrentVersion
          ? travelBookEditorStateCurrentVersion
          : state.version,
      cover: state.cover.copyWith(
        title: state.cover.title.isEmpty
            ? seeded.cover.title
            : state.cover.title,
        yearLabel: state.cover.yearLabelIsManual
            ? state.cover.yearLabel
            : seeded.cover.yearLabel,
        coverPhotoId:
            _validPhotoId(state.cover.coverPhotoId, availablePhotoIds) ??
            seeded.cover.coverPhotoId,
      ),
      titlePage: state.titlePage.copyWith(
        title: state.titlePage.title.isEmpty
            ? seeded.titlePage.title
            : state.titlePage.title,
        subtitle: seeded.titlePage.subtitle,
        profilePhotoId:
            _validPhotoId(state.titlePage.profilePhotoId, availablePhotoIds) ??
            seeded.titlePage.profilePhotoId,
      ),
      settings: state.settings.copyWith(formatId: prefs.formatId),
      steps: syncedSteps,
    );
  }

  TravelBookEditorState updateCover(
    TravelBookEditorState state,
    TravelBookCoverConfig cover,
  ) {
    state = _writableState(state);
    return state.copyWith(cover: cover);
  }

  TravelBookEditorState updateTitlePage(
    TravelBookEditorState state,
    TravelBookTitlePageConfig titlePage,
  ) {
    state = _writableState(state);
    return state.copyWith(titlePage: titlePage);
  }

  TravelBookEditorState updateSettings(
    TravelBookEditorState state,
    TravelBookBookSettings settings,
  ) {
    state = _writableState(state);
    return state.copyWith(settings: settings);
  }

  TravelBookEditorState normalizeClosingDefaults(
    TravelBookEditorState state, {
    required String localeTag,
  }) {
    state = _writableState(state);
    final copy = TravelBookEditorialCopy.forLocale(localeTag);
    return state.copyWith(
      settings: state.settings.copyWith(
        closingPageTitle: _resolveClosingPageTitle(
          state.settings.closingPageTitle,
          copy.defaultClosingPageTitle,
        ),
        closingReflectionText: _resolveClosingReflectionText(
          state.settings.closingReflectionText,
          copy.defaultClosingReflectionText,
        ),
      ),
    );
  }

  TravelBookEditorState toggleStepIncluded(
    TravelBookEditorState state, {
    required String memoryId,
    required bool included,
  }) {
    state = _writableState(state);
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            step.copyWith(included: included)
          else
            step,
      ],
    );
  }

  /// Persists a book-specific memory title override.
  ///
  /// Empty titles are not accepted as durable print semantics; use
  /// [resetMemoryTitleToSource] to return ownership to the source resolver.
  TravelBookEditorState updateMemoryTitle(
    TravelBookEditorState state, {
    required String memoryId,
    required String title,
  }) {
    final normalized = title.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        title,
        'title',
        'Memory title cannot be empty.',
      );
    }
    return _updateStep(
      state,
      memoryId,
      (step) => step.copyWith(title: normalized, titleIsManual: true),
    );
  }

  /// Persists book-specific narrative text. A null/empty value is still manual
  /// intent and therefore suppresses source prose until explicitly reset.
  TravelBookEditorState updateMemoryNote(
    TravelBookEditorState state, {
    required String memoryId,
    String? note,
  }) {
    final normalized = note == null ? null : _normalizeNarrative(note);
    return _updateStep(
      state,
      memoryId,
      (step) => step.copyWith(note: normalized, noteIsManual: true),
    );
  }

  TravelBookEditorState updateMemoryLocationLabel(
    TravelBookEditorState state, {
    required String memoryId,
    String? locationLabel,
  }) {
    final normalized = locationLabel?.trim() ?? '';
    return _updateStep(
      state,
      memoryId,
      (step) =>
          step.copyWith(locationLabel: normalized, locationLabelIsManual: true),
    );
  }

  TravelBookEditorState updateMemoryDateLabel(
    TravelBookEditorState state, {
    required String memoryId,
    String? dateLabel,
  }) {
    final normalized = dateLabel?.trim() ?? '';
    return _updateStep(
      state,
      memoryId,
      (step) => step.copyWith(dateLabel: normalized, dateLabelIsManual: true),
    );
  }

  /// Returns semantic ownership to the linked source on the next source sync.
  TravelBookEditorState resetMemoryTitleToSource(
    TravelBookEditorState state, {
    required String memoryId,
  }) => _updateStep(
    state,
    memoryId,
    (step) => step.copyWith(titleIsManual: false),
  );

  TravelBookEditorState resetMemoryNoteToSource(
    TravelBookEditorState state, {
    required String memoryId,
  }) => _updateStep(
    state,
    memoryId,
    (step) => step.copyWith(noteIsManual: false),
  );

  TravelBookEditorState resetMemoryLocationToSource(
    TravelBookEditorState state, {
    required String memoryId,
  }) => _updateStep(
    state,
    memoryId,
    (step) => step.copyWith(locationLabelIsManual: false),
  );

  TravelBookEditorState resetMemoryDateToSource(
    TravelBookEditorState state, {
    required String memoryId,
  }) => _updateStep(
    state,
    memoryId,
    (step) => step.copyWith(dateLabelIsManual: false),
  );

  /// Makes [memoryIdsInOrder] the durable chapter order without changing
  /// inclusion. Every current step must appear exactly once.
  TravelBookEditorState reorderMemories(
    TravelBookEditorState state,
    List<String> memoryIdsInOrder,
  ) {
    state = _writableState(state);
    if (memoryIdsInOrder.length != state.steps.length) {
      throw StateError(
        'Cannot reorder memories with a mismatched memory list.',
      );
    }
    final byId = <String, TravelBookEditorStepState>{
      for (final step in state.steps) step.memoryId: step,
    };
    if (byId.length != state.steps.length ||
        memoryIdsInOrder.toSet().length != memoryIdsInOrder.length ||
        !memoryIdsInOrder.every(byId.containsKey)) {
      throw StateError('Cannot reorder memories with unknown/duplicate ids.');
    }
    return state.copyWith(
      memoryOrderIsManual: true,
      steps: List<TravelBookEditorStepState>.unmodifiable(
        <TravelBookEditorStepState>[
          for (final id in memoryIdsInOrder) byId[id]!,
        ],
      ),
    );
  }

  /// Releases manual chapter-order ownership back to source chronology. The
  /// next [syncWithSource] applies canonical source order.
  TravelBookEditorState resetMemoryOrderToSource(TravelBookEditorState state) {
    state = _writableState(state);
    return state.copyWith(memoryOrderIsManual: false);
  }

  TravelBookEditorState setPhotoGroupHero(
    TravelBookEditorState state, {
    required String memoryId,
    required String groupId,
    required Map<String, PhotoMetrics> photoMetrics,
    String? photoId,
  }) {
    return _updateStep(state, memoryId, (step) {
      final groupIndex = step.pageGroups.indexWhere((g) => g.id == groupId);
      if (groupIndex < 0) {
        throw ArgumentError.value(
          groupId,
          'groupId',
          'Unknown photo page group.',
        );
      }
      final group = step.pageGroups[groupIndex];
      final normalized = photoId?.trim();
      if (normalized != null &&
          normalized.isNotEmpty &&
          !group.photoIds.contains(normalized)) {
        throw ArgumentError.value(
          photoId,
          'photoId',
          'Hero photo must belong to the selected page group.',
        );
      }

      var nextGroup = group.withHeroPhotoOverride(normalized);
      final hero = nextGroup.heroPhotoIdOverride;
      if (hero != null && nextGroup.photoIds.length > 1) {
        final ratios = <double>[];
        for (final id in _layoutOrderForGroup(nextGroup)) {
          final metrics = photoMetrics[id];
          if (metrics == null ||
              !metrics.aspectRatio.isFinite ||
              metrics.aspectRatio <= 0) {
            throw StateError(
              'Cannot pin a hero until every photo on the page has valid geometry.',
            );
          }
          ratios.add(metrics.aspectRatio);
        }
        const solver = TravelBookMemoryLayoutSolver();
        final heroPlans = solver.editorHeroCompatiblePlans(
          aspectRatios: ratios,
        );
        if (heroPlans.isEmpty) {
          throw StateError(
            'No editorially compatible no-crop layout can make this photo dominant.',
          );
        }
        final requestedVariant = nextGroup.layoutVariantOverride;
        if (requestedVariant != null &&
            !heroPlans.any((plan) => plan.variant == requestedVariant)) {
          // The most recent author action is hero selection. If an older broad
          // layout lock conflicts, release only that layout lock and let the
          // solver choose a hero-capable geometry; never silently demote hero.
          nextGroup = nextGroup.withLayoutPlanOverride(
            variant: null,
            planId: null,
          );
        }
      }

      final nextGroups = List<TravelBookPhotoPageGroup>.from(step.pageGroups);
      nextGroups[groupIndex] = nextGroup;
      return step.copyWith(
        pageGroups: List<TravelBookPhotoPageGroup>.unmodifiable(nextGroups),
        photoGroupingIsManual: true,
      );
    });
  }

  TravelBookEditorState togglePhotoIncluded(
    TravelBookEditorState state, {
    required String memoryId,
    required String photoId,
    required bool included,
  }) {
    state = _writableState(state);
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            _togglePhoto(step, photoId: photoId, included: included)
          else
            step,
      ],
    );
  }

  TravelBookEditorState movePhotoWithinStep(
    TravelBookEditorState state, {
    required String memoryId,
    required String photoId,
    required int delta,
  }) {
    state = _writableState(state);
    if (delta == 0) return state;
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            _movePhotoWithinStep(step, photoId: photoId, delta: delta)
          else
            step,
      ],
    );
  }

  TravelBookEditorState movePhotoBetweenGroups(
    TravelBookEditorState state, {
    required String memoryId,
    required String photoId,
    required String targetGroupId,
    int? targetIndex,
  }) {
    state = _writableState(state);
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            _movePhotoBetweenGroups(
              step,
              photoId: photoId,
              targetGroupId: targetGroupId,
              targetIndex: targetIndex,
            )
          else
            step,
      ],
    );
  }

  TravelBookEditorState createEmptyPhotoGroup(
    TravelBookEditorState state, {
    required String memoryId,
  }) {
    state = _writableState(state);
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            step.copyWith(
              pageGroups: [
                ...step.pageGroups,
                TravelBookPhotoPageGroup(
                  id: IdGenerator.uuid(),
                  photoIds: const [],
                ),
              ],
              photoGroupingIsManual: true,
            )
          else
            step,
      ],
    );
  }

  TravelBookEditorState deleteEmptyPhotoGroup(
    TravelBookEditorState state, {
    required String memoryId,
    required String groupId,
  }) {
    state = _writableState(state);
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            step.copyWith(
              pageGroups: [
                for (final group in step.pageGroups)
                  if (!(group.id == groupId && group.isEmpty)) group,
              ],
              photoGroupingIsManual: true,
            )
          else
            step,
      ],
    );
  }

  TravelBookEditorState resetStepGrouping(
    TravelBookEditorState state, {
    required String memoryId,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    state = _writableState(state);
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            step.copyWith(
              pageGroups: _seedPageGroups(
                step.includedPhotoIds,
                photoMetrics: photoMetrics,
              ),
              photoGroupingIsManual: false,
            )
          else
            step,
      ],
    );
  }

  TravelBookEditorState applyGroupingPreset(
    TravelBookEditorState state, {
    required String memoryId,
    required TravelBookPhotoGroupingPreset preset,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    state = _writableState(state);
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            step.copyWith(
              pageGroups: _groupsForPreset(
                step.includedPhotoIds,
                preset: preset,
                photoMetrics: photoMetrics,
              ),
              photoGroupingIsManual: true,
            )
          else
            step,
      ],
    );
  }

  /// Returns complete, engine-valid page compositions for one memory.
  ///
  /// Unlike [compatiblePhotoPageLayoutOptions], these options may change page
  /// boundaries and the relationship between prose and photos. This is the API
  /// the editor should use for choices such as "text + 2 photos, then 2".
  List<TravelBookMemoryCompositionOption> compatibleMemoryCompositions(
    TravelBookEditorState state, {
    required String memoryId,
    required Map<String, PhotoMetrics> photoMetrics,
    required String localeTag,
    SourceMemory? memory,
    int maxOptions = 18,
  }) {
    final stepIndex = state.steps.indexWhere(
      (item) => item.memoryId == memoryId,
    );
    if (stepIndex < 0) return const <TravelBookMemoryCompositionOption>[];
    final step = state.steps[stepIndex];
    if (!step.included) return const <TravelBookMemoryCompositionOption>[];
    return const TravelBookMemoryCompositionOptionsService().compatibleOptions(
      step: step,
      photoMetrics: photoMetrics,
      localeTag: localeTag,
      memory: memory,
      showStepText: state.settings.showStepText,
      maxOptions: maxOptions,
    );
  }

  /// Persists one complete composition returned by
  /// [compatibleMemoryCompositions]. The selected photo membership/order must
  /// still match current editor state; stale UI choices are rejected rather
  /// than partially applied.
  TravelBookEditorState applyMemoryComposition(
    TravelBookEditorState state, {
    required String memoryId,
    required TravelBookMemoryCompositionOption option,
    required Map<String, PhotoMetrics> photoMetrics,
    required String localeTag,
    SourceMemory? memory,
  }) {
    state = _writableState(state);
    final stepIndex = state.steps.indexWhere(
      (step) => step.memoryId == memoryId,
    );
    if (stepIndex < 0 || option.memoryId != memoryId) {
      throw ArgumentError.value(
        memoryId,
        'memoryId',
        'Unknown memory composition.',
      );
    }
    final step = state.steps[stepIndex];
    if (!step.included) {
      throw StateError('Cannot apply a composition to an excluded memory.');
    }
    if (!_sameStringList(
      resolveTravelBookSelectedPhotoIds(step),
      option.sourcePhotoIds,
    )) {
      throw StateError(
        'The memory photo selection changed after this composition option was generated.',
      );
    }
    final currentRevision = travelBookMemoryCompositionRevision(
      step,
      showStepText: state.settings.showStepText,
      localeTag: localeTag,
      memory: memory,
    );
    if (currentRevision != option.sourceRevision) {
      throw StateError(
        'The memory content changed after this composition option was generated.',
      );
    }
    final currentGeometryRevision = travelBookMemoryGeometryRevision(
      option.sourcePhotoIds,
      photoMetrics,
    );
    if (currentGeometryRevision != option.mediaGeometryRevision) {
      throw StateError(
        'The memory photo geometry changed after this composition option was generated.',
      );
    }

    final reusableGroups = <String, TravelBookPhotoPageGroup>{
      for (final group in step.pageGroups)
        if (group.photoIds.isNotEmpty) group.photoIds.join('\u0000'): group,
    };
    final groups = <TravelBookPhotoPageGroup>[];
    for (final page in option.photoPages) {
      final key = page.photoIds.join('\u0000');
      final reusable = reusableGroups[key];
      final hero = page.heroPhotoId?.trim();
      groups.add(
        TravelBookPhotoPageGroup(
          id: reusable?.id ?? IdGenerator.uuid(),
          // Composition options never rewrite authored photo chronology just
          // to place a hero. Hero identity is persisted independently and the
          // layout decision promotes it into the dominant slot at render time.
          photoIds: List<String>.unmodifiable(page.photoIds),
          layoutVariantOverride: page.layoutVariant,
          layoutPlanIdOverride: page.layoutPlanId,
          heroPhotoIdOverride:
              hero != null && hero.isNotEmpty && page.photoIds.contains(hero)
              ? hero
              : (reusable?.heroPhotoIdOverride != null &&
                        page.photoIds.contains(reusable!.heroPhotoIdOverride)
                    ? reusable.heroPhotoIdOverride
                    : null),
        ),
      );
    }

    final updatedStep = step.copyWith(
      pageGroups: List<TravelBookPhotoPageGroup>.unmodifiable(groups),
      photoGroupingIsManual: true,
      narrativePlacement: option.narrativePlacement,
    );
    return state.copyWith(
      version: state.version < travelBookEditorStateCurrentVersion
          ? travelBookEditorStateCurrentVersion
          : state.version,
      steps: <TravelBookEditorStepState>[
        for (var index = 0; index < state.steps.length; index++)
          if (index == stepIndex) updatedStep else state.steps[index],
      ],
    );
  }

  /// Returns concrete no-crop arrangements that the engine can actually render
  /// for the current ordered media in [groupId]. The editor should render these
  /// options directly instead of exposing the raw layout enum.
  List<TravelBookCompatiblePhotoLayoutOption> compatiblePhotoPageLayoutOptions(
    TravelBookEditorState state, {
    required String memoryId,
    required String groupId,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final ratios = _photoGroupRatios(
      state,
      memoryId: memoryId,
      groupId: groupId,
      photoMetrics: photoMetrics,
    );
    if (ratios == null) {
      return const <TravelBookCompatiblePhotoLayoutOption>[];
    }
    final step = state.steps.firstWhere((item) => item.memoryId == memoryId);
    final group = step.pageGroups.firstWhere((item) => item.id == groupId);
    final slotPhotoIds = _layoutOrderForGroup(group);
    if (ratios.length == 1) {
      final card = TravelBookCompatiblePhotoLayoutOption(
        planId: TravelBookCompatiblePhotoLayoutOption.singlePhotoCardPlanId,
        variant: TravelBookLayoutVariant.singlePhotoCard,
        slotPhotoIds: List<String>.unmodifiable(slotPhotoIds),
        rects: const <TravelBookNormalizedRect>[
          TravelBookNormalizedRect(left: 0, top: 0, width: 0.58, height: 1),
        ],
        stageAspectRatio: TravelBookMemoryLayoutSolver.defaultStageAspectRatio,
        usedAreaRatio: 0.58,
        totalCost: step.note?.trim().isNotEmpty == true ? 1 : 0,
      );
      final story = TravelBookCompatiblePhotoLayoutOption(
        planId: TravelBookCompatiblePhotoLayoutOption.singlePhotoStoryPlanId,
        variant: TravelBookLayoutVariant.singlePhotoStory,
        slotPhotoIds: List<String>.unmodifiable(slotPhotoIds),
        rects: const <TravelBookNormalizedRect>[
          TravelBookNormalizedRect(left: 0.48, top: 0, width: 0.52, height: 1),
        ],
        stageAspectRatio: TravelBookMemoryLayoutSolver.defaultStageAspectRatio,
        usedAreaRatio: 0.52,
        totalCost: step.note?.trim().isNotEmpty == true ? 0 : 1,
      );
      final reversed = TravelBookCompatiblePhotoLayoutOption(
        planId: TravelBookCompatiblePhotoLayoutOption
            .singlePhotoStoryReversedPlanId,
        variant: TravelBookLayoutVariant.singlePhotoStoryReversed,
        slotPhotoIds: story.slotPhotoIds,
        rects: const [
          TravelBookNormalizedRect(left: 0, top: 0, width: .52, height: 1),
        ],
        stageAspectRatio: story.stageAspectRatio,
        usedAreaRatio: story.usedAreaRatio,
        totalCost: story.totalCost,
      );
      return List<TravelBookCompatiblePhotoLayoutOption>.unmodifiable(
        step.note?.trim().isNotEmpty == true
            ? [story, card, reversed]
            : [card, story, reversed],
      );
    }
    const solver = TravelBookMemoryLayoutSolver();
    final plans =
        solver
            .editorCompatiblePlans(aspectRatios: ratios)
            .toList(growable: false)
          ..sort((a, b) {
            final byCost = a.totalCost.compareTo(b.totalCost);
            if (byCost != 0) return byCost;
            return a.debugLabel.compareTo(b.debugLabel);
          });
    return List<TravelBookCompatiblePhotoLayoutOption>.unmodifiable([
      for (final plan in plans)
        TravelBookCompatiblePhotoLayoutOption(
          planId: solver.planIdFor(plan),
          variant: plan.variant,
          slotPhotoIds: List<String>.unmodifiable(slotPhotoIds),
          rects: List<TravelBookNormalizedRect>.unmodifiable(plan.rects),
          stageAspectRatio: plan.stageAspectRatio,
          usedAreaRatio: plan.usedAreaRatio,
          totalCost: plan.totalCost,
        ),
    ]);
  }

  /// Compatibility shim for existing UI code. New editor surfaces should use
  /// [compatiblePhotoPageLayoutOptions] so multiple arrangements that share the
  /// same enum variant remain independently selectable.
  List<TravelBookLayoutVariant> compatiblePhotoPageLayouts(
    TravelBookEditorState state, {
    required String memoryId,
    required String groupId,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final seen = <TravelBookLayoutVariant>{};
    return List<TravelBookLayoutVariant>.unmodifiable([
      for (final option in compatiblePhotoPageLayoutOptions(
        state,
        memoryId: memoryId,
        groupId: groupId,
        photoMetrics: photoMetrics,
      ))
        if (option.variant != null && seen.add(option.variant!))
          option.variant!,
    ]);
  }

  List<double>? _photoGroupRatios(
    TravelBookEditorState state, {
    required String memoryId,
    required String groupId,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final stepIndex = state.steps.indexWhere(
      (step) => step.memoryId == memoryId,
    );
    if (stepIndex < 0) return null;
    final step = state.steps[stepIndex];
    final groupIndex = step.pageGroups.indexWhere(
      (group) => group.id == groupId,
    );
    if (groupIndex < 0) return null;
    final group = step.pageGroups[groupIndex];
    if (group.photoIds.isEmpty || group.photoIds.length > 6) return null;
    final ratios = <double>[];
    for (final photoId in _layoutOrderForGroup(group)) {
      final metrics = photoMetrics[photoId];
      if (metrics == null ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        return null;
      }
      ratios.add(metrics.aspectRatio);
    }
    return ratios;
  }

  /// Stores an explicit author layout choice only after validating it against
  /// the exact photo geometry. Regeneration can therefore preserve this lock
  /// without risking crop, overlap, or an impossible renderer state.
  TravelBookEditorState setPhotoGroupLayoutVariant(
    TravelBookEditorState state, {
    required String memoryId,
    required String groupId,
    required TravelBookLayoutVariant variant,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    state = _writableState(state);
    final options = compatiblePhotoPageLayoutOptions(
      state,
      memoryId: memoryId,
      groupId: groupId,
      photoMetrics: photoMetrics,
    );
    final matches = options
        .where((option) => option.variant == variant)
        .toList(growable: false);
    if (matches.isEmpty) {
      throw ArgumentError.value(
        variant,
        'variant',
        'Layout variant is not compatible with this photo page.',
      );
    }
    // The option list is cost-sorted, so a legacy variant-only UI choice is
    // upgraded to one exact deterministic plan before persistence.
    return _setPhotoGroupLayoutPlanInternal(
      state,
      memoryId: memoryId,
      groupId: groupId,
      variant: variant,
      planId: _groupHasSinglePhoto(state, memoryId, groupId)
          ? null
          : matches.first.planId,
    );
  }

  /// Persists one exact arrangement returned by
  /// [compatiblePhotoPageLayoutOptions]. This is the preferred V4 editor API.
  TravelBookEditorState setPhotoGroupLayoutPlan(
    TravelBookEditorState state, {
    required String memoryId,
    required String groupId,
    required String planId,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    state = _writableState(state);
    final normalizedPlanId = planId.trim();
    final options = compatiblePhotoPageLayoutOptions(
      state,
      memoryId: memoryId,
      groupId: groupId,
      photoMetrics: photoMetrics,
    );
    TravelBookCompatiblePhotoLayoutOption? selected;
    for (final option in options) {
      if (option.planId == normalizedPlanId) {
        selected = option;
        break;
      }
    }
    if (selected == null) {
      throw ArgumentError.value(
        planId,
        'planId',
        'Layout plan is not compatible with this photo page.',
      );
    }
    return _setPhotoGroupLayoutPlanInternal(
      state,
      memoryId: memoryId,
      groupId: groupId,
      variant: selected.variant,
      planId: _groupHasSinglePhoto(state, memoryId, groupId)
          ? null
          : selected.planId,
    );
  }

  bool _groupHasSinglePhoto(
    TravelBookEditorState state,
    String memoryId,
    String groupId,
  ) =>
      state.steps
          .firstWhere((step) => step.memoryId == memoryId)
          .pageGroups
          .firstWhere((group) => group.id == groupId)
          .photoIds
          .length ==
      1;

  TravelBookEditorState _setPhotoGroupLayoutPlanInternal(
    TravelBookEditorState state, {
    required String memoryId,
    required String groupId,
    required TravelBookLayoutVariant? variant,
    required String? planId,
  }) {
    state = _writableState(state);
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            step.copyWith(
              pageGroups: [
                for (final group in step.pageGroups)
                  if (group.id == groupId)
                    group.withLayoutPlanOverride(
                      variant: variant,
                      planId: planId,
                    )
                  else
                    group,
              ],
              photoGroupingIsManual: true,
            )
          else
            step,
      ],
    );
  }

  TravelBookEditorState clearPhotoGroupLayoutVariant(
    TravelBookEditorState state, {
    required String memoryId,
    required String groupId,
  }) {
    state = _writableState(state);
    return state.copyWith(
      steps: [
        for (final step in state.steps)
          if (step.memoryId == memoryId)
            step.copyWith(
              pageGroups: [
                for (final group in step.pageGroups)
                  if (group.id == groupId)
                    group.withLayoutPlanOverride(variant: null, planId: null)
                  else
                    group,
              ],
            )
          else
            step,
      ],
    );
  }

  /// Replaces one memory's complete photo-to-page plan as a single validated
  /// state transition. This is the durable boundary used by the mobile page
  /// arranger: a photo can never disappear between a remove and an add write.
  TravelBookEditorState replaceStepPhotoPlan(
    TravelBookEditorState state, {
    required String memoryId,
    required List<List<String>> pagePhotoIds,
    required List<String> excludedPhotoIds,
    TravelBookNarrativePlacement? narrativePlacement,
    bool clearHeroOverrides = false,
  }) {
    state = _writableState(state);
    final stepIndex = state.steps.indexWhere(
      (step) => step.memoryId == memoryId,
    );
    if (stepIndex < 0) {
      throw ArgumentError.value(memoryId, 'memoryId', 'Unknown memory');
    }
    final step = state.steps[stepIndex];
    final available = step.allPhotoIds.toSet();
    final excluded = _uniquePhotoIds(excludedPhotoIds);
    final normalizedGroups = <List<String>>[];
    final seen = <String>{};

    for (final rawGroup in pagePhotoIds) {
      final group = List<String>.from(rawGroup, growable: false);
      if (group.isEmpty) continue;
      if (group.length > TravelBookPhotoPageGroup.maxPhotosPerPage) {
        throw ArgumentError.value(
          group.length,
          'pagePhotoIds',
          'A page exceeds the supported photo capacity',
        );
      }
      for (final photoId in group) {
        if (!available.contains(photoId)) {
          throw ArgumentError.value(photoId, 'pagePhotoIds', 'Unknown photo');
        }
        if (!seen.add(photoId)) {
          throw ArgumentError.value(
            photoId,
            'pagePhotoIds',
            'A photo can appear on only one page',
          );
        }
      }
      normalizedGroups.add(group);
    }

    for (final photoId in excluded) {
      if (!available.contains(photoId)) {
        throw ArgumentError.value(photoId, 'excludedPhotoIds', 'Unknown photo');
      }
      if (!seen.add(photoId)) {
        throw ArgumentError.value(
          photoId,
          'excludedPhotoIds',
          'A photo cannot be both included and excluded',
        );
      }
    }
    if (seen.length != available.length || !seen.containsAll(available)) {
      throw ArgumentError(
        'Every source photo must be assigned to one page or excluded.',
      );
    }

    final groups = normalizedGroups.isEmpty
        ? [
            TravelBookPhotoPageGroup(
              id: step.pageGroups.isEmpty
                  ? IdGenerator.uuid()
                  : step.pageGroups.first.id,
              photoIds: const [],
            ),
          ]
        : [
            for (var index = 0; index < normalizedGroups.length; index++)
              if (index < step.pageGroups.length)
                _replacePhotoGroupIds(
                  step.pageGroups[index],
                  normalizedGroups[index],
                  clearHeroOverride: clearHeroOverrides,
                )
              else
                TravelBookPhotoPageGroup(
                  id: IdGenerator.uuid(),
                  photoIds: normalizedGroups[index],
                ),
          ];
    final nextStep = step.copyWith(
      pageGroups: groups,
      excludedPhotoIds: excluded,
      photoGroupingIsManual: true,
      narrativePlacement: narrativePlacement ?? step.narrativePlacement,
    );
    final nextSteps = state.steps.toList(growable: false);
    nextSteps[stepIndex] = nextStep;
    return state.copyWith(steps: nextSteps);
  }

  TravelBookPhotoPageGroup _replacePhotoGroupIds(
    TravelBookPhotoPageGroup group,
    List<String> photoIds, {
    required bool clearHeroOverride,
  }) {
    final replaced = group.withPhotoIds(photoIds);
    return clearHeroOverride ? replaced.withHeroPhotoOverride(null) : replaced;
  }

  TravelBookEditorStepState _buildStepState({
    required SourceMemory memory,
    required DateFormat dateFormatter,
    required List<SourcePhoto> photos,
    required Map<String, PhotoMetrics> photoMetrics,
    required DateTime? firstMemoryDate,
    required int fallbackDayNumber,
  }) {
    final photoIds = photos.map((photo) => photo.id).toList(growable: false);
    return TravelBookEditorStepState(
      memoryId: memory.id,
      included: true,
      title: memory.displayTitle,
      countryId: memory.countryId,
      countryName: memory.countryName,
      placeName: memory.placeName,
      poiName: memory.poiName,
      locationLabel: memory.locationLabel.isEmpty ? null : memory.locationLabel,
      note: memory.note?.trim(),
      rating: memory.rating,
      dateLabel: dateFormatter.format(memory.date),
      tripDayNumber: _tripDayNumberForMemory(
        memory.date,
        firstMemoryDate: firstMemoryDate,
        fallbackDayNumber: fallbackDayNumber,
      ),
      allPhotoIds: photoIds,
      pageGroups: _seedPageGroups(photoIds, photoMetrics: photoMetrics),
    );
  }

  TravelBookEditorState _updateStep(
    TravelBookEditorState state,
    String memoryId,
    TravelBookEditorStepState Function(TravelBookEditorStepState step) update,
  ) {
    state = _writableState(state);
    var found = false;
    final steps = <TravelBookEditorStepState>[];
    for (final step in state.steps) {
      if (step.memoryId == memoryId) {
        found = true;
        steps.add(update(step));
      } else {
        steps.add(step);
      }
    }
    if (!found) {
      throw ArgumentError.value(memoryId, 'memoryId', 'Unknown memory.');
    }
    return state.copyWith(
      steps: List<TravelBookEditorStepState>.unmodifiable(steps),
    );
  }

  TravelBookEditorState _writableState(TravelBookEditorState state) {
    // Every public editor mutation is a durable-state boundary. ProjectService
    // normally migrates on load, but service APIs must also be safe when used
    // directly by tests, future editor surfaces or recovery code. This prevents
    // an old malformed structure from being version-stamped by a write and
    // prevents an older app from rewriting a future schema it cannot understand.
    return const TravelBookEditorStateMigrationService().migrate(state);
  }

  String _normalizeNarrative(String value) => value
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trimRight())
      .join('\n')
      .trim();

  int _tripDayNumberForMemory(
    DateTime memoryDate, {
    required DateTime? firstMemoryDate,
    required int fallbackDayNumber,
  }) {
    if (firstMemoryDate == null) return fallbackDayNumber;
    final firstDate = DateTime(
      firstMemoryDate.year,
      firstMemoryDate.month,
      firstMemoryDate.day,
    );
    final currentDate = DateTime(
      memoryDate.year,
      memoryDate.month,
      memoryDate.day,
    );
    final delta = currentDate.difference(firstDate).inDays;
    if (delta.isNegative) return fallbackDayNumber;
    return delta + 1;
  }

  DateFormat _dateFormatterForLocale(String localeTag) {
    try {
      return DateFormat.yMMMd(localeTag);
    } catch (_) {
      return DateFormat.yMMMd();
    }
  }

  TravelBookEditorStepState _syncStep({
    required TravelBookEditorStepState existing,
    required TravelBookEditorStepState seeded,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final seededSet = seeded.allPhotoIds.toSet();
    final excludedSet = existing.excludedPhotoIds
        .where(seededSet.contains)
        .toSet();
    final keptGroups = [
      for (final group in existing.pageGroups)
        _sanitizeGroupLayoutOverride(
          group.withPhotoIds([
            for (final photoId in group.photoIds)
              if (seededSet.contains(photoId) && !excludedSet.contains(photoId))
                photoId,
          ]),
          photoMetrics: photoMetrics,
        ),
    ];
    final groupedIds = keptGroups.expand((group) => group.photoIds).toSet();
    final missingIds = [
      for (final photoId in seeded.allPhotoIds)
        if (!groupedIds.contains(photoId) && !excludedSet.contains(photoId))
          photoId,
    ];
    final normalizedGroups = [
      for (final group in keptGroups)
        if (group.photoIds.isNotEmpty || existing.pageGroups.length == 1) group,
    ];
    if (missingIds.isNotEmpty && !existing.photoGroupingIsManual) {
      // Automatic books follow the source and may absorb newly discovered
      // photos. A manually-authored page plan is durable author intent: source
      // sync must never append new media to it behind the user's back. New
      // source photos remain available in allPhotoIds and can be explicitly
      // added later through the editor without changing the printed book on
      // regenerate.
      normalizedGroups.addAll(
        _seedPageGroups(missingIds, photoMetrics: photoMetrics),
      );
    }
    if (normalizedGroups.isEmpty) {
      normalizedGroups.add(
        TravelBookPhotoPageGroup(id: IdGenerator.uuid(), photoIds: const []),
      );
    }
    // Construct the synced step explicitly instead of copyWith. Several source
    // semantic fields are nullable; a source refresh may legitimately clear a
    // stale place/country/POI. Nullable copyWith semantics cannot distinguish
    // "set null" from "leave unchanged", which previously let stale location
    // metadata leak into later regenerated books.
    return TravelBookEditorStepState(
      memoryId: existing.memoryId,
      included: existing.included,
      title: existing.titleIsManual ? existing.title : seeded.title,
      titleIsManual: existing.titleIsManual,
      countryId: seeded.countryId,
      countryName: seeded.countryName,
      placeName: seeded.placeName,
      poiName: seeded.poiName,
      // Location is source-owned. The book editor deliberately does not offer
      // a parallel location override: edits belong to the memory itself and
      // flow into every regenerated book from there. This also retires legacy
      // book-only location overrides on the next source synchronization.
      locationLabel: seeded.locationLabel,
      locationLabelIsManual: false,
      note: existing.noteIsManual ? existing.note : seeded.note,
      noteIsManual: existing.noteIsManual,
      rating: seeded.rating,
      dateLabel: existing.dateLabelIsManual
          ? existing.dateLabel
          : seeded.dateLabel,
      dateLabelIsManual: existing.dateLabelIsManual,
      tripDayNumber: seeded.tripDayNumber,
      stepMeta: existing.stepMeta,
      allPhotoIds: seeded.allPhotoIds,
      pageGroups: List<TravelBookPhotoPageGroup>.unmodifiable(normalizedGroups),
      excludedPhotoIds: List<String>.unmodifiable(excludedSet),
      photoGroupingIsManual: existing.photoGroupingIsManual,
      narrativePlacement: existing.narrativePlacement,
    );
  }

  TravelBookPhotoPageGroup _sanitizeGroupLayoutOverride(
    TravelBookPhotoPageGroup group, {
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    var sanitized = group;
    final hero = sanitized.heroPhotoIdOverride?.trim();
    if (hero != null && hero.isNotEmpty) {
      final metrics = photoMetrics[hero];
      if (!sanitized.photoIds.contains(hero) ||
          metrics == null ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        // Hero identity affects photo-to-slot mapping. If the selected hero can
        // no longer be proven against current media, clear that intent (and the
        // exact plan lock via withHeroPhotoOverride) rather than silently
        // promoting a different image.
        sanitized = sanitized.withHeroPhotoOverride(null);
      }
    }
    if (sanitized.photoIds.isEmpty) {
      return sanitized.hasLayoutOverride
          ? sanitized.withLayoutPlanOverride(variant: null, planId: null)
          : sanitized;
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

    var ratios = ratiosFor(sanitized);
    if (ratios == null) {
      // Dominance is a relation against every photo on the page. If any slot
      // geometry is unknown, neither an exact layout nor a hero promise can be
      // safely retained during source sync.
      if (sanitized.heroPhotoIdOverride != null) {
        sanitized = sanitized.withHeroPhotoOverride(null);
      }
      return sanitized.hasLayoutOverride
          ? sanitized.withLayoutPlanOverride(variant: null, planId: null)
          : sanitized;
    }

    if (sanitized.photoIds.length == 1 && sanitized.hasLayoutOverride) {
      final variant = sanitized.layoutVariantOverride;
      final isSinglePhotoVariant =
          variant == TravelBookLayoutVariant.singlePhotoCard ||
          variant == TravelBookLayoutVariant.singlePhotoStory ||
          variant == TravelBookLayoutVariant.singlePhotoStoryReversed;
      if (isSinglePhotoVariant) {
        // The two single-photo surfaces are template choices rather than
        // solver geometries. Keep only the durable variant; synthetic picker
        // ids must never be treated as physical plan locks.
        return sanitized.layoutPlanIdOverride?.trim().isNotEmpty == true
            ? sanitized.withLayoutPlanOverride(variant: variant, planId: null)
            : sanitized;
      }
    }

    const solver = TravelBookMemoryLayoutSolver();
    if (sanitized.heroPhotoIdOverride != null) {
      final heroPlans = solver.editorHeroCompatiblePlans(aspectRatios: ratios);
      if (heroPlans.isEmpty) {
        // Keep author intent only while it can be expressed by a layout that
        // the editor itself considers printable. File replacement may preserve
        // a photo id while changing its physical ratio, so this must be checked
        // on every source synchronization, not only when the user taps Hero.
        sanitized = sanitized.withHeroPhotoOverride(null);
        ratios = ratiosFor(sanitized)!;
      }
    }

    if (!sanitized.hasLayoutOverride) return sanitized;

    final hasHero = sanitized.heroPhotoIdOverride?.trim().isNotEmpty == true;
    final runtimeBase = solver.compatiblePlans(aspectRatios: ratios);
    final runtimePlans = hasHero
        ? runtimeBase.where(solver.isLeadSlotDominant).toList(growable: false)
        : runtimeBase;
    final editorPlans = hasHero
        ? solver.editorHeroCompatiblePlans(aspectRatios: ratios)
        : solver.editorCompatiblePlans(aspectRatios: ratios);
    final planId = sanitized.layoutPlanIdOverride?.trim();
    if (planId != null && planId.isNotEmpty) {
      if (solver.isCurrentExactPlanId(planId)) {
        for (final plan in runtimePlans) {
          if (!solver.matchesPlanId(plan, planId)) continue;
          final variant = sanitized.layoutVariantOverride;
          if (variant != null && plan.variant != variant) continue;
          return sanitized.withLayoutPlanOverride(
            variant: plan.variant,
            planId: solver.planIdFor(plan),
          );
        }
      }

      // Exact geometry changed, belongs to an older solver generation, or the
      // id is only a legacy topology label. Preserve only a broad variant that
      // is still genuinely editor-compatible *and*, when present, can honor
      // the persisted hero. Never turn a runtime emergency fallback into
      // persistent author intent.
      final variant = sanitized.layoutVariantOverride;
      if (variant != null &&
          editorPlans.any((candidate) => candidate.variant == variant)) {
        return sanitized.withLayoutVariantOverride(variant);
      }
      return sanitized.withLayoutPlanOverride(variant: null, planId: null);
    }

    final variant = sanitized.layoutVariantOverride;
    if (variant == null) return sanitized;
    if (editorPlans.any((candidate) => candidate.variant == variant)) {
      return sanitized;
    }
    return sanitized.withLayoutVariantOverride(null);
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

  List<TravelBookPhotoPageGroup> _seedPageGroups(
    List<String> orderedPhotoIds, {
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final ids = _uniquePhotoIds(orderedPhotoIds);
    if (ids.isEmpty) {
      return [
        TravelBookPhotoPageGroup(id: IdGenerator.uuid(), photoIds: const []),
      ];
    }
    final groups = const TravelBookPhotoGroupingService().planAutomaticGroups(
      orderedPhotoIds: ids,
      photoMetrics: photoMetrics,
    );
    return [
      for (final group in groups)
        TravelBookPhotoPageGroup(id: IdGenerator.uuid(), photoIds: group),
    ];
  }

  List<TravelBookPhotoPageGroup> _groupsForPreset(
    List<String> orderedPhotoIds, {
    required TravelBookPhotoGroupingPreset preset,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final ids = _uniquePhotoIds(orderedPhotoIds);
    if (ids.isEmpty) {
      return [
        TravelBookPhotoPageGroup(id: IdGenerator.uuid(), photoIds: const []),
      ];
    }

    switch (preset) {
      case TravelBookPhotoGroupingPreset.automatic:
        return _seedPageGroups(ids, photoMetrics: photoMetrics);
      case TravelBookPhotoGroupingPreset.singlePage:
        return _chunkIntoGroups(ids, TravelBookPhotoPageGroup.maxPhotosPerPage);
      case TravelBookPhotoGroupingPreset.leadOne:
        return _groupsWithLeadingSizes(ids, const [1, 3]);
      case TravelBookPhotoGroupingPreset.splitEven:
        return _groupsWithLeadingSizes(ids, const [2, 2]);
      case TravelBookPhotoGroupingPreset.leadThree:
        return _groupsWithLeadingSizes(ids, const [3, 1]);
    }
  }

  List<TravelBookPhotoPageGroup> _groupsWithLeadingSizes(
    List<String> ids,
    List<int> leadingSizes,
  ) {
    final groups = <List<String>>[];
    var cursor = 0;
    for (final size in leadingSizes) {
      if (cursor >= ids.length) break;
      final end = (cursor + size).clamp(cursor, ids.length);
      groups.add(ids.sublist(cursor, end));
      cursor = end;
    }
    while (cursor < ids.length) {
      final end = (cursor + 4).clamp(cursor, ids.length);
      groups.add(ids.sublist(cursor, end));
      cursor = end;
    }
    return [
      for (final group in groups)
        TravelBookPhotoPageGroup(id: IdGenerator.uuid(), photoIds: group),
    ];
  }

  List<TravelBookPhotoPageGroup> _chunkIntoGroups(List<String> ids, int size) {
    return [
      for (var cursor = 0; cursor < ids.length; cursor += size)
        TravelBookPhotoPageGroup(
          id: IdGenerator.uuid(),
          photoIds: ids.sublist(
            cursor,
            (cursor + size).clamp(cursor, ids.length),
          ),
        ),
    ];
  }

  TravelBookEditorStepState _togglePhoto(
    TravelBookEditorStepState step, {
    required String photoId,
    required bool included,
  }) {
    final existingIds = resolveTravelBookSelectedPhotoIds(step);
    final usesImplicitAutomaticSelection =
        !step.photoGroupingIsManual && step.includedPhotoIds.isEmpty;

    if (included) {
      if (existingIds.contains(photoId)) return step;
      final nextExcluded = [
        for (final currentId in step.excludedPhotoIds)
          if (currentId != photoId) currentId,
      ];

      // Legacy/automatic steps can intentionally persist no page groups. In
      // that state `allPhotoIds - excludedPhotoIds` is the canonical source of
      // truth. Re-including one photo must only remove its exclusion; creating
      // a one-photo page group here would silently make every other automatic
      // photo disappear on the next composition pass.
      if (usesImplicitAutomaticSelection) {
        return step.copyWith(excludedPhotoIds: nextExcluded);
      }

      final nextGroups = List<TravelBookPhotoPageGroup>.from(step.pageGroups);
      if (nextGroups.isEmpty) {
        nextGroups.add(
          TravelBookPhotoPageGroup(id: IdGenerator.uuid(), photoIds: [photoId]),
        );
      } else {
        final last = nextGroups.removeLast();
        if (!last.isFull) {
          nextGroups.add(last.withPhotoIds([...last.photoIds, photoId]));
        } else {
          nextGroups
            ..add(last)
            ..add(
              TravelBookPhotoPageGroup(
                id: IdGenerator.uuid(),
                photoIds: [photoId],
              ),
            );
        }
      }
      return step.copyWith(
        pageGroups: nextGroups,
        excludedPhotoIds: nextExcluded,
      );
    }

    if (!existingIds.contains(photoId) &&
        step.excludedPhotoIds.contains(photoId)) {
      return step;
    }
    final nextExcluded = {
      ...step.excludedPhotoIds,
      if (step.allPhotoIds.contains(photoId)) photoId,
    }.toList(growable: false);
    final nextGroups = [
      for (final group in step.pageGroups)
        group.withPhotoIds([
          for (final currentId in group.photoIds)
            if (currentId != photoId) currentId,
        ]),
    ];
    return step.copyWith(
      pageGroups: nextGroups,
      excludedPhotoIds: nextExcluded,
    );
  }

  TravelBookEditorStepState _movePhotoWithinStep(
    TravelBookEditorStepState step, {
    required String photoId,
    required int delta,
  }) {
    final ordered = step.includedPhotoIds.toList(growable: true);
    final index = ordered.indexOf(photoId);
    if (index == -1) return step;
    final target = (index + delta).clamp(0, ordered.length - 1);
    if (target == index) return step;
    final moved = ordered.removeAt(index);
    ordered.insert(target, moved);
    final sizes = [for (final group in step.pageGroups) group.photoIds.length];
    final nextGroups = <TravelBookPhotoPageGroup>[];
    var cursor = 0;
    for (var i = 0; i < sizes.length; i++) {
      final size = sizes[i];
      final end = (cursor + size).clamp(0, ordered.length);
      nextGroups.add(
        step.pageGroups[i].withPhotoIds(ordered.sublist(cursor, end)),
      );
      cursor = end;
    }
    return step.copyWith(pageGroups: nextGroups, photoGroupingIsManual: true);
  }

  TravelBookEditorStepState _movePhotoBetweenGroups(
    TravelBookEditorStepState step, {
    required String photoId,
    required String targetGroupId,
    int? targetIndex,
  }) {
    final targetExists = step.pageGroups.any(
      (group) => group.id == targetGroupId,
    );
    final sourceExists = step.pageGroups.any(
      (group) => group.photoIds.contains(photoId),
    );
    if (!targetExists || !sourceExists) return step;

    final sourceGroup = step.pageGroups.firstWhere(
      (group) => group.photoIds.contains(photoId),
    );
    final targetGroup = step.pageGroups.firstWhere(
      (group) => group.id == targetGroupId,
    );
    if (sourceGroup.id != targetGroupId && targetGroup.isFull) return step;
    final sourceIndex = sourceGroup.photoIds.indexOf(photoId);
    final strippedGroups = [
      for (final group in step.pageGroups)
        group.withPhotoIds([
          for (final currentId in group.photoIds)
            if (currentId != photoId) currentId,
        ]),
    ];
    final nextGroups = <TravelBookPhotoPageGroup>[];
    for (final group in strippedGroups) {
      if (group.id != targetGroupId) {
        nextGroups.add(group);
        continue;
      }
      final photoIds = group.photoIds.toList(growable: true);
      var insertIndex =
          targetIndex?.clamp(0, photoIds.length) ?? photoIds.length;
      if (sourceGroup.id == targetGroupId &&
          targetIndex != null &&
          sourceIndex < targetIndex) {
        insertIndex = (insertIndex - 1).clamp(0, photoIds.length);
      }
      photoIds.insert(insertIndex, photoId);
      nextGroups.add(group.withPhotoIds(photoIds));
    }
    return step.copyWith(pageGroups: nextGroups, photoGroupingIsManual: true);
  }

  List<String> _uniquePhotoIds(Iterable<String> ids) {
    final seen = <String>{};
    return [
      for (final id in ids)
        if (seen.add(id)) id,
    ];
  }

  bool _sameStringList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }

  String _resolveClosingPageTitle(String value, String localeDefault) {
    final normalized = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty ||
        normalized == TravelBookEditorialCopy.defaultClosingPageTitle) {
      return localeDefault;
    }
    return normalized;
  }

  String _resolveClosingReflectionText(String value, String localeDefault) {
    final normalized = value
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join('\n')
        .trim();
    if (normalized.isEmpty ||
        normalized == TravelBookEditorialCopy.defaultClosingReflectionText) {
      return localeDefault;
    }
    return normalized;
  }

  String? _firstAvailablePhotoId(
    List<SourceMemory> memories,
    Map<String, List<SourcePhoto>> photosByMemory,
  ) {
    for (final memory in memories) {
      final photos = photosByMemory[memory.id];
      if (photos != null && photos.isNotEmpty) {
        return photos.first.id;
      }
    }
    return null;
  }

  Set<String> _availablePhotoIds(
    Map<String, List<SourcePhoto>> photosByMemory,
  ) {
    return {
      for (final photos in photosByMemory.values)
        for (final photo in photos) photo.id,
    };
  }

  String? _validPhotoId(String? photoId, Set<String> availablePhotoIds) {
    final normalized = photoId?.trim();
    if (normalized == null || normalized.isEmpty) return null;
    return availablePhotoIds.contains(normalized) ? normalized : null;
  }

  String? _tripRangeLabel(TripSummary trip, DateFormat formatter) {
    if (trip.startDate == null && trip.endDate == null) return null;
    if (trip.startDate != null && trip.endDate != null) {
      return '${formatter.format(trip.startDate!)} - ${formatter.format(trip.endDate!)}';
    }
    return formatter.format(trip.startDate ?? trip.endDate!);
  }
}
