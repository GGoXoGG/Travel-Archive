import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/style/city_disclosure_scale.dart';
import 'package:travel_archive/core/map_engine/style/city_poi_disclosure_policy.dart';

void main() {
  group('CityPoiDisclosurePolicy', () {
    test('editorial ordering is hero above curated above discovery', () {
      final hero = CityPoiDisclosurePolicy.effectivePriority(
        sourceIndex: 0,
        editorialClass: CityPoiSemanticClass.hero,
      );
      final curated = CityPoiDisclosurePolicy.effectivePriority(
        sourceIndex: CityDisclosureScale.landmarkLabelRankLimit,
        editorialClass: CityPoiSemanticClass.curated,
      );
      final discovery = CityPoiDisclosurePolicy.effectivePriority(
        sourceIndex: CityDisclosureScale.curatedLabelRankLimit,
        editorialClass: CityPoiSemanticClass.discovery,
      );
      expect(hero, greaterThan(curated));
      expect(curated, greaterThan(discovery));
    });

    test('personal state is a bounded bonus and selected is required', () {
      int priority(CityPoiUserState state, {bool selected = false}) =>
          CityPoiDisclosurePolicy.effectivePriority(
            sourceIndex: 100,
            editorialClass: CityPoiSemanticClass.discovery,
            userState: state,
            selected: selected,
          );

      expect(
        priority(CityPoiUserState.visited),
        greaterThan(priority(CityPoiUserState.planned)),
      );
      expect(
        priority(CityPoiUserState.planned),
        greaterThanOrEqualTo(priority(CityPoiUserState.wishlist)),
      );
      expect(
        priority(CityPoiUserState.wishlist),
        greaterThan(priority(CityPoiUserState.normal)),
      );
      expect(
        priority(CityPoiUserState.visited),
        lessThan(priority(CityPoiUserState.normal, selected: true)),
      );
    });

    test('explicit filter strongly promotes a low-tier match', () {
      final ordinaryHero = CityPoiDisclosurePolicy.effectivePriority(
        sourceIndex: 0,
        editorialClass: CityPoiSemanticClass.hero,
      );
      final filteredDiscovery = CityPoiDisclosurePolicy.effectivePriority(
        sourceIndex: 150,
        editorialClass: CityPoiSemanticClass.discovery,
        filterMatch: true,
      );
      expect(filteredDiscovery, greaterThan(ordinaryHero));
      expect(
        CityPoiDisclosurePolicy.effectiveClass(
          editorialClass: CityPoiSemanticClass.discovery,
          filterMatch: true,
        ),
        CityPoiSemanticClass.hero,
      );
    });

    test('total City count is absent from disclosure inputs', () {
      final sparse = CityPoiDisclosurePolicy.effectivePriority(
        sourceIndex: 20,
        editorialClass: CityPoiSemanticClass.curated,
      );
      final dispersed = CityPoiDisclosurePolicy.effectivePriority(
        sourceIndex: 20,
        editorialClass: CityPoiSemanticClass.curated,
      );
      expect(dispersed, sparse);
    });

    test(
      'visited discovery keeps immutable class and receives one bounded bonus',
      () {
        const rank = 120;
        final editorialClass = CityPoiDisclosurePolicy.editorialClassForRank(
          rank,
        );
        final normal = CityPoiDisclosurePolicy.effectivePriority(
          editorialRank: rank,
          editorialClass: editorialClass,
        );
        final visited = CityPoiDisclosurePolicy.effectivePriority(
          editorialRank: rank,
          editorialClass: editorialClass,
          userState: CityPoiUserState.visited,
        );
        expect(editorialClass, CityPoiSemanticClass.discovery);
        expect(
          CityPoiDisclosurePolicy.effectiveClass(
            editorialClass: editorialClass,
            userState: CityPoiUserState.visited,
          ),
          CityPoiSemanticClass.discovery,
        );
        expect(visited, greaterThan(normal));
        expect(visited - normal, lessThan(20000));
      },
    );

    test('every rank can compete for an unclustered marker from overview', () {
      for (final semanticClass in CityPoiSemanticClass.values) {
        expect(
          CityPoiDisclosurePolicy.isMarkerEligible(
            semanticClass: semanticClass,
            zoom: CityDisclosureScale.overviewSignalMinZoom,
          ),
          isTrue,
        );
        expect(
          CityPoiDisclosurePolicy.isMarkerEligible(
            semanticClass: semanticClass,
            zoom: CityDisclosureScale.overviewSignalMinZoom - 0.01,
          ),
          isFalse,
        );
        expect(
          CityPoiDisclosurePolicy.isMarkerEligible(
            semanticClass: semanticClass,
            zoom: double.nan,
          ),
          isFalse,
        );
      }
    });
  });
}
