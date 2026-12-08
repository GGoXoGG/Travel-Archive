import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/database/database_files.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/services/backup_archive_policy.dart';
import 'package:travel_archive/core/services/backup_service.dart';
import 'package:travel_archive/core/services/encrypted_backup_container.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/features/poi/application/poi_reversibility_service.dart';
import 'package:travel_archive/core/services/restore_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'support/vnext_user_geo_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.path,
      );

  group('BackupService and RestoreService', () {
    test(
      'backup cleanup recognizes both previous and current file prefixes',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'backup_brand_cleanup_',
        );
        addTearDown(() => directory.delete(recursive: true));
        final oldBackup = File(
          p.join(directory.path, 'memory_map_legacy_1.zip'),
        );
        final newBackup = File(
          p.join(directory.path, 'travel_archive_new_1.zip'),
        );
        final unrelated = File(p.join(directory.path, 'unrelated.zip'));
        await oldBackup.writeAsString('old');
        await newBackup.writeAsString('new');
        await unrelated.writeAsString('keep');
        await oldBackup.setLastModified(DateTime(2026, 1, 1));
        await newBackup.setLastModified(DateTime(2026, 9, 30));

        final service = BackupService(
          documentsDirectoryProvider: () async => directory,
          temporaryDirectoryProvider: () async => directory,
        );
        await service.cleanupOldBackups(keepCount: 1);

        expect(await oldBackup.exists(), isFalse);
        expect(await newBackup.exists(), isTrue);
        expect(await unrelated.exists(), isTrue);

        final oldPartial = File(
          p.join(directory.path, 'memory_map_old.zip.partial'),
        );
        final newPartial = File(
          p.join(directory.path, 'travel_archive_new.zip.partial'),
        );
        await oldPartial.writeAsString('partial');
        await newPartial.writeAsString('partial');
        await service.cleanupPartialExports();
        expect(await oldPartial.exists(), isFalse);
        expect(await newPartial.exists(), isFalse);
      },
    );

    test(
      'backup filenames use all 11 app translations for ZIP and encrypted exports',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_names_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final db = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(db.close);
        await _seedBackupFixture(db, appDir.path);
        final service = BackupService(
          database: db,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
        );
        const expected = {
          'en': 'my_backup',
          'tr': 'yedeğim',
          'de': 'meine_Sicherung',
          'es': 'mi_copia_de_seguridad',
          'fr': 'ma_sauvegarde',
          'it': 'il_mio_backup',
          'pt': 'minha_cópia_de_segurança',
          'ru': 'моя_резервная_копия',
          'ja': '自分のバックアップ',
          'ko': '내_백업',
          'zh': '我的备份',
        };
        for (final locale in MemoryMapLocalizations.supportedLocales) {
          final l10n = await MemoryMapLocalizations.delegate.load(locale);
          expect(l10n.backupFileNameLabel, expected[locale.languageCode]);
          final plain = await service.exportBackup(
            fileNameLabel: l10n.backupFileNameLabel,
          );
          expect(plain.success, isTrue, reason: plain.error);
          expect(
            p.basename(plain.filePath!),
            startsWith('travel_archive_${expected[locale.languageCode]}_'),
          );
          expect(plain.filePath, endsWith('_1.zip'));
          final encrypted = await service.exportEncryptedBackup(
            password: 'correct horse battery staple',
            fileNameLabel: l10n.backupFileNameLabel,
          );
          expect(encrypted.success, isTrue, reason: encrypted.error);
          expect(
            p.basename(encrypted.filePath!),
            startsWith('travel_archive_${expected[locale.languageCode]}_'),
          );
          expect(encrypted.filePath, endsWith('_2.mmbak'));
          expect(await File(plain.filePath!).exists(), isTrue);
        }
      },
    );

    test(
      'backup rejects while the shared data plane is exclusively held',
      () async {
        final coordinator = OperationCoordinator();
        final entered = Completer<void>();
        final release = Completer<void>();
        final holder = coordinator.runExclusive<void>(
          key: 'restore-test',
          operationId: 'restore-test-operation',
          resources: const <String>['data-plane'],
          action: () async {
            entered.complete();
            await release.future;
            return const OperationSuccess<void>(
              operationId: 'restore-test-operation',
              value: null,
            );
          },
        );
        await entered.future;

        final result = await BackupService(
          operationCoordinator: coordinator,
        ).exportBackup();
        expect(result.success, isFalse);
        expect(result.outcome, BackupOutcome.dataPlaneBusy);

        release.complete();
        await holder;
      },
    );

    test('backup includes writes committed while WAL is enabled', () async {
      final appDir = await Directory.systemTemp.createTemp(
        'memory_map_backup_wal_',
      );
      addTearDown(() => appDir.delete(recursive: true));
      final db = AppDatabase.forTesting(
        NativeDatabase(
          File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
        ),
      );
      addTearDown(db.close);

      await db.customStatement('PRAGMA journal_mode=WAL');
      await _seedBackupFixture(db, appDir.path);

      final service = BackupService(
        database: db,
        documentsDirectoryProvider: () async => appDir,
        temporaryDirectoryProvider: () async => appDir,
      );
      final result = await service.exportBackup();

      expect(result.success, isTrue);
      final backupDb = await _databaseFileFromBackup(result.filePath!, appDir);
      final raw = sqlite.sqlite3.open(backupDb.path);
      addTearDown(raw.close);

      final rows = raw.select(
        "SELECT title FROM memory_entries WHERE id = 'memory-1'",
      );
      expect(rows, hasLength(1));
      expect(rows.single['title'], 'Recent WAL memory');
    });

    test(
      'backup estimate uses the export manifest and counts Travel Books',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_backup_estimate_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final db = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(db.close);
        await _seedBackupFixture(db, appDir.path);
        final orphan = File(
          p.join(appDir.path, 'photos', 'unreferenced-orphan.jpg'),
        );
        await orphan.writeAsBytes(List<int>.filled(1024 * 1024, 1));

        final service = BackupService(
          database: db,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
        );
        final estimate = await service.estimateBackupSize();
        await orphan.delete();
        final withoutOrphan = await service.estimateBackupSize();

        expect(estimate.photoCount, 2);
        expect(estimate.memoryCount, 1);
        expect(estimate.travelBookCount, 1);
        expect(estimate.rawBytes, withoutOrphan.rawBytes);
      },
    );

    test(
      'backup reports originals and thumbnails as separate counters',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_backup_media_progress_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final db = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(db.close);
        await _seedBackupFixture(db, appDir.path);
        final statuses = <String>[];

        final result = await BackupService(
          database: db,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
        ).exportBackup(onProgress: (status, _) => statuses.add(status));

        expect(result.success, isTrue);
        expect(statuses, isNot(contains(startsWith('Staging media'))));
        expect(statuses, contains('Staging photos (2/2)...'));
        expect(statuses, contains('Staging thumbnails (1/1)...'));
        expect(statuses, contains('Adding photos (2/2)...'));
        expect(statuses, contains('Adding thumbnails (1/1)...'));

        final prepared = await RestoreService(
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
        ).prepareBackup(result.filePath!);
        addTearDown(prepared.dispose);
        expect(prepared.validation.memoryCount, 1);
      },
    );

    test(
      'encrypted backup decrypts into the unchanged Patch 3 validator',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_encrypted_backup_integration_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(database.close);
        await _seedBackupFixture(database, appDir.path);

        final service = BackupService(
          database: database,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
        );
        final encrypted = await service.exportEncryptedBackup(
          password: 'portable password',
        );

        expect(encrypted.success, isTrue);
        expect(
          encrypted.filePath,
          endsWith(EncryptedBackupContainer.extension),
        );
        expect(
          await appDir
              .list()
              .where((entity) => entity.path.endsWith('.zip'))
              .isEmpty,
          isTrue,
        );

        final staged = await EncryptedBackupContainer().decryptToStagedZip(
          encryptedFile: File(encrypted.filePath!),
          stagingDirectory: appDir,
          password: 'portable password',
        );
        addTearDown(() => File(staged.filePath!).delete());
        final validation = await RestoreService(
          documentsDirectoryProvider: () async => appDir,
        ).validateBackup(staged.filePath!);
        expect(validation.isValid, isTrue);
        expect(validation.photoCount, 2);
      },
    );

    test(
      'prepared encrypted import detects magic without relying on extension',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_encrypted_magic_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_encrypted_magic_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final encrypted = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportEncryptedBackup(password: 'portable password');
        expect(encrypted.success, isTrue);

        final renamed = File(p.join(targetDir.path, 'provider-cache.bin'));
        await File(encrypted.filePath!).copy(renamed.path);
        expect(
          await EncryptedBackupContainer.looksEncryptedFile(renamed),
          isTrue,
        );

        final progress = <double>[];
        final prepared =
            await RestoreService(
              documentsDirectoryProvider: () async => targetDir,
              temporaryDirectoryProvider: () async => targetDir,
            ).prepareBackup(
              renamed.path,
              password: 'portable password',
              onProgress: (_, value) => progress.add(value),
            );
        addTearDown(prepared.dispose);

        expect(prepared.validation.isValid, isTrue);
        expect(prepared.validation.photoCount, 2);
        expect(progress, isNotEmpty);
        expect(progress.any((value) => value > 0 && value < 0.9), isTrue);
      },
    );

    test(
      'encrypted additive import preserves target data and merges source data',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_encrypted_merge_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_encrypted_merge_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));

        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final encrypted = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportEncryptedBackup(password: 'portable password');
        expect(encrypted.success, isTrue);

        final targetDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(targetDatabase.close);
        await _seedMergeTargetFixture(targetDatabase, targetDir.path);
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );
        final prepared = await restore.prepareBackup(
          encrypted.filePath!,
          password: 'portable password',
        );
        final result = await restore.mergePreparedBackup(
          prepared,
          database: targetDatabase,
        );
        await prepared.dispose();

        expect(result.success, isTrue);
        expect(result.memoriesImported, 1);
        expect(await _rowCount(targetDatabase, 'memory_entries'), 2);
        expect(
          await _whereCount(
            targetDatabase,
            'memory_entries',
            'id',
            'target-memory',
          ),
          1,
        );
        expect(
          await _whereCount(targetDatabase, 'memory_entries', 'id', 'memory-1'),
          1,
        );
      },
    );

    test(
      'wrong encrypted password never mutates the target database',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_encrypted_wrong_password_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_encrypted_wrong_password_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final encrypted = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportEncryptedBackup(password: 'correct password');

        final targetDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(targetDatabase.close);
        await _seedMergeTargetFixture(targetDatabase, targetDir.path);
        final before = await _rowCount(targetDatabase, 'memory_entries');
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );

        await expectLater(
          restore.prepareBackup(
            encrypted.filePath!,
            password: 'wrong password',
          ),
          throwsA(isA<EncryptedBackupException>()),
        );
        expect(await _rowCount(targetDatabase, 'memory_entries'), before);
      },
    );

    test(
      'plain zip stays plain when a provider gives it mmbak extension',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_plain_magic_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_plain_magic_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final backup = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();
        expect(backup.success, isTrue);

        final renamed = File(p.join(targetDir.path, 'provider-renamed.mmbak'));
        await File(backup.filePath!).copy(renamed.path);
        expect(
          await EncryptedBackupContainer.detectFileKind(renamed),
          BackupContainerKind.zip,
        );

        final prepared = await RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        ).prepareBackup(renamed.path);
        addTearDown(prepared.dispose);
        expect(prepared.validation.isValid, isTrue);
      },
    );

    test(
      'additive import preserves live data and repeated import is idempotent',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));

        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        await sourceDatabase.customStatement('''
          INSERT INTO patch5_visit_records
            (id, subject_kind, subject_id, source, visited_at,
             created_at, updated_at, deleted_at)
          VALUES ('source-visit', 'place', 'place-1', 'manual', 10, 10, 10, NULL)
        ''');
        final backup = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();
        expect(backup.success, isTrue);

        final targetDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(targetDatabase.close);
        await _seedMergeTargetFixture(targetDatabase, targetDir.path);
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );

        final prepared = await restore.prepareBackup(backup.filePath!);
        final first = await restore.mergePreparedBackup(
          prepared,
          database: targetDatabase,
        );
        await prepared.dispose();

        expect(first.success, isTrue);
        expect(await _rowCount(targetDatabase, 'memory_entries'), 2);
        expect(
          await _whereCount(
            targetDatabase,
            'memory_entries',
            'id',
            'target-memory',
          ),
          1,
        );
        expect(
          await _whereCount(targetDatabase, 'memory_entries', 'id', 'memory-1'),
          1,
        );
        expect(await _rowCount(targetDatabase, 'patch5_visit_records'), 2);
        expect(
          await targetDatabase
              .customSelect(
                "SELECT COUNT(*) AS count FROM patch5_media_references "
                "WHERE owner_kind = 'travelBook'",
              )
              .map((row) => row.read<int>('count'))
              .getSingle(),
          greaterThan(0),
        );

        final secondPrepared = await restore.prepareBackup(backup.filePath!);
        final second = await restore.mergePreparedBackup(
          secondPrepared,
          database: targetDatabase,
        );
        await secondPrepared.dispose();
        expect(second.success, isTrue);
        expect(second.outcome, RestoreOutcome.alreadyImported);
        expect(await _rowCount(targetDatabase, 'memory_entries'), 2);
      },
    );

    test(
      'three live memories plus five backup memories become eight and visits merge additively',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_scale_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_scale_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));

        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedAdditiveScaleFixture(
          sourceDatabase,
          prefix: 'backup',
          memoryCount: 5,
          visitedPlaceCount: 6,
        );
        final backup = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();
        expect(backup.success, isTrue);

        final targetDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(targetDatabase.close);
        await _seedAdditiveScaleFixture(
          targetDatabase,
          prefix: 'live',
          memoryCount: 3,
          visitedPlaceCount: 3,
        );

        final progress = <double>[];
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );
        final prepared = await restore.prepareBackup(
          backup.filePath!,
          onProgress: (_, value) => progress.add(value),
        );
        final result = await restore.mergePreparedBackup(
          prepared,
          database: targetDatabase,
          onProgress: (_, value) => progress.add(value),
        );
        await prepared.dispose();

        expect(result.success, isTrue);
        expect(result.memoriesImported, 5);
        expect(result.placesImported, 0);
        expect(result.visitsImported, 6);
        expect(await _rowCount(targetDatabase, 'memory_entries'), 8);
        expect(await _rowCount(targetDatabase, 'memory_geo_links'), 8);
        expect(await _rowCount(targetDatabase, 'patch5_visit_records'), 9);
        expect(progress, isNotEmpty);
        expect(progress.first, greaterThan(0));
        expect(progress.last, 1.0);
        for (var index = 1; index < progress.length; index += 1) {
          expect(progress[index], greaterThanOrEqualTo(progress[index - 1]));
        }
      },
    );

    test(
      'additive import collapses the same photo and memory to one canonical row',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_dedupe_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_dedupe_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));

        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final backup = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();

        final targetDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(targetDatabase.close);
        await _seedMergeDuplicateFixture(targetDatabase, targetDir.path);
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );
        final prepared = await restore.prepareBackup(backup.filePath!);
        final result = await restore.mergePreparedBackup(
          prepared,
          database: targetDatabase,
        );
        await prepared.dispose();

        expect(result.success, isTrue);
        expect(result.duplicatesSkipped, greaterThan(0));
        expect(await _rowCount(targetDatabase, 'memory_entries'), 1);
        expect(await _rowCount(targetDatabase, 'photos'), 1);
      },
    );

    test(
      'same photo does not collapse semantically different memories',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_distinct_memory_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_distinct_memory_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final backup = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();

        final targetDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(targetDatabase.close);
        await _seedMergeDuplicateFixture(targetDatabase, targetDir.path);
        await targetDatabase.customStatement(
          "UPDATE memory_entries SET title = 'A different event', entry_date_time = 999999 WHERE id = 'target-memory-duplicate'",
        );
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );
        final prepared = await restore.prepareBackup(backup.filePath!);
        final result = await restore.mergePreparedBackup(
          prepared,
          database: targetDatabase,
        );
        await prepared.dispose();

        expect(result.success, isTrue);
        expect(await _rowCount(targetDatabase, 'memory_entries'), 2);
        expect(await _rowCount(targetDatabase, 'photos'), 2);
        final photoPaths = await targetDatabase
            .customSelect('SELECT DISTINCT local_path FROM photos')
            .get();
        expect(photoPaths, hasLength(1));
      },
    );

    test(
      'duplicates inside one backup converge to one canonical memory and photo',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_internal_duplicate_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_internal_duplicate_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));

        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final duplicateFile = File(
          p.join(sourceDir.path, 'photos', 'photo-duplicate.jpg'),
        );
        await duplicateFile.writeAsString('photo');
        await sourceDatabase
            .into(sourceDatabase.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: 'memory-duplicate',
                poiId: const Value('poi-1'),
                travelPlaceId: const Value('place-1'),
                tripId: const Value('trip-1'),
                entryDateTime: 2,
              ),
            );
        await sourceDatabase
            .into(sourceDatabase.photos)
            .insert(
              PhotosCompanion.insert(
                id: 'photo-duplicate',
                memoryEntryId: 'memory-duplicate',
                localPath: duplicateFile.path,
                createdAt: 3,
              ),
            );
        final backup = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();

        final targetDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(targetDatabase.close);
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );
        final prepared = await restore.prepareBackup(backup.filePath!);
        final result = await restore.mergePreparedBackup(
          prepared,
          database: targetDatabase,
        );
        await prepared.dispose();

        expect(result.success, isTrue);
        expect(await _rowCount(targetDatabase, 'memory_entries'), 1);
        expect(await _rowCount(targetDatabase, 'photos'), 1);
      },
    );

    test(
      'similar POI name prefix is not treated as a canonical duplicate',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_poi_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_poi_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final backup = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();

        final targetDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(targetDatabase.close);
        await _seedMergeDuplicateFixture(targetDatabase, targetDir.path);
        await targetDatabase.customStatement(
          "UPDATE user_pois SET name = 'Museum Annex' WHERE id = 'target-poi-duplicate'",
        );
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );
        final prepared = await restore.prepareBackup(backup.filePath!);
        final result = await restore.mergePreparedBackup(
          prepared,
          database: targetDatabase,
        );
        await prepared.dispose();

        expect(result.success, isTrue);
        expect(await _rowCount(targetDatabase, 'user_pois'), 2);
      },
    );

    test(
      'cancelled additive import rolls back and preserves live rows',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_cancel_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_merge_cancel_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final backup = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();

        final targetDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(targetDatabase.close);
        await _seedMergeTargetFixture(targetDatabase, targetDir.path);
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          temporaryDirectoryProvider: () async => targetDir,
        );
        final prepared = await restore.prepareBackup(backup.filePath!);
        final cancellation = OperationCancellationToken()..cancel();
        final result = await restore.mergePreparedBackup(
          prepared,
          database: targetDatabase,
          cancellationToken: cancellation,
        );
        cancellation.dispose();
        await prepared.dispose();

        expect(result.success, isFalse);
        expect(result.outcome, RestoreOutcome.failedSafely);
        expect(await _rowCount(targetDatabase, 'memory_entries'), 1);
      },
    );

    test(
      'encrypted backup fails safely when only the plain ZIP fits',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_encrypted_second_budget_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(database.close);
        await _seedBackupFixture(database, appDir.path);
        var probes = 0;

        final result = await BackupService(
          database: database,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
          availableBytesProvider: (_) async {
            probes += 1;
            // Initial staging probe plus one probe for each of the two active
            // media files succeed. The separate encryption-output budget fails.
            return probes <= 3 ? 1 << 60 : 0;
          },
        ).exportEncryptedBackup(password: 'portable password');

        expect(result.success, isFalse);
        expect(result.outcome, BackupOutcome.failedSafely);
        expect(result.error, contains('not enough free storage'));
        expect(probes, greaterThanOrEqualTo(4));
        expect(
          await appDir
              .list()
              .where(
                (entity) =>
                    entity.path.endsWith('.zip') ||
                    entity.path.endsWith(EncryptedBackupContainer.extension) ||
                    entity.path.endsWith('.part'),
              )
              .isEmpty,
          isTrue,
        );
      },
    );

    test('published backup ignores a throwing completion callback', () async {
      final appDir = await Directory.systemTemp.createTemp(
        'memory_map_backup_progress_after_publish_',
      );
      addTearDown(() => appDir.delete(recursive: true));
      final database = AppDatabase.forTesting(
        NativeDatabase(
          File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
        ),
      );
      addTearDown(database.close);
      await _seedBackupFixture(database, appDir.path);

      final result =
          await BackupService(
            database: database,
            documentsDirectoryProvider: () async => appDir,
            temporaryDirectoryProvider: () async => appDir,
            availableBytesProvider: (_) async => 1 << 60,
          ).exportBackup(
            onProgress: (status, progress) {
              throw StateError('disposed progress listener');
            },
          );

      expect(result.success, isTrue);
      expect(await File(result.filePath!).exists(), isTrue);
      expect(result.sizeBytes, greaterThan(0));
    });

    test(
      'backup contains only the current user DB contract and media',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_backup_contract_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(database.close);
        await _seedBackupFixture(database, appDir.path);

        final result = await BackupService(
          database: database,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
          appVersionProvider: () async => '7.4.2+317',
        ).exportBackup();

        expect(result.success, isTrue);
        final archive = ZipDecoder().decodeBytes(
          await File(result.filePath!).readAsBytes(),
          verify: true,
        );
        final names = archive
            .where((entry) => entry.isFile)
            .map((entry) => entry.name);
        expect(names, contains(BackupArchivePolicy.databaseEntryName));
        expect(names, contains(BackupArchivePolicy.metadataEntryName));
        expect(names, isNot(contains('ref.db')));
        expect(names, isNot(contains('ref.reviewed.db')));

        final metadataEntry = archive.singleWhere(
          (entry) => entry.name == BackupArchivePolicy.metadataEntryName,
        );
        final metadata =
            jsonDecode(utf8.decode(metadataEntry.content as List<int>))
                as Map<String, dynamic>;
        expect(metadata['version'], BackupArchivePolicy.formatVersion);
        expect(metadata['schemaVersion'], AppDatabase.currentSchemaVersion);
        expect(metadata['appVersion'], '7.4.2+317');
        expect(metadata['photoCount'], 2);
        expect(metadata['thumbCount'], 1);
        final integrity = metadata['integrity'] as Map<String, dynamic>;
        expect(integrity['algorithm'], 'sha256');
        final entries = integrity['entries'] as Map<String, dynamic>;
        expect(
          (entries[BackupArchivePolicy.databaseEntryName]
              as Map<String, dynamic>)['sha256'],
          hasLength(64),
        );
        expect(
          (entries['photos/photo-1.jpg'] as Map<String, dynamic>)['bytes'],
          greaterThan(0),
        );
      },
    );

    test('restore rewrites media paths to the target app directory', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_source_',
      );
      final targetDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_target_',
      );
      addTearDown(() => sourceDir.delete(recursive: true));
      addTearDown(() => targetDir.delete(recursive: true));

      final sourceDb = AppDatabase.forTesting(
        NativeDatabase(
          File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
        ),
      );
      addTearDown(sourceDb.close);
      await _seedBackupFixture(sourceDb, sourceDir.path);

      final backup = await BackupService(
        database: sourceDb,
        documentsDirectoryProvider: () async => sourceDir,
        temporaryDirectoryProvider: () async => sourceDir,
      ).exportBackup();
      expect(backup.success, isTrue);

      final restore = RestoreService(
        documentsDirectoryProvider: () async => targetDir,
      );
      final result = await restore.restoreBackup(backup.filePath!);
      expect(result.success, isTrue);

      final raw = sqlite.sqlite3.open(
        p.join(targetDir.path, AppDatabaseFiles.sqliteFileName),
      );
      addTearDown(raw.close);

      final photo = raw
          .select(
            "SELECT local_path, thumbnail_path FROM photos WHERE id = 'photo-1'",
          )
          .single;
      final trip = raw
          .select("SELECT cover_photo_path FROM trips WHERE id = 'trip-1'")
          .single;
      final page = raw
          .select("SELECT spec_json FROM travel_book_pages WHERE id = 'page-1'")
          .single;
      final spec =
          jsonDecode(page['spec_json'] as String) as Map<String, dynamic>;
      final photoBlock =
          (spec['blocks'] as List<dynamic>).single as Map<String, dynamic>;

      expect(
        photo['local_path'],
        p.join(targetDir.path, 'photos', 'photo-1.jpg'),
      );
      expect(
        photo['thumbnail_path'],
        p.join(targetDir.path, 'thumbs', 'photo-1.jpg'),
      );
      expect(
        trip['cover_photo_path'],
        p.join(targetDir.path, 'photos', 'cover.jpg'),
      );
      expect(
        photoBlock['localPath'],
        p.join(targetDir.path, 'photos', 'photo-1.jpg'),
      );
      expect(
        photoBlock['thumbnailPath'],
        p.join(targetDir.path, 'thumbs', 'photo-1.jpg'),
      );
      expect(File(photo['local_path'] as String).existsSync(), isTrue);
      expect(File(photo['thumbnail_path'] as String).existsSync(), isTrue);
    });

    test(
      'POI detach survives backup, restore and reconstructed restart',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_poi_round_trip_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_poi_round_trip_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final source = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(source.close);
        await _seedBackupFixture(source, sourceDir.path);
        final deleteService = PoiReversibilityService(
          database: source,
          operations: Patch5OperationStore(source),
          statusPropagation: StatusPropagationService(database: source),
        );
        final deleted = await deleteService.moveUserPoiToTrash('poi-1');
        expect(deleted, isA<OperationSuccess<TrashedUserPoi>>());
        final detached = await (source.select(
          source.memoryEntries,
        )..where((row) => row.id.equals('memory-1'))).getSingle();
        expect(detached.poiId, equals(null));
        expect(detached.travelPlaceId, 'place-1');

        final backup = await BackupService(
          database: source,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();
        expect(backup.success, isTrue);
        expect(
          (await RestoreService(
            documentsDirectoryProvider: () async => targetDir,
          ).restoreBackup(backup.filePath!)).success,
          isTrue,
        );
        expect(
          (await RestoreService(
            documentsDirectoryProvider: () async => targetDir,
          ).recoverInterruptedRestoresAtStartup()).isSafe,
          isTrue,
        );

        final raw = sqlite.sqlite3.open(
          p.join(targetDir.path, AppDatabaseFiles.sqliteFileName),
          mode: sqlite.OpenMode.readOnly,
        );
        try {
          final memory = raw
              .select(
                "SELECT poi_id, travel_place_id FROM memory_entries WHERE id = 'memory-1'",
              )
              .single;
          expect(memory['poi_id'], equals(null));
          expect(memory['travel_place_id'], 'place-1');
          expect(
            raw.select("SELECT id FROM photos WHERE id = 'photo-1'"),
            hasLength(1),
          );
        } finally {
          raw.close();
        }
        expect(
          File(p.join(targetDir.path, 'photos', 'photo-1.jpg')).existsSync(),
          isTrue,
        );
      },
    );

    test(
      'Trip deletion keeps its Book through backup, restore and restart',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_trip_book_round_trip_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_trip_book_round_trip_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final source = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(source.close);
        await _seedBackupFixture(source, sourceDir.path);
        await source.tripDao.deleteTrip('trip-1');
        final book = await (source.select(
          source.travelBookProjects,
        )..where((row) => row.id.equals('project-1'))).getSingle();
        expect(book.sourceTripId, equals(null));

        final backup = await BackupService(
          database: source,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();
        expect(backup.success, isTrue);
        expect(
          (await RestoreService(
            documentsDirectoryProvider: () async => targetDir,
          ).restoreBackup(backup.filePath!)).success,
          isTrue,
        );
        expect(
          (await RestoreService(
            documentsDirectoryProvider: () async => targetDir,
          ).recoverInterruptedRestoresAtStartup()).isSafe,
          isTrue,
        );

        final raw = sqlite.sqlite3.open(
          p.join(targetDir.path, AppDatabaseFiles.sqliteFileName),
          mode: sqlite.OpenMode.readOnly,
        );
        try {
          expect(
            raw.select("SELECT id FROM trips WHERE id = 'trip-1'"),
            isEmpty,
          );
          final restoredBook = raw
              .select(
                "SELECT source_trip_id, source_state FROM travel_book_projects WHERE id = 'project-1'",
              )
              .single;
          expect(restoredBook['source_trip_id'], equals(null));
          expect(restoredBook['source_state'], 'source_deleted');
          expect(
            raw.select("SELECT id FROM travel_book_pages WHERE id = 'page-1'"),
            hasLength(1),
          );
        } finally {
          raw.close();
        }
        expect(
          File(p.join(targetDir.path, 'photos', 'photo-1.jpg')).existsSync(),
          isTrue,
        );
      },
    );

    test(
      'restore rejects unsupported legacy schema without touching live data',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_legacy_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_legacy_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));

        final legacyDb = File(p.join(sourceDir.path, 'legacy.sqlite'));
        _createLegacySchema13Database(legacyDb);
        final backupPath = await _createBackupZipForDatabase(
          legacyDb,
          sourceDir,
          schemaVersion: 13,
        );
        final liveDatabase = File(
          p.join(targetDir.path, AppDatabaseFiles.sqliteFileName),
        );
        await liveDatabase.writeAsString('existing-live-database');

        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
        );
        final validation = await restore.validateBackup(backupPath);
        final result = await restore.restoreBackup(backupPath);

        expect(validation.isValid, isFalse);
        expect(result.success, isFalse);
        expect(await liveDatabase.readAsString(), 'existing-live-database');
      },
    );

    test('failed media restore leaves current media untouched', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_fail_source_',
      );
      final targetDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_fail_target_',
      );
      addTearDown(() => sourceDir.delete(recursive: true));
      addTearDown(() => targetDir.delete(recursive: true));

      final sourceDb = AppDatabase.forTesting(
        NativeDatabase(
          File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
        ),
      );
      addTearDown(sourceDb.close);
      await _seedBackupFixture(sourceDb, sourceDir.path);
      final backup = await BackupService(
        database: sourceDb,
        documentsDirectoryProvider: () async => sourceDir,
        temporaryDirectoryProvider: () async => sourceDir,
      ).exportBackup();

      final existingPhotos = Directory(p.join(targetDir.path, 'photos'));
      await existingPhotos.create(recursive: true);
      final oldPhoto = File(p.join(existingPhotos.path, 'old.jpg'));
      await oldPhoto.writeAsString('old-photo');

      final restore = RestoreService(
        documentsDirectoryProvider: () async => targetDir,
        restoredFileWriter: (file, bytes) async {
          if (p.split(file.path).contains('thumbs')) {
            throw StateError('thumb restore failed');
          }
          await file.writeAsBytes(bytes, flush: true);
        },
      );

      final result = await restore.restoreBackup(backup.filePath!);

      expect(result.success, isFalse);
      expect(oldPhoto.existsSync(), isTrue);
      expect(await oldPhoto.readAsString(), 'old-photo');
      expect(
        File(p.join(targetDir.path, 'photos', 'photo-1.jpg')).existsSync(),
        isFalse,
      );
    });

    test(
      'resume failure does not permanently lock subsequent restores',
      () async {
        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        var attempts = 0;
        final coordinator = RestoreCoordinator(
          database: database,
          restoreService: _ValidatedRestoreForResumeTest(),
          quiesceDataPlane: () async => throw StateError('quiesce interrupted'),
          resumeDataPlane: () async {
            attempts++;
            if (attempts == 1) throw StateError('resume interrupted');
          },
          onDatabaseReplaced: () => fail('Database must remain open'),
        );
        await expectLater(
          coordinator.restoreBackup('fixture'),
          throwsStateError,
        );
        final retry = await coordinator.restoreBackup('fixture');
        expect(retry.outcome, RestoreOutcome.failedSafely);
        expect(attempts, 2);
        expect(
          await database.customSelect('SELECT 1').getSingle(),
          isNot(equals(null)),
        );
      },
    );

    test(
      'RestoreCoordinator triggers onDatabaseReplaced even when restore fails',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_coord_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_coord_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));

        final sourceDb = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        await _seedBackupFixture(sourceDb, sourceDir.path);
        final backup = await BackupService(
          database: sourceDb,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();
        await sourceDb.close();

        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          restoredFileWriter: (file, bytes) async {
            throw StateError('simulated restore failure');
          },
        );

        final db = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(db.close);

        bool replacedCalled = false;
        final coordinator = RestoreCoordinator(
          database: db,
          restoreService: restore,
          onDatabaseReplaced: () {
            replacedCalled = true;
          },
        );

        final result = await coordinator.restoreBackup(backup.filePath!);
        expect(result.success, isFalse);
        expect(replacedCalled, isTrue);
      },
    );

    test(
      'restore rejects metadata/media mismatch without touching live data',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_metadata_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_metadata_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));

        final sourceDatabase = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(sourceDatabase.close);
        await _seedBackupFixture(sourceDatabase, sourceDir.path);
        final backup = await BackupService(
          database: sourceDatabase,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();
        expect(backup.success, isTrue);

        final invalidBackup = await _rewriteBackupMetadata(
          File(backup.filePath!),
          sourceDir,
          (metadata) => metadata['photoCount'] = 999,
        );
        final liveDatabase = File(
          p.join(targetDir.path, AppDatabaseFiles.sqliteFileName),
        );
        await liveDatabase.writeAsString('existing-live-database');

        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
        );
        final validation = await restore.validateBackup(invalidBackup.path);
        final result = await restore.restoreBackup(invalidBackup.path);

        expect(validation.isValid, isFalse);
        expect(result.success, isFalse);
        expect(await liveDatabase.readAsString(), 'existing-live-database');
      },
    );

    test('restore rejects a database or media checksum mismatch', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_checksum_source_',
      );
      final targetDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_checksum_target_',
      );
      addTearDown(() => sourceDir.delete(recursive: true));
      addTearDown(() => targetDir.delete(recursive: true));
      final database = AppDatabase.forTesting(
        NativeDatabase(
          File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
        ),
      );
      addTearDown(database.close);
      await _seedBackupFixture(database, sourceDir.path);
      final backup = await BackupService(
        database: database,
        documentsDirectoryProvider: () async => sourceDir,
        temporaryDirectoryProvider: () async => sourceDir,
      ).exportBackup();
      final invalid = await _rewriteBackupMetadata(
        File(backup.filePath!),
        sourceDir,
        (metadata) {
          final integrity = metadata['integrity'] as Map<String, dynamic>;
          final entries = integrity['entries'] as Map<String, dynamic>;
          (entries['photos/photo-1.jpg'] as Map<String, dynamic>)['sha256'] =
              List<String>.filled(64, '0').join();
        },
      );

      final validation = await RestoreService(
        documentsDirectoryProvider: () async => targetDir,
      ).validateBackup(invalid.path);

      expect(validation.isValid, isFalse);
      expect(await Directory(targetDir.path).list().isEmpty, isTrue);
    });

    test(
      'RestoreCoordinator keeps a valid live connection for invalid input',
      () async {
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_invalid_coordinator_',
        );
        addTearDown(() => targetDir.delete(recursive: true));
        final invalidBackup = File(p.join(targetDir.path, 'invalid.zip'));
        await invalidBackup.writeAsBytes(<int>[1, 2, 3, 4], flush: true);

        final database = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(database.close);
        await database.customSelect('SELECT 1').getSingle();
        var replacementCalled = false;
        final coordinator = RestoreCoordinator(
          database: database,
          restoreService: RestoreService(
            documentsDirectoryProvider: () async => targetDir,
          ),
          onDatabaseReplaced: () => replacementCalled = true,
        );

        final result = await coordinator.restoreBackup(invalidBackup.path);

        expect(result.success, isFalse);
        expect(replacementCalled, isFalse);
        expect(
          await database.customSelect('SELECT 1').getSingle(),
          isNot(equals(null)),
        );
      },
    );

    test(
      'restore rejects current-schema foreign key violations without touching live data',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_fk_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_fk_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));

        final invalidDatabase = File(
          p.join(sourceDir.path, 'invalid-current.sqlite'),
        );
        final created = AppDatabase.forTesting(NativeDatabase(invalidDatabase));
        await created.customSelect('SELECT 1').getSingle();
        await created.close();

        final raw = sqlite.sqlite3.open(invalidDatabase.path);
        raw.execute('PRAGMA foreign_keys = OFF');
        raw.execute(
          "INSERT INTO photos (id, memory_entry_id, local_path, created_at) "
          "VALUES ('orphan-photo', 'missing-memory', '/photos/orphan.jpg', 1)",
        );
        raw.close();

        final backupPath = await _createBackupZipForDatabase(
          invalidDatabase,
          sourceDir,
          schemaVersion: AppDatabase.currentSchemaVersion,
        );
        final liveDatabase = File(
          p.join(targetDir.path, AppDatabaseFiles.sqliteFileName),
        );
        await liveDatabase.writeAsString('existing-live-database');

        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
        );
        final validation = await restore.validateBackup(backupPath);
        final result = await restore.restoreBackup(backupPath);

        expect(validation.isValid, isFalse);
        expect(result.success, isFalse);
        expect(await liveDatabase.readAsString(), 'existing-live-database');
      },
    );

    test('BackupService fails when database file is missing', () async {
      final appDir = await Directory.systemTemp.createTemp(
        'memory_map_backup_fail_',
      );
      addTearDown(() => appDir.delete(recursive: true));

      final service = BackupService(
        documentsDirectoryProvider: () async => appDir,
        temporaryDirectoryProvider: () async => appDir,
      );

      final result = await service.exportBackup();
      expect(result.success, isFalse);
      expect(result.error, contains('Database file is missing'));
    });

    test(
      'backup cancellation stops streaming work and removes final staging',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_backup_cancel_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(database.close);
        await _seedBackupFixture(database, appDir.path);
        await File(
          p.join(appDir.path, 'photos', 'second.jpg'),
        ).writeAsString('second');
        final cancellation = OperationCancellationToken();
        var requested = false;

        final result =
            await BackupService(
              database: database,
              documentsDirectoryProvider: () async => appDir,
              temporaryDirectoryProvider: () async => appDir,
            ).exportBackup(
              cancellationToken: cancellation,
              onProgress: (status, _) {
                if (!requested && status.startsWith('Adding photos')) {
                  requested = true;
                  cancellation.cancel();
                }
              },
            );

        expect(requested, isTrue);
        expect(result.success, isFalse);
        expect(result.cancelled, isTrue);
        expect(
          await appDir
              .list()
              .where((entity) => entity.path.endsWith('.zip'))
              .isEmpty,
          isTrue,
        );
        expect(
          await appDir
              .list()
              .where((entity) => entity.path.endsWith('.zip.partial'))
              .isEmpty,
          isTrue,
        );
        cancellation.dispose();
      },
    );

    test(
      'backup fails before staging when disk budget is unavailable',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_backup_budget_before_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(database.close);
        await _seedBackupFixture(database, appDir.path);

        final result = await BackupService(
          database: database,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
          availableBytesProvider: (_) async => 0,
        ).exportBackup();

        expect(result.success, isFalse);
        expect(result.error, contains('not enough free storage'));
        expect(
          File(p.join(appDir.path, 'photos', 'photo-1.jpg')).existsSync(),
          isTrue,
        );
      },
    );

    test(
      'backup removes partial staging when space runs out during staging',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_backup_budget_during_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(database.close);
        await _seedBackupFixture(database, appDir.path);
        var probes = 0;

        final result = await BackupService(
          database: database,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
          availableBytesProvider: (_) async {
            probes += 1;
            return probes < 3 ? 1 << 60 : 0;
          },
        ).exportBackup();

        expect(result.success, isFalse);
        expect(
          await appDir
              .list()
              .where(
                (entity) => p
                    .basename(entity.path)
                    .startsWith('.memory_map_backup_staging_'),
              )
              .isEmpty,
          isTrue,
        );
      },
    );

    test(
      'startup cleanup removes only abandoned marker-owned staging',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_backup_abandoned_stage_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final abandoned = Directory(
          p.join(appDir.path, '.memory_map_backup_staging_abandoned'),
        );
        await abandoned.create();
        await File(
          p.join(abandoned.path, '.memory_map_backup_stage_marker'),
        ).writeAsString(
          jsonEncode(<String, Object>{
            'format': 'memory-map-backup-stage-v1',
            'createdAt': DateTime.now()
                .toUtc()
                .subtract(const Duration(hours: 2))
                .toIso8601String(),
            'operationId': '00000000-0000-4000-8000-000000000001',
          }),
        );
        await File(
          p.join(abandoned.path, 'partial.jpg'),
        ).writeAsString('partial');
        final unrelated = Directory(p.join(appDir.path, 'photos'));
        await unrelated.create();
        await File(
          p.join(unrelated.path, 'source.jpg'),
        ).writeAsString('source');

        await BackupService(
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
        ).cleanupPartialExports();

        expect(await abandoned.exists(), isFalse);
        expect(
          await File(p.join(unrelated.path, 'source.jpg')).exists(),
          isTrue,
        );
      },
    );

    test(
      'startup cleanup preserves young and unowned staging-like directories',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_backup_young_stage_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final young = Directory(
          p.join(appDir.path, '.memory_map_backup_staging_young'),
        );
        await young.create();
        await File(
          p.join(young.path, '.memory_map_backup_stage_marker'),
        ).writeAsString(
          jsonEncode(<String, Object>{
            'format': 'memory-map-backup-stage-v1',
            'createdAt': DateTime.now().toUtc().toIso8601String(),
            'operationId': p.basename(young.path),
          }),
        );
        final unknown = Directory(
          p.join(appDir.path, '.memory_map_backup_staging_unknown'),
        );
        await unknown.create();

        await BackupService(
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
        ).cleanupPartialExports();

        expect(await young.exists(), isTrue);
        expect(await unknown.exists(), isTrue);
      },
    );

    test(
      'staging cleanup requires a terminal journal state as well as age',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'backup_stage_state_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(database.close);
        const activeId = '00000000-0000-4000-8000-000000000010';
        const completedId = '00000000-0000-4000-8000-000000000011';
        for (final item in <(String, String)>[
          (activeId, 'executing'),
          (completedId, 'completed'),
        ]) {
          await database.customStatement(
            'INSERT INTO patch5_operation_journal (id, kind, state, idempotency_key, payload_json, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
            [item.$1, 'backup_export', item.$2, item.$1, '{}', 1, 1],
          );
          final stage = Directory(
            p.join(appDir.path, '.memory_map_backup_staging_${item.$1}'),
          );
          await stage.create();
          await File(
            p.join(stage.path, '.memory_map_backup_stage_marker'),
          ).writeAsString(
            jsonEncode(<String, Object>{
              'format': 'memory-map-backup-stage-v1',
              'createdAt': DateTime.now()
                  .toUtc()
                  .subtract(const Duration(hours: 2))
                  .toIso8601String(),
              'operationId': item.$1,
            }),
          );
        }
        await BackupService(
          database: database,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
        ).cleanupPartialExports();
        expect(
          await Directory(
            p.join(appDir.path, '.memory_map_backup_staging_$activeId'),
          ).exists(),
          isTrue,
        );
        expect(
          await Directory(
            p.join(appDir.path, '.memory_map_backup_staging_$completedId'),
          ).exists(),
          isFalse,
        );
      },
    );

    test('shared media source is staged and archived once', () async {
      final appDir = await Directory.systemTemp.createTemp(
        'memory_map_backup_shared_media_',
      );
      addTearDown(() => appDir.delete(recursive: true));
      final database = AppDatabase.forTesting(
        NativeDatabase(
          File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
        ),
      );
      addTearDown(database.close);
      await _seedBackupFixture(database, appDir.path);
      final sharedPath = p.join(appDir.path, 'photos', 'photo-1.jpg');
      await database.customStatement(
        'UPDATE trips SET cover_photo_path = ? WHERE id = ?',
        [sharedPath, 'trip-1'],
      );

      final backup = await BackupService(
        database: database,
        documentsDirectoryProvider: () async => appDir,
        temporaryDirectoryProvider: () async => appDir,
      ).exportBackup();
      expect(backup.success, isTrue);
      final archive = ZipDecoder().decodeBytes(
        await File(backup.filePath!).readAsBytes(),
        verify: true,
      );
      expect(
        archive.where((entry) => entry.name == 'photos/photo-1.jpg'),
        hasLength(1),
      );
    });

    test(
      'snapshot-relevant mutations fail safely before archive publication',
      () async {
        final mutations = <String, Future<void> Function(AppDatabase, String)>{
          'memory-photo-path': (db, root) => db.customStatement(
            'UPDATE photos SET local_path = ? WHERE id = ?',
            [p.join(root, 'photos', 'replacement.jpg'), 'photo-1'],
          ),
          'trip-cover': (db, root) => db.customStatement(
            'UPDATE trips SET cover_photo_path = ? WHERE id = ?',
            [p.join(root, 'photos', 'photo-1.jpg'), 'trip-1'],
          ),
          'travel-book-page-json': (db, _) => db.customStatement(
            'UPDATE travel_book_pages SET spec_json = ?, updated_at = ? WHERE id = ?',
            [
              jsonEncode(<String, Object>{'blocks': const <Object>[]}),
              99,
              'page-1',
            ],
          ),
          'travel-book-project-json': (db, _) => db.customStatement(
            'UPDATE travel_book_projects SET editor_state_json = ?, updated_at = ? WHERE id = ?',
            [
              jsonEncode(<String, Object>{'cover': 'changed'}),
              99,
              'project-1',
            ],
          ),
          'trash-state': (db, _) => db.customStatement(
            'INSERT INTO patch5_trash_entries (id, operation_id, entity_kind, entity_id, snapshot_json, trashed_at, purge_after) VALUES (?, ?, ?, ?, ?, ?, ?)',
            [
              'backup-trash',
              'backup-trash-operation',
              'memory',
              'memory-1',
              '{}',
              1,
              2,
            ],
          ),
        };
        for (final entry in mutations.entries) {
          final appDir = await Directory.systemTemp.createTemp(
            'memory_map_backup_mutation_${entry.key}_',
          );
          final database = AppDatabase.forTesting(
            NativeDatabase(
              File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
            ),
          );
          await _seedBackupFixture(database, appDir.path);
          if (entry.key == 'trash-state') {
            await database.customStatement('''
            INSERT INTO patch5_operation_journal
              (id, kind, state, idempotency_key, payload_json, created_at, updated_at)
            VALUES ('backup-trash-operation', 'test', 'prepared', 'backup-trash-operation', '{}', 1, 1)
          ''');
          }
          var mutated = false;
          final result = await BackupService(
            database: database,
            documentsDirectoryProvider: () async => appDir,
            temporaryDirectoryProvider: () async => appDir,
            phaseObserver: (phase) async {
              if (!mutated && phase == BackupExportPhase.afterManifest) {
                mutated = true;
                await entry.value(database, appDir.path);
              }
            },
          ).exportBackup();
          expect(mutated, isTrue, reason: entry.key);
          expect(result.success, isFalse, reason: entry.key);
          expect(
            await appDir
                .list()
                .where((file) => file.path.endsWith('.zip'))
                .isEmpty,
            isTrue,
            reason: entry.key,
          );
          await database.close();
          await appDir.delete(recursive: true);
        }
      },
    );

    test(
      'mutation-window seams preserve a complete old generation or fail safely',
      () async {
        // These cases deliberately mutate the live source after the SQLite
        // snapshot.  A path/ownership mutation must fail at the generation
        // boundary; a byte-only mutation is allowed to complete only from the
        // immutable staged copy (the old coherent generation).
        final cases = <String, _BackupMutationCase>{
          'MUT-MEM-01 deleted-after-snapshot': _BackupMutationCase(
            BackupExportPhase.afterManifest,
            (db, root) => File(p.join(root, 'photos', 'photo-1.jpg')).delete(),
            mustFail: true,
          ),
          'MUT-MEM-02 added-after-snapshot': _BackupMutationCase(
            BackupExportPhase.afterManifest,
            (db, root) => db
                .into(db.photos)
                .insert(
                  PhotosCompanion.insert(
                    id: 'photo-added',
                    memoryEntryId: 'memory-1',
                    localPath: p.join(root, 'photos', 'added.jpg'),
                    createdAt: 10,
                  ),
                ),
            mustFail: true,
          ),
          'MUT-MEM-03 path-changed': _BackupMutationCase(
            BackupExportPhase.afterManifest,
            (db, root) => db.customStatement(
              'UPDATE photos SET local_path = ? WHERE id = ?',
              [p.join(root, 'photos', 'renamed.jpg'), 'photo-1'],
            ),
            mustFail: true,
          ),
          'MUT-TRIP-01 cover-added': _BackupMutationCase(
            BackupExportPhase.afterManifest,
            (db, root) => db.customStatement(
              'UPDATE trips SET cover_photo_path = ? WHERE id = ?',
              [p.join(root, 'photos', 'photo-1.jpg'), 'trip-1'],
            ),
            mustFail: true,
          ),
          'MUT-TB-01 page-json': _BackupMutationCase(
            BackupExportPhase.afterManifest,
            (db, _) => db.customStatement(
              'UPDATE travel_book_pages SET spec_json = ?, updated_at = ? WHERE id = ?',
              [
                jsonEncode(<String, Object>{'blocks': const <Object>[]}),
                77,
                'page-1',
              ],
            ),
            mustFail: true,
          ),
          'MUT-TB-02 project-json': _BackupMutationCase(
            BackupExportPhase.afterManifest,
            (db, _) => db.customStatement(
              'UPDATE travel_book_projects SET source_snapshot_json = ?, updated_at = ? WHERE id = ?',
              [
                jsonEncode(<String, Object>{'cover': 'changed'}),
                77,
                'project-1',
              ],
            ),
            mustFail: true,
          ),
          'MUT-CAT-01 owner-added': _BackupMutationCase(
            BackupExportPhase.afterManifest,
            (db, _) => db.customStatement(
              "INSERT INTO patch5_media_assets (id, original_path, state, created_at, updated_at) VALUES ('asset-added', '/missing.jpg', 'active', 1, 1)",
            ),
            mustFail: true,
          ),
          'MUT-TRASH-01 trash-state': _BackupMutationCase(
            BackupExportPhase.afterManifest,
            (db, _) => db.customStatement(
              "INSERT INTO patch5_trash_entries (id, operation_id, entity_kind, entity_id, snapshot_json, trashed_at, purge_after) VALUES ('trash-added', 'trash-op', 'memory', 'memory-1', '{}', 1, 2)",
            ),
            mustFail: true,
            before: (db) => db.customStatement(
              "INSERT INTO patch5_operation_journal (id, kind, state, idempotency_key, payload_json, created_at, updated_at) VALUES ('trash-op', 'test', 'prepared', 'trash-op', '{}', 1, 1)",
            ),
          ),
          'MUT-FS-01 disappears-before-stage': _BackupMutationCase(
            BackupExportPhase.beforeStageCopy,
            (db, root) => File(p.join(root, 'photos', 'photo-1.jpg')).delete(),
            mustFail: true,
          ),
          'MUT-FS-03 bytes-change-during-stage': _BackupMutationCase(
            BackupExportPhase.afterStageCopy,
            (db, root) => File(
              p.join(root, 'photos', 'photo-1.jpg'),
            ).writeAsString('new-live-bytes'),
            mustFail: false,
          ),
          'MUT-GEN-04 generation-during-zip': _BackupMutationCase(
            BackupExportPhase.beforeZipEntry,
            (db, _) => db.customStatement(
              "UPDATE travel_book_projects SET updated_at = 88 WHERE id = 'project-1'",
            ),
            mustFail: false,
          ),
        };

        for (final entry in cases.entries) {
          final root = await Directory.systemTemp.createTemp('backup_window_');
          final db = AppDatabase.forTesting(
            NativeDatabase(
              File(p.join(root.path, AppDatabaseFiles.sqliteFileName)),
            ),
          );
          await _seedBackupFixture(db, root.path);
          await entry.value.before?.call(db);
          var injected = false;
          final result = await BackupService(
            database: db,
            documentsDirectoryProvider: () async => root,
            temporaryDirectoryProvider: () async => root,
            phaseObserver: (phase) async {
              if (!injected && phase == entry.value.phase) {
                injected = true;
                await entry.value.mutate(db, root.path);
              }
            },
          ).exportBackup();
          expect(injected, isTrue, reason: entry.key);
          expect(
            result.success,
            isNot(entry.value.mustFail),
            reason: entry.key,
          );
          final names = await root
              .list()
              .map((e) => p.basename(e.path))
              .toList();
          if (entry.value.mustFail) {
            expect(
              names.where((name) => name.endsWith('.zip')),
              isEmpty,
              reason: entry.key,
            );
            expect(
              names.where((name) => name.endsWith('.partial')),
              isEmpty,
              reason: entry.key,
            );
          }
          expect(
            names.where(
              (name) => name.startsWith('.memory_map_backup_staging_'),
            ),
            isEmpty,
            reason: entry.key,
          );
          expect(
            await File(p.join(root.path, 'photos', 'cover.jpg')).exists(),
            isTrue,
            reason: entry.key,
          );
          await db.close();
          await root.delete(recursive: true);
        }
      },
    );

    test(
      'semantically identical Travel Book JSON keeps the generation stable',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'backup_json_stable_',
        );
        addTearDown(() => root.delete(recursive: true));
        final db = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(root.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(db.close);
        await _seedBackupFixture(db, root.path);
        var changed = false;
        final result = await BackupService(
          database: db,
          documentsDirectoryProvider: () async => root,
          temporaryDirectoryProvider: () async => root,
          phaseObserver: (phase) async {
            if (!changed && phase == BackupExportPhase.afterManifest) {
              changed = true;
              final raw = await db
                  .customSelect(
                    "SELECT spec_json FROM travel_book_pages WHERE id = 'page-1'",
                  )
                  .getSingle();
              final original = jsonDecode(raw.read<String>('spec_json')) as Map;
              final reordered = <String, Object?>{
                for (final key in original.keys.toList().reversed)
                  key.toString(): original[key],
              };
              await db.customStatement(
                'UPDATE travel_book_pages SET spec_json = ? WHERE id = ?',
                [jsonEncode(reordered), 'page-1'],
              );
            }
          },
        ).exportBackup();
        expect(changed, isTrue);
        expect(result.success, isTrue);
      },
    );

    test(
      'streaming ZIP benchmark records five bounded-memory exports',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_backup_benchmark_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(database.close);
        await _seedBackupFixture(database, appDir.path);
        final service = BackupService(
          database: database,
          documentsDirectoryProvider: () async => appDir,
          temporaryDirectoryProvider: () async => appDir,
        );
        final samples = <int>[];

        for (var iteration = 0; iteration < 5; iteration += 1) {
          final watch = Stopwatch()..start();
          final result = await service.exportBackup();
          watch.stop();
          expect(result.success, isTrue);
          samples.add(watch.elapsedMilliseconds);
        }

        final sorted = [...samples]..sort();
        // Kept in the test log so CI captures a comparable per-fixture baseline.
        debugPrint(
          'PATCH5_ZIP_BENCHMARK_MS runs=$samples '
          'median=${sorted[2]} min=${sorted.first} max=${sorted.last}',
        );
      },
    );

    test('same completed archive is a deterministic no-op', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_idempotent_source_',
      );
      final targetDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_idempotent_target_',
      );
      addTearDown(() => sourceDir.delete(recursive: true));
      addTearDown(() => targetDir.delete(recursive: true));
      final database = AppDatabase.forTesting(
        NativeDatabase(
          File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
        ),
      );
      addTearDown(database.close);
      await _seedBackupFixture(database, sourceDir.path);
      final backup = await BackupService(
        database: database,
        documentsDirectoryProvider: () async => sourceDir,
        temporaryDirectoryProvider: () async => sourceDir,
      ).exportBackup();
      expect(backup.success, isTrue);

      final restore = RestoreService(
        documentsDirectoryProvider: () async => targetDir,
      );
      final first = await restore.restoreBackup(backup.filePath!);
      final second = await restore.restoreBackup(backup.filePath!);

      expect(first.success, isTrue);
      expect(first.outcome, RestoreOutcome.completed);
      expect(second.success, isTrue);
      expect(second.outcome, RestoreOutcome.alreadyImported);
      expect(
        await File(
          p.join(targetDir.path, 'photos', 'photo-1.jpg'),
        ).readAsString(),
        'photo',
      );
    });

    test(
      'concurrent restore callers are rejected at the service boundary',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_concurrent_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_concurrent_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(database.close);
        await _seedBackupFixture(database, sourceDir.path);
        final backup = await BackupService(
          database: database,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();

        final entered = Completer<void>();
        final release = Completer<void>();
        final restore = RestoreService(
          documentsDirectoryProvider: () async => targetDir,
          restoredFileWriter: (file, bytes) async {
            if (p.split(file.path).contains('photos') && !entered.isCompleted) {
              entered.complete();
              await release.future;
            }
            await file.writeAsBytes(bytes, flush: true);
          },
        );
        final first = restore.restoreBackup(backup.filePath!);
        await entered.future;
        final second = await restore.restoreBackup(backup.filePath!);
        release.complete();

        expect(second.success, isFalse);
        expect(second.outcome, RestoreOutcome.alreadyRunning);
        expect((await first).outcome, RestoreOutcome.completed);
      },
    );

    test('backup refuses a snapshot while restore owns live files', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_backup_lock_source_',
      );
      final targetDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_backup_lock_target_',
      );
      addTearDown(() => sourceDir.delete(recursive: true));
      addTearDown(() => targetDir.delete(recursive: true));
      final source = AppDatabase.forTesting(
        NativeDatabase(
          File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
        ),
      );
      addTearDown(source.close);
      await _seedBackupFixture(source, sourceDir.path);
      final archive = await BackupService(
        database: source,
        documentsDirectoryProvider: () async => sourceDir,
        temporaryDirectoryProvider: () async => sourceDir,
      ).exportBackup();
      expect(archive.success, isTrue);

      final target = AppDatabase.forTesting(
        NativeDatabase(
          File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
        ),
      );
      addTearDown(target.close);
      await _seedBackupFixture(target, targetDir.path);
      final entered = Completer<void>();
      final release = Completer<void>();
      final restore = RestoreService(
        documentsDirectoryProvider: () async => targetDir,
        restoredFileWriter: (file, bytes) async {
          if (p.split(file.path).contains('photos') && !entered.isCompleted) {
            entered.complete();
            await release.future;
          }
          await file.writeAsBytes(bytes, flush: true);
        },
      );
      final inFlight = restore.restoreBackup(archive.filePath!);
      await entered.future;

      final backupDuringRestore = await BackupService(
        database: target,
        documentsDirectoryProvider: () async => targetDir,
        temporaryDirectoryProvider: () async => targetDir,
      ).exportBackup();
      release.complete();
      final restored = await inFlight;

      expect(backupDuringRestore.success, isFalse);
      expect(backupDuringRestore.outcome, BackupOutcome.restoreInProgress);
      expect(restored.success, isTrue);
    });

    test(
      'journal replacement interruption retains recoverable previous data',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'restore_atomic_source_',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'restore_atomic_target_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        addTearDown(() => targetDir.delete(recursive: true));
        final source = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(source.close);
        await _seedBackupFixture(source, sourceDir.path);
        final backup = await BackupService(
          database: source,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();
        expect(backup.success, isTrue);
        final target = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        await _seedBackupFixture(target, targetDir.path);
        await target.customStatement(
          "UPDATE memory_entries SET title = 'previous' WHERE id = 'memory-1'",
        );
        await target.close();

        final overrides = _InterruptJournalReplacement();
        final interrupted = await IOOverrides.runWithIOOverrides(
          () => RestoreService(
            documentsDirectoryProvider: () async => targetDir,
          ).restoreBackup(backup.filePath!),
          overrides,
        );
        expect(interrupted.outcome, RestoreOutcome.recoveryRequired);
        expect(overrides.replacements, 2);
        final recovery = await RestoreService(
          documentsDirectoryProvider: () async => targetDir,
        ).recoverInterruptedRestoresAtStartup();
        expect(recovery.isSafe, isTrue, reason: recovery.errorCode);
        final raw = sqlite.sqlite3.open(
          p.join(targetDir.path, AppDatabaseFiles.sqliteFileName),
        );
        try {
          expect(
            raw
                .select(
                  "SELECT title FROM memory_entries WHERE id = 'memory-1'",
                )
                .single['title'],
            'previous',
          );
          expect(
            await File(
              p.join(targetDir.path, 'photos', 'photo-1.jpg'),
            ).exists(),
            isTrue,
          );
        } finally {
          raw.close();
        }
      },
    );

    test('reconstructed startup recovery restores live database once', () async {
      final appDir = await Directory.systemTemp.createTemp(
        'memory_map_restore_restart_',
      );
      addTearDown(() => appDir.delete(recursive: true));
      final live = File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName));
      final database = AppDatabase.forTesting(NativeDatabase(live));
      await _seedBackupFixture(database, appDir.path);
      await database.close();

      final rollback = Directory(p.join(appDir.path, '.restore_rollback_kill'));
      await rollback.create();
      final rollbackDatabase = File(p.join(rollback.path, 'database'));
      await live.rename(rollbackDatabase.path);
      await File(p.join(rollback.path, 'manifest.json')).writeAsString(
        jsonEncode(<String, Object>{
          'version': 2,
          'committed': false,
          'originalLocations': <String, String?>{
            live.path: rollbackDatabase.path,
          },
        }),
        flush: true,
      );

      // Fresh services model a process restart; no in-memory recovery state is
      // reused between the two startup passes.
      final firstRecovery = await RestoreService(
        documentsDirectoryProvider: () async => appDir,
      ).recoverInterruptedRestoresAtStartup();
      final secondRecovery = await RestoreService(
        documentsDirectoryProvider: () async => appDir,
      ).recoverInterruptedRestoresAtStartup();

      expect(firstRecovery.isSafe, isTrue);
      expect(firstRecovery.recovered, 1);
      expect(await live.exists(), isTrue);
      expect(await rollback.exists(), isFalse);
      expect(secondRecovery.isSafe, isTrue);
      expect(secondRecovery.recovered, 0);
      final raw = sqlite.sqlite3.open(live.path);
      addTearDown(raw.close);
      expect(
        raw.select("SELECT id FROM memory_entries WHERE id = 'memory-1'"),
        hasLength(1),
      );
    });

    test(
      'validated promoted candidate commits on reconstructed startup',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_commit_restart_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final live = File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName));
        final candidate = AppDatabase.forTesting(NativeDatabase(live));
        await _seedBackupFixture(candidate, appDir.path);
        await candidate.close();

        final rollback = Directory(
          p.join(appDir.path, '.restore_rollback_committed'),
        );
        await rollback.create();
        final oldDatabase = File(p.join(rollback.path, 'database'));
        await oldDatabase.writeAsBytes(await live.readAsBytes(), flush: true);
        await File(p.join(rollback.path, 'manifest.json')).writeAsString(
          jsonEncode(<String, Object>{
            'version': 3,
            'phase': 'liveValidated',
            'originalLocations': <String, String?>{live.path: oldDatabase.path},
          }),
          flush: true,
        );

        final recovery = await RestoreService(
          documentsDirectoryProvider: () async => appDir,
        ).recoverInterruptedRestoresAtStartup();

        expect(recovery.isSafe, isTrue);
        expect(recovery.recovered, 1);
        expect(await live.exists(), isTrue);
        expect(await rollback.exists(), isFalse);
      },
    );

    test(
      'committed recovery keeps rollback evidence when live DB is invalid',
      () async {
        final appDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_committed_invalid_',
        );
        addTearDown(() => appDir.delete(recursive: true));
        final live = File(p.join(appDir.path, AppDatabaseFiles.sqliteFileName));
        await live.writeAsString('not-a-sqlite-database', flush: true);
        final rollback = Directory(
          p.join(appDir.path, '.restore_rollback_invalid_commit'),
        );
        await rollback.create();
        final original = File(p.join(rollback.path, 'database'));
        final originalDb = AppDatabase.forTesting(NativeDatabase(original));
        await _seedBackupFixture(originalDb, rollback.path);
        await originalDb.close();
        await File(p.join(rollback.path, 'manifest.json')).writeAsString(
          jsonEncode(<String, Object>{
            'version': 3,
            'phase': 'committed',
            'originalLocations': <String, String?>{live.path: original.path},
          }),
          flush: true,
        );

        final recovery = await RestoreService(
          documentsDirectoryProvider: () async => appDir,
        ).recoverInterruptedRestoresAtStartup();

        expect(recovery.isSafe, isFalse);
        expect(recovery.errorCode, 'restore_recovery_committed_live_invalid');
        expect(await rollback.exists(), isTrue);
        expect(await original.exists(), isTrue);
      },
    );

    test(
      'every durable restore interruption point recovers from a fresh service',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'memory_map_restore_fault_source_',
        );
        addTearDown(() => sourceDir.delete(recursive: true));
        final source = AppDatabase.forTesting(
          NativeDatabase(
            File(p.join(sourceDir.path, AppDatabaseFiles.sqliteFileName)),
          ),
        );
        addTearDown(source.close);
        await _seedBackupFixture(source, sourceDir.path);
        await source.customStatement(
          "UPDATE memory_entries SET title = 'incoming' WHERE id = 'memory-1'",
        );
        final backup = await BackupService(
          database: source,
          documentsDirectoryProvider: () async => sourceDir,
          temporaryDirectoryProvider: () async => sourceDir,
        ).exportBackup();
        expect(backup.success, isTrue);

        const points = <RestoreFaultPoint>[
          RestoreFaultPoint.afterArchiveValidation,
          RestoreFaultPoint.afterStagedDatabaseValidation,
          RestoreFaultPoint.afterMediaStaged,
          RestoreFaultPoint.afterJournalPrepared,
          RestoreFaultPoint.afterLiveMoved,
          RestoreFaultPoint.afterCandidateDatabasePromoted,
          RestoreFaultPoint.afterCandidateMediaPromoted,
          RestoreFaultPoint.beforeLiveValidation,
          RestoreFaultPoint.afterLiveValidation,
          RestoreFaultPoint.beforeCommit,
          RestoreFaultPoint.afterCommit,
          RestoreFaultPoint.beforeCleanup,
        ];

        for (final point in points) {
          final targetDir = await Directory.systemTemp.createTemp(
            'memory_map_restore_fault_${point.name}_',
          );
          addTearDown(() => targetDir.delete(recursive: true));
          final target = AppDatabase.forTesting(
            NativeDatabase(
              File(p.join(targetDir.path, AppDatabaseFiles.sqliteFileName)),
            ),
          );
          await _seedBackupFixture(target, targetDir.path);
          await target.customStatement(
            "UPDATE memory_entries SET title = 'previous' WHERE id = 'memory-1'",
          );
          await target.close();

          final interrupted = await RestoreService(
            documentsDirectoryProvider: () async => targetDir,
            faultInjector: (actual) {
              if (actual == point) {
                throw RestoreSimulatedProcessInterruption(point);
              }
            },
          ).restoreBackup(backup.filePath!);
          expect(interrupted.outcome, RestoreOutcome.recoveryRequired);

          // This is deliberately a new service instance: recovery must derive
          // its decision from the persisted journal, not the interrupted
          // instance's fields.
          final firstRecovery = await RestoreService(
            documentsDirectoryProvider: () async => targetDir,
          ).recoverInterruptedRestoresAtStartup();
          final secondRecovery = await RestoreService(
            documentsDirectoryProvider: () async => targetDir,
          ).recoverInterruptedRestoresAtStartup();
          expect(firstRecovery.isSafe, isTrue, reason: point.name);
          expect(secondRecovery.isSafe, isTrue, reason: point.name);
          expect(secondRecovery.recovered, 0, reason: point.name);

          final raw = sqlite.sqlite3.open(
            p.join(targetDir.path, AppDatabaseFiles.sqliteFileName),
            mode: sqlite.OpenMode.readOnly,
          );
          try {
            final title = raw
                .select(
                  "SELECT title FROM memory_entries WHERE id = 'memory-1'",
                )
                .single['title'];
            final candidateWins =
                point == RestoreFaultPoint.afterLiveValidation ||
                point == RestoreFaultPoint.beforeCommit ||
                point == RestoreFaultPoint.afterCommit ||
                point == RestoreFaultPoint.beforeCleanup;
            expect(
              title,
              candidateWins ? 'incoming' : 'previous',
              reason: point.name,
            );
          } finally {
            raw.close();
          }
          expect(
            await File(
              p.join(targetDir.path, 'photos', 'photo-1.jpg'),
            ).exists(),
            isTrue,
            reason: point.name,
          );
          expect(
            await Directory(targetDir.path).list().where((entity) {
              final name = p.basename(entity.path);
              return name.startsWith('.restore_staging_') ||
                  name.startsWith('.restore_rollback_');
            }).isEmpty,
            isTrue,
            reason: point.name,
          );
        }
      },
    );
  });
}

