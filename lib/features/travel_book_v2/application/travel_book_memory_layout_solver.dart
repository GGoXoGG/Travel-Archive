import 'dart:math' as math;

import '../domain/travel_book_types.dart';
import 'travel_book_memory_composition_policy.dart';
import 'travel_book_photo_stage_geometry_service.dart';

/// A normalized rectangle inside the photo stage of a memory page.
///
/// Coordinates are expressed in the `[0, 1]` range so preview and PDF can
/// consume the exact same geometry at different physical sizes.
class TravelBookNormalizedRect {
  final double left;
  final double top;
  final double width;
  final double height;

  const TravelBookNormalizedRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  double get right => left + width;
  double get bottom => top + height;
  double get area => width * height;

  bool get isValid =>
      left.isFinite &&
      top.isFinite &&
      width.isFinite &&
      height.isFinite &&
      left >= -1e-9 &&
      top >= -1e-9 &&
      width > 0 &&
      height > 0 &&
      right <= 1.0000001 &&
      bottom <= 1.0000001;
}

/// Immutable photo geometry selected for one memory page.
///
/// The solver creates the actual photo rectangles at the photos' native aspect
/// ratios. This is intentionally different from putting `BoxFit.contain` into
/// arbitrary fixed cells: blank space may exist *around the composition*, but
/// there is no artificial letterbox inside a photo slot.
class TravelBookPhotoLayoutPlan {
  final TravelBookLayoutVariant? variant;

  /// Physical width / height ratio of the normalized photo stage.
  ///
  /// This is persisted with the resolved geometry. It is allowed to differ
  /// from the solver's target stage ratio after the composition is tightened
  /// to its occupied bounds, which removes accidental outer letterboxing while
  /// preserving every source photo's exact aspect ratio.
  final double stageAspectRatio;

  final List<TravelBookNormalizedRect> rects;
  final double usedAreaRatio;
  final double balancePenalty;
  final double smallPhotoPenalty;
  final double edgeWastePenalty;
  final double totalCost;
  final String debugLabel;

  const TravelBookPhotoLayoutPlan({
    required this.variant,
    required this.stageAspectRatio,
    required this.rects,
    required this.usedAreaRatio,
    required this.balancePenalty,
    required this.smallPhotoPenalty,
    required this.edgeWastePenalty,
    required this.totalCost,
    required this.debugLabel,
  });

  bool get isValid =>
      stageAspectRatio.isFinite &&
      stageAspectRatio > 0 &&
      rects.isNotEmpty &&
      rects.every((rect) => rect.isValid);
}

/// Deterministic, no-crop layout solver for 1-6 memory photos.
///
/// The solver deliberately uses a small family of editorial arrangements and
/// scores their geometry instead of maintaining dozens of brittle templates.
/// This follows the same broad principle used by modern auto-layout systems:
/// enumerate valid arrangements, reject constraint violations, then rank the
/// remaining candidates by space efficiency and visual balance.
class TravelBookMemoryLayoutSolver {
  /// Physical capacity of one adaptive memory-photo stage. Pagination owns
  /// selections above this limit; the solver must never truncate them.
  static const int maxPhotosPerPage =
      TravelBookMemoryCompositionPolicy.maxPhotosPerPage;

  /// Increment only when persisted normalized geometry semantics change.
  static const int currentSolverVersion = 4;

  static const double defaultStageAspectRatio = 1.46;
  static const double _gap = 0.018;
  static const double _epsilon = 1e-9;

  const TravelBookMemoryLayoutSolver();

  /// Durable identifier for one exact physical arrangement.
  ///
  /// Version 4 fingerprints the *resolved geometry*, not only [debugLabel].
  /// This matters when the file behind a stable photo id changes orientation or
  /// dimensions: the same topology label can then resolve to different physical
  /// rectangles. Treating both as the same exact lock would silently rewrite an
  /// author's layout. Older versioned ids therefore fail exact matching and are
  /// safely downgraded to their broader variant by the author-intent normalizer.
  /// Unversioned ids remain accepted only as a legacy topology migration path.
  String planIdFor(TravelBookPhotoLayoutPlan plan) {
    final geometry = <String>[
      _quantized(plan.stageAspectRatio),
      for (final rect in plan.rects)
        '${_quantized(rect.left)},${_quantized(rect.top)},'
            '${_quantized(rect.width)},${_quantized(rect.height)}',
    ].join(';');
    return 'v$currentSolverVersion:${plan.debugLabel}:$geometry';
  }

  /// Whether [planId] represents a current-version exact physical lock.
  ///
  /// Unversioned ids are still understood by [matchesPlanId] as a narrow
  /// legacy topology migration aid, but they are never safe to persist as an
  /// exact author lock because they do not fingerprint geometry.
  bool isCurrentExactPlanId(String? planId) {
    final normalized = planId?.trim();
    if (normalized == null || normalized.isEmpty) return false;
    final prefix = 'v$currentSolverVersion:';
    if (!normalized.startsWith(prefix)) return false;
    final labelStart = prefix.length;
    final geometrySeparator = normalized.indexOf(':', labelStart);
    if (geometrySeparator <= labelStart ||
        geometrySeparator >= normalized.length - 1) {
      return false;
    }

    // Do not mistake an arbitrary `vN:label:anything` string for a durable
    // geometry lock. A current exact id contains one positive quantized stage
    // ratio followed by 1-6 quantized normalized rectangles. This lightweight
    // structural validation keeps migration/persistence code fail-closed even
    // before media-specific [matchesPlanId] validation is possible.
    final geometry = normalized.substring(geometrySeparator + 1);
    final tokens = geometry.split(';');
    if (tokens.length < 2 || tokens.length > maxPhotosPerPage + 1) {
      return false;
    }
    final stage = int.tryParse(tokens.first);
    if (stage == null || stage <= 0) return false;

    for (final token in tokens.skip(1)) {
      final values = token.split(',');
      if (values.length != 4) return false;
      final left = int.tryParse(values[0]);
      final top = int.tryParse(values[1]);
      final width = int.tryParse(values[2]);
      final height = int.tryParse(values[3]);
      if (left == null ||
          top == null ||
          width == null ||
          height == null ||
          left < 0 ||
          top < 0 ||
          width <= 0 ||
          height <= 0 ||
          left + width > 1000001 ||
          top + height > 1000001) {
        return false;
      }
    }
    return true;
  }

