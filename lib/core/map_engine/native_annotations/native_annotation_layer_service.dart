import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../services/map_style_config.dart';
import '../core/map_engine_diff.dart';
import '../performance/map_log_throttle.dart';
import '../poi_visuals/semantic_poi_visual_scale.dart';
import '../poi_visuals/semantic_poi_icon_registry.dart';
import '../style/city_disclosure_scale.dart';
import '../style/map_collision_policy.dart';
import '../style/map_visual_tokens.dart';
import 'app_map_feature.dart';

abstract final class NativeAnnotationLayerIds {
  static const sourceId = 'memorymap-country-reference-source';
  static const countrySelectedSourceId = 'memorymap-country-selected-source';
  static const debugAllPointsLayerId = 'memorymap-debug-all-points';
  static const poiHitboxLayerId = 'memorymap-poi-hitbox';
  static const poiStatusRingLayerId = 'memorymap-poi-status-ring';
  static const clusterCircleLayerId = 'memorymap-cluster-circle';
  static const clusterCountLayerId = 'memorymap-cluster-count';
  static const poiCircleLayerId = 'memorymap-poi-circle';
  static const poiGlyphLayerId = 'memorymap-poi-glyph';
  static const selectedHaloLayerId = 'memorymap-selected-halo';
  static const countryPoiLabelLayerId = 'memorymap-country-poi-label';
  static const countryDestinationOverviewMarkerLayerId =
      'memorymap-country-destination-marker-overview';
  static const countryDestinationOverviewDotLayerId =
      'memorymap-country-destination-dot-overview';
  static const countryDestinationRegionalDotLayerId =
      'memorymap-country-destination-dot-regional';
  static const countryDestinationRegionalMarkerLayerId =
      'memorymap-country-destination-marker-regional';
  static const countryDestinationCityMarkerLayerId =
      'memorymap-country-destination-marker-city';
  static const countryDestinationLocalMarkerLayerId =
      'memorymap-country-destination-marker-local';
  static const countryDestinationOverviewLabelLayerId =
      'memorymap-country-destination-label-overview';
  static const countryDestinationRegionalLabelLayerId =
      'memorymap-country-destination-label-regional';
  static const countryDestinationAllLabelLayerId =
      'memorymap-country-destination-label-all';
  static const poiLabelLayerId = 'memorymap-poi-label';
  static const selectedLabelLayerId = 'memorymap-selected-label';
  static const countrySelectedCircleLayerId =
      'memorymap-country-selected-circle';
  static const countrySelectedGlyphLayerId = 'memorymap-country-selected-glyph';
  static const countrySelectedHaloLayerId = 'memorymap-country-selected-halo';
  static const countrySelectedLabelLayerId = 'memorymap-country-selected-label';

  // City dynamic channels intentionally use unique ids. Country and City
  // share one persistent native style; these overlays can therefore change
  // without rebinding or recreating the stable reference source/layers.
  static const cityUserSourceId = 'memorymap-city-user-source';
  static const cityReferenceSourceId = 'memorymap-city-reference-source';
  static const citySelectedSourceId = 'memorymap-city-selected-source';
  static const cityReferenceClusterCircleLayerId =
      'memorymap-city-reference-cluster-circle';
  static const cityReferenceClusterCountLayerId =
      'memorymap-city-reference-cluster-count';
  static const cityReferenceHitboxLayerId = 'memorymap-city-reference-hitbox';
  static const cityReferenceStatusRingLayerId =
      'memorymap-city-reference-status-ring';
  static const cityReferenceCircleLayerId = 'memorymap-city-reference-circle';
  static const cityReferenceContinuityDotLayerId =
      'memorymap-city-reference-continuity-dot';
  static const cityReferenceHeroMicrodotLayerId =
      'memorymap-city-reference-microdot-hero';
  static const cityReferenceCuratedMicrodotLayerId =
      'memorymap-city-reference-microdot-curated';
  static const cityReferenceDiscoveryMicrodotLayerId =
      'memorymap-city-reference-microdot-discovery';
  static const cityReferenceCuratedMicrodotLabelLayerId =
      'memorymap-city-reference-microdot-curated-label';
  static const cityReferenceGlyphLayerId = 'memorymap-city-reference-glyph';
  static const cityReferenceLabelLayerId = 'memorymap-city-reference-label';
  static const cityReferenceHeroLabelLayerId =
      'memorymap-city-reference-label-hero';
  static const cityReferenceCuratedLabelLayerId =
      'memorymap-city-reference-label-curated';
  static const cityReferenceImmersiveGlyphLayerId =
      'memorymap-city-reference-immersive-glyph';
  static const cityReferenceImmersiveLabelLayerId =
      'memorymap-city-reference-immersive-label';
  static const cityUserHitboxLayerId = 'memorymap-city-user-hitbox';
  static const cityUserStatusRingLayerId = 'memorymap-city-user-status-ring';
  static const cityUserCircleLayerId = 'memorymap-city-user-circle';
  static const cityUserContinuityDotLayerId =
      'memorymap-city-user-continuity-dot';
  static const cityUserGlyphLayerId = 'memorymap-city-user-glyph';
  static const cityUserMicrodotLayerId = 'memorymap-city-user-microdot';
  static const cityUserLabelLayerId = 'memorymap-city-user-label';
  static const citySelectedCircleLayerId = 'memorymap-city-selected-circle';
  static const citySelectedGlyphLayerId = 'memorymap-city-selected-glyph';
  static const citySelectedHaloLayerId = 'memorymap-city-selected-halo';
  static const citySelectedLabelLayerId = 'memorymap-city-selected-label';
  static const citySelectedMemoryPreviewLabelLayerId =
      'memorymap-city-selected-memory-preview-label';

  static const primaryInsertionAnchor =
      MapStyleConfig.basePoiCompanionPriorityLayerId;
  static const roadLabelInsertionAnchor = MapStyleConfig.roadLabelAnchorLayerId;
  static const fallbackInsertionAnchor =
      MapStyleConfig.fallbackLabelAnchorLayerId;

  static const tapLayerIds = <String>[
    countrySelectedLabelLayerId,
    countrySelectedGlyphLayerId,
    countrySelectedHaloLayerId,
    countrySelectedCircleLayerId,
    citySelectedLabelLayerId,
    citySelectedMemoryPreviewLabelLayerId,
    citySelectedGlyphLayerId,
    citySelectedHaloLayerId,
    citySelectedCircleLayerId,
    cityUserLabelLayerId,
    cityUserContinuityDotLayerId,
    cityUserMicrodotLayerId,
    cityUserHitboxLayerId,
    cityUserGlyphLayerId,
    cityUserStatusRingLayerId,
    cityUserCircleLayerId,
    cityReferenceClusterCountLayerId,
    cityReferenceClusterCircleLayerId,
    cityReferenceContinuityDotLayerId,
    cityReferenceLabelLayerId,
    cityReferenceHeroLabelLayerId,
    cityReferenceCuratedLabelLayerId,
    cityReferenceCuratedMicrodotLabelLayerId,
    cityReferenceImmersiveLabelLayerId,
    cityReferenceImmersiveGlyphLayerId,
    cityReferenceGlyphLayerId,
    cityReferenceHeroMicrodotLayerId,
    cityReferenceCuratedMicrodotLayerId,
    cityReferenceDiscoveryMicrodotLayerId,
    selectedLabelLayerId,
    selectedHaloLayerId,
    countryPoiLabelLayerId,
    poiLabelLayerId,
    poiHitboxLayerId,
    poiGlyphLayerId,
    poiStatusRingLayerId,
    poiCircleLayerId,
    clusterCountLayerId,
    clusterCircleLayerId,
  ];

  static const countryTapLayerIds = <String>[
    countrySelectedLabelLayerId,
    countrySelectedGlyphLayerId,
    countrySelectedCircleLayerId,
    countryDestinationOverviewDotLayerId,
    countryDestinationRegionalDotLayerId,
    countryDestinationOverviewMarkerLayerId,
    countryDestinationRegionalMarkerLayerId,
    countryDestinationCityMarkerLayerId,
    countryDestinationLocalMarkerLayerId,
    countryPoiLabelLayerId,
    poiCircleLayerId,
  ];

  static const visibilityProbeLayerIds = <String>[
    countrySelectedLabelLayerId,
    countrySelectedGlyphLayerId,
    countrySelectedCircleLayerId,
    citySelectedLabelLayerId,
    citySelectedGlyphLayerId,
    citySelectedHaloLayerId,
    citySelectedCircleLayerId,
    cityUserLabelLayerId,
    cityUserContinuityDotLayerId,
    cityUserMicrodotLayerId,
    cityUserHitboxLayerId,
    cityUserGlyphLayerId,
    cityUserStatusRingLayerId,
    cityUserCircleLayerId,
    cityReferenceClusterCountLayerId,
    cityReferenceClusterCircleLayerId,
    cityReferenceContinuityDotLayerId,
    cityReferenceLabelLayerId,
    cityReferenceHeroLabelLayerId,
    cityReferenceCuratedLabelLayerId,
    cityReferenceCuratedMicrodotLabelLayerId,
    cityReferenceImmersiveLabelLayerId,
    cityReferenceImmersiveGlyphLayerId,
    cityReferenceGlyphLayerId,
    cityReferenceHeroMicrodotLayerId,
    cityReferenceCuratedMicrodotLayerId,
    cityReferenceDiscoveryMicrodotLayerId,
    poiHitboxLayerId,
    poiGlyphLayerId,
    poiStatusRingLayerId,
    selectedLabelLayerId,
    selectedHaloLayerId,
    countryPoiLabelLayerId,
    poiLabelLayerId,
    poiCircleLayerId,
    clusterCountLayerId,
    clusterCircleLayerId,
    countryDestinationOverviewDotLayerId,
    countryDestinationRegionalDotLayerId,
    countryDestinationOverviewMarkerLayerId,
    countryDestinationRegionalMarkerLayerId,
    countryDestinationCityMarkerLayerId,
    countryDestinationLocalMarkerLayerId,
  ];

  static const minimalPoiDotTapLayerIds = <String>[
    selectedHaloLayerId,
    poiHitboxLayerId,
    poiCircleLayerId,
  ];
}

enum NativeAnnotationRenderMode {
  full,
  minimalPoiDots,
  minimalPoiDotsWithSelection,
  minimalPoiDotsWithSelectionAndLabels,
}

/// Debug rendering must be opt-in. A debug build is often demoed to users, so
/// `kDebugMode` alone is not a valid reason to draw an alternate POI language.
const bool nativeAnnotationDebugAllPointsEnabled =
    MapVisualTokens.debugOverlayEnabled;

void _logNativeAnnotationLifecycle(String message) {
  if (kDebugMode) debugPrint(message);
}

const List<String> nativeAnnotationRegularFontStack = <String>[
  'Noto Sans Regular',
];

const List<String> nativeAnnotationBoldFontStack = <String>['Noto Sans Bold'];

const List<String> nativeAnnotationPoiLabelAnchorCandidates = <String>[
  'top',
  'bottom',
  'right',
  'left',
  'top-right',
  'top-left',
  'bottom-right',
  'bottom-left',
];

const List<Object> nativeAnnotationPoiFilter = <Object>[
  '==',
  <Object>['get', 'kind'],
  AppMapFeatureKind.poi,
];

const List<Object> nativeAnnotationCountryDestinationFilter = <Object>[
  'all',
  nativeAnnotationPoiFilter,
  <Object>[
    '==',
    <Object>['get', 'markerStyle'],
    'country-destination',
  ],
];

const List<Object> nativeAnnotationNonCountryDestinationPoiFilter = <Object>[
  'all',
  nativeAnnotationPoiFilter,
  <Object>[
    '!=',
    <Object>['get', 'markerStyle'],
    'country-destination',
  ],
];

List<Object> _countryDestinationClassFilter(List<String> classes) => <Object>[
  'all',
  nativeAnnotationCountryDestinationFilter,
  <Object>[
    'in',
    <Object>['get', 'disclosureClass'],
    <Object>['literal', classes],
  ],
];

const List<Object> _countryOverviewLabelFilter = <Object>[
  'all',
  nativeAnnotationCountryDestinationFilter,
  <Object>['get', 'overviewLabelEligible'],
];

const List<Object> _countryOverviewDotFilter = <Object>[
  'all',
  nativeAnnotationCountryDestinationFilter,
  <Object>[
    '!',
    <Object>['get', 'overviewLabelEligible'],
  ],
];

const List<Object> _countryRegionalDotFilter = <Object>[
  'all',
  nativeAnnotationCountryDestinationFilter,
  <Object>[
    '==',
    <Object>['get', 'disclosureClass'],
    'discovery',
  ],
];

const List<Object> _countrySelectedDestinationFilter = <Object>[
  'all',
  nativeAnnotationSelectedFilter,
  <Object>['has', 'semanticLabelImage'],
];

const List<Object> _countrySelectedContextFilter = <Object>[
  'all',
  nativeAnnotationSelectedFilter,
  <Object>[
    '!',
    <Object>['has', 'semanticLabelImage'],
  ],
];

// Retain the historical layer id for style-graph compatibility, but make it
// impossible for the old standalone contextual-country text system to admit
// a feature. Contextual countries now use the same icon/capsule disclosure
// layers as cities.
const List<Object> _disabledCountryContextualLegacyLabelFilter = <Object>[
  '==',
  <Object>['get', 'category'],
  '__disabled_contextual_country_label__',
];

const List<Object> nativeAnnotationBadgePoiFilter = <Object>[
  'all',
  nativeAnnotationPoiFilter,
  <Object>[
    '==',
    <Object>['get', 'markerStyle'],
    'badge',
  ],
  <Object>['has', 'semanticIconImage'],
];

const List<Object> _nativeCityActiveFilter = <Object>[
  'any',
  <Object>[
    '==',
    <Object>['get', 'filterActive'],
    false,
  ],
  <Object>[
    '==',
    <Object>['get', 'filterMatch'],
    true,
  ],
];

const List<Object> nativeAnnotationPersonalStatusFilter = <Object>[
  'all',
  nativeAnnotationPoiFilter,
  <Object>[
    'any',
    <Object>['get', 'userCreated'],
    <Object>[
      '!=',
      <Object>['get', 'status'],
      'default',
    ],
  ],
];

const List<Object> nativeAnnotationClusterFilter = <Object>[
  '==',
  <Object>['get', 'kind'],
  AppMapFeatureKind.cluster,
];

const List<Object> nativeAnnotationSelectedFilter = <Object>[
  '==',
  <Object>['get', 'selected'],
  true,
];

const List<Object> nativeAnnotationPoiLabelFilter = <Object>[
  'all',
  nativeAnnotationPoiFilter,
  <Object>[
    '!=',
    <Object>['get', 'selected'],
    true,
  ],
  <Object>[
    '==',
    <Object>['get', 'labelMode'],
    AppMapFeatureLabelMode.normal,
  ],
];

/// Country destination labels are intentionally few (the disclosure engine
/// selects them before they reach the map). They must not be suppressed by
/// unrelated provider labels, otherwise a country opens with dots but no
/// discoverable city names.
const List<Object> nativeAnnotationCountryPoiLabelFilter = <Object>[
  'all',
  nativeAnnotationPoiFilter,
  <Object>[
    '!=',
    <Object>['get', 'selected'],
    true,
  ],
  <Object>[
    '==',
    <Object>['get', 'labelMode'],
    AppMapFeatureLabelMode.important,
  ],
];