Future<void> _seedBackupFixture(AppDatabase db, String appDirPath) async {
  final photosDir = Directory(p.join(appDirPath, 'photos'));
  final thumbsDir = Directory(p.join(appDirPath, 'thumbs'));
  await photosDir.create(recursive: true);
  await thumbsDir.create(recursive: true);
  await File(p.join(photosDir.path, 'photo-1.jpg')).writeAsString('photo');
  await File(p.join(thumbsDir.path, 'photo-1.jpg')).writeAsString('thumb');
  await File(p.join(photosDir.path, 'cover.jpg')).writeAsString('cover');

  await seedUserPoi(
    db,
    id: 'poi-1',
    destinationStableId: 'place-1',
    countryIso2: 'TR',
    name: 'Museum',
    lat: 41.0,
    lon: 29.0,
    categoryKey: 'museum',
  );
  await db
      .into(db.trips)
      .insert(
        TripsCompanion.insert(
          id: 'trip-1',
          title: 'Trip',
          coverPhotoPath: Value(p.join(photosDir.path, 'cover.jpg')),
          createdAt: 1,
        ),
      );
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-1',
          poiId: const Value('poi-1'),
          travelPlaceId: const Value('place-1'),
          tripId: const Value('trip-1'),
          title: const Value('Recent WAL memory'),
          entryDateTime: 2,
        ),
      );
  await seedUserPoiMemoryGeoLink(
    db,
    memoryId: 'memory-1',
    userPoiId: 'poi-1',
    destinationStableId: 'place-1',
    countryIso2: 'TR',
    snapshotName: 'Museum',
    lat: 41.0,
    lon: 29.0,
    categoryKey: 'museum',
  );
  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'photo-1',
          memoryEntryId: 'memory-1',
          localPath: p.join(photosDir.path, 'photo-1.jpg'),
          thumbnailPath: Value(p.join(thumbsDir.path, 'photo-1.jpg')),
          createdAt: 3,
        ),
      );
  await db
      .into(db.travelBookProjects)
      .insert(
        TravelBookProjectsCompanion.insert(
          id: 'project-1',
          sourceTripId: const Value('trip-1'),
          title: 'Book',
          themeId: 'modernMagazine',
          localeTag: 'en',
          createdAt: 4,
          updatedAt: 4,
        ),
      );
  await db
      .into(db.travelBookPages)
      .insert(
        TravelBookPagesCompanion.insert(
          id: 'page-1',
          projectId: 'project-1',
          pageNumber: 1,
          pageKind: 'memory',
          templateId: 'photoStory',
          specJson: jsonEncode({
            'pageKind': 'memory',
            'templateId': 'photoStory',
            'blocks': [
              {
                'type': 'photo',
                'slot': 0,
                'photoId': 'photo-1',
                'localPath': p.join(photosDir.path, 'photo-1.jpg'),
                'thumbnailPath': p.join(thumbsDir.path, 'photo-1.jpg'),
                'width': 100,
                'height': 100,
                'aspectRatio': 1.0,
                'source': 'generated',
              },
            ],
          }),
          createdAt: 5,
          updatedAt: 5,
        ),
      );
}

