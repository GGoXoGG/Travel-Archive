import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/country/application/country_map_disclosure_engine.dart';
import 'package:travel_archive/features/country/application/country_map_viewport_resolver.dart';
import 'package:travel_archive/features/country/application/country_surface_models.dart';
import 'package:travel_archive/features/country/application/country_surface_policy_registry.dart';

void main() {
  group('CountryDisclosureHysteresis', () {
    test('holds directional margins around every boundary', () {
      final hysteresis = CountryDisclosureHysteresis();
      expect(
        hysteresis.resolve(5.7, restoration: true),
        CountryMapDisclosureBand.overview,
      );
      expect(hysteresis.resolve(5.81), CountryMapDisclosureBand.overview);
      expect(hysteresis.resolve(5.93), CountryMapDisclosureBand.regional);
      expect(hysteresis.resolve(5.79), CountryMapDisclosureBand.regional);
      expect(hysteresis.resolve(5.67), CountryMapDisclosureBand.overview);

      expect(
        hysteresis.resolve(6.7, restoration: true),
        CountryMapDisclosureBand.regional,
      );
      expect(hysteresis.resolve(6.81), CountryMapDisclosureBand.regional);
      expect(hysteresis.resolve(6.93), CountryMapDisclosureBand.destination);
      expect(hysteresis.resolve(6.79), CountryMapDisclosureBand.destination);
      expect(hysteresis.resolve(6.67), CountryMapDisclosureBand.regional);

      expect(
        hysteresis.resolve(8.1, restoration: true),
        CountryMapDisclosureBand.destination,
      );
      expect(hysteresis.resolve(8.21), CountryMapDisclosureBand.destination);
      expect(hysteresis.resolve(8.39), CountryMapDisclosureBand.local);
      expect(hysteresis.resolve(8.19), CountryMapDisclosureBand.local);
      expect(hysteresis.resolve(8.01), CountryMapDisclosureBand.destination);
    });

    test('large jump and restore resolve directly to nominal band', () {
      final hysteresis = CountryDisclosureHysteresis();
      expect(hysteresis.resolve(4), CountryMapDisclosureBand.overview);
      expect(hysteresis.resolve(9), CountryMapDisclosureBand.local);
      expect(
        hysteresis.resolve(6.81, restoration: true),
        CountryMapDisclosureBand.destination,
      );
    });
  });

  group('CountryMapDisclosureEngine', () {
    final policy = const CountrySurfacePolicyRegistry().policyFor('TR');

    test('every zoom band preserves complete destination membership', () {
      final nodes = _denseTurkeyLikeNodes();
      Set<String> ids(CountryMapDisclosureResult result) =>
          result.markers.map((marker) => marker.primaryNode.id).toSet();

      for (final zoom in <double>[5.2, 6.2, 7.2, 9.0]) {
        final result = CountryMapDisclosureEngine.resolve(
          nodes: nodes,
          zoom: zoom,
          policy: policy,
        );
        expect(result.totalNodeCount, nodes.length, reason: 'zoom=$zoom');
        expect(result.markers, hasLength(nodes.length), reason: 'zoom=$zoom');
        expect(
          result.heroCount + result.labelledCount + result.discoveryCount,
          nodes.length,
          reason: 'zoom=$zoom',
        );
        expect(
          ids(result),
          ids(
            CountryMapDisclosureEngine.resolve(
              nodes: nodes,
              zoom: 9,
              policy: policy,
            ),
          ),
        );
      }
    });

    test(
      'stable classes survive zoom for sparse medium Turkey and India sets',
      () {
        final pool = _denseTurkeyLikeNodes();
        for (final count in <int>[4, 39, 61, 81]) {
          final nodes = pool.take(count).toList(growable: false);
          final results = <CountryMapDisclosureResult>[
            for (final zoom in <double>[5.2, 6.2, 7.2, 9])
              CountryMapDisclosureEngine.resolve(
                nodes: nodes,
                zoom: zoom,
                policy: policy,
              ),
          ];
          final stableClasses = <String, CountryDestinationProminence>{
            for (final marker in results.first.markers)
              marker.primaryNode.id: marker.prominence,
          };
          for (final result in results) {
            expect(result.markers, hasLength(count));
            expect(<String, CountryDestinationProminence>{
              for (final marker in result.markers)
                marker.primaryNode.id: marker.prominence,
            }, stableClasses);
          }
          expect(
            results[0].markerCandidateCount,
            count <= policy.overviewHeroLimit
                ? count
                : policy.overviewHeroLimit,
          );
          expect(
            results[1].markerCandidateCount,
            greaterThanOrEqualTo(results[0].markerCandidateCount),
          );
          expect(results[2].markerCandidateCount, count);
          expect(results[2].labelEligibleCount, count);
          expect(results[3].markerCandidateCount, count);
        }
      },
    );

    test(
      'uses calm individual destination markers, not numbered overview clusters',
      () {
        final result = CountryMapDisclosureEngine.resolve(
          nodes: _denseTurkeyLikeNodes(),
          zoom: 5.5,
          policy: policy,
          viewport: _turkeyViewport,
        );

        expect(result.band, CountryMapDisclosureBand.overview);
        expect(result.markers.length, _denseTurkeyLikeNodes().length);
        expect(result.heroCount, lessThanOrEqualTo(policy.overviewHeroLimit));
        expect(result.markers, isNotEmpty);
      },
    );

    test('keeps Istanbul and Ankara as individual hero destinations', () {
      final result = CountryMapDisclosureEngine.resolve(
        nodes: _denseTurkeyLikeNodes(),
        zoom: 5.5,
        policy: policy,
        viewport: _turkeyViewport,
      );

      final singleIds = result.markers
          .map((marker) => marker.primaryNode.id)
          .toSet();
      expect(singleIds, contains('istanbul'));
      expect(singleIds, contains('ankara'));
    });

    test(
      'never turns small low-priority cities into a forced distant cluster',
      () {
        final nodes = _denseTurkeyLikeNodes();
        final smallNode = nodes.firstWhere((node) => node.id == 'konya-8-79');
        final result = CountryMapDisclosureEngine.resolve(
          nodes: nodes,
          zoom: 5.5,
          policy: policy,
          viewport: _turkeyViewport,
        );

        final singleIds = result.markers
            .map((marker) => marker.primaryNode.id)
            .toSet();
        expect(singleIds, contains(smallNode.id));
        expect(
          result.markers
              .firstWhere((marker) => marker.primaryNode.id == smallNode.id)
              .prominence,
          CountryDestinationProminence.discovery,
        );
      },
    );

    test(
      'opens sparse small cities as individual markers after zooming in',
      () {
        final nodes = _sparseNodes();
        final smallNode = nodes.last;
        final result = CountryMapDisclosureEngine.resolve(
          nodes: nodes,
          zoom: 8.2,
          policy: policy,
          viewport: CountryMapDisclosureViewport(
            center: CountryMapDisclosureCenter(
              lat: smallNode.lat,
              lon: smallNode.lon,
            ),
            width: 390,
            height: 780,
          ),
        );

        final singleIds = result.markers
            .map((marker) => marker.primaryNode.id)
            .toSet();
        expect(result.band, CountryMapDisclosureBand.local);
        expect(singleIds, contains(smallNode.id));
      },
    );

    test('always surfaces the selected node even when it is low priority', () {
      final nodes = _denseTurkeyLikeNodes();
      final selectedNode = nodes.firstWhere((node) => node.id == 'konya-8-79');
      final result = CountryMapDisclosureEngine.resolve(
        nodes: nodes,
        zoom: 5.5,
        policy: policy,
        selectedNodeId: selectedNode.id,
        viewport: _turkeyViewport,
      );

      final singleIds = result.markers
          .map((marker) => marker.primaryNode.id)
          .toSet();
      expect(singleIds, contains(selectedNode.id));
      // The stable base remains independently classified; the selected label
      // is rendered by the sparse selected source in CountryMapScreen.
      expect(result.markers.length, nodes.length);
    });

    test('shows collision-safe major-destination labels at first zoom', () {
      final result = CountryMapDisclosureEngine.resolve(
        nodes: _denseTurkeyLikeNodes(),
        zoom: 5.5,
        policy: policy,
        viewport: _turkeyViewport,
      );

      final labelCount = result.markers
          .where((marker) => marker.showLabel)
          .length;
      expect(labelCount, greaterThan(0));
      expect(labelCount, lessThanOrEqualTo(policy.overviewLabelLimit));
    });

    test('delegates physical label placement to the native renderer', () {
      final result = CountryMapDisclosureEngine.resolve(
        nodes: _denseTurkeyLikeNodes(),
        zoom: 5.5,
        policy: policy,
        viewport: _turkeyViewport,
      );

      final labelled = result.markers
          .where((marker) => marker.showLabel)
          .toList(growable: false);
      expect(labelled, isNotEmpty);
      expect(labelled.length, lessThanOrEqualTo(policy.overviewLabelLimit));
      expect(labelled.every((marker) => marker.labelRect == null), isTrue);
    });

    test('Country marker hierarchy distinguishes discovery and selection', () {
      final discovery = _node(
        id: 'discovery',
        label: 'Discovery',
        lat: 40,
        lon: 30,
        population: 10000,
      );
      final capital = _node(
        id: 'capital',
        label: 'Capital',
        lat: 41,
        lon: 31,
        population: 1000000,
        isCapital: true,
      );

      expect(
        countryMapMarkerStyleFor(
          node: discovery,
          showLabel: false,
          selected: false,
        ),
        'country-destination',
      );
      expect(
        countryMapMarkerStyleFor(
          node: discovery,
          showLabel: true,
          selected: false,
        ),
        'country-destination',
      );
      expect(
        countryMapMarkerStyleFor(
          node: capital,
          showLabel: true,
          selected: false,
        ),
        'country-destination',
      );
      expect(
        countryMapMarkerStyleFor(
          node: discovery,
          showLabel: false,
          selected: true,
        ),
        'country-selected',
      );
    });

    test('relaxes dot spacing for a low-count micro-country', () {
      final nodes = <SurfaceNode>[
        _node(id: 'a', label: 'A', lat: 42.50, lon: 1.50, population: 22000),
        _node(id: 'b', label: 'B', lat: 42.55, lon: 1.58, population: 12000),
        _node(id: 'c', label: 'C', lat: 42.47, lon: 1.62, population: 8000),
        _node(id: 'd', label: 'D', lat: 42.43, lon: 1.53, population: 6000),
        _node(id: 'e', label: 'E', lat: 42.58, lon: 1.69, population: 5000),
        _node(id: 'f', label: 'F', lat: 42.49, lon: 1.73, population: 4000),
        _node(id: 'g', label: 'G', lat: 42.40, lon: 1.66, population: 3000),
      ];
      final result = CountryMapDisclosureEngine.resolve(
        nodes: nodes,
        zoom: 9.2,
        policy: const CountrySurfacePolicyRegistry().policyFor('AD'),
        viewport: const CountryMapDisclosureViewport(
          center: CountryMapDisclosureCenter(lat: 42.49, lon: 1.62),
          width: 390,
          height: 780,
          safeTop: 110,
          safeBottom: 150,
          safeLeft: 12,
          safeRight: 12,
        ),
      );

      expect(result.shownMarkerCount, greaterThanOrEqualTo(5));
      expect(result.totalNodeCount, 7);
    });
  });

  group('CountryMapViewportResolver', () {
    final policy = const CountrySurfacePolicyRegistry().policyFor('TR');

    test('keeps dense Turkey-like initial camera in a readable zoom band', () {
      final plan = CountryMapViewportResolver.resolveInitialCamera(
        nodes: _denseTurkeyLikeNodes(),
        fallbackLat: 39,
        fallbackLon: 35,
        policy: policy,
      );

      expect(plan.minZoom, greaterThanOrEqualTo(5.2));
      expect(plan.maxZoom, lessThanOrEqualTo(6.2));
      expect(plan.bounds.maxLon - plan.bounds.minLon, lessThan(18));
    });

    test('fits an Andorra-like destination set as a micro-country', () {
      final plan = CountryMapViewportResolver.resolveInitialCamera(
        nodes: <SurfaceNode>[
          _node(
            id: 'andorra-la-vella',
            label: 'Andorra la Vella',
            lat: 42.5063,
            lon: 1.5218,
            population: 23000,
          ),
          _node(
            id: 'canillo',
            label: 'Canillo',
            lat: 42.5676,
            lon: 1.5981,
            population: 5000,
          ),
          _node(
            id: 'pas-de-la-casa',
            label: 'Pas de la Casa',
            lat: 42.5428,
            lon: 1.7336,
            population: 3000,
          ),
        ],
        fallbackLat: 42.5063,
        fallbackLon: 1.5218,
        policy: const CountrySurfacePolicyRegistry().policyFor('AD'),
      );

      expect(plan.maxZoom, greaterThanOrEqualTo(9));
      expect(plan.bounds.maxLon - plan.bounds.minLon, lessThan(0.5));
    });
  });

  test('default country surface favors visible destination discovery', () {
    final policy = const CountrySurfacePolicyRegistry().policyFor('ES');

    expect(policy.overviewHeroLimit, greaterThanOrEqualTo(10));
    expect(policy.overviewLabelLimit, greaterThanOrEqualTo(7));
    expect(policy.regionalHeroLimit, greaterThanOrEqualTo(14));
  });
}

