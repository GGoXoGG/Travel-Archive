import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../../core/map_engine/core/map_engine_diff.dart';
import '../../../../core/map_engine/native_annotations/app_map_feature.dart';
import '../../../../core/map_engine/native_annotations/app_map_feature_geojson_builder.dart';
import '../../../../core/map_engine/style/map_visual_tokens.dart';
import '../../../../core/map_engine/style/city_poi_spatial_disclosure.dart';
import '../../../../core/poi/poi_category_catalog.dart';
import '../../../../core/utils/cluster_helper.dart';
import '../../../place_map/domain/poi_display.dart';
import '../../application/city_engine_v2.dart';
import '../../application/travel_place_poi_label_policy.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_collision_runtime.dart';
import 'travel_place_map_native_annotation_models.dart';
import '../../../../core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';

export 'travel_place_map_native_annotation_models.dart';

void _logTravelMapAnnotationPlan(String message) {
  if (kDebugMode) debugPrint(message);
}

String _travelMapAnnotationSuppressedSuffix(int suppressed) {
  return suppressed > 0 ? ' suppressedSinceLastLog=$suppressed' : '';
}

String _travelMapAnnotationYesNo(bool value) => value ? 'yes' : 'no';

Map<String, int> travelMapNativeLabelModeCounts(
  Iterable<AppMapFeature> features,
) {
  final counts = <String, int>{};
  for (final feature in features) {
    counts.update(feature.labelMode, (value) => value + 1, ifAbsent: () => 1);
  }
  return Map<String, int>.unmodifiable(counts);
}

String travelMapNativeLabelModeSummary(Map<String, int> counts) {
  const orderedModes = <String>[
    AppMapFeatureLabelMode.none,
    AppMapFeatureLabelMode.normal,
    AppMapFeatureLabelMode.selected,
  ];
  return orderedModes.map((mode) => '$mode:${counts[mode] ?? 0}').join(',');
}

int travelMapNativeValidPoiTitleCount(Iterable<AppMapFeature> features) {
  return features
      .where(
        (feature) =>
            feature.kind == AppMapFeatureKind.poi &&
            feature.title.trim().isNotEmpty,
      )
      .length;
}

int travelMapNativeExpectedLabelCount(Iterable<AppMapFeature> features) {
  return features
      .where(
        (feature) =>
            feature.labelMode == AppMapFeatureLabelMode.normal ||
            feature.labelMode == AppMapFeatureLabelMode.selected,
      )
      .length;
}

TravelMapNativeAnnotationPlan buildTravelMapMinimalNativeAnnotationPlan({
  required Iterable<PoiDisplay> pois,
  PoiDisplay? selectedPoi,
  bool enableLabels = false,
  double zoom = 12,
  int zoomTier = 1,
  int limit = travelPlaceNativePoiSourceCap,
  void Function(TravelMapHotLogBuilder buildMessage)? logDebugMessage,
  void Function(TravelMapHotLogBuilder buildMessage)?
  logLabelPolicyVisibleMessage,
}) {
  final indexedPois = pois.indexed.toList(growable: false);
  final selectedPoiId = selectedPoi?.id.trim();
  final labelCandidates = [
    for (final indexedPoi in indexedPois)
      _travelMapPoiLabelPolicyCandidate(
        indexedPoi.$2,
        selected:
            selectedPoiId != null && indexedPoi.$2.id.trim() == selectedPoiId,
        fallbackEditorialRank: indexedPoi.$1,
      ),
  ];
  final labelablePoiIds = enableLabels
      ? TravelPlacePoiLabelPolicy.normalLabelableIds(
          labelCandidates,
          selectedPoiId: selectedPoiId,
          zoom: zoom,
          sourceCap: limit,
        )
      : const <String>{};
  final validLabelCandidateCount = labelCandidates
      .where(
        (candidate) =>
            candidate.stableId.isNotEmpty && candidate.validTitle != null,
      )
      .length;
  TravelPlacePoiLabelPolicyCandidate? selectedCandidate;
  final hasSelectedId = selectedPoiId != null && selectedPoiId.isNotEmpty;
  if (hasSelectedId) {
    for (final candidate in labelCandidates) {
      if (candidate.stableId == selectedPoiId) {
        selectedCandidate = candidate;
        break;
      }
    }
  }
  final features = <AppMapFeature>[];
  final poiByAppId = <String, PoiDisplay>{};
  var skippedInvalidCoordinates = 0;

  for (var index = 0; index < indexedPois.length; index++) {
    final indexedPoi = indexedPois[index];
    final poi = indexedPoi.$2;
    final candidate = labelCandidates[index];
    final feature = _travelMapNativeMinimalPoiFeature(
      poi,
      selected: candidate.selected,
      enableLabels: enableLabels,
      normalLabelIds: labelablePoiIds,
      labelCandidate: candidate,
    );
    if (feature == null) continue;
    if (!feature.hasUsableCoordinates) {
      skippedInvalidCoordinates++;
      continue;
    }
    features.add(feature);
    poiByAppId[feature.appId] = poi;
  }

  final semanticFeatures = AppMapFeatureGeoJsonBuilder.semanticFeatures(
    features,
    limit: limit,
  );
  final normalLabelFeatures = semanticFeatures
      .where((feature) => feature.labelMode == AppMapFeatureLabelMode.normal)
      .toList(growable: false);
  final selectedLabel = semanticFeatures.any(
    (feature) => feature.labelMode == AppMapFeatureLabelMode.selected,
  );
  logLabelPolicyVisibleMessage?.call(
    (suppressed) => travelMapNativeLabelPolicyVisibleMessage(
      zoom: zoom,
      policyBudget: TravelPlacePoiLabelPolicy.policyBudgetForZoom(zoom),
      sourceCap: limit,
      validCandidates: validLabelCandidateCount,
      normalLabelCount: normalLabelFeatures.length,
      hasSelectedId: hasSelectedId,
      selectedHasValidTitle: selectedCandidate?.validTitle != null,
      selectedLabel: selectedLabel,
      normalLabelSample: normalLabelFeatures
          .take(3)
          .map((feature) => feature.title),
      suppressed: suppressed,
    ),
  );
  final renderedAppIds = semanticFeatures
      .map((feature) => feature.appId)
      .toSet();
  final logPlan = logDebugMessage;
  if (logPlan == null) {
    final sample = _travelMapNativeMinimalPlanSample(semanticFeatures);
    _logTravelMapAnnotationPlan(
      'PASS WITH NOTES: Travel Place R1 native minimal plan totalInput=${pois.length} '
      'validFeatures=${semanticFeatures.length} cap=$limit '
      'zoom=${zoom.toStringAsFixed(2)} zoomTier=$zoomTier '
      'skippedInvalidCoordinates=$skippedInvalidCoordinates sample=$sample.',
    );
  } else {
    logPlan(
      (suppressed) =>
          'PASS WITH NOTES: Travel Place R1 native minimal plan totalInput=${pois.length} '
          'validFeatures=${semanticFeatures.length} cap=$limit '
          'zoom=${zoom.toStringAsFixed(2)} zoomTier=$zoomTier '
          'skippedInvalidCoordinates=$skippedInvalidCoordinates '
          'sample=${_travelMapNativeMinimalPlanSample(semanticFeatures)}'
          '${_travelMapAnnotationSuppressedSuffix(suppressed)}.',
    );
  }

  return TravelMapNativeAnnotationPlan(
    features: semanticFeatures,
    poiByAppId: Map<String, PoiDisplay>.fromEntries(
      poiByAppId.entries.where((entry) => renderedAppIds.contains(entry.key)),
    ),
    clusterByAppId: const <String, TravelMapCluster>{},
  );
}

