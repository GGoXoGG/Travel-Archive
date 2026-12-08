import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/core/map_engine_diff.dart';
import 'package:travel_archive/features/travel_place/presentation/map/travel_place_map_runtime_models.dart';

void main() {
  group('map engine performance gates', () {
    test(
      'identical POI source payload is skipped until style generation changes',
      () {
        final gate = MapEngineUpdateGate();

        final first = gate.shouldUpdatePoiSource(
          styleGeneration: 7,
          sourceId: 'memory-map-pois',
          payloadHash: 'abc123',
        );
        final same = gate.shouldUpdatePoiSource(
          styleGeneration: 7,
          sourceId: 'memory-map-pois',
          payloadHash: 'abc123',
        );
        final newStyle = gate.shouldUpdatePoiSource(
          styleGeneration: 8,
          sourceId: 'memory-map-pois',
          payloadHash: 'abc123',
        );

        expect(first.changed, isTrue);
        expect(same.changed, isFalse);
        expect(same.reason, 'same-poi-source-hash');
        expect(newStyle.changed, isTrue);
      },
    );

    test(
      'unchanged density/label bucket keeps the native plan signature stable',
      () {
        const first = TravelMapNativePlanInputSignature(
          styleGeneration: 3,
          zoomTier: 2,
          labelPolicyZoomBucket: 4,
          labelAdmissionFingerprint: 'labels-a',
          selectedPoiId: '<none>',
          poiSurfaceHash: 'surface',
          statusHash: 'status',
          sourceCap: 500,
          labelEnabled: true,
        );
        const sameBucket = TravelMapNativePlanInputSignature(
          styleGeneration: 3,
          zoomTier: 2,
          labelPolicyZoomBucket: 4,
          labelAdmissionFingerprint: 'labels-a',
          selectedPoiId: '<none>',
          poiSurfaceHash: 'surface',
          statusHash: 'status',
          sourceCap: 500,
          labelEnabled: true,
        );
        const crossedBucket = TravelMapNativePlanInputSignature(
          styleGeneration: 3,
          zoomTier: 3,
          labelPolicyZoomBucket: 5,
          labelAdmissionFingerprint: 'labels-b',
          selectedPoiId: '<none>',
          poiSurfaceHash: 'surface',
          statusHash: 'status',
          sourceCap: 500,
          labelEnabled: true,
        );

        expect(first, sameBucket);
        expect(first.hashCode, sameBucket.hashCode);
        expect(first, isNot(crossedBucket));
      },
    );

    test('selection changes only the selection channel signature', () {
      const glyph = TravelMapNativePlanInputSignature(
        styleGeneration: 3,
        zoomTier: 2,
        labelPolicyZoomBucket: 4,
        labelAdmissionFingerprint: 'labels-a',
        selectedPoiId: 'poi-1',
        poiSurfaceHash: 'surface',
        statusHash: 'status',
        sourceCap: 170,
        labelEnabled: true,
      );
      const otherSelection = TravelMapNativePlanInputSignature(
        styleGeneration: 3,
        zoomTier: 2,
        labelPolicyZoomBucket: 4,
        labelAdmissionFingerprint: 'labels-a',
        selectedPoiId: 'poi-2',
        poiSurfaceHash: 'surface',
        statusHash: 'status',
        sourceCap: 170,
        labelEnabled: true,
      );

      expect(glyph, isNot(otherSelection));
      expect(glyph.equivalentExceptSelection(otherSelection), isTrue);
    });
  });
}
