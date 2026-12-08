import '../domain/travel_book_types.dart';
import 'travel_book_memory_composition_policy.dart';
import 'travel_book_memory_layout_decision_service.dart';
import 'travel_book_photo_relevance_service.dart';

/// Optional page-boundary signal supplied by the higher-level composer.
///
/// The grouping service owns photo geometry and page-boundary quality, but it
/// must not depend on narrative/rendering services. This callback lets the
/// composer price the *first* group using measured text feasibility (for
/// example, penalize a trio that cannot carry the opening prose while a duo
/// can) without introducing a circular dependency. Values are additive costs:
/// lower is better, and callers should keep them finite/deterministic.
typedef TravelBookFirstGroupCostAdjustment =
    double Function(List<String> photoIds);

/// Deterministic, aspect-ratio-aware photo page grouping for Travel Book.
///
/// The service only chooses page boundaries. It deliberately preserves the
/// author's photo order; layout variants decide how photos are arranged inside
/// each page. This keeps automatic composition stable and makes every manual
/// reorder immediately meaningful.
class TravelBookPhotoGroupingService {
  static const int maxPhotosPerPage =
      TravelBookMemoryCompositionPolicy.maxPhotosPerPage;

  final TravelBookMemoryLayoutDecisionService _layoutDecision;

  const TravelBookPhotoGroupingService({
    TravelBookMemoryLayoutDecisionService layoutDecision =
        const TravelBookMemoryLayoutDecisionService(),
  }) : _layoutDecision = layoutDecision;

  List<List<String>> planAutomaticGroups({
    required List<String> orderedPhotoIds,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoRelevanceMetrics> relevance =
        const <String, PhotoRelevanceMetrics>{},
    int? firstGroupMaxPhotos,
    int? preferredFirstGroupSize,
    TravelBookFirstGroupCostAdjustment? firstGroupCostAdjustment,
  }) {
    final ids = _dedupe(orderedPhotoIds);
    if (ids.isEmpty) return const <List<String>>[];

    final memo = <int, _GroupingPlan>{};

    _GroupingPlan solve(int cursor) {
      final cached = memo[cursor];
      if (cached != null) return cached;
      if (cursor >= ids.length) {
        return const _GroupingPlan(cost: 0, groups: <List<String>>[]);
      }

      final remaining = ids.length - cursor;
      final isFirstGroup = cursor == 0;
      final maxForGroup = isFirstGroup && firstGroupMaxPhotos != null
          ? firstGroupMaxPhotos.clamp(1, maxPhotosPerPage).toInt()
          : maxPhotosPerPage;
      final maxSize = remaining < maxForGroup ? remaining : maxForGroup;
      _GroupingPlan? best;

      for (var size = 1; size <= maxSize; size++) {
        final group = ids.sublist(cursor, cursor + size);
        final suffix = solve(cursor + size);
        final cost =
            _groupCost(
              group,
              photoMetrics: photoMetrics,
              relevance: relevance,
              isFirstGroup: isFirstGroup,
              isLastGroup: cursor + size == ids.length,
              totalPhotoCount: ids.length,
              preferredFirstGroupSize: preferredFirstGroupSize,
              firstGroupCostAdjustment: firstGroupCostAdjustment,
            ) +
            suffix.cost;
        final candidate = _GroupingPlan(
          cost: cost,
          groups: <List<String>>[
            List<String>.unmodifiable(group),
            ...suffix.groups,
          ],
        );
        if (best == null ||
            candidate.cost < best.cost - 0.0001 ||
            ((candidate.cost - best.cost).abs() <= 0.0001 &&
                _isDeterministicallyBetter(candidate, best))) {
          best = candidate;
        }
      }

      final resolved = best!;
      memo[cursor] = resolved;
      return resolved;
    }

    return List<List<String>>.unmodifiable(solve(0).groups);
  }

