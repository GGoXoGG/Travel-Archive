import 'dart:math' as math;

import '../domain/travel_book_types.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_photo_relevance_service.dart';
import 'travel_book_photo_stage_geometry_service.dart';

/// Explainable result of choosing both photo order and no-crop page geometry.
///
/// Manual groups preserve author order unless the author explicitly pins a
/// hero photo, in which case that photo is promoted to the dominant/lead slot
/// while every other photo keeps its relative order. Automatic groups may reorder
/// photos when doing so materially improves geometry or keeps a weak
/// screenshot/document out of the dominant visual slot.
class TravelBookMemoryLayoutDecision {
  final List<String> orderedPhotoIds;
  final TravelBookPhotoLayoutPlan plan;
  final double decisionCost;
  final bool reordered;

  const TravelBookMemoryLayoutDecision({
    required this.orderedPhotoIds,
    required this.plan,
    required this.decisionCost,
    required this.reordered,
  });
}

/// Selects the actual geometry that preview and PDF renderers will use.
///
/// This service is deliberately small and deterministic. For at most six
/// photos, exhaustively evaluating all photo permutations is inexpensive
/// (6! = 720) and avoids brittle portrait/landscape if-chains. Each ordering is
/// evaluated with [TravelBookMemoryLayoutSolver], then adjusted for photo
/// relevance and a small chronology-preservation penalty.
class TravelBookMemoryLayoutDecisionService {
  final TravelBookMemoryLayoutSolver _layoutSolver;

  const TravelBookMemoryLayoutDecisionService({
    TravelBookMemoryLayoutSolver layoutSolver =
        const TravelBookMemoryLayoutSolver(),
  }) : _layoutSolver = layoutSolver;

