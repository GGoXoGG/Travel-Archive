import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';

void main() {
  test('clean first-production database is V1 user truth only', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').getSingle();

    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name",
        )
        .get();
    final tables = rows.map((row) => row.read<String>('name')).toSet();

    expect(db.schemaVersion, 1);
    expect(
      tables,
      containsAll(<String>{
        'memory_entries',
        'memory_drafts',
        'photos',
        'trips',
        'geo_entity_user_relations',
        'user_pois',
        'memory_geo_links',
        'memory_draft_geo_links',
        'offline_destination_regions_vnext',
        'patch5_visit_records',
      }),
    );
    expect(
      tables.intersection(<String>{
        'countries',
        'travel_places',
        'pois',
        'nearby_cache',
        'travel_place_localized_names',
        'poi_localized_names',
        'poi_localized_contents',
      }),
      isEmpty,
    );
  });

  test('memory snapshot remains readable without a catalog row', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').getSingle();

    await db.customStatement(
      'INSERT INTO memory_entries(id,entry_date_time) VALUES (?,?)',
      <Object?>['memory-1', DateTime(2026, 1, 1).millisecondsSinceEpoch],
    );
    await db.customStatement(
      '''
      INSERT INTO memory_geo_links(
        memory_id,reference_poi_stable_id,destination_stable_id,country_iso2,
        snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key
      ) VALUES (?,?,?,?,?,?,?,?)
    ''',
      <Object?>[
        'memory-1',
        'poi:stable:hagia-sophia',
        'destination:stable:istanbul',
        'TR',
        'Ayasofya',
        41.0086,
        28.9802,
        'historic',
      ],
    );

    final row = await db
        .customSelect(
          "SELECT reference_poi_stable_id,destination_stable_id,country_iso2,snapshot_name "
          "FROM memory_geo_links WHERE memory_id='memory-1'",
        )
        .getSingle();
    expect(
      row.read<String>('reference_poi_stable_id'),
      'poi:stable:hagia-sophia',
    );
    expect(
      row.read<String>('destination_stable_id'),
      'destination:stable:istanbul',
    );
    expect(row.read<String>('country_iso2'), 'TR');
    expect(row.read<String>('snapshot_name'), 'Ayasofya');
  });
}
