import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;
import 'package:travel_archive/core/map_engine/native_annotations/app_map_feature.dart';
import 'package:travel_archive/core/map_engine/native_annotations/app_map_feature_geojson_builder.dart';
import 'package:travel_archive/core/map_engine/native_annotations/native_annotation_layer_service.dart';
import 'package:travel_archive/core/map_engine/performance/map_log_throttle.dart';
import 'package:travel_archive/core/map_engine/poi_visuals/semantic_poi_visual_scale.dart';
import 'package:travel_archive/core/map_engine/style/city_disclosure_scale.dart';

void main() {
  group('AppMapFeatureGeoJsonBuilder', () {
    test('builds valid FeatureCollection with semantic POI properties', () {
      final collection = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
        _feature('poi:1', domainId: '1', title: 'Museum', lat: 41.1, lon: 29.2),
      ]);

      expect(collection['type'], 'FeatureCollection');
      final features = collection['features'] as List;
      expect(features, hasLength(1));

      final feature = features.single as Map<String, dynamic>;
      expect(feature['id'], 'poi:1');
      expect(feature['geometry'], {
        'type': 'Point',
        'coordinates': [29.2, 41.1],
      });
      expect(feature['properties'], {
        'appId': 'poi:1',
        'domainId': '1',
        'title': 'Museum',
        'kind': AppMapFeatureKind.poi,
        'status': 'visited',
        'selected': false,
        'userCreated': false,
        'category': 'museum',
        'categoryFamily': 'neutral',
        'glyph': 'star',
        'markerStyle': 'dot',
        'disclosureClass': 'discovery',
        'overviewLabelEligible': false,
        'editorialRank': 9999,
        'filterMatch': false,
        'filterActive': false,
        'visualScale': 1.0,
        'priority': 10,
        'collisionRank': -10,
        'labelMode': AppMapFeatureLabelMode.label,
      });
    });

    test('limits semantic features in deterministic priority order', () {
      final collection = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
        for (var index = 0; index < 12; index++)
          _feature('poi:$index', domainId: '$index', priority: index),
      ], limit: 10);

      final features = collection['features'] as List;
      expect(features, hasLength(10));
      expect(features.map((feature) => (feature as Map)['id']), <String>[
        'poi:11',
        'poi:10',
        'poi:9',
        'poi:8',
        'poi:7',
        'poi:6',
        'poi:5',
        'poi:4',
        'poi:3',
        'poi:2',
      ]);
    });

    test('extracts native POI identity from rendered payload variants', () {
      AppMapRenderedFeatureIdentity? identity(Object payload) {
        return AppMapFeatureGeoJsonBuilder.renderedPoiFeatureIdentityFromFeature(
          payload,
        );
      }

      expect(identity({'appId': 'poi:top-level'})?.domainId, 'top-level');
      expect(
        identity({
          'properties': {'app_id': 'poi:snake'},
        })?.domainId,
        'snake',
      );
      expect(identity({'id': 'poi:feature-id'})?.domainId, 'feature-id');
      expect(
        identity({
          'properties': {
            'domainId': 'fallback-domain',
            'kind': AppMapFeatureKind.poi,
          },
        })?.domainId,
        'fallback-domain',
      );
      expect(identity({'appId': 'temp:123'}), isNull);
      expect(identity({'appId': 'cluster:1'}), isNull);
    });
  });

  group('NativeAnnotationLayerService', () {
    test('City reference source uses the single native cluster contract', () {
      final geojson = <String, dynamic>{
        'type': 'FeatureCollection',
        'features': <dynamic>[],
      };
      final properties = nativeAnnotationCityReferenceSourceProperties(geojson);

      expect(properties.data, same(geojson));
      expect(properties.cluster, isTrue);
      expect(properties.clusterRadius, CityDisclosureScale.clusterRadius);
      expect(properties.clusterMaxZoom, CityDisclosureScale.clusterMaxZoom);
      expect(properties.filter.toString(), contains('filterActive'));
      expect(properties.filter.toString(), contains('filterMatch'));
      expect(properties.clusterMaxZoom, properties.clusterMaxZoom?.truncate());
      expect(
        CityDisclosureScale.initialCityMinZoom,
        greaterThan(CityDisclosureScale.cityPresentationMinZoom),
      );
      expect(properties.promoteId, 'appId');
    });

    test('exposes only POI source/layer ids', () {
      expect(
        NativeAnnotationLayerIds.sourceId,
        'memorymap-country-reference-source',
      );
      expect(
        NativeAnnotationLayerIds.debugAllPointsLayerId,
        'memorymap-debug-all-points',
      );
      expect(NativeAnnotationLayerIds.poiHitboxLayerId, 'memorymap-poi-hitbox');
      expect(NativeAnnotationLayerIds.poiCircleLayerId, 'memorymap-poi-circle');
      expect(
        NativeAnnotationLayerIds.selectedHaloLayerId,
        'memorymap-selected-halo',
      );
      expect(
        NativeAnnotationLayerIds.countryPoiLabelLayerId,
        'memorymap-country-poi-label',
      );
      expect(
        NativeAnnotationLayerIds.minimalPoiDotTapLayerIds,
        contains('memorymap-poi-hitbox'),
      );

      final ids = <String>[
        NativeAnnotationLayerIds.sourceId,
        ...NativeAnnotationLayerIds.tapLayerIds,
        ...NativeAnnotationLayerIds.visibilityProbeLayerIds,
        ...NativeAnnotationLayerIds.minimalPoiDotTapLayerIds,
      ];
      expect(ids.where((id) => id.contains('memorymap-building')), isEmpty);
      expect(ids.where((id) => id.contains('poi-building')), isEmpty);
    });

    test('native POI filters match expected feature kinds', () {
      final poi = _feature('poi:1', domainId: '1');
      final selected = _feature(
        'poi:selected',
        domainId: 'selected',
        selected: true,
        labelMode: AppMapFeatureLabelMode.selected,
      );

      expect(
        NativeAnnotationFilterDebug.matches(nativeAnnotationPoiFilter, poi),
        isTrue,
      );
      expect(
        NativeAnnotationFilterDebug.matches(
          nativeAnnotationSelectedFilter,
          selected,
        ),
        isTrue,
      );
      final importantCountryLabel = _feature(
        'poi:country-label',
        domainId: 'country-label',
        labelMode: AppMapFeatureLabelMode.important,
      );
      expect(
        NativeAnnotationFilterDebug.matches(
          nativeAnnotationCountryPoiLabelFilter,
          importantCountryLabel,
        ),
        isTrue,
      );
      expect(
        NativeAnnotationFilterDebug.matches(nativeAnnotationNoMatchFilter, poi),
        isFalse,
      );
    });

    test(
      'City reference, user and selection channels update independently',
      () async {
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
        );
        var currentScene = 3;
        final service = NativeAnnotationLayerService(
          layerController: controller,
          isGenerationCurrent: (owner, style, scene) =>
              owner == 1 && style == 2 && scene == currentScene,
        );
        final reference = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
          _feature('poi:reference', domainId: 'reference'),
        ]);
        final user = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
          _feature('poi:user', domainId: 'user'),
        ]);
        final selectedA = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
          _feature(
            'poi:selected-a',
            domainId: 'selected-a',
            selected: true,
            labelMode: AppMapFeatureLabelMode.selected,
          ),
        ]);
        final selectedB = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
          _feature(
            'poi:selected-b',
            domainId: 'selected-b',
            selected: true,
            labelMode: AppMapFeatureLabelMode.selected,
          ),
        ]);

        final first = await service.updateCityChannels(
          referenceFeatureCollection: reference,
          userFeatureCollection: user,
          selectedFeatureCollection: selectedA,
          ownerGeneration: 1,
          styleGeneration: 2,
          sceneGeneration: currentScene,
          referencePayloadHash: 'reference-v1',
          userPayloadHash: 'user-v1',
          selectedPayloadHash: 'selected-a',
        );
        expect(first.isHealthy, isTrue);
        expect(
          controller.sourcePayloads[NativeAnnotationLayerIds
              .cityReferenceSourceId],
          same(reference),
        );
        expect(
          controller.sourcePayloads[NativeAnnotationLayerIds.cityUserSourceId],
          same(user),
        );
        expect(
          controller.sourcePayloads[NativeAnnotationLayerIds
              .citySelectedSourceId],
          same(selectedA),
        );
        expect(
          controller.symbolLayers.indexOf(
            NativeAnnotationLayerIds.cityReferenceLabelLayerId,
          ),
          lessThan(
            controller.symbolLayers.indexOf(
              NativeAnnotationLayerIds.cityUserGlyphLayerId,
            ),
          ),
        );
        expect(
          controller.symbolLayers.indexOf(
            NativeAnnotationLayerIds.cityUserGlyphLayerId,
          ),
          lessThan(
            controller.symbolLayers.indexOf(
              NativeAnnotationLayerIds.citySelectedLabelLayerId,
            ),
          ),
        );

        final sourceUpdatesBeforeSelection = controller.setGeoJsonSourceCalls;
        final second = await service.updateCityChannels(
          referenceFeatureCollection: reference,
          userFeatureCollection: user,
          selectedFeatureCollection: selectedB,
          ownerGeneration: 1,
          styleGeneration: 2,
          sceneGeneration: currentScene,
          referencePayloadHash: 'reference-v1',
          userPayloadHash: 'user-v1',
          selectedPayloadHash: 'selected-b',
        );
        expect(second.isHealthy, isTrue);
        expect(
          controller.setGeoJsonSourceCalls - sourceUpdatesBeforeSelection,
          1,
          reason: 'A -> B selection must mutate only the tiny selected source',
        );
        expect(
          controller.sourcePayloads[NativeAnnotationLayerIds
              .cityReferenceSourceId],
          same(reference),
        );
        expect(
          controller.sourcePayloads[NativeAnnotationLayerIds.cityUserSourceId],
          same(user),
        );
        expect(
          controller.sourcePayloads[NativeAnnotationLayerIds
              .citySelectedSourceId],
          same(selectedB),
        );

        final sourceUpdatesBeforeStaleReplay = controller.setGeoJsonSourceCalls;
        currentScene = 4;
        final staleReplay = await service.reconcileDesiredState(
          ownerGeneration: 1,
          styleGeneration: 2,
          sceneGeneration: currentScene,
        );
        expect(staleReplay.isStale, isTrue);
        expect(
          controller.setGeoJsonSourceCalls,
          sourceUpdatesBeforeStaleReplay,
          reason:
              'A desired graph from an older semantic scene must not replay',
        );

        final country = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
          _feature('poi:country', domainId: 'country'),
        ]);
        final returned = await service.updateFeatures(
          country,
          ownerGeneration: 1,
          styleGeneration: 2,
          sceneGeneration: currentScene,
          payloadHash: 'country-v1',
          clearCityDynamicChannels: true,
        );
        expect(returned.isHealthy, isTrue);
        for (final sourceId in <String>[
          NativeAnnotationLayerIds.cityUserSourceId,
          NativeAnnotationLayerIds.citySelectedSourceId,
        ]) {
          final payload = controller.sourcePayloads[sourceId]!;
          expect(payload['features'], isEmpty);
        }
      },
    );

    test('City installs aggregates hidden until scene commit', () async {
      final controller = _FakeNativeAnnotationLayerController(
        layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
      );
      final service = NativeAnnotationLayerService(layerController: controller);
      final empty = AppMapFeatureGeoJsonBuilder.buildFeatureCollection(
        const <AppMapFeature>[],
      );

      final result = await service.updateCityChannels(
        referenceFeatureCollection: empty,
        userFeatureCollection: empty,
        selectedFeatureCollection: empty,
        ownerGeneration: 0,
        styleGeneration: 0,
        sceneGeneration: 0,
      );

      expect(result.isHealthy, isTrue);
      expect(
        controller
            .circleLayerProperties[NativeAnnotationLayerIds
                .cityReferenceClusterCircleLayerId]
            ?.visibility,
        'none',
      );
      expect(
        controller.circleLayerMinZoom[NativeAnnotationLayerIds
            .cityReferenceClusterCircleLayerId],
        CityDisclosureScale.overviewSignalMinZoom,
      );
      expect(
        controller
            .symbolLayerProperties[NativeAnnotationLayerIds
                .cityReferenceClusterCountLayerId]
            ?.visibility,
        'none',
      );
    });

    test('Country selection mutates only its sparse selected source', () async {
      final controller = _FakeNativeAnnotationLayerController(
        layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
      );
      final service = NativeAnnotationLayerService(layerController: controller);
      final reference = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
        _feature('country-node:a', domainId: 'a'),
        _feature('country-node:b', domainId: 'b'),
      ]);
      Map<String, dynamic> selected(String id) =>
          AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
            _feature(
              'country-node:$id',
              domainId: id,
              selected: true,
              labelMode: AppMapFeatureLabelMode.selected,
            ),
          ]);

      final first = await service.updateCountryChannels(
        referenceFeatureCollection: reference,
        selectedFeatureCollection: selected('a'),
        ownerGeneration: 0,
        styleGeneration: 0,
        sceneGeneration: 0,
        referencePayloadHash: 'country-reference-v1',
        selectedPayloadHash: 'country-selected-a',
      );
      expect(first.isHealthy, isTrue);
      expect(
        controller.sourcePayloads[NativeAnnotationLayerIds.sourceId],
        same(reference),
      );

      final writesBeforeSelection = controller.setGeoJsonSourceCalls;
      final second = await service.updateCountryChannels(
        referenceFeatureCollection: reference,
        selectedFeatureCollection: selected('b'),
        ownerGeneration: 0,
        styleGeneration: 0,
        sceneGeneration: 0,
        referencePayloadHash: 'country-reference-v1',
        selectedPayloadHash: 'country-selected-b',
      );
      expect(second.isHealthy, isTrue);
      expect(
        controller.setGeoJsonSourceCalls - writesBeforeSelection,
        1,
        reason: 'Country reference must remain stable during selection',
      );
      expect(
        controller.sourcePayloads[NativeAnnotationLayerIds.sourceId],
        same(reference),
      );
      expect(
        controller.sourcePayloads[NativeAnnotationLayerIds
            .countrySelectedSourceId]?['features'],
        hasLength(1),
      );

      // Simulate MapLibre discarding the complete native style graph.
      controller.sources.clear();
      controller.layerIds
        ..clear()
        ..add(NativeAnnotationLayerIds.primaryInsertionAnchor);
      controller.circleLayers.clear();
      controller.symbolLayers.clear();
      controller.sourcePayloads.clear();
      final replay = await service.reconcileDesiredState(
        ownerGeneration: 0,
        styleGeneration: 1,
        sceneGeneration: 0,
      );
      expect(replay.isHealthy, isTrue);
      expect(
        controller.sourcePayloads[NativeAnnotationLayerIds.sourceId],
        same(reference),
      );
      expect(
        controller.sourcePayloads[NativeAnnotationLayerIds
            .countrySelectedSourceId]?['features'],
        hasLength(1),
      );
      expect(
        controller.circleLayers.toSet().length,
        controller.circleLayers.length,
      );
      expect(
        controller.symbolLayers.toSet().length,
        controller.symbolLayers.length,
      );
    });

    test(
      'City places continuous icons before subordinate names at every zoom',
      () async {
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
        );
        final service = NativeAnnotationLayerService(
          layerController: controller,
        );
        final payload = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
          _feature('poi:paired', domainId: 'paired'),
        ]);
        final result = await service.updateCityChannels(
          referenceFeatureCollection: payload,
          userFeatureCollection: payload,
          selectedFeatureCollection: payload,
          ownerGeneration: 0,
          styleGeneration: 0,
          sceneGeneration: 0,
        );
        expect(result.isHealthy, isTrue);
        for (final layerId in [
          NativeAnnotationLayerIds.cityReferenceGlyphLayerId,
          NativeAnnotationLayerIds.cityUserGlyphLayerId,
        ]) {
          final symbol = controller.symbolLayerProperties[layerId]!;
          expect(symbol.iconImage.toString(), contains('semanticIconImage'));
          expect(symbol.iconImage.toString(), contains('iconMinZoom'));
          _expectAndroidCameraExpressionShape(symbol.iconImage);
          expect(symbol.iconAllowOverlap, isFalse);
          expect(symbol.iconIgnorePlacement, isFalse);
          expect(symbol.iconOptional, isFalse);
          expect(symbol.iconPadding, [
            'interpolate',
            ['linear'],
            ['zoom'],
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
          ]);
          expect(symbol.textOptional, isTrue);
          expect(symbol.textAllowOverlap, isFalse);
          expect(symbol.symbolSortKey, [
            'coalesce',
            ['get', 'iconOrder'],
            ['get', 'collisionRank'],
          ]);
          expect(
            symbol.textVariableAnchor,
            nativeAnnotationPoiLabelAnchorCandidates,
          );
          expect(symbol.textField, isNull);
          expect(controller.symbolLayerAnchors[layerId], isNull);
          final labelId =
              layerId == NativeAnnotationLayerIds.cityReferenceGlyphLayerId
              ? NativeAnnotationLayerIds.cityReferenceLabelLayerId
              : NativeAnnotationLayerIds.cityUserLabelLayerId;
          final label = controller.symbolLayerProperties[labelId]!;
          expect(label.iconImage, isNull);
          expect(label.textField.toString(), contains('minZoom'));
          expect(label.textAllowOverlap, isFalse);
          expect(label.textIgnorePlacement, isFalse);
          expect(controller.symbolLayerAnchors[labelId], isNotNull);
          expect(
            controller.symbolLayerMinZoom[layerId],
            CityDisclosureScale.overviewSignalMinZoom,
          );
          expect(
            controller.symbolLayerMaxZoom[layerId],
            isNull,
            reason: 'immersive mode must not add overlapping duplicate glyphs',
          );
          _expectAndroidCameraExpressionShape(symbol.iconSize);
          _expectAndroidCameraExpressionShape(label.textField);
        }
        for (final removed in [
          NativeAnnotationLayerIds.cityReferenceHeroMicrodotLayerId,
          NativeAnnotationLayerIds.cityReferenceCuratedMicrodotLayerId,
          NativeAnnotationLayerIds.cityReferenceDiscoveryMicrodotLayerId,
          NativeAnnotationLayerIds.cityReferenceImmersiveGlyphLayerId,
          NativeAnnotationLayerIds.cityReferenceHeroLabelLayerId,
          NativeAnnotationLayerIds.cityReferenceCuratedLabelLayerId,
        ]) {
          expect(controller.symbolLayerProperties, isNot(contains(removed)));
        }
        expect(
          controller.circleLayerProperties,
          isNot(
            contains(
              NativeAnnotationLayerIds.cityReferenceContinuityDotLayerId,
            ),
          ),
        );
        expect(
          controller.circleLayerProperties,
          isNot(
            contains(NativeAnnotationLayerIds.cityUserContinuityDotLayerId),
          ),
        );
        final count =
            controller.symbolLayerProperties[NativeAnnotationLayerIds
                .cityReferenceClusterCountLayerId]!;
        expect(count.visibility, 'none');
        expect(count.textField.toString(), contains('point_count_abbreviated'));
        expect(
          controller.symbolLayerMaxZoom[NativeAnnotationLayerIds
              .cityReferenceClusterCountLayerId],
          CityDisclosureScale.cityPresentationMinZoom,
        );
        final selected =
            controller.symbolLayerProperties[NativeAnnotationLayerIds
                .citySelectedGlyphLayerId]!;
        expect(selected.iconAllowOverlap, isTrue);
        expect(
          controller
              .symbolLayerProperties[NativeAnnotationLayerIds
                  .citySelectedLabelLayerId]!
              .textIgnorePlacement,
          isFalse,
          reason: 'Optional neighbors must leave room for selection.',
        );
        expect(
          controller.symbolLayerAnchors[NativeAnnotationLayerIds
              .citySelectedGlyphLayerId],
          isNull,
        );
        expect(
          controller.symbolLayerAnchors[NativeAnnotationLayerIds
              .citySelectedLabelLayerId],
          isNull,
        );
      },
    );

    test(
      'Country uses equal collision-aware markers and rendered tap layers',
      () async {
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
        );
        final service = NativeAnnotationLayerService(
          layerController: controller,
        );
        final reference = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
          AppMapFeature(
            appId: 'country-node:a',
            domainId: 'a',
            title: 'A',
            kind: AppMapFeatureKind.poi,
            status: 'default',
            selected: false,
            markerStyle: 'country-destination',
            disclosureClass: 'primary',
            overviewLabelEligible: true,
            priority: 100,
            labelMode: AppMapFeatureLabelMode.important,
            lat: 40,
            lon: 30,
          ),
        ]);
        final result = await service.updateCountryChannels(
          referenceFeatureCollection: reference,
          selectedFeatureCollection:
              AppMapFeatureGeoJsonBuilder.buildFeatureCollection(
                const <AppMapFeature>[],
              ),
          ownerGeneration: 0,
          styleGeneration: 0,
          sceneGeneration: 0,
        );
        expect(result.isHealthy, isTrue);

        for (final layerId in <String>[
          NativeAnnotationLayerIds.countryDestinationOverviewMarkerLayerId,
          NativeAnnotationLayerIds.countryDestinationRegionalMarkerLayerId,
          NativeAnnotationLayerIds.countryDestinationCityMarkerLayerId,
        ]) {
          final marker = controller.symbolLayerProperties[layerId]!;
          expect(marker.iconImage, const <Object>['get', 'semanticLabelImage']);
          expect(
            marker.iconSize,
            SemanticPoiVisualScale.countryDestinationGlyph,
          );
          expect(marker.iconAnchor, 'left');
          expect(marker.iconOffset, const <double>[-24, 0]);
          expect(marker.iconAllowOverlap, isFalse);
          expect(marker.iconIgnorePlacement, isFalse);
          expect(marker.symbolSortKey, <Object>['get', 'collisionRank']);
        }
        final local =
            controller.symbolLayerProperties[NativeAnnotationLayerIds
                .countryDestinationLocalMarkerLayerId]!;
        expect(local.iconSize, SemanticPoiVisualScale.countryDestinationGlyph);
        expect(local.iconAllowOverlap, isFalse);
        expect(local.iconIgnorePlacement, isFalse);
        expect(local.symbolSortKey, <Object>['get', 'collisionRank']);
        final overviewDot =
            controller.symbolLayerProperties[NativeAnnotationLayerIds
                .countryDestinationOverviewDotLayerId]!;
        expect(overviewDot.iconImage, const <Object>[
          'get',
          'semanticIconImage',
        ]);
        expect(overviewDot.iconAnchor, 'center');
        expect(overviewDot.iconOffset, const <double>[0, 0]);
        final selectedGlyph =
            controller.symbolLayerProperties[NativeAnnotationLayerIds
                .countrySelectedGlyphLayerId]!;
        expect(selectedGlyph.iconImage, const <Object>[
          'get',
          'semanticLabelImage',
        ]);
        expect(selectedGlyph.iconSize, const <Object>[
          '*',
          SemanticPoiVisualScale.countryDestinationGlyph,
          <Object>['get', 'visualScale'],
        ]);
        expect(selectedGlyph.iconAnchor, 'left');
        expect(selectedGlyph.iconOffset, const <double>[-24, 0]);
        expect(
          controller
              .symbolLayerFilters[NativeAnnotationLayerIds
                  .countrySelectedGlyphLayerId]
              .toString(),
          contains('semanticLabelImage'),
        );
        expect(
          controller.symbolLayerProperties,
          isNot(contains(NativeAnnotationLayerIds.countrySelectedHaloLayerId)),
        );
        expect(
          NativeAnnotationLayerIds.countryTapLayerIds,
          isNot(contains(NativeAnnotationLayerIds.poiHitboxLayerId)),
        );
      },
    );

    test('updates POI GeoJSON source and minimal native dot layers', () async {
      final controller = _FakeNativeAnnotationLayerController(
        layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
      );
      final notes = <NativeAnnotationNote>[];
      final service = NativeAnnotationLayerService(
        layerController: controller,
        onNote: notes.add,
      );
      final featureCollection =
          AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
            _feature('poi:1', domainId: '1', selected: true),
          ]);

      final result = await service.updateFeatures(
        featureCollection,
        renderMode:
            NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
      );

      expect(result.isHealthy, isTrue);
      expect(controller.sources, contains(NativeAnnotationLayerIds.sourceId));
      expect(controller.lastSourcePayload, featureCollection);
      expect(
        controller.circleLayers,
        contains(NativeAnnotationLayerIds.poiCircleLayerId),
      );
      expect(
        controller.circleLayers,
        contains(NativeAnnotationLayerIds.poiHitboxLayerId),
      );
      expect(
        controller.circleLayers,
        contains(NativeAnnotationLayerIds.selectedHaloLayerId),
      );
      expect(
        controller.symbolLayers,
        contains(NativeAnnotationLayerIds.poiLabelLayerId),
      );
      expect(
        controller.symbolLayers,
        contains(NativeAnnotationLayerIds.selectedLabelLayerId),
      );
      expect(
        controller.symbolLayers.indexOf(
          NativeAnnotationLayerIds.poiLabelLayerId,
        ),
        lessThan(
          controller.symbolLayers.indexOf(
            NativeAnnotationLayerIds.selectedLabelLayerId,
          ),
        ),
      );
      expect(
        controller.symbolLayerAnchors[NativeAnnotationLayerIds.poiLabelLayerId],
        NativeAnnotationLayerIds.primaryInsertionAnchor,
      );
      expect(controller.fillExtrusionLayers, isEmpty);
      expect(
        notes.map((note) => note.code),
        contains(NativeAnnotationNoteCode.sourceAddSucceeded),
      );
    });

    test(
      'serializes concurrent updates before registering native layers',
      () async {
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
        );
        final service = NativeAnnotationLayerService(
          layerController: controller,
        );
        final featureCollection =
            AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
              _feature('poi:1', domainId: '1'),
            ]);

        final results = await Future.wait([
          service.updateFeatures(featureCollection),
          service.updateFeatures(featureCollection),
        ]);

        expect(results.every((result) => result.isHealthy), isTrue);
        expect(
          controller.circleLayers.toSet().length,
          controller.circleLayers.length,
          reason: 'each native circle layer must be registered once',
        );
        expect(
          controller.symbolLayers.toSet().length,
          controller.symbolLayers.length,
          reason: 'each native symbol layer must be registered once',
        );
      },
    );

    test(
      'annotation layer insertion anchor fallback is deterministic',
      () async {
        for (final variant in <({Set<String> ids, String? expected})>[
          (
            ids: <String>{
              NativeAnnotationLayerIds.primaryInsertionAnchor,
              NativeAnnotationLayerIds.fallbackInsertionAnchor,
              NativeAnnotationLayerIds.roadLabelInsertionAnchor,
            },
            expected: NativeAnnotationLayerIds.roadLabelInsertionAnchor,
          ),
          (
            ids: <String>{
              NativeAnnotationLayerIds.primaryInsertionAnchor,
              NativeAnnotationLayerIds.fallbackInsertionAnchor,
            },
            expected: NativeAnnotationLayerIds.fallbackInsertionAnchor,
          ),
          (
            ids: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
            expected: NativeAnnotationLayerIds.primaryInsertionAnchor,
          ),
          (ids: <String>{}, expected: null),
        ]) {
          final controller = _FakeNativeAnnotationLayerController(
            layerIds: variant.ids,
          );
          final service = NativeAnnotationLayerService(
            layerController: controller,
          );

          await service.updateFeatures(
            AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
              _feature('poi:1', domainId: '1', selected: true),
            ]),
            renderMode:
                NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          );

          expect(
            controller.symbolLayerAnchors[NativeAnnotationLayerIds
                .poiLabelLayerId],
            variant.expected,
          );
          expect(
            controller.symbolLayerAnchors[NativeAnnotationLayerIds
                .selectedLabelLayerId],
            variant.expected,
          );
        }
      },
    );

    test(
      'selected label is required and visually isolated from normal labels',
      () async {
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.roadLabelInsertionAnchor},
        );
        final service = NativeAnnotationLayerService(
          layerController: controller,
        );

        await service.updateFeatures(
          AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
            _feature(
              'poi:selected',
              domainId: 'selected',
              selected: true,
              labelMode: AppMapFeatureLabelMode.selected,
            ),
            _feature(
              'poi:normal',
              domainId: 'normal',
              labelMode: AppMapFeatureLabelMode.normal,
            ),
          ]),
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
        );

        final normal = controller
            .symbolLayerProperties[NativeAnnotationLayerIds.poiLabelLayerId]!;
        final selected =
            controller.symbolLayerProperties[NativeAnnotationLayerIds
                .selectedLabelLayerId]!;

        expect(selected.textFont, nativeAnnotationBoldFontStack);
        expect(selected.textSize, 13.0);
        expect(
          selected.textHaloWidth,
          greaterThan(normal.textHaloWidth as num),
        );
        expect(selected.textAllowOverlap, isTrue);
        expect(selected.textIgnorePlacement, isTrue);
        expect(selected.symbolAvoidEdges, isFalse);
        expect(normal.symbolAvoidEdges, isFalse);
        final country =
            controller.symbolLayerProperties[NativeAnnotationLayerIds
                .countryPoiLabelLayerId]!;
        expect(country.symbolSortKey, const <Object>['get', 'collisionRank']);
        expect(country.textField, isNull);
        expect(country.iconImage, const <Object>['get', 'semanticIconImage']);
        expect(
          controller.symbolLayerFilters[NativeAnnotationLayerIds
              .countryPoiLabelLayerId],
          const <Object>[
            '==',
            <Object>['get', 'category'],
            '__disabled_contextual_country_label__',
          ],
        );
        expect(
          controller
              .circleLayerProperties[NativeAnnotationLayerIds.poiCircleLayerId]
              ?.circleSortKey,
          const <Object>['get', 'priority'],
        );
      },
    );

    test(
      'same POI payload skips duplicate setGeoJson in same generation',
      () async {
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
        );
        final service = NativeAnnotationLayerService(
          layerController: controller,
        );
        final featureCollection =
            AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
              _feature('poi:1', domainId: '1', selected: true),
            ]);

        final first = await service.updateFeatures(
          featureCollection,
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-a',
        );
        final second = await service.updateFeatures(
          featureCollection,
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-a',
        );

        expect(first.sourceUpdated, isTrue);
        expect(second.isHealthy, isTrue);
        expect(second.sourceUpdateSkipped, isTrue);
        expect(controller.setGeoJsonSourceCalls, 0);
        expect(
          controller.circleLayers.where(
            (id) => id == NativeAnnotationLayerIds.poiCircleLayerId,
          ),
          hasLength(1),
        );
      },
    );

    test(
      'changed payload reuses verified layer configuration in same mode',
      () async {
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
        );
        final service = NativeAnnotationLayerService(
          layerController: controller,
        );
        final firstPayload = AppMapFeatureGeoJsonBuilder.buildFeatureCollection(
          [_feature('poi:1', domainId: '1')],
        );
        final secondPayload =
            AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
              _feature('poi:1', domainId: '1', selected: true),
            ]);

        await service.updateFeatures(
          firstPayload,
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-a',
        );
        final layerReadsAfterFirst = controller.getLayerIdsCalls;
        final second = await service.updateFeatures(
          secondPayload,
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-b',
        );

        expect(second.isHealthy, isTrue);
        expect(second.sourceUpdated, isTrue);
        expect(controller.setGeoJsonSourceCalls, 1);
        expect(controller.getLayerIdsCalls, layerReadsAfterFirst);
      },
    );

    test(
      'same payload repopulates source after style generation reset',
      () async {
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
        );
        final service = NativeAnnotationLayerService(
          layerController: controller,
        );
        final featureCollection =
            AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
              _feature('poi:1', domainId: '1', selected: true),
            ]);

        await service.updateFeatures(
          featureCollection,
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-a',
        );
        final second = await service.updateFeatures(
          featureCollection,
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 2,
          payloadHash: 'payload-a',
        );

        expect(second.sourceUpdated, isTrue);
        expect(second.sourceUpdateSkipped, isFalse);
        expect(controller.addGeoJsonSourceCalls, 2);
        expect(controller.setGeoJsonSourceCalls, 0);
      },
    );

    test(
      'success and noise notes are throttled when dependency is injected',
      () async {
        var now = DateTime(2026, 1, 1, 12);
        var suppressed = 0;
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
        );
        final notes = <NativeAnnotationNote>[];
        final service = NativeAnnotationLayerService(
          layerController: controller,
          onNote: notes.add,
          logThrottle: MapLogThrottle(now: () => now),
          onLogSuppressed: () => suppressed++,
        );

        await service.updateFeatures(
          AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
            _feature('poi:1', domainId: '1', selected: true),
          ]),
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-a',
        );
        now = now.add(const Duration(seconds: 1));
        await service.updateFeatures(
          AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
            _feature('poi:2', domainId: '2', selected: true),
          ]),
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-b',
        );
        now = now.add(const Duration(seconds: 1));
        await service.updateFeatures(
          AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
            _feature('poi:3', domainId: '3', selected: true),
          ]),
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-c',
        );

        expect(
          notes
              .where(
                (note) =>
                    note.code == NativeAnnotationNoteCode.sourceUpdateSucceeded,
              )
              .length,
          1,
        );
        expect(
          notes
              .where(
                (note) =>
                    note.code == NativeAnnotationNoteCode.layerExistsCheck,
              )
              .length,
          1,
        );
        expect(suppressed, greaterThan(0));
      },
    );

    test('success notes still emit without an injected throttle', () async {
      final controller = _FakeNativeAnnotationLayerController(
        layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
      );
      final notes = <NativeAnnotationNote>[];
      final service = NativeAnnotationLayerService(
        layerController: controller,
        onNote: notes.add,
      );

      await service.updateFeatures(
        AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
          _feature('poi:1', domainId: '1', selected: true),
        ]),
        renderMode:
            NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
        styleGeneration: 1,
        payloadHash: 'payload-a',
      );
      await service.updateFeatures(
        AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
          _feature('poi:2', domainId: '2', selected: true),
        ]),
        renderMode:
            NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
        styleGeneration: 1,
        payloadHash: 'payload-b',
      );

      expect(
        notes
            .where(
              (note) =>
                  note.code == NativeAnnotationNoteCode.sourceUpdateSucceeded,
            )
            .length,
        1,
      );
    });

    test(
      'failure notes emit immediately even with injected throttle',
      () async {
        var now = DateTime(2026, 1, 1, 12);
        final controller = _FakeNativeAnnotationLayerController(
          layerIds: <String>{NativeAnnotationLayerIds.primaryInsertionAnchor},
          failSetGeoJsonSource: true,
        );
        final notes = <NativeAnnotationNote>[];
        final service = NativeAnnotationLayerService(
          layerController: controller,
          onNote: notes.add,
          logThrottle: MapLogThrottle(now: () => now),
        );

        await service.updateFeatures(
          AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
            _feature('poi:1', domainId: '1', selected: true),
          ]),
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-a',
        );
        now = now.add(const Duration(seconds: 1));
        await service.updateFeatures(
          AppMapFeatureGeoJsonBuilder.buildFeatureCollection([
            _feature('poi:2', domainId: '2', selected: true),
          ]),
          renderMode:
              NativeAnnotationRenderMode.minimalPoiDotsWithSelectionAndLabels,
          styleGeneration: 1,
          payloadHash: 'payload-b',
        );

        expect(
          notes
              .where(
                (note) =>
                    note.code == NativeAnnotationNoteCode.sourceUpdateFailed,
              )
              .length,
          1,
        );
      },
    );

    test('source guard: runtime has no app-owned building layer system', () {
      final source = File(
        'lib/core/map_engine/native_annotations/native_annotation_layer_service.dart',
      ).readAsStringSync();

      expect(source, isNot(contains('memorymap-building')));
      expect(source, isNot(contains('memorymap-poi-building-source')));
      expect(source, isNot(contains('updateSemanticPoiBuildingVectorFilters')));
      expect(source, isNot(contains('SEMANTIC_BUILDING')));
      expect(source, isNot(contains('owned-footprint')));
      expect(source, isNot(contains('SemanticBuildingEngine')));
    });

    test('selected halo delegates to one root camera expression', () {
      final source = File(
        'lib/core/map_engine/native_annotations/native_annotation_layer_service.dart',
      ).readAsStringSync();
      final haloStart = source.indexOf(
        'layerId: NativeAnnotationLayerIds.selectedHaloLayerId',
      );
      final haloEnd = source.indexOf(
        'layerId: NativeAnnotationLayerIds.clusterCountLayerId',
        haloStart,
      );
      final haloDefinition = source.substring(haloStart, haloEnd);
      final radiusStart = source.indexOf(
        'const List<Object> _nativeAnnotationSelectedHaloRadius',
      );
      final radiusEnd = source.indexOf(
        'const List<Object> nativeAnnotationNoMatchFilter',
        radiusStart,
      );
      final radiusDefinition = source.substring(radiusStart, radiusEnd);

      expect(
        haloDefinition,
        contains('circleRadius: _nativeAnnotationSelectedHaloRadius'),
      );
      expect(RegExp("'zoom'").allMatches(radiusDefinition), hasLength(1));
    });
  });
}