  TravelBookMemoryLayoutDecision resolve({
    required List<String> photoIds,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoRelevanceMetrics> relevance =
        const <String, PhotoRelevanceMetrics>{},
    bool preserveOrder = false,
    String? preferredLeadPhotoId,
    TravelBookLayoutVariant? preferredVariant,
    bool requirePreferredVariant = false,
    String? preferredPlanId,
    bool requirePreferredPlanId = false,
    TravelBookLayoutVariant? rhythmVariantToAvoid,
    int rhythmRepeatCount = 0,
  }) {
    final ids = _dedupe(photoIds).toList(growable: false);
    if (ids.length > TravelBookMemoryLayoutSolver.maxPhotosPerPage) {
      throw RangeError.range(
        ids.length,
        1,
        TravelBookMemoryLayoutSolver.maxPhotosPerPage,
        'photoIds.length',
        'A single adaptive page cannot contain more than '
            '${TravelBookMemoryLayoutSolver.maxPhotosPerPage} photos. '
            'Pagination must split the selection before layout solving.',
      );
    }
    if (ids.isEmpty) {
      throw ArgumentError.value(
        photoIds,
        'photoIds',
        'At least one photo is required.',
      );
    }
    for (final id in ids) {
      final metrics = photoMetrics[id];
      if (metrics == null ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        throw ArgumentError(
          'Missing/invalid PhotoMetrics for adaptive photo "$id".',
        );
      }
    }

    final normalizedLead = preferredLeadPhotoId?.trim();
    if (normalizedLead != null &&
        normalizedLead.isNotEmpty &&
        !ids.contains(normalizedLead)) {
      throw ArgumentError.value(
        preferredLeadPhotoId,
        'preferredLeadPhotoId',
        'The preferred hero photo must belong to this page.',
      );
    }
    final leadPhotoId = normalizedLead == null || normalizedLead.isEmpty
        ? null
        : normalizedLead;
    final authoredOrder = leadPhotoId == null
        ? ids
        : _promoteLead(ids, leadPhotoId);
    final originalIndex = <String, int>{
      for (var index = 0; index < authoredOrder.length; index++)
        authoredOrder[index]: index,
    };

    TravelBookMemoryLayoutDecision? best;
    final orders = preserveOrder
        ? <List<String>>[authoredOrder]
        : _permutations(ids)
              .where(
                (order) => leadPhotoId == null || order.first == leadPhotoId,
              )
              .toList(growable: false);

    for (final order in orders) {
      final ratios = <double>[
        for (final id in order) photoMetrics[id]!.aspectRatio,
      ];
      final allPlans = _layoutSolver.candidatePlans(aspectRatios: ratios);
      // Geometry validity alone is not enough for a book page. A candidate can
      // preserve every source aspect ratio and still contain an editorially
      // unusable sliver. Automatic composition, author-selectable variants and
      // rhythm optimization all share the same minimum physical-legibility
      // gate. Only pathological media sets with *no* usable arrangement may
      // fall back to the single least-bad valid plan, so the engine still never
      // drops selected archival media.
      final editorialPlans = allPlans
          .where(_layoutSolver.isPlanEditoriallyUsable)
          .toList(growable: false);
      final qualityPlans = editorialPlans.isNotEmpty
          ? editorialPlans
          : <TravelBookPhotoLayoutPlan>[_leastCostPlan(allPlans)];
      final selectablePlans = leadPhotoId == null
          ? qualityPlans
          : qualityPlans
                .where(_layoutSolver.isLeadSlotDominant)
                .toList(growable: false);
      // Explicit hero identity is a hard physical constraint. Do not call a
      // photo a hero while placing it in an equal/smaller tile; a reconciler or
      // editor caller can instead clear impossible stale hero intent.
      if (selectablePlans.isEmpty) continue;

      final normalizedPlanId = preferredPlanId?.trim();
      final exactPlans = normalizedPlanId == null || normalizedPlanId.isEmpty
          ? const <TravelBookPhotoLayoutPlan>[]
          : selectablePlans
                .where(
                  (plan) => _layoutSolver.matchesPlanId(plan, normalizedPlanId),
                )
                .toList(growable: false);
      final preferredPlans = preferredVariant == null
          ? const <TravelBookPhotoLayoutPlan>[]
          : selectablePlans
                .where((plan) => plan.variant == preferredVariant)
                .toList(growable: false);
      final plans = exactPlans.isNotEmpty
          ? exactPlans
          : (normalizedPlanId != null &&
                    normalizedPlanId.isNotEmpty &&
                    requirePreferredPlanId
                ? const <TravelBookPhotoLayoutPlan>[]
                : (preferredVariant == null
                      ? selectablePlans
                      : (preferredPlans.isNotEmpty
                            ? preferredPlans
                            : (requirePreferredVariant
                                  ? const <TravelBookPhotoLayoutPlan>[]
                                  : selectablePlans))));
      for (final plan in plans) {
        var cost = scorePlan(
          orderedPhotoIds: order,
          plan: plan,
          photoMetrics: photoMetrics,
          relevance: relevance,
        );
        if (!preserveOrder) {
          cost += _automaticLeadPenalty(
            order.first,
            photoMetrics: photoMetrics,
            relevance: relevance,
          );
          cost += _movementPenalty(order, originalIndex: originalIndex);
        }
        if (rhythmRepeatCount >= 2 &&
            rhythmVariantToAvoid != null &&
            plan.variant == rhythmVariantToAvoid) {
          // Rhythm is always a soft preference: geometry remains dominant.
          cost += 0.22 + ((rhythmRepeatCount - 2) * 0.08);
        }

        final candidate = TravelBookMemoryLayoutDecision(
          orderedPhotoIds: List<String>.unmodifiable(order),
          plan: plan,
          decisionCost: cost,
          reordered: !_sameOrder(authoredOrder, order),
        );
        if (_isBetter(candidate, best)) best = candidate;
      }
    }

    if (best == null) {
      if (leadPhotoId != null) {
        throw StateError(
          'No editorially valid layout can keep the requested hero photo in a dominant slot.',
        );
      }
      final normalizedPlanId = preferredPlanId?.trim();
      if (normalizedPlanId != null &&
          normalizedPlanId.isNotEmpty &&
          requirePreferredPlanId) {
        throw ArgumentError.value(
          preferredPlanId,
          'preferredPlanId',
          'The requested exact layout plan is not compatible with this photo set.',
        );
      }
      if (preferredVariant != null && requirePreferredVariant) {
        throw ArgumentError.value(
          preferredVariant,
          'preferredVariant',
          'The requested layout variant is not compatible with this photo set.',
        );
      }
      throw StateError('No valid adaptive layout decision was generated.');
    }
    return best;
  }

