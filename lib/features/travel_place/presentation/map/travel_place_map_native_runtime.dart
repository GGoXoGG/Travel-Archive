import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../core/map_engine/core/map_engine_diff.dart';
import '../../../../core/map_engine/native_annotations/app_map_feature.dart';
import '../../../../core/map_engine/native_annotations/app_map_feature_geojson_builder.dart';
import '../../../../core/map_engine/native_annotations/native_annotation_layer_service.dart';
import '../../../../core/map_engine/scene/map_scene_transition_coordinator.dart';
import '../../../../core/map_engine/style/city_disclosure_scale.dart';
import '../../../place_map/domain/poi_display.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_host.dart';
import 'travel_place_map_lifecycle_runtime.dart';
import 'travel_place_map_native_annotation_plan.dart';
import 'travel_place_map_runtime_models.dart';
import 'travel_place_map_tap_runtime.dart';

({String hash, int estimatedBytes}) _travelMapNativePayloadFingerprint(
  Iterable<AppMapFeature> features,
) {
  final hash = MapEngineStableHashAccumulator();
  var estimatedBytes = 32;

  void add(String value) {
    hash.add(value);
    estimatedBytes += value.length;
  }

  for (final feature in features) {
    add(feature.appId);
    add(feature.domainId);
    add(feature.title);
    add(feature.kind);
    add(feature.status);
    add(feature.selected ? '1' : '0');
    add(feature.userCreated ? '1' : '0');
    add(feature.category);
    add(feature.categoryFamily);
    add(feature.glyph);
    add(feature.markerStyle);
    add(feature.disclosureClass);
    add('${feature.editorialRank}');
    add(feature.filterMatch ? '1' : '0');
    add(feature.filterActive ? '1' : '0');
    add(feature.semanticIconImage ?? '');
    add(feature.priority.toString());
    add(feature.collisionRank.toString());
    add(feature.labelMode);
    add(feature.lat.toString());
    add(feature.lon.toString());
    add(feature.minZoom?.toString() ?? '');
    add(feature.iconMinZoom?.toString() ?? '');
    add(feature.iconOrder?.toString() ?? '');
    add(feature.maxZoom?.toString() ?? '');
    add(feature.clusterCount?.toString() ?? '');
    // Diagnostic estimate only; MapLibre performs the actual bridge
    // serialization. Avoid allocating a second full GeoJSON string here.
    estimatedBytes += 160;
  }
  return (hash: hash.finish(), estimatedBytes: estimatedBytes);
}

/// Native annotation planning, update scheduling, and runtime diagnostics.
extension TravelMapNativeAnnotationRuntime on TravelPlaceMapScreenState {
  void mapEmitPassWithNotes(String key, String message) {
    if (!mapReportedPassWithNotes.add(key)) return;
    mapLogTravelPlaceMap(message);
  }

  void mapLogHotThrottled(
    String key,
    TravelMapHotLogBuilder buildMessage, {
    String? stateKey,
    Duration? interval,
    void Function(String message)? emit,
  }) {
    if (stateKey != null && mapHotLogStateKeys[key] != stateKey) {
      mapHotLogStateKeys[key] = stateKey;
      mapHotLogThrottle.reset(key);
    }
    travelMapEmitThrottledHotLog(
      throttle: mapHotLogThrottle,
      key: key,
      buildMessage: buildMessage,
      emit: emit,
      interval: interval,
      onSuppressed: mapMapPerformanceMonitor.recordHotLogSuppressed,
    );
  }

  void mapInvalidateNativePlanCache({bool runtimeReset = false}) {
    mapLastNativePlanSignature = null;
    mapLastNativePlan = null;
    mapLastNativePlanRuntimeGeneration = null;
    if (runtimeReset) mapNativeAnnotationRuntimeGeneration++;
  }

  bool mapShouldSkipNativePlan(TravelMapNativePlanInputSignature signature) {
    return mapStyleReady &&
        mapNativeAnnotationLayerService != null &&
        mapNativeAnnotationUpdateHealthy &&
        mapLastNativePlan != null &&
        mapLastNativePlanSignature == signature &&
        mapLastNativePlanRuntimeGeneration ==
            mapNativeAnnotationRuntimeGeneration;
  }

