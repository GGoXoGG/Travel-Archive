import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../database/app_database.dart';
import '../database/database_failure.dart';
import '../database/database_integrity.dart';
import '../operations/reversible_operation.dart';
import '../operations/patch5_operation_store.dart';
import '../utils/id_generator.dart';
import 'backup_archive_policy.dart';
import 'device_storage_space_probe.dart';
import 'encrypted_backup_container.dart';
import 'provider_log_sanitizer.dart';
import 'restore_service.dart';

/// Test seam for deterministic mutation-window verification. Production
/// callers never provide it, so it has no runtime scheduling behavior.
enum BackupExportPhase {
  afterSnapshot,
  afterManifest,
  beforeStageCopy,
  afterStageCopy,
  beforeFingerprint,
  afterFingerprint,
  beforeZipEntry,
  beforePublish,
}

/// Exports the mutable user database and user-owned media as a local ZIP.
///
/// The bundled reference database is intentionally excluded. A consistent
/// SQLite snapshot is created before archive assembly so WAL-backed writes are
/// included without copying a live database file.
class BackupService {
  static const _stagingAbandonmentAge = Duration(hours: 1);
  static const _encryptedBackupSafetyReserveBytes = 32 * 1024 * 1024;
  static final DeviceStorageSpaceProbe _storageSpaceProbe =
      DeviceStorageSpaceProbe();
  final AppDatabase? _database;
  final Future<Directory> Function() _documentsDirectoryProvider;
  final Future<Directory> Function() _temporaryDirectoryProvider;
  final BackupArchivePolicy _archivePolicy;
  final EncryptedBackupContainer _encryptedContainer;
  final Future<int> Function(Directory directory) _availableBytesProvider;
  final Future<void> Function(BackupExportPhase phase)? _phaseObserver;
  final OperationCoordinator? _operationCoordinator;
  final Future<String> Function() _appVersionProvider;
  bool _exporting = false;
  bool _encrypting = false;

  BackupService({
    AppDatabase? database,
    Future<Directory> Function()? documentsDirectoryProvider,
    Future<Directory> Function()? temporaryDirectoryProvider,
    BackupArchivePolicy archivePolicy = const BackupArchivePolicy(),
    EncryptedBackupContainer? encryptedContainer,
    Future<int> Function(Directory directory)? availableBytesProvider,
    Future<void> Function(BackupExportPhase phase)? phaseObserver,
    OperationCoordinator? operationCoordinator,
    Future<String> Function()? appVersionProvider,
  }) : _database = database,
       _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _temporaryDirectoryProvider =
           temporaryDirectoryProvider ?? getTemporaryDirectory,
       _archivePolicy = archivePolicy,
       _encryptedContainer = encryptedContainer ?? EncryptedBackupContainer(),
       _availableBytesProvider =
           availableBytesProvider ?? _availableBytesForDirectory,
       _phaseObserver = phaseObserver,
       _operationCoordinator = operationCoordinator,
       _appVersionProvider = appVersionProvider ?? _runtimeAppVersion;

  /// Wraps the backup ZIP in an optional portable encrypted v2
  /// container. Plain backup/export remains untouched for compatibility.
  Future<BackupResult> exportEncryptedBackup({
    required String password,
    String fileNameLabel = 'my_backup',
    void Function(String status, double progress)? onProgress,
    OperationCancellationToken? cancellationToken,
  }) async {
    if (_exporting || _encrypting) {
      return const BackupResult(
        success: false,
        outcome: BackupOutcome.alreadyRunning,
        error: 'A backup export is already running.',
      );
    }
    return _runWithDataPlaneLease(
      () => _exportEncryptedBackupInternal(
        password: password,
        fileNameLabel: fileNameLabel,
        onProgress: onProgress,
        cancellationToken: cancellationToken,
      ),
    );
  }

  Future<BackupResult> _exportEncryptedBackupInternal({
    required String password,
    required String fileNameLabel,
    void Function(String status, double progress)? onProgress,
    OperationCancellationToken? cancellationToken,
  }) async {
    final plain = await _exportBackupInternal(
      fileNameLabel: fileNameLabel,
      onProgress: (status, progress) =>
          _reportProgress(onProgress, status, progress * 0.7),
      cancellationToken: cancellationToken,
    );
    if (!plain.success || plain.filePath == null) return plain;

    _encrypting = true;
    final plainZip = File(plain.filePath!);
    try {
      cancellationToken?.throwIfCancelled();
      final destinationDirectory = await _temporaryDirectoryProvider();
      final plainLength = await plainZip.length();
      final requiredEncryptionBytes =
          EncryptedBackupContainer.estimatedEncryptedLength(plainLength) +
          _encryptedBackupSafetyReserveBytes;
      await _ensureAvailableCapacity(
        directory: destinationDirectory,
        requiredBytes: requiredEncryptionBytes,
        operationCode: 'backup_encryption_space_insufficient',
        safeMessage:
            'There is not enough free storage to encrypt the backup safely.',
      );
      final result = await _encryptedContainer.encryptZip(
        sourceZip: plainZip,
        destinationDirectory: destinationDirectory,
        password: password,
        outputName:
            p.basenameWithoutExtension(plainZip.path) +
            EncryptedBackupContainer.extension,
        cancellationToken: cancellationToken,
        onProgress: (status, progress) =>
            _reportProgress(onProgress, status, 0.7 + (progress * 0.3)),
      );
      if (result.cancelled) {
        return const BackupResult(
          success: false,
          outcome: BackupOutcome.cancelled,
          cancelled: true,
        );
      }
      final encrypted = File(result.filePath!);
      final stat = await encrypted.stat();
      return BackupResult(
        success: true,
        outcome: BackupOutcome.completed,
        filePath: encrypted.path,
        fileName: p.basename(encrypted.path),
        sizeBytes: stat.size,
        sizeFormatted: _formatBytes(stat.size),
        photoCount: plain.photoCount,
      );
    } on OperationCancelledException {
      return const BackupResult(
        success: false,
        outcome: BackupOutcome.cancelled,
        cancelled: true,
      );
    } on DatabaseFailure catch (error) {
      _debugFailure('encrypted_backup_failed', error);
      return BackupResult(
        success: false,
        outcome: BackupOutcome.failedSafely,
        error: error.safeMessage,
      );
    } on EncryptedBackupException catch (error) {
      _debugEncryptedFailure(error);
      return const BackupResult(
        success: false,
        outcome: BackupOutcome.failedSafely,
        error: 'The encrypted backup could not be created safely.',
      );
    } finally {
      _encrypting = false;
      if (await plainZip.exists()) await plainZip.delete();
    }
  }