Future<void> _seedAdditiveScaleFixture(
  AppDatabase db, {
  required String prefix,
  required int memoryCount,
  required int visitedPlaceCount,
}) async {
  final placeCount = memoryCount > visitedPlaceCount
      ? memoryCount
      : visitedPlaceCount;
  for (var index = 0; index < placeCount; index += 1) {
    final placeId = '$prefix-place-$index';
    if (index < memoryCount) {
      final memoryId = '$prefix-memory-$index';
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: memoryId,
              travelPlaceId: Value(placeId),
              title: Value('$prefix Memory $index'),
              entryDateTime:
                  100000 + (index * 100) + (prefix == 'backup' ? 1 : 0),
            ),
          );
      await seedReferenceMemoryGeoLink(
        db,
        memoryId: memoryId,
        destinationStableId: placeId,
        countryIso2: 'TR',
        snapshotName: '$prefix City $index',
        lat: 30.0 + index + (prefix == 'backup' ? 0.25 : 0.0),
        lon: 40.0 + index + (prefix == 'backup' ? 0.25 : 0.0),
      );
    }
    if (index < visitedPlaceCount) {
      final timestamp = 200000 + (index * 100) + (prefix == 'backup' ? 1 : 0);
      await seedManualVisit(
        db,
        id: '$prefix-visit-$index',
        subjectKind: 'place',
        subjectId: placeId,
        visitedAt: timestamp,
      );
    }
  }
}

