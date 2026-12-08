import 'dart:math' as math;

import '../../../core/map_engine/style/city_disclosure_scale.dart';
import '../../../core/map_engine/style/city_poi_disclosure_policy.dart';

final class TravelPlacePoiLabelPolicyCandidate {
  final String id;
  final String title;
  final bool selected;
  final bool isUserCreated;
  final bool isVisited;
  final bool isPlanned;
  final bool isWishlist;
  final bool isRefBacked;
  final bool isSupplemental;
  final bool isPredefined;
  final int editorialRank;
  final bool filterMatch;

  const TravelPlacePoiLabelPolicyCandidate({
    required this.id,
    required this.title,
    required this.selected,
    required this.isUserCreated,
    required this.isVisited,
    required this.isPlanned,
    required this.isWishlist,
    required this.isRefBacked,
    required this.isSupplemental,
    required this.isPredefined,
    int? editorialRank,
    @Deprecated('Use editorialRank') int? sourceIndex,
    this.filterMatch = false,
  }) : editorialRank = editorialRank ?? sourceIndex ?? 9999;

  @Deprecated('Use editorialRank')
  int get sourceIndex => editorialRank;

  String get stableId => id.trim();

  String? get validTitle => TravelPlacePoiLabelPolicy.validTitle(title);
}

final class TravelPlacePoiLabelPolicy {
  const TravelPlacePoiLabelPolicy._();

  static const double entryHeroLabelMinZoom =
      CityDisclosureScale.entryLabelMinZoom;

  static String? validTitle(String rawTitle) {
    final title = rawTitle.trim();
    if (title.isEmpty) return null;
    if (title.toLowerCase() == 'null') return null;
    return title;
  }

  static bool hasValidTitle(String rawTitle) => validTitle(rawTitle) != null;

  static int zoomBucket(double zoom) {
    if (!zoom.isFinite || zoom < entryHeroLabelMinZoom) return 0;
    return CityDisclosureScale.tierIndexForZoom(zoom) + 1;
  }

  static int policyBudgetForZoom(double zoom) {
    return zoomBucket(zoom) == 0 ? 0 : CityDisclosureScale.referenceSourceCap;
  }

  static int normalLabelBudgetForZoom(double zoom, {required int sourceCap}) {
    final budget = policyBudgetForZoom(zoom);
    return math.min(math.max(0, sourceCap), budget);
  }

  static Set<String> normalLabelableIds(
    Iterable<TravelPlacePoiLabelPolicyCandidate> candidates, {
    required String? selectedPoiId,
    required double zoom,
    required int sourceCap,
  }) {
    if (normalLabelBudgetForZoom(zoom, sourceCap: sourceCap) <= 0) {
      return const <String>{};
    }

    final selectedId = selectedPoiId?.trim();
    final ranked = <TravelPlacePoiLabelPolicyCandidate>[];
    for (final candidate in candidates) {
      final id = candidate.stableId;
      if (id.isEmpty || id == selectedId) continue;
      if (candidate.validTitle == null) continue;
      if (zoom < labelMinZoomFor(candidate)) continue;
      ranked.add(candidate);
    }

    ranked.sort(compareCandidates);
    return ranked
        .take(math.max(0, sourceCap))
        .map((candidate) => candidate.stableId)
        .toSet();
  }

  static String labelModeFor(
    TravelPlacePoiLabelPolicyCandidate candidate, {
    required bool enableLabels,
    required Set<String> normalLabelIds,
  }) {
    if (!enableLabels || candidate.validTitle == null) return 'none';
    if (candidate.selected) return 'selected';
    return normalLabelIds.contains(candidate.stableId) ? 'normal' : 'none';
  }

  static int renderPriority(
    TravelPlacePoiLabelPolicyCandidate candidate, {
    required String labelMode,
  }) {
    return CityPoiDisclosurePolicy.effectivePriority(
          editorialRank: candidate.editorialRank,
          editorialClass: editorialClassFor(candidate),
          userState: userStateFor(candidate),
          filterMatch: candidate.filterMatch,
          selected: candidate.selected,
        ) +
        (labelMode == 'normal' || labelMode == 'important' ? 1000 : 0);
  }

