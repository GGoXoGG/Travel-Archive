import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_memory_layout_decision_service.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_memory_composition_policy.dart';
import 'travel_book_narrative_layout_service.dart';
import 'travel_book_photo_grouping_service.dart';
import 'travel_book_memory_selection.dart';
import 'travel_book_memory_semantic_resolver.dart';
import 'travel_book_source_service.dart';

/// Stable fingerprint of every editor input that can change memory-composition
/// feasibility. Applying an option generated from an older revision is rejected
/// rather than silently falling back to a different page split.
String travelBookMemoryCompositionRevision(
  TravelBookEditorStepState step, {
  required bool showStepText,
  required String localeTag,
  SourceMemory? memory,
}) {
  String field(Object? value) {
    final text = value?.toString() ?? '';
    return '${text.length}:$text';
  }

  final effectiveNote = showStepText ? (step.note?.trim() ?? '') : '';
  final groupRevision = step.pageGroups.map((group) {
    final ids = group.photoIds.join('\u001f');
    return '${field(ids)}:${field(group.layoutVariantOverride?.name)}:'
        '${field(group.layoutPlanIdOverride)}:${field(group.heroPhotoIdOverride)}';
  }).join();
  final meta = step.stepMeta;
  final values = <Object?>[
    step.included,
    showStepText,
    localeTag.trim().toLowerCase(),
    step.photoGroupingIsManual,
    step.narrativePlacement.name,
    groupRevision,
    // Legacy automatic projects can derive selection from allPhotoIds when
    // no generated groups are persisted. Both source membership and explicit
    // exclusions therefore participate in staleness detection.
    step.allPhotoIds.join('\u001f'),
    step.excludedPhotoIds.join('\u001f'),
    resolveTravelBookSelectedPhotoIds(step).join('\u001f'),
    effectiveNote,
    step.title.trim(),
    step.titleIsManual,
    step.noteIsManual,
    step.poiName?.trim(),
    step.placeName?.trim(),
    step.locationLabel?.trim(),
    step.locationLabelIsManual,
    step.dateLabel.trim(),
    step.dateLabelIsManual,
    step.countryId?.trim(),
    step.countryName?.trim(),
    // Editor options must become stale when source-derived semantics change.
    // Otherwise an option measured against an empty legacy title/date can be
    // applied after source refresh even though production composition will
    // render a longer title/location/date and reject the same physical page.
    memory?.title?.trim(),
    memory?.poiName?.trim(),
    memory?.placeName?.trim(),
    memory?.countryId?.trim(),
    memory?.countryName?.trim(),
    memory?.date.toIso8601String(),
    step.rating,
    step.tripDayNumber,
    // Actual footer values matter, not only whether some metadata exists. A
    // temperature/date/weather change can alter wrapping and invalidate a
    // previously advertised composition.
    meta?.weatherCode,
    meta?.weatherLabel?.trim(),
    meta?.temperatureC,
    meta?.weatherIconKey,
    meta?.enrichmentStatus.name,
  ];
  return values.map(field).join('|');
}

/// Stable fingerprint of media geometry used to advertise one composition.
/// Applying a choice after dimensions/aspect ratios changed is unsafe because
/// its exact no-crop plan was solved for different rectangles.
String travelBookMemoryGeometryRevision(
  Iterable<String> photoIds,
  Map<String, PhotoMetrics> photoMetrics,
) {
  final parts = <String>[];
  for (final rawId in photoIds) {
    final id = rawId.trim();
    if (id.isEmpty) continue;
    final metrics = photoMetrics[id];
    if (metrics == null) {
      parts.add('${id.length}:$id:missing');
      continue;
    }
    parts.add(
      '${id.length}:$id:${metrics.width}x${metrics.height}:'
      '${metrics.aspectRatio.toStringAsPrecision(12)}',
    );
  }
  return parts.isEmpty ? 'none' : parts.join('|');
}

/// Semantic page role exposed to the editor when it asks the engine which
/// memory compositions are physically possible.
enum TravelBookMemoryCompositionPageRole {
  /// A measured semantic opener used when metadata cannot safely fit beside
  /// the first photo surface even though the memory has no prose.
  metadataOnly,
  narrativeTextOnly,
  narrativeWithPhotos,
  narrativeContinuation,
  photosOnly,
}

class TravelBookMemoryCompositionPageOption {
  final TravelBookMemoryCompositionPageRole role;
  final List<String> photoIds;
  final String? layoutPlanId;
  final TravelBookLayoutVariant? layoutVariant;

  /// Exact slot order and normalized geometry used to render this choice.
  final List<String> slotPhotoIds;
  final List<TravelBookNormalizedRect> layoutRects;
  final double? stageAspectRatio;

  /// Explicit author-selected dominant photo for this physical page.
  ///
  /// This is intentionally separate from [photoIds] order. The author may keep
  /// chronological/manual order while asking the solver to promote one photo
  /// into the dominant slot. Applying this option persists the same intent
  /// rather than rewriting the authored sequence merely to satisfy geometry.
  final String? heroPhotoId;

