import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_generation_models.dart';
import 'travel_book_memory_layout_decision_service.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_photo_relevance_service.dart';

/// One explainable whole-book rhythm decision.
class TravelBookRhythmTraceEntry {
  final int pageIndex;
  final String memoryId;
  final String beforeSignature;
  final String afterSignature;
  final double geometryDelta;
  final double transitionCost;
  final bool userLocked;

  const TravelBookRhythmTraceEntry({
    required this.pageIndex,
    required this.memoryId,
    required this.beforeSignature,
    required this.afterSignature,
    required this.geometryDelta,
    required this.transitionCost,
    required this.userLocked,
  });
}

class TravelBookPageRhythmOptimizerResult {
  final List<GeneratedTravelBookPage> pages;
  final List<TravelBookRhythmTraceEntry> trace;
  final int adjustedPageCount;
  final double totalCost;

  const TravelBookPageRhythmOptimizerResult({
    required this.pages,
    required this.trace,
    required this.adjustedPageCount,
    required this.totalCost,
  });
}

/// Whole-book sequence optimizer for adaptive memory photo pages.
///
/// Page-local geometry is solved first. This second pass uses a bounded beam
/// search to choose among only *near-quality* compatible variants, so the book
/// develops a deliberate editorial rhythm without sacrificing no-crop geometry
/// or silently replacing explicit author choices.
///
/// Important constraints:
/// - photo order never changes here;
/// - a [PhotoLayoutBlock.userLocked] page is immutable;
/// - candidate geometry may be only slightly worse than the page-local optimum;
/// - text/story pages remain byte-for-byte equivalent and act as breathing
///   points in the visual sequence;
/// - the algorithm is deterministic (stable sort + stage-local ordinal tie break).
class TravelBookPageRhythmOptimizer {
  final TravelBookMemoryLayoutSolver _layoutSolver;
  final TravelBookMemoryLayoutDecisionService _layoutDecision;

  const TravelBookPageRhythmOptimizer({
    TravelBookMemoryLayoutSolver layoutSolver =
        const TravelBookMemoryLayoutSolver(),
    TravelBookMemoryLayoutDecisionService layoutDecision =
        const TravelBookMemoryLayoutDecisionService(),
  }) : _layoutSolver = layoutSolver,
       _layoutDecision = layoutDecision;

  static const int _beamWidth = 20;
  static const double _absoluteGeometrySlack = 0.62;
  static const double _relativeGeometrySlack = 0.16;

  TravelBookPageRhythmOptimizerResult optimize({
    required List<GeneratedTravelBookPage> pages,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoRelevanceMetrics> relevance =
        const <String, PhotoRelevanceMetrics>{},
  }) {
    if (pages.isEmpty) {
      return const TravelBookPageRhythmOptimizerResult(
        pages: <GeneratedTravelBookPage>[],
        trace: <TravelBookRhythmTraceEntry>[],
        adjustedPageCount: 0,
        totalCost: 0,
      );
    }

    var beam = <_RhythmPath>[_RhythmPath.empty()];
    for (var pageIndex = 0; pageIndex < pages.length; pageIndex++) {
      final page = pages[pageIndex];
      final options = _optionsForPage(
        page,
        photoMetrics: photoMetrics,
        relevance: relevance,
      );
      final expanded = <_RhythmPath>[];
      var deterministicOrdinal = 0;
      for (final path in beam) {
        for (final option in options) {
          final transition = _transitionCost(path.state, option);
          expanded.add(
            path.append(
              option,
              transitionCost: transition,
              deterministicOrdinal: deterministicOrdinal++,
            ),
          );
        }
      }
      expanded.sort(_comparePaths);
      beam = expanded.length <= _beamWidth
          ? expanded
          : expanded.sublist(0, _beamWidth);
    }

    final best = beam.first;
    final choices = best.materialize();
    var adjusted = 0;
    final trace = <TravelBookRhythmTraceEntry>[];
    for (var index = 0; index < choices.length; index++) {
      final choice = choices[index];
      final option = choice.option;
      final before = pages[index];
      if (_signature(before.spec) != _signature(option.page.spec) ||
          _layoutDebugLabel(before.spec) !=
              _layoutDebugLabel(option.page.spec)) {
        adjusted += 1;
      }
      trace.add(
        TravelBookRhythmTraceEntry(
          pageIndex: index,
          memoryId: option.page.memoryId ?? '',
          beforeSignature: _signature(before.spec),
          afterSignature: _signature(option.page.spec),
          geometryDelta: option.geometryDelta,
          transitionCost: choice.transitionCost,
          userLocked: option.userLocked,
        ),
      );
    }

    return TravelBookPageRhythmOptimizerResult(
      pages: List<GeneratedTravelBookPage>.unmodifiable(
        <GeneratedTravelBookPage>[
          for (final choice in choices) choice.option.page,
        ],
      ),
      trace: List<TravelBookRhythmTraceEntry>.unmodifiable(trace),
      adjustedPageCount: adjusted,
      totalCost: best.cost,
    );
  }