String travelMapNativeLabelPolicyVisibleMessage({
  required double zoom,
  required int policyBudget,
  required int sourceCap,
  required int validCandidates,
  required int normalLabelCount,
  required bool hasSelectedId,
  required bool selectedHasValidTitle,
  required bool selectedLabel,
  required Iterable<String> normalLabelSample,
  int suppressed = 0,
}) {
  final sample = normalLabelSample
      .map((label) => label.trim())
      .where((label) => label.isNotEmpty)
      .take(3)
      .join(' | ');
  return 'TravelPlaceLabelPolicy visible '
      'zoom=${zoom.toStringAsFixed(2)} '
      'budget=$policyBudget sourceCap=$sourceCap '
      'valid=$validCandidates normal=$normalLabelCount '
      'selectedId=${_travelMapAnnotationYesNo(hasSelectedId)} '
      'selectedHasValidTitle=${_travelMapAnnotationYesNo(selectedHasValidTitle)} '
      'selectedLabel=${_travelMapAnnotationYesNo(selectedLabel)} '
      'sample=${sample.isEmpty ? 'none' : sample}'
      '${_travelMapAnnotationSuppressedSuffix(suppressed)}.';
}

String _travelMapNativeMinimalPlanSample(Iterable<AppMapFeature> features) {
  return features
      .take(5)
      .map(
        (feature) =>
            '${feature.appId}@${feature.lat.toStringAsFixed(5)},'
            '${feature.lon.toStringAsFixed(5)}',
      )
      .join(' ; ');
}

String travelMapNativePlanPoiSurfaceHash(
  Iterable<PoiDisplay> pois, {
  required String? selectedPoiId,
  required bool labelEnabled,
  required int sourceCap,
}) {
  // Selection and personal state belong to sparse overlay channels.
  final values = <String>['cap=$sourceCap', 'labelEnabled=$labelEnabled'];
  var referenceIndex = 0;
  for (final poi in pois) {
    if (poi.isUserCreated) continue;
    values.add(
      <Object>[
        referenceIndex++,
        poi.id.trim(),
        poi.lat,
        poi.lon,
        poi.editorialRank,
        travelMapNativeAnnotationTitleForPoi(poi),
        poi.type.trim(),
        poi.poi.source.trim(),
        poi.surfaceSource.name,
        poi.nameSource.name,
        poi.isRefBacked,
        poi.isSupplemental,
        poi.isPredefined,
      ].join('\u{1d}'),
    );
  }
  return MapEngineStableHash.hashPoiFeatureKeys(values);
}