const List<Object> nativeAnnotationClusterCountFilter = <Object>[
  'all',
  nativeAnnotationClusterFilter,
  <Object>[
    '==',
    <Object>['get', 'labelMode'],
    AppMapFeatureLabelMode.count,
  ],
];

const List<Object> nativeAnnotationSelectedLabelFilter = <Object>[
  'all',
  nativeAnnotationSelectedFilter,
  <Object>[
    '==',
    <Object>['get', 'labelMode'],
    AppMapFeatureLabelMode.selected,
  ],
];

const List<Object> nativeAnnotationSelectedMemoryPreviewLabelFilter = <Object>[
  'all',
  nativeAnnotationSelectedFilter,
  <Object>[
    '==',
    <Object>['get', 'labelMode'],
    AppMapFeatureLabelMode.selectedMemoryPreview,
  ],
];

// MapLibre only permits camera expressions such as `zoom` as the input of a
// top-level `step` or `interpolate` expression. Keep feature-dependent values
// inside each interpolation stop; wrapping an interpolation in `case` is
// accepted by the Dart API but rejected by the Android renderer.
const List<Object> _nativeAnnotationPoiRadius = <Object>[
  'interpolate',
  <Object>['linear'],
  <Object>['zoom'],
  CityDisclosureScale.entryLabelMinZoom,
  <Object>[
    'case',
    <Object>['get', 'selected'],
    10.5,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'badge',
    ],
    3.8,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-hero',
    ],
    7.8,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-labelled',
    ],
    6.3,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-discovery',
    ],
    4.1,
    <Object>['get', 'userCreated'],
    6.8,
    5.0,
  ],
  CityDisclosureScale.neighborhoodMinZoom,
  <Object>[
    'case',
    <Object>['get', 'selected'],
    10.5,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'badge',
    ],
    6.2,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-hero',
    ],
    7.8,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-labelled',
    ],
    6.3,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-discovery',
    ],
    4.1,
    <Object>['get', 'userCreated'],
    6.8,
    5.0,
  ],
  CityDisclosureScale.detailMinZoom,
  <Object>[
    'case',
    <Object>['get', 'selected'],
    10.5,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'badge',
    ],
    9.2,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-hero',
    ],
    7.8,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-labelled',
    ],
    6.3,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-discovery',
    ],
    4.1,
    <Object>['get', 'userCreated'],
    6.8,
    5.0,
  ],
  18.0,
  <Object>[
    'case',
    <Object>['get', 'selected'],
    10.5,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'badge',
    ],
    10.4,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-hero',
    ],
    7.8,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-labelled',
    ],
    6.3,
    <Object>[
      '==',
      <Object>['get', 'markerStyle'],
      'country-discovery',
    ],
    4.1,
    <Object>['get', 'userCreated'],
    6.8,
    5.0,
  ],
];

const List<Object> _nativeAnnotationSelectedHaloRadius = <Object>[
  'interpolate',
  <Object>['linear'],
  <Object>['zoom'],
  CityDisclosureScale.districtMinZoom,
  20,
  CityDisclosureScale.neighborhoodMinZoom,
  29,
  CityDisclosureScale.detailMinZoom,
  34.5,
  CityDisclosureScale.discoveryLabelsCompleteZoom,
  37,
];

/// The five Nearby category colours reused by City pins. Neutral/general
/// places share the green family, so the 18-category taxonomy resolves to
/// exactly five pin tones rather than adding a sixth grey marker family.
const List<Object> _nativeAnnotationCategoryPinColor = <Object>[
  'case',
  <Object>[
    '==',
    <Object>['get', 'categoryFamily'],
    'history',
  ],
  MapVisualTokens.categoryHistory,
  <Object>[
    '==',
    <Object>['get', 'categoryFamily'],
    'culture',
  ],
  MapVisualTokens.categoryCulture,
  <Object>[
    '==',
    <Object>['get', 'categoryFamily'],
    'religious',
  ],
  MapVisualTokens.categoryReligious,
  <Object>[
    '==',
    <Object>['get', 'categoryFamily'],
    'activity',
  ],
  MapVisualTokens.categoryActivity,
  MapVisualTokens.categoryNature,
];

const List<Object> nativeAnnotationNoMatchFilter = <Object>['literal', false];

abstract final class NativeAnnotationFilterDebug {
  static bool matches(Object? filter, AppMapFeature feature) {
    if (filter == null) return true;
    if (filter is! List || filter.isEmpty) return false;

    final op = filter.first;
    if (op == 'all') {
      return filter.skip(1).every((child) => matches(child, feature));
    }
    if (op == 'any') {
      return filter.skip(1).any((child) => matches(child, feature));
    }
    if (filter.length != 3) return false;

    final propertyName = _propertyName(filter[1]);
    if (propertyName == null) return false;
    final actualValue = _propertyValue(feature, propertyName);
    final expectedValue = filter[2];

    return switch (op) {
      '==' => actualValue == expectedValue,
      '!=' => actualValue != expectedValue,
      _ => false,
    };
  }

  static String? _propertyName(Object? expression) {
    if (expression is! List || expression.length != 2) return null;
    if (expression.first != 'get') return null;
    final name = expression[1];
    return name is String ? name : null;
  }

  static Object? _propertyValue(AppMapFeature feature, String name) {
    return switch (name) {
      'appId' => feature.appId,
      'domainId' => feature.domainId,
      'title' => feature.title,
      'kind' => feature.kind,
      'status' => feature.status,
      'selected' => feature.selected,
      'userCreated' => feature.userCreated,
      'category' => feature.category,
      'markerStyle' => feature.markerStyle,
      'disclosureClass' => feature.disclosureClass,
      'overviewLabelEligible' => feature.overviewLabelEligible,
      'editorialRank' => feature.editorialRank,
      'filterMatch' => feature.filterMatch,
      'filterActive' => feature.filterActive,
      'priority' => feature.priority,
      'collisionRank' => feature.collisionRank,
      'labelMode' => feature.labelMode,
      'clusterCount' => feature.clusterCount,
      _ => null,
    };
  }
}

enum NativeAnnotationNoteCode {
  glyphStrategy,
  controllerUnavailable,
  layerIdsUnavailable,
  sourceIdsUnavailable,
  insertionAnchorUnavailable,
  sourceAddSucceeded,
  sourceAddFailed,
  sourceUpdateSucceeded,
  sourceUpdateFailed,
  layerAddSucceeded,
  layerAddFailed,
  layerFilterUpdateFailed,
  layerExistsCheck,
}

class NativeAnnotationNote {
  final NativeAnnotationNoteCode code;
  final String message;

  const NativeAnnotationNote({required this.code, required this.message});

  bool get passWithNotes => true;
}

class NativeAnnotationUpdateResult {
  final bool controllerAvailable;
  final bool sourceReady;
  final bool sourceUpdated;
  final bool sourceRecreated;
  final bool sourceUpdateSkipped;
  final bool layerReady;
  final bool isStale;
  final String? insertionAnchor;
  final List<String> addedLayerIds;
  final List<String> failedLayerIds;
  final List<String> activeLayerIds;
  final List<String> missingLayerIds;

  const NativeAnnotationUpdateResult({
    required this.controllerAvailable,
    required this.sourceReady,
    required this.sourceUpdated,
    this.sourceRecreated = false,
    this.sourceUpdateSkipped = false,
    required this.layerReady,
    this.isStale = false,
    required this.insertionAnchor,
    this.addedLayerIds = const <String>[],
    this.failedLayerIds = const <String>[],
    this.activeLayerIds = const <String>[],
    this.missingLayerIds = const <String>[],
  });

  const NativeAnnotationUpdateResult.skippedStale()
    : controllerAvailable = true,
      sourceReady = true,
      sourceUpdated = false,
      sourceRecreated = false,
      sourceUpdateSkipped = true,
      layerReady = true,
      isStale = true,
      insertionAnchor = null,
      addedLayerIds = const <String>[],
      failedLayerIds = const <String>[],
      activeLayerIds = const <String>[],
      missingLayerIds = const <String>[];

  const NativeAnnotationUpdateResult.unavailable()
    : controllerAvailable = false,
      sourceReady = false,
      sourceUpdated = false,
      sourceRecreated = false,
      sourceUpdateSkipped = false,
      layerReady = false,
      isStale = false,
      insertionAnchor = null,
      addedLayerIds = const <String>[],
      failedLayerIds = const <String>[],
      activeLayerIds = const <String>[],
      missingLayerIds = const <String>[];

  const NativeAnnotationUpdateResult.failed({
    required this.controllerAvailable,
    required this.sourceReady,
    required this.insertionAnchor,
    this.addedLayerIds = const <String>[],
    this.failedLayerIds = const <String>[],
    this.activeLayerIds = const <String>[],
    this.missingLayerIds = const <String>[],
  }) : sourceUpdated = false,
       sourceRecreated = false,
       sourceUpdateSkipped = false,
       layerReady = false,
       isStale = false;

  bool get isHealthy =>
      controllerAvailable &&
      sourceReady &&
      (sourceUpdated || sourceUpdateSkipped) &&
      layerReady;
}

typedef NativeAnnotationMapActiveGetter = bool Function();
typedef NativeAnnotationGenerationValidator =
    bool Function(
      int ownerGeneration,
      int styleGeneration,
      int sceneGeneration,
    );

class NativeAnnotationMapInactiveException implements Exception {
  final String operation;
  final String? layerId;
  final String? sourceId;

  const NativeAnnotationMapInactiveException({
    required this.operation,
    this.layerId,
    this.sourceId,
  });

  @override
  String toString() {
    final details = <String>[
      'operation=$operation',
      if (layerId != null) 'layer=$layerId',
      if (sourceId != null) 'source=$sourceId',
      'reason=map-inactive',
    ];
    return 'NativeAnnotationMapInactiveException(${details.join(' ')})';
  }
}

bool nativeAnnotationIsMapLifecycleError(Object error) {
  if (error is NativeAnnotationMapInactiveException) return true;
  if (error is MissingPluginException) return true;
  if (error is PlatformException) {
    final message = <Object?>[
      error.code,
      error.message,
      error.details,
    ].where((value) => value != null).join(' ').toLowerCase();
    return _nativeAnnotationMessageLooksLifecycleInactive(message);
  }
  return _nativeAnnotationMessageLooksLifecycleInactive(
    error.toString().toLowerCase(),
  );
}

bool nativeAnnotationIsStyleTransitionError(Object error) {
  if (error is NativeAnnotationMapInactiveException) return true;
  if (error is PlatformException) {
    final message = <Object?>[
      error.code,
      error.message,
      error.details,
    ].where((value) => value != null).join(' ').toLowerCase();
    return _nativeAnnotationMessageLooksStyleTransition(message);
  }
  return _nativeAnnotationMessageLooksStyleTransition(
    error.toString().toLowerCase(),
  );
}

bool _nativeAnnotationMessageLooksLifecycleInactive(String message) {
  return message.contains('mapview was destroyed') ||
      message.contains('after the mapview was destroyed') ||
      (message.contains('mapview') && message.contains('destroyed')) ||
      message.contains('illegalstateexception') ||
      _nativeAnnotationMessageLooksStyleTransition(message) ||
      message.contains('missingplugin') ||
      message.contains('no implementation found for method');
}

bool _nativeAnnotationMessageLooksStyleTransition(String message) {
  return message.contains('newer style is loading') ||
      message.contains('newer style') && message.contains('has loaded') ||
      message.contains('style.validatestate') ||
      message.contains('calling getlayers when') ||
      message.contains('calling getlayer') && message.contains('newer style') ||
      message.contains('calling setfilter') &&
          message.contains('newer style') ||
      message.contains('style is loading');
}

abstract class NativeAnnotationLayerController {
  Future<List<String>> getLayerIds();

  Future<List<String>> getSourceIds();

  Future<String?> getStyle();

  Future<void> addGeoJsonSource(String sourceId, Map<String, dynamic> geojson);

  Future<void> setGeoJsonSource(String sourceId, Map<String, dynamic> geojson);

  Future<void> addCircleLayer(
    String sourceId,
    String layerId,
    mgl.CircleLayerProperties properties, {
    String? belowLayerId,
    Object? filter,
    double? minzoom,
    double? maxzoom,
  });

  Future<void> addSymbolLayer(
    String sourceId,
    String layerId,
    mgl.SymbolLayerProperties properties, {
    String? belowLayerId,
    Object? filter,
    double? minzoom,
    double? maxzoom,
  });

  Future<void> addFillExtrusionLayer(
    String sourceId,
    String layerId,
    mgl.FillExtrusionLayerProperties properties, {
    String? belowLayerId,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    Object? filter,
  });

  Future<void> setFilter(String layerId, Object filter);

  Future<void> setLayerProperties(
    String layerId,
    mgl.LayerProperties properties,
  );

  Future<void> removeLayer(String layerId);
}

class MapLibreNativeAnnotationLayerController
    implements NativeAnnotationLayerController {
  final mgl.MapLibreMapController controller;
  final NativeAnnotationMapActiveGetter? isMapActive;

  const MapLibreNativeAnnotationLayerController(
    this.controller, {
    this.isMapActive,
  });

  @override
  Future<List<String>> getLayerIds() async {
    _ensureActive('getLayerIds');
    return (await controller.getLayerIds()).whereType<String>().toList();
  }

  @override
  Future<List<String>> getSourceIds() {
    _ensureActive('getSourceIds');
    return controller.getSourceIds();
  }

  @override
  Future<String?> getStyle() {
    _ensureActive('getStyle');
    return controller.getStyle();
  }

  @override
  Future<void> addGeoJsonSource(String sourceId, Map<String, dynamic> geojson) {
    _ensureActive('addGeoJsonSource', sourceId: sourceId);
    if (sourceId == NativeAnnotationLayerIds.cityReferenceSourceId) {
      return controller.addSource(
        sourceId,
        nativeAnnotationCityReferenceSourceProperties(geojson),
      );
    }
    return controller.addGeoJsonSource(sourceId, geojson, promoteId: 'appId');
  }

  @override
  Future<void> setGeoJsonSource(String sourceId, Map<String, dynamic> geojson) {
    _ensureActive('setGeoJsonSource', sourceId: sourceId);
    return controller.setGeoJsonSource(sourceId, geojson);
  }

  @override
  Future<void> addCircleLayer(
    String sourceId,
    String layerId,
    mgl.CircleLayerProperties properties, {
    String? belowLayerId,
    Object? filter,
    double? minzoom,
    double? maxzoom,
  }) {
    _ensureActive('addCircleLayer', layerId: layerId, sourceId: sourceId);
    return controller.addCircleLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      filter: filter,
      minzoom: minzoom,
      maxzoom: maxzoom,
    );
  }

  @override
  Future<void> addSymbolLayer(
    String sourceId,
    String layerId,
    mgl.SymbolLayerProperties properties, {
    String? belowLayerId,
    Object? filter,
    double? minzoom,
    double? maxzoom,
  }) {
    _ensureActive('addSymbolLayer', layerId: layerId, sourceId: sourceId);
    return controller.addSymbolLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      filter: filter,
      minzoom: minzoom,
      maxzoom: maxzoom,
    );
  }

  @override
  Future<void> addFillExtrusionLayer(
    String sourceId,
    String layerId,
    mgl.FillExtrusionLayerProperties properties, {
    String? belowLayerId,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    Object? filter,
  }) {
    _ensureActive(
      'addFillExtrusionLayer',
      layerId: layerId,
      sourceId: sourceId,
    );
    return controller.addFillExtrusionLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      sourceLayer: sourceLayer,
      minzoom: minzoom,
      maxzoom: maxzoom,
      filter: filter,
      enableInteraction: false,
    );
  }

  @override
  Future<void> setFilter(String layerId, Object filter) {
    _ensureActive('setFilter', layerId: layerId);
    return controller.setFilter(layerId, filter);
  }

  @override
  Future<void> setLayerProperties(
    String layerId,
    mgl.LayerProperties properties,
  ) {
    _ensureActive('setLayerProperties', layerId: layerId);
    return controller.setLayerProperties(layerId, properties);
  }

  @override
  Future<void> removeLayer(String layerId) {
    _ensureActive('removeLayer', layerId: layerId);
    return controller.removeLayer(layerId);
  }

  void _ensureActive(String operation, {String? layerId, String? sourceId}) {
    if (isMapActive?.call() ?? true) return;
    throw NativeAnnotationMapInactiveException(
      operation: operation,
      layerId: layerId,
      sourceId: sourceId,
    );
  }
}

