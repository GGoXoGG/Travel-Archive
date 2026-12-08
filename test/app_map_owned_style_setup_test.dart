import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;
import 'package:travel_archive/core/services/map_style_config.dart';
import 'package:travel_archive/core/widgets/app_map_widget.dart';

void main() {
  testWidgets(
    'style setup works when native getStyle returns null, including theme switch',
    (tester) async {
      final previousPlatform = mgl.MapLibrePlatform.createInstance;
      final platform = _StylePlatform();
      mgl.MapLibrePlatform.createInstance = () => platform;
      addTearDown(() => mgl.MapLibrePlatform.createInstance = previousPlatform);
      var readyCalls = 0;
      final notes = <AppMapSetupNote>[];

      Widget host(MapTheme theme) => Directionality(
        textDirection: TextDirection.ltr,
        child: AppMapWidget(
          initialCenter: const mgl.LatLng(39, 35),
          initialZoom: 7,
          theme: theme,
          mapLanguage: 'tr',
          basePoiLabelMode: AppMapBasePoiLabelMode.hidden,
          suppressBaseSettlementLabels: true,
          onStyleLoaded: () => readyCalls++,
          onSetupNote: notes.add,
        ),
      );

      await tester.pumpWidget(host(MapTheme.light));
      final controller = mgl.MapLibreMapController(
        maplibrePlatform: platform,
        annotationOrder: const [],
        annotationConsumeTapEvents: const [],
      );
      addTearDown(controller.dispose);
      tester
          .widget<mgl.MapLibreMap>(find.byType(mgl.MapLibreMap))
          .onMapCreated!(controller);

      for (final theme in [MapTheme.light, MapTheme.dark]) {
        if (theme == MapTheme.dark) {
          platform.visibility.clear();
          await tester.pumpWidget(host(theme));
          expect(platform.styles, [MapStyleConfig.memoryMapDarkStyleAsset]);
        }
        tester
            .widget<mgl.MapLibreMap>(find.byType(mgl.MapLibreMap))
            .onStyleLoadedCallback!();
        // Asset reads use real async I/O in a widget test.
        await tester.runAsync(() async {
          for (
            var i = 0;
            i < 100 && readyCalls < (theme == MapTheme.light ? 1 : 2);
            i++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pump();
        final style =
            jsonDecode(
                  await rootBundle.loadString(
                    MapStyleConfig.styleUrlFor(theme),
                  ),
                )
                as Map<String, dynamic>;
        final settlementIds = (style['layers'] as List)
            .where(
              (layer) =>
                  layer['type'] == 'symbol' && layer['source-layer'] == 'place',
            )
            .map((layer) => layer['id'] as String);
        expect(settlementIds, isNotEmpty);
        for (final id in settlementIds) {
          expect(platform.visibility[id], isFalse, reason: '$theme $id');
        }
        for (final id in MapStyleConfig.basePoiSymbolLayerIds(style)) {
          expect(platform.visibility[id], isFalse, reason: '$theme $id');
        }
        expect(platform.languages.last, 'tr');
        expect(notes, isEmpty);
      }
      expect(readyCalls, 2);
      expect(platform.styleInspectionCalls, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );
}

class _StylePlatform extends mgl.MapLibrePlatform {
  final visibility = <String, bool>{};
  final languages = <String>[];
  final styles = <String>[];
  int styleInspectionCalls = 0;

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    void Function(int) onPlatformViewCreated,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
  ) => const SizedBox();

  @override
  Future<String?> getStyle() async {
    styleInspectionCalls++;
    return null; // MapLibre 0.27.1 iOS behavior.
  }

  @override
  Future<List> getLayerIds() async => [];

  @override
  Future<void> setLayerVisibility(String layerId, bool visible) async {
    visibility[layerId] = visible;
  }

  @override
  Future<void> setMapLanguage(String language) async {
    languages.add(language);
  }

  @override
  Future<void> setStyle(String styleString) async {
    styles.add(styleString);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