  List<_RhythmOption> _optionsForPage(
    GeneratedTravelBookPage page, {
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> relevance,
  }) {
    final photos = _photosIn(page.spec);
    final persisted = _photoLayoutIn(page.spec);
    if (photos.length < 2 ||
        photos.length > 6 ||
        persisted?.userLocked == true) {
      return <_RhythmOption>[
        _RhythmOption.fixed(page, userLocked: persisted?.userLocked == true),
      ];
    }

    final ratios = <double>[];
    for (final photo in photos) {
      final metrics = photoMetrics[photo.photoId];
      final ratio = metrics?.aspectRatio ?? photo.aspectRatio;
      if (!ratio.isFinite || ratio <= 0) {
        return <_RhythmOption>[_RhythmOption.fixed(page)];
      }
      ratios.add(ratio);
    }

    // Sequence variety must never promote a mathematically valid but
    // editorially illegible sliver. Use the same compatibility gate exposed to
    // the editor/automatic decision service; it preserves one least-bad valid
    // fallback only when an extreme source set has no stronger arrangement.
    final plans = _layoutSolver.compatiblePlans(aspectRatios: ratios);
    if (plans.isEmpty) return <_RhythmOption>[_RhythmOption.fixed(page)];
    final photoIds = <String>[for (final photo in photos) photo.photoId];
    final scored = <_ScoredRhythmPlan>[
      for (final plan in plans)
        _ScoredRhythmPlan(
          plan: plan,
          qualityCost: _layoutDecision.scorePlan(
            orderedPhotoIds: photoIds,
            plan: plan,
            photoMetrics: photoMetrics,
            relevance: relevance,
          ),
        ),
    ];
    final bestQuality = scored
        .map((entry) => entry.qualityCost)
        .reduce((a, b) => a < b ? a : b);
    final allowedDelta =
        _absoluteGeometrySlack + (bestQuality.abs() * _relativeGeometrySlack);

    final options = <_RhythmOption>[];
    for (final scoredPlan in scored) {
      final plan = scoredPlan.plan;
      final delta = scoredPlan.qualityCost - bestQuality;
      if (delta > allowedDelta + 1e-9) continue;
      options.add(
        _RhythmOption(
          page: _withPlan(page, plan),
          geometryDelta: delta < 0 ? 0 : delta,
          userLocked: false,
          photoCount: photos.length,
          variant: plan.variant,
          layoutDebugLabel: plan.debugLabel,
        ),
      );
    }

    // Persisted geometry is normally solver-produced and therefore represented
    // above. Keep the original page as an explicit fallback so migrations or a
    // future solver-version change can never make sequence optimization drop a
    // valid existing layout.
    final persistedLabel = persisted?.debugLabel;
    final alreadyPresent =
        persistedLabel != null &&
        options.any((option) => option.layoutDebugLabel == persistedLabel);
    if (!alreadyPresent) {
      options.add(
        _RhythmOption(
          page: page,
          geometryDelta: 0,
          userLocked: false,
          photoCount: photos.length,
          variant: page.spec.layoutVariant,
          layoutDebugLabel: persistedLabel ?? 'persisted_fallback',
        ),
      );
    }

    options.sort((a, b) {
      final byCost = a.geometryDelta.compareTo(b.geometryDelta);
      if (byCost != 0) return byCost;
      return a.stableKey.compareTo(b.stableKey);
    });
    return List<_RhythmOption>.unmodifiable(options);
  }

