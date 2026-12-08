import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/globe/application/atlas_country_summary_service.dart';

void main() {
  group('AtlasCountrySummaryService', () {
    late AppDatabase db;
    late AtlasCountrySummaryService service;
    late Directory tempDir;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      service = AtlasCountrySummaryService(db);
      tempDir = Directory(
        '.dart_tool/test_artifacts/atlas_country_summary_service',
      );
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
      await tempDir.create(recursive: true);
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    test(
      'counts linked memories, destinations, POIs and encodes thumbnail',
      () async {
        final thumb = File('${tempDir.path}/turkey-thumb.jpg');
        await thumb.writeAsBytes(<int>[1, 2, 3, 4, 5]);
        await _seedCountrySummaryFixture(db, thumbnailPath: thumb.path);

        final summary = await service.fetchCountrySummary('TR');

        expect(summary, isNotNull);
        expect(summary!.countryId, 'TR');
        expect(summary.status, 'visited');
        expect(summary.memoryCount, 2);
        expect(summary.locationCount, 2);
        expect(summary.placeCount, 2);
        expect(summary.representativeTitle, 'Istanbul morning');
        expect(summary.imageDataUrl, startsWith('data:image/jpeg;base64,'));
        expect(summary.imageDataUrl, isNot(contains(thumb.path)));
      },
    );

    test('text-only memories without country linkage are excluded', () async {
      await _seedCountrySummaryFixture(db);
      expect((await service.fetchCountrySummary('TR'))!.memoryCount, 2);
    });

    test('ISO-only fallback returns a graceful empty summary', () async {
      await db.customStatement('''INSERT INTO geo_entity_user_relations(
             subject_kind,subject_id,is_favorite,is_planned,updated_at)
           VALUES('country','FR',0,1,1)''');

      final summary = await service.fetchCountrySummary('FR');
      expect(summary, isNotNull);
      // With no mounted VNext catalog, an ISO2 snapshot cannot be joined to a
      // stable country identity. The fallback must not guess that FR is the
      // relation subject id.
      expect(summary!.status, 'default');
      expect(summary.memoryCount, 0);
      expect(summary.locationCount, 0);
      expect(summary.placeCount, 0);
      expect(summary.imageDataUrl, isNull);
    });
  });
}

Future<void> _seedCountrySummaryFixture(
  AppDatabase db, {
  String? thumbnailPath,
}) async {
  final now = DateTime(2026, 5, 12, 10).millisecondsSinceEpoch;
  final older = DateTime(2026, 5, 10, 10).millisecondsSinceEpoch;
  final textOnlyDate = DateTime(2026, 5, 14, 10).millisecondsSinceEpoch;

  for (final row in <(String, String, int)>[
    ('linked-istanbul', 'Istanbul morning', now),
    ('linked-ankara', 'Museum note', older),
    ('text-only', 'Text only country note', textOnlyDate),
  ]) {
    await db.customStatement(
      'INSERT INTO memory_entries(id,title,entry_date_time) VALUES(?,?,?)',
      [row.$1, row.$2, row.$3],
    );
  }
  for (final row in <List<Object?>>[
    [
      'linked-istanbul',
      'poi:hagia',
      'dest:istanbul',
      'TR',
      'Hagia Sophia',
      41.0,
      28.9,
      'historic',
    ],
    [
      'linked-ankara',
      'poi:museum',
      'dest:ankara',
      'TR',
      'Museum',
      39.9,
      32.8,
      'museum',
    ],
  ]) {
    await db.customStatement('''INSERT INTO memory_geo_links(
           memory_id,reference_poi_stable_id,destination_stable_id,country_iso2,
           snapshot_name,snapshot_lat,snapshot_lon,snapshot_category_key)
         VALUES(?,?,?,?,?,?,?,?)''', row);
  }
  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'photo-istanbul',
          memoryEntryId: 'linked-istanbul',
          localPath:
              '.dart_tool/test_artifacts/full-size-should-not-be-used.jpg',
          thumbnailPath: Value(thumbnailPath),
          createdAt: now,
        ),
      );
}