  Future<BackupResult> exportBackup({
    String fileNameLabel = 'my_backup',
    void Function(String status, double progress)? onProgress,
    OperationCancellationToken? cancellationToken,
  }) => _runWithDataPlaneLease(
    () => _exportBackupInternal(
      fileNameLabel: fileNameLabel,
      onProgress: onProgress,
      cancellationToken: cancellationToken,
    ),
  );

  Future<BackupResult> _exportBackupInternal({
    required String fileNameLabel,
    void Function(String status, double progress)? onProgress,
    OperationCancellationToken? cancellationToken,
  }) async {
    File? databaseSnapshot;
    File? partialZip;
    Directory? stagingDirectory;
    String? operationId;
    ZipFileEncoder? zipEncoder;
    var zipOpen = false;
    final database = _database;
    if (_exporting) {
      return const BackupResult(
        success: false,
        outcome: BackupOutcome.alreadyRunning,
        error: 'A backup export is already running.',
      );
    }
    _exporting = true;
    try {
      cancellationToken?.throwIfCancelled();
      _reportProgress(onProgress, 'Preparing backup...', 0.0);
      final appDir = await _documentsDirectoryProvider();
      if (RestoreService.isLiveDataMutationActive(appDir)) {
        return const BackupResult(
          success: false,
          outcome: BackupOutcome.restoreInProgress,
          error: 'A restore is in progress. Try backup again when it finishes.',
        );
      }
      final tempDir = await _temporaryDirectoryProvider();
      await tempDir.create(recursive: true);
      await _cleanupAbandonedStaging(tempDir);
      if (database != null) {
        operationId = IdGenerator.uuid();
        await Patch5OperationStore(database).prepare(
          id: operationId,
          kind: 'backup_export',
          idempotencyKey: 'backup-export-$operationId',
          payload: <String, Object?>{'temporaryRoot': tempDir.path},
        );
        await Patch5OperationStore(
          database,
        ).mark(operationId, Patch5OperationState.executing);
      }

      databaseSnapshot = await _createDatabaseSnapshot(tempDir);
      await _observe(BackupExportPhase.afterSnapshot);
      final manifest = await _activeMediaManifest(databaseSnapshot, appDir);
      await _observe(BackupExportPhase.afterManifest);
      final stateFingerprint = await _stateFingerprint(databaseSnapshot);

      final projectedEntryCount = 2 + manifest.entries.length;
      if (projectedEntryCount > _archivePolicy.maxEntryCount) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.storage,
          operationCode: 'backup_source_file_count_exceeded',
          safeMessage: 'There are too many media files to create a backup.',
          retryable: false,
        );
      }

      final budget = await _stagingBudget(
        tempDir: tempDir,
        databaseSnapshot: databaseSnapshot,
        manifest: manifest,
      );
      await _ensureStagingBudget(tempDir, budget);
      stagingDirectory = await _createStagingDirectory(tempDir, operationId);
      final stagedManifest = await _stageMediaManifest(
        manifest: manifest,
        stagingDirectory: stagingDirectory,
        cancellationToken: cancellationToken,
        onProgress: onProgress,
        budget: budget,
        onPhase: _observe,
      );
      await _observe(BackupExportPhase.beforeFingerprint);
      if (operationId != null && database != null) {
        await Patch5OperationStore(
          database,
        ).mark(operationId, Patch5OperationState.filesStaged);
      }
      await _verifyLiveStateFingerprint(stateFingerprint);
      await _observe(BackupExportPhase.afterFingerprint);

      var expandedBytes = 0;
      final integrityEntries = <String, Map<String, Object>>{};

      _reportProgress(onProgress, 'Adding database...', 0.1);
      final fileName = await _nextUserFacingBackupFileName(
        tempDir,
        fileNameLabel,
      );
      final zipFile = File(p.join(tempDir.path, fileName));
      if (await zipFile.exists()) await zipFile.delete();
      partialZip = File('${zipFile.path}.partial');
      if (await partialZip.exists()) await partialZip.delete();
      zipEncoder = ZipFileEncoder()..create(partialZip.path);
      zipOpen = true;

      expandedBytes += await _validateSourceFile(
        databaseSnapshot,
        BackupArchivePolicy.databaseEntryName,
      );
      integrityEntries[BackupArchivePolicy.databaseEntryName] =
          await _integrityFor(databaseSnapshot);
      await zipEncoder.addFile(
        databaseSnapshot,
        BackupArchivePolicy.databaseEntryName,
      );

      final totalMediaFiles = stagedManifest.entries.length;
      var processedMedia = 0;
      var processedPhotos = 0;
      var processedThumbnails = 0;
      for (final entry in stagedManifest.entries) {
        cancellationToken?.throwIfCancelled();
        await _observe(BackupExportPhase.beforeZipEntry);
        processedMedia += 1;
        final isThumbnail = entry.archiveName.startsWith(
          '${BackupArchivePolicy.thumbnailsDirectory}/',
        );
        final current = isThumbnail ? ++processedThumbnails : ++processedPhotos;
        final total = isThumbnail
            ? manifest.thumbnailCount
            : manifest.photoCount;
        _reportProgress(
          onProgress,
          '${isThumbnail ? 'Adding thumbnails' : 'Adding photos'} '
          '($current/$total)...',
          0.1 + (0.55 * processedMedia / totalMediaFiles.clamp(1, 1 << 30)),
        );
        expandedBytes += await _validateSourceFile(
          entry.stagedFile,
          entry.archiveName,
        );
        integrityEntries[entry.archiveName] = await _integrityFor(
          entry.stagedFile,
        );
        await zipEncoder.addFile(entry.stagedFile, entry.archiveName);
        _validateExpandedSize(expandedBytes);
      }

