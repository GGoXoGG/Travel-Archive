import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/map_engine/performance/map_log_throttle.dart';
import 'package:travel_archive/core/map_engine/native_annotations/app_map_feature.dart';
import 'package:travel_archive/core/map_engine/native_annotations/native_annotation_layer_service.dart';
import 'package:travel_archive/core/services/osm_identity_resolver.dart';
import 'package:travel_archive/features/place_map/domain/poi_display.dart';
import 'package:travel_archive/features/travel_place/presentation/travel_place_map_screen.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_camera_runtime.dart';

String _travelMapRuntimeSource() {
  final files =
      Directory('lib/features/travel_place/presentation/map')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((left, right) => left.path.compareTo(right.path));
  return files.map((file) => file.readAsStringSync()).join('\n');
}

void main() {
  group('TravelPlaceMapScreen base helpers', () {
    test('offline coverage notice requires a completed user download', () {
      expect(
        travelMapShouldShowOfflineCoveragePrompt(
          isOffline: true,
          hasCompletedDownload: false,
          isInsideDownloadedCoverage: false,
        ),
        isFalse,
      );
      expect(
        travelMapShouldShowOfflineCoveragePrompt(
          isOffline: false,
          hasCompletedDownload: true,
          isInsideDownloadedCoverage: false,
        ),
        isFalse,
      );
      expect(
        travelMapShouldShowOfflineCoveragePrompt(
          isOffline: true,
          hasCompletedDownload: true,
          isInsideDownloadedCoverage: false,
        ),
        isTrue,
      );
    });

    test('selected POI focus contract blocks hidden search restoration', () {
      final hostSource = File(
        'lib/features/travel_place/presentation/map/'
        'travel_place_map_host.dart',
      ).readAsStringSync();
      final surfaceSource = File(
        'lib/features/travel_place/presentation/map/'
        'travel_place_map_surface_runtime.dart',
      ).readAsStringSync();

      expect(
        hostSource,
        contains('mapSearchFocusNode.canRequestFocus = false'),
      );
      expect(
        surfaceSource,
        contains('mapSearchFocusNode.canRequestFocus = mapSelectedPoi == null'),
      );
      expect(surfaceSource, contains('disposition: UnfocusDisposition.scope'));
    });

    test('precommit disclosure uses the City handoff target zoom', () {
      expect(
        travelMapDisclosureZoom(
          currentZoom: 6.2,
          handoffTargetZoom: 12.2,
          usesPersistentHost: true,
          sceneCommitted: false,
        ),
        12.2,
      );
      expect(
        travelMapDisclosureZoom(
          currentZoom: 13.1,
          handoffTargetZoom: 12.2,
          usesPersistentHost: true,
          sceneCommitted: true,
        ),
        13.1,
      );
    });

    test(
      'persistent City handoff uses the prepared-scene descent contract',
      () {
        final source = _travelMapRuntimeSource();

        expect(source, contains('durationOverride: AppMotion.mapSceneDescent'));
        expect(
          source.indexOf('await adapter.setLayerVisibility('),
          lessThan(source.indexOf(').execute(adapter: adapter, plan: plan)')),
        );
        expect(
          source.indexOf('await mapHideProviderPoiLabelsForCity(adapter);'),
          lessThan(source.indexOf(').execute(adapter: adapter, plan: plan)')),
        );
      },
    );

    test('City clusters are hidden while scene motion is active', () {
      final lifecycleSource = File(
        'lib/features/travel_place/presentation/map/'
        'travel_place_map_lifecycle_runtime.dart',
      ).readAsStringSync();
      final commitStart = lifecycleSource.indexOf(
        'Future<void> mapRunPersistentCitySceneCommit',
      );
      final commitEnd = lifecycleSource.indexOf(
        'Future<void> mapHideProviderPoiLabelsForCity',
        commitStart,
      );
      final commitContract = lifecycleSource.substring(commitStart, commitEnd);
      final firstCountReference = commitContract.indexOf(
        'mapSetClusterVisibility(adapter, false)',
      );
      final cameraExecution = commitContract.indexOf(
        ').execute(adapter: adapter, plan: plan)',
      );
      final secondCountReference = commitContract.indexOf(
        'mapSetClusterVisibility(adapter, true)',
        firstCountReference + 1,
      );
      final stableFrame = commitContract.indexOf(
        'await WidgetsBinding.instance.endOfFrame',
      );

      expect(firstCountReference, greaterThanOrEqualTo(0));
      expect(firstCountReference, lessThan(cameraExecution));
      expect(cameraExecution, lessThan(secondCountReference));
      expect(secondCountReference, lessThan(stableFrame));
      expect(
        commitContract.substring(firstCountReference, cameraExecution),
        contains('false'),
      );
      expect(
        commitContract.substring(secondCountReference, stableFrame),
        contains('true'),
      );

      final leaveStart = lifecycleSource.indexOf(
        'Future<void> mapLeavePersistentCityScene',
      );
      final leaveEnd = lifecycleSource.indexOf(
        'String get mapCameraCacheKey',
        leaveStart,
      );
      final leaveContract = lifecycleSource.substring(leaveStart, leaveEnd);
      expect(
        leaveContract.indexOf('mapSetClusterVisibility(adapter, false)'),
        lessThan(leaveContract.indexOf('mapMapHost.returnToCountry()')),
      );
      expect(leaveContract, contains('false'));

      final nativeRuntimeSource = File(
        'lib/features/travel_place/presentation/map/'
        'travel_place_map_native_runtime.dart',
      ).readAsStringSync();
      expect(nativeRuntimeSource, contains('preparingPersistentHandoff'));
      expect(nativeRuntimeSource, contains('mapSetClusterVisibility('));
      expect(lifecycleSource, contains('visible && !mapCitySceneLeaving'));
      expect(
        nativeRuntimeSource,
        contains('!mapNativeRuntime.readiness.cameraCommitted'),
      );
      expect(
        leaveContract.indexOf('mapCitySceneLeaving = true'),
        lessThan(
          leaveContract.indexOf('mapSetClusterVisibility(adapter, false)'),
        ),
      );
    });

    test('City preparation always hides provider POI names and icons', () {
      final source = File(
        'lib/features/travel_place/presentation/map/'
        'travel_place_map_lifecycle_runtime.dart',
      ).readAsStringSync();
      final start = source.indexOf(
        'Future<void> mapHideProviderPoiLabelsForCity',
      );
      final end = source.indexOf(
        'void mapAbortPersistentCityPreparation',
        start,
      );
      final contract = source.substring(start, end);

      expect(
        contract,
        contains('MapStyleConfig.knownOpenFreeMapBasePoiSymbolLayerIds'),
      );
      expect(contract, contains('MapStyleConfig.basePoiCompanionLayerIds'));
      expect(
        contract,
        contains('MapStyleConfig.knownOpenFreeMapSettlementLabelLayerIds'),
      );
      expect(contract, contains('setLayerVisibility(layerId, false)'));
      expect(contract, isNot(contains('setLayerVisibility(layerId, true)')));
      expect(
        _travelMapRuntimeSource(),
        contains('suppressBaseSettlementLabels: true'),
      );
    });

    test(
      'keeps a city map in context when location is outside its fallback radius',
      () {
        expect(
          travelMapLocationIsWithinCityContext(
            placeLatitude: 39.9334,
            placeLongitude: 32.8597,
            locationLatitude: 40.0,
            locationLongitude: 32.9,
          ),
          isTrue,
        );
        expect(
          travelMapLocationIsWithinCityContext(
            placeLatitude: 39.9334,
            placeLongitude: 32.8597,
            locationLatitude: 41.0082,
            locationLongitude: 28.9784,
          ),
          isFalse,
        );
      },
    );

    test('public constructor remains compatible', () {
      const widget = TravelPlaceMapScreen(countryId: 'TR', placeId: 'istanbul');

      expect(widget.countryId, 'TR');
      expect(widget.placeId, 'istanbul');
    });

    test('coordinate conversion keeps latitude and longitude order', () {
      final latLng = travelMapLatLngFromCoordinates(lat: 41.0082, lon: 28.9784);

      expect(latLng.latitude, closeTo(41.0082, 0.0000001));
      expect(latLng.longitude, closeTo(28.9784, 0.0000001));
    });

    test('city camera pitch is non-zero for 3D provider basemap view', () {
      final target = travelMapLatLngFromCoordinates(lat: 41.0082, lon: 28.9784);
      final camera = travelMapCameraPositionWithCityPitch(
        target: target,
        zoom: 13,
      );

      expect(travelPlaceMapCityPitch, greaterThan(0));
      expect(camera.target, target);
      expect(camera.zoom, 13);
      expect(camera.tilt, travelPlaceMapCityPitch);
    });

    test('POI detail deep links use a balanced contextual zoom', () {
      final runtime = _travelMapRuntimeSource();
      expect(travelPlaceMapPoiDeepLinkFocusZoom, 16.2);
      expect(
        runtime,
        contains('final deepLinkedPoiId = widget.initialPoiId?.trim();'),
      );
      expect(runtime, contains('mapFocusDeepLinkedPoiWhenReady(restoredPoi)'));
      expect(
        travelPlaceMapPoiFocusZoom(
          currentZoom: 8,
          preferredZoom: travelPlaceMapPoiDeepLinkFocusZoom,
        ),
        16.2,
      );
      expect(
        travelPlaceMapPoiFocusZoom(
          currentZoom: 18,
          preferredZoom: travelPlaceMapPoiDeepLinkFocusZoom,
        ),
        16.2,
      );
      expect(
        travelPlaceMapPoiFocusZoom(currentZoom: 18),
        travelPlaceMapPoiSelectionMaxZoom,
      );
    });

    test('selected POI is removed from stable City label channels', () {
      const stableSelected = AppMapFeature(
        appId: 'poi:stable-selected',
        domainId: 'selected-poi',
        title: 'Pembe Köşk',
        kind: AppMapFeatureKind.poi,
        status: 'none',
        selected: false,
        priority: 100,
        labelMode: AppMapFeatureLabelMode.normal,
        lat: 39.90,
        lon: 32.83,
      );
      const stableOther = AppMapFeature(
        appId: 'poi:other',
        domainId: 'other-poi',
        title: 'Komşu Mekân',
        kind: AppMapFeatureKind.poi,
        status: 'none',
        selected: false,
        priority: 90,
        labelMode: AppMapFeatureLabelMode.normal,
        lat: 39.91,
        lon: 32.84,
      );
      const selected = AppMapFeature(
        appId: 'poi:selected',
        domainId: 'selected-poi',
        title: 'Pembe Köşk',
        kind: AppMapFeatureKind.selected,
        status: 'none',
        selected: true,
        priority: 1000,
        labelMode: AppMapFeatureLabelMode.selected,
        lat: 39.90,
        lon: 32.83,
      );

      final filtered = travelMapFeaturesExcludingSelectedPoi(
        features: const <AppMapFeature>[stableSelected, stableOther],
        selectedFeatures: const <AppMapFeature>[selected],
      );

      expect(filtered, const <AppMapFeature>[stableOther]);
      final runtimeSource = File(
        'lib/features/travel_place/presentation/map/'
        'travel_place_map_native_runtime.dart',
      ).readAsStringSync();
      expect(
        RegExp(
          r'travelMapFeaturesExcludingSelectedPoi\(',
        ).allMatches(runtimeSource),
        hasLength(2),
        reason: 'Both reference and user channels must drop the selected POI.',
      );
    });

    test('collapsed POI sheet always fits its fixed header', () {
      const viewportHeight = 832.0;

      final size = travelPlacePoiSheetCollapsedSizeForViewportHeight(
        viewportHeight,
      );

      expect(size, greaterThan(travelPlacePoiSheetPreferredCollapsedSize));
      expect(
        size * viewportHeight,
        greaterThanOrEqualTo(travelPlacePoiSheetCollapsedContentHeight),
      );
      expect(size, lessThanOrEqualTo(travelPlacePoiSheetExpandedSize));
      expect(
        travelPlacePoiSheetCollapsedContentHeight,
        inInclusiveRange(64, 72),
      );
      expect(travelPlacePoiSheetPeekContentHeight, lessThanOrEqualTo(160));
      expect(
        travelPlacePoiSheetPeekContentHeightForTextScale(1.6),
        greaterThan(travelPlacePoiSheetPeekContentHeight),
      );
    });

    test('contextual sheet has typed browse and POI states', () {
      expect(
        travelMapSheetState(
          hasSelectedPoi: false,
          currentSize: 0.09,
          minimumSize: 0.09,
        ),
        TravelMapSheetState.browseCollapsed,
      );
      expect(
        travelMapSheetState(
          hasSelectedPoi: false,
          currentSize: 0.45,
          minimumSize: 0.09,
        ),
        TravelMapSheetState.browseExpanded,
      );
      expect(
        travelMapSheetState(
          hasSelectedPoi: true,
          currentSize: 0.20,
          minimumSize: 0.20,
        ),
        TravelMapSheetState.poiPeek,
      );
      expect(
        travelMapSheetState(
          hasSelectedPoi: true,
          currentSize: 0.55,
          minimumSize: 0.20,
        ),
        TravelMapSheetState.poiPeek,
      );
    });

    test('collapsed POI sheet falls back safely for invalid dimensions', () {
      expect(
        travelPlacePoiSheetCollapsedSizeForViewportHeight(0),
        travelPlacePoiSheetPreferredCollapsedSize,
      );
      expect(
        travelPlacePoiSheetCollapsedSizeForViewportHeight(double.nan),
        travelPlacePoiSheetPreferredCollapsedSize,
      );
    });

    test('collapsed POI sheet fits a keyboard-resized view', () {
      const keyboardResizedViewportHeight = 496.0;

      final size = travelPlacePoiSheetCollapsedSizeForViewportHeight(
        keyboardResizedViewportHeight,
      );

      expect(
        size * keyboardResizedViewportHeight,
        greaterThanOrEqualTo(travelPlacePoiSheetCollapsedContentHeight),
      );
    });
  });

  group('TravelPlace safe tile identity helpers', () {
    test('tap identity decodes only strict rendered feature ids', () {
      final identity = travelMapTileIdentityFromRenderedFeatures(<Object?>[
        <String, Object?>{'id': 'not-safe'},
        <String, Object?>{'id': 1551975822},
      ]);

      expect(identity?.osmType, OsmElementType.way);
      expect(identity?.osmId, 155197582);
      expect(
        TapToAddOsmIdentityContext.fromTappedFeature(
          identity,
        ).identity?.persistentOsmKey,
        'W155197582',
      );

      expect(
        travelMapTileIdentityFromRenderedFeatures(<Object?>[
          <String, Object?>{
            'properties': <String, Object?>{'id': 1231},
          },
        ]),
        isNull,
      );
    });

    test(
      'feature query helper uses hit-rect fallback when point is empty',
      () async {
        Rect? queriedRect;
        final identity = await travelMapTileIdentityFromRenderedFeatureQueries(
          point: const math.Point<double>(10, 20),
          pointQuery: () async => const <Object?>[],
          rectQuery: (rect) async {
            queriedRect = rect;
            return <Object?>[
              <String, Object?>{'id': 4562},
            ];
          },
        );

        expect(identity?.persistentOsmKey, 'W456');
        expect(
          queriedRect,
          travelMapFeatureHitRectForPoint(const math.Point<double>(10, 20)),
        );
      },
    );
  });

  group('TravelPlace native POI tap helpers', () {
    test('collision-hidden reference POIs have no independent tap lane', () {
      expect(
        NativeAnnotationLayerIds.tapLayerIds,
        containsAll(<String>[
          NativeAnnotationLayerIds.cityReferenceHeroMicrodotLayerId,
          NativeAnnotationLayerIds.cityReferenceCuratedMicrodotLayerId,
          NativeAnnotationLayerIds.cityReferenceDiscoveryMicrodotLayerId,
          NativeAnnotationLayerIds.cityReferenceGlyphLayerId,
        ]),
      );
      expect(
        NativeAnnotationLayerIds.tapLayerIds,
        isNot(contains(NativeAnnotationLayerIds.cityReferenceHitboxLayerId)),
      );
      final tapRuntime = File(
        'lib/features/travel_place/presentation/map/travel_place_map_tap_runtime.dart',
      ).readAsStringSync();
      expect(tapRuntime, contains('sole POI hit authority'));
      expect(
        tapRuntime,
        contains('const TravelMapNativeHit? nearestHit = null'),
      );
    });

    test(
      'tap coordinate variants include device-pixel and projected points',
      () {
        final variants = travelMapNativeTapCoordinateVariants(
          tapPoint: const math.Point<double>(20, 30),
          devicePixelRatio: 2,
          mapSize: const Size(300, 500),
          mapGlobalOrigin: const Offset(5, 7),
          projectedLatLngPoint: const math.Point<double>(22, 33),
        );

        expect(
          variants.map((variant) => variant.coordinateSpace),
          containsAll(<String>[
            'raw-logical',
            'raw-logical*dpr',
            'raw-logical/dpr',
            'map-local-corrected',
            'projected-latlng',
          ]),
        );
      },
    );

    test('nearest native POI hit rejects ambiguous close candidates', () {
      final result = travelMapNearestNativePoiHitCandidateSearch(
        tapVariants: travelMapNativeTapCoordinateVariants(
          tapPoint: const math.Point<double>(100, 100),
          devicePixelRatio: 1,
        ),
        candidates: const <TravelMapNativeScreenHitCandidate>[
          TravelMapNativeScreenHitCandidate(
            appId: 'poi:a',
            screenPoint: math.Point<double>(101, 100),
          ),
          TravelMapNativeScreenHitCandidate(
            appId: 'poi:b',
            screenPoint: math.Point<double>(101.2, 100),
          ),
        ],
        radius: 36,
        ambiguousGap: 12,
        ambiguousRatio: 1.35,
      );

      expect(result.hit, isNull);
      expect(result.reason, 'ambiguous');
    });

    test('rendered native POI identity maps back to POI', () {
      final poi = _poi(id: 'atakule', name: 'Atakule');
      final hit = travelMapNativePoiForRenderedFeatures(
        features: <Object?>[
          <String, Object?>{
            'properties': <String, Object?>{
              'appId': 'poi:atakule',
              'kind': AppMapFeatureKind.poi,
            },
          },
        ],
        poiByAppId: <String, PoiDisplay>{'poi:atakule': poi},
        poiByDomainId: <String, PoiDisplay>{'atakule': poi},
      );

      expect(hit, same(poi));
    });
  });

  group('TravelPlace City Engine V2 native renderer', () {
    test('selected POI is isolated from the stable City reference channel', () {
      final selected = _poi(id: 'selected', name: 'Selected');
      final plan = buildTravelMapCityEngineV2AnnotationPlan(
        pois: <PoiDisplay>[_poi(id: 'visible', name: 'Visible')],
        selectedPoi: selected,
        zoom: 14,
      );

      expect(
        travelPlaceMapRendererMode,
        TravelPlaceMapRendererMode.nativeSemanticScene,
      );
      expect(
        plan.referenceFeatures.map((feature) => feature.domainId),
        isNot(contains('selected')),
      );
      expect(plan.selectedFeatures, hasLength(1));
      expect(plan.selectedFeatures.single.domainId, 'selected');
      expect(plan.poiByAppId, contains('poi:selected'));
      expect(plan.selectedFeatures.single.selected, isTrue);
    });

    test('A -> B selection reuses base and drops stale selection lookup', () {
      final visible = _poi(id: 'visible', name: 'Visible');
      final selectedA = _poi(id: 'selected-a', name: 'Selected A');
      final selectedB = _poi(id: 'selected-b', name: 'Selected B');
      final first = buildTravelMapCityEngineV2AnnotationPlan(
        pois: <PoiDisplay>[visible],
        selectedPoi: selectedA,
        zoom: 14,
      );

      final second = updateTravelMapNativeSelectionChannel(
        currentPlan: first,
        selectedPoi: selectedB,
      );

      expect(
        identical(second.referenceFeatures, first.referenceFeatures),
        isTrue,
      );
      expect(identical(second.userFeatures, first.userFeatures), isTrue);
      expect(second.selectedFeatures, hasLength(1));
      expect(second.selectedFeatures.single.domainId, 'selected-b');
      expect(second.poiByAppId, isNot(contains('poi:selected-a')));
      expect(second.poiByAppId, contains('poi:selected-b'));
    });

    test(
      'reference-backed personal status is one promoted reference entity',
      () {
        final visited = _poi(id: 'visited', name: 'Visited', status: 'visited');
        final plan = buildTravelMapCityEngineV2AnnotationPlan(
          pois: <PoiDisplay>[visited],
          selectedPoi: null,
          zoom: 14,
        );

        final reference = plan.referenceFeatures.singleWhere(
          (feature) => feature.domainId == 'visited',
        );
        expect(plan.userFeatures, isEmpty);
        expect(reference.status, 'visited');
        expect(reference.selected, isFalse);
        expect(reference.userCreated, isFalse);
        expect(reference.labelMode, AppMapFeatureLabelMode.normal);
        expect(reference.disclosureClass, 'discovery');
        expect(reference.semanticIconImage, endsWith('-visited'));
      },
    );

    test(
      'visited rank 120 is promoted once without becoming editorial hero',
      () {
        final visited = _poi(
          id: 'visited-low',
          name: 'Visited discovery',
          status: 'visited',
          editorialRank: 120,
        );
        final normal = _poi(
          id: 'normal-low',
          name: 'Normal discovery',
          editorialRank: 120,
        );
        final plan = buildTravelMapCityEngineV2AnnotationPlan(
          pois: <PoiDisplay>[visited, normal],
          selectedPoi: null,
          zoom: 14.5,
        );
        final visitedFeature = plan.referenceFeatures.singleWhere(
          (feature) => feature.domainId == visited.id,
        );
        final normalFeature = plan.referenceFeatures.singleWhere(
          (feature) => feature.domainId == normal.id,
        );
        expect(visitedFeature.editorialRank, 120);
        expect(visitedFeature.disclosureClass, 'discovery');
        expect(visitedFeature.priority, greaterThan(normalFeature.priority));
        expect(visitedFeature.collisionRank, -visitedFeature.priority);
        expect(plan.userFeatures, isEmpty);
      },
    );

    test('selected map pin owns only semantic glyph and halo state', () {
      final selected = _poi(id: 'memory', name: 'Personal memory');
      final plan = buildTravelMapCityEngineV2AnnotationPlan(
        pois: <PoiDisplay>[_poi(id: 'visible', name: 'Visible')],
        selectedPoi: selected,
        zoom: 14,
      );

      expect(
        plan.selectedFeatures.single.semanticIconImage,
        startsWith('city-memorymap-poi-icon-'),
      );
      expect(
        plan.referenceFeatures.every(
          (feature) =>
              feature.semanticIconImage?.startsWith(
                'city-memorymap-poi-icon-',
              ) ??
              false,
        ),
        isTrue,
      );
      expect(_travelMapRuntimeSource(), isNot(contains('PhotoMarker')));
      expect(
        _travelMapRuntimeSource(),
        isNot(contains('selectedMarkerImageId')),
      );
    });

    test('city keeps every local VNext POI while staging labels by rank', () {
      final persisted = <PoiDisplay>[
        for (var index = 0; index < 48; index++)
          _poi(
            id: 'db-$index',
            name: 'Database POI $index',
            lat: 41 + index / 10000,
            lon: 29 + index / 10000,
          ),
      ];

      final plan = buildTravelMapCityEngineV2AnnotationPlan(
        pois: persisted,
        selectedPoi: null,
        zoom: 12,
      );
      final labelled = plan.features
          .where(
            (feature) =>
                feature.labelMode == AppMapFeatureLabelMode.normal ||
                feature.labelMode == AppMapFeatureLabelMode.selected,
          )
          .toList(growable: false);

      expect(plan.clusterByAppId, isEmpty);
      expect(
        plan.features.any(
          (feature) =>
              feature.kind == AppMapFeatureKind.cluster ||
              feature.labelMode == AppMapFeatureLabelMode.count,
        ),
        isFalse,
      );
      expect(plan.referenceFeatures, hasLength(48));
      expect(labelled, hasLength(48));
      expect(
        labelled.every((feature) => feature.kind == AppMapFeatureKind.poi),
        isTrue,
      );
    });

    test(
      'dense overview keeps POI identities for native source clustering',
      () {
        final persisted = <PoiDisplay>[
          for (var index = 0; index < 48; index++)
            _poi(
              id: 'db-$index',
              name: 'Database POI $index',
              lat: 41 + index / 100000,
              lon: 29 + index / 100000,
            ),
        ];

        final plan = buildTravelMapCityEngineV2AnnotationPlan(
          pois: persisted,
          selectedPoi: null,
          zoom: 10.5,
        );

        expect(plan.clusterByAppId, isEmpty);
        expect(plan.referenceFeatures, hasLength(48));
        expect(
          plan.features.any(
            (feature) => feature.kind == AppMapFeatureKind.cluster,
          ),
          isFalse,
        );
        expect(
          plan.referenceFeatures.every(
            (feature) => feature.kind == AppMapFeatureKind.poi,
          ),
          isTrue,
        );
      },
    );

    test('zoom changes do not change stable reference payload semantics', () {
      final persisted = <PoiDisplay>[
        for (var index = 0; index < 48; index++)
          _poi(id: 'stable-$index', name: 'Stable $index'),
      ];
      final overview = buildTravelMapCityEngineV2AnnotationPlan(
        pois: persisted,
        selectedPoi: null,
        zoom: 10.5,
      );
      final detail = buildTravelMapCityEngineV2AnnotationPlan(
        pois: persisted,
        selectedPoi: null,
        zoom: 17,
      );
      String semantic(AppMapFeature feature) => <Object?>[
        feature.appId,
        feature.priority,
        feature.collisionRank,
        feature.disclosureClass,
        feature.labelMode,
        feature.minZoom,
        feature.iconMinZoom,
        feature.iconOrder,
      ].join('|');
      expect(
        overview.referenceFeatures.map(semantic),
        detail.referenceFeatures.map(semantic),
      );
    });

    test(
      'category intent promotes matching reference POIs without removing rows',
      () {
        final pois = <PoiDisplay>[
          for (var index = 0; index < 60; index++)
            _poi(
              id: 'intent-$index',
              name: 'Intent $index',
              type: index == 59 ? 'museum' : 'park',
            ),
        ];
        final normal = buildTravelMapCityEngineV2AnnotationPlan(
          pois: pois,
          selectedPoi: null,
          zoom: 12,
        );
        final filtered = buildTravelMapCityEngineV2AnnotationPlan(
          pois: pois,
          selectedPoi: null,
          zoom: 12,
          selectedCategory: 'museum',
        );
        final normalMuseum = normal.referenceFeatures.singleWhere(
          (feature) => feature.domainId == 'intent-59',
        );
        final filteredMuseum = filtered.referenceFeatures.singleWhere(
          (feature) => feature.domainId == 'intent-59',
        );

        expect(
          filtered.referenceFeatures,
          hasLength(normal.referenceFeatures.length),
        );
        expect(filteredMuseum.filterMatch, isTrue);
        expect(filteredMuseum.filterActive, isTrue);
        expect(normalMuseum.iconMinZoom, 24);
        expect(
          filteredMuseum.iconMinZoom,
          8.8,
          reason: 'Filtered-out neighbors must not reserve discovery space.',
        );
        expect(
          filtered.referenceFeatures
              .where((feature) => feature.domainId != 'intent-59')
              .every((feature) => feature.filterActive && !feature.filterMatch),
          isTrue,
        );
        expect(filteredMuseum.disclosureClass, 'hero');
        expect(filteredMuseum.priority, greaterThan(normalMuseum.priority));
      },
    );

    test('user-created POI keeps an independent user channel', () {
      final plan = buildTravelMapCityEngineV2AnnotationPlan(
        pois: <PoiDisplay>[
          _poi(id: 'reference', name: 'Reference'),
          _poi(id: 'mine', name: 'Mine', isUserCreated: true),
        ],
        selectedPoi: null,
        zoom: 10,
      );
      expect(plan.referenceFeatures.map((feature) => feature.domainId), [
        'reference',
      ]);
      expect(plan.userFeatures.map((feature) => feature.domainId), ['mine']);
      expect(
        plan.userFeatures.single.semanticIconImage,
        endsWith('-userCreated'),
      );
    });

    test('native minimal plan caps by deterministic priority', () {
      final pois = <PoiDisplay>[
        _poi(id: 'low', name: 'Low'),
        _poi(id: 'visited', name: 'Visited', status: 'visited'),
        _poi(id: 'planned', name: 'Planned', status: 'planned'),
      ];

      final plan = buildTravelMapMinimalNativeAnnotationPlan(
        pois: pois,
        selectedPoi: null,
        enableLabels: false,
        zoom: 11,
        limit: 2,
      );

      expect(plan.features, hasLength(2));
      expect(
        plan.features.map((feature) => feature.domainId),
        containsAll(<String>['visited', 'planned']),
      );
    });

    test(
      'native minimal label policy shows discovery labels at semantic zoom',
      () {
        final pois = <PoiDisplay>[
          for (var index = 0; index < 10; index++)
            _poi(id: 'poi-$index', name: 'POI $index'),
        ];

        final plan = buildTravelMapMinimalNativeAnnotationPlan(
          pois: pois,
          selectedPoi: null,
          enableLabels: true,
          zoom: 14.0,
        );

        expect(travelPlaceNativePoiLabelsVisibleFromZoom, 9.5);
        expect(travelMapNativeLabelBudgetForZoom(14.0), 170);
        expect(
          plan.features
              .where(
                (feature) => feature.labelMode == AppMapFeatureLabelMode.normal,
              )
              .length,
          10,
        );
      },
    );

    test('selected valid POI label is outside normal cap', () {
      final selected = _poi(id: 'selected', name: 'Selected');
      final pois = <PoiDisplay>[
        selected,
        for (var index = 0; index < 10; index++)
          _poi(id: 'poi-$index', name: 'POI $index'),
      ];

      final plan = buildTravelMapMinimalNativeAnnotationPlan(
        pois: pois,
        selectedPoi: selected,
        enableLabels: true,
        zoom: 12.2,
      );
      final selectedFeature = plan.features.singleWhere(
        (feature) => feature.domainId == 'selected',
      );

      expect(selectedFeature.selected, isTrue);
      expect(selectedFeature.labelMode, AppMapFeatureLabelMode.selected);
      final normalLabelCount = plan.features
          .where(
            (feature) => feature.labelMode == AppMapFeatureLabelMode.normal,
          )
          .length;
      expect(normalLabelCount, 10);
    });

    test('selected invalid title keeps halo state but gets no fake label', () {
      for (final title in <String>['', '   ', 'null']) {
        final selected = _poi(id: 'selected-$title', name: title);

        final plan = buildTravelMapMinimalNativeAnnotationPlan(
          pois: <PoiDisplay>[selected],
          selectedPoi: selected,
          enableLabels: true,
          zoom: 16,
        );
        final selectedFeature = plan.features.single;

        expect(selectedFeature.selected, isTrue);
        expect(selectedFeature.title, isEmpty);
        expect(selectedFeature.labelMode, AppMapFeatureLabelMode.none);
      }
    });

    test('hot log helper builds diagnostics only when throttle allows', () {
      var now = DateTime(2026, 1, 1, 12);
      final throttle = MapLogThrottle(now: () => now);
      final emitted = <String>[];
      var buildCount = 0;
      var suppressedCount = 0;

      bool emit() {
        return travelMapEmitThrottledHotLog(
          throttle: throttle,
          key: 'plan',
          emit: emitted.add,
          onSuppressed: () => suppressedCount++,
          buildMessage: (suppressed) {
            buildCount++;
            return 'built suppressed=$suppressed';
          },
        );
      }

      expect(emit(), isTrue);
      expect(emit(), isFalse);
      expect(buildCount, 1);
      expect(suppressedCount, 1);

      now = now.add(const Duration(seconds: 10));

      expect(emit(), isTrue);
      expect(buildCount, 2);
      expect(emitted.last, 'built suppressed=1');
    });

    test('label policy visible diagnostic reports semantic zoom counts', () {
      final emitted = <String>[];
      final pois = <PoiDisplay>[
        for (var index = 0; index < 5; index++)
          _poi(id: 'poi-$index', name: 'POI $index'),
      ];

      buildTravelMapMinimalNativeAnnotationPlan(
        pois: pois,
        selectedPoi: null,
        enableLabels: true,
        zoom: 14.0,
        logLabelPolicyVisibleMessage: (buildMessage) {
          emitted.add(buildMessage(0));
        },
      );

      expect(emitted, hasLength(1));
      expect(
        emitted.single,
        'TravelPlaceLabelPolicy visible zoom=14.00 budget=170 sourceCap=170 '
        'valid=5 normal=5 selectedId=no selectedHasValidTitle=no '
        'selectedLabel=no sample=POI 0 | POI 1 | POI 2.',
      );
    });

    test('native plan input hashes are ordered and status sensitive', () {
      final pois = <PoiDisplay>[
        _poi(id: 'a', name: 'A', status: 'visited'),
        _poi(id: 'b', name: 'B', status: 'planned'),
      ];

      final baseSurfaceHash = travelMapNativePlanPoiSurfaceHash(
        pois,
        selectedPoiId: 'a',
        labelEnabled: true,
        sourceCap: travelPlaceNativePoiSourceCap,
      );
      final reorderedSurfaceHash = travelMapNativePlanPoiSurfaceHash(
        pois.reversed,
        selectedPoiId: 'a',
        labelEnabled: true,
        sourceCap: travelPlaceNativePoiSourceCap,
      );
      final statusHash = travelMapNativePlanStatusHash(pois);
      final changedStatusHash = travelMapNativePlanStatusHash(<PoiDisplay>[
        _poi(id: 'a', name: 'A', status: 'wishlist'),
        _poi(id: 'b', name: 'B', status: 'planned'),
      ]);

      expect(baseSurfaceHash, isNot(reorderedSurfaceHash));
      expect(statusHash, isNot(changedStatusHash));
    });

    test('editorial changes invalidate the cached spatial hierarchy', () {
      String hash(int rank) => travelMapNativePlanPoiSurfaceHash(
        [_poi(id: 'ranked', name: 'Ranked', editorialRank: rank)],
        selectedPoiId: null,
        labelEnabled: true,
        sourceCap: travelPlaceNativePoiSourceCap,
      );
      expect(hash(1), isNot(hash(100)));
    });

    test('zoom changes keep stable native label candidate fingerprint', () {
      final pois = <PoiDisplay>[
        for (var index = 0; index < 170; index++)
          _poi(id: 'poi-$index', name: 'POI $index'),
      ];

      for (final crossing in <(double, double)>[
        (12.2, 12.8),
        (14.1, 14.6),
        (16.1, 16.3),
        (17.1, 17.3),
      ]) {
        final before = travelMapNativeLabelAdmissionFingerprint(
          pois,
          selectedPoiId: null,
          zoom: crossing.$1,
          labelEnabled: true,
          sourceCap: travelPlaceNativePoiSourceCap,
        );
        final after = travelMapNativeLabelAdmissionFingerprint(
          pois,
          selectedPoiId: null,
          zoom: crossing.$2,
          labelEnabled: true,
          sourceCap: travelPlaceNativePoiSourceCap,
        );

        expect(before, after);
      }
    });

    test(
      'unchanged label candidate set keeps the admission signature stable',
      () {
        final pois = <PoiDisplay>[
          for (var index = 0; index < 170; index++)
            _poi(id: 'poi-$index', name: 'POI $index'),
        ];
        String fingerprint(double zoom) =>
            travelMapNativeLabelAdmissionFingerprint(
              pois,
              selectedPoiId: null,
              zoom: zoom,
              labelEnabled: true,
              sourceCap: travelPlaceNativePoiSourceCap,
            );

        expect(fingerprint(12.20), fingerprint(12.21));
      },
    );

    test(
      'City Engine V2 visible diagnostic uses a stable tier throttle key',
      () {
        final source = _travelMapRuntimeSource();

        expect(source, contains("'travel-place-city-engine-v2-visible'"));
        expect(
          source,
          contains(
            "'style=\$mapMapStyleGeneration|tier=\$mapCurrentZoomTier|'",
          ),
        );
        expect(source, contains('mode=nativeSemanticScene'));
      },
    );
  });

  group('Phase A building cancellation guards', () {
    test(
      'TravelPlace runtime uses the semantic native scene and no Flutter marker overlay',
      () {
        final source = _travelMapRuntimeSource();
        final nativeSource = File(
          'lib/core/map_engine/native_annotations/native_annotation_layer_service.dart',
        ).readAsStringSync();

        expect(
          source,
          contains('TravelPlaceMapRendererMode.nativeSemanticScene'),
        );
        expect(source, contains('service.updateCityChannels('));
        expect(source, contains('buildTravelMapCityEngineV2AnnotationPlan'));
        expect(nativeSource, contains('memorymap-country-reference-source'));
        expect(nativeSource, contains('memorymap-poi-hitbox'));
        expect(nativeSource, contains('memorymap-poi-circle'));
        expect(source, isNot(contains('MapMarkerOverlay')));
      },
    );

    test('TravelPlace runtime has no building matching/coloring path', () {
      final source = _travelMapRuntimeSource();

      for (final forbidden in <String>[
        'SemanticBuilding',
        'SemanticBuildingEngine',
        'semantic_building_matches',
        '_schedulePoiBuildingColors',
        'updateSemanticPoiBuildingVectorFilters',
        'SEMANTIC_BUILDING',
        'memorymap-poi-building-source',
        'owned-footprint',
        'memorymap-building-',
        'buildTravelMapRenderedBuildingResolverPois',
        '_resolveRenderedPoiBuildings',
        '_resolveRenderedPoiBuilding',
        'travelPlaceRenderedBuildingMatchMinZoom',
        'travelPlaceBuildingStatusOverlayMinZoom',
      ]) {
        expect(source, isNot(contains(forbidden)), reason: forbidden);
      }
    });

    test('Phase B map engine gates are wired into TravelPlace runtime', () {
      final source = _travelMapRuntimeSource();

      expect(source, contains('MapEnginePolicy.travelPlace()'));
      expect(source, contains('MapEngineUpdateGate'));
      expect(source, contains('evaluatePoiSource'));
      expect(source, contains('markPoiSourceApplied'));
      expect(source, contains('evaluateSelected'));
      expect(source, contains('markSelectedApplied'));
      expect(source, contains('evaluateStatus'));
      expect(source, contains('markStatusApplied'));
      expect(source, contains('MapCameraActivityGate'));
      expect(source, contains('onCameraMove()'));
      expect(source, contains('onCameraIdle('));
      expect(source, contains('recordPoiSourceUpdateRequested'));
      expect(source, contains('recordPoiSourceUpdateDeferred'));
      expect(source, contains('recordNativePlanComputed'));
      expect(source, contains('recordNativePlanSkipped'));
      expect(source, contains('recordHotLogSuppressed'));
      expect(source, isNot(contains('_lastNativeAnnotationKey')));
    });

    test('Phase B.1 native plan skip is before expensive plan build', () {
      final source = File(
        'lib/features/travel_place/presentation/map/'
        'travel_place_map_surface_runtime.dart',
      ).readAsStringSync();

      final signatureIndex = source.indexOf(
        'final nativePlanSignature = mapNativePlanInputSignature',
      );
      final skipIndex = source.indexOf(
        'if (mapShouldSkipNativePlan(nativePlanSignature))',
      );
      final buildIndex = source.indexOf(
        'buildTravelMapCityEngineV2AnnotationPlan',
      );

      expect(signatureIndex, isNonNegative);
      expect(skipIndex, isNonNegative);
      expect(buildIndex, isNonNegative);
      expect(signatureIndex, lessThan(skipIndex));
      expect(skipIndex, lessThan(buildIndex));
      expect(source, contains('mapLastNativePlanSignature'));
      expect(source, contains('mapLastNativePlanRuntimeGeneration'));
      expect(source, contains('forceImmediate: selectedChanged'));
    });

    test('Phase B.1 hot log state keys avoid noisy reset inputs', () {
      final source = _travelMapRuntimeSource();

      expect(source, contains('mapLogHotThrottled'));
      expect(source, isNot(contains('stateKey: DateTime.now')));
      expect(source, isNot(contains('stateKey: mapCurrentCenter')));
      expect(source, isNot(contains('stateKey: mapCurrentZoom.toString')));
    });

    test(
      'allowed queryRenderedFeatures calls are scoped to native POI tap layers',
      () {
        final source = _travelMapRuntimeSource();
        final lines = source.split('\n');
        final queryWindows = <String>[];
        for (var i = 0; i < lines.length; i++) {
          if (lines[i].contains('queryRenderedFeatures(') ||
              lines[i].contains('queryRenderedFeaturesInRect(')) {
            final start = math.max(0, i - 3);
            final end = math.min(lines.length, i + 12);
            queryWindows.add(lines.sublist(start, end).join('\n'));
          }
        }

        final nativeTapQueries = queryWindows
            .where(
              (window) =>
                  window.contains('NativeAnnotationLayerIds.tapLayerIds'),
            )
            .toList(growable: false);
        expect(nativeTapQueries, hasLength(2));
        for (final window in nativeTapQueries) {
          expect(window, contains('NativeAnnotationLayerIds.tapLayerIds'));
          expect(window.toLowerCase(), isNot(contains('building')));
        }
        expect(queryWindows, hasLength(2));
        expect(source, isNot(contains('rendered-building')));
        expect(source, isNot(contains('provider building query')));
      },
    );
  });
}

PoiDisplay _poi({
  required String id,
  required String name,
  double lat = 41.0,
  double lon = 29.0,
  String type = 'museum',
  String status = 'default',
  bool isUserCreated = false,
  int editorialRank = 9999,
}) {
  final poi = Poi(
    id: id,
    travelPlaceId: 'istanbul',
    name: name,
    source: isUserCreated ? 'user' : 'geo_vnext',
    hydrationState: 'hydrated',
    type: type,
    status: status,
    lat: lat,
    lon: lon,
    isPredefined: !isUserCreated,
    isUserCreated: isUserCreated,
  );
  return PoiDisplay.fromPoi(
    poi: poi,
    displayName: name,
    nameSource: PoiDisplayNameSource.canonical,
    editorialRank: editorialRank,
  );
}