  TravelMapNativePlanInputSignature mapNativePlanInputSignature(
    Iterable<PoiDisplay> pois, {
    required bool enableLabels,
    required int sourceCap,
  }) {
    final selectedPoiId = mapSelectedPoi?.id.trim();
    final labelEnabled = enableLabels;
    return TravelMapNativePlanInputSignature(
      styleGeneration: mapMapStyleGeneration,
      // Zoom disclosure is evaluated by native layer min/max zoom and symbol
      // collision. It must not invalidate a stable GeoJSON payload.
      zoomTier: 0,
      labelPolicyZoomBucket: 0,
      labelAdmissionFingerprint: 'native-style',
      selectedPoiId: selectedPoiId == null || selectedPoiId.isEmpty
          ? '<none>'
          : selectedPoiId,
      poiSurfaceHash: travelMapNativePlanPoiSurfaceHash(
        pois,
        selectedPoiId: selectedPoiId,
        labelEnabled: labelEnabled,
        sourceCap: sourceCap,
      ),
      statusHash: travelMapNativePlanStatusHash(pois),
      sourceCap: sourceCap,
      labelEnabled: labelEnabled,
      memoryPreviewActive: mapMemoryPreviewActive,
      activeCategory: mapSelectedCategory?.trim().isNotEmpty == true
          ? mapSelectedCategory!.trim()
          : '<none>',
    );
  }

