import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/core/map_engine_diff.dart';

void main() {
  group('MapEngineStableHash', () {
    test('hashes are deterministic across calls', () {
      expect(
        MapEngineStableHash.hashString('memory-map'),
        MapEngineStableHash.hashString('memory-map'),
      );
    });

    test('unordered list hashing sorts intentionally', () {
      expect(
        MapEngineStableHash.hashStringList(['b', 'a']),
        MapEngineStableHash.hashStringList(['a', 'b']),
      );
    });

    test('POI feature key hashing preserves order intentionally', () {
      expect(
        MapEngineStableHash.hashPoiFeatureKeys(['b', 'a']),
        isNot(MapEngineStableHash.hashPoiFeatureKeys(['a', 'b'])),
      );
    });

    test('status map hashing is order independent', () {
      expect(
        MapEngineStableHash.hashStatusMap({'b': 'planned', 'a': 'visited'}),
        MapEngineStableHash.hashStatusMap({'a': 'visited', 'b': 'planned'}),
      );
    });
  });

  group('MapEngineUpdateGate', () {
    test('same POI key skips and different key updates', () {
      final gate = MapEngineUpdateGate();

      expect(
        gate
            .shouldUpdatePoiSource(
              styleGeneration: 1,
              sourceId: 'memorymap-poi-source',
              payloadHash: 'hash-a',
            )
            .changed,
        isTrue,
      );
      expect(
        gate
            .shouldUpdatePoiSource(
              styleGeneration: 1,
              sourceId: 'memorymap-poi-source',
              payloadHash: 'hash-a',
            )
            .changed,
        isFalse,
      );
      expect(
        gate
            .shouldUpdatePoiSource(
              styleGeneration: 1,
              sourceId: 'memorymap-poi-source',
              payloadHash: 'hash-b',
            )
            .changed,
        isTrue,
      );
    });

    test('same payload after style generation reset updates', () {
      final gate = MapEngineUpdateGate()
        ..shouldUpdatePoiSource(
          styleGeneration: 1,
          sourceId: 'memorymap-poi-source',
          payloadHash: 'hash-a',
        );

      gate.resetForStyleGeneration(2);

      expect(
        gate
            .shouldUpdatePoiSource(
              styleGeneration: 2,
              sourceId: 'memorymap-poi-source',
              payloadHash: 'hash-a',
            )
            .changed,
        isTrue,
      );
    });

    test('null selected id hashes safely', () {
      final gate = MapEngineUpdateGate();
      final selectedHash = MapEngineStableHash.hashSelectedPoiId(null);

      expect(
        gate
            .shouldUpdateSelected(
              styleGeneration: 1,
              selectedHash: selectedHash,
            )
            .changed,
        isTrue,
      );
      expect(
        gate
            .shouldUpdateSelected(
              styleGeneration: 1,
              selectedHash: selectedHash,
            )
            .reason,
        'same-selected-id',
      );
    });
  });
}