Future<int> _rowCount(AppDatabase db, String table) async {
  final row = await db
      .customSelect('SELECT COUNT(*) AS count FROM $table')
      .getSingle();
  return row.read<int>('count');
}

Future<int> _whereCount(
  AppDatabase db,
  String table,
  String column,
  String value,
) async {
  final row = await db
      .customSelect(
        'SELECT COUNT(*) AS count FROM $table WHERE $column = ?',
        variables: [Variable.withString(value)],
      )
      .getSingle();
  return row.read<int>('count');
}

Future<void> _seedMergeTargetFixture(AppDatabase db, String appDirPath) async {
  final photosDir = Directory(p.join(appDirPath, 'photos'));
  await photosDir.create(recursive: true);
  final photo = File(p.join(photosDir.path, 'target.jpg'));
  await photo.writeAsString('target-photo');
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'target-memory',
          travelPlaceId: const Value('target-place'),
          title: const Value('Existing memory'),
          entryDateTime: 20,
        ),
      );
  await seedReferenceMemoryGeoLink(
    db,
    memoryId: 'target-memory',
    destinationStableId: 'target-place',
    countryIso2: 'US',
    snapshotName: 'New York',
    lat: 40.7,
    lon: -74.0,
  );
  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'target-photo',
          memoryEntryId: 'target-memory',
          localPath: photo.path,
          createdAt: 20,
        ),
      );
  await db.customStatement('''
    INSERT INTO patch5_visit_records
      (id, subject_kind, subject_id, source, visited_at,
       created_at, updated_at, deleted_at)
    VALUES ('target-visit', 'place', 'target-place', 'manual', 20, 20, 20, NULL)
  ''');
}

