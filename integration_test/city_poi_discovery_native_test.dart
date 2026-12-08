import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;
import 'package:path_provider/path_provider.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/map_engine/adapter/maplibre_adapter.dart';
import 'package:travel_archive/core/map_engine/native_annotations/app_map_feature_geojson_builder.dart';
import 'package:travel_archive/core/map_engine/native_annotations/native_annotation_layer_service.dart';
import 'package:travel_archive/core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';
import 'package:travel_archive/core/services/map_style_config.dart';
import 'package:travel_archive/features/place_map/domain/poi_display.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_native_annotation_plan.dart';

import '../test/fixtures/city_discovery_catalog.dart';

// setLayerProperties serializes nulls, resetting omitted Symbol properties.
// The diagnostic build must preserve production icon and collision settings.
class _LayerPatch implements mgl.LayerProperties {
  const _LayerPatch(this.values);
  final Map<String, dynamic> values;
  @override
  Map<String, dynamic> toJson({bool skipNulls = true}) => values;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('native City discovery on shipped Ankara and Istanbul catalogs', (
    tester,
  ) async {
    final rawStyle =
        jsonDecode(
              await rootBundle.loadString(
                MapStyleConfig.memoryMapLibertyStyleAsset,
              ),
            )
            as Map<String, dynamic>;
    // Match the City screen's product-owned POI surface.
    for (final layer in rawStyle['layers'] as List) {
      if (MapStyleConfig.knownOpenFreeMapBasePoiSymbolLayerIds.contains(
            layer['id'],
          ) ||
          MapStyleConfig.basePoiCompanionLayerIds.contains(layer['id']) ||
          MapStyleConfig.knownOpenFreeMapSettlementLabelLayerIds.contains(
            layer['id'],
          )) {
        (layer['layout'] as Map?)?['visibility'] = 'none';
      }
    }
    final style = MapStyleConfig.encodePatchedStyleJson(rawStyle, locale: 'tr');
    final created = Completer<mgl.MapLibreMapController>();
    final loaded = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: mgl.MapLibreMap(
            styleString: style,
            initialCameraPosition: const mgl.CameraPosition(
              target: mgl.LatLng(39.94, 32.85),
              zoom: 12.2,
            ),
            onMapCreated: created.complete,
            onStyleLoadedCallback: () {
              if (!loaded.isCompleted) loaded.complete();
            },
            trackCameraPosition: true,
          ),
        ),
      ),
    );
    await tester.pump();
    final controller = await created.future.timeout(
      const Duration(seconds: 30),
    );
    await loaded.future.timeout(const Duration(seconds: 45));
    await registerCityPoiIcons(MapLibreAdapter(controller));
    final service = NativeAnnotationLayerService(mapController: controller);
    final empty = AppMapFeatureGeoJsonBuilder.buildFeatureCollection([]);
    final rows = (jsonDecode(cityDiscoveryCatalogJson) as List).cast<Map>();
    final output = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/poi-discovery-review',
    );
    await output.create(recursive: true);
    final measurements = <Map<String, Object?>>[];
    final continuityFailures = <String>[];
    final sweepEvidence = <String, Object?>{};
    binding.reportData = {
      'measurements': measurements,
      'sweeps': sweepEvidence,
      'continuityFailures': continuityFailures,
    };
    for (final city in ['tr:ankara', 'tr:istanbul']) {
      final pois = rows.where((r) => r['city'] == city).map((r) {
        final poi = Poi(
          id: r['id'] as String,
          travelPlaceId: city,
          name: r['title'] as String? ?? r['id'] as String,
          source: 'geo_vnext',
          hydrationState: 'hydrated',
          type: r['category'] as String,
          status: 'default',
          lat: (r['lat'] as num).toDouble(),
          lon: (r['lon'] as num).toDouble(),
          isPredefined: true,
          isUserCreated: false,
        );
        return PoiDisplay.fromPoi(
          poi: poi,
          displayName: poi.name,
          nameSource: PoiDisplayNameSource.canonical,
          editorialRank: r['rank'] as int,
        );
      }).toList();
      final plan = buildTravelMapCityEngineV2AnnotationPlan(
        pois: pois,
        selectedPoi: null,
        zoom: 12.2,
      );
      expect(plan.referenceFeatures.length, pois.length);
      final result = await service.updateCityChannels(
        ownerGeneration: 0,
        styleGeneration: 0,
        sceneGeneration: 0,
        referenceFeatureCollection:
            AppMapFeatureGeoJsonBuilder.buildFeatureCollection(
              plan.referenceFeatures,
            ),
        userFeatureCollection: empty,
        selectedFeatureCollection: empty,
      );
      expect(result.isHealthy, isTrue);
      for (final layer in [
        NativeAnnotationLayerIds.cityReferenceClusterCircleLayerId,
        NativeAnnotationLayerIds.cityReferenceClusterCountLayerId,
      ]) {
        await MapLibreAdapter(controller).setLayerVisibility(layer, true);
      }
      final center = city == 'tr:ankara'
          ? const mgl.LatLng(39.941, 32.857)
          : const mgl.LatLng(41.015, 28.975);
      for (final zoom in [10.0, 11.9, 12.0, 12.2, 13.5, 15.5, 17.5]) {
        await controller.moveCamera(
          mgl.CameraUpdate.newCameraPosition(
            mgl.CameraPosition(
              target: zoom >= 15.5
                  ? mgl.LatLng(pois.first.lat, pois.first.lon)
                  : center,
              zoom: zoom,
              tilt: zoom >= 13.5 ? 45 : 0,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await Future<void>.delayed(const Duration(seconds: 2));
        final size = tester.view.physicalSize;
        final features = await controller.queryRenderedFeaturesInRect(
          Rect.fromLTWH(0, 0, size.width, size.height),
          [
            NativeAnnotationLayerIds.cityReferenceGlyphLayerId,
            NativeAnnotationLayerIds.cityReferenceClusterCircleLayerId,
          ],
          null,
        );
        expect(features, isNotEmpty, reason: '$city z$zoom must not be empty');
        final ids = features
            .map((f) => (f['properties'] as Map)['appId'])
            .whereType<String>()
            .toSet();
        measurements.add({
          'city': city,
          'zoom': zoom,
          'source': pois.length,
          'visiblePoiIds': ids.length,
          'renderedFeatures': features.length,
        });
        debugPrint('DISCOVERY_CAPTURE ${city.replaceAll(':', '_')}_z$zoom');
        await Future<void>.delayed(const Duration(seconds: 4));
        // Host captures adb screencap on DISCOVERY_CAPTURE. Converting the
        // Flutter surface replaces the live Android platform view.
        debugPrint('DISCOVERY_NATIVE ${jsonEncode(measurements.last)}');
      }
      // Fixed target and pitch isolate placement changes from viewport exits.
      final symbolId = NativeAnnotationLayerIds.cityReferenceLabelLayerId;
      for (final mode in [
        'normal',
        'reverse',
        'center',
        'center-reverse',
        'center-tilt',
        'center-tilt-reverse',
        if (const bool.fromEnvironment('DISCOVERY_DIAGNOSTICS')) ...[
          'no-poi-text',
          'no-text',
        ],
      ]) {
        if (mode == 'no-poi-text' || mode == 'no-text') {
          await controller.setLayerProperties(
            symbolId,
            const _LayerPatch({'text-field': ''}),
          );
        }
        if (mode == 'no-text') {
          for (final layer in rawStyle['layers'] as List) {
            if (layer['type'] == 'symbol') {
              await controller.setLayerVisibility(layer['id'] as String, false);
            }
          }
        }
        final sweep = <Map<String, Object?>>[];
        for (var step = 0; step <= 16; step++) {
          final zoom = mode.contains('reverse')
              ? 16.0 - step * 0.25
              : 12.0 + step * 0.25;
          await controller.moveCamera(
            mgl.CameraUpdate.newCameraPosition(
              mgl.CameraPosition(
                target: mode.startsWith('center')
                    ? center
                    : mgl.LatLng(pois.first.lat, pois.first.lon),
                zoom: zoom,
                tilt: mode.contains('tilt') ? 52 : 0,
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 900));
          final size = tester.view.physicalSize;
          final rendered = await controller.queryRenderedFeaturesInRect(
            Rect.fromLTWH(0, 0, size.width, size.height),
            [NativeAnnotationLayerIds.cityReferenceGlyphLayerId],
            null,
          );
          final ids =
              rendered
                  .map((f) => (f['properties'] as Map)['appId'])
                  .whereType<String>()
                  .toSet()
                  .toList()
                ..sort();
          sweep.add({'zoom': zoom, 'ids': ids});
        }
        await File(
          '${output.path}/${city.replaceAll(':', '_')}_${mode}_sweep.json',
        ).writeAsString(jsonEncode(sweep));
        sweepEvidence['$city/$mode'] = sweep;
        final allIds = sweep
            .expand((row) => row['ids'] as List<String>)
            .toSet();
        for (final id in allIds) {
          final indices = [
            for (var i = 0; i < sweep.length; i++)
              if ((sweep[i]['ids'] as List<String>).contains(id)) i,
          ];
          if (indices.last - indices.first + 1 != indices.length) {
            continuityFailures.add('$city $mode $id: $indices');
          }
        }
        debugPrint(
          'DISCOVERY_SWEEP $city $mode samples=${sweep.length} '
          'unique=${allIds.length} gaps=${continuityFailures.length}',
        );
      }
      await controller.setLayerProperties(
        symbolId,
        _LayerPatch({'text-field': nativeCityDiscoveryLabelTextForTesting()}),
      );
      for (final layer in rawStyle['layers'] as List) {
        if (layer['type'] == 'symbol') {
          await controller.setLayerVisibility(
            layer['id'] as String,
            (layer['layout'] as Map?)?['visibility'] != 'none',
          );
        }
      }
    }
    await File(
      '${output.path}/measurements.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(measurements));
    debugPrint('DISCOVERY_EVIDENCE ${output.path}');
    expect(
      continuityFailures,
      isEmpty,
      reason: 'Fixed-center POIs must not disappear and return between zooms.',
    );
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 7)));
}
