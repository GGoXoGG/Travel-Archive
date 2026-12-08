import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/style/city_disclosure_scale.dart';
import 'package:travel_archive/features/travel_place/application/travel_place_poi_label_policy.dart';

void main() {
  group('TravelPlacePoiLabelPolicy', () {
    test(
      'every source member is a native label candidate after entry zoom',
      () {
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            9.49,
            sourceCap: 300,
          ),
          0,
        );
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            9.50,
            sourceCap: 300,
          ),
          170,
        );
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            9.99,
            sourceCap: 300,
          ),
          170,
        );
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            10.50,
            sourceCap: 300,
          ),
          170,
        );
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            11.00,
            sourceCap: 300,
          ),
          170,
        );
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            12.0,
            sourceCap: 300,
          ),
          170,
        );
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            13.0,
            sourceCap: 300,
          ),
          170,
        );
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            14.0,
            sourceCap: 300,
          ),
          170,
        );
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            15.0,
            sourceCap: 300,
          ),
          170,
        );
        expect(
          TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(
            16.0,
            sourceCap: 300,
          ),
          170,
        );
      },
    );

    test('source cap limits normal label budget', () {
      expect(
        TravelPlacePoiLabelPolicy.normalLabelBudgetForZoom(9.99, sourceCap: 3),
        3,
      );

      final normalIds = TravelPlacePoiLabelPolicy.normalLabelableIds(
        <TravelPlacePoiLabelPolicyCandidate>[
          for (var index = 0; index < 5; index++)
            _candidate(
              'poi-$index',
              title: 'POI $index',
              isUserCreated: true,
              sourceIndex: index,
            ),
        ],
        selectedPoiId: null,
        zoom: 12.2,
        sourceCap: 3,
      );

      expect(normalIds, hasLength(3));
    });

    test('selected valid POI gets label outside normal cap', () {
      final selected = _candidate(
        'selected',
        title: 'Selected',
        selected: true,
      );
      final normal = [
        for (var index = 0; index < 10; index++)
          _candidate(
            'normal-$index',
            title: 'Normal $index',
            sourceIndex: index,
          ),
      ];
      final normalIds = TravelPlacePoiLabelPolicy.normalLabelableIds(
        <TravelPlacePoiLabelPolicyCandidate>[selected, ...normal],
        selectedPoiId: selected.id,
        zoom: 16.0,
        sourceCap: 4,
      );

      expect(normalIds, hasLength(4));
      expect(normalIds, isNot(contains(selected.id)));
      expect(
        TravelPlacePoiLabelPolicy.labelModeFor(
          selected,
          enableLabels: true,
          normalLabelIds: normalIds,
        ),
        'selected',
      );
    });

    test('selected valid POI is not duplicated in normal labels', () {
      final selected = _candidate(
        'selected',
        title: 'Selected',
        selected: true,
      );
      final normalIds = TravelPlacePoiLabelPolicy.normalLabelableIds(
        <TravelPlacePoiLabelPolicyCandidate>[
          selected,
          _candidate('normal', title: 'Normal'),
        ],
        selectedPoiId: selected.id,
        zoom: 16.0,
        sourceCap: 300,
      );

      expect(normalIds, {'normal'});
      expect(normalIds, isNot(contains(selected.id)));
    });

    test('invalid titles do not create labels', () {
      for (final title in <String>['', '   ', 'null', 'NULL', ' Null ']) {
        final selected = _candidate(
          'selected-$title',
          title: title,
          selected: true,
        );

        expect(selected.validTitle, isNull);
        expect(
          TravelPlacePoiLabelPolicy.labelModeFor(
            selected,
            enableLabels: true,
            normalLabelIds: const <String>{},
          ),
          'none',
        );
      }
    });

    test('normal label candidates reject blank and literal null titles', () {
      final ids = TravelPlacePoiLabelPolicy.normalLabelableIds(
        <TravelPlacePoiLabelPolicyCandidate>[
          _candidate('valid', title: 'Museum'),
          _candidate('blank', title: '  '),
          _candidate('null-title', title: 'null'),
        ],
        selectedPoiId: null,
        zoom: 16.0,
        sourceCap: 300,
      );

      expect(ids, {'valid'});
    });

    test('priority order is selected, immutable editorial rank, title, id', () {
      final candidates = <TravelPlacePoiLabelPolicyCandidate>[
        _candidate('unknown-z', title: 'Zed', sourceIndex: 0),
        _candidate(
          'supplemental',
          title: 'Supplemental',
          isSupplemental: true,
          sourceIndex: 1,
        ),
        _candidate(
          'ref',
          title: 'Reference',
          isRefBacked: true,
          sourceIndex: 1,
        ),
        _candidate(
          'wishlist',
          title: 'Wishlist',
          isWishlist: true,
          sourceIndex: 1,
        ),
        _candidate(
          'planned',
          title: 'Planned',
          isPlanned: true,
          sourceIndex: 1,
        ),
        _candidate(
          'visited',
          title: 'Visited',
          isVisited: true,
          sourceIndex: 1,
        ),
        _candidate('user', title: 'User', isUserCreated: true, sourceIndex: 1),
        _candidate(
          'selected',
          title: 'Selected',
          selected: true,
          sourceIndex: 1,
        ),
        _candidate('unknown-a', title: 'Alpha', sourceIndex: 0),
      ]..sort(TravelPlacePoiLabelPolicy.compareCandidates);

      expect(candidates.map((candidate) => candidate.id), <String>[
        'selected',
        'unknown-a',
        'unknown-z',
        'planned',
        'ref',
        'supplemental',
        'user',
        'visited',
        'wishlist',
      ]);
    });

    test('normal output is deterministic for the same semantic input', () {
      final candidates = [
        _candidate('b', title: 'Beta', isRefBacked: true, sourceIndex: 1),
        _candidate('a', title: 'Alpha', isRefBacked: true, sourceIndex: 1),
        _candidate('c', title: 'Alpha', isRefBacked: true, sourceIndex: 1),
      ];

      final first = TravelPlacePoiLabelPolicy.normalLabelableIds(
        candidates,
        selectedPoiId: null,
        zoom: 14.0,
        sourceCap: 2,
      );
      final second = TravelPlacePoiLabelPolicy.normalLabelableIds(
        List<TravelPlacePoiLabelPolicyCandidate>.from(candidates),
        selectedPoiId: null,
        zoom: 14.0,
        sourceCap: 2,
      );

      expect(first, second);
      expect(first, {'a', 'c'});
    });

    test('semantic minZoom gates labels before native collision', () {
      final candidates = <TravelPlacePoiLabelPolicyCandidate>[
        _candidate('personal', title: 'Personal', isVisited: true),
        _candidate(
          'landmark',
          title: 'Landmark',
          isPredefined: true,
          sourceIndex: 0,
        ),
        _candidate(
          'curated',
          title: 'Curated',
          isRefBacked: true,
          sourceIndex: CityDisclosureScale.landmarkLabelRankLimit,
        ),
        _candidate(
          'discovery',
          title: 'Discovery',
          isPredefined: true,
          sourceIndex: CityDisclosureScale.curatedLabelRankLimit,
        ),
      ];

      expect(
        TravelPlacePoiLabelPolicy.normalLabelableIds(
          candidates,
          selectedPoiId: null,
          zoom: 12.2,
          sourceCap: 170,
        ),
        {'personal', 'landmark'},
      );
      expect(
        TravelPlacePoiLabelPolicy.normalLabelableIds(
          candidates,
          selectedPoiId: null,
          zoom: 15.99,
          sourceCap: 170,
        ),
        {'personal', 'landmark', 'curated', 'discovery'},
      );
      expect(
        TravelPlacePoiLabelPolicy.normalLabelableIds(
          candidates,
          selectedPoiId: null,
          zoom: 16,
          sourceCap: 170,
        ),
        {'personal', 'landmark', 'curated', 'discovery'},
      );
    });

    test('curated labels use one semantic band before native collision', () {
      final candidates = <TravelPlacePoiLabelPolicyCandidate>[
        for (
          var rank = CityDisclosureScale.landmarkLabelRankLimit;
          rank < CityDisclosureScale.curatedLabelRankLimit;
          rank++
        )
          _candidate(
            'curated-$rank',
            title: 'Curated $rank',
            isPredefined: true,
            sourceIndex: rank,
          ),
      ];

      final before = TravelPlacePoiLabelPolicy.normalLabelableIds(
        candidates,
        selectedPoiId: null,
        zoom: CityDisclosureScale.curatedLabelMinZoom - 0.01,
        sourceCap: 170,
      );
      final early = TravelPlacePoiLabelPolicy.normalLabelableIds(
        candidates,
        selectedPoiId: null,
        zoom: CityDisclosureScale.curatedLabelMinZoom,
        sourceCap: 170,
      );
      final complete = TravelPlacePoiLabelPolicy.normalLabelableIds(
        candidates,
        selectedPoiId: null,
        zoom: 16.0,
        sourceCap: 170,
      );

      expect(before, isEmpty);
      expect(early, hasLength(36));
      expect(complete, hasLength(36));
    });

    test(
      'four non-overlapping discovery POIs are label candidates at close zoom',
      () {
        final ids = TravelPlacePoiLabelPolicy.normalLabelableIds(
          <TravelPlacePoiLabelPolicyCandidate>[
            for (var index = 0; index < 4; index++)
              _candidate(
                'bursa-$index',
                title: 'Bursa place $index',
                isPredefined: true,
                sourceIndex: CityDisclosureScale.curatedLabelRankLimit + index,
              ),
          ],
          selectedPoiId: null,
          zoom: CityDisclosureScale.discoveryLabelMinZoom,
          sourceCap: 170,
        );
        expect(ids, hasLength(4));
      },
    );

    test('persisted DB candidates receive normal City labels by priority', () {
      final ids = TravelPlacePoiLabelPolicy.normalLabelableIds(
        <TravelPlacePoiLabelPolicyCandidate>[
          _candidate('db-provider', title: 'Persisted provider POI'),
          _candidate('visited', title: 'My visit', isVisited: true),
        ],
        selectedPoiId: null,
        zoom: 16,
        sourceCap: 300,
      );

      expect(ids, {'db-provider', 'visited'});
    });
  });
}

TravelPlacePoiLabelPolicyCandidate _candidate(
  String id, {
  String title = 'POI',
  bool selected = false,
  bool isUserCreated = false,
  bool isVisited = false,
  bool isPlanned = false,
  bool isWishlist = false,
  bool isRefBacked = false,
  bool isSupplemental = false,
  bool isPredefined = false,
  int sourceIndex = 0,
}) {
  return TravelPlacePoiLabelPolicyCandidate(
    id: id,
    title: title,
    selected: selected,
    isUserCreated: isUserCreated,
    isVisited: isVisited,
    isPlanned: isPlanned,
    isWishlist: isWishlist,
    isRefBacked: isRefBacked,
    isSupplemental: isSupplemental,
    isPredefined: isPredefined,
    sourceIndex: sourceIndex,
  );
}
