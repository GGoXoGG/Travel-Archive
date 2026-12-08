import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;
import 'package:travel_archive/core/map_engine/adapter/maplibre_adapter.dart';
import 'package:travel_archive/core/widgets/app_map_widget.dart';

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('attribution stays below the map header on $platform', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      final previousFactory = mgl.MapLibrePlatform.createInstance;
      final native = _InsetPlatform();
      mgl.MapLibrePlatform.createInstance = () => native;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        mgl.MapLibrePlatform.createInstance = previousFactory;
      });
      const safe = EdgeInsets.fromLTRB(0, 59, 0, 34);
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(padding: safe, viewPadding: safe),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AppMapWidget(
              initialCenter: mgl.LatLng(39, 35),
              initialZoom: 7,
            ),
          ),
        ),
      );
      final controller = mgl.MapLibreMapController(
        maplibrePlatform: native,
        annotationOrder: const [],
        annotationConsumeTapEvents: const [],
      );
      addTearDown(controller.dispose);
      tester
          .widget<mgl.MapLibreMap>(find.byType(mgl.MapLibreMap))
          .onMapCreated!(controller);
      // Country fit, City handoff, Nearby sheet expansion and restored camera.
      for (final insets in [
        const EdgeInsets.fromLTRB(36, 112, 36, 96),
        const EdgeInsets.fromLTRB(46, 132, 46, 168),
        const EdgeInsets.fromLTRB(16, 59, 64, 400),
        EdgeInsets.zero,
      ]) {
        final adapter = MapLibreAdapter(controller).scoped(() => true);
        await adapter.updateContentInsets(insets, false);
        await tester.pump();
        final map = tester.widget<mgl.MapLibreMap>(
          find.byType(mgl.MapLibreMap),
        );
        final margins = map.attributionButtonMargins!;
        expect(native.lastInsets, insets);
        if (platform == TargetPlatform.iOS) {
          // iOS clamps camera insets below the physical safe area to zero.
          expect(
            safe.top + max(0.0, insets.top - safe.top) + margins.y,
            safe.top + 64,
          );
          expect(
            safe.right + max(0.0, insets.right - safe.right) + margins.x,
            safe.right + 12,
          );
        } else {
          expect(margins, Point<double>(12, safe.top + 64));
        }
      }
      await tester.pumpWidget(const SizedBox());
      // Detached widgets must not rebuild when a retained adapter updates.
      await MapLibreAdapter(controller).updateContentInsets(safe, false);
      await tester.pump();
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}

class _InsetPlatform extends mgl.MapLibrePlatform {
  EdgeInsets? lastInsets;

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    void Function(int) onPlatformViewCreated,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
  ) => const SizedBox.expand();

  @override
  Future<void> updateContentInsets(EdgeInsets insets, bool animated) async {
    lastInsets = insets;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