  /// Bounded semantic-metadata typography scale resolved by the same engine
  /// contract used by production composition. Story surfaces may shrink only
  /// inside the readability range owned by [TravelBookNarrativeLayoutService];
  /// photo-grid captions remain at 1.0 and are reflowed instead of shrunk.
  final double metadataScale;

  /// Whether this page visibly presents the memory title/location/date/footer.
  /// A photo-led continuation may intentionally set this to false after a
  /// measured metadata opener so the editor preview matches production reflow.
  final bool showMetadata;

  const TravelBookMemoryCompositionPageOption({
    required this.role,
    this.photoIds = const <String>[],
    this.layoutPlanId,
    this.layoutVariant,
    this.slotPhotoIds = const <String>[],
    this.layoutRects = const <TravelBookNormalizedRect>[],
    this.stageAspectRatio,
    this.heroPhotoId,
    this.metadataScale = 1.0,
    this.showMetadata = true,
  });

  bool get hasPhotos => photoIds.isNotEmpty;
}

/// One complete, engine-valid page split for a single memory.
///
/// This is deliberately higher-level than a page layout variant. It lets the
/// editor offer choices such as "text + 2 photos, then 2 photos" instead of
/// merely changing geometry inside an already-fixed gallery page.
class TravelBookMemoryCompositionOption {
  final String id;
  final String memoryId;
  final List<String> sourcePhotoIds;
  final String sourceRevision;
  final String mediaGeometryRevision;
  final List<TravelBookMemoryCompositionPageOption> pages;
  final TravelBookNarrativePlacement narrativePlacement;
  final double score;
  final bool preservesCurrentGrouping;
  final List<TravelBookPageSpec>? previewSpecs;
  final TravelBookThemePack? previewTheme;
  final bool matchesRenderedPages;

  const TravelBookMemoryCompositionOption({
    required this.id,
    required this.memoryId,
    required this.sourcePhotoIds,
    required this.sourceRevision,
    required this.mediaGeometryRevision,
    required this.pages,
    required this.narrativePlacement,
    required this.score,
    required this.preservesCurrentGrouping,
    this.previewSpecs,
    this.previewTheme,
    this.matchesRenderedPages = false,
  });

  List<TravelBookMemoryCompositionPageOption> get photoPages => [
    for (final page in pages)
      if (page.hasPhotos) page,
  ];

  int get pageCount => previewSpecs?.length ?? pages.length;

  int get firstNarrativePhotoCount {
    for (final page in pages) {
      if (page.role ==
          TravelBookMemoryCompositionPageRole.narrativeWithPhotos) {
        return page.photoIds.length;
      }
      if (page.role == TravelBookMemoryCompositionPageRole.narrativeTextOnly) {
        return 0;
      }
    }
    return 0;
  }
}

/// Resolves the option that represents the composition currently rendered by
/// production for [step]. Automatic intent is materialized into the same
/// concrete option vocabulary used by the picker, so the UI never mistakes
/// the first recommendation for the active choice.
String? travelBookActiveMemoryCompositionOptionId({
  required TravelBookEditorStepState step,
  required List<TravelBookMemoryCompositionOption> options,
}) {
  if (options.isEmpty) return null;
  if (options.any((option) => option.previewSpecs != null)) {
    return options
        .where((option) => option.matchesRenderedPages)
        .firstOrNull
        ?.id;
  }
  final currentGroups = [
    for (final group in step.pageGroups)
      if (group.photoIds.isNotEmpty) group,
  ];
  final structuralMatches = <TravelBookMemoryCompositionOption>[];
  for (final option in options) {
    final pages = option.photoPages;
    if (pages.length != currentGroups.length) continue;
    var matches = true;
    for (var index = 0; index < pages.length; index++) {
      final page = pages[index];
      final group = currentGroups[index];
      if (!_sameCompositionIds(page.photoIds, group.photoIds)) {
        matches = false;
        break;
      }
      final lockedPlan = group.layoutPlanIdOverride;
      final lockedVariant = group.layoutVariantOverride;
      final lockedHero = group.heroPhotoIdOverride?.trim();
      if ((lockedPlan != null && page.layoutPlanId != lockedPlan) ||
          (lockedVariant != null && page.layoutVariant != lockedVariant) ||
          (lockedHero != null &&
              lockedHero.isNotEmpty &&
              page.heroPhotoId != lockedHero)) {
        matches = false;
        break;
      }
    }
    if (matches) structuralMatches.add(option);
  }
  if (structuralMatches.isEmpty && !step.photoGroupingIsManual) {
    // Media preflight can materialize page groups for legacy automatic state
    // before options are generated. The caller may still hold the unprepared
    // step with no persisted groups; this marker is computed against that
    // prepared production state and identifies its concrete topology.
    structuralMatches.addAll(
      options.where((option) => option.preservesCurrentGrouping),
    );
  }
  if (structuralMatches.isEmpty) return null;

  Iterable<TravelBookMemoryCompositionOption> intentMatches;
  if (step.narrativePlacement != TravelBookNarrativePlacement.automatic) {
    intentMatches = structuralMatches.where(
      (option) => option.narrativePlacement == step.narrativePlacement,
    );
  } else {
    // Production automatic composition first shares prose with the first
    // photo page when that measured surface is safe, then falls back to a
    // separate text page. Photo-only memories remain automatic.
    final shared = structuralMatches.where(
      (option) =>
          option.narrativePlacement ==
          TravelBookNarrativePlacement.shareWithFirstPhotoPage,
    );
    if (shared.isNotEmpty) {
      intentMatches = shared;
    } else {
      final automatic = structuralMatches.where(
        (option) =>
            option.narrativePlacement == TravelBookNarrativePlacement.automatic,
      );
      intentMatches = automatic.isNotEmpty
          ? automatic
          : structuralMatches.where(
              (option) =>
                  option.narrativePlacement ==
                  TravelBookNarrativePlacement.separateTextPage,
            );
    }
  }
  if (intentMatches.isEmpty) return null;
  final ranked = intentMatches.toList(growable: false)
    ..sort((a, b) {
      final score = a.score.compareTo(b.score);
      return score != 0 ? score : a.id.compareTo(b.id);
    });
  return ranked.first.id;
}

