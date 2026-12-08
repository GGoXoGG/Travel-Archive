import 'dart:math' as math;

import '../../../core/map_engine/style/city_disclosure_scale.dart';

export '../../../core/map_engine/style/city_disclosure_scale.dart';

/// City marker states shared by the disclosure plan and both renderers.
/// The plan owns density decisions, while MapLibre and Flutter render it.
enum CityMarkerState {
  defaultPlace,
  landmark,
  memory,
  visited,
  saved,
  planned,
  userCreated,
  selected,
  cluster,
}

/// Marker roles for landmarks, discoveries, personal places, and selection.
enum CityMarkerPresentation { landmark, discovery, personal, selected }

class CityMapState {
  final double zoom;
  final String? selectedPoiId;
  final String? selectedCategory;
  final bool threeDimensional;
  final bool searchThisAreaVisible;

  const CityMapState({
    required this.zoom,
    this.selectedPoiId,
    this.selectedCategory,
    this.threeDimensional = true,
    this.searchThisAreaVisible = false,
  });

  CityMapState copyWith({
    double? zoom,
    String? selectedPoiId,
    bool clearSelection = false,
    String? selectedCategory,
    bool clearCategory = false,
    bool? threeDimensional,
    bool? searchThisAreaVisible,
  }) => CityMapState(
    zoom: zoom ?? this.zoom,
    selectedPoiId: clearSelection ? null : selectedPoiId ?? this.selectedPoiId,
    selectedCategory: clearCategory
        ? null
        : selectedCategory ?? this.selectedCategory,
    threeDimensional: threeDimensional ?? this.threeDimensional,
    searchThisAreaVisible: searchThisAreaVisible ?? this.searchThisAreaVisible,
  );
}

sealed class CityMapIntent {
  const CityMapIntent();
}

class CityMapCameraChanged extends CityMapIntent {
  final double zoom;
  final bool userInitiated;
  const CityMapCameraChanged({required this.zoom, this.userInitiated = true});
}

class CityMapSelectionChanged extends CityMapIntent {
  final String? poiId;
  const CityMapSelectionChanged(this.poiId);
}

class CityMapCategoryChanged extends CityMapIntent {
  final String? category;
  const CityMapCategoryChanged(this.category);
}

class CityMapDimensionChanged extends CityMapIntent {
  final bool threeDimensional;
  const CityMapDimensionChanged(this.threeDimensional);
}

abstract final class CityInteractionCoordinator {
  static CityMapState reduce(CityMapState state, CityMapIntent intent) =>
      switch (intent) {
        CityMapCameraChanged(:final zoom, :final userInitiated) =>
          state.copyWith(zoom: zoom, searchThisAreaVisible: userInitiated),
        CityMapSelectionChanged(:final poiId) => state.copyWith(
          selectedPoiId: poiId,
          clearSelection: poiId == null,
        ),
        CityMapCategoryChanged(:final category) => state.copyWith(
          selectedCategory: category,
          clearCategory: category == null,
        ),
        CityMapDimensionChanged(:final threeDimensional) => state.copyWith(
          threeDimensional: threeDimensional,
        ),
      };
}

class CityEngineV2Candidate {
  final String id;
  final String title;
  final String category;
  final double latitude;
  final double longitude;

  /// Immutable catalog/editorial ordering. User state never rewrites it.
  final int editorialRank;
  final bool selected;
  final bool isLandmark;
  final bool hasMemory;
  final bool isVisited;
  final bool isSaved;
  final bool isPlanned;
  final bool isUserCreated;

  const CityEngineV2Candidate({
    required this.id,
    required this.title,
    required this.category,
    required this.latitude,
    required this.longitude,
    int? editorialRank,
    @Deprecated('Use editorialRank') int? sourceIndex,
    this.selected = false,
    this.isLandmark = false,
    this.hasMemory = false,
    this.isVisited = false,
    this.isSaved = false,
    this.isPlanned = false,
    this.isUserCreated = false,
  }) : editorialRank = editorialRank ?? sourceIndex ?? 9999;

  @Deprecated('Use editorialRank')
  int get sourceIndex => editorialRank;

  bool get isUsable =>
      id.trim().isNotEmpty &&
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  bool get isPersonal =>
      hasMemory || isVisited || isSaved || isPlanned || isUserCreated;

  CityMarkerState get markerState {
    if (selected) return CityMarkerState.selected;
    if (isUserCreated) return CityMarkerState.userCreated;
    if (hasMemory) return CityMarkerState.memory;
    if (isVisited) return CityMarkerState.visited;
    if (isPlanned) return CityMarkerState.planned;
    if (isSaved) return CityMarkerState.saved;
    if (isLandmark) return CityMarkerState.landmark;
    return CityMarkerState.defaultPlace;
  }

  CityMarkerPresentation get presentation {
    if (selected) return CityMarkerPresentation.selected;
    if (isUserCreated) return CityMarkerPresentation.personal;
    if (isLandmark) return CityMarkerPresentation.landmark;
    return CityMarkerPresentation.discovery;
  }
}