String travelMapNativePlanStatusHash(Iterable<PoiDisplay> pois) {
  return MapEngineStableHash.hashPoiFeatureKeys(
    pois.map(
      (poi) => '${poi.id.trim()}=${_travelMapNativeAnnotationStatus(poi)}',
    ),
  );
}

/// Fingerprints stable native label candidates. Zoom admission is layer style
/// state and intentionally does not participate in source invalidation.
String travelMapNativeLabelAdmissionFingerprint(
  Iterable<PoiDisplay> pois, {
  required String? selectedPoiId,
  required double zoom,
  required bool labelEnabled,
  required int sourceCap,
}) {
  if (!labelEnabled) return 'labels-disabled';
  final candidates = <TravelPlacePoiLabelPolicyCandidate>[
    for (final indexed in pois.indexed)
      _travelMapPoiLabelPolicyCandidate(
        indexed.$2,
        selected: indexed.$2.id.trim() == selectedPoiId?.trim(),
        fallbackEditorialRank: indexed.$1,
      ),
  ];
  final selectedId = selectedPoiId?.trim();
  final ids =
      candidates
          .where(
            (candidate) =>
                candidate.stableId.isNotEmpty &&
                candidate.stableId != selectedId &&
                candidate.validTitle != null,
          )
          .take(sourceCap)
          .map((candidate) => candidate.stableId)
          .toList()
        ..sort();
  return MapEngineStableHash.hashPoiFeatureKeys(ids);
}

AppMapFeature? _travelMapNativeMinimalPoiFeature(
  PoiDisplay poi, {
  bool selected = false,
  bool enableLabels = false,
  Set<String> normalLabelIds = const <String>{},
  required TravelPlacePoiLabelPolicyCandidate labelCandidate,
}) {
  final domainId = poi.id.trim();
  if (domainId.isEmpty) return null;
  final title = labelCandidate.validTitle ?? '';
  final labelMode = enableLabels
      ? TravelPlacePoiLabelPolicy.labelModeFor(
          labelCandidate,
          enableLabels: enableLabels,
          normalLabelIds: normalLabelIds,
        )
      : AppMapFeatureLabelMode.none;

  final priority = TravelPlacePoiLabelPolicy.renderPriority(
    labelCandidate,
    labelMode: labelMode,
  );
  return AppMapFeature(
    appId: travelMapNativePoiAppId(poi),
    domainId: domainId,
    title: title,
    kind: AppMapFeatureKind.poi,
    status: _travelMapNativeAnnotationStatus(poi),
    selected: selected,
    userCreated: poi.isUserCreated,
    category: poi.type,
    categoryFamily: _travelMapCategoryFamily(poi.type),
    markerStyle: 'badge',
    editorialRank: labelCandidate.editorialRank,
    semanticIconImage: semanticPoiIconImageId(
      poi.type,
      status: poi.status,
      userCreated: poi.isUserCreated,
    ),
    priority: priority,
    collisionRank: travelMapCollisionSortKey(
      poi,
      selected: selected,
      priority: priority,
    ),
    labelMode: labelMode,
    minZoom: TravelPlacePoiLabelPolicy.labelMinZoomFor(labelCandidate),
    lat: poi.lat,
    lon: poi.lon,
  );
}

String travelMapNativeMinimalPoiLabelMode({
  required String title,
  required bool selected,
  required double zoom,
  bool showLabel = true,
}) {
  const id = 'candidate';
  final candidate = TravelPlacePoiLabelPolicyCandidate(
    id: id,
    title: title,
    selected: selected,
    isUserCreated: false,
    isVisited: false,
    isPlanned: false,
    isWishlist: false,
    isRefBacked: false,
    isSupplemental: false,
    isPredefined: false,
    editorialRank: 0,
  );
  final normalLabelIds =
      showLabel &&
          zoom.isFinite &&
          zoom >= travelPlaceNativePoiLabelsVisibleFromZoom
      ? const <String>{id}
      : const <String>{};
  return TravelPlacePoiLabelPolicy.labelModeFor(
    candidate,
    enableLabels: true,
    normalLabelIds: normalLabelIds,
  );
}

Set<String> travelMapNativeLabelablePoiIds(
  Iterable<PoiDisplay> pois, {
  required String? selectedPoiId,
  required double zoom,
}) {
  final candidates = <TravelPlacePoiLabelPolicyCandidate>[];
  for (final indexedPoi in pois.indexed) {
    final poi = indexedPoi.$2;
    candidates.add(
      _travelMapPoiLabelPolicyCandidate(
        poi,
        selected: poi.id.trim() == selectedPoiId?.trim(),
        fallbackEditorialRank: indexedPoi.$1,
      ),
    );
  }
  return TravelPlacePoiLabelPolicy.normalLabelableIds(
    candidates,
    selectedPoiId: selectedPoiId,
    zoom: zoom,
    sourceCap: travelPlaceNativePoiSourceCap,
  );
}

int travelMapNativeLabelBudgetForZoom(double zoom) {
  return TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
    zoom,
    sourceCap: travelPlaceNativePoiSourceCap,
  );
}