  bool matchesPlanId(TravelBookPhotoLayoutPlan plan, String? planId) {
    final normalized = planId?.trim();
    if (normalized == null || normalized.isEmpty) return false;
    if (!normalized.startsWith('v')) return plan.debugLabel == normalized;
    final separator = normalized.indexOf(':');
    if (separator <= 1 || separator >= normalized.length - 1) return false;
    final version = int.tryParse(normalized.substring(1, separator));
    if (version != currentSolverVersion) return false;
    return planIdFor(plan) == normalized;
  }

  String _quantized(double value) {
    if (!value.isFinite) return 'invalid';
    // Six decimal places are far below a printable pixel at our page sizes yet
    // make the persisted id stable against irrelevant floating-point noise.
    return (value * 1000000).round().toString();
  }

  /// Runtime-compatible subset of [candidatePlans].
  ///
  /// Geometry can be mathematically valid yet still be a weak *choice* for an
  /// editor. Runtime/migration code nevertheless needs one deterministic
  /// no-crop fallback for extreme media sets, otherwise an old but renderable
  /// page could become impossible to recover. Editor surfaces must use
  /// [editorCompatiblePlans], which is deliberately stricter and never exposes
  /// that emergency fallback as a user-selectable layout.
  List<TravelBookPhotoLayoutPlan> compatiblePlans({
    required List<double> aspectRatios,
    double stageAspectRatio = defaultStageAspectRatio,
  }) {
    final candidates = candidatePlans(
      aspectRatios: aspectRatios,
      stageAspectRatio: stageAspectRatio,
    );
    if (candidates.isEmpty) return const <TravelBookPhotoLayoutPlan>[];
    final eligible = candidates
        .where((plan) => isPlanEditoriallyUsable(plan))
        .toList(growable: false);
    if (eligible.isNotEmpty) {
      return List<TravelBookPhotoLayoutPlan>.unmodifiable(eligible);
    }
    final sorted = List<TravelBookPhotoLayoutPlan>.from(candidates)
      ..sort(_comparePlans);
    return List<TravelBookPhotoLayoutPlan>.unmodifiable(
      <TravelBookPhotoLayoutPlan>[sorted.first],
    );
  }

  /// Strict editor-facing plans.
  ///
  /// Unlike [compatiblePlans], this returns an empty list when every valid
  /// geometry contains an editorially unacceptable sliver/tiny tile. The
  /// automatic engine can still render the deterministic runtime fallback, but
  /// the UI must never advertise a layout that violates the product promise
  /// that users only see genuinely compatible choices.
  List<TravelBookPhotoLayoutPlan> editorCompatiblePlans({
    required List<double> aspectRatios,
    double stageAspectRatio = defaultStageAspectRatio,
  }) {
    final candidates = candidatePlans(
      aspectRatios: aspectRatios,
      stageAspectRatio: stageAspectRatio,
    );
    return List<TravelBookPhotoLayoutPlan>.unmodifiable(
      candidates.where(isPlanEditoriallyUsable),
    );
  }

  /// Whether slot zero is physically dominant enough to represent an explicit
  /// author-selected hero photo.
  ///
  /// Merely moving a photo to slot zero is not sufficient: balanced grids and
  /// some adaptive partitions can make another slot equally large or larger.
  /// Hero intent therefore has its own physical constraint shared by editor,
  /// migration and production composition.
  bool isLeadSlotDominant(
    TravelBookPhotoLayoutPlan plan, {
    double minimumAreaRatio = 1.08,
  }) {
    if (!plan.isValid || plan.rects.isEmpty) return false;
    if (plan.rects.length == 1) return true;
    final leadArea = plan.rects.first.area;
    var largestOther = 0.0;
    for (final rect in plan.rects.skip(1)) {
      if (rect.area > largestOther) largestOther = rect.area;
    }
    if (largestOther <= _epsilon) return true;
    return leadArea + _epsilon >= largestOther * minimumAreaRatio;
  }

  /// Strict editor-facing plans where the first photo is a genuine dominant
  /// visual. The caller supplies aspect ratios in hero-promoted order.
  List<TravelBookPhotoLayoutPlan> editorHeroCompatiblePlans({
    required List<double> aspectRatios,
    double stageAspectRatio = defaultStageAspectRatio,
    TravelBookLayoutVariant? variant,
  }) {
    return List<TravelBookPhotoLayoutPlan>.unmodifiable(
      editorCompatiblePlans(
        aspectRatios: aspectRatios,
        stageAspectRatio: stageAspectRatio,
      ).where(
        (plan) =>
            isLeadSlotDominant(plan) &&
            (variant == null || plan.variant == variant),
      ),
    );
  }

  bool isPlanEditoriallyUsable(TravelBookPhotoLayoutPlan plan) {
    if (!plan.isValid) return false;
    final count = plan.rects.length;
    final minShortDimension = switch (count) {
      <= 1 => 0.10,
      2 => 0.18,
      3 => 0.145,
      4 => 0.12,
      5 => 0.095,
      _ => 0.082,
    };
    final minAreaShare = switch (count) {
      <= 1 => 0.08,
      2 => 0.14,
      3 => 0.085,
      4 => 0.060,
      5 => 0.043,
      _ => 0.034,
    };

    // Judge legibility in the *printed frame*, not in the plan's own local
    // coordinate system. The solver intentionally tightens the stage around
    // exact-ratio media, so an extreme panorama can produce a valid 30:1
    // stage whose local rect is 1x1. Treating that local height as `1.0` makes
    // a visually tiny strip look perfectly legible even though the renderer
    // later fits the 30:1 stage inside the canonical 1.46:1 book frame.
    //
    // Normalize the physical frame to height=1 and width=1.46, exactly as the
    // preview/PDF adapters do when they contain the resolved stage. This keeps
    // editor compatibility tied to what the author will actually see on paper
    // and prevents ultra-wide/tall emergency layouts from leaking into the UI.
    final stageAspectRatio = plan.stageAspectRatio;
    if (!stageAspectRatio.isFinite || stageAspectRatio <= 0) return false;
    final fittedStage = const TravelBookPhotoStageGeometryService().fit(
      availableWidth: defaultStageAspectRatio,
      availableHeight: 1.0,
      stageAspectRatio: stageAspectRatio,
    );
    final frameArea = defaultStageAspectRatio;

    for (final rect in plan.rects) {
      final physicalWidth = rect.width * fittedStage.width;
      final physicalHeight = rect.height * fittedStage.height;
      final shortDimension = math.min(physicalWidth, physicalHeight);
      if (!shortDimension.isFinite || shortDimension < minShortDimension) {
        return false;
      }
      final frameAreaShare = (physicalWidth * physicalHeight) / frameArea;
      if (!frameAreaShare.isFinite || frameAreaShare < minAreaShare) {
        return false;
      }
    }
    return true;
  }