  double _transitionCost(_RhythmState state, _RhythmOption option) {
    // Geometry remains the dominant quality gate. Rhythm can choose only from
    // the near-quality candidate set above and then pays the small delta here.
    var cost = option.geometryDelta * 0.88;
    final signature = option.signature;

    if (!option.isPhotoComposition) {
      // Narrative pages deliberately create breathing room between dense photo
      // compositions. They are not modified but receive no repetition cost.
      return cost;
    }

    if (signature == state.lastSignature) {
      final nextStreak = state.exactSignatureStreak + 1;
      cost += switch (nextStreak) {
        2 => 0.16,
        3 => 0.62,
        4 => 1.18,
        _ => 1.72 + ((nextStreak - 5) * 0.28),
      };
    }

    // ABAB mechanical alternation is nearly as noticeable as exact repeats.
    if (state.secondLastSignature != null &&
        signature == state.secondLastSignature &&
        signature != state.lastSignature) {
      cost += 0.14;
    }

    final dense = option.photoCount >= 4;
    if (dense && state.densePhotoStreak >= 2) {
      cost += 0.38 + ((state.densePhotoStreak - 2) * 0.16);
    }

    final hero = _isHeroVariant(option.variant);
    if (hero && state.heroStreak >= 2) {
      cost += 0.46 + ((state.heroStreak - 2) * 0.20);
    }

    final family = _familyKey(option.page.spec, option.photoCount);
    if (family == state.lastFamily) {
      final nextFamilyStreak = state.familyStreak + 1;
      if (nextFamilyStreak >= 3) {
        cost += 0.18 + ((nextFamilyStreak - 3) * 0.10);
      }
    }

    // Prefer a deliberate variant change over repeatedly using the exact same
    // geometry label even when multiple labels share a public enum variant.
    if (option.layoutDebugLabel == state.lastLayoutDebugLabel &&
        state.lastLayoutDebugLabel != null) {
      cost += state.exactLayoutStreak >= 2 ? 0.34 : 0.08;
    }

    return cost;
  }

  GeneratedTravelBookPage _withPlan(
    GeneratedTravelBookPage page,
    TravelBookPhotoLayoutPlan plan,
  ) {
    final photos = _photosIn(page.spec);
    if (photos.length != plan.rects.length) return page;
    final blocks = <TravelBookBlockSpec>[
      for (final block in page.spec.blocks)
        if (block is! PhotoLayoutBlock) block,
      PhotoLayoutBlock(
        solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
        planId: _layoutSolver.planIdFor(plan),
        stageAspectRatio: plan.stageAspectRatio,
        debugLabel: plan.debugLabel,
        totalCost: plan.totalCost,
        rects: <PhotoLayoutRectSpec>[
          for (var index = 0; index < plan.rects.length; index++)
            PhotoLayoutRectSpec(
              slot: photos[index].slot,
              left: plan.rects[index].left,
              top: plan.rects[index].top,
              width: plan.rects[index].width,
              height: plan.rects[index].height,
            ),
        ],
      ),
    ];
    return GeneratedTravelBookPage(
      memoryId: page.memoryId,
      isManual: page.isManual,
      spec: TravelBookPageSpec(
        pageKind: page.spec.pageKind,
        templateId: page.spec.templateId,
        layoutVariant: plan.variant,
        blocks: List<TravelBookBlockSpec>.unmodifiable(blocks),
      ),
    );
  }