/// Converts the City Engine V2 semantic plan into native render channels.
TravelMapNativeAnnotationPlan buildTravelMapCityEngineV2AnnotationPlan({
  required Iterable<PoiDisplay> pois,
  required PoiDisplay? selectedPoi,
  required double zoom,
  String? selectedCategory,
  int limit = travelPlaceNativePoiSourceCap,
  bool selectedMemoryPreviewActive = false,
}) {
  final rows = pois.toList(growable: false);
  final referenceRows = rows
      .where((poi) => !poi.isUserCreated)
      .toList(growable: false);
  final poiById = <String, PoiDisplay>{
    for (final poi in referenceRows)
      if (poi.id.trim().isNotEmpty) poi.id.trim(): poi,
  };

  // Every reference row remains a native source member at every zoom. Mutable
  // state changes only stable feature properties; it never creates a second
  // low-zoom entity beside the reference cluster.
  final semanticPlan = CityEngineV2.plan(
    zoom: zoom,
    sourceBudgetOverride: math.min(
      limit,
      CityEngineV2.sourceBudgetFor(CityEngineV2.tierForZoom(zoom)),
    ),
    candidates: [
      for (final indexedPoi in referenceRows.indexed)
        CityEngineV2Candidate(
          id: indexedPoi.$2.id,
          title: travelMapNativeAnnotationTitleForPoi(indexedPoi.$2),
          category: indexedPoi.$2.type,
          latitude: indexedPoi.$2.lat,
          longitude: indexedPoi.$2.lon,
          editorialRank: indexedPoi.$2.editorialRank,
          selected: false,
          isLandmark: indexedPoi.$2.isRefBacked || indexedPoi.$2.isPredefined,
          isVisited: indexedPoi.$2.isVisited,
          isSaved: indexedPoi.$2.isWishlist,
          isPlanned: indexedPoi.$2.isPlanned,
          isUserCreated: false,
        ),
    ],
  );

  final referenceEntries = <TravelMapMarkerEntry>[];
  for (final entry in semanticPlan.entries) {
    if (entry.isCluster) {
      final members = entry.memberIds
          .map((id) => poiById[id])
          .whereType<PoiDisplay>()
          .toList(growable: false);
      if (members.length < 2) continue;
      referenceEntries.add(
        TravelMapMarkerEntry.cluster(
          cluster: TravelMapCluster(
            pois: members,
            lat: entry.latitude,
            lon: entry.longitude,
          ),
          sortIndex: referenceEntries.length,
        ),
      );
      continue;
    }
    final poi = poiById[entry.id];
    if (poi == null) continue;
    referenceEntries.add(
      TravelMapMarkerEntry.poi(
        poi: poi,
        selected: false,
        showLabel: entry.showLabel,
        sortIndex: entry.editorialRank,
      ),
    );
  }

  final referencePlan = buildTravelMapNativeAnnotationPlan(
    markerPlan: TravelMapMarkerPlan(
      normalEntries: List<TravelMapMarkerEntry>.unmodifiable(referenceEntries),
      selectedEntries: const <TravelMapMarkerEntry>[],
      omittedMarkerCount: semanticPlan.hiddenPoiCount,
    ),
    activeCategory: selectedCategory,
  );

  final personalRows = rows
      .where((poi) => poi.isUserCreated)
      .toList(growable: false);
  final userPlan = buildTravelMapNativeAnnotationPlan(
    markerPlan: TravelMapMarkerPlan(
      normalEntries: [
        for (final indexedPoi in personalRows.indexed)
          TravelMapMarkerEntry.poi(
            poi: indexedPoi.$2,
            selected: false,
            showLabel: true,
            sortIndex: indexedPoi.$1,
          ),
      ],
      selectedEntries: const <TravelMapMarkerEntry>[],
      omittedMarkerCount: 0,
    ),
    activeCategory: selectedCategory,
  );

  final selectedPlan = selectedPoi == null
      ? const TravelMapNativeAnnotationPlan(
          features: <AppMapFeature>[],
          referenceFeatures: <AppMapFeature>[],
          userFeatures: <AppMapFeature>[],
          selectedFeatures: <AppMapFeature>[],
          poiByAppId: <String, PoiDisplay>{},
          clusterByAppId: <String, TravelMapCluster>{},
        )
      : buildTravelMapNativeAnnotationPlan(
          markerPlan: TravelMapMarkerPlan(
            normalEntries: const <TravelMapMarkerEntry>[],
            selectedEntries: <TravelMapMarkerEntry>[
              TravelMapMarkerEntry.poi(
                poi: selectedPoi,
                selected: true,
                showLabel: true,
                sortIndex: 0,
              ),
            ],
            omittedMarkerCount: 0,
          ),
          selectedMemoryPreviewActive: selectedMemoryPreviewActive,
        );

  final combinedPoiByAppId = <String, PoiDisplay>{
    ...referencePlan.poiByAppId,
    ...userPlan.poiByAppId,
    ...selectedPlan.poiByAppId,
  };
  final combinedClusters = <String, TravelMapCluster>{
    ...referencePlan.clusterByAppId,
  };
  final referenceFeatures = List<AppMapFeature>.unmodifiable(
    referencePlan.features,
  );
  final userFeatures = List<AppMapFeature>.unmodifiable(userPlan.features);
  final selectedFeatures = List<AppMapFeature>.unmodifiable(
    selectedPlan.features,
  );
  return TravelMapNativeAnnotationPlan(
    features: List<AppMapFeature>.unmodifiable(<AppMapFeature>[
      ...referenceFeatures,
      ...userFeatures,
      ...selectedFeatures,
    ]),
    referenceFeatures: referenceFeatures,
    userFeatures: userFeatures,
    selectedFeatures: selectedFeatures,
    channelized: true,
    poiByAppId: Map<String, PoiDisplay>.unmodifiable(combinedPoiByAppId),
    clusterByAppId: Map<String, TravelMapCluster>.unmodifiable(
      combinedClusters,
    ),
  );
}

