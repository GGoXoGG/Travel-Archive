import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../place_map/domain/poi_display.dart';
import 'travel_place_map_native_annotation_plan.dart';

class TravelMapNativePlanInputSignature {
  final int styleGeneration;
  final int zoomTier;
  final int labelPolicyZoomBucket;
  final String labelAdmissionFingerprint;
  final String selectedPoiId;
  final String poiSurfaceHash;
  final String statusHash;
  final int sourceCap;
  final bool labelEnabled;
  final bool memoryPreviewActive;
  final String activeCategory;

  const TravelMapNativePlanInputSignature({
    required this.styleGeneration,
    required this.zoomTier,
    required this.labelPolicyZoomBucket,
    required this.labelAdmissionFingerprint,
    required this.selectedPoiId,
    required this.poiSurfaceHash,
    required this.statusHash,
    required this.sourceCap,
    required this.labelEnabled,
    this.memoryPreviewActive = false,
    this.activeCategory = '<none>',
  });

  String get shortDebugKey {
    return '$styleGeneration|$zoomTier|$labelPolicyZoomBucket|'
        '$labelAdmissionFingerprint|'
        '$selectedPoiId|$sourceCap|'
        '$labelEnabled|$memoryPreviewActive|$activeCategory|'
        '$poiSurfaceHash|$statusHash';
  }

  bool equivalentExceptSelection(TravelMapNativePlanInputSignature other) {
    return other.styleGeneration == styleGeneration &&
        other.zoomTier == zoomTier &&
        other.labelPolicyZoomBucket == labelPolicyZoomBucket &&
        other.labelAdmissionFingerprint == labelAdmissionFingerprint &&
        other.poiSurfaceHash == poiSurfaceHash &&
        other.statusHash == statusHash &&
        other.activeCategory == activeCategory &&
        other.sourceCap == sourceCap &&
        other.labelEnabled == labelEnabled;
  }

  @override
  bool operator ==(Object other) {
    return other is TravelMapNativePlanInputSignature &&
        other.styleGeneration == styleGeneration &&
        other.zoomTier == zoomTier &&
        other.labelPolicyZoomBucket == labelPolicyZoomBucket &&
        other.labelAdmissionFingerprint == labelAdmissionFingerprint &&
        other.selectedPoiId == selectedPoiId &&
        other.poiSurfaceHash == poiSurfaceHash &&
        other.statusHash == statusHash &&
        other.sourceCap == sourceCap &&
        other.labelEnabled == labelEnabled &&
        other.memoryPreviewActive == memoryPreviewActive &&
        other.activeCategory == activeCategory;
  }

  @override
  int get hashCode => Object.hash(
    styleGeneration,
    zoomTier,
    labelPolicyZoomBucket,
    labelAdmissionFingerprint,
    selectedPoiId,
    poiSurfaceHash,
    statusHash,
    sourceCap,
    labelEnabled,
    memoryPreviewActive,
    activeCategory,
  );
}

class TravelMapPendingNativeAnnotationUpdate {
  final Map<String, dynamic> referenceFeatureCollection;
  final Map<String, dynamic> userFeatureCollection;
  final Map<String, dynamic> selectedFeatureCollection;
  final int featureCount;
  final int payloadBytes;
  final String referencePayloadHash;
  final String userPayloadHash;
  final String selectedPayloadHash;
  final String statusHash;
  final int styleGeneration;
  final String sourceId;
  final Map<String, PoiDisplay> poiByAppId;
  final Map<String, PoiDisplay> poiByDomainId;
  final Map<String, TravelMapCluster> clusterByAppId;

  const TravelMapPendingNativeAnnotationUpdate({
    required this.referenceFeatureCollection,
    required this.userFeatureCollection,
    required this.selectedFeatureCollection,
    required this.featureCount,
    required this.payloadBytes,
    required this.referencePayloadHash,
    required this.userPayloadHash,
    required this.selectedPayloadHash,
    required this.statusHash,
    required this.styleGeneration,
    required this.sourceId,
    required this.poiByAppId,
    required this.poiByDomainId,
    required this.clusterByAppId,
  });

  String get payloadHash => referencePayloadHash;
}

class TravelMapNativeHit {
  final PoiDisplay? _poi;
  final TravelMapCluster? _cluster;
  final TravelMapNativeCluster? _nativeCluster;

  const TravelMapNativeHit.poi(PoiDisplay poi)
    : _poi = poi,
      _cluster = null,
      _nativeCluster = null;

  const TravelMapNativeHit.cluster(TravelMapCluster cluster)
    : _poi = null,
      _cluster = cluster,
      _nativeCluster = null;

  const TravelMapNativeHit.nativeCluster(TravelMapNativeCluster cluster)
    : _poi = null,
      _cluster = null,
      _nativeCluster = cluster;

  PoiDisplay? get poi => _poi;
  TravelMapCluster? get cluster => _cluster;
  TravelMapNativeCluster? get nativeCluster => _nativeCluster;
}

class TravelMapNativeCluster {
  final int clusterId;
  final int count;

  const TravelMapNativeCluster({required this.clusterId, required this.count});
}

class TravelMapViewportPlan {
  final mgl.LatLngBounds bounds;
  final mgl.LatLng targetCenter;
  final double targetZoom;
  final double minZoom;
  final double maxZoom;

  const TravelMapViewportPlan({
    required this.bounds,
    required this.targetCenter,
    required this.targetZoom,
    required this.minZoom,
    required this.maxZoom,
  });

  double preferredZoomFor({
    required double minMapZoom,
    required double maxMapZoom,
  }) => targetZoom.clamp(minMapZoom, maxMapZoom).toDouble();
}