AppMapFeature _feature(
  String appId, {
  required String domainId,
  String title = 'Museum',
  String kind = AppMapFeatureKind.poi,
  String status = 'visited',
  bool selected = false,
  String labelMode = AppMapFeatureLabelMode.label,
  double lat = 41.1,
  double lon = 29.2,
  int priority = 10,
}) {
  return AppMapFeature(
    appId: appId,
    domainId: domainId,
    title: title,
    kind: kind,
    status: status,
    selected: selected,
    category: 'museum',
    priority: priority,
    labelMode: labelMode,
    lat: lat,
    lon: lon,
  );
}

void _expectAndroidCameraExpressionShape(Object? expression) {
  if (expression is! List || expression.isEmpty) return;
  final zoomInputIndex = expression.first == 'step'
      ? 1
      : expression.first == 'interpolate'
      ? 2
      : -1;
  final rootAllowsZoom =
      zoomInputIndex >= 0 &&
      expression.length > zoomInputIndex &&
      expression[zoomInputIndex] is List &&
      (expression[zoomInputIndex] as List).length == 1 &&
      (expression[zoomInputIndex] as List).first == 'zoom';

  bool containsZoom(Object? value) {
    if (value is! List) return false;
    if (value.length == 1 && value.first == 'zoom') return true;
    return value.any(containsZoom);
  }

  for (var index = 0; index < expression.length; index++) {
    if (rootAllowsZoom && index == zoomInputIndex) continue;
    expect(
      containsZoom(expression[index]),
      isFalse,
      reason:
          'zoom must only be the direct input of a root step/interpolate: '
          '$expression',
    );
  }
}