/// Rebuilds only the tiny City selection channel.
///
/// Reference disclosure/clustering and user-memory overlays are reused byte
/// for byte. This is the common A -> B selection path and is intentionally
/// separate from the City Engine V2 reference planner.
TravelMapNativeAnnotationPlan updateTravelMapNativeSelectionChannel({
  required TravelMapNativeAnnotationPlan currentPlan,
  required PoiDisplay? selectedPoi,
  bool selectedMemoryPreviewActive = false,
}) {
  final selectedPlan = selectedPoi == null
      ? const TravelMapNativeAnnotationPlan(
          features: <AppMapFeature>[],
          referenceFeatures: <AppMapFeature>[],
          userFeatures: <AppMapFeature>[],
          selectedFeatures: <AppMapFeature>[],
          poiByAppId: <String, PoiDisplay>{},
          clusterByAppId: <String, TravelMapCluster>{},
        )
      : buildTravelMapNativeAnnotationPlan(
          markerPlan: TravelMapMarkerPlan(
            normalEntries: const <TravelMapMarkerEntry>[],
            selectedEntries: <TravelMapMarkerEntry>[
              TravelMapMarkerEntry.poi(
                poi: selectedPoi,
                selected: true,
                showLabel: true,
                sortIndex: 0,
              ),
            ],
            omittedMarkerCount: 0,
          ),
          selectedMemoryPreviewActive: selectedMemoryPreviewActive,
        );
  final selectedFeatures = List<AppMapFeature>.unmodifiable(
    selectedPlan.features.take(1),
  );
  final stableFeatureIds = <String>{
    for (final feature in currentPlan.referenceFeatures) feature.appId,
    for (final feature in currentPlan.userFeatures) feature.appId,
  };
  final stablePoiByAppId = <String, PoiDisplay>{
    for (final entry in currentPlan.poiByAppId.entries)
      if (stableFeatureIds.contains(entry.key)) entry.key: entry.value,
  };
  return TravelMapNativeAnnotationPlan(
    features: List<AppMapFeature>.unmodifiable(<AppMapFeature>[
      ...currentPlan.referenceFeatures,
      ...currentPlan.userFeatures,
      ...selectedFeatures,
    ]),
    referenceFeatures: currentPlan.referenceFeatures,
    userFeatures: currentPlan.userFeatures,
    selectedFeatures: selectedFeatures,
    channelized: true,
    poiByAppId: Map<String, PoiDisplay>.unmodifiable(<String, PoiDisplay>{
      ...stablePoiByAppId,
      ...selectedPlan.poiByAppId,
    }),
    clusterByAppId: currentPlan.clusterByAppId,
  );
}

/// A selected POI owns the dedicated selected channel. Suppress the same
/// domain object from stable reference/user payloads so its dot and label are
/// not rendered twice at one coordinate. The input remains untouched, which
/// lets the previous selection return when A -> B reuses the stable plan.
List<AppMapFeature> travelMapFeaturesExcludingSelectedPoi({
  required Iterable<AppMapFeature> features,
  required Iterable<AppMapFeature> selectedFeatures,
}) {
  final selectedDomainIds = <String>{
    for (final feature in selectedFeatures)
      if (feature.domainId.trim().isNotEmpty) feature.domainId.trim(),
  };
  if (selectedDomainIds.isEmpty) {
    return List<AppMapFeature>.unmodifiable(features);
  }
  return List<AppMapFeature>.unmodifiable(
    features.where(
      (feature) => !selectedDomainIds.contains(feature.domainId.trim()),
    ),
  );
}