bool _sameCompositionIds(List<String> first, List<String> second) {
  if (first.length != second.length) return false;
  for (var index = 0; index < first.length; index++) {
    if (first[index] != second[index]) return false;
  }
  return true;
}

/// Generates complete memory-level composition choices for the editor.
///
/// The old editor could only manipulate gallery groups. It could not express
/// the user's actual intent: whether prose belongs on its own page or shares a
/// page with one/two photos. This service makes that decision an engine
/// capability and filters out choices that would clip text or violate no-crop
/// geometry before the UI ever sees them.
class TravelBookMemoryCompositionOptionsService {
  final TravelBookPhotoGroupingService _grouping;
  final TravelBookMemoryLayoutDecisionService _layoutDecision;
  final TravelBookMemoryLayoutSolver _layoutSolver;
  final TravelBookNarrativeLayoutService _narrative;
  final TravelBookMemorySemanticResolver _semantics;

  const TravelBookMemoryCompositionOptionsService({
    TravelBookPhotoGroupingService grouping =
        const TravelBookPhotoGroupingService(),
    TravelBookMemoryLayoutDecisionService layoutDecision =
        const TravelBookMemoryLayoutDecisionService(),
    TravelBookMemoryLayoutSolver layoutSolver =
        const TravelBookMemoryLayoutSolver(),
    TravelBookNarrativeLayoutService narrative =
        const TravelBookNarrativeLayoutService(),
    TravelBookMemorySemanticResolver semantics =
        const TravelBookMemorySemanticResolver(),
  }) : _grouping = grouping,
       _layoutDecision = layoutDecision,
       _layoutSolver = layoutSolver,
       _narrative = narrative,
       _semantics = semantics;

