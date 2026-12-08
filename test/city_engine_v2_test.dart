import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_place/application/city_engine_v2.dart';

void main() {
  group('CityEngineV2', () {
    test(
      'semantic zoom keeps one 170-row source cap and no hard label budget',
      () {
        expect(CityEngineV2.tierForZoom(10.9), CitySemanticZoomTier.overview);
        expect(
          CityEngineV2.sourceBudgetFor(CitySemanticZoomTier.overview),
          170,
        );
        expect(CityEngineV2.tierForZoom(15.6), CitySemanticZoomTier.detail);
        expect(CityEngineV2.sourceBudgetFor(CitySemanticZoomTier.detail), 170);
      },
    );

    test('overview keeps point identities for MapLibre native clustering', () {
      final plan = CityEngineV2.plan(
        zoom: 10.5,
        candidates: [
          _candidate('selected', 41.01, 28.98, selected: true),
          for (var index = 0; index < 20; index++)
            _candidate('poi-$index', 41.011 + index / 10000, 28.981),
        ],
      );

      expect(plan.entries.any((entry) => entry.id == 'selected'), isTrue);
      expect(plan.entries.any((entry) => entry.isCluster), isFalse);
      expect(plan.entries, hasLength(21));
      expect(plan.clusterCount, 0);
      expect(
        plan.entries.where((entry) => entry.showLabel).map((entry) => entry.id),
        contains('selected'),
      );
      expect(plan.hiddenPoiCount, 0);
    });

    test(
      'engine ordering preserves editorial rank before user-state policy',
      () {
        final plan = CityEngineV2.plan(
          zoom: 15.0,
          candidates: [
            _candidate('default', 41.0, 29.0, sourceIndex: 0),
            _candidate('memory', 41.1, 29.1, hasMemory: true),
            _candidate('user', 41.2, 29.2, isUserCreated: true),
          ],
        );

        expect(plan.entries.first.id, 'default');
        expect(
          plan.entries
              .singleWhere((entry) => entry.id == 'memory')
              .editorialRank,
          1,
        );
        expect(plan.entries.where((entry) => entry.showLabel), hasLength(3));
      },
    );

    test('same semantic input yields stable disclosure identities', () {
      final candidates = [
        _candidate('b', 41.001, 29.001),
        _candidate('a', 41.002, 29.002),
      ];
      final first = CityEngineV2.plan(zoom: 11.2, candidates: candidates);
      final second = CityEngineV2.plan(
        zoom: 11.2,
        candidates: candidates.reversed,
      );

      expect(
        first.entries.map((entry) => entry.id),
        second.entries.map((entry) => entry.id),
      );
      expect(
        first.entries.map((entry) => entry.presentation),
        everyElement(isNot(CityMarkerPresentation.selected)),
      );
    });

    test('94 persisted POIs remain source members and label candidates', () {
      final normal = [
        for (var index = 0; index < 94; index++)
          _candidate(
            'poi-$index',
            40.0 + index / 10000,
            32.0 + index / 10000,
            sourceIndex: index,
          ),
      ];
      final unselected = CityEngineV2.plan(zoom: 12.2, candidates: normal);
      final selected = CityEngineV2.plan(
        zoom: 12.2,
        candidates: [
          for (final candidate in normal)
            CityEngineV2Candidate(
              id: candidate.id,
              title: candidate.title,
              category: candidate.category,
              latitude: candidate.latitude,
              longitude: candidate.longitude,
              sourceIndex: candidate.sourceIndex,
              selected: candidate.id == 'poi-30',
            ),
        ],
      );

      expect(unselected.entries, hasLength(94));
      expect(selected.entries, hasLength(94));
      expect(
        selected.entries.map((entry) => entry.id).toSet(),
        unselected.entries.map((entry) => entry.id).toSet(),
      );
      expect(unselected.entries.where((entry) => entry.showLabel).length, 94);
      expect(
        selected.entries.singleWhere((entry) => entry.id == 'poi-30').showLabel,
        isTrue,
      );
    });

    test('camera and selection intent have one semantic owner', () {
      const initial = CityMapState(zoom: 12.0);
      final afterCamera = CityInteractionCoordinator.reduce(
        initial,
        const CityMapCameraChanged(zoom: 14.0),
      );
      final afterSelection = CityInteractionCoordinator.reduce(
        afterCamera,
        const CityMapSelectionChanged('poi-1'),
      );

      expect(afterCamera.searchThisAreaVisible, isTrue);
      expect(afterSelection.zoom, 14.0);
      expect(afterSelection.selectedPoiId, 'poi-1');
    });
  });
}

CityEngineV2Candidate _candidate(
  String id,
  double latitude,
  double longitude, {
  int sourceIndex = 1,
  bool selected = false,
  bool hasMemory = false,
  bool isUserCreated = false,
}) {
  return CityEngineV2Candidate(
    id: id,
    title: id,
    category: 'museum',
    latitude: latitude,
    longitude: longitude,
    sourceIndex: sourceIndex,
    selected: selected,
    hasMemory: hasMemory,
    isUserCreated: isUserCreated,
  );
}