TravelMapNativeAnnotationPlan buildTravelMapNativeAnnotationPlan({
  required TravelMapMarkerPlan markerPlan,
  bool neutralPersonalState = false,
  String? activeCategory,
  bool selectedMemoryPreviewActive = false,
}) {
  final bestFeaturesByAppId = <String, AppMapFeature>{};
  final poiByAppId = <String, PoiDisplay>{};
  final clusterByAppId = <String, TravelMapCluster>{};
  final spatialCandidates = [
    for (final entry in markerPlan.normalEntries)
      if (entry.poi case final poi?)
        if (activeCategory == null ||
            activeCategory.trim().isEmpty ||
            PoiCategoryCatalog.matches(poi.type, activeCategory))
          CityPoiSpatialCandidate(
            id: poi.id,
            lat: poi.lat,
            lon: poi.lon,
            rank: poi.editorialRank,
          ),
  ];
  final spatialLabels = CityPoiSpatialDisclosure.labelMinZooms(
    spatialCandidates,
  );
  final spatialIcons = CityPoiSpatialDisclosure.iconMinZooms(spatialCandidates);
  final spatialIconOrder = {
    for (final entry in spatialIcons.keys.indexed) entry.$2: entry.$1,
  };

  void addFeature(
    AppMapFeature? feature, {
    PoiDisplay? poi,
    TravelMapCluster? cluster,
  }) {
    if (feature == null) return;
    final previous = bestFeaturesByAppId[feature.appId];
    if (previous != null && previous.priority >= feature.priority) return;

    bestFeaturesByAppId[feature.appId] = feature;
    if (poi != null) poiByAppId[feature.appId] = poi;
    if (cluster != null) clusterByAppId[feature.appId] = cluster;
  }

  for (final entry in <TravelMapMarkerEntry>[
    ...markerPlan.normalEntries,
    ...markerPlan.selectedEntries,
  ]) {
    switch (entry.kind) {
      case TravelMapMarkerKind.poi:
        addFeature(
          _travelMapNativePoiFeature(
            entry,
            neutralPersonalState: neutralPersonalState,
            activeCategory: activeCategory,
            selectedMemoryPreviewActive: selectedMemoryPreviewActive,
            spatialLabelMinZoom: spatialLabels[entry.poi?.id],
            spatialIconMinZoom: spatialIcons[entry.poi?.id],
            spatialIconOrder: spatialIconOrder[entry.poi?.id],
          ),
          poi: entry.poi,
        );
        break;
      case TravelMapMarkerKind.cluster:
        addFeature(
          _travelMapNativeClusterFeature(entry),
          cluster: entry.cluster,
        );
        break;
    }
  }

  final features = AppMapFeatureGeoJsonBuilder.semanticFeatures(
    bestFeaturesByAppId.values,
    limit: travelPlaceMapMarkerCap,
  );
  final renderedAppIds = features.map((feature) => feature.appId).toSet();

  return TravelMapNativeAnnotationPlan(
    features: features,
    referenceFeatures: features,
    userFeatures: const <AppMapFeature>[],
    selectedFeatures: const <AppMapFeature>[],
    poiByAppId: Map<String, PoiDisplay>.fromEntries(
      poiByAppId.entries.where((entry) => renderedAppIds.contains(entry.key)),
    ),
    clusterByAppId: Map<String, TravelMapCluster>.fromEntries(
      clusterByAppId.entries.where(
        (entry) => renderedAppIds.contains(entry.key),
      ),
    ),
  );
}

AppMapFeature? _travelMapNativePoiFeature(
  TravelMapMarkerEntry entry, {
  bool neutralPersonalState = false,
  String? activeCategory,
  bool selectedMemoryPreviewActive = false,
  double? spatialLabelMinZoom,
  double? spatialIconMinZoom,
  int? spatialIconOrder,
}) {
  final poi = entry.poi;
  if (poi == null) return null;
  final domainId = poi.id.trim();
  if (domainId.isEmpty) return null;
  final title = travelMapNativeAnnotationTitleForPoi(poi);

  final filterMatch =
      activeCategory != null &&
      activeCategory.trim().isNotEmpty &&
      PoiCategoryCatalog.matches(poi.type, activeCategory);
  final filterActive =
      activeCategory != null && activeCategory.trim().isNotEmpty;
  final labelCandidate = _travelMapPoiLabelPolicyCandidate(
    poi,
    selected: !neutralPersonalState && entry.selected,
    fallbackEditorialRank: entry.sortIndex,
    filterMatch: filterMatch,
  );
  final priority = TravelPlacePoiLabelPolicy.renderPriority(
    labelCandidate,
    labelMode: entry.showLabel
        ? AppMapFeatureLabelMode.normal
        : AppMapFeatureLabelMode.none,
  );
  final disclosureClass = TravelPlacePoiLabelPolicy.effectiveClassFor(
    labelCandidate,
  );
  return AppMapFeature(
    appId: travelMapNativePoiAppId(poi),
    domainId: domainId,
    title: title,
    kind: AppMapFeatureKind.poi,
    status: neutralPersonalState
        ? 'default'
        : _travelMapNativeAnnotationStatus(poi),
    selected: neutralPersonalState ? false : entry.selected,
    userCreated: neutralPersonalState ? false : poi.isUserCreated,
    category: poi.type,
    categoryFamily: _travelMapCategoryFamily(poi.type),
    markerStyle: 'badge',
    disclosureClass: disclosureClass.name,
    editorialRank: labelCandidate.editorialRank,
    filterMatch: filterMatch,
    filterActive: filterActive,
    semanticIconImage: cityPoiIconImageId(
      poi.type,
      status: poi.status,
      userCreated: poi.isUserCreated,
    ),
    priority: priority,
    collisionRank: travelMapCollisionSortKey(
      poi,
      selected: !neutralPersonalState && entry.selected,
      neutralPersonalState: neutralPersonalState,
      priority: priority,
    ),
    labelMode: selectedMemoryPreviewActive && entry.selected
        ? AppMapFeatureLabelMode.selectedMemoryPreview
        : _travelMapNativePoiLabelMode(entry, title),
    iconMinZoom: spatialIconMinZoom,
    iconOrder: spatialIconOrder,
    minZoom: math.min(
      spatialLabelMinZoom ?? 18,
      _travelMapNativeLabelMinZoom(
        poi,
        selected: entry.selected,
        neutralPersonalState: neutralPersonalState,
        editorialRank: entry.sortIndex,
        filterMatch: filterMatch,
      ),
    ),
    lat: poi.lat,
    lon: poi.lon,
  );
}