  /// Scores one already-resolved geometry for a fixed photo order.
  ///
  /// Whole-book rhythm optimization uses this same quality function so it can
  /// never improve visual variety by accidentally promoting a screenshot,
  /// document, or low-resolution image into the dominant cell. Order movement
  /// is intentionally excluded because callers of this method have already
  /// fixed the sequence.
  double scorePlan({
    required List<String> orderedPhotoIds,
    required TravelBookPhotoLayoutPlan plan,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoRelevanceMetrics> relevance =
        const <String, PhotoRelevanceMetrics>{},
  }) {
    if (orderedPhotoIds.length != plan.rects.length) {
      throw ArgumentError(
        'Photo order and resolved layout must contain the same number of slots.',
      );
    }
    for (final id in orderedPhotoIds) {
      final metrics = photoMetrics[id];
      if (metrics == null ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        throw ArgumentError(
          'Missing/invalid PhotoMetrics for adaptive photo "$id".',
        );
      }
    }
    return plan.totalCost +
        _relevancePlacementPenalty(
          orderedPhotoIds,
          plan,
          relevance: relevance,
        ) +
        _resolutionPlacementPenalty(
          orderedPhotoIds,
          plan,
          photoMetrics: photoMetrics,
        );
  }

  double _relevancePlacementPenalty(
    List<String> order,
    TravelBookPhotoLayoutPlan plan, {
    required Map<String, PhotoRelevanceMetrics> relevance,
  }) {
    if (order.length != plan.rects.length || relevance.isEmpty) return 0;
    final areas = <double>[for (final rect in plan.rects) rect.area];
    final areaTotal = areas.fold<double>(0, (sum, value) => sum + value);
    if (areaTotal <= 0) return 0;

    final averageShare = 1 / order.length;
    var penalty = 0.0;
    for (var index = 0; index < order.length; index++) {
      final rel = relevance[order[index]];
      if (rel == null) continue;
      final share = areas[index] / areaTotal;
      final quality = (rel.finalScore / 100).clamp(0.0, 1.0).toDouble();

      // Low-quality media may still be included, but it should not dominate a
      // page automatically. This is intentionally a soft cost because an
      // explicit manual order bypasses permutation entirely.
      penalty += share * (1 - quality) * 0.72;
      if ((rel.isLikelyScreenshot || rel.isLikelyDocument) &&
          share > averageShare * 1.12) {
        penalty += 1.1 * (share / averageShare);
      }
    }
    return penalty;
  }

  double _resolutionPlacementPenalty(
    List<String> order,
    TravelBookPhotoLayoutPlan plan, {
    required Map<String, PhotoMetrics> photoMetrics,
  }) {
    if (order.length != plan.rects.length) return 0.0;

    // Approximate the usable photographic stage at a premium-print target.
    // This is intentionally only a ranking signal: the export renderer still
    // uses the original source and never resamples/crops just to satisfy this
    // heuristic. A low-resolution image remains allowed when explicitly
    // selected, but automatic layout avoids making it the largest cell when a
    // sharper alternative exists.
    const targetFrameWidthPx = 2850.0;
    final targetFrameHeightPx =
        targetFrameWidthPx /
        TravelBookMemoryLayoutSolver.defaultStageAspectRatio;

    // [plan.stageAspectRatio] may be portrait/square after the no-crop solver
    // tightens the stage to the occupied photo envelope. Rank resolution
    // against the physical stage that would actually fit inside the premium
    // landscape frame instead of pretending every composition is 1.46:1.
    final targetStage = const TravelBookPhotoStageGeometryService().fit(
      availableWidth: targetFrameWidthPx,
      availableHeight: targetFrameHeightPx,
      stageAspectRatio: plan.stageAspectRatio,
    );

    var penalty = 0.0;
    for (var index = 0; index < order.length; index++) {
      final metrics = photoMetrics[order[index]];
      if (metrics == null || metrics.width <= 0 || metrics.height <= 0) {
        continue;
      }
      final rect = plan.rects[index];
      final targetWidth = rect.width * targetStage.width;
      final targetHeight = rect.height * targetStage.height;
      final widthScale = targetWidth / metrics.width;
      final heightScale = targetHeight / metrics.height;
      final upscale = math.max(widthScale, heightScale);
      if (upscale <= 1.0) continue;
      if (upscale <= 1.25) {
        penalty += (upscale - 1.0) * 0.30;
      } else if (upscale <= 1.75) {
        penalty += 0.075 + ((upscale - 1.25) * 0.72);
      } else {
        penalty += 0.435 + ((upscale - 1.75) * 1.35);
      }
    }
    return penalty;
  }