mgl.GeojsonSourceProperties nativeAnnotationCityReferenceSourceProperties(
  Map<String, dynamic> geojson,
) => mgl.GeojsonSourceProperties(
  data: geojson,
  cluster: true,
  clusterRadius: CityDisclosureScale.clusterRadius,
  clusterMaxZoom: CityDisclosureScale.clusterMaxZoom,
  filter: _nativeCityActiveFilter,
  promoteId: 'appId',
  buffer: 128,
  tolerance: 0.25,
);

/// Per-request generation guard around the existing plugin-specific layer
/// controller. The underlying native call that is already in flight cannot be
/// cancelled, but once ownership changes no later source/layer operation from
/// that stale request is allowed to cross the plugin boundary.
class _GenerationGuardedNativeAnnotationLayerController
    implements NativeAnnotationLayerController {
  final NativeAnnotationLayerController delegate;
  final bool Function() isCurrent;

  const _GenerationGuardedNativeAnnotationLayerController(
    this.delegate,
    this.isCurrent,
  );

  void _ensureCurrent(String operation, {String? layerId, String? sourceId}) {
    if (isCurrent()) return;
    throw NativeAnnotationMapInactiveException(
      operation: 'stale-generation:$operation',
      layerId: layerId,
      sourceId: sourceId,
    );
  }

  @override
  Future<List<String>> getLayerIds() {
    _ensureCurrent('getLayerIds');
    return delegate.getLayerIds();
  }

  @override
  Future<List<String>> getSourceIds() {
    _ensureCurrent('getSourceIds');
    return delegate.getSourceIds();
  }

  @override
  Future<String?> getStyle() {
    _ensureCurrent('getStyle');
    return delegate.getStyle();
  }

  @override
  Future<void> addGeoJsonSource(String sourceId, Map<String, dynamic> geojson) {
    _ensureCurrent('addGeoJsonSource', sourceId: sourceId);
    return delegate.addGeoJsonSource(sourceId, geojson);
  }

  @override
  Future<void> setGeoJsonSource(String sourceId, Map<String, dynamic> geojson) {
    _ensureCurrent('setGeoJsonSource', sourceId: sourceId);
    return delegate.setGeoJsonSource(sourceId, geojson);
  }

  @override
  Future<void> addCircleLayer(
    String sourceId,
    String layerId,
    mgl.CircleLayerProperties properties, {
    String? belowLayerId,
    Object? filter,
    double? minzoom,
    double? maxzoom,
  }) {
    _ensureCurrent('addCircleLayer', layerId: layerId, sourceId: sourceId);
    return delegate.addCircleLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      filter: filter,
      minzoom: minzoom,
      maxzoom: maxzoom,
    );
  }

  @override
  Future<void> addSymbolLayer(
    String sourceId,
    String layerId,
    mgl.SymbolLayerProperties properties, {
    String? belowLayerId,
    Object? filter,
    double? minzoom,
    double? maxzoom,
  }) {
    _ensureCurrent('addSymbolLayer', layerId: layerId, sourceId: sourceId);
    return delegate.addSymbolLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      filter: filter,
      minzoom: minzoom,
      maxzoom: maxzoom,
    );
  }

  @override
  Future<void> addFillExtrusionLayer(
    String sourceId,
    String layerId,
    mgl.FillExtrusionLayerProperties properties, {
    String? belowLayerId,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    Object? filter,
  }) {
    _ensureCurrent(
      'addFillExtrusionLayer',
      layerId: layerId,
      sourceId: sourceId,
    );
    return delegate.addFillExtrusionLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      sourceLayer: sourceLayer,
      minzoom: minzoom,
      maxzoom: maxzoom,
      filter: filter,
    );
  }

  @override
  Future<void> setFilter(String layerId, Object filter) {
    _ensureCurrent('setFilter', layerId: layerId);
    return delegate.setFilter(layerId, filter);
  }

  @override
  Future<void> setLayerProperties(
    String layerId,
    mgl.LayerProperties properties,
  ) {
    _ensureCurrent('setLayerProperties', layerId: layerId);
    return delegate.setLayerProperties(layerId, properties);
  }

  @override
  Future<void> removeLayer(String layerId) {
    _ensureCurrent('removeLayer', layerId: layerId);
    return delegate.removeLayer(layerId);
  }
}

class NativeAnnotationLayerService {
  final NativeAnnotationLayerController? controller;
  final void Function(NativeAnnotationNote note)? onNote;
  final NativeAnnotationMapActiveGetter? isMapActive;
  final MapLogThrottle? logThrottle;
  final void Function()? onLogSuppressed;
  var _reportedMissingAnchor = false;
  var _reportedInactiveMap = false;
  final Set<String> _runtimeSourceIds = <String>{};
  final Set<String> _runtimeLayerIds = <String>{};
  final Map<String, String> _sourcePayloadKeys = <String, String>{};
  final Map<String, String> _layerConfigurationKeys = <String, String>{};
  final Set<String> _reportedUnavailableIntrospectionMethods = <String>{};
  // MapLibre source/layer calls are asynchronous. Two rebuilds can otherwise
  // both observe a missing layer and race to add the same id, producing
  // CannotAddLayerException and an unhealthy first City payload.
  Future<void> _updateSerial = Future<void>.value();
  int _styleGeneration = 0;
  int _latestRequestSequence = 0;
  int _latestOwnerGeneration = 0;
  int _latestRequestedStyleGeneration = 0;
  int _latestRequestedSceneGeneration = 0;
  _NativeAnnotationDesiredGraph? _desiredGraph;

  final NativeAnnotationGenerationValidator? isGenerationCurrent;

  NativeAnnotationLayerService({
    mgl.MapLibreMapController? mapController,
    NativeAnnotationLayerController? layerController,
    this.onNote,
    this.isMapActive,
    this.logThrottle,
    this.onLogSuppressed,
    this.isGenerationCurrent,
  }) : controller =
           layerController ??
           (mapController == null
               ? null
               : MapLibreNativeAnnotationLayerController(
                   mapController,
                   isMapActive: isMapActive,
                 ));

  Future<NativeAnnotationUpdateResult> updateFeatures(
    Map<String, dynamic> featureCollection, {
    NativeAnnotationRenderMode renderMode = NativeAnnotationRenderMode.full,
    int ownerGeneration = 0,
    int styleGeneration = 0,
    int sceneGeneration = 0,
    String? payloadHash,
    bool rememberDesiredState = true,
    bool clearCityDynamicChannels = false,
  }) {
    final requestSequence = ++_latestRequestSequence;
    _latestOwnerGeneration = ownerGeneration;
    _latestRequestedStyleGeneration = styleGeneration;
    _latestRequestedSceneGeneration = sceneGeneration;
    if (rememberDesiredState &&
        _generationIsCurrent(
          ownerGeneration,
          styleGeneration,
          sceneGeneration,
        )) {
      _desiredGraph = _NativeAnnotationDesiredGraph.single(
        featureCollection: featureCollection,
        renderMode: renderMode,
        payloadHash: payloadHash,
        clearCityDynamicChannels: clearCityDynamicChannels,
        sceneGeneration: sceneGeneration,
      );
    }
    final scheduled = _updateSerial.then(
      (_) => _updateFeaturesNow(
        featureCollection,
        renderMode: renderMode,
        ownerGeneration: ownerGeneration,
        styleGeneration: styleGeneration,
        sceneGeneration: sceneGeneration,
        requestSequence: requestSequence,
        payloadHash: payloadHash,
        clearCityDynamicChannels: clearCityDynamicChannels,
      ),
    );
    // A failed update must not poison later retries. Preserve the original
    // error for the caller while advancing the serialized queue regardless.
    _updateSerial = scheduled.then<void>((_) {}, onError: (_, _) {});
    return scheduled;
  }

  Future<NativeAnnotationUpdateResult> updateCityChannels({
    required Map<String, dynamic> referenceFeatureCollection,
    required Map<String, dynamic> userFeatureCollection,
    required Map<String, dynamic> selectedFeatureCollection,
    required int ownerGeneration,
    required int styleGeneration,
    required int sceneGeneration,
    String? referencePayloadHash,
    String? userPayloadHash,
    String? selectedPayloadHash,
    bool rememberDesiredState = true,
  }) {
    final requestSequence = ++_latestRequestSequence;
    _latestOwnerGeneration = ownerGeneration;
    _latestRequestedStyleGeneration = styleGeneration;
    _latestRequestedSceneGeneration = sceneGeneration;
    if (rememberDesiredState &&
        _generationIsCurrent(
          ownerGeneration,
          styleGeneration,
          sceneGeneration,
        )) {
      _desiredGraph = _NativeAnnotationDesiredGraph.city(
        referenceFeatureCollection: referenceFeatureCollection,
        userFeatureCollection: userFeatureCollection,
        selectedFeatureCollection: selectedFeatureCollection,
        referencePayloadHash: referencePayloadHash,
        userPayloadHash: userPayloadHash,
        selectedPayloadHash: selectedPayloadHash,
        sceneGeneration: sceneGeneration,
      );
    }
    final scheduled = _updateSerial.then((_) async {
      bool current() =>
          requestSequence == _latestRequestSequence &&
          ownerGeneration == _latestOwnerGeneration &&
          styleGeneration == _latestRequestedStyleGeneration &&
          sceneGeneration == _latestRequestedSceneGeneration &&
          _generationIsCurrent(
            ownerGeneration,
            styleGeneration,
            sceneGeneration,
          );
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      final activeController = controller;
      if (activeController == null || !_nativeMapIsActive) {
        return const NativeAnnotationUpdateResult.unavailable();
      }
      final guardedController =
          _GenerationGuardedNativeAnnotationLayerController(
            activeController,
            current,
          );
      _emitGlyphStrategyNote(NativeAnnotationRenderMode.full);
      resetForStyleGeneration(styleGeneration);
      const emptyFeatureCollection = <String, dynamic>{
        'type': 'FeatureCollection',
        'features': <dynamic>[],
      };
      // Country and City keep separate stable sources. Clear the Country
      // payload once at scene entry instead of mutating it into a clustered
      // source with incompatible source properties.
      if (_runtimeSourceIds.contains(NativeAnnotationLayerIds.sourceId)) {
        await _updateSource(
          guardedController,
          emptyFeatureCollection,
          sourceId: NativeAnnotationLayerIds.sourceId,
        );
        _sourcePayloadKeys.remove(NativeAnnotationLayerIds.sourceId);
      }
      NativeAnnotationUpdateResult? countrySelectedClearResult;
      if (_runtimeSourceIds.contains(
        NativeAnnotationLayerIds.countrySelectedSourceId,
      )) {
        countrySelectedClearResult = await _updateSourceBackedLayers(
          activeController: guardedController,
          sourceId: NativeAnnotationLayerIds.countrySelectedSourceId,
          featureCollection: emptyFeatureCollection,
          styleGeneration: styleGeneration,
          payloadHash: 'city-clear-country-selected-v1',
          layerConfigurationKey: 'country-selected-v1',
          layerDefinitions: _nativeAnnotationCountrySelectedLayerDefinitions,
          anchorLayerIdFor: _insertionAnchorFor,
        );
        if (!current()) {
          return const NativeAnnotationUpdateResult.skippedStale();
        }
        if (!countrySelectedClearResult.isHealthy) {
          return countrySelectedClearResult;
        }
      }
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      final referenceResult = await _updateSourceBackedLayers(
        activeController: guardedController,
        sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
        featureCollection: referenceFeatureCollection,
        styleGeneration: styleGeneration,
        payloadHash:
            referencePayloadHash ??
            MapEngineStableHash.hashString(
              jsonEncode(referenceFeatureCollection),
            ),
        layerConfigurationKey: 'city-reference-native-cluster-v3-hidden',
        layerDefinitions: _nativeAnnotationCityReferenceLayerDefinitions,
        anchorLayerIdFor: _insertionAnchorFor,
      );
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      if (!referenceResult.isHealthy) return referenceResult;
      final userResult = await _updateSourceBackedLayers(
        activeController: guardedController,
        sourceId: NativeAnnotationLayerIds.cityUserSourceId,
        featureCollection: userFeatureCollection,
        styleGeneration: styleGeneration,
        payloadHash:
            userPayloadHash ??
            MapEngineStableHash.hashString(jsonEncode(userFeatureCollection)),
        layerConfigurationKey: 'city-user-v1',
        layerDefinitions: _nativeAnnotationCityUserLayerDefinitions,
        anchorLayerIdFor: _insertionAnchorFor,
      );
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      if (!userResult.isHealthy) return userResult;
      final selectedResult = await _updateSourceBackedLayers(
        activeController: guardedController,
        sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
        featureCollection: selectedFeatureCollection,
        styleGeneration: styleGeneration,
        payloadHash:
            selectedPayloadHash ??
            MapEngineStableHash.hashString(
              jsonEncode(selectedFeatureCollection),
            ),
        layerConfigurationKey: 'city-selected-v1',
        layerDefinitions: _nativeAnnotationCitySelectedLayerDefinitions,
        anchorLayerIdFor: _insertionAnchorFor,
      );
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      return _combineUpdateResults(<NativeAnnotationUpdateResult>[
        ?countrySelectedClearResult,
        referenceResult,
        userResult,
        selectedResult,
      ]);
    });
    _updateSerial = scheduled.then<void>((_) {}, onError: (_, _) {});
    return scheduled;
  }