  void mapScheduleNativeAnnotations(
    TravelMapNativeAnnotationPlan plan, {
    bool forceImmediate = false,
  }) {
    final selectedFeatures = AppMapFeatureGeoJsonBuilder.semanticFeatures(
      plan.channelized ? plan.selectedFeatures : const <AppMapFeature>[],
      limit: 1,
    );
    final rawReferenceFeatures = AppMapFeatureGeoJsonBuilder.semanticFeatures(
      plan.channelized ? plan.referenceFeatures : plan.features,
      limit: travelPlaceNativePoiSourceCap,
    );
    final rawUserFeatures = AppMapFeatureGeoJsonBuilder.semanticFeatures(
      plan.channelized ? plan.userFeatures : const <AppMapFeature>[],
      limit: CityDisclosureScale.personalSourceCap,
    );
    // Selection owns one sparse native channel. Remove that same domain POI
    // from the stable channels for the submitted frame; otherwise its marker
    // and name are rendered twice at one coordinate and the larger selected
    // sprite is visually buried under the normal one.
    final referenceFeatures = travelMapFeaturesExcludingSelectedPoi(
      features: rawReferenceFeatures,
      selectedFeatures: selectedFeatures,
    );
    final userFeatures = travelMapFeaturesExcludingSelectedPoi(
      features: rawUserFeatures,
      selectedFeatures: selectedFeatures,
    );
    final semanticFeatures = <AppMapFeature>[
      ...referenceFeatures,
      ...userFeatures,
      ...selectedFeatures,
    ];
    mapLogNativeFeatureHealth(semanticFeatures);

    final renderedAppIds = semanticFeatures
        .map((feature) => feature.appId)
        .toSet();
    mapNativePoiByAppId = Map<String, PoiDisplay>.unmodifiable(
      Map<String, PoiDisplay>.fromEntries(
        plan.poiByAppId.entries.where(
          (entry) => renderedAppIds.contains(entry.key),
        ),
      ),
    );
    mapNativePoiByDomainId =
        Map<String, PoiDisplay>.unmodifiable(<String, PoiDisplay>{
          for (final poi in mapNativePoiByAppId.values)
            if (poi.id.trim().isNotEmpty) poi.id.trim(): poi,
        });
    mapNativeClusterByAppId = Map<String, TravelMapCluster>.unmodifiable(
      Map<String, TravelMapCluster>.fromEntries(
        plan.clusterByAppId.entries.where(
          (entry) => renderedAppIds.contains(entry.key),
        ),
      ),
    );
    mapLogNativeSelectedPoi(selectedFeatures);

    Map<String, dynamic> collection(
      List<AppMapFeature> features, {
      required int limit,
    }) => AppMapFeatureGeoJsonBuilder.buildFeatureCollection(
      features,
      limit: limit,
    );
    final referenceFingerprint = _travelMapNativePayloadFingerprint(
      referenceFeatures,
    );
    final userFingerprint = _travelMapNativePayloadFingerprint(userFeatures);
    final selectedFingerprint = _travelMapNativePayloadFingerprint(
      selectedFeatures,
    );
    final pendingUpdate = TravelMapPendingNativeAnnotationUpdate(
      referenceFeatureCollection: collection(
        referenceFeatures,
        limit: CityDisclosureScale.referenceSourceCap,
      ),
      userFeatureCollection: collection(
        userFeatures,
        limit: CityDisclosureScale.personalSourceCap,
      ),
      selectedFeatureCollection: collection(
        selectedFeatures,
        limit: CityDisclosureScale.selectedSourceCap,
      ),
      featureCount: semanticFeatures.length,
      payloadBytes:
          referenceFingerprint.estimatedBytes +
          userFingerprint.estimatedBytes +
          selectedFingerprint.estimatedBytes,
      referencePayloadHash: referenceFingerprint.hash,
      userPayloadHash: userFingerprint.hash,
      selectedPayloadHash: selectedFingerprint.hash,
      statusHash: mapNativeAnnotationStatusHash(userFeatures),
      styleGeneration: mapMapStyleGeneration,
      sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
      poiByAppId: mapNativePoiByAppId,
      poiByDomainId: mapNativePoiByDomainId,
      clusterByAppId: mapNativeClusterByAppId,
    );
    mapMapPerformanceMonitor.recordPoiSourceUpdateRequested(
      featureCount: referenceFeatures.length,
      payloadBytes: referenceFingerprint.estimatedBytes,
    );
    mapMapPerformanceMonitor.recordStatusUpdateRequested();

    final service = mapNativeAnnotationLayerService;
    if (!mapStyleReady || service == null) {
      mapNativeAnnotationUpdateHealthy = false;
      return;
    }
    final statusDiff = mapMapEngineUpdateGate.evaluateStatus(
      styleGeneration: pendingUpdate.styleGeneration,
      statusHash: pendingUpdate.statusHash,
    );
    if (!statusDiff.changed) {
      mapMapPerformanceMonitor.recordStatusUpdateSkipped();
    }
    final referenceDiff = mapMapEngineUpdateGate.evaluatePoiSource(
      styleGeneration: pendingUpdate.styleGeneration,
      sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
      payloadHash: pendingUpdate.referencePayloadHash,
    );
    final userDiff = mapMapEngineUpdateGate.evaluatePoiSource(
      styleGeneration: pendingUpdate.styleGeneration,
      sourceId: NativeAnnotationLayerIds.cityUserSourceId,
      payloadHash: pendingUpdate.userPayloadHash,
    );
    final selectedDiff = mapMapEngineUpdateGate.evaluatePoiSource(
      styleGeneration: pendingUpdate.styleGeneration,
      sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
      payloadHash: pendingUpdate.selectedPayloadHash,
    );
    if (!referenceDiff.changed &&
        !userDiff.changed &&
        !selectedDiff.changed &&
        mapNativeAnnotationUpdateHealthy) {
      mapMapPerformanceMonitor.recordPoiSourceUpdateSkipped();
      return;
    }

    // Selection is a tiny independent channel and must not wait behind camera
    // activity. Initial host commit is also immediate so Country never gives
    // way to City before the required native graph exists.
    final isInitialHostSceneCommit =
        mapUsesPersistentMapHost && !mapHostSceneCommitted;
    if (!forceImmediate &&
        !selectedDiff.changed &&
        !isInitialHostSceneCommit &&
        !mapMapEnginePolicy.allowSourceUpdateDuringCameraMove &&
        mapCameraActivityGate.shouldDeferExpensiveUpdate()) {
      mapPendingNativeAnnotationUpdate = pendingUpdate;
      mapMapPerformanceMonitor.recordPoiSourceUpdateDeferred();
      return;
    }
    mapApplyNativeAnnotationUpdate(pendingUpdate, reason: 'immediate');
  }