AppMapFeature? _travelMapNativeClusterFeature(TravelMapMarkerEntry entry) {
  final cluster = entry.cluster;
  if (cluster == null) return null;
  final domainId = travelMapNativeClusterDomainId(cluster);

  return AppMapFeature(
    appId: travelMapNativeClusterAppId(cluster),
    domainId: domainId,
    title: '${cluster.count}',
    kind: AppMapFeatureKind.cluster,
    status: 'default',
    selected: false,
    category: 'cluster',
    priority: travelMapNativeAnnotationPriorityForEntry(entry),
    labelMode: AppMapFeatureLabelMode.count,
    lat: cluster.lat,
    lon: cluster.lon,
    clusterCount: cluster.count,
  );
}

String travelMapNativePoiAppId(PoiDisplay poi) {
  return 'poi:${poi.id.trim()}';
}

String travelMapNativeClusterAppId(TravelMapCluster cluster) {
  return 'cluster:${travelMapNativeClusterDomainId(cluster)}';
}

String travelMapNativeClusterDomainId(TravelMapCluster cluster) {
  final ids = cluster.pois.map((poi) => poi.id).toList(growable: false)..sort();
  final seed =
      '${ids.join('|')}@${cluster.lat.toStringAsFixed(5)},'
      '${cluster.lon.toStringAsFixed(5)}:${cluster.count}';
  return 'c${cluster.count}-${_stableTravelMapHash(seed)}';
}

String travelMapNativeAnnotationTitleForPoi(PoiDisplay poi) {
  for (final candidate in <String>[
    poi.displayName,
    poi.canonicalName,
    poi.poi.name,
  ]) {
    final title = TravelPlacePoiLabelPolicy.validTitle(candidate);
    if (title != null) return title;
  }
  return '';
}

String _travelMapCategoryFamily(String category) =>
    MapVisualTokens.categoryFamilyFor(category).name;

double _travelMapNativeLabelMinZoom(
  PoiDisplay poi, {
  required bool selected,
  required bool neutralPersonalState,
  required int editorialRank,
  bool filterMatch = false,
}) {
  final candidate = _travelMapPoiLabelPolicyCandidate(
    poi,
    selected: selected,
    fallbackEditorialRank: editorialRank,
    filterMatch: filterMatch,
  );
  if (!neutralPersonalState) {
    return TravelPlacePoiLabelPolicy.labelMinZoomFor(candidate);
  }
  final stableCandidate = TravelPlacePoiLabelPolicyCandidate(
    id: candidate.id,
    title: candidate.title,
    selected: false,
    isUserCreated: false,
    isVisited: false,
    isPlanned: false,
    isWishlist: false,
    isRefBacked: candidate.isRefBacked,
    isSupplemental: candidate.isSupplemental,
    isPredefined: candidate.isPredefined,
    editorialRank: candidate.editorialRank,
  );
  return TravelPlacePoiLabelPolicy.labelMinZoomFor(stableCandidate);
}

TravelPlacePoiLabelPolicyCandidate _travelMapPoiLabelPolicyCandidate(
  PoiDisplay poi, {
  required bool selected,
  required int fallbackEditorialRank,
  bool filterMatch = false,
}) {
  return TravelPlacePoiLabelPolicyCandidate(
    id: poi.id,
    title: travelMapNativeAnnotationTitleForPoi(poi),
    selected: selected,
    isUserCreated: poi.isUserCreated,
    isVisited: poi.isVisited,
    isPlanned: poi.isPlanned,
    isWishlist: poi.isWishlist,
    isRefBacked: poi.isRefBacked,
    isSupplemental: poi.isSupplemental,
    isPredefined: poi.isPredefined,
    editorialRank: poi.editorialRank == 9999
        ? fallbackEditorialRank
        : poi.editorialRank,
    filterMatch: filterMatch,
  );
}

int travelMapNativeAnnotationPriorityForEntry(TravelMapMarkerEntry entry) {
  final selectedScore = entry.selected ? 200000 : 0;
  switch (entry.kind) {
    case TravelMapMarkerKind.poi:
      return selectedScore + _travelMapNativeAnnotationLabelImportance(entry);
    case TravelMapMarkerKind.cluster:
      return 25000 +
          math.min(entry.cluster!.count, 999) * 50 +
          _travelMapNativeAnnotationLabelImportance(entry);
  }
}