  /// Publishes Country's stable semantic-admission payload separately from
  /// its sparse 0/1 selected overlay. Selection therefore cannot rewrite the
  /// broad Country reference source.
  Future<NativeAnnotationUpdateResult> updateCountryChannels({
    required Map<String, dynamic> referenceFeatureCollection,
    required Map<String, dynamic> selectedFeatureCollection,
    required int ownerGeneration,
    required int styleGeneration,
    required int sceneGeneration,
    String? referencePayloadHash,
    String? selectedPayloadHash,
    bool rememberDesiredState = true,
  }) {
    final requestSequence = ++_latestRequestSequence;
    _latestOwnerGeneration = ownerGeneration;
    _latestRequestedStyleGeneration = styleGeneration;
    _latestRequestedSceneGeneration = sceneGeneration;
    if (rememberDesiredState &&
        _generationIsCurrent(
          ownerGeneration,
          styleGeneration,
          sceneGeneration,
        )) {
      _desiredGraph = _NativeAnnotationDesiredGraph.country(
        referenceFeatureCollection: referenceFeatureCollection,
        selectedFeatureCollection: selectedFeatureCollection,
        referencePayloadHash: referencePayloadHash,
        selectedPayloadHash: selectedPayloadHash,
        sceneGeneration: sceneGeneration,
      );
    }
    final scheduled = _updateSerial.then((_) async {
      bool current() =>
          requestSequence == _latestRequestSequence &&
          ownerGeneration == _latestOwnerGeneration &&
          styleGeneration == _latestRequestedStyleGeneration &&
          sceneGeneration == _latestRequestedSceneGeneration &&
          _generationIsCurrent(
            ownerGeneration,
            styleGeneration,
            sceneGeneration,
          );
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      final referenceResult = await _updateFeaturesNow(
        referenceFeatureCollection,
        renderMode: NativeAnnotationRenderMode.full,
        ownerGeneration: ownerGeneration,
        styleGeneration: styleGeneration,
        sceneGeneration: sceneGeneration,
        requestSequence: requestSequence,
        payloadHash: referencePayloadHash,
        clearCityDynamicChannels: true,
        layerDefinitionsOverride:
            _nativeAnnotationCountryReferenceLayerDefinitions,
        layerConfigurationKeyOverride: 'country-reference-v1',
      );
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      if (!referenceResult.isHealthy) return referenceResult;
      final activeController = controller;
      if (activeController == null || !_nativeMapIsActive) {
        return const NativeAnnotationUpdateResult.unavailable();
      }
      final selectedResult = await _updateSourceBackedLayers(
        activeController: _GenerationGuardedNativeAnnotationLayerController(
          activeController,
          current,
        ),
        sourceId: NativeAnnotationLayerIds.countrySelectedSourceId,
        featureCollection: selectedFeatureCollection,
        styleGeneration: styleGeneration,
        payloadHash:
            selectedPayloadHash ??
            MapEngineStableHash.hashString(
              jsonEncode(selectedFeatureCollection),
            ),
        layerConfigurationKey: 'country-selected-v1',
        layerDefinitions: _nativeAnnotationCountrySelectedLayerDefinitions,
        anchorLayerIdFor: _insertionAnchorFor,
      );
      return _combineUpdateResults(<NativeAnnotationUpdateResult>[
        referenceResult,
        selectedResult,
      ]);
    });
    _updateSerial = scheduled.then<void>((_) {}, onError: (_, _) {});
    return scheduled;
  }

  Future<NativeAnnotationUpdateResult> reconcileDesiredState({
    required int ownerGeneration,
    required int styleGeneration,
    required int sceneGeneration,
  }) {
    final desired = _desiredGraph;
    if (desired == null) {
      return Future<NativeAnnotationUpdateResult>.value(
        const NativeAnnotationUpdateResult.unavailable(),
      );
    }
    // Desired native state is replayable across style reconstruction, not
    // across semantic scene ownership. A Country graph must never be
    // resurrected after a City scene generation has begun (or vice versa).
    if (desired.sceneGeneration != sceneGeneration) {
      return Future<NativeAnnotationUpdateResult>.value(
        const NativeAnnotationUpdateResult.skippedStale(),
      );
    }
    if (desired.isCity) {
      return updateCityChannels(
        referenceFeatureCollection: desired.referenceFeatureCollection!,
        userFeatureCollection: desired.userFeatureCollection!,
        selectedFeatureCollection: desired.selectedFeatureCollection!,
        ownerGeneration: ownerGeneration,
        styleGeneration: styleGeneration,
        sceneGeneration: sceneGeneration,
        referencePayloadHash: desired.referencePayloadHash,
        userPayloadHash: desired.userPayloadHash,
        selectedPayloadHash: desired.selectedPayloadHash,
        rememberDesiredState: false,
      );
    }
    if (desired.isCountry) {
      return updateCountryChannels(
        referenceFeatureCollection: desired.referenceFeatureCollection!,
        selectedFeatureCollection: desired.selectedFeatureCollection!,
        ownerGeneration: ownerGeneration,
        styleGeneration: styleGeneration,
        sceneGeneration: sceneGeneration,
        referencePayloadHash: desired.referencePayloadHash,
        selectedPayloadHash: desired.selectedPayloadHash,
        rememberDesiredState: false,
      );
    }
    return updateFeatures(
      desired.featureCollection!,
      renderMode: desired.renderMode!,
      ownerGeneration: ownerGeneration,
      styleGeneration: styleGeneration,
      sceneGeneration: sceneGeneration,
      payloadHash: desired.payloadHash,
      rememberDesiredState: false,
      clearCityDynamicChannels: desired.clearCityDynamicChannels,
    );
  }

  Future<NativeAnnotationUpdateResult> _updateFeaturesNow(
    Map<String, dynamic> featureCollection, {
    required NativeAnnotationRenderMode renderMode,
    required int ownerGeneration,
    required int styleGeneration,
    required int sceneGeneration,
    required int requestSequence,
    required String? payloadHash,
    required bool clearCityDynamicChannels,
    List<_NativeAnnotationLayerDefinition>? layerDefinitionsOverride,
    String? layerConfigurationKeyOverride,
  }) async {
    if (requestSequence != _latestRequestSequence ||
        ownerGeneration != _latestOwnerGeneration ||
        styleGeneration != _latestRequestedStyleGeneration ||
        sceneGeneration != _latestRequestedSceneGeneration ||
        !_generationIsCurrent(
          ownerGeneration,
          styleGeneration,
          sceneGeneration,
        )) {
      return const NativeAnnotationUpdateResult.skippedStale();
    }
    final activeController = controller;
    if (activeController == null || !_nativeMapIsActive) {
      _emitNote(
        const NativeAnnotationNote(
          code: NativeAnnotationNoteCode.controllerUnavailable,
          message:
              'PASS WITH NOTES: native annotation engine skipped because the '
              'MapLibre controller is unavailable.',
        ),
      );
      return const NativeAnnotationUpdateResult.unavailable();
    }

    bool current() =>
        requestSequence == _latestRequestSequence &&
        ownerGeneration == _latestOwnerGeneration &&
        styleGeneration == _latestRequestedStyleGeneration &&
        sceneGeneration == _latestRequestedSceneGeneration &&
        _generationIsCurrent(ownerGeneration, styleGeneration, sceneGeneration);
    final guardedController = _GenerationGuardedNativeAnnotationLayerController(
      activeController,
      current,
    );

    _emitGlyphStrategyNote(renderMode);
    resetForStyleGeneration(styleGeneration);
    final layerDefinitions =
        layerDefinitionsOverride ??
        _nativeAnnotationLayerDefinitionsFor(renderMode);
    final baseResult = await _updateSourceBackedLayers(
      activeController: guardedController,
      sourceId: NativeAnnotationLayerIds.sourceId,
      featureCollection: featureCollection,
      styleGeneration: styleGeneration,
      payloadHash:
          payloadHash ??
          MapEngineStableHash.hashString(jsonEncode(featureCollection)),
      layerConfigurationKey: layerConfigurationKeyOverride ?? renderMode.name,
      layerDefinitions: layerDefinitions,
      anchorLayerIdFor: _insertionAnchorFor,
    );
    if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
    if (!baseResult.isHealthy || !clearCityDynamicChannels) return baseResult;

    // Country reuses the same native style after returning from City. Clear
    // only City channels that are already installed; never create City layers
    // during a cold Country entry just to publish an empty payload.
    const emptyFeatureCollection = <String, dynamic>{
      'type': 'FeatureCollection',
      'features': <dynamic>[],
    };
    final results = <NativeAnnotationUpdateResult>[baseResult];
    if (_runtimeSourceIds.contains(
      NativeAnnotationLayerIds.cityReferenceSourceId,
    )) {
      final referenceResult = await _updateSourceBackedLayers(
        activeController: guardedController,
        sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
        featureCollection: emptyFeatureCollection,
        styleGeneration: styleGeneration,
        payloadHash: 'country-clear-city-reference-v1',
        layerConfigurationKey: 'city-reference-native-cluster-v3-hidden',
        layerDefinitions: _nativeAnnotationCityReferenceLayerDefinitions,
        anchorLayerIdFor: _insertionAnchorFor,
      );
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      results.add(referenceResult);
      if (!referenceResult.isHealthy) return _combineUpdateResults(results);
    }
    if (_runtimeSourceIds.contains(NativeAnnotationLayerIds.cityUserSourceId)) {
      final userResult = await _updateSourceBackedLayers(
        activeController: guardedController,
        sourceId: NativeAnnotationLayerIds.cityUserSourceId,
        featureCollection: emptyFeatureCollection,
        styleGeneration: styleGeneration,
        payloadHash: 'country-clear-city-user-v1',
        layerConfigurationKey: 'city-user-v1',
        layerDefinitions: _nativeAnnotationCityUserLayerDefinitions,
        anchorLayerIdFor: _insertionAnchorFor,
      );
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      results.add(userResult);
      if (!userResult.isHealthy) return _combineUpdateResults(results);
    }
    if (_runtimeSourceIds.contains(
      NativeAnnotationLayerIds.citySelectedSourceId,
    )) {
      final selectedResult = await _updateSourceBackedLayers(
        activeController: guardedController,
        sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
        featureCollection: emptyFeatureCollection,
        styleGeneration: styleGeneration,
        payloadHash: 'country-clear-city-selected-v1',
        layerConfigurationKey: 'city-selected-v1',
        layerDefinitions: _nativeAnnotationCitySelectedLayerDefinitions,
        anchorLayerIdFor: _insertionAnchorFor,
      );
      if (!current()) return const NativeAnnotationUpdateResult.skippedStale();
      results.add(selectedResult);
    }
    return _combineUpdateResults(results);
  }

  NativeAnnotationUpdateResult _combineUpdateResults(
    List<NativeAnnotationUpdateResult> results,
  ) {
    String? insertionAnchor;
    for (final result in results) {
      insertionAnchor ??= result.insertionAnchor;
    }
    return NativeAnnotationUpdateResult(
      controllerAvailable: results.every(
        (result) => result.controllerAvailable,
      ),
      sourceReady: results.every((result) => result.sourceReady),
      sourceUpdated: results.every(
        (result) => result.sourceUpdated || result.sourceUpdateSkipped,
      ),
      sourceRecreated: results.any((result) => result.sourceRecreated),
      sourceUpdateSkipped: results.every(
        (result) => result.sourceUpdateSkipped,
      ),
      layerReady: results.every((result) => result.layerReady),
      isStale: results.any((result) => result.isStale),
      insertionAnchor: insertionAnchor,
      addedLayerIds: <String>[
        for (final result in results) ...result.addedLayerIds,
      ],
      failedLayerIds: <String>[
        for (final result in results) ...result.failedLayerIds,
      ],
      activeLayerIds: <String>[
        for (final result in results) ...result.activeLayerIds,
      ],
      missingLayerIds: <String>[
        for (final result in results) ...result.missingLayerIds,
      ],
    );
  }

  void resetForStyleGeneration(int styleGeneration) {
    if (_styleGeneration == styleGeneration) return;
    _styleGeneration = styleGeneration;
    _runtimeSourceIds.clear();
    _runtimeLayerIds.clear();
    _sourcePayloadKeys.clear();
    _layerConfigurationKeys.clear();
    _reportedMissingAnchor = false;
  }

  bool get _nativeMapIsActive => isMapActive?.call() ?? true;

  bool _generationIsCurrent(
    int ownerGeneration,
    int styleGeneration,
    int sceneGeneration,
  ) =>
      isGenerationCurrent?.call(
        ownerGeneration,
        styleGeneration,
        sceneGeneration,
      ) ??
      true;

  Future<NativeAnnotationUpdateResult> _updateSourceBackedLayers({
    required NativeAnnotationLayerController activeController,
    required String sourceId,
    required Map<String, dynamic> featureCollection,
    required int styleGeneration,
    required String payloadHash,
    required String layerConfigurationKey,
    required List<_NativeAnnotationLayerDefinition> layerDefinitions,
    required String? Function(Set<String> layerIds) anchorLayerIdFor,
  }) async {
    final expectedLayerIds = layerDefinitions
        .map((definition) => definition.layerId)
        .toList(growable: false);
    final canReuseLayerConfiguration =
        _layerConfigurationKeys[sourceId] == layerConfigurationKey &&
        _runtimeSourceIds.contains(sourceId) &&
        expectedLayerIds.every(_runtimeLayerIds.contains);
    if (canReuseLayerConfiguration) {
      final sourceUpdated = await _updateGeoJsonSourceOptimistically(
        activeController,
        featureCollection,
        sourceId: sourceId,
        styleGeneration: styleGeneration,
        payloadHash: payloadHash,
      );
      if (!sourceUpdated.sourceReady) {
        return const NativeAnnotationUpdateResult.failed(
          controllerAvailable: true,
          sourceReady: false,
          insertionAnchor: null,
        );
      }
      return NativeAnnotationUpdateResult(
        controllerAvailable: true,
        sourceReady: true,
        sourceUpdated: sourceUpdated.sourceUpdated,
        sourceRecreated: sourceUpdated.sourceRecreated,
        sourceUpdateSkipped: sourceUpdated.sourceUpdateSkipped,
        layerReady: true,
        insertionAnchor: null,
        activeLayerIds: expectedLayerIds,
      );
    }

    final probedLayerIds = await _readLayerIds(activeController);
    final mutableLayerIds = _knownLayerIdsForDefinitions(
      probedLayerIds,
      layerDefinitions,
    );
    final anchorLayerId = anchorLayerIdFor(mutableLayerIds);

    final sourceUpdated = await _updateGeoJsonSourceOptimistically(
      activeController,
      featureCollection,
      sourceId: sourceId,
      styleGeneration: styleGeneration,
      payloadHash: payloadHash,
    );
    if (!sourceUpdated.sourceReady) {
      return NativeAnnotationUpdateResult.failed(
        controllerAvailable: true,
        sourceReady: false,
        insertionAnchor: anchorLayerId,
      );
    }

    final layerResult = await _ensureLayers(
      activeController,
      mutableLayerIds,
      anchorLayerId,
      layerDefinitions,
    );
    if (layerResult.failedLayerIds.isEmpty &&
        layerResult.missingLayerIds.isEmpty) {
      _layerConfigurationKeys[sourceId] = layerConfigurationKey;
    }

    return NativeAnnotationUpdateResult(
      controllerAvailable: true,
      sourceReady: true,
      sourceUpdated: sourceUpdated.sourceUpdated,
      sourceRecreated: sourceUpdated.sourceRecreated,
      sourceUpdateSkipped: sourceUpdated.sourceUpdateSkipped,
      layerReady:
          layerResult.failedLayerIds.isEmpty &&
          layerResult.missingLayerIds.isEmpty,
      insertionAnchor: anchorLayerId,
      addedLayerIds: layerResult.addedLayerIds,
      failedLayerIds: layerResult.failedLayerIds,
      activeLayerIds: layerResult.activeLayerIds,
      missingLayerIds: layerResult.missingLayerIds,
    );
  }