  double _groupCost(
    List<String> group, {
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> relevance,
    required bool isFirstGroup,
    required bool isLastGroup,
    required int totalPhotoCount,
    required int? preferredFirstGroupSize,
    required TravelBookFirstGroupCostAdjustment? firstGroupCostAdjustment,
  }) {
    // A moderate per-page cost avoids wasteful one-photo pages while still
    // allowing a strong orientation pairing to win when it materially reduces
    // letterboxing.
    var cost = 1.55;
    final orientations = <PhotoOrientation>[
      for (final id in group)
        photoMetrics[id]?.orientation ?? PhotoOrientation.square,
    ];
    final portrait = orientations
        .where((value) => value == PhotoOrientation.portrait)
        .length;
    final landscape = orientations.where(_isLandscapeLike).length;
    final square = orientations
        .where((value) => value == PhotoOrientation.square)
        .length;
    final panorama = orientations
        .where((value) => value == PhotoOrientation.panorama)
        .length;

    switch (group.length) {
      case 1:
        cost += landscape == 1 ? -0.45 : (portrait == 1 ? 0.55 : 0.15);
        break;
      case 2:
        if (portrait == 2) {
          cost -= 2.2; // side-by-side portrait pair is extremely efficient.
        } else if (landscape == 2) {
          cost -= 1.9; // stacked landscape pair.
        } else if (square == 2) {
          cost -= 1.0;
        } else if (panorama > 0 && portrait > 0) {
          cost += 1.35;
        } else {
          cost += 0.15;
        }
        break;
      case 3:
        if (landscape == 1 && portrait + square == 2) {
          cost -= 1.35;
        } else if (landscape >= 2) {
          cost -= 0.75;
        } else if (portrait == 3) {
          cost += 0.35;
        }
        if (panorama >= 2) cost += 0.8;
        break;
      case 4:
        if (landscape == 4) {
          cost -= 2.7; // Four landscapes form one efficient editorial grid.
        } else if (portrait == 2 && landscape == 2) {
          cost -= 1.25;
        } else if (square == 4) {
          cost -= 0.9;
        } else {
          cost -= 0.45;
        }
        if (panorama >= 2) cost += 0.65;
        break;
      case 5:
        cost += 0.7 + (panorama * 0.25);
        break;
      default:
        cost += 1.15 + (panorama * 0.3);
        break;
    }

    // Orientation buckets alone are too coarse for print composition: a 2.8:1
    // panorama and a 1.45:1 landscape must not be treated as interchangeable.
    // Group boundaries are scored by the exact same no-crop geometry solver
    // used by adaptive preview/PDF rendering. Pagination and rendering therefore
    // share one mathematical contract instead of approximating slot ratios in
    // two different systems.
    cost += _aspectFitCost(
      group,
      photoMetrics: photoMetrics,
      relevance: relevance,
    );

    if (isFirstGroup && preferredFirstGroupSize != null) {
      cost += (group.length - preferredFirstGroupSize).abs() * 0.8;
    }
    if (isFirstGroup && firstGroupCostAdjustment != null) {
      final adjustment = firstGroupCostAdjustment(
        List<String>.unmodifiable(group),
      );
      // An invalid callback value must never poison the dynamic-programming
      // search with NaN/Infinity. Treat it as an unusable first group instead.
      cost += adjustment.isFinite ? adjustment : 1000000.0;
    }
    if (isLastGroup && totalPhotoCount > 1 && group.length == 1) {
      cost += 1.3; // avoid a weak final orphan unless it is genuinely useful.
    }
    return cost;
  }

  double _aspectFitCost(
    List<String> group, {
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> relevance,
  }) {
    final actual = <double>[];
    var missing = 0;
    for (final id in group) {
      final metrics = photoMetrics[id];
      if (metrics == null ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        missing += 1;
      } else {
        actual.add(metrics.aspectRatio);
      }
    }
    if (actual.isEmpty) return missing * 1.25;

    // Page-boundary scoring must anticipate the same automatic in-page order
    // and exact no-crop geometry that final composition will choose. Scoring
    // only the current chronological order can make pagination select a weak
    // boundary and then let the renderer reorder that group into a completely
    // different geometry. At <= 6 photos exhaustive decision search is bounded
    // (6! = 720) and gives grouping and rendering one quality model.
    final usableMetrics = <String, PhotoMetrics>{};
    final usableIds = <String>[];
    for (final id in group) {
      final metrics = photoMetrics[id];
      if (metrics == null ||
          !metrics.aspectRatio.isFinite ||
          metrics.aspectRatio <= 0) {
        continue;
      }
      usableMetrics[id] = metrics;
      usableIds.add(id);
    }
    final decision = _layoutDecision.resolve(
      photoIds: usableIds,
      photoMetrics: usableMetrics,
      relevance: <String, PhotoRelevanceMetrics>{
        for (final id in usableIds)
          if (relevance[id] != null) id: relevance[id]!,
      },
      preserveOrder: false,
    );
    final plan = decision.plan;
    final geometryPenalty =
        (decision.decisionCost * 0.52) + ((1.0 - plan.usedAreaRatio) * 0.9);
    return geometryPenalty + (missing * 1.25);
  }

  bool _isDeterministicallyBetter(_GroupingPlan a, _GroupingPlan b) {
    if (a.groups.length != b.groups.length) {
      return a.groups.length < b.groups.length;
    }
    for (var index = 0; index < a.groups.length; index++) {
      final aSize = a.groups[index].length;
      final bSize = b.groups[index].length;
      if (aSize != bSize) return aSize > bSize;
    }
    return false;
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
}

class _GroupingPlan {
  final double cost;
  final List<List<String>> groups;

  const _GroupingPlan({required this.cost, required this.groups});
}
