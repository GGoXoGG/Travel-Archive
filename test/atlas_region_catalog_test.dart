import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/geography/vnext/atlas_region_catalog.dart';
import 'package:travel_archive/core/geography/vnext/geo_db_worker.dart';
import 'package:travel_archive/core/geography/vnext/geo_entity_repository.dart';
import 'package:travel_archive/core/geography/vnext/geo_models.dart';
import 'package:travel_archive/core/geography/vnext/geo_package_manager.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  test('Greenland resolves as a localized Atlas route target', () {
    final greenland = AtlasRegionCatalog.resolve('gl', locale: 'tr');

    expect(greenland, isNotNull);
    expect(greenland!.stableId, 'country:GL');
    expect(greenland.iso2, 'GL');
    expect(greenland.name, 'Grönland');
    expect(greenland.lat, closeTo(74.1476, 0.0001));
    expect(greenland.lon, closeTo(-41.0315, 0.0001));
  });

  test('Atlas-only regions never duplicate core statistical countries', () {
    const core = <GeoCountry>[
      GeoCountry('country:GL', 'GL', 'Greenland', 74, -41, 1),
      GeoCountry('country:TR', 'TR', 'Türkiye', 39, 35, 2),
    ];

    final missing = AtlasRegionCatalog.missingFrom(core, locale: 'en');

    expect(missing, isNotEmpty);
    expect(missing.where((country) => country.iso2 == 'GL'), isEmpty);
    expect(
      missing.map((country) => country.iso2).toSet().length,
      missing.length,
    );
  });

  test('unknown codes are not fabricated', () {
    expect(AtlasRegionCatalog.resolve('ZZ', locale: 'en'), isNull);
  });

  test('shipped 206-country catalog covers every Atlas surface', () {
    final db = sqlite.sqlite3.open(
      'android/geo_seed/src/main/assets/geo_core.db',
      mode: sqlite.OpenMode.readOnly,
    );
    try {
      final rows = db.select(
        'SELECT stable_id,iso2,center_lat,center_lon,display_rank FROM countries',
      );
      final core = <GeoCountry>[
        for (final row in rows)
          GeoCountry(
            row['stable_id'] as String,
            row['iso2'] as String,
            row['iso2'] as String,
            (row['center_lat'] as num).toDouble(),
            (row['center_lon'] as num).toDouble(),
            (row['display_rank'] as num).toInt(),
          ),
      ];
      final atlasOnly = AtlasRegionCatalog.missingFrom(core, locale: 'en');

      expect(core, hasLength(206));
      expect(atlasOnly, isEmpty);
    } finally {
      db.close();
    }
  });

  test('repository exposes a core-backed Atlas country exactly once', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final worker = await GeoDbWorker.open(
      corePath: 'android/geo_seed/src/main/assets/geo_core.db',
      englishLocalePath: 'android/geo_seed/src/main/assets/geo_locale_en.db',
      currentLocalePath:
          'android/geo_locale_tr/src/main/assets/geo_locale_tr.db',
    );
    final repository = GeoEntityRepository(
      activation: GeoPackageActivation(
        worker: worker,
        locale: 'tr',
        catalogRevision: 'test',
        buildId: 'test',
        generation: 1,
      ),
      userStore: UserGeoStore(db),
    );
    try {
      final statisticalCountries = await repository.countries();
      final atlasCountries = await repository.atlasCountries();
      final antarctica = await repository.country('AQ');
      final destinations = await repository.destinations('AQ');
      final pois = await repository.poisForCountry('AQ');

      expect(
        statisticalCountries.where((country) => country.id == 'AQ'),
        hasLength(1),
      );
      expect(
        atlasCountries.where((country) => country.id == 'AQ'),
        hasLength(1),
      );
      expect(antarctica?.name, 'Antarktika');
      expect(antarctica?.status, 'default');
      expect(destinations, isEmpty);
      expect(pois, isEmpty);
    } finally {
      await worker.close();
      await db.close();
    }
  });
}