  TravelBookPhotoLayoutPlan solve({
    required List<double> aspectRatios,
    TravelBookLayoutVariant? preferredVariant,
    double stageAspectRatio = defaultStageAspectRatio,
  }) {
    _validatePhotoCount(aspectRatios);
    _validateStageAspectRatio(stageAspectRatio);
    if (aspectRatios.isEmpty) {
      throw ArgumentError.value(
        aspectRatios,
        'aspectRatios',
        'At least one photo aspect ratio is required.',
      );
    }
    _validateAspectRatios(aspectRatios);
    final candidates = candidatePlans(
      aspectRatios: aspectRatios,
      stageAspectRatio: stageAspectRatio,
    );
    if (candidates.isEmpty) {
      throw StateError('No valid memory photo layouts were generated.');
    }

    final preferred = preferredVariant == null
        ? const <TravelBookPhotoLayoutPlan>[]
        : candidates
              .where((candidate) => candidate.variant == preferredVariant)
              .toList(growable: false);
    if (preferred.isNotEmpty) {
      return preferred.reduce(
        (best, next) => next.totalCost < best.totalCost ? next : best,
      );
    }

    return candidates.reduce(
      (best, next) => next.totalCost < best.totalCost ? next : best,
    );
  }

  /// Returns only variants that can produce valid no-crop geometry for the
  /// supplied media. This is the engine/editor contract used to avoid showing
  /// impossible layout choices in the editor.
  List<TravelBookLayoutVariant> compatibleVariants({
    required List<double> aspectRatios,
    double stageAspectRatio = defaultStageAspectRatio,
  }) {
    final seen = <TravelBookLayoutVariant>{};
    final result = <TravelBookLayoutVariant>[];
    for (final plan in editorCompatiblePlans(
      aspectRatios: aspectRatios,
      stageAspectRatio: stageAspectRatio,
    )) {
      final variant = plan.variant;
      if (variant != null && seen.add(variant)) result.add(variant);
    }
    return List<TravelBookLayoutVariant>.unmodifiable(result);
  }

  /// Whether [variant] is safe to expose or preserve as broad author intent.
  ///
  /// This deliberately uses the strict editor subset rather than the runtime
  /// recovery subset. [compatiblePlans] may return one emergency no-crop plan
  /// for pathological media, but such a sliver/tiny-tile arrangement must not
  /// become a durable user-selectable layout lock.
  bool isVariantCompatible({
    required List<double> aspectRatios,
    required TravelBookLayoutVariant variant,
    double stageAspectRatio = defaultStageAspectRatio,
  }) {
    return editorCompatiblePlans(
      aspectRatios: aspectRatios,
      stageAspectRatio: stageAspectRatio,
    ).any((plan) => plan.variant == variant);
  }

