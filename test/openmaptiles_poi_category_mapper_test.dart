import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/poi/openmaptiles_poi_category_mapper.dart';
import 'package:travel_archive/core/poi/poi_category_catalog.dart';

void main() {
  test(
    'representative OpenMapTiles values cover the complete app taxonomy',
    () {
      const representative = <String, Map<String, Object>>{
        PoiCategoryCatalog.historicSite: {'subclass': 'battlefield'},
        PoiCategoryCatalog.archaeologicalSite: {'subclass': 'ruins'},
        PoiCategoryCatalog.monument: {'class': 'memorial'},
        PoiCategoryCatalog.castle: {'class': 'castle'},
        PoiCategoryCatalog.heritageSite: {'kind': 'unesco'},
        PoiCategoryCatalog.museum: {'class': 'museum'},
        PoiCategoryCatalog.artsCulture: {'class': 'art_gallery'},
        PoiCategoryCatalog.theatre: {'subclass': 'opera'},
        PoiCategoryCatalog.religious: {'subclass': 'mosque'},
        PoiCategoryCatalog.naturalSite: {'class': 'zoo'},
        PoiCategoryCatalog.park: {'class': 'park'},
        PoiCategoryCatalog.viewpoint: {'subclass': 'viewpoint'},
        PoiCategoryCatalog.publicSquare: {'subclass': 'plaza'},
        PoiCategoryCatalog.landmark: {'class': 'town_hall'},
        PoiCategoryCatalog.market: {'class': 'shop'},
        PoiCategoryCatalog.food: {'class': 'fast_food'},
        PoiCategoryCatalog.activity: {'class': 'stadium'},
        PoiCategoryCatalog.other: {'class': 'hospital'},
      };

      expect(representative.keys.toSet(), PoiCategoryCatalog.keySet);
      for (final entry in representative.entries) {
        expect(
          OpenMapTilesPoiCategoryMapper.fromProperties(entry.value),
          entry.key,
          reason: '${entry.value} should map to ${entry.key}',
        );
      }
    },
  );

  test('specific semantic values win over broad OpenMapTiles classes', () {
    expect(
      OpenMapTilesPoiCategoryMapper.fromValues(
        poiClass: 'attraction',
        subclass: 'viewpoint',
      ),
      PoiCategoryCatalog.viewpoint,
    );
    expect(
      OpenMapTilesPoiCategoryMapper.fromValues(
        poiClass: 'castle',
        subclass: 'ruins',
      ),
      PoiCategoryCatalog.castle,
    );
    expect(
      OpenMapTilesPoiCategoryMapper.fromValues(
        poiClass: 'shop',
        subclass: 'bakery',
      ),
      PoiCategoryCatalog.food,
    );
    expect(
      OpenMapTilesPoiCategoryMapper.fromValues(
        poiClass: 'office',
        subclass: 'religion',
      ),
      PoiCategoryCatalog.religious,
    );
  });

  test('compatible CSV kind values are normalized without fuzzy matching', () {
    expect(
      OpenMapTilesPoiCategoryMapper.fromValues(
        kind: 'interesting_places, world-heritage, church',
      ),
      PoiCategoryCatalog.heritageSite,
    );
    expect(
      OpenMapTilesPoiCategoryMapper.fromValues(subclass: 'parking'),
      PoiCategoryCatalog.other,
    );
    expect(
      OpenMapTilesPoiCategoryMapper.fromValues(),
      PoiCategoryCatalog.other,
    );
  });
}