      _reportProgress(onProgress, 'Adding metadata...', 0.72);
      final appVersion = await _safeRuntimeAppVersion();
      final memoryCount = _memoryCountFromSnapshot(databaseSnapshot);
      final travelBookCount = _travelBookCountFromSnapshot(databaseSnapshot);
      final metadataBytes = utf8.encode(
        jsonEncode(<String, Object>{
          'version': BackupArchivePolicy.formatVersion,
          'schemaVersion': AppDatabase.currentSchemaVersion,
          'appVersion': appVersion,
          'exportedAt': DateTime.now().toUtc().toIso8601String(),
          'platform': Platform.operatingSystem,
          'photoCount': manifest.photoCount,
          'memoryCount': memoryCount,
          'travelBookCount': travelBookCount,
          'thumbCount': manifest.thumbnailCount,
          'mediaManifestVersion': 1,
          'mediaGeneration': stateFingerprint,
          'integrity': <String, Object>{
            'algorithm': 'sha256',
            'entries': integrityEntries,
          },
        }),
      );
      _archivePolicy.validateEntry(
        BackupArchivePolicy.metadataEntryName,
        metadataBytes.length,
      );
      zipEncoder.addArchiveFile(
        ArchiveFile.bytes(BackupArchivePolicy.metadataEntryName, metadataBytes),
      );
      expandedBytes += metadataBytes.length;
      _validateExpandedSize(expandedBytes);

      _reportProgress(onProgress, 'Creating ZIP file...', 0.82);
      cancellationToken?.throwIfCancelled();
      await zipEncoder.close();
      zipOpen = false;
      cancellationToken?.throwIfCancelled();
      final publishedSize = await partialZip.length();
      _archivePolicy.validateCompressedLength(publishedSize);
      // The encoder is given only policy-validated file names and lengths.
      // Unlike import validation, export does not need to re-read its own ZIP
      // into memory merely to inspect a central directory it just created.
      await _observe(BackupExportPhase.beforePublish);
      await partialZip.rename(zipFile.path);
      partialZip = null;

      if (operationId != null && database != null) {
        final operationStore = Patch5OperationStore(database);
        try {
          await operationStore.mark(
            operationId,
            Patch5OperationState.databaseCommitted,
          );
          await operationStore.mark(
            operationId,
            Patch5OperationState.completed,
          );
        } catch (_) {
          // The archive has already been atomically published. A journal
          // completion failure must not turn a valid user backup into a
          // reported failure; startup recovery can finish databaseCommitted.
        }
      }