  List<TravelBookMemoryCompositionOption> compatibleOptions({
    required TravelBookEditorStepState step,
    required Map<String, PhotoMetrics> photoMetrics,
    required String localeTag,
    SourceMemory? memory,
    bool showStepText = true,
    int maxOptions = 18,
  }) {
    if (maxOptions <= 0 || !step.included) {
      return const <TravelBookMemoryCompositionOption>[];
    }
    final photoIds = _dedupe(resolveTravelBookSelectedPhotoIds(step));
    for (final id in photoIds) {
      final metrics = photoMetrics[id];
      if (metrics == null ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        // Do not advertise a composition that cannot be validated against the
        // real media geometry. Media-preflight will separately recover stale
        // projects at generation time.
        return const <TravelBookMemoryCompositionOption>[];
      }
    }

    final note = showStepText ? (step.note?.trim() ?? '') : '';
    final copy = TravelBookEditorialCopy.forLocale(localeTag);
    final sourceRevision = travelBookMemoryCompositionRevision(
      step,
      showStepText: showStepText,
      localeTag: localeTag,
      memory: memory,
    );
    final mediaGeometryRevision = travelBookMemoryGeometryRevision(
      photoIds,
      photoMetrics,
    );
    final labels = _semantics.resolve(
      step: step,
      memory: memory,
      copy: copy,
      localeTag: localeTag,
    );
    final country = labels.countryName?.trim();
    final context = TravelBookNarrativeContext(
      title: labels.title,
      locationLabel: labels.locationLabel,
      dateLabel: labels.dateLabel,
      countryLabel: country == null || country.isEmpty ? null : country,
      hasCountryLabel:
          (country != null && country.isNotEmpty) ||
          labels.countryId?.trim().isNotEmpty == true,
      hasSupplementalMetadata:
          step.rating != null ||
          step.tripDayNumber != null ||
          step.stepMeta?.temperatureC != null,
      tripDayLabel: step.tripDayNumber == null
          ? null
          : copy.tripDayLabel(step.tripDayNumber!),
      temperatureLabel: step.stepMeta?.temperatureC == null
          ? null
          : '${step.stepMeta!.temperatureC!.round()}°C',
      weatherIconKey: step.stepMeta?.weatherIconKey,
      rating: step.rating,
    );
    final density = _narrative.classify(
      note,
      localeTag: localeTag,
      context: context,
    );
    final separateNarrativeScale = _metadataScaleForSlot(
      slot: TravelBookNarrativeSlot.storyTextOnly,
      localeTag: localeTag,
      context: context,
      requireBodyCapacity: note.isNotEmpty,
    );
    final canUseSeparateNarrative = separateNarrativeScale != null;

    if (photoIds.isEmpty) {
      if (separateNarrativeScale == null) {
        return const <TravelBookMemoryCompositionOption>[];
      }
      final textPages = note.isEmpty
          ? <TravelBookMemoryCompositionPageOption>[
              TravelBookMemoryCompositionPageOption(
                role: TravelBookMemoryCompositionPageRole.metadataOnly,
                metadataScale: separateNarrativeScale,
              ),
            ]
          : _textOnlyPages(
              note,
              localeTag: localeTag,
              context: context,
              metadataScale: separateNarrativeScale,
            );
      return <TravelBookMemoryCompositionOption>[
        TravelBookMemoryCompositionOption(
          id:
              'text-only:${step.memoryId}:${textPages.length}:'
              '${separateNarrativeScale.toStringAsFixed(2)}',
          memoryId: step.memoryId,
          sourcePhotoIds: const <String>[],
          sourceRevision: sourceRevision,
          mediaGeometryRevision: mediaGeometryRevision,
          pages: textPages,
          narrativePlacement: note.isEmpty
              ? TravelBookNarrativePlacement.automatic
              : TravelBookNarrativePlacement.separateTextPage,
          score: textPages.length.toDouble(),
          preservesCurrentGrouping: step.pageGroups.every(
            (g) => g.photoIds.isEmpty,
          ),
        ),
      ];
    }

    final groupings = _candidateGroupings(
      step: step,
      photoIds: photoIds,
      photoMetrics: photoMetrics,
    );
    // The editor asks for many complete composition alternatives that reuse the
    // same photo groups (for example 1+3 and text-only+1+3). Resolving a group
    // can evaluate a large no-crop candidate set, so cache decisions for the
    // lifetime of this request. This preserves exhaustive layout quality while
    // preventing identical geometry work from being repeated by every option.
    final decisionCache = <String, TravelBookMemoryLayoutDecision>{};
    final optionsById = <String, TravelBookMemoryCompositionOption>{};

    for (final groups in groupings) {
      final preservesCurrent = _sameGrouping(groups, step.pageGroups);
      if (note.isNotEmpty &&
          _canShareNarrative(
            group: groups.first,
            note: note,
            localeTag: localeTag,
            context: context,
            photoMetrics: photoMetrics,
          )) {
        final shared = _buildOption(
          step: step,
          photoIds: photoIds,
          groups: groups,
          photoMetrics: photoMetrics,
          localeTag: localeTag,
          note: note,
          context: context,
          density: density,
          shareNarrative: true,
          preservesCurrent: preservesCurrent,
          sourceRevision: sourceRevision,
          mediaGeometryRevision: mediaGeometryRevision,
          decisionCache: decisionCache,
        );
        if (shared != null) {
          optionsById[shared.id] = _prefer(optionsById[shared.id], shared);
        }
      }

      if (canUseSeparateNarrative) {
        final separate = _buildOption(
          step: step,
          photoIds: photoIds,
          groups: groups,
          photoMetrics: photoMetrics,
          localeTag: localeTag,
          note: note,
          context: context,
          density: density,
          shareNarrative: false,
          preservesCurrent: preservesCurrent,
          sourceRevision: sourceRevision,
          mediaGeometryRevision: mediaGeometryRevision,
          decisionCache: decisionCache,
        );
        if (separate != null) {
          optionsById[separate.id] = _prefer(
            optionsById[separate.id],
            separate,
          );
        }
      }
    }

    final options = optionsById.values.toList(growable: false)
      ..sort(_compareOptions);

    // Do not let a single scoring preference erase a physically distinct first
    // narrative choice. Preserve the best 0/1/2-photo narrative option first,
    // then fill remaining slots by global score. Three-to-six-photo first
    // pages may still be offered with a dedicated text page, but never as prose-sharing
    // surfaces.
    final selected = <TravelBookMemoryCompositionOption>[];
    final selectedIds = <String>{};
    // The first option is the actual recommendation shown by the editor.
    // Keep the globally best scored composition first; the diversity pass
    // below only ensures that useful alternatives are not hidden. Previously
    // the 0-photo narrative variant was inserted first, so a two-page
    // text+photo split was labelled "Recommended" even when a stronger
    // one-page photo+text composition had the lower score.
    if (options.isNotEmpty) {
      selected.add(options.first);
      selectedIds.add(options.first.id);
    }
    final activeOptionId = travelBookActiveMemoryCompositionOptionId(
      step: step,
      options: options,
    );
    if (activeOptionId != null && selectedIds.add(activeOptionId)) {
      selected.add(options.firstWhere((option) => option.id == activeOptionId));
    }
    if (note.isNotEmpty) {
      for (
        var count = 0;
        count <= TravelBookMemoryCompositionPolicy.maxNarrativePhotosPerPage;
        count++
      ) {
        for (final option in options) {
          if (option.firstNarrativePhotoCount == count &&
              selectedIds.add(option.id)) {
            selected.add(option);
            break;
          }
        }
      }
    }
    for (final option in options) {
      if (selected.length >= maxOptions) break;
      if (selectedIds.add(option.id)) selected.add(option);
    }
    if (selected.length > maxOptions) {
      selected.removeRange(maxOptions, selected.length);
    }
    return List<TravelBookMemoryCompositionOption>.unmodifiable(selected);
  }