  List<PhotoBlock> _photosIn(TravelBookPageSpec spec) {
    final photos = <PhotoBlock>[];
    for (final block in spec.blocks) {
      if (block is PhotoBlock) {
        photos.add(block);
      } else if (block is PhotoGridBlock) {
        photos.addAll(block.photos);
      }
    }
    photos.sort((a, b) => a.slot.compareTo(b.slot));
    return photos;
  }

  PhotoLayoutBlock? _photoLayoutIn(TravelBookPageSpec spec) {
    for (final block in spec.blocks) {
      if (block is PhotoLayoutBlock) return block;
    }
    return null;
  }

  String? _layoutDebugLabel(TravelBookPageSpec spec) =>
      _photoLayoutIn(spec)?.debugLabel;

  String _signature(TravelBookPageSpec spec) =>
      '${spec.templateId.name}:${spec.layoutVariant?.name ?? 'default'}';

  String _familyKey(TravelBookPageSpec spec, int photoCount) {
    if (photoCount <= 0) return 'narrative';
    if (photoCount == 1) return 'single';
    if (photoCount == 2) return 'duo';
    if (photoCount == 3) return 'trio';
    return 'dense';
  }

  bool _isHeroVariant(TravelBookLayoutVariant? variant) => switch (variant) {
    TravelBookLayoutVariant.trioHeroLeft ||
    TravelBookLayoutVariant.trioHeroTop ||
    TravelBookLayoutVariant.quadHeroTop ||
    TravelBookLayoutVariant.quadHeroPlus3 => true,
    _ => false,
  };

  int _comparePaths(_RhythmPath a, _RhythmPath b) {
    final byCost = a.cost.compareTo(b.cost);
    if (byCost != 0) return byCost;
    // Expansion order is deterministic because the previous beam and every
    // page's option set are both deterministically sorted. A stage-local
    // ordinal is therefore a stable tie-break without copying a growing path
    // string into every beam node.
    return a.deterministicOrdinal.compareTo(b.deterministicOrdinal);
  }
}

class _ScoredRhythmPlan {
  final TravelBookPhotoLayoutPlan plan;
  final double qualityCost;

  const _ScoredRhythmPlan({required this.plan, required this.qualityCost});
}

class _RhythmOption {
  final GeneratedTravelBookPage page;
  final double geometryDelta;
  final bool userLocked;
  final int photoCount;
  final TravelBookLayoutVariant? variant;
  final String layoutDebugLabel;

  const _RhythmOption({
    required this.page,
    required this.geometryDelta,
    required this.userLocked,
    required this.photoCount,
    required this.variant,
    required this.layoutDebugLabel,
  });

  factory _RhythmOption.fixed(
    GeneratedTravelBookPage page, {
    bool userLocked = false,
  }) {
    final photos = <PhotoBlock>[];
    PhotoLayoutBlock? layout;
    for (final block in page.spec.blocks) {
      if (block is PhotoBlock) photos.add(block);
      if (block is PhotoGridBlock) photos.addAll(block.photos);
      if (block is PhotoLayoutBlock) layout = block;
    }
    return _RhythmOption(
      page: page,
      geometryDelta: 0,
      userLocked: userLocked,
      photoCount: photos.length,
      variant: page.spec.layoutVariant,
      layoutDebugLabel: layout?.debugLabel ?? 'fixed',
    );
  }

  bool get isPhotoComposition => photoCount > 0;

  String get signature =>
      '${page.spec.templateId.name}:${page.spec.layoutVariant?.name ?? 'default'}';

  String get stableKey => '$signature:$layoutDebugLabel';
}