  Future<List<String>?> _readLayerIds(
    NativeAnnotationLayerController activeController,
  ) async {
    try {
      return await activeController.getLayerIds();
    } catch (error) {
      if (error is NativeAnnotationMapInactiveException ||
          nativeAnnotationIsStyleTransitionError(error)) {
        _reportNativeMapInactive('getLayerIds', error);
        return null;
      }
      _reportIntrospectionUnavailable('getLayerIds', error);
      _emitNote(
        NativeAnnotationNote(
          code: NativeAnnotationNoteCode.layerIdsUnavailable,
          message:
              'PASS WITH NOTES: native annotation engine continuing in '
              'registry-only mode because MapLibre layer ids could not be '
              'read: $error',
        ),
      );
      return null;
    }
  }

  Set<String> _knownLayerIdsForDefinitions(
    List<String>? probedLayerIds,
    List<_NativeAnnotationLayerDefinition> layerDefinitions,
  ) {
    if (probedLayerIds != null) {
      final layerIds = probedLayerIds.toSet();
      for (final definition in layerDefinitions) {
        if (!layerIds.contains(definition.layerId)) {
          _runtimeLayerIds.remove(definition.layerId);
        }
      }
      return layerIds;
    }
    return _runtimeLayerIds.toSet();
  }

  String? _insertionAnchorFor(Set<String> layerIds) {
    if (layerIds.contains(NativeAnnotationLayerIds.roadLabelInsertionAnchor)) {
      return NativeAnnotationLayerIds.roadLabelInsertionAnchor;
    }
    if (layerIds.contains(NativeAnnotationLayerIds.fallbackInsertionAnchor)) {
      return NativeAnnotationLayerIds.fallbackInsertionAnchor;
    }
    if (layerIds.contains(NativeAnnotationLayerIds.primaryInsertionAnchor)) {
      return NativeAnnotationLayerIds.primaryInsertionAnchor;
    }

    if (!_reportedMissingAnchor) {
      _reportedMissingAnchor = true;
      _emitNote(
        const NativeAnnotationNote(
          code: NativeAnnotationNoteCode.insertionAnchorUnavailable,
          message:
              'PASS WITH NOTES: native annotation engine will add layers '
              'without an insertion anchor because highway-name-path, '
              'label_other, and memorymap-base-poi anchors are unavailable.',
        ),
      );
    }
    return null;
  }

  Future<_NativeAnnotationSourceUpdateResult>
  _updateGeoJsonSourceOptimistically(
    NativeAnnotationLayerController activeController,
    Map<String, dynamic> featureCollection, {
    required String sourceId,
    required int styleGeneration,
    required String payloadHash,
  }) async {
    final payloadKey = _sourcePayloadKey(
      styleGeneration: styleGeneration,
      sourceId: sourceId,
      payloadHash: payloadHash,
    );
    if (_runtimeSourceIds.contains(sourceId)) {
      if (_sourcePayloadKeys[sourceId] == payloadKey) {
        return const _NativeAnnotationSourceUpdateResult(
          sourceReady: true,
          sourceUpdated: false,
          sourceUpdateSkipped: true,
        );
      }
      final updated = await _updateSource(
        activeController,
        featureCollection,
        sourceId: sourceId,
        allowMissingSource: true,
      );
      if (updated == _NativeAnnotationSourceUpdateState.updated) {
        _sourcePayloadKeys[sourceId] = payloadKey;
        return const _NativeAnnotationSourceUpdateResult(
          sourceReady: true,
          sourceUpdated: true,
          sourceUpdateSkipped: false,
        );
      }
      if (updated == _NativeAnnotationSourceUpdateState.failed) {
        return const _NativeAnnotationSourceUpdateResult(
          sourceReady: true,
          sourceUpdated: false,
          sourceUpdateSkipped: false,
        );
      }
      _runtimeSourceIds.remove(sourceId);
      _sourcePayloadKeys.remove(sourceId);
    }

    if (!_nativeMapIsActive) {
      _reportNativeMapInactive('addGeoJsonSource', null, sourceId: sourceId);
      return const _NativeAnnotationSourceUpdateResult(
        sourceReady: false,
        sourceUpdated: false,
        sourceUpdateSkipped: false,
      );
    }
    final addResult = await _addGeoJsonSource(
      activeController,
      featureCollection,
      sourceId,
    );
    if (addResult == _NativeAnnotationSourceAddState.failed) {
      return const _NativeAnnotationSourceUpdateResult(
        sourceReady: false,
        sourceUpdated: false,
        sourceUpdateSkipped: false,
      );
    }
    if (addResult == _NativeAnnotationSourceAddState.added) {
      // addGeoJsonSource already ingested this payload. Avoid immediately
      // serializing and crossing the platform bridge a second time with an
      // identical setGeoJsonSource call during first useful City scene.
      _sourcePayloadKeys[sourceId] = payloadKey;
      return const _NativeAnnotationSourceUpdateResult(
        sourceReady: true,
        sourceUpdated: true,
        sourceRecreated: true,
        sourceUpdateSkipped: false,
      );
    }

    // The native style already had the source but this runtime registry did
    // not. Adopt it, then synchronize its payload exactly once.
    final updated = await _updateSource(
      activeController,
      featureCollection,
      sourceId: sourceId,
      allowMissingSource: false,
    );
    if (updated == _NativeAnnotationSourceUpdateState.updated) {
      _sourcePayloadKeys[sourceId] = payloadKey;
    }
    return _NativeAnnotationSourceUpdateResult(
      sourceReady: true,
      sourceUpdated: updated == _NativeAnnotationSourceUpdateState.updated,
      sourceRecreated: false,
      sourceUpdateSkipped: false,
    );
  }

  Future<_NativeAnnotationSourceAddState> _addGeoJsonSource(
    NativeAnnotationLayerController activeController,
    Map<String, dynamic> featureCollection,
    String sourceId,
  ) async {
    try {
      await activeController.addGeoJsonSource(sourceId, featureCollection);
      _runtimeSourceIds.add(sourceId);
      _emitThrottledNoiseNote(
        'native-annotation-source-add-succeeded:$sourceId',
        (suppressed) => NativeAnnotationNote(
          code: NativeAnnotationNoteCode.sourceAddSucceeded,
          message:
              'PASS WITH NOTES: native annotation engine source '
              '$sourceId added successfully'
              '${_nativeAnnotationSuppressedSuffix(suppressed)}.',
        ),
      );
      return _NativeAnnotationSourceAddState.added;
    } catch (error) {
      if (nativeAnnotationIsMapLifecycleError(error)) {
        _reportNativeMapInactive('addGeoJsonSource', error, sourceId: sourceId);
        return _NativeAnnotationSourceAddState.failed;
      }
      if (_isAlreadyExistsError(error, sourceId)) {
        _runtimeSourceIds.add(sourceId);
        _emitThrottledNoiseNote(
          'native-annotation-source-adopt-succeeded:$sourceId',
          (suppressed) => NativeAnnotationNote(
            code: NativeAnnotationNoteCode.sourceAddSucceeded,
            message:
                'PASS WITH NOTES: native annotation engine source '
                '$sourceId already exists; adopting it in registry-only mode'
                '${_nativeAnnotationSuppressedSuffix(suppressed)}.',
          ),
        );
        return _NativeAnnotationSourceAddState.adopted;
      }
      _emitNote(
        NativeAnnotationNote(
          code: NativeAnnotationNoteCode.sourceAddFailed,
          message:
              'PASS WITH NOTES: native annotation engine source add failed: '
              '$error; the next update will retry.',
        ),
      );
      return _NativeAnnotationSourceAddState.failed;
    }
  }

  Future<_NativeAnnotationSourceUpdateState> _updateSource(
    NativeAnnotationLayerController activeController,
    Map<String, dynamic> featureCollection, {
    required String sourceId,
    bool allowMissingSource = false,
  }) async {
    if (!_nativeMapIsActive) {
      _reportNativeMapInactive('setGeoJsonSource', null, sourceId: sourceId);
      return _NativeAnnotationSourceUpdateState.failed;
    }
    try {
      await activeController.setGeoJsonSource(sourceId, featureCollection);
      _runtimeSourceIds.add(sourceId);
      _emitThrottledNoiseNote(
        'native-annotation-source-update-succeeded:$sourceId',
        (suppressed) => NativeAnnotationNote(
          code: NativeAnnotationNoteCode.sourceUpdateSucceeded,
          message:
              'PASS WITH NOTES: native annotation engine source update '
              'succeeded source=$sourceId '
              'features=${_featureCount(featureCollection)}'
              '${_nativeAnnotationSuppressedSuffix(suppressed)}.',
        ),
      );
      return _NativeAnnotationSourceUpdateState.updated;
    } catch (error) {
      if (nativeAnnotationIsMapLifecycleError(error)) {
        _reportNativeMapInactive('setGeoJsonSource', error, sourceId: sourceId);
        return _NativeAnnotationSourceUpdateState.failed;
      }
      if (allowMissingSource && _isMissingSourceError(error, sourceId)) {
        _runtimeSourceIds.remove(sourceId);
        _emitNote(
          NativeAnnotationNote(
            code: NativeAnnotationNoteCode.sourceUpdateFailed,
            message:
                'PASS WITH NOTES: native annotation engine source '
                '$sourceId was missing during update; recreating it.',
          ),
        );
        return _NativeAnnotationSourceUpdateState.missingSource;
      }
      _emitNote(
        NativeAnnotationNote(
          code: NativeAnnotationNoteCode.sourceUpdateFailed,
          message:
              'PASS WITH NOTES: native annotation engine source update '
              'failed: $error',
        ),
      );
      return _NativeAnnotationSourceUpdateState.failed;
    }
  }

  Future<_NativeAnnotationLayerInstallResult> _ensureLayers(
    NativeAnnotationLayerController activeController,
    Set<String> layerIds,
    String? anchorLayerId,
    List<_NativeAnnotationLayerDefinition> layerDefinitions,
  ) async {
    final addedLayerIds = <String>[];
    final failedLayerIds = <String>[];
    for (final definition in layerDefinitions) {
      if (!_nativeMapIsActive) {
        _reportNativeMapInactive(
          'ensureLayer',
          null,
          layerId: definition.layerId,
          sourceId: definition.sourceId,
        );
        failedLayerIds.add(definition.layerId);
        break;
      }
      if (layerIds.contains(definition.layerId)) {
        _runtimeLayerIds.add(definition.layerId);
        continue;
      }

      final existingLayerBeforeAdd = await _layerExistsBeforeAdd(
        activeController,
        definition.layerId,
      );
      if (!_nativeMapIsActive) {
        failedLayerIds.add(definition.layerId);
        break;
      }
      if (existingLayerBeforeAdd == true) {
        layerIds.add(definition.layerId);
        _runtimeLayerIds.add(definition.layerId);
        _emitThrottledNoiseNote(
          'native-annotation-layer-present-before-add:${definition.layerId}',
          (suppressed) => NativeAnnotationNote(
            code: NativeAnnotationNoteCode.layerAddSucceeded,
            message:
                'PASS WITH NOTES: native annotation engine layer '
                '${definition.layerId} was already present before add'
                '${_nativeAnnotationSuppressedSuffix(suppressed)}.',
          ),
        );
        continue;
      }

      try {
        await definition.addTo(activeController, anchorLayerId: anchorLayerId);
        layerIds.add(definition.layerId);
        _runtimeLayerIds.add(definition.layerId);
        addedLayerIds.add(definition.layerId);
        _logNativeAnnotationLifecycle(
          '[NativeAnnotationLayerLifecycle] layer=${definition.layerId} '
          'action=add/register result=succeeded',
        );
        _emitThrottledNoiseNote(
          'native-annotation-layer-add-succeeded:${definition.layerId}',
          (suppressed) => NativeAnnotationNote(
            code: NativeAnnotationNoteCode.layerAddSucceeded,
            message:
                'PASS WITH NOTES: native annotation engine layer '
                '${definition.layerId} added successfully '
                'below=${definition.debugTopLayer ? 'top' : anchorLayerId ?? 'unanchored'} '
                'filter=${definition.filter ?? 'none'}'
                '${_nativeAnnotationSuppressedSuffix(suppressed)}.',
          ),
        );
      } catch (error) {
        if (nativeAnnotationIsMapLifecycleError(error)) {
          failedLayerIds.add(definition.layerId);
          _runtimeLayerIds.remove(definition.layerId);
          _reportNativeMapInactive(
            'addLayer',
            error,
            layerId: definition.layerId,
            sourceId: definition.sourceId,
          );
          break;
        }
        if (_isAlreadyExistsError(error, definition.layerId)) {
          layerIds.add(definition.layerId);
          _runtimeLayerIds.add(definition.layerId);
          _emitThrottledNoiseNote(
            'native-annotation-layer-present-after-add:${definition.layerId}',
            (suppressed) => NativeAnnotationNote(
              code: NativeAnnotationNoteCode.layerAddSucceeded,
              message:
                  'PASS WITH NOTES: native annotation engine layer '
                  '${definition.layerId} was already present after a '
                  'concurrent add${_nativeAnnotationSuppressedSuffix(suppressed)}.',
            ),
          );
          continue;
        }
        failedLayerIds.add(definition.layerId);
        _runtimeLayerIds.remove(definition.layerId);
        _emitNote(
          NativeAnnotationNote(
            code: NativeAnnotationNoteCode.layerAddFailed,
            message:
                'PASS WITH NOTES: native annotation engine layer '
                '${definition.layerId} add failed: $error; the next update '
                'will retry if the layer is still missing.',
          ),
        );
      }
    }
    final existenceCheck = await _emitLayerExistsCheck(
      activeController,
      layerDefinitions,
    );
    final fallbackActiveLayerIds = layerDefinitions
        .where((definition) => layerIds.contains(definition.layerId))
        .map((definition) => definition.layerId)
        .toList(growable: false);
    final fallbackMissingLayerIds = layerDefinitions
        .where((definition) => !layerIds.contains(definition.layerId))
        .map((definition) => definition.layerId)
        .toList(growable: false);
    return _NativeAnnotationLayerInstallResult(
      addedLayerIds: addedLayerIds,
      failedLayerIds: failedLayerIds,
      activeLayerIds: existenceCheck?.activeLayerIds ?? fallbackActiveLayerIds,
      missingLayerIds:
          existenceCheck?.missingLayerIds ?? fallbackMissingLayerIds,
    );
  }

  Future<bool?> _layerExistsBeforeAdd(
    NativeAnnotationLayerController activeController,
    String layerId,
  ) async {
    try {
      return (await activeController.getLayerIds()).contains(layerId);
    } catch (error) {
      if (error is NativeAnnotationMapInactiveException ||
          nativeAnnotationIsStyleTransitionError(error)) {
        _reportNativeMapInactive(
          'preAddLayerExistsCheck',
          error,
          layerId: layerId,
        );
        return false;
      }
      _reportIntrospectionUnavailable('getLayerIds', error);
      return null;
    }
  }