  static CityLabelPriorityClass priorityClassFor(
    TravelPlacePoiLabelPolicyCandidate candidate,
  ) {
    // The VNext catalog marks every packaged row as predefined, so that flag
    // alone cannot mean "city-scale landmark". Its stable source rank carries
    // the curation order without removing lower-ranked markers.
    if (candidate.isPredefined &&
        candidate.editorialRank < CityDisclosureScale.landmarkLabelRankLimit) {
      return CityLabelPriorityClass.landmark;
    }
    if ((candidate.isRefBacked ||
            candidate.isSupplemental ||
            candidate.isPredefined) &&
        candidate.editorialRank < CityDisclosureScale.curatedLabelRankLimit) {
      return CityLabelPriorityClass.curated;
    }
    return CityLabelPriorityClass.discovery;
  }

  /// Staggers labels within each semantic class instead of admitting an
  /// entire band on one camera frame. The old class-only threshold jumped
  /// from 16 to 51 Ankara labels around zoom 13.5; native collision cannot
  /// make that transition feel intentional even when it prevents overlap.
  static double labelMinZoomFor(TravelPlacePoiLabelPolicyCandidate candidate) {
    if (candidate.selected) return CityDisclosureScale.entryLabelMinZoom;
    final effectiveClass = CityPoiDisclosurePolicy.effectiveClass(
      editorialClass: editorialClassFor(candidate),
      userState: userStateFor(candidate),
      filterMatch: candidate.filterMatch,
    );
    return CityPoiDisclosurePolicy.labelMinZoom(effectiveClass);
  }

  static CityPoiSemanticClass editorialClassFor(
    TravelPlacePoiLabelPolicyCandidate candidate,
  ) => CityPoiDisclosurePolicy.editorialClassForRank(candidate.editorialRank);

  static CityPoiSemanticClass effectiveClassFor(
    TravelPlacePoiLabelPolicyCandidate candidate,
  ) => CityPoiDisclosurePolicy.effectiveClass(
    editorialClass: editorialClassFor(candidate),
    userState: userStateFor(candidate),
    filterMatch: candidate.filterMatch,
  );

  static CityPoiUserState userStateFor(
    TravelPlacePoiLabelPolicyCandidate candidate,
  ) {
    if (candidate.isUserCreated) return CityPoiUserState.userCreated;
    if (candidate.isVisited) return CityPoiUserState.visited;
    if (candidate.isPlanned) return CityPoiUserState.planned;
    if (candidate.isWishlist) return CityPoiUserState.wishlist;
    return CityPoiUserState.normal;
  }

  static int compareCandidates(
    TravelPlacePoiLabelPolicyCandidate left,
    TravelPlacePoiLabelPolicyCandidate right,
  ) {
    for (final compare in <int>[
      _compareBool(left.selected, right.selected),
      _compareBool(left.filterMatch, right.filterMatch),
      left.editorialRank.compareTo(right.editorialRank),
      _stableTitle(left).compareTo(_stableTitle(right)),
      left.stableId.compareTo(right.stableId),
    ]) {
      if (compare != 0) return compare;
    }
    return 0;
  }

  static String signaturePart(TravelPlacePoiLabelPolicyCandidate candidate) {
    return [
      candidate.editorialRank,
      candidate.stableId,
      candidate.validTitle ?? '<invalid>',
      candidate.selected,
      candidate.isUserCreated,
      candidate.isVisited,
      candidate.isPlanned,
      candidate.isWishlist,
      candidate.isRefBacked,
      candidate.isSupplemental,
      candidate.isPredefined,
      candidate.filterMatch,
    ].join('\u{1d}');
  }

  static int _compareBool(bool left, bool right) {
    if (left == right) return 0;
    return left ? -1 : 1;
  }

  static String _stableTitle(TravelPlacePoiLabelPolicyCandidate candidate) {
    return (candidate.validTitle ?? '').toLowerCase();
  }
}