  void mapFlushPendingNativeAnnotationsAfterIdle() {
    if (!mapCameraActivityGate.consumeIdleFlushNeeded()) return;
    final pendingUpdate = mapPendingNativeAnnotationUpdate;
    mapPendingNativeAnnotationUpdate = null;
    if (pendingUpdate == null) return;
    mapLogMapEngineDiagnosticOnce(
      'flush:poi-source:${pendingUpdate.payloadHash}:'
          '${pendingUpdate.styleGeneration}',
      'MapEngineDeferredFlush screen=TravelPlace update=poi-source '
          'result=applying hash=${pendingUpdate.payloadHash}',
    );
    mapApplyNativeAnnotationUpdate(pendingUpdate, reason: 'camera-idle');
  }

  void mapApplyNativeAnnotationUpdate(
    TravelMapPendingNativeAnnotationUpdate update, {
    required String reason,
  }) {
    final service = mapNativeAnnotationLayerService;
    if (!mapStyleReady || service == null) {
      mapNativeAnnotationUpdateHealthy = false;
      return;
    }
    final referenceDiff = mapMapEngineUpdateGate.evaluatePoiSource(
      styleGeneration: update.styleGeneration,
      sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
      payloadHash: update.referencePayloadHash,
    );
    final userDiff = mapMapEngineUpdateGate.evaluatePoiSource(
      styleGeneration: update.styleGeneration,
      sourceId: NativeAnnotationLayerIds.cityUserSourceId,
      payloadHash: update.userPayloadHash,
    );
    final selectedDiff = mapMapEngineUpdateGate.evaluatePoiSource(
      styleGeneration: update.styleGeneration,
      sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
      payloadHash: update.selectedPayloadHash,
    );
    if (!referenceDiff.changed &&
        !userDiff.changed &&
        !selectedDiff.changed &&
        mapNativeAnnotationUpdateHealthy) {
      mapMapPerformanceMonitor.recordPoiSourceUpdateSkipped();
      mapLogMapEngineDiagnosticOnce(
        'skip:all-city-channels:${update.referencePayloadHash}:'
            '${update.userPayloadHash}:${update.selectedPayloadHash}',
        'MapEngineDiffSkip screen=TravelPlace reason=all-city-channels-stable',
      );
      return;
    }
    final statusDiff = mapMapEngineUpdateGate.evaluateStatus(
      styleGeneration: update.styleGeneration,
      statusHash: update.statusHash,
    );
    final runtimeLease = mapNativeRuntime.lease;
    final sequence = ++mapNativeAnnotationUpdateSequence;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          mapNativeAnnotationUpdateSequence != sequence ||
          !mapNativeRuntime.isCurrent(runtimeLease)) {
        return;
      }
      final updateStopwatch = Stopwatch()..start();
      unawaited(
        mapNativeRuntime
            .run<NativeAnnotationUpdateResult>(runtimeLease, (adapter) async {
              final result = await service.updateCityChannels(
                referenceFeatureCollection: update.referenceFeatureCollection,
                userFeatureCollection: update.userFeatureCollection,
                selectedFeatureCollection: update.selectedFeatureCollection,
                ownerGeneration: runtimeLease.ownerGeneration,
                styleGeneration: runtimeLease.styleGeneration,
                sceneGeneration: runtimeLease.sceneGeneration,
                referencePayloadHash: update.referencePayloadHash,
                userPayloadHash: update.userPayloadHash,
                selectedPayloadHash: update.selectedPayloadHash,
              );
              final preparingPersistentHandoff =
                  mapUsesPersistentMapHost &&
                  !mapHostSceneCommitted &&
                  !mapNativeRuntime.readiness.cameraCommitted;
              if (result.isHealthy) {
                await mapSetClusterVisibility(
                  adapter,
                  !preparingPersistentHandoff,
                );
              }
              return result;
            })
            .then((result) {
              if (result == null) return;
              if (!mounted ||
                  mapNativeAnnotationUpdateSequence != sequence ||
                  !mapNativeRuntime.isCurrent(runtimeLease)) {
                return;
              }
              updateStopwatch.stop();
              if (result.isStale) {
                // A newer native annotation request owns this runtime lease.
                // Do not let a superseded graph satisfy scene readiness or
                // overwrite the applied-plan caches.
                return;
              }
              if (result.sourceUpdateSkipped) {
                mapMapPerformanceMonitor.recordPoiSourceUpdateSkipped();
              } else if (result.sourceUpdated) {
                mapMapPerformanceMonitor.recordPoiSourceUpdateApplied(
                  duration: updateStopwatch.elapsed,
                  featureCount: update.featureCount,
                  payloadBytes: update.payloadBytes,
                );
              }
              if (result.addedLayerIds.isNotEmpty) {
                mapMapPerformanceMonitor.recordSourceLayerCreation(
                  updateStopwatch.elapsed,
                );
              }
              mapNativeAnnotationUpdateHealthy = result.isHealthy;
              if (result.isHealthy) {
                mapAppliedNativePoiByAppId = update.poiByAppId;
                mapAppliedNativePoiByDomainId = update.poiByDomainId;
                mapAppliedNativeClusterByAppId = update.clusterByAppId;
                // Source readiness is application-defined: MapLibre's public
                // plugin API does not expose a per-source data event. A
                // healthy native update on the current style generation is
                // the exact proof required before the Country camera target
                // may be issued.
                final handoff = widget.handoff;
                if (mapUsesPersistentMapHost &&
                    !mapHostSceneCommitted &&
                    handoff != null &&
                    handoff.readinessTicket.state.phase ==
                        MapSceneReadinessPhase.styleReady) {
                  handoff.readinessTicket.markRequiredSourcesReady();
                }
                mapNativeRuntime.markRequiredGraphReady(runtimeLease);
                unawaited(mapCommitPersistentCityScene());
                if (result.sourceRecreated || result.addedLayerIds.isNotEmpty) {
                  mapNativeAnnotationRuntimeGeneration++;
                  mapLastNativePlanRuntimeGeneration =
                      mapNativeAnnotationRuntimeGeneration;
                }
                mapMapEngineUpdateGate.markPoiSourceApplied(
                  styleGeneration: update.styleGeneration,
                  sourceId: NativeAnnotationLayerIds.cityReferenceSourceId,
                  payloadHash: update.referencePayloadHash,
                );
                mapMapEngineUpdateGate.markPoiSourceApplied(
                  styleGeneration: update.styleGeneration,
                  sourceId: NativeAnnotationLayerIds.cityUserSourceId,
                  payloadHash: update.userPayloadHash,
                );
                mapMapEngineUpdateGate.markPoiSourceApplied(
                  styleGeneration: update.styleGeneration,
                  sourceId: NativeAnnotationLayerIds.citySelectedSourceId,
                  payloadHash: update.selectedPayloadHash,
                );
                if (statusDiff.changed) {
                  mapMapEngineUpdateGate.markStatusApplied(
                    styleGeneration: update.styleGeneration,
                    statusHash: update.statusHash,
                  );
                  mapMapPerformanceMonitor.recordStatusUpdateApplied();
                }
              }
              if (!result.isHealthy) {
                mapInvalidateNativePlanCache(runtimeReset: true);
                mapEmitPassWithNotes(
                  'native-annotation-r0-update-unhealthy:'
                      '${update.styleGeneration}:${update.payloadHash}',
                  'PASS WITH NOTES: Travel Place R2 selected native dot update '
                      'unhealthy sourceReady=${result.sourceReady} '
                      'sourceUpdated=${result.sourceUpdated} '
                      'sourceSkipped=${result.sourceUpdateSkipped} '
                      'layerReady=${result.layerReady} '
                      'anchor=${result.insertionAnchor ?? 'none'} '
                      'activeLayers=${mapFormatIdList(result.activeLayerIds)} '
                      'missingLayers=${mapFormatIdList(result.missingLayerIds)} '
                      'failedLayers=${mapFormatIdList(result.failedLayerIds)}.',
                );
                return;
              }
              mapLogHotThrottled(
                'travel-place-selected-native-dot-healthy',
                (suppressed) =>
                    'PASS WITH NOTES: Travel Place R2 selected native dot update '
                    'healthy source=memorymap-city-reference-source '
                    'reason=$reason '
                    'activeLayers=${mapFormatIdList(result.activeLayerIds)} '
                    'addedLayers=${result.addedLayerIds.isEmpty ? 'already-present' : result.addedLayerIds.join(',')}'
                    '${mapTravelMapSuppressedSuffix(suppressed)}.',
                stateKey:
                    'style=${update.styleGeneration}|reason=$reason|'
                    'sourceRecreated=${result.sourceRecreated}|'
                    'added=${result.addedLayerIds.length}|'
                    'active=${result.activeLayerIds.length}',
              );
            }),
      );
    });
  }

  String mapNativeAnnotationStatusHash(List<AppMapFeature> features) {
    return MapEngineStableHash.hashStatusMap(<String, String>{
      for (final feature in features)
        feature.appId:
            '${feature.status}|${feature.selected}|${feature.labelMode}',
    });
  }

  void mapLogMapEngineDiagnosticOnce(String key, String message) {
    if (!mapMapEngineDiagnosticKeys.add(key)) return;
    mapLogTravelPlaceMap(message);
  }

  void mapLogNativeFeatureHealth(List<AppMapFeature> features) {
    final selectedCount = features.where((feature) => feature.selected).length;
    final poiCount = features
        .where((feature) => feature.kind == AppMapFeatureKind.poi)
        .length;
    final labelCounts = travelMapNativeLabelModeCounts(features);
    final labelSummary = travelMapNativeLabelModeSummary(labelCounts);
    final validPoiTitleCount = travelMapNativeValidPoiTitleCount(features);
    final expectedLabelCount = travelMapNativeExpectedLabelCount(features);
    final stateKey =
        '${features.length}:$selectedCount:$poiCount:$validPoiTitleCount:'
        '$expectedLabelCount:$mapCurrentZoomTier:$labelSummary';

    mapLogHotThrottled('travel-place-r32-native-zoom-labels', (suppressed) {
      final sample = features
          .take(5)
          .map(
            (feature) =>
                '${feature.appId}|${feature.kind}|${feature.title}|'
                '${feature.lat.toStringAsFixed(5)},'
                '${feature.lon.toStringAsFixed(5)}',
          )
          .join(' ; ');
      return 'PASS WITH NOTES: Travel Place R3.2 native zoom labels '
          'sourceFeatures=${features.length} totalValidPois=$poiCount '
          'validTitles=$validPoiTitleCount expectedLabels=$expectedLabelCount '
          'selected=$selectedCount '
          'zoom=${mapCurrentZoom.toStringAsFixed(2)} '
          'zoomTier=$mapCurrentZoomTier '
          'center=${mapCurrentCenter == null ? 'unknown' : '${mapCurrentCenter!.latitude.toStringAsFixed(5)},${mapCurrentCenter!.longitude.toStringAsFixed(5)}'} '
          'labels=$labelSummary '
          'sample=[$sample]${mapTravelMapSuppressedSuffix(suppressed)}.';
    }, stateKey: stateKey);
    unawaited(mapLogNativeVisibleRegion());
  }

  void mapLogNativeSelectedPoi(List<AppMapFeature> features) {
    final selectedFeatures = features
        .where((feature) => feature.selected)
        .toList(growable: false);
    if (selectedFeatures.isEmpty) {
      mapLastNativeSelectedPoiLogKey = null;
      return;
    }

    final selected = selectedFeatures.first;
    final key =
        '${selectedFeatures.length}:${selected.appId}:${selected.domainId}:'
        '${selected.title}';
    if (mapLastNativeSelectedPoiLogKey == key) return;
    mapLastNativeSelectedPoiLogKey = key;

    mapLogTravelPlaceMap(
      'PASS WITH NOTES: Travel Place R2 selected native POI '
      'count=${selectedFeatures.length} appId=${selected.appId} '
      'domainId=${selected.domainId} title=${selected.title}.',
    );
  }
}
