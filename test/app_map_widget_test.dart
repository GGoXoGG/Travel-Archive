import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;
import 'package:travel_archive/core/services/map_style_config.dart';
import 'package:travel_archive/core/widgets/app_map_widget.dart';

void main() {
  group('AppMapWidget config', () {
    test('3D buildings are disabled by default', () {
      const widget = AppMapWidget(
        initialCenter: mgl.LatLng(41.0082, 28.9784),
        initialZoom: 12,
      );

      expect(widget.enable3DBuildings, isFalse);
    });

    test('base POI labels are not suppressed by default', () {
      const widget = AppMapWidget(
        initialCenter: mgl.LatLng(41.0082, 28.9784),
        initialZoom: 12,
      );

      expect(widget.suppressBasePoiLabels, isFalse);
      expect(widget.basePoiLabelMode, AppMapBasePoiLabelMode.normal);
      expect(widget.effectiveBasePoiLabelMode, AppMapBasePoiLabelMode.normal);
    });

    test('can suppress base POI labels for custom POI map screens', () {
      const widget = AppMapWidget(
        initialCenter: mgl.LatLng(41.0082, 28.9784),
        initialZoom: 12,
        suppressBasePoiLabels: true,
      );

      expect(widget.suppressBasePoiLabels, isTrue);
      expect(widget.effectiveBasePoiLabelMode, AppMapBasePoiLabelMode.hidden);
    });

    test('can install base POI labels as collision companion layers', () {
      const widget = AppMapWidget(
        initialCenter: mgl.LatLng(41.0082, 28.9784),
        initialZoom: 12,
        basePoiLabelMode: AppMapBasePoiLabelMode.collisionCompanion,
        basePoiLabelLocale: 'tr',
      );

      expect(
        widget.effectiveBasePoiLabelMode,
        AppMapBasePoiLabelMode.collisionCompanion,
      );
      expect(widget.basePoiLabelLocale, 'tr');
    });

    test(
      'mode transition requires explicit provider policy reconciliation',
      () {
        const country = AppMapWidget(
          initialCenter: mgl.LatLng(41.0082, 28.9784),
          initialZoom: 7,
          basePoiLabelMode: AppMapBasePoiLabelMode.collisionCompanion,
        );
        const city = AppMapWidget(
          initialCenter: mgl.LatLng(41.0082, 28.9784),
          initialZoom: 12,
          basePoiLabelMode: AppMapBasePoiLabelMode.hidden,
        );

        expect(
          AppMapBasePoiPolicyTransition.requiresReconcile(country, city),
          isTrue,
        );
        expect(
          AppMapBasePoiPolicyTransition.requiresReconcile(city, city),
          isFalse,
        );
      },
    );

    test(
      'uses texture surface by default so Flutter overlays can receive taps',
      () {
        const widget = AppMapWidget(
          initialCenter: mgl.LatLng(41.0082, 28.9784),
          initialZoom: 12,
        );

        expect(widget.translucentTextureSurface, isTrue);
      },
    );

    test('does not forward native feature taps to map clicks by default', () {
      const widget = AppMapWidget(
        initialCenter: mgl.LatLng(41.0082, 28.9784),
        initialZoom: 12,
      );

      expect(widget.featureTapsTriggersMapClick, isFalse);
    });

    test(
      'can forward native feature taps to map clicks for native POI maps',
      () {
        const widget = AppMapWidget(
          initialCenter: mgl.LatLng(41.0082, 28.9784),
          initialZoom: 12,
          featureTapsTriggersMapClick: true,
        );

        expect(widget.featureTapsTriggersMapClick, isTrue);
      },
    );

    test('uses the version-owned Liberty style artifact by default', () {
      const widget = AppMapWidget(
        initialCenter: mgl.LatLng(41.0082, 28.9784),
        initialZoom: 12,
      );

      expect(
        widget.resolvedStyleString,
        MapStyleConfig.memoryMapLibertyStyleAsset,
      );
      expect(widget.theme, MapTheme.light);
    });

    test('uses the OpenFreeMap dark document when dark theme is requested', () {
      const widget = AppMapWidget(
        initialCenter: mgl.LatLng(41.0082, 28.9784),
        initialZoom: 12,
        theme: MapTheme.dark,
      );

      expect(
        widget.resolvedStyleString,
        MapStyleConfig.memoryMapDarkStyleAsset,
      );
      expect(
        widget.resolvedStyleString,
        isNot(MapStyleConfig.memoryMapLibertyStyleAsset),
      );
    });

    test('initial camera uses center zoom and pitch', () {
      const center = mgl.LatLng(35.6895, 139.6917);
      const widget = AppMapWidget(
        initialCenter: center,
        initialZoom: 15,
        initialPitch: 45,
      );

      final camera = widget.resolvedInitialCameraPosition;

      expect(camera.target, center);
      expect(camera.zoom, 15);
      expect(camera.tilt, 45);
    });

    test('rejects invalid min max zoom range', () {
      expect(
        () => AppMapWidget(
          initialCenter: const mgl.LatLng(41.0082, 28.9784),
          initialZoom: 12,
          minZoom: 15,
          maxZoom: 10,
        ),
        throwsAssertionError,
      );
    });

    test('preserves valid min max zoom range', () {
      const widget = AppMapWidget(
        initialCenter: mgl.LatLng(41.0082, 28.9784),
        initialZoom: 12,
        minZoom: 3,
        maxZoom: 20,
      );

      final preference = widget.resolvedMinMaxZoomPreference;

      expect(preference.minZoom, 3);
      expect(preference.maxZoom, 20);
    });

    test(
      'exposes optional detailed click callbacks without replacing legacy shape',
      () {
        void legacy(math.Point<double> _, mgl.LatLng coordinates) {}
        void detailed(AppMapClickDetails _) {}

        final widget = AppMapWidget(
          initialCenter: const mgl.LatLng(41.0082, 28.9784),
          initialZoom: 12,
          onMapClick: legacy,
          onMapClickDetailed: detailed,
          onMapLongClick: legacy,
          onMapLongClickDetailed: detailed,
        );

        expect(widget.onMapClick, same(legacy));
        expect(widget.onMapClickDetailed, same(detailed));
        expect(widget.onMapLongClick, same(legacy));
        expect(widget.onMapLongClickDetailed, same(detailed));
      },
    );

    test('keeps MapLibre map-idle distinct from camera-idle', () {
      var cameraIdleCalls = 0;
      var mapIdleCalls = 0;
      final widget = AppMapWidget(
        initialCenter: const mgl.LatLng(41.0082, 28.9784),
        initialZoom: 12,
        onCameraIdle: () => cameraIdleCalls++,
        onMapIdle: () => mapIdleCalls++,
      );

      widget.onCameraIdle?.call();
      expect(cameraIdleCalls, 1);
      expect(mapIdleCalls, 0);
      widget.onMapIdle?.call();
      expect(mapIdleCalls, 1);
    });

    test(
      'dispatches legacy and detailed click payloads with point and LatLng',
      () {
        const point = math.Point<double>(12.5, 44.25);
        const coordinates = mgl.LatLng(41.0082, 28.9784);
        math.Point<double>? legacyPoint;
        mgl.LatLng? legacyCoordinates;
        AppMapClickDetails? details;

        dispatchAppMapClickCallbacks(
          point: point,
          coordinates: coordinates,
          onMapClick: (point, coordinates) {
            legacyPoint = point;
            legacyCoordinates = coordinates;
          },
          onMapClickDetailed: (payload) {
            details = payload;
          },
        );

        expect(legacyPoint, point);
        expect(legacyCoordinates, coordinates);
        expect(details?.point, point);
        expect(details?.latLng, coordinates);
        expect(details?.coordinates, coordinates);
      },
    );
  });

  group('AppMapBuilding3DAudit', () {
    test('accepts verified OpenFreeMap Liberty building 3D layer shape', () {
      final result = AppMapBuilding3DAudit.auditStyleJson(_styleJson());

      expect(result.isVerified, isTrue);
      expect(result.note, isNull);
    });

    test('rejects missing source', () {
      final result = AppMapBuilding3DAudit.auditStyleJson(
        _styleJson(sources: <String, dynamic>{}),
      );

      expect(result.isVerified, isFalse);
      expect(result.note?.code, AppMapSetupNoteCode.building3DLayerUnavailable);
      expect(result.note?.message, contains('missing source "openmaptiles"'));
    });

    test('rejects missing layer', () {
      final result = AppMapBuilding3DAudit.auditStyleJson(
        _styleJson(layers: const []),
      );

      expect(result.isVerified, isFalse);
      expect(result.note?.message, contains('missing layer "building-3d"'));
    });

    test('rejects wrong layer type', () {
      final result = AppMapBuilding3DAudit.auditStyleJson(
        _styleJson(layerType: 'fill'),
      );

      expect(result.isVerified, isFalse);
      expect(
        result.note?.message,
        contains('layer "building-3d" is not type "fill-extrusion"'),
      );
    });

    test('rejects wrong source-layer', () {
      final result = AppMapBuilding3DAudit.auditStyleJson(
        _styleJson(sourceLayer: 'building-3d'),
      );

      expect(result.isVerified, isFalse);
      expect(
        result.note?.message,
        contains('does not use source-layer "building"'),
      );
    });
  });
}

Map<String, dynamic> _styleJson({
  Map<String, dynamic>? sources,
  List<Object?>? layers,
  String layerType = 'fill-extrusion',
  String sourceLayer = 'building',
}) {
  return <String, dynamic>{
    'version': 8,
    'sources':
        sources ??
        <String, dynamic>{
          'openmaptiles': {'type': 'vector'},
        },
    'layers':
        layers ??
        <Object?>[
          {
            'id': 'building-3d',
            'type': layerType,
            'source': 'openmaptiles',
            'source-layer': sourceLayer,
            'minzoom': 14,
            'paint': {
              'fill-extrusion-base': ['get', 'render_min_height'],
              'fill-extrusion-color': 'hsl(35,8%,85%)',
              'fill-extrusion-height': ['get', 'render_height'],
              'fill-extrusion-opacity': 0.8,
            },
          },
        ],
  };
}