  Future<_NativeAnnotationLayerExistenceCheck?> _emitLayerExistsCheck(
    NativeAnnotationLayerController activeController,
    List<_NativeAnnotationLayerDefinition> definitions,
  ) async {
    try {
      final layerIds = (await activeController.getLayerIds()).toSet();
      final active = <String>[];
      final missing = <String>[];
      for (final definition in definitions) {
        if (layerIds.contains(definition.layerId)) {
          active.add(definition.layerId);
        } else {
          missing.add(definition.layerId);
          _runtimeLayerIds.remove(definition.layerId);
        }
      }
      _emitThrottledNoiseNote(
        'native-annotation-layer-exists-check',
        (suppressed) => NativeAnnotationNote(
          code: NativeAnnotationNoteCode.layerExistsCheck,
          message:
              'PASS WITH NOTES: native annotation engine layer check '
              'active=${active.join(',')} missing=${missing.join(',')}'
              '${_nativeAnnotationSuppressedSuffix(suppressed)}.',
        ),
      );
      return _NativeAnnotationLayerExistenceCheck(
        activeLayerIds: active,
        missingLayerIds: missing,
      );
    } catch (error) {
      if (error is NativeAnnotationMapInactiveException ||
          nativeAnnotationIsStyleTransitionError(error)) {
        _reportNativeMapInactive('getLayerIds', error);
        return null;
      }
      _reportIntrospectionUnavailable('getLayerIds', error);
      return null;
    }
  }

  bool _isAlreadyExistsError(Object error, String id) {
    final message = error.toString().toLowerCase();
    return message.contains('already exists') &&
        message.contains(id.toLowerCase());
  }

  bool _isMissingSourceError(Object error, String sourceId) {
    final message = error.toString().toLowerCase();
    return (message.contains('source') || message.contains('sources')) &&
        message.contains(sourceId.toLowerCase()) &&
        (message.contains('missing') ||
            message.contains('not found') ||
            message.contains('does not exist'));
  }

  void _reportIntrospectionUnavailable(String method, Object error) {
    if (!_isUnsupportedIntrospectionError(error)) return;
    if (!_reportedUnavailableIntrospectionMethods.add(method)) return;
    _logNativeAnnotationLifecycle(
      '[NativeAnnotationIntrospection] unavailable method=$method '
      'mode=registry-only',
    );
  }

  bool _isUnsupportedIntrospectionError(Object error) {
    if (error is MissingPluginException) return true;
    if (error is UnimplementedError) return true;
    if (error is PlatformException) {
      final message = <Object?>[
        error.code,
        error.message,
        error.details,
      ].where((value) => value != null).join(' ').toLowerCase();
      return message.contains('not implemented') ||
          message.contains('unimplemented') ||
          message.contains('missingplugin') ||
          message.contains('no implementation found');
    }
    final message = error.toString().toLowerCase();
    return message.contains('not implemented') ||
        message.contains('unimplemented');
  }

  void _reportNativeMapInactive(
    String operation,
    Object? error, {
    String? layerId,
    String? sourceId,
  }) {
    if (error != null && !nativeAnnotationIsMapLifecycleError(error)) return;
    if (_reportedInactiveMap) return;
    _reportedInactiveMap = true;
    _emitNote(
      NativeAnnotationNote(
        code: NativeAnnotationNoteCode.controllerUnavailable,
        message:
            'PASS WITH NOTES: native annotation engine skipped operation '
            '$operation because the map is inactive'
            '${layerId == null ? '' : ' layer=$layerId'}'
            '${sourceId == null ? '' : ' source=$sourceId'}.',
      ),
    );
  }

  void _emitGlyphStrategyNote(NativeAnnotationRenderMode renderMode) {
    _emitNote(
      NativeAnnotationNote(
        code: NativeAnnotationNoteCode.glyphStrategy,
        message:
            'PASS WITH NOTES: native annotation engine renderMode=$renderMode '
            'uses bundled Noto font stack and MapLibre collision placement.',
      ),
    );
  }

  void _emitThrottledNoiseNote(
    String key,
    NativeAnnotationNote Function(int suppressed) buildNote,
  ) {
    final throttle = logThrottle;
    if (throttle == null) {
      _emitNote(buildNote(0));
      return;
    }
    final decision = throttle.check(key);
    if (!decision.shouldLog) {
      onLogSuppressed?.call();
      return;
    }
    _emitNote(buildNote(decision.suppressedSinceLastLog));
  }

  void _emitNote(NativeAnnotationNote note) {
    onNote?.call(note);
  }
}

class _NativeAnnotationDesiredGraph {
  final Map<String, dynamic>? featureCollection;
  final NativeAnnotationRenderMode? renderMode;
  final String? payloadHash;
  final bool clearCityDynamicChannels;
  final Map<String, dynamic>? referenceFeatureCollection;
  final Map<String, dynamic>? userFeatureCollection;
  final Map<String, dynamic>? selectedFeatureCollection;
  final String? referencePayloadHash;
  final String? userPayloadHash;
  final String? selectedPayloadHash;
  final int sceneGeneration;

  const _NativeAnnotationDesiredGraph.single({
    required this.featureCollection,
    required this.renderMode,
    required this.payloadHash,
    required this.clearCityDynamicChannels,
    required this.sceneGeneration,
  }) : referenceFeatureCollection = null,
       userFeatureCollection = null,
       selectedFeatureCollection = null,
       referencePayloadHash = null,
       userPayloadHash = null,
       selectedPayloadHash = null;

  const _NativeAnnotationDesiredGraph.city({
    required this.referenceFeatureCollection,
    required this.userFeatureCollection,
    required this.selectedFeatureCollection,
    required this.referencePayloadHash,
    required this.userPayloadHash,
    required this.selectedPayloadHash,
    required this.sceneGeneration,
  }) : featureCollection = null,
       renderMode = null,
       payloadHash = null,
       clearCityDynamicChannels = false;

  const _NativeAnnotationDesiredGraph.country({
    required this.referenceFeatureCollection,
    required this.selectedFeatureCollection,
    required this.referencePayloadHash,
    required this.selectedPayloadHash,
    required this.sceneGeneration,
  }) : featureCollection = null,
       renderMode = null,
       payloadHash = null,
       clearCityDynamicChannels = true,
       userFeatureCollection = null,
       userPayloadHash = null;

  bool get isCity =>
      referenceFeatureCollection != null && userFeatureCollection != null;
  bool get isCountry =>
      referenceFeatureCollection != null && userFeatureCollection == null;
}

int _featureCount(Map<String, dynamic> featureCollection) {
  final features = featureCollection['features'];
  return features is List ? features.length : 0;
}

String _nativeAnnotationSuppressedSuffix(int suppressed) {
  return suppressed > 0 ? ' suppressedSinceLastLog=$suppressed' : '';
}

class _NativeAnnotationLayerInstallResult {
  final List<String> addedLayerIds;
  final List<String> failedLayerIds;
  final List<String> activeLayerIds;
  final List<String> missingLayerIds;

  const _NativeAnnotationLayerInstallResult({
    required this.addedLayerIds,
    required this.failedLayerIds,
    required this.activeLayerIds,
    required this.missingLayerIds,
  });
}

enum _NativeAnnotationSourceAddState { added, adopted, failed }

enum _NativeAnnotationSourceUpdateState { updated, missingSource, failed }

class _NativeAnnotationSourceUpdateResult {
  final bool sourceReady;
  final bool sourceUpdated;
  final bool sourceRecreated;
  final bool sourceUpdateSkipped;

  const _NativeAnnotationSourceUpdateResult({
    required this.sourceReady,
    required this.sourceUpdated,
    this.sourceRecreated = false,
    required this.sourceUpdateSkipped,
  });
}

String _sourcePayloadKey({
  required int styleGeneration,
  required String sourceId,
  required String payloadHash,
}) {
  return '$styleGeneration|$sourceId|$payloadHash';
}

class _NativeAnnotationLayerExistenceCheck {
  final List<String> activeLayerIds;
  final List<String> missingLayerIds;

  const _NativeAnnotationLayerExistenceCheck({
    required this.activeLayerIds,
    required this.missingLayerIds,
  });
}

List<_NativeAnnotationLayerDefinition> _nativeAnnotationLayerDefinitionsFor(
  NativeAnnotationRenderMode renderMode,
) {
  if (renderMode == NativeAnnotationRenderMode.minimalPoiDots ||
      renderMode == NativeAnnotationRenderMode.minimalPoiDotsWithSelection ||
      renderMode ==
          NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels) {
    final selectedEnabled =
        renderMode == NativeAnnotationRenderMode.minimalPoiDotsWithSelection ||
        renderMode ==
            NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels;
    final labelsEnabled =
        renderMode ==
        NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels;
    return _nativeAnnotationFullLayerDefinitions
        .where(
          (definition) =>
              definition.layerId == NativeAnnotationLayerIds.poiHitboxLayerId ||
              definition.layerId == NativeAnnotationLayerIds.poiCircleLayerId ||
              (selectedEnabled &&
                  definition.layerId ==
                      NativeAnnotationLayerIds.selectedHaloLayerId) ||
              (labelsEnabled &&
                  (definition.layerId ==
                          NativeAnnotationLayerIds.countryPoiLabelLayerId ||
                      definition.layerId ==
                          NativeAnnotationLayerIds.poiLabelLayerId ||
                      definition.layerId ==
                          NativeAnnotationLayerIds.selectedLabelLayerId)),
        )
        .toList(growable: false);
  }

  return _nativeAnnotationFullLayerDefinitions;
}