String _travelMapNativeAnnotationStatus(PoiDisplay poi) {
  final status = poi.status.trim().toLowerCase();
  return switch (status) {
    'visited' || 'planned' || 'wishlist' => status,
    _ => 'default',
  };
}

int _travelMapNativeAnnotationLabelImportance(TravelMapMarkerEntry entry) {
  final orderScore = math.max(0, 1000 - entry.sortIndex);
  return entry.priority * 10 + orderScore;
}

String _travelMapNativePoiLabelMode(TravelMapMarkerEntry entry, String title) {
  if (title.trim().isEmpty) return AppMapFeatureLabelMode.none;
  if (entry.selected) return AppMapFeatureLabelMode.selected;
  if (entry.showLabel) return AppMapFeatureLabelMode.label;
  return AppMapFeatureLabelMode.none;
}

String _stableTravelMapHash(String value) {
  var hash = 0x811c9dc5;
  for (final unit in value.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(36);
}

TravelMapMarkerPlan buildTravelMapMarkerPlan({
  required List<PoiDisplay> pois,
  required PoiDisplay? selectedPoi,
  required double zoom,
  required int zoomTier,
  int markerCap = travelPlaceMapMarkerCap,
}) {
  final selectedPoiId = selectedPoi?.id;
  final selectedPoiEntry = selectedPoi == null
      ? null
      : TravelMapMarkerEntry.poi(
          poi: selectedPoi,
          selected: true,
          showLabel: true,
          sortIndex: pois.length,
        );

  final normalEntries = <TravelMapMarkerEntry>[
    ..._travelMapLocalMarkerEntries(
      pois: [
        for (final poi in pois)
          if (poi.id != selectedPoiId) poi,
      ],
      allPois: pois,
      selectedPoiId: selectedPoiId,
      zoom: zoom,
      zoomTier: zoomTier,
    ),
  ];

  final selectedEntries = <TravelMapMarkerEntry>[?selectedPoiEntry];
  final effectiveCap = markerCap < 0 ? 0 : markerCap;
  final normalLimit = math.max(0, effectiveCap - selectedEntries.length);
  final cappedNormalEntries = _capTravelMapEntries(normalEntries, normalLimit);

  return TravelMapMarkerPlan(
    normalEntries: List<TravelMapMarkerEntry>.unmodifiable(cappedNormalEntries),
    selectedEntries: List<TravelMapMarkerEntry>.unmodifiable(selectedEntries),
    omittedMarkerCount: normalEntries.length - cappedNormalEntries.length,
  );
}

List<TravelMapMarkerEntry> _travelMapLocalMarkerEntries({
  required List<PoiDisplay> pois,
  required List<PoiDisplay> allPois,
  required String? selectedPoiId,
  required double zoom,
  required int zoomTier,
}) {
  final forceLabels = allPois.length <= 8;
  if (zoomTier >= 2 || forceLabels) {
    return [
      for (var index = 0; index < pois.length; index++)
        TravelMapMarkerEntry.poi(
          poi: pois[index],
          selected: false,
          showLabel:
              forceLabels ||
              travelMapShouldShowPoiLabel(
                pois[index],
                index,
                selectedPoiId: selectedPoiId,
                zoomTier: zoomTier,
              ),
          sortIndex: index,
        ),
    ];
  }

  final clusters = ClusterHelper.cluster<PoiDisplay>(
    items: pois,
    getLat: (poi) => poi.lat,
    getLng: (poi) => poi.lon,
    zoom: zoom,
    clusterRadiusPx: 84,
  );
  return [
    for (var index = 0; index < clusters.length; index++)
      clusters[index].isCluster
          ? TravelMapMarkerEntry.cluster(
              cluster: TravelMapCluster(
                pois: clusters[index].items,
                lat: clusters[index].lat,
                lon: clusters[index].lng,
              ),
              sortIndex: index,
            )
          : TravelMapMarkerEntry.poi(
              poi: clusters[index].first,
              selected: false,
              showLabel: travelMapShouldShowPoiLabel(
                clusters[index].first,
                allPois.indexWhere((poi) => poi.id == clusters[index].first.id),
                selectedPoiId: selectedPoiId,
                zoomTier: zoomTier,
              ),
              sortIndex: index,
            ),
  ];
}

List<TravelMapMarkerEntry> _capTravelMapEntries(
  List<TravelMapMarkerEntry> entries,
  int limit,
) {
  if (entries.length <= limit) return entries;
  final ranked = entries.indexed.toList(growable: false)
    ..sort((left, right) {
      final priorityCompare = right.$2.priority.compareTo(left.$2.priority);
      if (priorityCompare != 0) return priorityCompare;
      return left.$1.compareTo(right.$1);
    });
  final kept =
      ranked.take(limit).map((entry) => entry.$2).toList(growable: false)
        ..sort((left, right) => left.sortIndex.compareTo(right.sortIndex));
  return kept;
}

bool travelMapShouldShowPoiLabel(
  PoiDisplay poi,
  int index, {
  required String? selectedPoiId,
  required int zoomTier,
}) {
  if (poi.id == selectedPoiId) return true;
  if (poi.isUserCreated || poi.isVisited || poi.isWishlist || poi.isPlanned) {
    return true;
  }
  return false;
}