Future<void> _seedMergeDuplicateFixture(
  AppDatabase db,
  String appDirPath,
) async {
  final photosDir = Directory(p.join(appDirPath, 'photos'));
  await photosDir.create(recursive: true);
  final photo = File(p.join(photosDir.path, 'same-content.jpg'));
  await photo.writeAsString('photo');
  await seedUserPoi(
    db,
    id: 'target-poi-duplicate',
    destinationStableId: 'target-place-duplicate',
    countryIso2: 'TR',
    name: 'Museum',
    lat: 41.0,
    lon: 29.0,
    categoryKey: 'museum',
  );
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'target-memory-duplicate',
          poiId: const Value('target-poi-duplicate'),
          travelPlaceId: const Value('target-place-duplicate'),
          title: const Value('Recent WAL memory'),
          entryDateTime: 2,
        ),
      );
  await seedUserPoiMemoryGeoLink(
    db,
    memoryId: 'target-memory-duplicate',
    userPoiId: 'target-poi-duplicate',
    destinationStableId: 'target-place-duplicate',
    countryIso2: 'TR',
    snapshotName: 'Museum',
    lat: 41.0,
    lon: 29.0,
    categoryKey: 'museum',
  );
  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'target-photo-duplicate',
          memoryEntryId: 'target-memory-duplicate',
          localPath: photo.path,
          createdAt: 3,
        ),
      );
}