  TravelBookMemoryCompositionOption? _buildOption({
    required TravelBookEditorStepState step,
    required List<String> photoIds,
    required List<List<String>> groups,
    required Map<String, PhotoMetrics> photoMetrics,
    required String localeTag,
    required String note,
    required TravelBookNarrativeContext context,
    required TravelBookNarrativeDensity density,
    required bool shareNarrative,
    required bool preservesCurrent,
    required String sourceRevision,
    required String mediaGeometryRevision,
    required Map<String, TravelBookMemoryLayoutDecision> decisionCache,
  }) {
    final pages = <TravelBookMemoryCompositionPageOption>[];
    var layoutCost = 0.0;
    var startGroup = 0;
    var metadataPresented = false;

    if (note.isNotEmpty && shareNarrative) {
      final first = groups.first;
      final slot = _narrativeSlotForGroup(first, photoMetrics: photoMetrics);
      var firstContext = context;
      if (slot == null) {
        throw StateError(
          'Narrative sharing supports at most '
          '${TravelBookMemoryCompositionPolicy.maxNarrativePhotosPerPage} photos.',
        );
      }
      if (first.length == 1) {
        final metrics = photoMetrics[first.first]!;
        firstContext = context.withPhotoAspectRatio(metrics.aspectRatio);
      }
      final metadataScale = _metadataScaleForSlot(
        slot: slot,
        localeTag: localeTag,
        context: firstContext,
        requireBodyCapacity: true,
      );
      if (metadataScale == null) return null;
      final narrativePlan = _narrative.paginate(
        note,
        firstSlot: slot,
        localeTag: localeTag,
        context: firstContext,
        metadataScale: metadataScale,
      );
      if (narrativePlan.firstChunk.trim().isEmpty) return null;

      if (first.length == 1) {
        pages.add(
          TravelBookMemoryCompositionPageOption(
            role: TravelBookMemoryCompositionPageRole.narrativeWithPhotos,
            photoIds: List<String>.unmodifiable(first),
            metadataScale: metadataScale,
          ),
        );
      } else {
        final heroPhotoId = _heroForGroup(step, first);
        final decision = _resolvePhotoPage(
          first,
          photoMetrics: photoMetrics,
          cache: decisionCache,
          preferredLeadPhotoId: heroPhotoId,
        );
        if (!_layoutSolver.isPlanEditoriallyUsable(decision.plan)) return null;
        layoutCost += decision.decisionCost;
        pages.add(
          TravelBookMemoryCompositionPageOption(
            role: TravelBookMemoryCompositionPageRole.narrativeWithPhotos,
            // Preserve authored order. Hero promotion is a separate durable
            // intent and only affects slot assignment inside the solver.
            photoIds: List<String>.unmodifiable(first),
            layoutPlanId: _layoutSolver.planIdFor(decision.plan),
            layoutVariant: decision.plan.variant,
            slotPhotoIds: List<String>.unmodifiable(decision.orderedPhotoIds),
            layoutRects: List<TravelBookNormalizedRect>.unmodifiable(
              decision.plan.rects,
            ),
            stageAspectRatio: decision.plan.stageAspectRatio,
            heroPhotoId: heroPhotoId,
            metadataScale: metadataScale,
          ),
        );
      }
      for (final chunk in narrativePlan.continuationChunks) {
        if (chunk.trim().isNotEmpty) {
          pages.add(
            TravelBookMemoryCompositionPageOption(
              role: TravelBookMemoryCompositionPageRole.narrativeContinuation,
              metadataScale: metadataScale,
              showMetadata: false,
            ),
          );
        }
      }
      metadataPresented = true;
      startGroup = 1;
    } else if (note.isNotEmpty) {
      final metadataScale = _metadataScaleForSlot(
        slot: TravelBookNarrativeSlot.storyTextOnly,
        localeTag: localeTag,
        context: context,
        requireBodyCapacity: true,
      );
      if (metadataScale == null) return null;
      pages.addAll(
        _textOnlyPages(
          note,
          localeTag: localeTag,
          context: context,
          metadataScale: metadataScale,
        ),
      );
      metadataPresented = true;
    }

    for (var index = startGroup; index < groups.length; index++) {
      final group = groups[index];
      final metadataFits = _metadataFitsPhotoGroup(
        group,
        localeTag: localeTag,
        context: context,
        photoMetrics: photoMetrics,
      );
      if (!metadataPresented && !metadataFits) {
        // A metadata-only opener is a physical print surface too. Do not offer
        // the editor a composition whose photo caption is known to overflow if
        // the fallback story surface cannot carry the same localized metadata.
        // Production generation is fail-closed by the page validator; editor
        // choices should be stronger and never advertise an impossible state.
        final metadataScale = _metadataScaleForSlot(
          slot: TravelBookNarrativeSlot.storyTextOnly,
          localeTag: localeTag,
          context: context,
          requireBodyCapacity: false,
        );
        if (metadataScale == null) return null;
        pages.add(
          TravelBookMemoryCompositionPageOption(
            role: TravelBookMemoryCompositionPageRole.metadataOnly,
            metadataScale: metadataScale,
          ),
        );
        metadataPresented = true;
      }

      final heroPhotoId = _heroForGroup(step, group);
      final decision = _resolvePhotoPage(
        group,
        photoMetrics: photoMetrics,
        cache: decisionCache,
        preferredLeadPhotoId: heroPhotoId,
      );
      if (group.length >= 2 &&
          !_layoutSolver.isPlanEditoriallyUsable(decision.plan)) {
        // Automatic composition still has a deterministic no-crop fallback for
        // extreme aspect-ratio sets. A user-facing composition option is a
        // stronger promise: every photo tile must remain editorially legible.
        return null;
      }
      layoutCost += decision.decisionCost;
      final showMetadataOnThisSurface = !metadataPresented && metadataFits;
      pages.add(
        TravelBookMemoryCompositionPageOption(
          role: TravelBookMemoryCompositionPageRole.photosOnly,
          photoIds: List<String>.unmodifiable(group),
          layoutPlanId: group.length >= 2
              ? _layoutSolver.planIdFor(decision.plan)
              : null,
          layoutVariant: group.length >= 2 ? decision.plan.variant : null,
          slotPhotoIds: List<String>.unmodifiable(decision.orderedPhotoIds),
          layoutRects: List<TravelBookNormalizedRect>.unmodifiable(
            decision.plan.rects,
          ),
          stageAspectRatio: decision.plan.stageAspectRatio,
          heroPhotoId: heroPhotoId,
          showMetadata: showMetadataOnThisSurface,
        ),
      );
      if (showMetadataOnThisSurface) metadataPresented = true;
    }

    final narrativePlacement = note.isEmpty
        ? TravelBookNarrativePlacement.automatic
        : (shareNarrative
              ? TravelBookNarrativePlacement.shareWithFirstPhotoPage
              : TravelBookNarrativePlacement.separateTextPage);
    var score = pages.length.toDouble() + (layoutCost * 0.34);
    if (note.isNotEmpty) {
      if (shareNarrative) score -= 0.42;
      if (!shareNarrative && groups.first.length <= 4) score += 0.20;
      final desiredFirst = switch (density) {
        TravelBookNarrativeDensity.none => 0,
        TravelBookNarrativeDensity.short => 3,
        TravelBookNarrativeDensity.medium => 2,
        TravelBookNarrativeDensity.long => 1,
      };
      if (shareNarrative) {
        score += (groups.first.length - desiredFirst).abs() * 0.13;
      }
    }
    if (groups.length > 1 && groups.last.length == 1) score += 0.28;
    if (preservesCurrent) score -= 0.18;

    final signature = _optionSignature(
      narrativePlacement: narrativePlacement,
      pages: pages,
    );
    return TravelBookMemoryCompositionOption(
      id: '${step.memoryId}:$signature',
      memoryId: step.memoryId,
      sourcePhotoIds: List<String>.unmodifiable(photoIds),
      sourceRevision: sourceRevision,
      mediaGeometryRevision: mediaGeometryRevision,
      pages: List<TravelBookMemoryCompositionPageOption>.unmodifiable(pages),
      narrativePlacement: narrativePlacement,
      score: score,
      preservesCurrentGrouping: preservesCurrent,
    );
  }