  TravelBookPhotoLayoutPlan _leastCostPlan(
    List<TravelBookPhotoLayoutPlan> plans,
  ) {
    if (plans.isEmpty) {
      throw StateError('No valid adaptive layout plans were generated.');
    }
    return plans.reduce((best, next) {
      final delta = next.totalCost - best.totalCost;
      if (delta < -0.000001) return next;
      if (delta > 0.000001) return best;
      return next.debugLabel.compareTo(best.debugLabel) < 0 ? next : best;
    });
  }

  double _automaticLeadPenalty(
    String photoId, {
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> relevance,
  }) {
    var penalty = 0.0;
    final rel = relevance[photoId];
    if (rel?.isLikelyScreenshot == true) penalty += 1.25;
    if (rel?.isLikelyDocument == true) penalty += 1.15;
    if (rel != null && rel.finalScore < 42) penalty += 0.65;

    final metrics = photoMetrics[photoId];
    if (metrics != null) {
      final shortSide = metrics.width < metrics.height
          ? metrics.width
          : metrics.height;
      if (shortSide < 720) {
        penalty += 1.0;
      } else if (shortSide < 1000) {
        penalty += 0.55;
      }
    }
    return penalty;
  }

  double _movementPenalty(
    List<String> order, {
    required Map<String, int> originalIndex,
  }) {
    var movement = 0;
    for (var index = 0; index < order.length; index++) {
      final source = originalIndex[order[index]] ?? index;
      movement += (source - index).abs();
    }
    // Keep chronology stable when two layouts are visually equivalent, but do
    // not let chronology beat a clearly superior no-crop composition.
    return movement * 0.025;
  }

  bool _isBetter(
    TravelBookMemoryLayoutDecision candidate,
    TravelBookMemoryLayoutDecision? current,
  ) {
    if (current == null) return true;
    final delta = candidate.decisionCost - current.decisionCost;
    if (delta < -0.000001) return true;
    if (delta > 0.000001) return false;

    // Stable deterministic tie-breaking prevents page layout churn between
    // regenerations when costs are mathematically equivalent.
    if (candidate.reordered != current.reordered) {
      return !candidate.reordered;
    }
    final candidateKey = candidate.orderedPhotoIds.join('\u0000');
    final currentKey = current.orderedPhotoIds.join('\u0000');
    final orderCompare = candidateKey.compareTo(currentKey);
    if (orderCompare != 0) return orderCompare < 0;
    return candidate.plan.debugLabel.compareTo(current.plan.debugLabel) < 0;
  }

  Iterable<List<String>> _permutations(List<String> values) sync* {
    if (values.length <= 1) {
      yield List<String>.unmodifiable(values);
      return;
    }
    final working = List<String>.from(values);

    Iterable<List<String>> visit(int cursor) sync* {
      if (cursor == working.length) {
        yield List<String>.unmodifiable(List<String>.from(working));
        return;
      }
      for (var index = cursor; index < working.length; index++) {
        final temp = working[cursor];
        working[cursor] = working[index];
        working[index] = temp;
        yield* visit(cursor + 1);
        final restore = working[cursor];
        working[cursor] = working[index];
        working[index] = restore;
      }
    }

    yield* visit(0);
  }

  List<String> _promoteLead(List<String> ids, String leadPhotoId) {
    if (ids.isEmpty || ids.first == leadPhotoId) {
      return List<String>.unmodifiable(ids);
    }
    return List<String>.unmodifiable(<String>[
      leadPhotoId,
      for (final id in ids)
        if (id != leadPhotoId) id,
    ]);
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