class _BackupMutationCase {
  const _BackupMutationCase(
    this.phase,
    this.mutate, {
    required this.mustFail,
    this.before,
  });

  final BackupExportPhase phase;
  final Future<void> Function(AppDatabase database, String root) mutate;
  final Future<void> Function(AppDatabase database)? before;
  final bool mustFail;
}

Future<File> _databaseFileFromBackup(String zipPath, Directory tempDir) async {
  final archive = ZipDecoder().decodeBytes(await File(zipPath).readAsBytes());
  final entry = archive.firstWhere((file) => file.name == 'memory_map.db');
  final out = File(p.join(tempDir.path, 'backup_probe.sqlite'));
  await out.writeAsBytes(entry.content as List<int>, flush: true);
  return out;
}

Future<File> _rewriteBackupMetadata(
  File source,
  Directory outputDirectory,
  void Function(Map<String, dynamic> metadata) update,
) async {
  final archive = ZipDecoder().decodeBytes(
    await source.readAsBytes(),
    verify: true,
  );
  final rewritten = Archive();
  for (final entry in archive) {
    if (!entry.isFile) {
      rewritten.addFile(entry);
      continue;
    }
    if (entry.name != BackupArchivePolicy.metadataEntryName) {
      rewritten.addFile(
        ArchiveFile(entry.name, entry.size, entry.content as List<int>),
      );
      continue;
    }
    final metadata =
        jsonDecode(utf8.decode(entry.content as List<int>))
            as Map<String, dynamic>;
    update(metadata);
    final bytes = utf8.encode(jsonEncode(metadata));
    rewritten.addFile(ArchiveFile(entry.name, bytes.length, bytes));
  }
  final output = File(p.join(outputDirectory.path, 'rewritten_backup.zip'));
  await output.writeAsBytes(ZipEncoder().encode(rewritten), flush: true);
  return output;
}