  List<TravelBookMemoryCompositionPageOption> _textOnlyPages(
    String note, {
    required String localeTag,
    required TravelBookNarrativeContext context,
    required double metadataScale,
  }) {
    final plan = _narrative.paginate(
      note,
      firstSlot: TravelBookNarrativeSlot.storyTextOnly,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    );
    if (plan.firstChunk.trim().isEmpty) {
      return const <TravelBookMemoryCompositionPageOption>[];
    }
    return <TravelBookMemoryCompositionPageOption>[
      TravelBookMemoryCompositionPageOption(
        role: TravelBookMemoryCompositionPageRole.narrativeTextOnly,
        metadataScale: metadataScale,
      ),
      for (final chunk in plan.continuationChunks)
        if (chunk.trim().isNotEmpty)
          TravelBookMemoryCompositionPageOption(
            role: TravelBookMemoryCompositionPageRole.narrativeContinuation,
            metadataScale: metadataScale,
            showMetadata: false,
          ),
    ];
  }

  bool _metadataFitsPhotoGroup(
    List<String> group, {
    required String localeTag,
    required TravelBookNarrativeContext context,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    if (group.isEmpty) return false;
    final slot = switch (group.length) {
      1 => TravelBookNarrativeSlot.heroCaptionCompactMetadata,
      2 => TravelBookNarrativeSlot.duoCaption,
      3 => TravelBookNarrativeSlot.trioCaption,
      4 => TravelBookNarrativeSlot.quadCaption,
      _ => TravelBookNarrativeSlot.denseGridMetadata,
    };
    final resolvedContext = group.length == 1
        ? context.withPhotoAspectRatio(photoMetrics[group.first]?.aspectRatio)
        : context;
    return _narrative.metadataFits(
      slot: slot,
      localeTag: localeTag,
      context: resolvedContext,
    );
  }

  bool _canShareNarrative({
    required List<String> group,
    required String note,
    required String localeTag,
    required TravelBookNarrativeContext context,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    if (!TravelBookMemoryCompositionPolicy.canShareNarrativeWithPhotoCount(
          group.length,
        ) ||
        note.isEmpty) {
      return false;
    }
    final slot = _narrativeSlotForGroup(group, photoMetrics: photoMetrics);
    if (slot == null) return false;
    var resolvedContext = context;
    if (group.length == 1) {
      final metrics = photoMetrics[group.first]!;
      resolvedContext = context.withPhotoAspectRatio(metrics.aspectRatio);
    }

    // Sharing no longer requires the entire note to fit the photo page. The
    // page receives the exact measured prefix and any remainder becomes one or
    // more continuation pages. Story surfaces may use the same bounded
    // metadata scale production persists; grid captions never shrink and thus
    // remain strict 1.0 surfaces.
    final metadataScale = _metadataScaleForSlot(
      slot: slot,
      localeTag: localeTag,
      context: resolvedContext,
      requireBodyCapacity: true,
    );
    if (metadataScale == null) return false;
    final plan = _narrative.paginate(
      note,
      firstSlot: slot,
      localeTag: localeTag,
      context: resolvedContext,
      metadataScale: metadataScale,
    );
    return plan.firstChunk.trim().isNotEmpty;
  }

  double? _metadataScaleForSlot({
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    required TravelBookNarrativeContext context,
    required bool requireBodyCapacity,
  }) {
    if (slot == TravelBookNarrativeSlot.storyTextOnly ||
        slot == TravelBookNarrativeSlot.storyWithPhoto ||
        slot == TravelBookNarrativeSlot.continuation) {
      return _narrative.resolveStoryMetadataScale(
        slot: slot,
        localeTag: localeTag,
        context: context,
        requireBodyCapacity: requireBodyCapacity,
      );
    }
    if (!_narrative.metadataFits(
      slot: slot,
      localeTag: localeTag,
      context: context,
    )) {
      return null;
    }
    if (requireBodyCapacity &&
        !_narrative.hasBodyCapacity(
          slot: slot,
          localeTag: localeTag,
          context: context,
        )) {
      return null;
    }
    return 1.0;
  }

  TravelBookNarrativeSlot? _narrativeSlotForGroup(
    List<String> group, {
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    if (!TravelBookMemoryCompositionPolicy.canShareNarrativeWithPhotoCount(
      group.length,
    )) {
      return null;
    }
    return switch (group.length) {
      1 =>
        _isLandscapeLike(photoMetrics[group.first]!.orientation)
            ? TravelBookNarrativeSlot.heroCaptionStory
            : TravelBookNarrativeSlot.storyWithPhoto,
      2 => TravelBookNarrativeSlot.duoCaption,
      _ => null,
    };
  }

  TravelBookMemoryLayoutDecision _resolvePhotoPage(
    List<String> ids, {
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, TravelBookMemoryLayoutDecision> cache,
    String? preferredLeadPhotoId,
  }) {
    // IDs are already de-duplicated and order-sensitive here. U+001F cannot be
    // produced by normal UUID/path identifiers and avoids ambiguous joins.
    // Hero identity participates in physical slot assignment, so it must also
    // participate in the request-local decision cache key.
    final key = '${ids.join('\u001f')}|hero:${preferredLeadPhotoId ?? '-'}';
    final cached = cache[key];
    if (cached != null) return cached;
    final resolved = _layoutDecision.resolve(
      photoIds: ids,
      photoMetrics: photoMetrics,
      // A composition choice changes page boundaries, not chronology. The
      // author can still explicitly reorder photos in a separate editor action.
      preserveOrder: true,
      preferredLeadPhotoId: preferredLeadPhotoId,
    );
    cache[key] = resolved;
    return resolved;
  }

  List<List<List<String>>> _candidateGroupings({
    required TravelBookEditorStepState step,
    required List<String> photoIds,
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    final bySignature = <String, List<List<String>>>{};

    void add(List<List<String>> groups) {
      final normalized = <List<String>>[
        for (final group in groups)
          if (group.isNotEmpty) List<String>.unmodifiable(group),
      ];
      if (normalized.expand((group) => group).length != photoIds.length) return;
      if (!_sameOrder(normalized.expand((group) => group).toList(), photoIds)) {
        return;
      }
      if (normalized.any((group) => group.length > 6)) return;
      bySignature.putIfAbsent(
        normalized.map((group) => group.length).join('+'),
        () => List<List<String>>.unmodifiable(normalized),
      );
    }

    add(_currentGrouping(step, allowedIds: photoIds.toSet()));
    add(
      _grouping.planAutomaticGroups(
        orderedPhotoIds: photoIds,
        photoMetrics: photoMetrics,
      ),
    );

    // Vary the first page boundary and let the production grouping engine plan
    // the tail. These are *photo-page boundary* alternatives (for example 1+3,
    // 2+2, 3+1 or 4 for four photos), not permission to place that many photos
    // beside prose. Narrative surfaces are independently capped by
    // TravelBookMemoryCompositionPolicy.maxNarrativePhotosPerPage (currently 2).
    // Keeping the two concepts separate lets the editor expose rich multi-page
    // compositions without ever violating the one/two-photo narrative rule.
    final maxFirst = photoIds.length < 6 ? photoIds.length : 6;
    for (var firstSize = 1; firstSize <= maxFirst; firstSize++) {
      final first = photoIds.sublist(0, firstSize);
      final remaining = photoIds.sublist(firstSize);
      final tail = remaining.isEmpty
          ? const <List<String>>[]
          : _grouping.planAutomaticGroups(
              orderedPhotoIds: remaining,
              photoMetrics: photoMetrics,
            );
      add(<List<String>>[first, ...tail]);
    }

    return List<List<List<String>>>.unmodifiable(bySignature.values);
  }

  List<List<String>> _currentGrouping(
    TravelBookEditorStepState step, {
    required Set<String> allowedIds,
  }) {
    final seen = <String>{};
    return <List<String>>[
      for (final group in step.pageGroups)
        if (group.photoIds.any((id) => allowedIds.contains(id)))
          <String>[
            for (final id in group.photoIds)
              if (allowedIds.contains(id) && seen.add(id)) id,
          ],
    ];
  }

  String? _heroForGroup(
    TravelBookEditorStepState step,
    List<String> orderedPhotoIds,
  ) {
    for (final group in step.pageGroups) {
      if (!_sameOrder(group.photoIds, orderedPhotoIds)) continue;
      final hero = group.heroPhotoIdOverride?.trim();
      if (hero != null && hero.isNotEmpty && orderedPhotoIds.contains(hero)) {
        return hero;
      }
      return null;
    }
    return null;
  }

  bool _sameGrouping(
    List<List<String>> candidate,
    List<TravelBookPhotoPageGroup> current,
  ) {
    final currentNonEmpty = [
      for (final group in current)
        if (group.photoIds.isNotEmpty) group.photoIds,
    ];
    if (candidate.length != currentNonEmpty.length) return false;
    for (var index = 0; index < candidate.length; index++) {
      if (!_sameOrder(candidate[index], currentNonEmpty[index])) return false;
    }
    return true;
  }

  String _optionSignature({
    required TravelBookNarrativePlacement narrativePlacement,
    required List<TravelBookMemoryCompositionPageOption> pages,
  }) {
    final prefix = switch (narrativePlacement) {
      TravelBookNarrativePlacement.automatic => 'A',
      TravelBookNarrativePlacement.shareWithFirstPhotoPage => 'S',
      TravelBookNarrativePlacement.separateTextPage => 'T',
    };
    return '$prefix:${pages.map((page) {
      final role = page.role.name;
      final photos = page.photoIds.join(',');
      final plan = page.layoutPlanId ?? '-';
      final metadata = page.showMetadata ? 'M1' : 'M0';
      final hero = page.heroPhotoId ?? '-';
      final scale = page.metadataScale.toStringAsFixed(2);
      return '$role[$photos]@$plan:H$hero:$metadata:S$scale';
    }).join('|')}';
  }

  int _compareOptions(
    TravelBookMemoryCompositionOption a,
    TravelBookMemoryCompositionOption b,
  ) {
    final score = a.score.compareTo(b.score);
    if (score != 0) return score;
    if (a.pageCount != b.pageCount) return a.pageCount.compareTo(b.pageCount);
    return a.id.compareTo(b.id);
  }

  TravelBookMemoryCompositionOption _prefer(
    TravelBookMemoryCompositionOption? current,
    TravelBookMemoryCompositionOption candidate,
  ) {
    if (current == null) return candidate;
    return _compareOptions(candidate, current) < 0 ? candidate : current;
  }

  bool _isLandscapeLike(PhotoOrientation value) {
    return value == PhotoOrientation.landscape ||
        value == PhotoOrientation.panorama;
  }

  List<String> _dedupe(Iterable<String> ids) {
    final seen = <String>{};
    return <String>[
      for (final id in ids)
        if (id.trim().isNotEmpty && seen.add(id)) id,
    ];
  }

  bool _sameOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }
}