class _RhythmState {
  final String? lastSignature;
  final String? secondLastSignature;
  final int exactSignatureStreak;
  final int densePhotoStreak;
  final int heroStreak;
  final String? lastFamily;
  final int familyStreak;
  final String? lastLayoutDebugLabel;
  final int exactLayoutStreak;

  const _RhythmState({
    this.lastSignature,
    this.secondLastSignature,
    this.exactSignatureStreak = 0,
    this.densePhotoStreak = 0,
    this.heroStreak = 0,
    this.lastFamily,
    this.familyStreak = 0,
    this.lastLayoutDebugLabel,
    this.exactLayoutStreak = 0,
  });

  _RhythmState append(_RhythmOption option) {
    if (!option.isPhotoComposition) {
      return _RhythmState(
        lastSignature: option.signature,
        secondLastSignature: lastSignature,
        exactSignatureStreak: option.signature == lastSignature
            ? exactSignatureStreak + 1
            : 1,
      );
    }

    final signature = option.signature;
    final dense = option.photoCount >= 4;
    final hero = switch (option.variant) {
      TravelBookLayoutVariant.trioHeroLeft ||
      TravelBookLayoutVariant.trioHeroTop ||
      TravelBookLayoutVariant.quadHeroTop ||
      TravelBookLayoutVariant.quadHeroPlus3 => true,
      _ => false,
    };
    final family = option.photoCount == 1
        ? 'single'
        : option.photoCount == 2
        ? 'duo'
        : option.photoCount == 3
        ? 'trio'
        : 'dense';
    return _RhythmState(
      lastSignature: signature,
      secondLastSignature: lastSignature,
      exactSignatureStreak: signature == lastSignature
          ? exactSignatureStreak + 1
          : 1,
      densePhotoStreak: dense ? densePhotoStreak + 1 : 0,
      heroStreak: hero ? heroStreak + 1 : 0,
      lastFamily: family,
      familyStreak: family == lastFamily ? familyStreak + 1 : 1,
      lastLayoutDebugLabel: option.layoutDebugLabel,
      exactLayoutStreak: option.layoutDebugLabel == lastLayoutDebugLabel
          ? exactLayoutStreak + 1
          : 1,
    );
  }
}

class _RhythmChoice {
  final _RhythmOption option;
  final double transitionCost;

  const _RhythmChoice({required this.option, required this.transitionCost});
}

/// Persistent beam node.
///
/// Older code copied the complete option list, complete transition-cost list,
/// and an ever-growing path string for *every* beam expansion. For a long book
/// that made each append O(pageIndex) and turned the bounded beam into an
/// avoidable quadratic allocation pattern. A node now stores only its parent
/// and the one choice added at this stage; only the winning path is
/// materialized once at the end.
class _RhythmPath {
  final _RhythmPath? parent;
  final _RhythmChoice? choice;
  final _RhythmState state;
  final double cost;
  final int deterministicOrdinal;

  const _RhythmPath({
    required this.parent,
    required this.choice,
    required this.state,
    required this.cost,
    required this.deterministicOrdinal,
  });

  factory _RhythmPath.empty() => const _RhythmPath(
    parent: null,
    choice: null,
    state: _RhythmState(),
    cost: 0,
    deterministicOrdinal: 0,
  );

  _RhythmPath append(
    _RhythmOption option, {
    required double transitionCost,
    required int deterministicOrdinal,
  }) {
    return _RhythmPath(
      parent: this,
      choice: _RhythmChoice(option: option, transitionCost: transitionCost),
      state: state.append(option),
      cost: cost + transitionCost,
      deterministicOrdinal: deterministicOrdinal,
    );
  }

  List<_RhythmChoice> materialize() {
    final reversed = <_RhythmChoice>[];
    _RhythmPath? cursor = this;
    while (cursor != null) {
      final value = cursor.choice;
      if (value != null) reversed.add(value);
      cursor = cursor.parent;
    }
    return List<_RhythmChoice>.unmodifiable(reversed.reversed);
  }
}