final List<_NativeAnnotationLayerDefinition>
_nativeAnnotationFullLayerDefinitions = <_NativeAnnotationLayerDefinition>[
  if (nativeAnnotationDebugAllPointsEnabled)
    _NativeAnnotationLayerDefinition.circle(
      layerId: NativeAnnotationLayerIds.debugAllPointsLayerId,
      properties: const mgl.CircleLayerProperties(
        circleRadius: 9,
        circleColor: MapVisualTokens.selection,
        circleOpacity: 0.22,
        circleStrokeColor: MapVisualTokens.paper,
        circleStrokeWidth: 2,
        circlePitchScale: 'map',
        circleSortKey: <Object>['get', 'priority'],
      ),
      debugTopLayer: true,
    ),
  _NativeAnnotationLayerDefinition.circle(
    layerId: NativeAnnotationLayerIds.clusterCircleLayerId,
    properties: const mgl.CircleLayerProperties(
      circleRadius: <Object>[
        'interpolate',
        <Object>['linear'],
        <Object>['get', 'clusterCount'],
        2,
        14,
        8,
        20,
        24,
        26,
      ],
      circleColor: MapVisualTokens.cluster,
      circleOpacity: 0.88,
      circleStrokeColor: MapVisualTokens.clusterInner,
      circleStrokeWidth: 2.2,
      circlePitchScale: 'viewport',
      circleSortKey: <Object>['get', 'priority'],
    ),
    filter: nativeAnnotationClusterFilter,
  ),
  _NativeAnnotationLayerDefinition.circle(
    layerId: NativeAnnotationLayerIds.poiHitboxLayerId,
    properties: const mgl.CircleLayerProperties(
      circleRadius: 28,
      circleColor: MapVisualTokens.ink,
      circleOpacity: 0.001,
      circleStrokeColor: MapVisualTokens.ink,
      circleStrokeWidth: 0,
      circlePitchScale: 'viewport',
      circleSortKey: <Object>['get', 'priority'],
    ),
    filter: nativeAnnotationNonCountryDestinationPoiFilter,
    debugTopLayer: true,
  ),
  _NativeAnnotationLayerDefinition.circle(
    layerId: NativeAnnotationLayerIds.poiStatusRingLayerId,
    properties: const mgl.CircleLayerProperties(
      circleRadius: <Object>[
        'interpolate',
        <Object>['linear'],
        <Object>['zoom'],
        CityDisclosureScale.entryLabelMinZoom,
        5.3,
        CityDisclosureScale.neighborhoodMinZoom,
        7.8,
        CityDisclosureScale.detailMinZoom,
        11.6,
        CityDisclosureScale.discoveryLabelsCompleteZoom,
        12.8,
      ],
      circleColor: '#000000',
      circleOpacity: 0,
      circleStrokeColor: <Object>[
        'case',
        <Object>['get', 'userCreated'],
        MapVisualTokens.statusUserCreatedRing,
        <Object>[
          '==',
          <Object>['get', 'status'],
          'visited',
        ],
        MapVisualTokens.statusVisitedRing,
        <Object>[
          '==',
          <Object>['get', 'status'],
          'planned',
        ],
        MapVisualTokens.statusPlannedRing,
        MapVisualTokens.statusWishlistRing,
      ],
      circleStrokeWidth: 3.0,
      circlePitchScale: 'viewport',
      circleSortKey: <Object>['get', 'priority'],
    ),
    filter: <Object>[
      'all',
      nativeAnnotationNonCountryDestinationPoiFilter,
      <Object>[
        'any',
        <Object>['get', 'userCreated'],
        <Object>[
          '!=',
          <Object>['get', 'status'],
          'default',
        ],
      ],
    ],
  ),
  _NativeAnnotationLayerDefinition.circle(
    layerId: NativeAnnotationLayerIds.poiCircleLayerId,
    properties: const mgl.CircleLayerProperties(
      circleRadius: _nativeAnnotationPoiRadius,
      circleColor: <Object>[
        'case',
        <Object>[
          '==',
          <Object>['get', 'category'],
          AppMapFeatureCategory.contextualNeighborCountry,
        ],
        MapVisualTokens.contextualNeighborCountry,
        <Object>[
          '==',
          <Object>['get', 'category'],
          AppMapFeatureCategory.contextualEnclaveCountry,
        ],
        MapVisualTokens.contextualEnclaveCountry,
        _nativeAnnotationCategoryPinColor,
      ],
      circleOpacity: <Object>[
        'case',
        <Object>[
          '==',
          <Object>['get', 'markerStyle'],
          'country-discovery',
        ],
        0.64,
        0.92,
      ],
      circleStrokeColor: MapVisualTokens.markerStroke,
      circleStrokeWidth: <Object>[
        'case',
        <Object>['get', 'selected'],
        2.8,
        <Object>[
          '==',
          <Object>['get', 'category'],
          AppMapFeatureCategory.contextualNeighborCountry,
        ],
        2.2,
        <Object>[
          '==',
          <Object>['get', 'category'],
          AppMapFeatureCategory.contextualEnclaveCountry,
        ],
        2.2,
        <Object>['get', 'userCreated'],
        2.4,
        1.6,
      ],
      circlePitchScale: 'viewport',
      circleSortKey: <Object>['get', 'priority'],
    ),
    filter: nativeAnnotationNonCountryDestinationPoiFilter,
  ),
  _NativeAnnotationLayerDefinition.circle(
    layerId: NativeAnnotationLayerIds.selectedHaloLayerId,
    properties: const mgl.CircleLayerProperties(
      circleRadius: _nativeAnnotationSelectedHaloRadius,
      circleColor: MapVisualTokens.selection,
      circleOpacity: 0,
      circleStrokeColor: MapVisualTokens.selection,
      circleStrokeWidth: 0,
      circlePitchScale: 'viewport',
      circleSortKey: <Object>['get', 'priority'],
    ),
    filter: nativeAnnotationSelectedFilter,
  ),
  _NativeAnnotationLayerDefinition.symbol(
    layerId: NativeAnnotationLayerIds.clusterCountLayerId,
    properties: mgl.SymbolLayerProperties(
      textFont: nativeAnnotationBoldFontStack,
      textField: <Object>[
        'to-string',
        <Object>['get', 'clusterCount'],
      ],
      symbolSortKey: <Object>['get', 'priority'],
      textAllowOverlap: MapCollisionPolicy.reference.textAllowOverlap,
      iconAllowOverlap: MapCollisionPolicy.reference.iconAllowOverlap,
      textIgnorePlacement: MapCollisionPolicy.reference.textIgnorePlacement,
      iconIgnorePlacement: MapCollisionPolicy.reference.iconIgnorePlacement,
      textOptional: true,
      textAnchor: 'center',
      textSize: 13,
      textColor: MapVisualTokens.paper,
      textHaloColor: MapVisualTokens.cluster,
      textHaloWidth: 0.8,
      textHaloBlur: 0.1,
    ),
    filter: nativeAnnotationClusterCountFilter,
  ),
  _NativeAnnotationLayerDefinition.symbol(
    layerId: NativeAnnotationLayerIds.poiGlyphLayerId,
    properties: const mgl.SymbolLayerProperties(
      iconImage: <Object>['get', 'semanticIconImage'],
      symbolSortKey: <Object>['get', 'collisionRank'],
      iconAllowOverlap: MapCollisionPolicy.semanticGlyphIconAllowOverlap,
      // Semantic sprites remain visible, but reserve collision space so
      // optional POI names do not print through a dense marker field.
      iconIgnorePlacement: MapCollisionPolicy.semanticGlyphIconIgnorePlacement,
      iconOptional: true,
      iconOpacity: <Object>[
        'interpolate',
        <Object>['linear'],
        <Object>['zoom'],
        CityDisclosureScale.districtMinZoom,
        0,
        CityDisclosureScale.neighborhoodMinZoom - 0.2,
        0,
        CityDisclosureScale.neighborhoodMinZoom,
        1,
      ],
      iconSize: <Object>[
        'interpolate',
        <Object>['linear'],
        <Object>['zoom'],
        CityDisclosureScale.districtMinZoom,
        0.64,
        CityDisclosureScale.neighborhoodMinZoom,
        1.0,
        CityDisclosureScale.detailMinZoom,
        1.2,
        CityDisclosureScale.discoveryLabelsCompleteZoom,
        1.3,
      ],
      iconPitchAlignment: 'viewport',
      iconRotationAlignment: 'viewport',
    ),
    filter: nativeAnnotationBadgePoiFilter,
  ),
  _countryDestinationMarkerDefinition(
    layerId: NativeAnnotationLayerIds.countryDestinationOverviewMarkerLayerId,
    filter: _countryOverviewLabelFilter,
    minZoom: 0,
    maxZoom: 5.8,
  ),
  _countryDestinationMarkerDefinition(
    layerId: NativeAnnotationLayerIds.countryDestinationOverviewDotLayerId,
    filter: _countryOverviewDotFilter,
    minZoom: 0,
    maxZoom: 5.82,
    capsule: false,
    iconOpacity: const <Object>[
      'interpolate',
      <Object>['linear'],
      <Object>['zoom'],
      0,
      0.58,
      4.6,
      0.82,
      5.62,
      0.96,
      5.8,
      0,
    ],
  ),
  _countryDestinationMarkerDefinition(
    layerId: NativeAnnotationLayerIds.countryDestinationRegionalDotLayerId,
    filter: _countryRegionalDotFilter,
    minZoom: 5.62,
    maxZoom: 6.82,
    capsule: false,
    iconOpacity: const <Object>[
      'interpolate',
      <Object>['linear'],
      <Object>['zoom'],
      5.62,
      0,
      5.8,
      0.9,
      6.58,
      1,
      6.8,
      0,
    ],
  ),
  _countryDestinationMarkerDefinition(
    layerId: NativeAnnotationLayerIds.countryDestinationRegionalMarkerLayerId,
    filter: _countryDestinationClassFilter(const <String>[
      'primary',
      'secondary',
    ]),
    minZoom: 5.62,
    maxZoom: 6.8,
    iconOpacity: const <Object>[
      'interpolate',
      <Object>['linear'],
      <Object>['zoom'],
      5.62,
      0,
      5.8,
      1,
    ],
  ),
  _countryDestinationMarkerDefinition(
    layerId: NativeAnnotationLayerIds.countryDestinationCityMarkerLayerId,
    filter: _countryDestinationClassFilter(const <String>[
      'primary',
      'secondary',
      'discovery',
    ]),
    minZoom: 6.58,
    maxZoom: 8.2,
    iconOpacity: const <Object>[
      'interpolate',
      <Object>['linear'],
      <Object>['zoom'],
      6.58,
      0,
      6.8,
      1,
    ],
  ),
  _countryDestinationMarkerDefinition(
    layerId: NativeAnnotationLayerIds.countryDestinationLocalMarkerLayerId,
    filter: _countryDestinationClassFilter(const <String>[
      'primary',
      'secondary',
      'discovery',
    ]),
    minZoom: 8.2,
  ),
  _NativeAnnotationLayerDefinition.symbol(
    layerId: NativeAnnotationLayerIds.countryPoiLabelLayerId,
    properties: const mgl.SymbolLayerProperties(
      iconImage: <Object>['get', 'semanticIconImage'],
      iconSize: SemanticPoiVisualScale.countryDestinationGlyph,
      iconAnchor: 'center',
      iconAllowOverlap: false,
      iconIgnorePlacement: false,
      iconOptional: false,
      iconPitchAlignment: 'viewport',
      iconRotationAlignment: 'viewport',
      symbolSortKey: <Object>['get', 'collisionRank'],
    ),
    filter: _disabledCountryContextualLegacyLabelFilter,
  ),
  _NativeAnnotationLayerDefinition.symbol(
    layerId: NativeAnnotationLayerIds.poiLabelLayerId,
    properties: mgl.SymbolLayerProperties(
      textFont: nativeAnnotationRegularFontStack,
      // Admission/minZoom is owned by the Dart disclosure plan. Keeping the
      // field feature-only avoids Android MapLibre rejecting the whole layer.
      textField: <Object>['get', 'title'],
      symbolSortKey: <Object>['get', 'collisionRank'],
      symbolZOrder: 'auto',
      textAllowOverlap: MapCollisionPolicy.reference.textAllowOverlap,
      iconAllowOverlap: MapCollisionPolicy.reference.iconAllowOverlap,
      textIgnorePlacement: MapCollisionPolicy.reference.textIgnorePlacement,
      iconIgnorePlacement: MapCollisionPolicy.reference.iconIgnorePlacement,
      textOptional: true,
      symbolAvoidEdges: false,
      textVariableAnchor: nativeAnnotationPoiLabelAnchorCandidates,
      textJustify: 'auto',
      textRadialOffset: 0.78,
      textPadding: 2,
      textSize: <Object>[
        'interpolate',
        <Object>['linear'],
        <Object>['zoom'],
        12.0,
        10.8,
        CityDisclosureScale.detailMinZoom,
        12.0,
        CityDisclosureScale.discoveryLabelsCompleteZoom,
        12.8,
      ],
      textMaxWidth: 13,
      textOpacity: <Object>[
        'interpolate',
        <Object>['linear'],
        <Object>['zoom'],
        12.0,
        0.95,
        CityDisclosureScale.landmarkLabelsCompleteZoom,
        1.0,
      ],
      textColor: MapVisualTokens.label,
      textHaloColor: MapVisualTokens.paperHalo,
      textHaloWidth: 1.8,
      textHaloBlur: 0.2,
    ),
    filter: nativeAnnotationPoiLabelFilter,
  ),
  _NativeAnnotationLayerDefinition.symbol(
    layerId: NativeAnnotationLayerIds.selectedLabelLayerId,
    properties: mgl.SymbolLayerProperties(
      textFont: nativeAnnotationBoldFontStack,
      textField: <Object>['get', 'title'],
      symbolSortKey: <Object>['get', 'collisionRank'],
      symbolZOrder: 'auto',
      // Selected is a required annotation. It may overlap optional labels,
      // but it must never disappear behind them.
      textAllowOverlap: MapCollisionPolicy.selected.textAllowOverlap,
      iconAllowOverlap: MapCollisionPolicy.selected.iconAllowOverlap,
      textIgnorePlacement: MapCollisionPolicy.selected.textIgnorePlacement,
      iconIgnorePlacement: MapCollisionPolicy.selected.iconIgnorePlacement,
      textOptional: true,
      // Selected is required and must not disappear merely because its
      // anchor crosses an internal tile edge.
      symbolAvoidEdges: false,
      textVariableAnchor: nativeAnnotationPoiLabelAnchorCandidates,
      textJustify: 'auto',
      textRadialOffset: 0.95,
      textPadding: 3,
      // The native style has no Medium face. Slightly smaller Bold provides a
      // restrained selected-state emphasis; memory-preview labels keep their
      // existing stronger Bold treatment below.
      textSize: 13.0,
      textMaxWidth: 13,
      textColor: MapVisualTokens.ink,
      textHaloColor: MapVisualTokens.paperHalo,
      textHaloWidth: 2.0,
      textHaloBlur: 0.15,
    ),
    filter: nativeAnnotationSelectedLabelFilter,
  ),
];

_NativeAnnotationLayerDefinition _fullDefinition(String layerId) =>
    _nativeAnnotationFullLayerDefinitions.firstWhere(
      (definition) => definition.layerId == layerId,
    );

_NativeAnnotationLayerDefinition _countryDestinationMarkerDefinition({
  required String layerId,
  required Object filter,
  required double minZoom,
  double? maxZoom,
  bool capsule = true,
  Object iconOpacity = 1,
}) => _NativeAnnotationLayerDefinition.symbol(
  layerId: layerId,
  properties: mgl.SymbolLayerProperties(
    iconImage: <Object>[
      'get',
      capsule ? 'semanticLabelImage' : 'semanticIconImage',
    ],
    iconSize: SemanticPoiVisualScale.countryDestinationGlyph,
    iconAnchor: capsule ? 'left' : 'center',
    // Runtime images are density-compensated by MapLibre Native. Offsetting
    // the left-anchored capsule by its 24px medallion center keeps the actual
    // destination coordinate under the medallion at every title width.
    iconOffset: capsule ? const <double>[-24, 0] : const <double>[0, 0],
    iconOpacity: iconOpacity,
    iconAllowOverlap: false,
    iconIgnorePlacement: false,
    iconOptional: false,
    symbolSortKey: const <Object>['get', 'collisionRank'],
    iconPitchAlignment: 'viewport',
    iconRotationAlignment: 'viewport',
  ),
  filter: filter,
  minZoom: minZoom,
  maxZoom: maxZoom,
);

final List<_NativeAnnotationLayerDefinition>
_nativeAnnotationCountryReferenceLayerDefinitions =
    <_NativeAnnotationLayerDefinition>[
      _fullDefinition(NativeAnnotationLayerIds.poiHitboxLayerId),
      _fullDefinition(NativeAnnotationLayerIds.poiStatusRingLayerId),
      _fullDefinition(NativeAnnotationLayerIds.poiCircleLayerId),
      _fullDefinition(NativeAnnotationLayerIds.countryPoiLabelLayerId),
      _fullDefinition(
        NativeAnnotationLayerIds.countryDestinationOverviewMarkerLayerId,
      ),
      _fullDefinition(
        NativeAnnotationLayerIds.countryDestinationRegionalMarkerLayerId,
      ),
      _fullDefinition(
        NativeAnnotationLayerIds.countryDestinationCityMarkerLayerId,
      ),
      _fullDefinition(
        NativeAnnotationLayerIds.countryDestinationLocalMarkerLayerId,
      ),
      _fullDefinition(
        NativeAnnotationLayerIds.countryDestinationOverviewDotLayerId,
      ),
      _fullDefinition(
        NativeAnnotationLayerIds.countryDestinationRegionalDotLayerId,
      ),
    ];

const List<Object> _nativeCityClusterFilter = <Object>['has', 'point_count'];

const List<Object> _nativeCityUnclusteredPoiFilter = <Object>[
  'all',
  nativeAnnotationBadgePoiFilter,
  _nativeCityActiveFilter,
  <Object>[
    '!',
    <Object>['has', 'point_count'],
  ],
];

// One continuous icon per POI. Names have a subordinate placement pass so
// opening a name cannot evict another icon. Rank never prunes source members.
final List<Object> _nativeCityDiscoveryGlyphSize = <Object>[
  'interpolate',
  <Object>['linear'],
  <Object>['zoom'],
  CityDisclosureScale.overviewSignalMinZoom,
  SemanticPoiVisualScale.cityDiscoveryOverviewGlyph * cityPoiAssetScale,
  CityDisclosureScale.neighborhoodMinZoom,
  SemanticPoiVisualScale.cityDiscoveryNeighborhoodGlyph * cityPoiAssetScale,
  CityDisclosureScale.detailMinZoom,
  SemanticPoiVisualScale.cityDiscoveryDetailGlyph * cityPoiAssetScale,
  18,
  SemanticPoiVisualScale.cityDiscoveryHighZoomGlyph * cityPoiAssetScale,
];

@visibleForTesting
List<Object> nativeCityDiscoveryLabelTextForTesting() =>
    _nativeCityDiscoveryLabelText();

List<Object> _nativeCityDiscoveryIconImage() => <Object>[
  'step',
  <Object>['zoom'],
  '',
  for (final zoom in [
    8.8,
    for (double z = 9; z <= 24; z += 0.25) z,
  ]) ...<Object>[
    zoom,
    <Object>[
      'case',
      <Object>[
        '<=',
        <Object>[
          'coalesce',
          <Object>['get', 'iconMinZoom'],
          8.8,
        ],
        zoom,
      ],
      <Object>['get', 'semanticIconImage'],
      '',
    ],
  ],
];

List<Object> _nativeCityDiscoveryLabelText() => <Object>[
  'step',
  <Object>['zoom'],
  '',
  for (double zoom = 9.5; zoom <= 18; zoom += 0.5) ...<Object>[
    zoom,
    <Object>[
      'case',
      <Object>[
        'all',
        <Object>[
          '==',
          <Object>['get', 'labelMode'],
          AppMapFeatureLabelMode.normal,
        ],
        <Object>[
          '<=',
          <Object>[
            'coalesce',
            <Object>['get', 'minZoom'],
            18,
          ],
          zoom,
        ],
      ],
      <Object>['get', 'title'],
      '',
    ],
  ],
];