const _turkeyViewport = CountryMapDisclosureViewport(
  center: CountryMapDisclosureCenter(lat: 39.0, lon: 33.0),
  width: 390,
  height: 780,
);

List<SurfaceNode> _denseTurkeyLikeNodes() {
  const anchors =
      <({String id, String label, double lat, double lon, int pop})>[
        (
          id: 'istanbul',
          label: 'Istanbul',
          lat: 41.0082,
          lon: 28.9784,
          pop: 15460000,
        ),
        (
          id: 'ankara',
          label: 'Ankara',
          lat: 39.9334,
          lon: 32.8597,
          pop: 5660000,
        ),
        (id: 'izmir', label: 'Izmir', lat: 38.4237, lon: 27.1428, pop: 4320000),
        (id: 'bursa', label: 'Bursa', lat: 40.1828, lon: 29.0664, pop: 3100000),
        (
          id: 'antalya',
          label: 'Antalya',
          lat: 36.8969,
          lon: 30.7133,
          pop: 2600000,
        ),
        (id: 'adana', label: 'Adana', lat: 37.0000, lon: 35.3213, pop: 2250000),
        (
          id: 'gaziantep',
          label: 'Gaziantep',
          lat: 37.0662,
          lon: 37.3833,
          pop: 2100000,
        ),
        (id: 'konya', label: 'Konya', lat: 37.8746, lon: 32.4932, pop: 2300000),
        (
          id: 'trabzon',
          label: 'Trabzon',
          lat: 41.0027,
          lon: 39.7168,
          pop: 820000,
        ),
      ];

  return [
    for (var i = 0; i < 81; i++)
      () {
        final anchor = anchors[i % anchors.length];
        final ring = i ~/ anchors.length;
        final latJitter = ((ring % 3) - 1) * 0.18 + (i.isEven ? 0.035 : -0.035);
        final lonJitter = ((ring % 4) - 1.5) * 0.22;
        final isAnchor = i < anchors.length;
        final id = isAnchor ? anchor.id : '${anchor.id}-$ring-$i';
        return _node(
          id: id,
          label: isAnchor ? anchor.label : '${anchor.label} ${ring + 1}',
          lat: anchor.lat + latJitter,
          lon: anchor.lon + lonJitter,
          population: isAnchor
              ? anchor.pop
              : (anchor.pop ~/ (ring + 4)).clamp(35000, 900000),
          score: isAnchor ? 110 - i.toDouble() : 45 - ring.toDouble(),
          isCapital: anchor.id == 'ankara' && isAnchor,
          poiCount: isAnchor ? 40 - i : 3,
        );
      }(),
  ];
}

List<SurfaceNode> _sparseNodes() {
  return [
    _node(id: 'major', label: 'Major', lat: 41, lon: 29, population: 12000000),
    for (var i = 0; i < 8; i++)
      _node(
        id: 'small-$i',
        label: 'Small $i',
        lat: 36.0 + i * 0.7,
        lon: 26.0 + i * 1.15,
        population: 50000 + i * 1000,
        score: 28 - i.toDouble(),
      ),
  ];
}

SurfaceNode _node({
  required String id,
  required String label,
  required double lat,
  required double lon,
  required int population,
  double score = 50,
  bool isCapital = false,
  int poiCount = 0,
}) {
  return SurfaceNode(
    id: id,
    kind: SurfaceNodeKind.destination,
    label: label,
    lat: lat,
    lon: lon,
    bounds: null,
    countryCode: 'TR',
    admin1Code: null,
    admin1Name: null,
    geonameId: null,
    population: population,
    poiCount: poiCount,
    adminLevel: isCapital ? 1 : 2,
    isCapital: isCapital,
    score: score,
    isNavigable: true,
    filterLabel: null,
    visibility: SurfaceVisibility.surface,
  );
}
