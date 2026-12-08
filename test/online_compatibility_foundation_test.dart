import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/database/database_files.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';
import 'package:travel_archive/core/services/backup_service.dart';
import 'package:travel_archive/core/services/restore_service.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/core/utils/id_generator.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:uuid/uuid.dart';

import 'support/vnext_geo_package_fixture.dart';

const _fixtureRoot = 'test/fixtures/public_release_v1';
const _logicalTables = [
  'trips',
  'memory_entries',
  'photos',
  'user_pois',
  'memory_geo_links',
  'geo_entity_user_relations',
  'patch5_visit_records',
  'travel_book_projects',
  'travel_book_memory_selections',
  'travel_book_pages',
];

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('$_fixtureRoot/$name.json').readAsStringSync())
        as Map<String, dynamic>;

Future<Directory> _directory() async {
  final dir = await Directory.systemTemp.createTemp('online_foundation_');
  addTearDown(() => dir.delete(recursive: true));
  return dir;
}

AppDatabase _database(Directory dir) {
  final db = AppDatabase.forTesting(
    NativeDatabase(File(p.join(dir.path, AppDatabaseFiles.sqliteFileName))),
  );
  addTearDown(db.close);
  return db;
}

// Frozen data is inserted independently of the current companion definitions.
// This is deliberately reusable when the live schema advances beyond V1.
Future<void> _seed(
  AppDatabase db,
  Directory dir, {
  bool otherIds = false,
}) async {
  var json = File('$_fixtureRoot/user_graph.json').readAsStringSync();
  if (otherIds) {
    for (final id in (_fixture('user_graph')['ids'] as Map).values) {
      json = json.replaceAll(id as String, IdGenerator.uuid());
    }
  }
  final rows =
      (jsonDecode(json.replaceAll('@ROOT@', dir.path)) as Map)['rows'] as Map;
  for (final folder in ['photos', 'thumbs']) {
    await Directory(p.join(dir.path, folder)).create(recursive: true);
    await File(
      p.join(dir.path, folder, 'original.jpg'),
    ).writeAsString('$folder fixture bytes');
  }
  for (final entry in rows.entries) {
    for (final raw in entry.value as List) {
      final row = raw as Map;
      await db.customStatement(
        'INSERT INTO ${entry.key} (${row.keys.join(',')}) VALUES (${List.filled(row.length, '?').join(',')})',
        row.values.cast<Object?>().toList(),
      );
    }
  }
}

Future<List<Map<String, Object?>>> _schema(AppDatabase db) async =>
    (await db
            .customSelect(
              "SELECT type,name,tbl_name,sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY type,name",
            )
            .get())
        .map((r) => r.data)
        .toList();

Future<Map<String, List<Map<String, Object?>>>> _logicalGraph(
  AppDatabase db,
) async {
  final graph = <String, List<Map<String, Object?>>>{};
  for (final table in _logicalTables) {
    final rows = await db.customSelect('SELECT * FROM $table').get();
    graph[table] = rows.map((row) {
      final value = Map<String, Object?>.from(row.data);
      // Locators are expected to change across device roots, identities are not.
      value.remove('local_path');
      value.remove('thumbnail_path');
      if (table == 'travel_book_pages') {
        final spec = jsonDecode(value['spec_json']! as String) as Map;
        spec.remove('localPath');
        value['spec_json'] = jsonEncode(spec);
      }
      return value;
    }).toList();
  }
  return graph;
}