class _FakeNativeAnnotationLayerController
    implements NativeAnnotationLayerController {
  final Set<String> layerIds;
  final Set<String> sources;
  final bool failSetGeoJsonSource;
  final List<String> circleLayers = <String>[];
  final List<String> symbolLayers = <String>[];
  final List<String> fillExtrusionLayers = <String>[];
  final Map<String, String?> symbolLayerAnchors = <String, String?>{};
  final Map<String, mgl.SymbolLayerProperties> symbolLayerProperties =
      <String, mgl.SymbolLayerProperties>{};
  final Map<String, mgl.CircleLayerProperties> circleLayerProperties =
      <String, mgl.CircleLayerProperties>{};
  final Map<String, double?> circleLayerMinZoom = <String, double?>{};
  final Map<String, double?> circleLayerMaxZoom = <String, double?>{};
  final Map<String, double?> symbolLayerMinZoom = <String, double?>{};
  final Map<String, double?> symbolLayerMaxZoom = <String, double?>{};
  final Map<String, Object?> symbolLayerFilters = <String, Object?>{};
  Map<String, dynamic>? lastSourcePayload;
  final Map<String, Map<String, dynamic>> sourcePayloads =
      <String, Map<String, dynamic>>{};
  int addGeoJsonSourceCalls = 0;
  int setGeoJsonSourceCalls = 0;
  int getLayerIdsCalls = 0;

  _FakeNativeAnnotationLayerController({
    Set<String>? layerIds,
    Set<String>? sources,
    this.failSetGeoJsonSource = false,
  }) : layerIds = layerIds ?? <String>{},
       sources = sources ?? <String>{};

  @override
  Future<List<String>> getLayerIds() async {
    getLayerIdsCalls++;
    return layerIds.toList();
  }

  @override
  Future<List<String>> getSourceIds() async => sources.toList();

  @override
  Future<String?> getStyle() async => jsonEncode({
    'version': 8,
    'sources': <String, Object?>{},
    'layers': <Object?>[],
  });

  @override
  Future<void> addGeoJsonSource(
    String sourceId,
    Map<String, dynamic> geojson,
  ) async {
    addGeoJsonSourceCalls++;
    sources.add(sourceId);
    lastSourcePayload = geojson;
    sourcePayloads[sourceId] = geojson;
  }

  @override
  Future<void> setGeoJsonSource(
    String sourceId,
    Map<String, dynamic> geojson,
  ) async {
    if (failSetGeoJsonSource) {
      throw StateError('setGeoJsonSource failed');
    }
    setGeoJsonSourceCalls++;
    sources.add(sourceId);
    lastSourcePayload = geojson;
    sourcePayloads[sourceId] = geojson;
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
  }) async {
    circleLayers.add(layerId);
    circleLayerProperties[layerId] = properties;
    circleLayerMinZoom[layerId] = minzoom;
    circleLayerMaxZoom[layerId] = maxzoom;
    layerIds.add(layerId);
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
  }) async {
    symbolLayers.add(layerId);
    symbolLayerAnchors[layerId] = belowLayerId;
    symbolLayerProperties[layerId] = properties;
    symbolLayerFilters[layerId] = filter;
    symbolLayerMinZoom[layerId] = minzoom;
    symbolLayerMaxZoom[layerId] = maxzoom;
    layerIds.add(layerId);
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
  }) async {
    fillExtrusionLayers.add(layerId);
    layerIds.add(layerId);
  }

  @override
  Future<void> setFilter(String layerId, Object filter) async {}

  @override
  Future<void> setLayerProperties(
    String layerId,
    mgl.LayerProperties properties,
  ) async {}

  @override
  Future<void> removeLayer(String layerId) async {
    layerIds.remove(layerId);
  }
}