void _createLegacySchema13Database(File file) {
  final raw = sqlite.sqlite3.open(file.path);
  try {
    raw.execute('PRAGMA foreign_keys = OFF');
    raw.execute('''
      CREATE TABLE countries (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'default',
        visited_at INTEGER NULL,
        lat REAL NOT NULL,
        lon REAL NOT NULL,
        place_hydration_state TEXT NOT NULL DEFAULT 'none',
        places_hydrated_at INTEGER NULL
      )
    ''');
    raw.execute('''
      CREATE TABLE travel_places (
        id TEXT NOT NULL PRIMARY KEY,
        country_id TEXT NOT NULL REFERENCES countries(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        source TEXT NOT NULL DEFAULT 'unknown',
        hydration_state TEXT NOT NULL DEFAULT 'stub',
        status TEXT NOT NULL DEFAULT 'default',
        visited_at INTEGER NULL,
        lat REAL NOT NULL,
        lon REAL NOT NULL,
        geoname_id TEXT NULL,
        feature_code TEXT NOT NULL DEFAULT 'PPL',
        admin_level INTEGER NOT NULL DEFAULT 1,
        parent_id TEXT NULL,
        population INTEGER NOT NULL DEFAULT 0,
        importance_score REAL NOT NULL DEFAULT 0,
        is_loaded INTEGER NOT NULL DEFAULT 0,
        last_seeded_at INTEGER NULL,
        poi_hydration_state TEXT NOT NULL DEFAULT 'none',
        pois_hydrated_at INTEGER NULL,
        is_capital INTEGER NOT NULL DEFAULT 0,
        user_promoted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    raw.execute('''
      CREATE TABLE pois (
        id TEXT NOT NULL PRIMARY KEY,
        travel_place_id TEXT NOT NULL
          REFERENCES travel_places(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        source TEXT NOT NULL DEFAULT 'unknown',
        hydration_state TEXT NOT NULL DEFAULT 'stub',
        type TEXT NOT NULL DEFAULT 'general',
        status TEXT NOT NULL DEFAULT 'default',
        lat REAL NOT NULL,
        lon REAL NOT NULL,
        is_predefined INTEGER NOT NULL DEFAULT 0,
        is_user_created INTEGER NOT NULL DEFAULT 0,
        otm_xid TEXT NULL,
        description TEXT NULL,
        image_url TEXT NULL,
        details_hydrated_at INTEGER NULL,
        wikidata_id TEXT NULL,
        last_localization_failed_at INTEGER NULL
      )
    ''');
    raw.execute('''
      CREATE TABLE memory_entries (
        id TEXT NOT NULL PRIMARY KEY,
        poi_id TEXT NULL REFERENCES pois(id) ON DELETE CASCADE,
        title TEXT NULL,
        note TEXT NULL,
        entry_date_time INTEGER NOT NULL,
        rating INTEGER NULL
      )
    ''');
    raw.execute('''
      CREATE TABLE photos (
        id TEXT NOT NULL PRIMARY KEY,
        memory_entry_id TEXT NOT NULL
          REFERENCES memory_entries(id) ON DELETE CASCADE,
        local_path TEXT NOT NULL,
        thumbnail_path TEXT NULL,
        created_at INTEGER NOT NULL,
        exif_data TEXT NULL
      )
    ''');
    raw.execute(
      "INSERT INTO countries (id, name, lat, lon) VALUES ('TR', 'Turkey', 39.0, 35.0)",
    );
    raw.execute(
      "INSERT INTO travel_places (id, country_id, name, lat, lon) VALUES ('place-1', 'TR', 'Istanbul', 41.0, 29.0)",
    );
    raw.execute(
      "INSERT INTO pois (id, travel_place_id, name, lat, lon) VALUES ('poi-1', 'place-1', 'Museum', 41.0, 29.0)",
    );
    raw.execute(
      "INSERT INTO memory_entries (id, poi_id, title, entry_date_time) VALUES ('memory-1', 'poi-1', 'Legacy memory', 1)",
    );
    raw.execute(
      "INSERT INTO photos (id, memory_entry_id, local_path, created_at) VALUES ('photo-1', 'memory-1', '/old/photos/photo-1.jpg', 2)",
    );
    raw.execute('PRAGMA user_version = 13');
  } finally {
    raw.close();
  }
}

Future<String> _createBackupZipForDatabase(
  File dbFile,
  Directory tempDir, {
  required int schemaVersion,
}) async {
  final databaseBytes = await dbFile.readAsBytes();
  final databaseDigest = sha256.convert(databaseBytes).toString();
  final archive = Archive()
    ..addFile(
      ArchiveFile(
        BackupArchivePolicy.databaseEntryName,
        databaseBytes.length,
        databaseBytes,
      ),
    );
  final metadataBytes = utf8.encode(
    jsonEncode({
      'version': BackupArchivePolicy.formatVersion,
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'photoCount': 0,
      'thumbCount': 0,
      'integrity': {
        'algorithm': 'sha256',
        'entries': {
          BackupArchivePolicy.databaseEntryName: {
            'bytes': databaseBytes.length,
            'sha256': databaseDigest,
          },
        },
      },
    }),
  );
  archive.addFile(
    ArchiveFile(
      BackupArchivePolicy.metadataEntryName,
      metadataBytes.length,
      metadataBytes,
    ),
  );

  final zipPath = p.join(tempDir.path, 'unsupported_schema_backup.zip');
  await File(zipPath).writeAsBytes(ZipEncoder().encode(archive));
  return zipPath;
}

// Interrupt inside a journal update, after the replacement bytes were flushed
// but before rename. Checkpoints between phases cannot exercise this window.
final class _InterruptJournalReplacement extends IOOverrides {
  final Zone parentZone = Zone.current;
  int replacements = 0;

  @override
  Future<FileSystemEntityType> fseGetType(String path, bool followLinks) =>
      parentZone.run(
        () => FileSystemEntity.type(path, followLinks: followLinks),
      );

  @override
  File createFile(String path) {
    final file = super.createFile(path);
    return p.basename(path) == 'manifest.json.tmp'
        ? _InterruptedJournalFile(file, this)
        : file;
  }
}

class _InterruptedJournalFile implements File {
  final File delegate;
  final _InterruptJournalReplacement overrides;
  _InterruptedJournalFile(this.delegate, this.overrides);

  @override
  String get path => delegate.path;

  @override
  Future<File> writeAsString(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) => delegate.writeAsString(
    contents,
    mode: mode,
    encoding: encoding,
    flush: flush,
  );

  @override
  Future<File> rename(String newPath) {
    overrides.replacements++;
    if (overrides.replacements == 2) {
      throw const RestoreSimulatedProcessInterruption(
        RestoreFaultPoint.afterLiveMoved,
      );
    }
    return delegate.rename(newPath);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ValidatedRestoreForResumeTest extends RestoreService {
  @override
  Future<RestoreValidation> validateBackup(String zipPath) async =>
      const RestoreValidation(isValid: true);
}