_NativeAnnotationLayerDefinition _cityDiscoverySymbol({
  required String sourceId,
  required String layerId,
  bool labels = false,
}) => _NativeAnnotationLayerDefinition._(
  sourceId: sourceId,
  layerId: layerId,
  kind: _NativeAnnotationLayerKind.symbol,
  properties: mgl.SymbolLayerProperties(
    iconImage: labels ? null : _nativeCityDiscoveryIconImage(),
    iconSize: _nativeCityDiscoveryGlyphSize,
    iconAllowOverlap: false,
    iconIgnorePlacement: false,
    iconOptional: false,
    // Compact collision gutters prioritize discovery over oversized badges.
    iconPadding: const <Object>[
      'interpolate',
      <Object>['linear'],
      <Object>['zoom'],
      CityDisclosureScale.overviewSignalMinZoom,
      3,
      CityDisclosureScale.cityPresentationMinZoom,
      2,
      CityDisclosureScale.neighborhoodMinZoom,
      2,
      CityDisclosureScale.detailMinZoom,
      2,
      18,
      1,
    ],
    // Preserve the hierarchy's established icons even when tilt compresses
    // their spacing. New higher-ranked names must not evict an older icon.
    symbolSortKey: labels
        ? const <Object>['get', 'collisionRank']
        : const <Object>[
            'coalesce',
            <Object>['get', 'iconOrder'],
            <Object>['get', 'collisionRank'],
          ],
    iconPitchAlignment: 'viewport',
    iconRotationAlignment: 'viewport',
    textField: labels ? _nativeCityDiscoveryLabelText() : null,
    textOptional: true,
    textAllowOverlap: false,
    textIgnorePlacement: false,
    textFont: nativeAnnotationRegularFontStack,
    textVariableAnchor: nativeAnnotationPoiLabelAnchorCandidates,
    textJustify: 'auto',
    textRadialOffset: 1.25,
    textPadding: 3,
    textSize: const <Object>[
      'interpolate',
      <Object>['linear'],
      <Object>['zoom'],
      10,
      11,
      14,
      12,
      18,
      12.5,
    ],
    textMaxWidth: 10,
    textColor: MapVisualTokens.label,
    textHaloColor: MapVisualTokens.paperHalo,
    textHaloWidth: 1.4,
    textHaloBlur: 0,
  ),
  filter: _nativeCityUnclusteredPoiFilter,
  // Native collision placement traverses layers from top to bottom. Icons
  // reserve their compact boxes before both City names and basemap labels.
  debugTopLayer: !labels,
  minZoom: CityDisclosureScale.overviewSignalMinZoom,
);

final List<_NativeAnnotationLayerDefinition>
_nativeAnnotationCityReferenceLayerDefinitions =
    <_NativeAnnotationLayerDefinition>[
      const _NativeAnnotationLayerDefinition._(
        sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
        layerId: NativeAnnotationLayerIds.cityReferenceClusterCircleLayerId,
        kind: _NativeAnnotationLayerKind.circle,
        properties: mgl.CircleLayerProperties(
          visibility: 'none',
          circleRadius: <Object>[
            'step',
            <Object>['get', 'point_count'],
            12,
            10,
            14,
            100,
            16,
          ],
          circleColor: MapVisualTokens.cluster,
          circleOpacity: 0.92,
          circleStrokeColor: MapVisualTokens.paper,
          circleStrokeWidth: 1.5,
          circlePitchScale: 'viewport',
        ),
        filter: _nativeCityClusterFilter,
        debugTopLayer: true,
        minZoom: CityDisclosureScale.overviewSignalMinZoom,
        maxZoom: CityDisclosureScale.cityPresentationMinZoom,
      ),
      const _NativeAnnotationLayerDefinition._(
        sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
        layerId: NativeAnnotationLayerIds.cityReferenceClusterCountLayerId,
        kind: _NativeAnnotationLayerKind.symbol,
        properties: mgl.SymbolLayerProperties(
          visibility: 'none',
          textField: <Object>[
            'to-string',
            <Object>['get', 'point_count_abbreviated'],
          ],
          textFont: nativeAnnotationBoldFontStack,
          textSize: 11,
          textColor: MapVisualTokens.paper,
          textAllowOverlap: true,
          textIgnorePlacement: false,
        ),
        filter: _nativeCityClusterFilter,
        debugTopLayer: true,
        minZoom: CityDisclosureScale.overviewSignalMinZoom,
        maxZoom: CityDisclosureScale.cityPresentationMinZoom,
      ),
      _cityDiscoverySymbol(
        sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
        layerId: NativeAnnotationLayerIds.cityReferenceGlyphLayerId,
      ),
      _cityDiscoverySymbol(
        sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
        layerId: NativeAnnotationLayerIds.cityReferenceLabelLayerId,
        labels: true,
      ),
    ];

final List<_NativeAnnotationLayerDefinition>
_nativeAnnotationCityUserLayerDefinitions = <_NativeAnnotationLayerDefinition>[
  _cityDiscoverySymbol(
    sourceId: NativeAnnotationLayerIds.cityUserSourceId,
    layerId: NativeAnnotationLayerIds.cityUserGlyphLayerId,
  ),
  _cityDiscoverySymbol(
    sourceId: NativeAnnotationLayerIds.cityUserSourceId,
    layerId: NativeAnnotationLayerIds.cityUserLabelLayerId,
    labels: true,
  ),
];

final List<_NativeAnnotationLayerDefinition>
_nativeAnnotationCitySelectedLayerDefinitions =
    <_NativeAnnotationLayerDefinition>[
      const _NativeAnnotationLayerDefinition._(
        sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
        layerId: NativeAnnotationLayerIds.citySelectedHaloLayerId,
        kind: _NativeAnnotationLayerKind.circle,
        properties: mgl.CircleLayerProperties(
          circleRadius: <Object>[
            'interpolate',
            <Object>['linear'],
            <Object>['zoom'],
            CityDisclosureScale.neighborhoodMinZoom,
            35,
            CityDisclosureScale.detailMinZoom,
            42,
            18,
            46,
          ],
          circleColor: MapVisualTokens.selection,
          circleOpacity: 0,
          circleStrokeColor: MapVisualTokens.selection,
          circleStrokeWidth: 0,
          circlePitchScale: 'viewport',
          circleSortKey: <Object>['get', 'priority'],
        ),
        filter: nativeAnnotationPoiFilter,
        debugTopLayer: false,
      ),
      const _NativeAnnotationLayerDefinition._(
        sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
        layerId: NativeAnnotationLayerIds.citySelectedCircleLayerId,
        kind: _NativeAnnotationLayerKind.circle,
        properties: mgl.CircleLayerProperties(
          circleRadius: 28,
          circleColor: MapVisualTokens.ink,
          circleOpacity: 0.001,
          circleStrokeColor: MapVisualTokens.ink,
          circleStrokeWidth: 0,
          circlePitchScale: 'viewport',
          circleSortKey: <Object>['get', 'priority'],
        ),
        filter: nativeAnnotationPoiFilter,
        debugTopLayer: false,
      ),
      _NativeAnnotationLayerDefinition._(
        sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
        layerId: NativeAnnotationLayerIds.citySelectedGlyphLayerId,
        kind: _NativeAnnotationLayerKind.symbol,
        properties: mgl.SymbolLayerProperties(
          iconImage: <Object>['get', 'semanticIconImage'],
          iconSize: <Object>[
            'interpolate',
            <Object>['linear'],
            <Object>['zoom'],
            CityDisclosureScale.neighborhoodMinZoom,
            SemanticPoiVisualScale.cityDiscoveryNeighborhoodGlyph *
                SemanticPoiVisualScale.selectedGlyphScale *
                cityPoiAssetScale,
            CityDisclosureScale.detailMinZoom,
            SemanticPoiVisualScale.cityDiscoveryDetailGlyph *
                SemanticPoiVisualScale.selectedGlyphScale *
                cityPoiAssetScale,
            18,
            SemanticPoiVisualScale.cityDiscoveryHighZoomGlyph *
                SemanticPoiVisualScale.selectedGlyphScale *
                cityPoiAssetScale,
          ],
          iconAllowOverlap: MapCollisionPolicy.selectedIconAllowOverlap,
          iconIgnorePlacement: MapCollisionPolicy.selectedIconIgnorePlacement,
          iconOptional: false,
          iconPitchAlignment: 'viewport',
          iconRotationAlignment: 'viewport',
          symbolSortKey: <Object>['get', 'priority'],
        ),
        filter: nativeAnnotationPoiFilter,
        debugTopLayer: true,
      ),
      _fullDefinition(NativeAnnotationLayerIds.selectedLabelLayerId).rebind(
        sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
        layerId: NativeAnnotationLayerIds.citySelectedLabelLayerId,
        debugTopLayer: true,
        properties:
            (_fullDefinition(
                      NativeAnnotationLayerIds.selectedLabelLayerId,
                    ).properties
                    as mgl.SymbolLayerProperties)
                .copyWith(
                  const mgl.SymbolLayerProperties(textIgnorePlacement: false),
                ),
      ),
      const _NativeAnnotationLayerDefinition.symbol(
        layerId: NativeAnnotationLayerIds.citySelectedMemoryPreviewLabelLayerId,
        properties: mgl.SymbolLayerProperties(
          textFont: nativeAnnotationBoldFontStack,
          textField: <Object>['get', 'title'],
          symbolSortKey: <Object>['get', 'collisionRank'],
          symbolZOrder: 'auto',
          textAllowOverlap: MapCollisionPolicy.selectedTextAllowOverlap,
          iconAllowOverlap: MapCollisionPolicy.selectedIconAllowOverlap,
          textIgnorePlacement: MapCollisionPolicy.selectedTextIgnorePlacement,
          iconIgnorePlacement: MapCollisionPolicy.selectedIconIgnorePlacement,
          textOptional: true,
          symbolAvoidEdges: false,
          textVariableAnchor: <String>['bottom'],
          textJustify: 'center',
          textRadialOffset: 1.05,
          textPadding: 3,
          textSize: 14,
          textMaxWidth: 13,
          textColor: MapVisualTokens.ink,
          textHaloColor: MapVisualTokens.paperHalo,
          textHaloWidth: 2.6,
          textHaloBlur: 0.15,
        ),
        filter: nativeAnnotationSelectedMemoryPreviewLabelFilter,
      ).rebind(
        sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
        layerId: NativeAnnotationLayerIds.citySelectedMemoryPreviewLabelLayerId,
      ),
    ];

final List<_NativeAnnotationLayerDefinition>
_nativeAnnotationCountrySelectedLayerDefinitions =
    <_NativeAnnotationLayerDefinition>[
      const _NativeAnnotationLayerDefinition._(
        sourceId: NativeAnnotationLayerIds.countrySelectedSourceId,
        layerId: NativeAnnotationLayerIds.countrySelectedCircleLayerId,
        kind: _NativeAnnotationLayerKind.circle,
        properties: mgl.CircleLayerProperties(
          circleRadius: 28,
          circleColor: MapVisualTokens.ink,
          circleOpacity: 0.001,
          circleStrokeColor: MapVisualTokens.ink,
          circleStrokeWidth: 0,
          circlePitchScale: 'viewport',
        ),
        filter: nativeAnnotationSelectedFilter,
        debugTopLayer: false,
      ),
      const _NativeAnnotationLayerDefinition._(
        sourceId: NativeAnnotationLayerIds.countrySelectedSourceId,
        layerId: NativeAnnotationLayerIds.countrySelectedGlyphLayerId,
        kind: _NativeAnnotationLayerKind.symbol,
        properties: mgl.SymbolLayerProperties(
          iconImage: <Object>['get', 'semanticLabelImage'],
          iconSize: <Object>[
            '*',
            SemanticPoiVisualScale.countryDestinationGlyph,
            <Object>['get', 'visualScale'],
          ],
          iconAnchor: 'left',
          iconOffset: <double>[-24, 0],
          iconAllowOverlap: MapCollisionPolicy.selectedIconAllowOverlap,
          iconIgnorePlacement: MapCollisionPolicy.selectedIconIgnorePlacement,
          iconOptional: false,
          iconPitchAlignment: 'viewport',
          iconRotationAlignment: 'viewport',
          symbolSortKey: <Object>['get', 'priority'],
        ),
        filter: _countrySelectedDestinationFilter,
        debugTopLayer: false,
      ),
      const _NativeAnnotationLayerDefinition._(
        sourceId: NativeAnnotationLayerIds.countrySelectedSourceId,
        layerId: NativeAnnotationLayerIds.countrySelectedLabelLayerId,
        kind: _NativeAnnotationLayerKind.symbol,
        properties: mgl.SymbolLayerProperties(
          iconImage: <Object>['get', 'semanticIconImage'],
          iconSize: <Object>[
            '*',
            SemanticPoiVisualScale.countryDestinationGlyph,
            <Object>['get', 'visualScale'],
          ],
          iconAnchor: 'center',
          iconAllowOverlap: MapCollisionPolicy.selectedIconAllowOverlap,
          iconIgnorePlacement: MapCollisionPolicy.selectedIconIgnorePlacement,
          iconOptional: false,
          iconPitchAlignment: 'viewport',
          iconRotationAlignment: 'viewport',
          symbolSortKey: <Object>['get', 'collisionRank'],
        ),
        filter: _countrySelectedContextFilter,
        debugTopLayer: false,
      ),
    ];

enum _NativeAnnotationLayerKind { circle, symbol }

class _NativeAnnotationLayerDefinition {
  final String sourceId;
  final String layerId;
  final _NativeAnnotationLayerKind kind;
  final mgl.LayerProperties properties;
  final Object? filter;
  final bool debugTopLayer;
  final double? minZoom;
  final double? maxZoom;

  const _NativeAnnotationLayerDefinition.circle({
    required this.layerId,
    required mgl.CircleLayerProperties this.properties,
    this.filter,
    this.debugTopLayer = false,
  }) : sourceId = NativeAnnotationLayerIds.sourceId,
       kind = _NativeAnnotationLayerKind.circle,
       minZoom = null,
       maxZoom = null;

  const _NativeAnnotationLayerDefinition.symbol({
    required this.layerId,
    required mgl.SymbolLayerProperties this.properties,
    this.filter,
    this.minZoom,
    this.maxZoom,
  }) : sourceId = NativeAnnotationLayerIds.sourceId,
       kind = _NativeAnnotationLayerKind.symbol,
       debugTopLayer = false;

  _NativeAnnotationLayerDefinition rebind({
    required String sourceId,
    required String layerId,
    Object? filter,
    double? minZoom,
    double? maxZoom,
    bool? debugTopLayer,
    mgl.LayerProperties? properties,
  }) => _NativeAnnotationLayerDefinition._(
    sourceId: sourceId,
    layerId: layerId,
    kind: kind,
    properties: properties ?? this.properties,
    filter: filter ?? this.filter,
    debugTopLayer: debugTopLayer ?? this.debugTopLayer,
    minZoom: minZoom ?? this.minZoom,
    maxZoom: maxZoom ?? this.maxZoom,
  );

  const _NativeAnnotationLayerDefinition._({
    required this.sourceId,
    required this.layerId,
    required this.kind,
    required this.properties,
    required this.filter,
    required this.debugTopLayer,
    this.minZoom,
    this.maxZoom,
  });

  Future<void> addTo(
    NativeAnnotationLayerController controller, {
    required String? anchorLayerId,
  }) {
    final belowLayerId = debugTopLayer ? null : anchorLayerId;
    return switch (kind) {
      _NativeAnnotationLayerKind.circle => controller.addCircleLayer(
        sourceId,
        layerId,
        properties as mgl.CircleLayerProperties,
        belowLayerId: belowLayerId,
        filter: filter,
        minzoom: minZoom,
        maxzoom: maxZoom,
      ),
      _NativeAnnotationLayerKind.symbol => controller.addSymbolLayer(
        sourceId,
        layerId,
        properties as mgl.SymbolLayerProperties,
        belowLayerId: belowLayerId,
        filter: filter,
        minzoom: minZoom,
        maxzoom: maxZoom,
      ),
    };
  }
}
