import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/gallery_service.dart';

void main() {
  group('GalleryService VNext user truth', () {
    late AppDatabase db;
    late GalleryService service;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      service = GalleryService(db);
      await _seedGalleryFixture(db);
    });

    tearDown(() async => db.close());

    test(
      'destination filter returns photos linked by stable destination id',
      () async {
        final page = await service.getPhotos(
          filter: const GalleryFilterState(placeId: 'dest:istanbul'),
        );
        expect(page.photos.map((photo) => photo.photoId), ['photo-city']);
        expect(page.photos.single.placeId, 'dest:istanbul');
      },
    );

    test(
      'selected POI filter uses snapshot title without catalog availability',
      () async {
        final option = await service.resolveSelectedFilter(
          const GalleryFilterState(poiId: 'poi:museum'),
        );
        expect(option, isNotNull);
        expect(option!.id, 'poi:museum');
        expect(option.title, 'Museum');
        expect(option.count, 1);
      },
    );

    test('filter options retain stable geography identities', () async {
      final countries = await service.getFilterOptions(
        GalleryFilterType.country,
      );
      final places = await service.getFilterOptions(GalleryFilterType.place);
      final pois = await service.getFilterOptions(GalleryFilterType.poi);

      expect(countries.single.countryId, 'TR');
      expect(places.single.id, 'dest:istanbul');
      expect(pois.single.placeId, 'dest:istanbul');
      expect(pois.single.countryId, 'TR');
    });

    test(
      'target photo can be resolved outside the current gallery page',
      () async {
        final photo = await service.getPhotoById('photo-city');
        expect(photo, isNotNull);
        expect(photo!.memoryId, 'memory-city');
        expect(photo.poiName, 'Museum');
        expect(photo.placeId, 'dest:istanbul');
      },
    );
  });
}

Future<void> _seedGalleryFixture(AppDatabase db) async {
  final memoryDate = DateTime(2024, 5, 19, 12).millisecondsSinceEpoch;
  await db.customStatement(
    'INSERT INTO memory_entries(id,title,entry_date_time) VALUES(?,?,?)',
    ['memory-city', 'City memory', memoryDate],
  );
  await db.customStatement(
    '''INSERT INTO memory_geo_links(
         memory_id,reference_poi_stable_id,destination_stable_id,country_iso2,
         snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
       VALUES(?,?,?,?,?,?,?,?)''',
    [
      'memory-city',
      'poi:museum',
      'dest:istanbul',
      'TR',
      'Museum',
      41.01,
      29.01,
      'museum',
    ],
  );
  await db.customStatement(
    'INSERT INTO photos(id,memory_entry_id,local_path,created_at) VALUES(?,?,?,?)',
    ['photo-city', 'memory-city', '/tmp/photo-city.jpg', memoryDate],
  );
}
