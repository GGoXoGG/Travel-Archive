import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  group('Database integrity', () {
    test(
      'fresh database enables foreign keys and passes integrity checks',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);

        final report = await database.checkIntegrity();

        expect(report.foreignKeysEnabled, isTrue);
        expect(report.quickCheckPassed, isTrue);
        expect(report.foreignKeyViolationCount, 0);
        expect(report.isHealthy, isTrue);
      },
    );

    test('foreign key violations are reported without mutating data', () async {
      final directory = await Directory.systemTemp.createTemp(
        'memory_map_integrity_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File(p.join(directory.path, 'database.sqlite'));

      final created = AppDatabase.forTesting(NativeDatabase(file));
      await created.customSelect('SELECT 1').getSingle();
      await created.close();

      final raw = sqlite.sqlite3.open(file.path);
      raw.execute('PRAGMA foreign_keys = OFF');
      raw.execute(
        "INSERT INTO photos (id, memory_entry_id, local_path, created_at) "
        "VALUES ('orphan-photo', 'missing-memory', '/tmp/orphan.jpg', 1)",
      );
      raw.close();

      final reopened = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(reopened.close);
      final report = await reopened.checkIntegrity();

      expect(report.foreignKeysEnabled, isTrue);
      expect(report.quickCheckPassed, isTrue);
      expect(report.foreignKeyViolationCount, 1);
      expect(report.isHealthy, isFalse);
      final rows = await reopened
          .customSelect("SELECT id FROM photos WHERE id = 'orphan-photo'")
          .get();
      expect(rows, hasLength(1));
    });
  });
}