class CityEngineV2Entry {
  final String id;
  final CityMarkerState state;
  final CityMarkerPresentation presentation;
  final String title;
  final String category;
  final double latitude;
  final double longitude;
  final int priority;
  final int editorialRank;
  final bool showLabel;
  final List<String> memberIds;
  final bool isCluster;

  const CityEngineV2Entry({
    required this.id,
    required this.state,
    required this.presentation,
    required this.title,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.priority,
    required this.editorialRank,
    required this.showLabel,
    this.memberIds = const <String>[],
    this.isCluster = false,
  });

  int get count => isCluster ? memberIds.length : 1;
}

/// Public output of the City V2 rewrite. `CityEngineV2Plan` is retained for
/// existing callers; new consumers should use CityDisclosurePlan.
class CityDisclosurePlan {
  final CitySemanticZoomTier tier;
  final int sourceBudget;
  final List<CityEngineV2Entry> entries;
  final int hiddenPoiCount;

  const CityDisclosurePlan({
    required this.tier,
    required this.sourceBudget,
    required this.entries,
    required this.hiddenPoiCount,
  });

  int get clusterCount => entries.where((entry) => entry.isCluster).length;
  int get poiCount => entries.length;
}

typedef CityEngineV2Plan = CityDisclosurePlan;

abstract final class CityEngineV2 {
  static CitySemanticZoomTier tierForZoom(double zoom) =>
      CityDisclosureScale.tierForZoom(zoom);

  /// Source membership has one safety ceiling, not a zoom-dependent product
  /// cap. POI discovery must not turn 94 eligible places into twelve dots.
  static int sourceBudgetFor(CitySemanticZoomTier tier) =>
      CityDisclosureScale.referenceSourceCap;

  static CityDisclosurePlan plan({
    required Iterable<CityEngineV2Candidate> candidates,
    required double zoom,
    int? sourceBudgetOverride,
  }) {
    final tier = tierForZoom(zoom);
    final sourceBudget = math.max(
      0,
      math.min(
        sourceBudgetFor(tier),
        sourceBudgetOverride ?? sourceBudgetFor(tier),
      ),
    );
    final usable = candidates.where((candidate) => candidate.isUsable).toList()
      ..sort(_compare);
    final selected = usable.where((candidate) => candidate.selected).toList();
    final selectedIds = selected
        .map((candidate) => candidate.id.trim())
        .toSet();
    final remaining = math.max(0, sourceBudget - selected.length);
    final eligible = _eligibleForTier(
      usable,
      tier,
    ).where((candidate) => !selectedIds.contains(candidate.id.trim())).toList();
    // A city with no curated anchors must still be explorable.
    final fallback = eligible.isEmpty
        ? usable.where(
            (candidate) => !selectedIds.contains(candidate.id.trim()),
          )
        : eligible;
    final disclosed = <CityEngineV2Candidate>[
      ...selected,
      ...fallback.take(remaining),
    ];
    // `disclosed` consists of rows already in the app database. Online
    // discovery candidates use the temporary annotation surface below and do
    // not get labels until they become a persisted POI.
    final entries = _entriesFor(disclosed: disclosed)
      ..sort((left, right) {
        final priority = right.priority.compareTo(left.priority);
        return priority != 0 ? priority : left.id.compareTo(right.id);
      });

    return CityDisclosurePlan(
      tier: tier,
      sourceBudget: sourceBudget,
      entries: List<CityEngineV2Entry>.unmodifiable(entries),
      hiddenPoiCount: math.max(0, usable.length - disclosed.length),
    );
  }

  static Iterable<CityEngineV2Candidate> _eligibleForTier(
    List<CityEngineV2Candidate> candidates,
    CitySemanticZoomTier tier,
  ) => candidates;

  static List<CityEngineV2Entry> _entriesFor({
    required List<CityEngineV2Candidate> disclosed,
  }) {
    return disclosed.map(_entryFor).toList(growable: false);
  }

  static CityEngineV2Entry _entryFor(CityEngineV2Candidate candidate) =>
      CityEngineV2Entry(
        id: candidate.id.trim(),
        state: candidate.markerState,
        presentation: candidate.presentation,
        title: candidate.title.trim(),
        category: candidate.category.trim(),
        latitude: candidate.latitude,
        longitude: candidate.longitude,
        priority: _priority(candidate),
        editorialRank: candidate.editorialRank,
        // Every valid persisted title reaches the native collision engine. Zoom
        // admission and physical placement are renderer concerns.
        showLabel: candidate.title.trim().isNotEmpty,
      );

  static int _priority(CityEngineV2Candidate candidate) {
    var value = math.max(0, 10000 - candidate.editorialRank);
    if (candidate.isLandmark) value += 12000;
    // Mutable user state is deliberately absent. The native disclosure policy
    // applies its one bounded bonus when producing the final feature priority.
    if (candidate.selected) value += 1000000;
    return value;
  }

  static int _compare(CityEngineV2Candidate left, CityEngineV2Candidate right) {
    final priority = _priority(right).compareTo(_priority(left));
    if (priority != 0) return priority;
    final title = left.title.toLowerCase().compareTo(right.title.toLowerCase());
    return title != 0 ? title : left.id.compareTo(right.id);
  }
}