      _reportProgress(onProgress, 'Backup complete!', 1.0);
      return BackupResult(
        success: true,
        outcome: BackupOutcome.completed,
        filePath: zipFile.path,
        fileName: fileName,
        sizeBytes: publishedSize,
        sizeFormatted: _formatBytes(publishedSize),
        photoCount: manifest.photoCount,
      );
    } on OperationCancelledException {
      if (operationId != null && database != null) {
        await Patch5OperationStore(
          database,
        ).mark(operationId, Patch5OperationState.cancelled);
      }
      return const BackupResult(
        success: false,
        outcome: BackupOutcome.cancelled,
        cancelled: true,
      );
    } on DatabaseFailure catch (error) {
      if (operationId != null && database != null) {
        await Patch5OperationStore(database).mark(
          operationId,
          Patch5OperationState.failed,
          errorCode: error.operationCode,
        );
      }
      _debugFailure('backup_failed', error);
      return BackupResult(success: false, error: error.safeMessage);
    } on FileSystemException catch (error, stackTrace) {
      if (operationId != null && database != null) {
        await Patch5OperationStore(database).mark(
          operationId,
          Patch5OperationState.failed,
          errorCode: 'backup_filesystem_failed',
        );
      }
      final failure = DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_filesystem_failed',
        safeMessage: 'The backup could not be written to storage.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
      _debugFailure('backup_failed', failure);
      return BackupResult(success: false, error: failure.safeMessage);
    } catch (error, stackTrace) {
      if (operationId != null && database != null) {
        await Patch5OperationStore(database).mark(
          operationId,
          Patch5OperationState.failed,
          errorCode: 'backup_unexpected_failure',
        );
      }
      final failure = DatabaseFailure(
        kind: DatabaseFailureKind.unknown,
        operationCode: 'backup_unexpected_failure',
        safeMessage: 'The backup could not be completed safely.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
      _debugFailure('backup_failed', failure);
      return BackupResult(success: false, error: failure.safeMessage);
    } finally {
      _exporting = false;
      if (zipOpen) {
        try {
          await zipEncoder?.close();
        } catch (_) {
          // The partial file is removed below; this is only best-effort close.
        }
      }
      if (partialZip != null && await partialZip.exists()) {
        await partialZip.delete();
      }
      if (databaseSnapshot != null) {
        await _deleteDatabaseSidecars(databaseSnapshot.path);
      }
      if (stagingDirectory != null) {
        await _deleteStagingDirectory(stagingDirectory);
      }
    }
  }

  Future<BackupResult> _runWithDataPlaneLease(
    Future<BackupResult> Function() action,
  ) async {
    final coordinator = _operationCoordinator;
    if (coordinator == null) return action();
    final operationId = IdGenerator.uuid();
    final result = await coordinator.run<BackupResult>(
      key: 'backup-export',
      operationId: operationId,
      resources: const <String>['data-plane'],
      action: () async => OperationSuccess<BackupResult>(
        operationId: operationId,
        value: await action(),
      ),
    );
    return switch (result) {
      OperationSuccess<BackupResult>(:final value) => value,
      OperationRejected<BackupResult>() => const BackupResult(
        success: false,
        outcome: BackupOutcome.dataPlaneBusy,
        error: 'Another data operation is still running. Try again shortly.',
      ),
      OperationCancelled<BackupResult>() => const BackupResult(
        success: false,
        outcome: BackupOutcome.cancelled,
        cancelled: true,
      ),
      OperationFailed<BackupResult>(:final safeMessage) => BackupResult(
        success: false,
        outcome: BackupOutcome.failedSafely,
        error: safeMessage,
      ),
    };
  }

  Future<String> _safeRuntimeAppVersion() async {
    try {
      final version = (await _appVersionProvider()).trim();
      return version.isEmpty ? 'unknown' : version;
    } catch (_) {
      return 'unknown';
    }
  }

  static Future<String> _runtimeAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    final version = info.version.trim();
    final build = info.buildNumber.trim();
    if (version.isEmpty) return build.isEmpty ? 'unknown' : '+$build';
    return build.isEmpty ? version : '$version+$build';
  }

  Future<BackupSizeEstimate> estimateBackupSize() async {
    File? databaseSnapshot;
    try {
      final appDir = await _documentsDirectoryProvider();
      final tempDir = await _temporaryDirectoryProvider();
      await tempDir.create(recursive: true);
      databaseSnapshot = await _createDatabaseSnapshot(tempDir);
      final manifest = await _activeMediaManifest(databaseSnapshot, appDir);
      final memoryCount = _memoryCountFromSnapshot(databaseSnapshot);
      final travelBookCount = _travelBookCountFromSnapshot(databaseSnapshot);
      final totalBytes =
          await databaseSnapshot.length() + await manifest.totalBytes();
      final estimatedCompressed = (totalBytes * 0.85).toInt();
      return BackupSizeEstimate(
        rawBytes: totalBytes,
        estimatedBytes: estimatedCompressed,
        photoCount: manifest.photoCount,
        memoryCount: memoryCount,
        travelBookCount: travelBookCount,
        sizeFormatted: _formatBytes(estimatedCompressed),
      );
    } catch (_) {
      return const BackupSizeEstimate(
        rawBytes: 0,
        estimatedBytes: 0,
        photoCount: 0,
        memoryCount: 0,
        travelBookCount: 0,
        sizeFormatted: 'Unknown',
      );
    } finally {
      if (databaseSnapshot != null) {
        await _deleteDatabaseSidecars(databaseSnapshot.path);
      }
    }
  }

  int _memoryCountFromSnapshot(File snapshot) {
    sqlite.Database? database;
    try {
      database = sqlite.sqlite3.open(
        snapshot.path,
        mode: sqlite.OpenMode.readOnly,
      );
      final rows = database.select(
        'SELECT COUNT(*) AS count FROM memory_entries',
      );
      final value = rows.single['count'];
      return switch (value) {
        int count => count,
        BigInt count => count.toInt(),
        num count => count.toInt(),
        _ => 0,
      };
    } finally {
      database?.close();
    }
  }

  int _travelBookCountFromSnapshot(File snapshot) {
    sqlite.Database? database;
    try {
      database = sqlite.sqlite3.open(
        snapshot.path,
        mode: sqlite.OpenMode.readOnly,
      );
      final rows = database.select(
        'SELECT COUNT(*) AS count FROM travel_book_projects',
      );
      final value = rows.single['count'];
      return switch (value) {
        int count => count,
        BigInt count => count.toInt(),
        num count => count.toInt(),
        _ => 0,
      };
    } on sqlite.SqliteException {
      // Backups from test/legacy schemas may predate Travel Books.
      return 0;
    } finally {
      database?.close();
    }
  }

  Future<String> _nextUserFacingBackupFileName(
    Directory directory,
    String fileNameLabel,
  ) async {
    final safeLabel = fileNameLabel.trim().replaceAll(
      RegExp(r'[<>:"/\\|?*\x00-\x1F\s]+'),
      '_',
    );
    final date = DateFormat('yyyy_MM_dd').format(DateTime.now());
    final prefix =
        'travel_archive_${safeLabel.isEmpty ? 'my_backup' : safeLabel}_$date';
    var ordinal = 1;
    while (await File(
      p.join(directory.path, '${prefix}_$ordinal.zip'),
    ).exists()) {
      ordinal += 1;
    }
    return '${prefix}_$ordinal.zip';
  }

  Future<void> cleanupOldBackups({int keepCount = 3}) async {
    try {
      final safeKeepCount = keepCount < 0 ? 0 : keepCount;
      final tempDir = await _temporaryDirectoryProvider();
      if (!await tempDir.exists()) return;
      final backupFiles = await _listDirectFiles(tempDir);
      backupFiles.removeWhere(
        (file) =>
            !(p.basename(file.path).startsWith('memory_map_') ||
                p.basename(file.path).startsWith('travel_archive_')) ||
            (!file.path.toLowerCase().endsWith('.zip') &&
                !file.path.toLowerCase().endsWith(
                  EncryptedBackupContainer.extension,
                )),
      );
      backupFiles.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );
      for (var index = safeKeepCount; index < backupFiles.length; index += 1) {
        await backupFiles[index].delete();
      }
    } catch (error) {
      if (kDebugMode) {
        PrivacyDiagnostics.event('backup_cleanup_failed');
      }
    }
  }

  /// Removes only an interrupted export staging artifact. It is called at
  /// startup and is deliberately narrower than backup retention cleanup.
  Future<int> cleanupPartialExports() async {
    final tempDir = await _temporaryDirectoryProvider();
    if (!await tempDir.exists()) return 0;
    var deleted = await EncryptedBackupContainer.cleanupStagedDecryptions(
      tempDir,
    );
    await _cleanupAbandonedStaging(tempDir);
    await for (final entity in tempDir.list(followLinks: false)) {
      if (entity is! File ||
          !(p.basename(entity.path).startsWith('memory_map_') ||
              p.basename(entity.path).startsWith('travel_archive_')) ||
          (!entity.path.endsWith('.zip.partial') &&
              !entity.path.endsWith(
                '${EncryptedBackupContainer.extension}.part',
              ))) {
        continue;
      }
      try {
        await entity.delete();
        deleted += 1;
      } on FileSystemException {
        // Keep it for a deterministic retry on the next launch.
      }
    }
    return deleted;
  }

  Future<File> _createDatabaseSnapshot(Directory tempDir) async {
    final database = _database;
    if (database == null) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.mainDatabaseOpen,
        operationCode: 'backup_database_connection_missing',
        safeMessage: 'Database file is missing; backup cannot be completed.',
        retryable: false,
      );
    }

    await database.customStatement('PRAGMA wal_checkpoint(FULL)');
    final snapshot = File(
      p.join(
        tempDir.path,
        '.memory_map_backup_snapshot_${DateTime.now().microsecondsSinceEpoch}.sqlite',
      ),
    );
    if (await snapshot.exists()) await snapshot.delete();
    final escapedPath = snapshot.path.replaceAll("'", "''");
    try {
      await database.customStatement("VACUUM INTO '$escapedPath'");
    } catch (error, stackTrace) {
      throw DatabaseFailure(
        kind: DatabaseFailureKind.mainDatabaseOpen,
        operationCode: 'backup_snapshot_failed',
        safeMessage: 'A consistent database snapshot could not be created.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
    }
    if (!await snapshot.exists()) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.mainDatabaseOpen,
        operationCode: 'backup_snapshot_missing',
        safeMessage: 'A consistent database snapshot could not be created.',
        retryable: true,
      );
    }
    await _validateDatabaseSnapshot(snapshot);
    _archivePolicy.validateEntry(
      BackupArchivePolicy.databaseEntryName,
      await snapshot.length(),
    );
    return snapshot;
  }

  /// Builds the archive list from the immutable SQLite snapshot, never by
  /// walking all files under the media directories. The first-production
  /// media catalogue is authoritative for active ownership.
  Future<_BackupMediaManifest> _activeMediaManifest(
    File snapshot,
    Directory appDirectory,
  ) async {
    sqlite.Database? db;
    try {
      db = sqlite.sqlite3.open(snapshot.path, mode: sqlite.OpenMode.readOnly);
      final candidates = <String>{};
      void addRows(String sql) {
        for (final row in db!.select(sql)) {
          final value = row.values.isEmpty ? null : row.values.first;
          if (value is String && value.trim().isNotEmpty) {
            candidates.add(value.trim());
          }
        }
      }

      // A catalogue asset is active only while it has a live owner.  This
      // deliberately excludes retained Trash and unreferenced physical files.
      addRows('''SELECT a.original_path
          FROM patch5_media_assets a
          WHERE a.state = 'active' AND EXISTS (
            SELECT 1 FROM patch5_media_references r WHERE r.asset_id = a.id
          )''');
      addRows('''SELECT d.path
          FROM patch5_media_derivatives d
          INNER JOIN patch5_media_assets a ON a.id = d.asset_id
          WHERE d.state = 'ready' AND a.state = 'active' AND EXISTS (
            SELECT 1 FROM patch5_media_references r WHERE r.asset_id = a.id
          )''');

      // Legacy rows are still canonical until their owning feature has been
      // backfilled into the catalogue. They are database references, not a
      // physical-directory fallback.
      addRows('SELECT local_path FROM photos WHERE local_path <> \'\'');
      addRows('''SELECT thumbnail_path FROM photos
          WHERE thumbnail_path IS NOT NULL AND thumbnail_path <> '' ''');
      addRows('''SELECT cover_photo_path FROM trips
          WHERE cover_photo_path IS NOT NULL AND cover_photo_path <> '' ''');
      for (final tableAndColumn in const <(String, String)>[
        ('travel_book_pages', 'spec_json'),
        ('travel_book_projects', 'source_snapshot_json'),
        ('travel_book_projects', 'editor_state_json'),
      ]) {
        final rows = db.select(
          'SELECT ${tableAndColumn.$2} FROM ${tableAndColumn.$1} '
          'WHERE ${tableAndColumn.$2} IS NOT NULL',
        );
        for (final row in rows) {
          final raw = row.values.first;
          if (raw is! String) continue;
          try {
            _collectMediaPaths(jsonDecode(raw), candidates);
          } on FormatException {
            // A malformed editor payload is not silently reinterpreted as a
            // file path. Publication/restore validation owns that failure.
          }
        }
      }

      final byArchiveName = <String, _BackupMediaEntry>{};
      final appRoot = p.normalize(p.absolute(appDirectory.path));
      for (final rawPath in candidates) {
        final normalized = p.normalize(p.absolute(rawPath));
        if (!p.isWithin(appRoot, normalized)) continue;
        final relative = p.normalize(p.relative(normalized, from: appRoot));
        final segments = p.split(relative);
        if (segments.length != 2 ||
            (segments.first != BackupArchivePolicy.photosDirectory &&
                segments.first != BackupArchivePolicy.thumbnailsDirectory)) {
          continue;
        }
        final archiveName = '${segments.first}/${segments.last}';
        final existing = byArchiveName[archiveName];
        if (existing != null && existing.source.path != normalized) {
          throw const DatabaseFailure(
            kind: DatabaseFailureKind.storage,
            operationCode: 'backup_media_archive_name_collision',
            safeMessage: 'Media ownership could not be verified for backup.',
            retryable: true,
          );
        }
        byArchiveName[archiveName] = _BackupMediaEntry(
          source: File(normalized),
          archiveName: archiveName,
        );
      }
      final entries = byArchiveName.values.toList()
        ..sort((a, b) => a.archiveName.compareTo(b.archiveName));
      return _BackupMediaManifest(entries);
    } finally {
      db?.close();
    }
  }

  void _collectMediaPaths(Object? value, Set<String> paths) {
    if (value is String) {
      paths.add(value);
    } else if (value is List) {
      for (final child in value) {
        _collectMediaPaths(child, paths);
      }
    } else if (value is Map) {
      for (final child in value.values) {
        _collectMediaPaths(child, paths);
      }
    }
  }

  Future<String> _stateFingerprint(File snapshot) async {
    final probe = sqlite.sqlite3.open(
      snapshot.path,
      mode: sqlite.OpenMode.readOnly,
    );
    try {
      return _fingerprintForSelect((sql) => probe.select(sql));
    } finally {
      probe.close();
    }
  }

  Future<void> _verifyLiveStateFingerprint(String expected) async {
    final database = _database;
    if (database == null) return;
    final actual = await _fingerprintForDatabase(database);
    if (actual != expected) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_generation_changed',
        safeMessage:
            'Data changed while the backup was being prepared. Try again.',
        retryable: true,
      );
    }
  }

  Future<String> _fingerprintForDatabase(AppDatabase database) async {
    final row = await database.customSelect(_fingerprintSql).getSingle();
    return _fingerprintFromValues(row.data.values);
  }

  String _fingerprintForSelect(sqlite.ResultSet Function(String) select) {
    final rows = select(_fingerprintSql);
    return _fingerprintFromValues(rows.single.values);
  }

  String _fingerprintFromValues(Iterable<Object?> values) {
    final states = values.toList(growable: false);
    // JSON is persisted as text in the Travel Book rows.  Its whitespace and
    // object-key order are not logical generation changes, so normalize only
    // those JSON fields before comparing the snapshot with the live database.
    // JSON escapes control characters, making the SQL separators unambiguous.
    if (states.length >= 4) {
      states[2] = _canonicalizeJsonFields(states[2], const <int>{1});
      states[3] = _canonicalizeJsonFields(states[3], const <int>{1, 2});
    }
    return states.map((value) => value?.toString() ?? 'null').join('|');
  }

  String _canonicalizeJsonFields(Object? state, Set<int> fieldIndexes) {
    if (state == null) return 'null';
    return state
        .toString()
        .split('\x1f')
        .map((row) {
          final fields = row.split('\x1e');
          for (final index in fieldIndexes) {
            if (index < fields.length) {
              fields[index] = _canonicalJson(fields[index]);
            }
          }
          return fields.join('\x1e');
        })
        .join('\x1f');
  }

  String _canonicalJson(String value) {
    if (value.isEmpty) return value;
    try {
      return jsonEncode(_canonicalJsonValue(jsonDecode(value)));
    } on FormatException {
      // A malformed persisted payload remains generation-sensitive and is
      // handled by the existing Travel Book validation/recovery path.
      return value;
    }
  }

  Object? _canonicalJsonValue(Object? value) {
    if (value is List) {
      return value.map(_canonicalJsonValue).toList(growable: false);
    }
    if (value is Map) {
      final ordered = value.keys.map((key) => key.toString()).toList()..sort();
      return <String, Object?>{
        for (final key in ordered) key: _canonicalJsonValue(value[key]),
      };
    }
    return value;
  }

  static const _fingerprintSql = '''SELECT
    (SELECT group_concat(value, char(31)) FROM (
      SELECT id || char(30) || local_path || char(30) || COALESCE(thumbnail_path, '') AS value
      FROM photos ORDER BY id
    )) AS photos_state,
    (SELECT group_concat(value, char(31)) FROM (
      SELECT id || char(30) || COALESCE(cover_photo_path, '') AS value
      FROM trips ORDER BY id
    )) AS trips_state,
    (SELECT group_concat(value, char(31)) FROM (
      SELECT id || char(30) || spec_json || char(30) || updated_at AS value
      FROM travel_book_pages ORDER BY id
    )) AS pages_state,
    (SELECT group_concat(value, char(31)) FROM (
      SELECT id || char(30) || COALESCE(editor_state_json, '') || char(30) ||
             COALESCE(source_snapshot_json, '') || char(30) || updated_at AS value
      FROM travel_book_projects ORDER BY id
    )) AS projects_state,
    (SELECT group_concat(value, char(31)) FROM (
      SELECT a.id || char(30) || a.original_path || char(30) || a.state || char(30) ||
             COALESCE((SELECT group_concat(owner_kind || char(29) || owner_id || char(29) || role, char(28))
                       FROM (SELECT owner_kind, owner_id, role FROM patch5_media_references
                             WHERE asset_id = a.id ORDER BY owner_kind, owner_id, role)), '') AS value
      FROM patch5_media_assets a ORDER BY a.id
    )) AS catalogue_state,
    (SELECT group_concat(value, char(31)) FROM (
      SELECT id || char(30) || entity_kind || char(30) || entity_id || char(30) ||
             COALESCE(restored_at, '') || char(30) || purge_after AS value
      FROM patch5_trash_entries ORDER BY id
    )) AS trash_state''';

  Future<_BackupStagingBudget> _stagingBudget({
    required Directory tempDir,
    required File databaseSnapshot,
    required _BackupMediaManifest manifest,
  }) async {
    final snapshotBytes = await databaseSnapshot.length();
    final mediaBytes = await manifest.totalBytes();
    var stagedAllocation = _allocatedBytes(snapshotBytes);
    for (final entry in manifest.entries) {
      stagedAllocation += _allocatedBytes(await entry.length);
    }
    // ZIP can be incompressible. Reserve an uncompressed copy plus central
    // directory overhead rather than relying on a compression estimate.
    final zipWorkspace =
        _allocatedBytes(snapshotBytes + mediaBytes) +
        ((manifest.entries.length + 2) * 1024);
    const fixedReserve = 32 * 1024 * 1024;
    return _BackupStagingBudget(
      selectedMediaBytes: mediaBytes,
      requiredBytes: stagedAllocation + zipWorkspace + fixedReserve,
      temporaryDirectory: tempDir.path,
    );
  }

  int _allocatedBytes(int bytes) {
    const block = 64 * 1024;
    return ((bytes + block - 1) ~/ block) * block + 4096;
  }

  Future<void> _ensureStagingBudget(
    Directory tempDir,
    _BackupStagingBudget budget,
  ) async {
    final available = await _availableBytesProvider(tempDir);
    if (available < budget.requiredBytes) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_staging_space_insufficient',
        safeMessage:
            'There is not enough free storage to create this backup safely.',
        retryable: true,
      );
    }
  }

  Future<Directory> _createStagingDirectory(
    Directory tempDir,
    String? operationId,
  ) async {
    final directory = Directory(
      p.join(
        tempDir.path,
        '.memory_map_backup_staging_${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    await directory.create(recursive: true);
    await File(
      p.join(directory.path, '.memory_map_backup_stage_marker'),
    ).writeAsString(
      jsonEncode(<String, Object>{
        'format': 'memory-map-backup-stage-v1',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'operationId': operationId ?? p.basename(directory.path),
      }),
      flush: true,
    );
    return directory;
  }

  Future<_StagedMediaManifest> _stageMediaManifest({
    required _BackupMediaManifest manifest,
    required Directory stagingDirectory,
    required OperationCancellationToken? cancellationToken,
    required void Function(String status, double progress)? onProgress,
    required _BackupStagingBudget budget,
    required Future<void> Function(BackupExportPhase phase) onPhase,
  }) async {
    final staged = <_StagedMediaEntry>[];
    var stagedPhotos = 0;
    var stagedThumbnails = 0;
    for (var index = 0; index < manifest.entries.length; index += 1) {
      cancellationToken?.throwIfCancelled();
      await onPhase(BackupExportPhase.beforeStageCopy);
      await _ensureStagingBudget(stagingDirectory, budget);
      final entry = manifest.entries[index];
      final target = File(p.join(stagingDirectory.path, entry.archiveName));
      await target.parent.create(recursive: true);
      await _copyStableFile(entry.source, target, cancellationToken);
      await onPhase(BackupExportPhase.afterStageCopy);
      staged.add(_StagedMediaEntry(entry.archiveName, target));
      final isThumbnail = entry.archiveName.startsWith(
        '${BackupArchivePolicy.thumbnailsDirectory}/',
      );
      final current = isThumbnail ? ++stagedThumbnails : ++stagedPhotos;
      final total = isThumbnail ? manifest.thumbnailCount : manifest.photoCount;
      _reportProgress(
        onProgress,
        '${isThumbnail ? 'Staging thumbnails' : 'Staging photos'} '
        '($current/$total)...',
        0.05 + (0.05 * (index + 1) / manifest.entries.length.clamp(1, 1 << 30)),
      );
    }
    return _StagedMediaManifest(staged);
  }

  Future<void> _observe(BackupExportPhase phase) async {
    await _phaseObserver?.call(phase);
  }

  Future<void> _copyStableFile(
    File source,
    File target,
    OperationCancellationToken? cancellationToken,
  ) async {
    if (await FileSystemEntity.type(source.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_active_media_missing',
        safeMessage: 'An active media file is missing; backup was not created.',
        retryable: true,
      );
    }
    final before = await source.stat();
    final sink = target.openWrite();
    try {
      await for (final chunk in source.openRead()) {
        cancellationToken?.throwIfCancelled();
        sink.add(chunk);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    final after = await source.stat();
    final sourceDigest = await sha256.bind(source.openRead()).first;
    final stagedDigest = await sha256.bind(target.openRead()).first;
    if (before.size != after.size ||
        before.modified != after.modified ||
        sourceDigest != stagedDigest) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_source_changed_during_staging',
        safeMessage: 'A media file changed while the backup was being created.',
        retryable: true,
      );
    }
  }

  Future<void> _cleanupAbandonedStaging(Directory tempDir) async {
    if (!await tempDir.exists()) return;
    final root = await tempDir.resolveSymbolicLinks();
    await for (final entity in tempDir.list(followLinks: false)) {
      if (entity is! Directory ||
          !p.basename(entity.path).startsWith('.memory_map_backup_staging_')) {
        continue;
      }
      if (await FileSystemEntity.type(entity.path, followLinks: false) !=
          FileSystemEntityType.directory) {
        continue;
      }
      final resolved = await entity.resolveSymbolicLinks();
      if (!p.isWithin(root, resolved)) continue;
      final marker = File(
        p.join(entity.path, '.memory_map_backup_stage_marker'),
      );
      if (!await marker.exists()) continue;
      try {
        final decoded = jsonDecode(await marker.readAsString());
        if (decoded is! Map ||
            decoded['format'] != 'memory-map-backup-stage-v1' ||
            decoded['operationId'] is! String) {
          continue;
        }
        final operationId = decoded['operationId'] as String;
        final operationState = await _stagingOperationState(operationId);
        if (operationState == null) {
          // No durable operation is a crashed candidate only after the age
          // threshold below. Non-operation marker IDs are preserved.
          if (!RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
            caseSensitive: false,
          ).hasMatch(operationId)) {
            continue;
          }
        } else if (!operationState.isTerminal) {
          continue;
        }
        final createdAt = DateTime.tryParse(
          decoded['createdAt']?.toString() ?? '',
        );
        if (createdAt == null ||
            DateTime.now().toUtc().difference(createdAt.toUtc()) <
                _stagingAbandonmentAge) {
          continue;
        }
      } on FormatException {
        continue;
      }
      await _deleteStagingDirectory(entity);
    }
  }

  Future<Patch5OperationState?> _stagingOperationState(
    String operationId,
  ) async {
    final database = _database;
    if (database == null) return null;
    final row = await database
        .customSelect(
          'SELECT state FROM patch5_operation_journal WHERE id = ? LIMIT 1',
          variables: [Variable.withString(operationId)],
        )
        .getSingleOrNull();
    final raw = row?.readNullable<String>('state');
    if (raw == null) return null;
    try {
      return Patch5OperationState.values.byName(raw);
    } on ArgumentError {
      return null;
    }
  }

  Future<void> _deleteStagingDirectory(Directory directory) async {
    final marker = File(
      p.join(directory.path, '.memory_map_backup_stage_marker'),
    );
    if (!await marker.exists()) return;
    try {
      await directory.delete(recursive: true);
    } on FileSystemException {
      // It stays marker-owned and is retried at the next startup/export.
    }
  }

  static Future<int> _availableBytesForDirectory(Directory directory) async {
    final available = await _storageSpaceProbe.availableBytes(directory);
    if (available == null) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_staging_space_probe_failed',
        safeMessage: 'Free storage could not be verified for backup.',
        retryable: true,
      );
    }
    return available;
  }

  Future<void> _ensureAvailableCapacity({
    required Directory directory,
    required int requiredBytes,
    required String operationCode,
    required String safeMessage,
  }) async {
    final available = await _availableBytesProvider(directory);
    if (available < requiredBytes) {
      throw DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: operationCode,
        safeMessage: safeMessage,
        retryable: true,
      );
    }
  }

  static void _reportProgress(
    void Function(String status, double progress)? callback,
    String status,
    double progress,
  ) {
    try {
      callback?.call(status, progress);
    } catch (_) {
      // UI observers are not part of the durable backup transaction.
    }
  }

  Future<void> _validateDatabaseSnapshot(File snapshot) async {
    sqlite.Database? probe;
    try {
      probe = sqlite.sqlite3.open(
        snapshot.path,
        mode: sqlite.OpenMode.readOnly,
      );
      probe.execute('PRAGMA foreign_keys = ON');
      final integrity = DatabaseIntegrityChecker.checkSqlite(probe);
      final versionRows = probe.select('PRAGMA user_version');
      final rawVersion = versionRows.isEmpty
          ? null
          : versionRows.first.values.first;
      final schemaVersion = rawVersion is num ? rawVersion.toInt() : null;
      if (!integrity.isHealthy ||
          schemaVersion != AppDatabase.currentSchemaVersion) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.integrityCheck,
          operationCode: 'backup_snapshot_integrity_failed',
          safeMessage: 'The local database could not be verified for backup.',
          retryable: true,
        );
      }
    } on DatabaseFailure {
      rethrow;
    } catch (error, stackTrace) {
      throw DatabaseFailure(
        kind: DatabaseFailureKind.integrityCheck,
        operationCode: 'backup_snapshot_validation_failed',
        safeMessage: 'The local database could not be verified for backup.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
    } finally {
      probe?.close();
    }
  }

  Future<int> _validateSourceFile(File source, String archiveName) async {
    final type = await FileSystemEntity.type(source.path, followLinks: false);
    if (type != FileSystemEntityType.file) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_source_not_regular_file',
        safeMessage: 'A backup source file is not safe to archive.',
        retryable: false,
      );
    }
    final size = await source.length();
    _archivePolicy.validateEntry(archiveName, size);
    final finalSize = await source.length();
    if (finalSize != size) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_source_changed_during_read',
        safeMessage: 'A media file changed while the backup was being created.',
        retryable: true,
      );
    }
    return size;
  }

  Future<Map<String, Object>> _integrityFor(File source) async {
    final size = await source.length();
    final digest = await sha256.bind(source.openRead()).first;
    final finalSize = await source.length();
    if (size != finalSize) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_source_changed_during_hash',
        safeMessage: 'A media file changed while the backup was being created.',
        retryable: true,
      );
    }
    return <String, Object>{'bytes': size, 'sha256': digest.toString()};
  }

  Future<List<File>> _listDirectFiles(Directory directory) async {
    if (!await directory.exists()) return <File>[];
    final files = <File>[];
    await for (final entity in directory.list(followLinks: false)) {
      final type = await FileSystemEntity.type(entity.path, followLinks: false);
      if (type == FileSystemEntityType.file) files.add(File(entity.path));
    }
    files.sort((a, b) => p.basename(a.path).compareTo(p.basename(b.path)));
    return files;
  }

  void _validateExpandedSize(int bytes) {
    if (bytes > _archivePolicy.maxExpandedBytes) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_source_size_exceeded',
        safeMessage: 'The backup exceeds the supported size limit.',
        retryable: false,
      );
    }
  }

  Future<void> _deleteDatabaseSidecars(String databasePath) async {
    for (final path in <String>[
      databasePath,
      '$databasePath-journal',
      '$databasePath-wal',
      '$databasePath-shm',
    ]) {
      final file = File(path);
      if (await file.exists() && p.basename(path).startsWith('.memory_map_')) {
        try {
          await file.delete();
        } catch (_) {
          // Temporary snapshot cleanup is best-effort.
        }
      }
    }
  }

  void _debugFailure(String event, DatabaseFailure failure) {
    PrivacyDiagnostics.event(event);
  }

  void _debugEncryptedFailure(EncryptedBackupException error) {
    PrivacyDiagnostics.event('encrypted_backup_failed');
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

class _BackupMediaEntry {
  final File source;
  final String archiveName;

  const _BackupMediaEntry({required this.source, required this.archiveName});

  Future<int> get length => source.length();
}

class _BackupMediaManifest {
  final List<_BackupMediaEntry> entries;

  const _BackupMediaManifest(this.entries);

  int get photoCount => entries
      .where(
        (entry) => entry.archiveName.startsWith(
          '${BackupArchivePolicy.photosDirectory}/',
        ),
      )
      .length;
  int get thumbnailCount => entries
      .where(
        (entry) => entry.archiveName.startsWith(
          '${BackupArchivePolicy.thumbnailsDirectory}/',
        ),
      )
      .length;

  Future<int> totalBytes() async {
    var total = 0;
    for (final entry in entries) {
      total += await entry.length;
    }
    return total;
  }
}

class _StagedMediaEntry {
  final String archiveName;
  final File stagedFile;

  const _StagedMediaEntry(this.archiveName, this.stagedFile);
}

class _StagedMediaManifest {
  final List<_StagedMediaEntry> entries;
  const _StagedMediaManifest(this.entries);
}

class _BackupStagingBudget {
  final int selectedMediaBytes;
  final int requiredBytes;
  final String temporaryDirectory;

  const _BackupStagingBudget({
    required this.selectedMediaBytes,
    required this.requiredBytes,
    required this.temporaryDirectory,
  });
}

class BackupResult {
  final bool success;
  final String? filePath;
  final String? fileName;
  final int? sizeBytes;
  final String? sizeFormatted;
  final int? photoCount;
  final String? error;
  final bool cancelled;
  final BackupOutcome outcome;

  const BackupResult({
    required this.success,
    this.filePath,
    this.fileName,
    this.sizeBytes,
    this.sizeFormatted,
    this.photoCount,
    this.error,
    this.cancelled = false,
    this.outcome = BackupOutcome.failedSafely,
  });
}

enum BackupOutcome {
  completed,
  alreadyRunning,
  dataPlaneBusy,
  restoreInProgress,
  cancelled,
  failedSafely,
}

class BackupSizeEstimate {
  final int rawBytes;
  final int estimatedBytes;
  final int photoCount;
  final int memoryCount;
  final int travelBookCount;
  final String sizeFormatted;

  const BackupSizeEstimate({
    required this.rawBytes,
    required this.estimatedBytes,
    required this.photoCount,
    this.memoryCount = 0,
    this.travelBookCount = 0,
    required this.sizeFormatted,
  });
}
