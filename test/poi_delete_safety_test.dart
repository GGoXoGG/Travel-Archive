import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/features/poi/application/poi_reversibility_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('POI delete safety on VNext ownership', () {
    late AppDatabase database;
    late PoiReversibilityService service;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      service = PoiReversibilityService(
        database: database,
        operations: Patch5OperationStore(database),
        statusPropagation: StatusPropagationService(database: database),
      );
    });

    tearDown(() async => database.close());

    test('trashing a user POI preserves memory snapshot and photos', () async {
      await database.customStatement(
        '''INSERT INTO user_pois(
             id,stable_id,destination_stable_id,country_iso2,name,lat,lon,
             category_key,created_at,updated_at)
           VALUES(?,?,?,?,?,?,?,?,?,?)''',
        [
          'user-poi',
          'user:user-poi',
          'dest:istanbul',
          'TR',
          'My place',
          41.0,
          29.0,
          'other',
          1,
          1,
        ],
      );
      await database.customStatement(
        'INSERT INTO memory_entries(id,entry_date_time) VALUES(?,?)',
        ['memory-1', 1],
      );
      await database.customStatement(
        '''INSERT INTO memory_geo_links(
             memory_id,user_poi_id,destination_stable_id,country_iso2,
             snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
           VALUES(?,?,?,?,?,?,?,?)''',
        [
          'memory-1',
          'user-poi',
          'dest:istanbul',
          'TR',
          'My place',
          41.0,
          29.0,
          'other',
        ],
      );
      await database.customStatement(
        '''INSERT INTO photos(id,memory_entry_id,local_path,created_at)
           VALUES('photo-1','memory-1','/photos/photo-1.jpg',2)''',
      );

      final result = await service.moveUserPoiToTrash('user-poi');
      expect(result, isA<OperationSuccess<TrashedUserPoi>>());

      expect(
        await database
            .customSelect("SELECT 1 FROM user_pois WHERE id='user-poi'")
            .get(),
        isEmpty,
      );
      final link = await database
          .customSelect(
            "SELECT user_poi_id,snapshot_name FROM memory_geo_links WHERE memory_id='memory-1'",
          )
          .getSingle();
      expect(link.readNullable<String>('user_poi_id'), isNull);
      expect(link.read<String>('snapshot_name'), 'My place');
      expect(
        await database
            .customSelect("SELECT 1 FROM photos WHERE id='photo-1'")
            .get(),
        hasLength(1),
      );
    });

    test(
      'reference POIs can never enter destructive user-POI trash flow',
      () async {
        final result = await service.moveUserPoiToTrash('poi:reference');
        expect(result, isA<OperationRejected<TrashedUserPoi>>());
        expect(
          await database
              .customSelect(
                "SELECT 1 FROM sqlite_master WHERE type='table' AND name='pois'",
              )
              .get(),
          isEmpty,
        );
      },
    );
  });
}