  List<TravelBookPhotoLayoutPlan> candidatePlans({
    required List<double> aspectRatios,
    double stageAspectRatio = defaultStageAspectRatio,
  }) {
    if (aspectRatios.isEmpty) return const <TravelBookPhotoLayoutPlan>[];
    _validatePhotoCount(aspectRatios);
    _validateStageAspectRatio(stageAspectRatio);
    _validateAspectRatios(aspectRatios);
    final ratios = List<double>.unmodifiable(aspectRatios);

    final geometries = <_CandidateGeometry>[];
    if (ratios.length == 1) {
      geometries.add(
        _CandidateGeometry(
          variant: null,
          rects: _single(ratios.first, stageAspectRatio),
          label: 'single_contained',
        ),
      );
    } else if (ratios.length == 2) {
      geometries.addAll([
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.duoSideBySide,
          rects: _row(ratios, stageAspectRatio),
          label: 'duo_side_by_side',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.duoStacked,
          rects: _column(ratios, stageAspectRatio),
          label: 'duo_stacked',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.duoBalanced,
          rects: _balancedBinary(ratios, stageAspectRatio, firstShare: 0.5),
          label: 'duo_balanced',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.duoAsymmetric,
          rects: _balancedBinary(ratios, stageAspectRatio, firstShare: 0.62),
          label: 'duo_asymmetric',
        ),
      ]);
    } else if (ratios.length == 3) {
      geometries.addAll([
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.trioBalanced,
          rects: _row(ratios, stageAspectRatio),
          label: 'trio_balanced_row',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.trioHeroTop,
          rects: _heroTop(ratios, stageAspectRatio),
          label: 'trio_hero_top',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.trioHeroLeft,
          rects: _heroLeft(ratios, stageAspectRatio),
          label: 'trio_hero_left',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.trioTextAssist,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 1),
            ratios.sublist(1),
          ], stageAspectRatio),
          label: 'trio_text_assist',
        ),
      ]);
    } else if (ratios.length == 4) {
      geometries.addAll([
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadBalanced,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 2),
            ratios.sublist(2, 4),
          ], stageAspectRatio),
          label: 'quad_balanced_2x2',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadHeroPlus3,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 1),
            ratios.sublist(1, 4),
          ], stageAspectRatio),
          label: 'quad_hero_plus_3',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadDense,
          rects: _row(ratios, stageAspectRatio),
          label: 'quad_dense_row',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadCurated,
          rects: _heroLeft(ratios, stageAspectRatio),
          label: 'quad_curated_hero_left',
        ),
      ]);
    } else if (ratios.length == 5) {
      // Five-photo pages need more than one generic grid. In particular,
      // panorama + portrait mixes can lose a large amount of usable stage area
      // when forced into a single 3+2 partition. Keep the public variant set
      // stable for persisted projects, but enumerate several physical
      // arrangements underneath those variants and let the scorer choose.
      geometries.addAll([
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadDense,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 3),
            ratios.sublist(3, 5),
          ], stageAspectRatio),
          label: 'five_3_plus_2',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadCurated,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 2),
            ratios.sublist(2, 5),
          ], stageAspectRatio),
          label: 'five_2_plus_3',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadHeroTop,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 1),
            ratios.sublist(1, 3),
            ratios.sublist(3, 5),
          ], stageAspectRatio),
          label: 'five_hero_2_2',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadBalanced,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 2),
            ratios.sublist(2, 3),
            ratios.sublist(3, 5),
          ], stageAspectRatio),
          label: 'five_2_hero_2',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadHeroPlus3,
          rects: _heroTop(ratios, stageAspectRatio),
          label: 'five_hero_plus_4',
        ),
      ]);
    } else {
      geometries.addAll([
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadDense,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 3),
            ratios.sublist(3, 6),
          ], stageAspectRatio),
          label: 'six_3x2',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadBalanced,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 2),
            ratios.sublist(2, 4),
            ratios.sublist(4, 6),
          ], stageAspectRatio),
          label: 'six_2x3',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadHeroTop,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 1),
            ratios.sublist(1, 3),
            ratios.sublist(3, 6),
          ], stageAspectRatio),
          label: 'six_hero_2_3',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadHeroPlus3,
          rects: _rows(<List<double>>[
            ratios.sublist(0, 3),
            ratios.sublist(3, 5),
            ratios.sublist(5, 6),
          ], stageAspectRatio),
          label: 'six_3_2_hero',
        ),
        _CandidateGeometry(
          variant: TravelBookLayoutVariant.quadCurated,
          rects: _heroLeft(ratios, stageAspectRatio),
          label: 'six_hero_left_plus_5',
        ),
      ]);
    }

    // Enumerate a compact set of ordered row/column partitions in addition to
    // the named editorial families above. This closes the biggest quality gap
    // in mixed-orientation sets: a fixed handful of templates can be excellent
    // for common portrait/landscape combinations yet waste large regions for
    // uncommon panoramas or square-heavy groups. With at most six photos the
    // bounded partition space is tiny, deterministic, and cheap enough to score
    // exhaustively. Public variants remain stable for persistence/editor UI;
    // [debugLabel] identifies the exact physical arrangement.
    if (ratios.length >= 3) {
      geometries.addAll(_adaptivePartitionGeometries(ratios, stageAspectRatio));
    }

    final scored = <TravelBookPhotoLayoutPlan>[
      for (final geometry in geometries)
        if (_validGeometry(geometry.rects))
          _scoreGeometry(
            geometry,
            ratios: ratios,
            stageAspectRatio: stageAspectRatio,
          ),
    ];
    return _dedupePlans(scored);
  }

  List<_CandidateGeometry> _adaptivePartitionGeometries(
    List<double> ratios,
    double stageAspectRatio,
  ) {
    final result = <_CandidateGeometry>[];
    final partitions = _orderedPartitions(
      ratios.length,
      maxChunkSize: 4,
      maxGroups: 3,
    );
    for (final sizes in partitions) {
      if (sizes.length <= 1) continue;
      final groups = _groupsForPartition(ratios, sizes);
      result.add(
        _CandidateGeometry(
          variant: _variantForPartition(
            photoCount: ratios.length,
            sizes: sizes,
            columns: false,
          ),
          rects: _rows(groups, stageAspectRatio),
          label: 'adaptive_rows_${sizes.join('_')}',
        ),
      );
      result.add(
        _CandidateGeometry(
          variant: _variantForPartition(
            photoCount: ratios.length,
            sizes: sizes,
            columns: true,
          ),
          rects: _columns(groups, stageAspectRatio),
          label: 'adaptive_columns_${sizes.join('_')}',
        ),
      );
    }
    return result;
  }

  List<List<int>> _orderedPartitions(
    int count, {
    required int maxChunkSize,
    required int maxGroups,
  }) {
    final result = <List<int>>[];

    void visit(int remaining, List<int> current) {
      if (remaining == 0) {
        result.add(List<int>.unmodifiable(current));
        return;
      }
      if (current.length >= maxGroups) return;
      final maxSize = math.min(maxChunkSize, remaining);
      for (var size = 1; size <= maxSize; size++) {
        visit(remaining - size, <int>[...current, size]);
      }
    }

    visit(count, const <int>[]);
    return result;
  }

  List<List<double>> _groupsForPartition(List<double> ratios, List<int> sizes) {
    var cursor = 0;
    final groups = <List<double>>[];
    for (final size in sizes) {
      final end = cursor + size;
      groups.add(List<double>.unmodifiable(ratios.sublist(cursor, end)));
      cursor = end;
    }
    return groups;
  }

  TravelBookLayoutVariant _variantForPartition({
    required int photoCount,
    required List<int> sizes,
    required bool columns,
  }) {
    if (photoCount == 3) {
      if (sizes.first == 1) {
        return columns
            ? TravelBookLayoutVariant.trioHeroLeft
            : TravelBookLayoutVariant.trioHeroTop;
      }
      return sizes.length >= 2
          ? TravelBookLayoutVariant.trioBalanced
          : TravelBookLayoutVariant.trioTextAssist;
    }

    if (sizes.first == 1) {
      return columns
          ? TravelBookLayoutVariant.quadCurated
          : TravelBookLayoutVariant.quadHeroTop;
    }
    if (sizes.length >= 3) return TravelBookLayoutVariant.quadDense;
    return TravelBookLayoutVariant.quadBalanced;
  }

  TravelBookPhotoLayoutPlan _scoreGeometry(
    _CandidateGeometry geometry, {
    required List<double> ratios,
    required double stageAspectRatio,
  }) {
    final stageArea = stageAspectRatio;
    final photoAreas = <double>[];
    for (var index = 0; index < geometry.rects.length; index++) {
      final rect = geometry.rects[index];
      // Normalized x coordinates live in logical width 1 while physical stage
      // width is [stageAspectRatio]. Convert before measuring area.
      photoAreas.add(rect.area * stageAspectRatio);
    }
    final usedArea = photoAreas.fold<double>(0, (a, b) => a + b);
    final usedAreaRatio = (usedArea / stageArea).clamp(0.0, 1.0).toDouble();

    final mean =
        photoAreas.fold<double>(0, (a, b) => a + b) /
        math.max(1, photoAreas.length);
    final variance =
        photoAreas.fold<double>(0, (sum, area) {
          final delta = area - mean;
          return sum + (delta * delta);
        }) /
        math.max(1, photoAreas.length);
    final balancePenalty = mean <= _epsilon ? 1.0 : math.sqrt(variance) / mean;

    final smallestArea = photoAreas.reduce(math.min) / stageArea;
    final smallPhotoPenalty = smallestArea >= 0.11
        ? 0.0
        : (0.11 - smallestArea) * 5.5;

    final bounds = _boundsOf(geometry.rects);
    final edgeWaste = 1.0 - (bounds.width * bounds.height);
    final edgeWastePenalty = edgeWaste.clamp(0.0, 1.0).toDouble();

    final orientationPenalty = _orientationMismatchPenalty(
      geometry.variant,
      ratios,
    );
    final minimumDimensionPenalty = _minimumDimensionPenalty(
      geometry.rects,
      stageAspectRatio: stageAspectRatio,
    );
    final panoramaPenalty = _panoramaPlacementPenalty(
      geometry.rects,
      ratios,
      stageAspectRatio: stageAspectRatio,
    );
    final orphanWhitespacePenalty = _orphanWhitespacePenalty(geometry.rects);

    // Space efficiency dominates, then balance and minimum legibility. The
    // additional penalties prevent a mathematically dense layout from winning
    // when it produces a visually tiny strip, strands a panorama in a narrow
    // column, or leaves disconnected pockets of accidental whitespace.
    // Weights are intentionally stable and deterministic so regeneration does
    // not randomly shuffle the book between app launches.
    final totalCost =
        ((1.0 - usedAreaRatio) * 6.0) +
        (balancePenalty * 0.72) +
        smallPhotoPenalty +
        (edgeWastePenalty * 0.45) +
        (minimumDimensionPenalty * 1.15) +
        (panoramaPenalty * 1.35) +
        (orphanWhitespacePenalty * 0.55) +
        orientationPenalty;

    // Score against the target page stage, then persist a composition stage
    // tightened to the occupied photo envelope. Tightening does not crop or
    // distort any photo: both the normalized rectangles and stage aspect ratio
    // are transformed together, so each physical photo ratio is invariant.
    // This removes the fake white gutters that a fixed landscape stage creates
    // around portrait/square compositions while retaining the page-fit signal
    // used above for editorial ranking.
    final tightened = _tightenGeometry(
      geometry.rects,
      stageAspectRatio: stageAspectRatio,
    );

    return TravelBookPhotoLayoutPlan(
      variant: geometry.variant,
      stageAspectRatio: tightened.stageAspectRatio,
      rects: List<TravelBookNormalizedRect>.unmodifiable(tightened.rects),
      usedAreaRatio: usedAreaRatio,
      balancePenalty: balancePenalty,
      smallPhotoPenalty: smallPhotoPenalty,
      edgeWastePenalty: edgeWastePenalty,
      totalCost: totalCost,
      debugLabel: geometry.label,
    );
  }

  double _minimumDimensionPenalty(
    List<TravelBookNormalizedRect> rects, {
    required double stageAspectRatio,
  }) {
    var penalty = 0.0;
    for (final rect in rects) {
      // Physical normalized width is scaled by the stage aspect ratio. These
      // thresholds are not print DPI assumptions; they are readability guards
      // against sliver-like cells that are technically valid but editorially
      // unusable on a landscape page.
      final physicalWidth = rect.width * stageAspectRatio;
      final shortDimension = math.min(physicalWidth, rect.height);
      if (shortDimension < 0.19) {
        penalty += (0.19 - shortDimension) * 4.8;
      }
      if (rect.area < 0.055) {
        penalty += (0.055 - rect.area) * 5.0;
      }
    }
    return penalty;
  }

  double _panoramaPlacementPenalty(
    List<TravelBookNormalizedRect> rects,
    List<double> ratios, {
    required double stageAspectRatio,
  }) {
    var penalty = 0.0;
    for (
      var index = 0;
      index < math.min(rects.length, ratios.length);
      index++
    ) {
      final ratio = ratios[index];
      if (ratio < 2.0) continue;
      final rect = rects[index];
      final physicalWidth = rect.width * stageAspectRatio;
      // A panorama should read as a horizontal moment. It can be contained,
      // but placing it in a narrow side column turns it into an unreadable
      // ribbon even though its source pixels remain uncropped.
      if (physicalWidth < 0.78) {
        penalty += (0.78 - physicalWidth) * 1.9;
      }
      if (rect.height < 0.15) {
        penalty += (0.15 - rect.height) * 2.2;
      }
    }
    return penalty;
  }

  double _orphanWhitespacePenalty(List<TravelBookNormalizedRect> rects) {
    if (rects.length <= 1) return 0.0;
    final bounds = _boundsOf(rects);
    if (bounds.width <= _epsilon || bounds.height <= _epsilon) return 1.0;
    final occupied = rects.fold<double>(0, (sum, rect) => sum + rect.area);
    final envelope = bounds.width * bounds.height;
    if (envelope <= _epsilon) return 1.0;
    final fill = (occupied / envelope).clamp(0.0, 1.0).toDouble();
    // Gaps are expected and desirable; only large disconnected holes should
    // influence the score.
    return fill >= 0.72 ? 0.0 : (0.72 - fill);
  }

  double _orientationMismatchPenalty(
    TravelBookLayoutVariant? variant,
    List<double> ratios,
  ) {
    if (ratios.length == 2) {
      final bothPortrait = ratios.every((ratio) => ratio < 0.9);
      final bothLandscape = ratios.every((ratio) => ratio > 1.15);
      if (variant == TravelBookLayoutVariant.duoSideBySide && bothPortrait) {
        return -0.85;
      }
      if (variant == TravelBookLayoutVariant.duoStacked && bothLandscape) {
        return -0.85;
      }
      if (variant == TravelBookLayoutVariant.duoSideBySide && bothLandscape) {
        return 0.8;
      }
      if (variant == TravelBookLayoutVariant.duoStacked && bothPortrait) {
        return 0.8;
      }
    }
    if (ratios.length >= 3 && ratios.first > 1.2) {
      if (variant == TravelBookLayoutVariant.trioHeroTop ||
          variant == TravelBookLayoutVariant.quadHeroPlus3) {
        return -0.4;
      }
    }
    if (ratios.length >= 3 && ratios.first < 0.85) {
      if (variant == TravelBookLayoutVariant.trioHeroLeft ||
          variant == TravelBookLayoutVariant.quadCurated) {
        return -0.4;
      }
    }
    return 0.0;
  }

  List<TravelBookNormalizedRect> _single(
    double ratio,
    double stageAspectRatio,
  ) {
    final rect = _fitInto(
      ratio: ratio,
      region: const TravelBookNormalizedRect(
        left: 0,
        top: 0,
        width: 1,
        height: 1,
      ),
      stageAspectRatio: stageAspectRatio,
    );
    return [rect];
  }

  List<TravelBookNormalizedRect> _row(
    List<double> ratios,
    double stageAspectRatio,
  ) {
    final totalRatio = ratios.fold<double>(0, (sum, ratio) => sum + ratio);
    final gapWidth = _gap * math.max(0, ratios.length - 1);
    final physicalWidth = stageAspectRatio * (1 - gapWidth);
    final commonPhysicalHeight = math.min(1.0, physicalWidth / totalRatio);
    final normalizedHeight = commonPhysicalHeight;
    final usedPhysicalWidth = totalRatio * commonPhysicalHeight;
    final usedNormalizedWidth = usedPhysicalWidth / stageAspectRatio;
    var x = (1 - usedNormalizedWidth - gapWidth) / 2;
    final y = (1 - normalizedHeight) / 2;
    final rects = <TravelBookNormalizedRect>[];
    for (final ratio in ratios) {
      final width = (ratio * commonPhysicalHeight) / stageAspectRatio;
      rects.add(
        TravelBookNormalizedRect(
          left: x,
          top: y,
          width: width,
          height: normalizedHeight,
        ),
      );
      x += width + _gap;
    }
    return rects;
  }

  List<TravelBookNormalizedRect> _column(
    List<double> ratios,
    double stageAspectRatio,
  ) {
    final reciprocalSum = ratios.fold<double>(
      0.0,
      (sum, ratio) => sum + (1 / ratio),
    );
    final totalGap = _gap * math.max(0, ratios.length - 1);
    final commonPhysicalWidth = math.min(
      stageAspectRatio,
      (1 - totalGap) / reciprocalSum,
    );
    final normalizedWidth = commonPhysicalWidth / stageAspectRatio;
    final usedHeight = reciprocalSum * commonPhysicalWidth;
    var y = (1 - usedHeight - totalGap) / 2;
    final x = (1 - normalizedWidth) / 2;
    final rects = <TravelBookNormalizedRect>[];
    for (final ratio in ratios) {
      final height = commonPhysicalWidth / ratio;
      rects.add(
        TravelBookNormalizedRect(
          left: x,
          top: y,
          width: normalizedWidth,
          height: height,
        ),
      );
      y += height + _gap;
    }
    return rects;
  }

  List<TravelBookNormalizedRect> _balancedBinary(
    List<double> ratios,
    double stageAspectRatio, {
    required double firstShare,
  }) {
    if (ratios.length != 2) return _row(ratios, stageAspectRatio);
    final splitX = firstShare.clamp(0.35, 0.68).toDouble();
    final leftRegion = TravelBookNormalizedRect(
      left: 0,
      top: 0,
      width: splitX - (_gap / 2),
      height: 1,
    );
    final rightRegion = TravelBookNormalizedRect(
      left: splitX + (_gap / 2),
      top: 0,
      width: 1 - splitX - (_gap / 2),
      height: 1,
    );
    return [
      _fitInto(
        ratio: ratios[0],
        region: leftRegion,
        stageAspectRatio: stageAspectRatio,
      ),
      _fitInto(
        ratio: ratios[1],
        region: rightRegion,
        stageAspectRatio: stageAspectRatio,
      ),
    ];
  }

  List<TravelBookNormalizedRect> _heroTop(
    List<double> ratios,
    double stageAspectRatio,
  ) {
    if (ratios.length < 2) return _single(ratios.first, stageAspectRatio);
    final topRegion = const TravelBookNormalizedRect(
      left: 0,
      top: 0,
      width: 1,
      height: 0.59,
    );
    final bottomRegion = const TravelBookNormalizedRect(
      left: 0,
      top: 0.61,
      width: 1,
      height: 0.39,
    );
    final result = <TravelBookNormalizedRect>[
      _fitInto(
        ratio: ratios.first,
        region: topRegion,
        stageAspectRatio: stageAspectRatio,
      ),
    ];
    result.addAll(
      _fitRowIntoRegion(ratios.sublist(1), bottomRegion, stageAspectRatio),
    );
    return result;
  }

  List<TravelBookNormalizedRect> _heroLeft(
    List<double> ratios,
    double stageAspectRatio,
  ) {
    if (ratios.length < 2) return _single(ratios.first, stageAspectRatio);
    final leftRegion = const TravelBookNormalizedRect(
      left: 0,
      top: 0,
      width: 0.58,
      height: 1,
    );
    final rightRegion = const TravelBookNormalizedRect(
      left: 0.60,
      top: 0,
      width: 0.40,
      height: 1,
    );
    final result = <TravelBookNormalizedRect>[
      _fitInto(
        ratio: ratios.first,
        region: leftRegion,
        stageAspectRatio: stageAspectRatio,
      ),
    ];
    result.addAll(
      _fitColumnIntoRegion(ratios.sublist(1), rightRegion, stageAspectRatio),
    );
    return result;
  }

  List<TravelBookNormalizedRect> _rows(
    List<List<double>> rows,
    double stageAspectRatio,
  ) {
    final nonEmptyRows = rows.where((row) => row.isNotEmpty).toList();
    if (nonEmptyRows.isEmpty) return const <TravelBookNormalizedRect>[];

    final fullWidthHeights = <double>[
      for (final row in nonEmptyRows)
        (stageAspectRatio * (1 - (_gap * math.max(0, row.length - 1)))) /
            row.fold<double>(0, (sum, ratio) => sum + ratio),
    ];
    final verticalGap = _gap * math.max(0, nonEmptyRows.length - 1);
    final naturalHeight = fullWidthHeights.fold<double>(0, (a, b) => a + b);
    final scale = naturalHeight <= (1 - verticalGap)
        ? 1.0
        : (1 - verticalGap) / naturalHeight;
    final rowWidth = scale;
    final rowLeft = (1 - rowWidth) / 2;
    final scaledHeights = [
      for (final height in fullWidthHeights) height * scale,
    ];
    final usedHeight =
        scaledHeights.fold<double>(0, (a, b) => a + b) + verticalGap;
    var y = (1 - usedHeight) / 2;
    final result = <TravelBookNormalizedRect>[];
    for (var rowIndex = 0; rowIndex < nonEmptyRows.length; rowIndex++) {
      final rowHeight = scaledHeights[rowIndex];
      final region = TravelBookNormalizedRect(
        left: rowLeft,
        top: y,
        width: rowWidth,
        height: rowHeight,
      );
      result.addAll(
        _fitRowIntoRegion(
          nonEmptyRows[rowIndex],
          region,
          stageAspectRatio,
          forceRegionHeight: true,
        ),
      );
      y += rowHeight + _gap;
    }
    return result;
  }

  List<TravelBookNormalizedRect> _columns(
    List<List<double>> columns,
    double stageAspectRatio,
  ) {
    final nonEmpty = columns.where((column) => column.isNotEmpty).toList();
    if (nonEmpty.isEmpty) return const <TravelBookNormalizedRect>[];

    final fullHeightPhysicalWidths = <double>[];
    for (final column in nonEmpty) {
      final verticalGap = _gap * math.max(0, column.length - 1);
      final reciprocalSum = column.fold<double>(
        0,
        (sum, ratio) => sum + (1 / ratio),
      );
      fullHeightPhysicalWidths.add((1 - verticalGap) / reciprocalSum);
    }

    final fullHeightNormalizedWidths = <double>[
      for (final width in fullHeightPhysicalWidths) width / stageAspectRatio,
    ];
    final horizontalGap = _gap * math.max(0, nonEmpty.length - 1);
    final naturalWidth = fullHeightNormalizedWidths.fold<double>(
      0.0,
      (sum, width) => sum + width,
    );
    final maxColumnsWidth = math.max(_epsilon, 1 - horizontalGap);
    final scale = naturalWidth <= maxColumnsWidth
        ? 1.0
        : maxColumnsWidth / naturalWidth;

    final scaledWidths = <double>[
      for (final width in fullHeightNormalizedWidths) width * scale,
    ];
    final usedWidth =
        scaledWidths.fold<double>(0, (sum, width) => sum + width) +
        horizontalGap;
    var x = (1 - usedWidth) / 2;
    final result = <TravelBookNormalizedRect>[];

    for (var columnIndex = 0; columnIndex < nonEmpty.length; columnIndex++) {
      final ratios = nonEmpty[columnIndex];
      final normalizedWidth = scaledWidths[columnIndex];
      final physicalWidth = normalizedWidth * stageAspectRatio;
      final scaledGap = _gap * scale;
      final photoHeight = <double>[
        for (final ratio in ratios) physicalWidth / ratio,
      ];
      final usedHeight =
          photoHeight.fold<double>(0, (sum, height) => sum + height) +
          scaledGap * math.max(0, ratios.length - 1);
      var y = (1 - usedHeight) / 2;
      for (final height in photoHeight) {
        result.add(
          TravelBookNormalizedRect(
            left: x,
            top: y,
            width: normalizedWidth,
            height: height,
          ),
        );
        y += height + scaledGap;
      }
      x += normalizedWidth + _gap;
    }
    return result;
  }

  List<TravelBookNormalizedRect> _fitRowIntoRegion(
    List<double> ratios,
    TravelBookNormalizedRect region,
    double stageAspectRatio, {
    bool forceRegionHeight = false,
  }) {
    if (ratios.isEmpty) return const <TravelBookNormalizedRect>[];
    final physicalRegionWidth = region.width * stageAspectRatio;
    final totalGap = _gap * stageAspectRatio * math.max(0, ratios.length - 1);
    final sumRatio = ratios.fold<double>(0, (sum, ratio) => sum + ratio);
    final commonHeight = math.min(
      region.height,
      (physicalRegionWidth - totalGap) / sumRatio,
    );
    final resolvedHeight = forceRegionHeight
        ? math.min(region.height, commonHeight)
        : commonHeight;
    final usedPhysicalWidth = sumRatio * resolvedHeight + totalGap;
    var x =
        region.left +
        ((physicalRegionWidth - usedPhysicalWidth) / 2) / stageAspectRatio;
    final y = region.top + (region.height - resolvedHeight) / 2;
    final rects = <TravelBookNormalizedRect>[];
    for (final ratio in ratios) {
      final width = (ratio * resolvedHeight) / stageAspectRatio;
      rects.add(
        TravelBookNormalizedRect(
          left: x,
          top: y,
          width: width,
          height: resolvedHeight,
        ),
      );
      x += width + _gap;
    }
    return rects;
  }

  List<TravelBookNormalizedRect> _fitColumnIntoRegion(
    List<double> ratios,
    TravelBookNormalizedRect region,
    double stageAspectRatio,
  ) {
    if (ratios.isEmpty) return const <TravelBookNormalizedRect>[];
    final physicalRegionWidth = region.width * stageAspectRatio;
    final totalGap = _gap * math.max(0, ratios.length - 1);
    final reciprocalSum = ratios.fold<double>(
      0,
      (sum, ratio) => sum + (1 / ratio),
    );
    final commonPhysicalWidth = math.min(
      physicalRegionWidth,
      (region.height - totalGap) / reciprocalSum,
    );
    final normalizedWidth = commonPhysicalWidth / stageAspectRatio;
    final usedHeight = reciprocalSum * commonPhysicalWidth + totalGap;
    final x = region.left + (region.width - normalizedWidth) / 2;
    var y = region.top + (region.height - usedHeight) / 2;
    final rects = <TravelBookNormalizedRect>[];
    for (final ratio in ratios) {
      final height = commonPhysicalWidth / ratio;
      rects.add(
        TravelBookNormalizedRect(
          left: x,
          top: y,
          width: normalizedWidth,
          height: height,
        ),
      );
      y += height + _gap;
    }
    return rects;
  }

  TravelBookNormalizedRect _fitInto({
    required double ratio,
    required TravelBookNormalizedRect region,
    required double stageAspectRatio,
  }) {
    final physicalRegionWidth = region.width * stageAspectRatio;
    final regionRatio = physicalRegionWidth / region.height;
    if (ratio >= regionRatio) {
      final width = region.width;
      final height = physicalRegionWidth / ratio;
      return TravelBookNormalizedRect(
        left: region.left,
        top: region.top + (region.height - height) / 2,
        width: width,
        height: height,
      );
    }
    final height = region.height;
    final physicalWidth = ratio * height;
    final width = physicalWidth / stageAspectRatio;
    return TravelBookNormalizedRect(
      left: region.left + (region.width - width) / 2,
      top: region.top,
      width: width,
      height: height,
    );
  }

  _TightenedGeometry _tightenGeometry(
    List<TravelBookNormalizedRect> rects, {
    required double stageAspectRatio,
  }) {
    if (rects.isEmpty) {
      return _TightenedGeometry(
        stageAspectRatio: stageAspectRatio,
        rects: const <TravelBookNormalizedRect>[],
      );
    }
    var left = 1.0;
    var top = 1.0;
    var right = 0.0;
    var bottom = 0.0;
    for (final rect in rects) {
      left = math.min(left, rect.left);
      top = math.min(top, rect.top);
      right = math.max(right, rect.right);
      bottom = math.max(bottom, rect.bottom);
    }
    final width = right - left;
    final height = bottom - top;
    if (!width.isFinite ||
        !height.isFinite ||
        width <= _epsilon ||
        height <= _epsilon) {
      return _TightenedGeometry(
        stageAspectRatio: stageAspectRatio,
        rects: rects,
      );
    }

    final tightenedAspectRatio = stageAspectRatio * (width / height);
    final normalized = <TravelBookNormalizedRect>[
      for (final rect in rects)
        TravelBookNormalizedRect(
          left: (rect.left - left) / width,
          top: (rect.top - top) / height,
          width: rect.width / width,
          height: rect.height / height,
        ),
    ];
    return _TightenedGeometry(
      stageAspectRatio:
          tightenedAspectRatio.isFinite && tightenedAspectRatio > 0
          ? tightenedAspectRatio
          : stageAspectRatio,
      rects: normalized,
    );
  }

  _Bounds _boundsOf(List<TravelBookNormalizedRect> rects) {
    var left = 1.0;
    var top = 1.0;
    var right = 0.0;
    var bottom = 0.0;
    for (final rect in rects) {
      left = math.min(left, rect.left);
      top = math.min(top, rect.top);
      right = math.max(right, rect.right);
      bottom = math.max(bottom, rect.bottom);
    }
    return _Bounds(
      width: math.max(0, right - left),
      height: math.max(0, bottom - top),
    );
  }

  bool _validGeometry(List<TravelBookNormalizedRect> rects) {
    if (rects.isEmpty || rects.any((rect) => !rect.isValid)) return false;
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        if (_overlapArea(rects[i], rects[j]) > 1e-7) return false;
      }
    }
    return true;
  }

  double _overlapArea(TravelBookNormalizedRect a, TravelBookNormalizedRect b) {
    final width = math.max(
      0.0,
      math.min(a.right, b.right) - math.max(a.left, b.left),
    );
    final height = math.max(
      0.0,
      math.min(a.bottom, b.bottom) - math.max(a.top, b.top),
    );
    return width * height;
  }

  void _validatePhotoCount(List<double> aspectRatios) {
    if (aspectRatios.length > maxPhotosPerPage) {
      throw RangeError.range(
        aspectRatios.length,
        1,
        maxPhotosPerPage,
        'aspectRatios.length',
        'A memory photo page supports at most six photos; silently dropping '
            'media would violate the composition contract.',
      );
    }
  }

  void _validateStageAspectRatio(double stageAspectRatio) {
    if (!stageAspectRatio.isFinite || stageAspectRatio <= 0) {
      throw ArgumentError.value(
        stageAspectRatio,
        'stageAspectRatio',
        'Stage aspect ratio must be positive and finite.',
      );
    }
  }

  void _validateAspectRatios(List<double> aspectRatios) {
    for (var index = 0; index < aspectRatios.length; index++) {
      final value = aspectRatios[index];
      // A source ratio is archival geometry, not a styling hint. Fabricating a
      // 1:1 ratio for missing/corrupt dimensions can make an invalid media slot
      // look renderable and later produce a ghost frame or a crop/letterbox
      // mismatch. Every public solver path therefore fails closed instead.
      if (!value.isFinite || value <= 0) {
        throw ArgumentError.value(
          value,
          'aspectRatios[$index]',
          'Photo aspect ratio must be positive and finite.',
        );
      }
    }
  }

  List<TravelBookPhotoLayoutPlan> _dedupePlans(
    List<TravelBookPhotoLayoutPlan> plans,
  ) {
    final bestByGeometry = <String, TravelBookPhotoLayoutPlan>{};
    for (final plan in plans) {
      // Variant remains part of the key because variants may intentionally
      // drive caption/footer presentation even when their photo rectangles are
      // geometrically identical. Duplicate physical arrangements *within* one
      // variant add no editor value and make sequence optimization noisier.
      final key = _geometryKey(plan);
      final existing = bestByGeometry[key];
      if (existing == null || _comparePlans(plan, existing) < 0) {
        bestByGeometry[key] = plan;
      }
    }
    final result = bestByGeometry.values.toList(growable: false)
      ..sort((a, b) {
        final byVariant = (a.variant?.index ?? -1).compareTo(
          b.variant?.index ?? -1,
        );
        if (byVariant != 0) return byVariant;
        return _comparePlans(a, b);
      });
    return List<TravelBookPhotoLayoutPlan>.unmodifiable(result);
  }

  int _comparePlans(
    TravelBookPhotoLayoutPlan first,
    TravelBookPhotoLayoutPlan second,
  ) {
    final byCost = first.totalCost.compareTo(second.totalCost);
    if (byCost != 0) return byCost;
    final firstAdaptive = first.debugLabel.startsWith('adaptive_');
    final secondAdaptive = second.debugLabel.startsWith('adaptive_');
    if (firstAdaptive != secondAdaptive) return firstAdaptive ? 1 : -1;
    return first.debugLabel.compareTo(second.debugLabel);
  }

  String _geometryKey(TravelBookPhotoLayoutPlan plan) {
    String q(double value) => (value * 100000000).round().toString();
    final rectKey = plan.rects
        .map(
          (rect) =>
              '${q(rect.left)},${q(rect.top)},${q(rect.width)},${q(rect.height)}',
        )
        .join(';');
    return '${plan.variant?.name ?? 'none'}|${q(plan.stageAspectRatio)}|$rectKey';
  }
}

class _TightenedGeometry {
  final double stageAspectRatio;
  final List<TravelBookNormalizedRect> rects;

  const _TightenedGeometry({
    required this.stageAspectRatio,
    required this.rects,
  });
}

class _CandidateGeometry {
  final TravelBookLayoutVariant? variant;
  final List<TravelBookNormalizedRect> rects;
  final String label;

  const _CandidateGeometry({
    required this.variant,
    required this.rects,
    required this.label,
  });
}

class _Bounds {
  final double width;
  final double height;

  const _Bounds({required this.width, required this.height});
}