class _NoNetwork extends HttpOverrides {
  int attempts = 0;
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw StateError('Foundation operations must remain offline');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Independent file executors intentionally model separate devices.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.path,
      );
  setUp(() {
    final previous = HttpOverrides.current;
    final offline = _NoNetwork();
    HttpOverrides.global = offline;
    addTearDown(() {
      HttpOverrides.global = previous;
      expect(offline.attempts, 0, reason: 'No user-data HTTP dependency');
    });
  });

  test(
    'public V1 snapshot is immutable and covers generated and raw schema',
    () async {
      final file = File('$_fixtureRoot/schema.json');
      final expected = File(
        '$_fixtureRoot/schema.sha256',
      ).readAsStringSync().split(' ').first;
      expect(sha256.convert(file.readAsBytesSync()).toString(), expected);
      final schema = _fixture('schema');
      expect(schema['schemaVersion'], 1);
      expect(
        (schema['objects'] as List).where((o) => o['type'] == 'table'),
        hasLength(19),
      );
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      if (AppDatabase.currentSchemaVersion == 1) {
        expect(
          await _schema(db),
          schema['objects'],
          reason: 'V1 must never change in place. Add a versioned migration.',
        );
      }
    },
  );

  for (final populated in [false, true]) {
    test(
      'frozen V1 ${populated ? 'connected graph' : 'empty install'} opens through current migration',
      () async {
        final dir = await _directory();
        final file = File(p.join(dir.path, AppDatabaseFiles.sqliteFileName));
        final raw = sqlite.sqlite3.open(file.path);
        final schema = _fixture('schema');
        // Tables before indexes; do not use current onCreate to manufacture history.
        for (final type in ['table', 'index', 'view', 'trigger']) {
          for (final object in schema['objects'] as List) {
            if (object['type'] == type) raw.execute(object['sql'] as String);
          }
        }
        if (populated) {
          final rows = _fixture('user_graph')['rows'] as Map;
          for (final entry in rows.entries) {
            for (final row in entry.value as List) {
              final data = row as Map;
              raw.execute(
                'INSERT INTO ${entry.key} (${data.keys.join(',')}) VALUES (${List.filled(data.length, '?').join(',')})',
                data.values.toList(),
              );
            }
          }
        }
        final before = <String, List<Map<String, Object?>>>{
          for (final table
              in (_fixture('user_graph')['rows'] as Map).keys.cast<String>())
            table: raw
                .select('SELECT * FROM $table')
                .map((r) => Map<String, Object?>.from(r))
                .toList(),
        };
        raw.execute('PRAGMA user_version=1');
        raw.close();
        final db = _database(dir);
        final fresh = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(fresh.close);
        expect(await _schema(db), await _schema(fresh));
        expect(
          (await db.customSelect('PRAGMA user_version').getSingle())
              .data
              .values
              .single,
          AppDatabase.currentSchemaVersion,
        );
        expect(
          await db.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
        expect(
          (await db.customSelect('PRAGMA integrity_check').getSingle())
              .data
              .values
              .single,
          'ok',
        );
        for (final entry in before.entries) {
          final after =
              (await db.customSelect('SELECT * FROM ${entry.key}').get())
                  .map((r) => r.data)
                  .toList();
          // Future additive columns are allowed; every historical value survives.
          expect(after.length, entry.value.length);
          for (var i = 0; i < after.length; i++) {
            expect({
              for (final key in entry.value[i].keys) key: after[i][key],
            }, entry.value[i]);
          }
        }
      },
    );
  }

  test(
    'local UUID generation is unique and core DAO updates preserve identity',
    () async {
      final ids = List.generate(2000, (_) => IdGenerator.uuid());
      expect(ids.toSet(), hasLength(ids.length));
      expect(
        ids.every((id) => Uuid.isValidUUID(fromString: id) && id[14] == '4'),
        isTrue,
      );
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      for (var i = 0; i < 50; i++) {
        final trip = ids[i * 3];
        final memory = ids[i * 3 + 1];
        final photo = ids[i * 3 + 2];
        await db.tripDao.insertTrip(
          TripsCompanion.insert(id: trip, title: 'Before', createdAt: 1),
        );
        await db.memoryDao.insertMemory(
          MemoryEntriesCompanion.insert(
            id: memory,
            tripId: Value(trip),
            entryDateTime: 1,
          ),
        );
        await db.memoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: photo,
            memoryEntryId: memory,
            localPath: '/local/$photo.jpg',
            createdAt: 1,
          ),
        );
        await db.tripDao.updateTrip(
          trip,
          const TripsCompanion(title: Value('After')),
        );
        await db.memoryDao.updateMemory(
          memory,
          const MemoryEntriesCompanion(note: Value('After')),
        );
        expect((await db.tripDao.getTrip(trip))!.id, trip);
        expect((await db.memoryDao.getMemory(memory)).id, memory);
        expect(
          (await db.select(db.photos).get()).any(
            (r) => r.id == photo && r.memoryEntryId == memory,
          ),
          isTrue,
        );
      }
      // Books/pages use the same caller-generated UUID contract as trips.
      final domainIds = <String>{};
      for (var i = 0; i < 30; i++) {
        final bookId = IdGenerator.uuid();
        final pageId = IdGenerator.uuid();
        domainIds.addAll([bookId, pageId]);
        await db.travelBookDao.insertProject(
          TravelBookProjectsCompanion.insert(
            id: bookId,
            title: 'Book',
            themeId: 'modernMagazine',
            localeTag: 'en',
            createdAt: 1,
            updatedAt: 1,
          ),
        );
        await db.travelBookDao.insertPages([
          TravelBookPagesCompanion.insert(
            id: pageId,
            projectId: bookId,
            pageNumber: 1,
            pageKind: 'memory',
            templateId: 'photoStory',
            specJson: '{}',
            createdAt: 1,
            updatedAt: 1,
          ),
        ]);
        await db.travelBookDao.updateProject(
          bookId,
          const TravelBookProjectsCompanion(
            title: Value('Edited'),
            updatedAt: Value(2),
          ),
        );
        await db.travelBookDao.updatePage(
          pageId,
          const TravelBookPagesCompanion(
            specJson: Value('{"edited":true}'),
            updatedAt: Value(2),
          ),
        );
        await StatusPropagationService(database: db).setManualCountryVisited(
          countryStableId: 'country:fixture:$i',
          countryIso2: 'TR',
          visited: true,
        );
      }
      final visits = await db
          .customSelect('SELECT id FROM patch5_visit_records')
          .get();
      domainIds.addAll(visits.map((r) => r.read<String>('id')));
      expect(visits, hasLength(30));
      expect(domainIds, hasLength(90));
      expect(domainIds.every((id) => Uuid.isValidUUID(fromString: id)), isTrue);
      for (final table in ['travel_book_projects', 'travel_book_pages']) {
        final rows = await db
            .customSelect('SELECT id,updated_at FROM $table')
            .get();
        expect(rows, hasLength(30));
        expect(
          rows.every(
            (r) =>
                domainIds.contains(r.read<String>('id')) &&
                r.read<int>('updated_at') == 2,
          ),
          isTrue,
        );
      }
      final poi = await UserGeoStore(db).createUserPoi(
        destinationStableId: 'destination:fixture',
        countryIso2: 'TR',
        name: 'Name',
        lat: 41,
        lon: 29,
        categoryKey: 'museum',
      );
      expect(Uuid.isValidUUID(fromString: poi.id), isTrue);
      expect(poi.stableId, 'user:${poi.id}');
    },
  );

  for (final populatedTarget in [false, true]) {
    test(
      'encrypted additive round trip preserves UUID graph; populated=$populatedTarget',
      () async {
        final sourceDir = await _directory();
        final targetDir = await _directory();
        final source = _database(sourceDir);
        final target = _database(targetDir);
        await _seed(source, sourceDir);
        final before = await _logicalGraph(source);
        if (populatedTarget) await _seed(target, targetDir, otherIds: true);
        final archive = await BackupService(
          database: source,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
          appVersionProvider: () async => 'foundation-test',
        ).exportEncryptedBackup(password: 'portable identity password');
        expect(archive.success, isTrue, reason: archive.error);
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );
        for (var repeat = 0; repeat < 2; repeat++) {
          final prepared = await restore.prepareBackup(
            archive.filePath!,
            password: 'portable identity password',
          );
          try {
            final result = await restore.mergePreparedBackup(
              prepared,
              database: target,
            );
            expect(result.success, isTrue, reason: result.error);
          } finally {
            await prepared.dispose();
          }
          final after = await _logicalGraph(target);
          for (final table in _logicalTables) {
            expect(
              after[table],
              containsAll(before[table]!),
              reason: '$table IDs, relationships and content survive',
            );
            expect(
              after[table],
              hasLength(populatedTarget ? 2 : 1),
              reason:
                  '$table distinct UUIDs must not collapse; repeat must not clone',
            );
          }
          expect(
            await target.customSelect('PRAGMA foreign_key_check').get(),
            isEmpty,
          );
        }
        final photos = await target.select(target.photos).get();
        for (final photo in photos) {
          expect(photo.localPath, startsWith(targetDir.path));
          expect(
            await File(photo.localPath).readAsString(),
            'photos fixture bytes',
          );
        }
      },
    );
  }

  test(
    'replacement restore preserves every durable UUID and local registry',
    () async {
      final sourceDir = await _directory();
      final targetDir = await _directory();
      final source = _database(sourceDir);
      await _seed(source, sourceDir);
      final before = await _logicalGraph(source);
      final archive = await BackupService(
        database: source,
        documentsDirectoryProvider: () async => sourceDir,
        temporaryDirectoryProvider: () async => sourceDir,
        appVersionProvider: () async => 'foundation-test',
      ).exportBackup();
      expect(archive.success, isTrue, reason: archive.error);
      final result = await RestoreService(
        documentsDirectoryProvider: () async => targetDir,
        temporaryDirectoryProvider: () async => targetDir,
      ).restoreBackup(archive.filePath!);
      expect(result.success, isTrue, reason: result.error);
      final target = _database(targetDir);
      expect(await _logicalGraph(target), before);
      for (final table in ['patch5_media_assets', 'patch5_media_derivatives']) {
        final a = await source
            .customSelect('SELECT id FROM $table ORDER BY id')
            .get();
        final b = await target
            .customSelect('SELECT id FROM $table ORDER BY id')
            .get();
        expect(b.map((r) => r.data).toList(), a.map((r) => r.data).toList());
      }
      expect(
        await target.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    },
  );

  test(
    'same-parent UUID photos, visits and pages survive byte/date/page-number dedup',
    () async {
      final sourceDir = await _directory();
      final targetDir = await _directory();
      final source = _database(sourceDir);
      final target = _database(targetDir);
      await _seed(source, sourceDir);
      for (final table in [
        'photos',
        'patch5_visit_records',
        'travel_book_pages',
      ]) {
        final row = Map<String, Object?>.from(
          (await source.customSelect('SELECT * FROM $table').getSingle()).data,
        );
        row['id'] = IdGenerator.uuid();
        await source.customStatement(
          'INSERT INTO $table (${row.keys.join(',')}) VALUES (${List.filled(row.length, '?').join(',')})',
          row.values.toList(),
        );
      }
      final archive = await BackupService(
        database: source,
        documentsDirectoryProvider: () async => sourceDir,
        temporaryDirectoryProvider: () async => sourceDir,
        appVersionProvider: () async => 'foundation-test',
      ).exportBackup();
      expect(archive.success, isTrue, reason: archive.error);
      final restore = RestoreService(
        documentsDirectoryProvider: () async => targetDir,
        temporaryDirectoryProvider: () async => targetDir,
      );
      final prepared = await restore.prepareBackup(archive.filePath!);
      try {
        final result = await restore.mergePreparedBackup(
          prepared,
          database: target,
        );
        expect(result.success, isTrue, reason: result.error);
      } finally {
        await prepared.dispose();
      }
      expect(await _logicalGraph(target), await _logicalGraph(source));
    },
  );

  test(
    'same photo UUID with changed bytes never receives a replacement identity',
    () async {
      final sourceDir = await _directory();
      final targetDir = await _directory();
      final source = _database(sourceDir);
      final target = _database(targetDir);
      await _seed(source, sourceDir);
      await _seed(target, targetDir);
      await File(
        p.join(targetDir.path, 'photos/original.jpg'),
      ).writeAsString('live bytes');
      final archive = await BackupService(
        database: source,
        documentsDirectoryProvider: () async => sourceDir,
        temporaryDirectoryProvider: () async => sourceDir,
        appVersionProvider: () async => 'foundation-test',
      ).exportBackup();
      expect(archive.success, isTrue, reason: archive.error);
      final restore = RestoreService(
        documentsDirectoryProvider: () async => targetDir,
        temporaryDirectoryProvider: () async => targetDir,
      );
      final prepared = await restore.prepareBackup(archive.filePath!);
      try {
        final result = await restore.mergePreparedBackup(
          prepared,
          database: target,
        );
        expect(result.success, isTrue, reason: result.error);
      } finally {
        await prepared.dispose();
      }
      final photos = await target.select(target.photos).get();
      expect(photos, hasLength(1));
      expect(photos.single.id, (_fixture('user_graph')['ids'] as Map)['photo']);
      expect(await File(photos.single.localPath).readAsString(), 'live bytes');
    },
  );

  test('catalog portable IDs survive locale changes and are unique', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final en = await openVNextTestGeoHarness(db, locale: 'en');
    final tr = await openVNextTestGeoHarness(db, locale: 'tr');
    addTearDown(en.close);
    addTearDown(tr.close);
    final english = await en.repository.countries();
    final turkish = await tr.repository.countries();
    expect(english.map((e) => e.id).toSet(), turkish.map((e) => e.id).toSet());
    expect(english.map((e) => e.id).toSet().length, english.length);
    for (final country in english) {
      final a = await en.repository.destinations(country.id);
      final b = await tr.repository.destinations(country.id);
      expect(a.map((e) => e.id).toSet(), b.map((e) => e.id).toSet());
      expect(a.map((e) => e.id).toSet().length, a.length);
      for (final destination in a) {
        final pa = await en.repository.poisForDestination(destination.id);
        final pb = await tr.repository.poisForDestination(destination.id);
        expect(pa.map((e) => e.id).toSet(), pb.map((e) => e.id).toSet());
        expect(pa.map((e) => e.id).toSet().length, pa.length);
      }
    }
  });
}
