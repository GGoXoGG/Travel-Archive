import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:io' as io;
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../database/app_database.dart';
import '../database/database_failure.dart';
import '../database/database_files.dart';
import '../database/database_integrity.dart';
import '../operations/reversible_operation.dart';
import '../utils/id_generator.dart';
import 'backup_archive_policy.dart';
import 'backup_merge_service.dart';
import 'encrypted_backup_container.dart';
import 'recovery_marker.dart';

typedef RestoredFileWriter = Future<void> Function(File file, List<int> bytes);

/// Deterministic boundaries used by recovery tests. Production callers never
/// provide an injector; the hook exists so every durable restore phase can be
/// verified by reconstructing a fresh service from on-disk state.
enum RestoreFaultPoint {
  afterArchiveValidation,
  afterStagedDatabaseValidation,
  afterMediaStaged,
  afterJournalPrepared,
  afterLiveMoved,
  afterCandidateDatabasePromoted,
  afterCandidateMediaPromoted,
  beforeLiveValidation,
  afterLiveValidation,
  beforeCommit,
  afterCommit,
  beforeCleanup,
}

typedef RestoreFaultInjector = FutureOr<void> Function(RestoreFaultPoint point);

/// Test-only signal that models a process ending without executing the normal
/// exception rollback path. The next service instance must use the durable
/// journal and startup recovery, not this instance's memory.
class RestoreSimulatedProcessInterruption implements Exception {
  final RestoreFaultPoint point;

  const RestoreSimulatedProcessInterruption(this.point);
}

enum RestoreOutcome {
  completed,
  alreadyRunning,
  alreadyImported,
  validationFailed,
  recoveryRequired,
  failedSafely,
}

class RestoreRecoveryReport {
  final int recovered;
  final int cleaned;
  final String? errorCode;

  const RestoreRecoveryReport({
    required this.recovered,
    required this.cleaned,
    this.errorCode,
  });

  bool get isSafe => errorCode == null;
}

/// Fully authenticated, integrity-checked and staged backup input.
///
/// Preparation is deliberately separated from the live merge. The picker can
/// show trustworthy metadata without parsing the archive twice, while the
/// final import consumes the exact bytes that were verified.
class PreparedBackup {
  final RestoreValidation validation;
  final String archiveFingerprint;
  final File databaseFile;
  final Directory photosDirectory;
  final Directory thumbnailsDirectory;
  final Directory _stagingDirectory;
  final File? _privateDecryptedArchive;
  bool _disposed = false;

  PreparedBackup._({
    required this.validation,
    required this.archiveFingerprint,
    required this.databaseFile,
    required this.photosDirectory,
    required this.thumbnailsDirectory,
    required Directory stagingDirectory,
    File? privateDecryptedArchive,
  }) : _stagingDirectory = stagingDirectory,
       _privateDecryptedArchive = privateDecryptedArchive;

  bool get isDisposed => _disposed;

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      if (await _stagingDirectory.exists()) {
        await _stagingDirectory.delete(recursive: true);
      }
    } on FileSystemException {
      // Startup maintenance retries private import staging cleanup.
    }
    final decrypted = _privateDecryptedArchive;
    if (decrypted != null) {
      try {
        if (await decrypted.exists()) await decrypted.delete();
      } on FileSystemException {
        // EncryptedBackupContainer.cleanupStagedDecryptions retries later.
      }
    }
  }
}

/// Restores the mutable user database and user-owned media from a bounded,
/// structurally validated Travel Archive backup.
///
/// The live database is never replaced before the candidate database and all
/// media have been staged. Rollback metadata is persisted before the swap so a
/// failed replacement can restore the previous live files.
class RestoreService {
  static final Set<String> _activeDocumentDirectories = <String>{};
  final Future<Directory> Function() _documentsDirectoryProvider;
  final Future<Directory> Function() _temporaryDirectoryProvider;
  final RestoredFileWriter _restoredFileWriter;
  final BackupArchivePolicy _archivePolicy;
  final EncryptedBackupContainer _encryptedContainer;
  final RestoreFaultInjector? _faultInjector;
  final bool _hasCustomRestoredFileWriter;

  RestoreService({
    Future<Directory> Function()? documentsDirectoryProvider,
    Future<Directory> Function()? temporaryDirectoryProvider,
    RestoredFileWriter? restoredFileWriter,
    BackupArchivePolicy archivePolicy = const BackupArchivePolicy(),
    EncryptedBackupContainer? encryptedContainer,
    RestoreFaultInjector? faultInjector,
  }) : _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _temporaryDirectoryProvider =
           temporaryDirectoryProvider ?? getTemporaryDirectory,
       _restoredFileWriter =
           restoredFileWriter ??
           ((file, bytes) => file.writeAsBytes(bytes, flush: true)),
       _hasCustomRestoredFileWriter = restoredFileWriter != null,
       _archivePolicy = archivePolicy,
       _encryptedContainer = encryptedContainer ?? EncryptedBackupContainer(),
       _faultInjector = faultInjector;

  static const _requiredCoreTables = <String>{
    'memory_entries',
    'photos',
    'trips',
    'geo_entity_user_relations',
    'user_pois',
    'memory_geo_links',
    'memory_draft_geo_links',
    'offline_destination_regions_vnext',
  };

  /// Backup export uses this shared coordinator view so it never snapshots a
  /// database while a restore owns the live files. The in-memory lease dies
  /// with a process; durable rollback journals are recovered at next startup.
  static bool isLiveDataMutationActive(Directory appDirectory) =>
      _activeDocumentDirectories.contains(appDirectory.path);

  /// Authenticates an encrypted backup password without staging the archive.
  Future<void> verifyEncryptedBackupPassword(
    String backupPath, {
    required String password,
    OperationCancellationToken? cancellationToken,
  }) => _encryptedContainer.verifyPassword(
    encryptedFile: File(backupPath),
    password: password,
    cancellationToken: cancellationToken,
  );

  /// Runs before [AppDatabase] is opened at startup.  It is also deliberately
  /// public for a reconstructed-process recovery test.
  Future<RestoreRecoveryReport> recoverInterruptedRestoresAtStartup() async {
    final appDirectory = await _documentsDirectoryProvider();
    await appDirectory.create(recursive: true);
    if (!_activeDocumentDirectories.add(appDirectory.path)) {
      return const RestoreRecoveryReport(
        recovered: 0,
        cleaned: 0,
        errorCode: 'restore_recovery_already_running',
      );
    }
    try {
      return await _recoverInterruptedRestores(appDirectory);
    } on DatabaseFailure catch (error) {
      _debugFailure('restore_startup_recovery_failed', error);
      return RestoreRecoveryReport(
        recovered: 0,
        cleaned: 0,
        errorCode: error.operationCode,
      );
    } finally {
      _activeDocumentDirectories.remove(appDirectory.path);
    }
  }

  /// Decrypts when required, validates the archive once, verifies every entry,
  /// and stages a merge-ready snapshot without touching live application data.
  Future<PreparedBackup> prepareBackup(
    String backupPath, {
    String? password,
    OperationCancellationToken? cancellationToken,
    void Function(String status, double progress)? onProgress,
  }) async {
    final selectedFile = File(backupPath);
    File clearArchive = selectedFile;
    File? privateDecryptedArchive;
    Directory? stagingDirectory;
    _DecodedBackup? decoded;

    void report(String status, double progress) {
      try {
        onProgress?.call(status, progress.clamp(0.0, 1.0).toDouble());
      } catch (_) {
        // UI observers are not part of backup correctness.
      }
    }

    try {
      cancellationToken?.throwIfCancelled();
      report('Reading backup...', 0.01);
      if (!await selectedFile.exists()) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.restoreValidation,
          operationCode: 'restore_backup_missing',
          safeMessage: 'The selected backup file could not be found.',
          retryable: false,
        );
      }

      final containerKind = await EncryptedBackupContainer.detectFileKind(
        selectedFile,
      );
      final encrypted =
          containerKind == BackupContainerKind.encrypted ||
          (containerKind == BackupContainerKind.unknown &&
              EncryptedBackupContainer.looksEncryptedPath(selectedFile.path));
      if (encrypted) {
        if (password == null || password.isEmpty) {
          throw const EncryptedBackupException.passwordInvalid();
        }
        final decrypted = await _encryptedContainer.decryptToStagedZip(
          encryptedFile: selectedFile,
          stagingDirectory: await _temporaryDirectoryProvider(),
          password: password,
          cancellationToken: cancellationToken,
          onProgress: (stage, value) {
            report(stage, 0.02 + (value * 0.12));
          },
        );
        if (decrypted.cancelled || decrypted.filePath == null) {
          throw const OperationCancelledException();
        }
        privateDecryptedArchive = File(decrypted.filePath!);
        clearArchive = privateDecryptedArchive;
      }

      cancellationToken?.throwIfCancelled();
      report('Inspecting backup...', encrypted ? 0.15 : 0.05);
      decoded = await _readValidatedBackup(clearArchive);

      final temporaryRoot = await _temporaryDirectoryProvider();
      await temporaryRoot.create(recursive: true);
      final prepareId =
          '${DateTime.now().microsecondsSinceEpoch}_${decoded.archiveFingerprint.substring(0, 12)}';
      stagingDirectory = Directory(
        p.join(temporaryRoot.path, '.memory_map_import_prepare_$prepareId'),
      );
      await stagingDirectory.create(recursive: true);

      cancellationToken?.throwIfCancelled();
      report('Verifying database...', 0.18);
      final stagedDatabase = File(
        p.join(stagingDirectory.path, AppDatabaseFiles.backupEntryName),
      );
      await _streamEntryToFile(decoded, decoded.databaseEntry, stagedDatabase);
      final databaseValidation = _validateDatabaseFile(stagedDatabase.path);
      if (!databaseValidation.isValid ||
          databaseValidation.schemaVersion !=
              AppDatabase.currentSchemaVersion) {
        throw DatabaseFailure(
          kind: DatabaseFailureKind.restoreValidation,
          operationCode: 'restore_database_invalid',
          safeMessage:
              databaseValidation.error ??
              'The backup database could not be verified safely.',
          retryable: false,
        );
      }
      report('Database verified.', 0.26);

      final stagedPhotosDirectory = Directory(
        p.join(stagingDirectory.path, BackupArchivePolicy.photosDirectory),
      );
      final stagedThumbnailsDirectory = Directory(
        p.join(stagingDirectory.path, BackupArchivePolicy.thumbnailsDirectory),
      );
      await stagedPhotosDirectory.create(recursive: true);
      await stagedThumbnailsDirectory.create(recursive: true);

      final totalMedia = math.max(
        1,
        decoded.photoEntries.length + decoded.thumbnailEntries.length,
      );
      var processedMedia = 0;
      for (final entry in decoded.photoEntries) {
        cancellationToken?.throwIfCancelled();
        await _writeMediaEntry(decoded, entry, stagedPhotosDirectory);
        processedMedia += 1;
        report(
          'Verifying photos ($processedMedia/$totalMedia)...',
          0.26 + (0.64 * processedMedia / totalMedia),
        );
      }
      for (final entry in decoded.thumbnailEntries) {
        cancellationToken?.throwIfCancelled();
        await _writeMediaEntry(decoded, entry, stagedThumbnailsDirectory);
        processedMedia += 1;
        report(
          'Verifying thumbnails ($processedMedia/$totalMedia)...',
          0.26 + (0.64 * processedMedia / totalMedia),
        );
      }

      final validation = RestoreValidation(
        isValid: true,
        metadata: decoded.metadata,
        memoryCount: databaseValidation.memoryCount,
        photoCount: decoded.photoEntries.length,
        thumbCount: decoded.thumbnailEntries.length,
        totalSizeBytes: decoded.compressedSizeBytes,
        schemaVersion: databaseValidation.schemaVersion,
      );
      report('Backup verified and ready to merge.', 0.90);
      final prepared = PreparedBackup._(
        validation: validation,
        archiveFingerprint: decoded.archiveFingerprint,
        databaseFile: stagedDatabase,
        photosDirectory: stagedPhotosDirectory,
        thumbnailsDirectory: stagedThumbnailsDirectory,
        stagingDirectory: stagingDirectory,
        privateDecryptedArchive: privateDecryptedArchive,
      );
      stagingDirectory = null;
      privateDecryptedArchive = null;
      return prepared;
    } finally {
      if (decoded != null) await decoded.close();
      if (stagingDirectory != null) {
        try {
          if (await stagingDirectory.exists()) {
            await stagingDirectory.delete(recursive: true);
          }
        } on FileSystemException {
          // Private staging cleanup is retried at startup.
        }
      }
      if (privateDecryptedArchive != null) {
        try {
          if (await privateDecryptedArchive.exists()) {
            await privateDecryptedArchive.delete();
          }
        } on FileSystemException {
          // Private decrypted file cleanup is retried at startup.
        }
      }
    }
  }

  /// Additively imports a prepared backup into the live database.
  /// Existing rows are never replaced wholesale.
  Future<RestoreResult> mergePreparedBackup(
    PreparedBackup prepared, {
    required AppDatabase database,
    OperationCancellationToken? cancellationToken,
    void Function(String status, double progress)? onProgress,
  }) async {
    Directory? appDirectory;
    var acquired = false;
    void report(String status, double progress) {
      try {
        onProgress?.call(status, progress.clamp(0.0, 1.0).toDouble());
      } catch (_) {
        // UI observers are never part of import correctness.
      }
    }

    try {
      if (prepared.isDisposed) {
        return const RestoreResult(
          success: false,
          outcome: RestoreOutcome.validationFailed,
          error: 'The prepared backup is no longer available.',
        );
      }
      appDirectory = await _documentsDirectoryProvider();
      await appDirectory.create(recursive: true);
      acquired = _activeDocumentDirectories.add(appDirectory.path);
      if (!acquired) {
        return const RestoreResult(
          success: false,
          outcome: RestoreOutcome.alreadyRunning,
          error: 'A backup operation is already running.',
        );
      }

      final history = _RestoreImportHistory(appDirectory);
      if (await history.wasCompleted(prepared.archiveFingerprint)) {
        report('Backup was already merged.', 1.0);
        return const RestoreResult(
          success: true,
          outcome: RestoreOutcome.alreadyImported,
        );
      }

      final mergeReport =
          await BackupMergeService(
            database: database,
            appDirectory: appDirectory,
            archiveFingerprint: prepared.archiveFingerprint,
            cancellationToken: cancellationToken,
            onProgress: (status, value) {
              // Preparation finishes at 90%. Keep progress monotonic when the
              // verified snapshot enters the atomic merge phase.
              report(status, 0.90 + (value * 0.10));
            },
          ).merge(
            incomingDatabase: prepared.databaseFile,
            stagedPhotosDirectory: prepared.photosDirectory,
            stagedThumbnailsDirectory: prepared.thumbnailsDirectory,
          );
      try {
        await history.markCompleted(prepared.archiveFingerprint);
      } on FileSystemException catch (error, stackTrace) {
        // The relational merge and media verification are already complete.
        // History is only an optimization: entity fingerprints still make a
        // retry idempotent, so a metadata write failure must not turn a
        // successful import into a false failure for the user.
        _debugFailure(
          'backup_merge_history_write_failed',
          DatabaseFailure(
            kind: DatabaseFailureKind.storage,
            operationCode: 'backup_merge_history_write_failed',
            safeMessage: 'Backup import history could not be updated.',
            retryable: true,
            technicalCause: error,
            technicalStackTrace: stackTrace,
          ),
        );
      }
      return RestoreResult(
        success: true,
        outcome: RestoreOutcome.completed,
        photosRestored: mergeReport.photosAdded,
        memoriesImported: mergeReport.memoriesAdded,
        placesImported: mergeReport.userPoisAdded,
        tripsImported: mergeReport.tripsAdded,
        travelBooksImported: mergeReport.travelBooksAdded,
        visitsImported: mergeReport.visitsAdded,
        duplicatesSkipped: mergeReport.duplicatesSkipped,
      );
    } on OperationCancelledException {
      return const RestoreResult(
        success: false,
        outcome: RestoreOutcome.failedSafely,
        error: 'The backup import was cancelled.',
      );
    } on DatabaseFailure catch (error) {
      _debugFailure('backup_merge_failed', error);
      return RestoreResult(
        success: false,
        outcome: RestoreOutcome.failedSafely,
        error: error.safeMessage,
      );
    } on FileSystemException catch (error, stackTrace) {
      final failure = DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'backup_merge_filesystem_failed',
        safeMessage: 'The backup could not be merged into local storage.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
      _debugFailure('backup_merge_failed', failure);
      return RestoreResult(
        success: false,
        outcome: RestoreOutcome.failedSafely,
        error: failure.safeMessage,
      );
    } catch (error, stackTrace) {
      final failure = DatabaseFailure(
        kind: DatabaseFailureKind.unknown,
        operationCode: 'backup_merge_unexpected_failure',
        safeMessage: 'The backup could not be merged safely.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
      _debugFailure('backup_merge_failed', failure);
      return RestoreResult(
        success: false,
        outcome: RestoreOutcome.failedSafely,
        error: failure.safeMessage,
      );
    } finally {
      if (acquired && appDirectory != null) {
        _activeDocumentDirectories.remove(appDirectory.path);
      }
    }
  }

  Future<RestoreValidation> validateBackup(String zipPath) async {
    try {
      final decoded = await _readValidatedBackup(File(zipPath));
      try {
        final probeDirectory = await _documentsDirectoryProvider();
        final probe = File(
          p.join(
            probeDirectory.path,
            '.__restore_validation_${DateTime.now().microsecondsSinceEpoch}',
          ),
        );
        var memoryCount = 0;
        try {
          await _streamEntryToFile(decoded, decoded.databaseEntry, probe);
          final database = _validateDatabaseFile(probe.path);
          if (!database.isValid ||
              database.schemaVersion != AppDatabase.currentSchemaVersion) {
            throw const DatabaseFailure(
              kind: DatabaseFailureKind.restoreValidation,
              operationCode: 'restore_database_invalid',
              safeMessage: 'The backup database could not be verified safely.',
              retryable: false,
            );
          }
          memoryCount = database.memoryCount;
          for (final entry in [
            ...decoded.photoEntries,
            ...decoded.thumbnailEntries,
          ]) {
            await _streamEntryToFile(decoded, entry, probe);
          }
        } finally {
          if (await probe.exists()) await probe.delete();
        }
        return RestoreValidation(
          isValid: true,
          metadata: decoded.metadata,
          memoryCount: memoryCount,
          photoCount: decoded.photoEntries.length,
          thumbCount: decoded.thumbnailEntries.length,
          totalSizeBytes: decoded.compressedSizeBytes,
          schemaVersion: _readSchemaVersion(decoded.metadata),
        );
      } finally {
        await decoded.close();
      }
    } on DatabaseFailure catch (error) {
      _debugFailure('restore_validation_failed', error);
      return RestoreValidation.invalid(error.safeMessage);
    } catch (error, stackTrace) {
      final failure = DatabaseFailure(
        kind: DatabaseFailureKind.restoreValidation,
        operationCode: 'restore_validation_unexpected',
        safeMessage: 'The backup file is invalid or corrupted.',
        retryable: false,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
      _debugFailure('restore_validation_failed', failure);
      return RestoreValidation.invalid(failure.safeMessage);
    }
  }

  Future<RestoreResult> restoreBackup(
    String zipPath, {
    void Function(String status, double progress)? onProgress,
  }) async {
    Directory? stagingDirectory;
    Directory? rollbackDirectory;
    Directory? appDirectory;
    _DecodedBackup? decoded;
    var acquired = false;

    try {
      appDirectory = await _documentsDirectoryProvider();
      await appDirectory.create(recursive: true);
      acquired = _activeDocumentDirectories.add(appDirectory.path);
      if (!acquired) {
        return const RestoreResult(
          success: false,
          outcome: RestoreOutcome.alreadyRunning,
          error: 'A restore operation is already running.',
        );
      }
      await _recoverInterruptedRestores(appDirectory);
      onProgress?.call('Reading backup...', 0.0);
      decoded = await _readValidatedBackup(File(zipPath));
      await _checkpoint(RestoreFaultPoint.afterArchiveValidation);
      final importHistory = _RestoreImportHistory(appDirectory);
      if (await importHistory.wasCompleted(decoded.archiveFingerprint)) {
        return const RestoreResult(
          success: true,
          outcome: RestoreOutcome.alreadyImported,
        );
      }

      final restoreId = DateTime.now().microsecondsSinceEpoch.toString();
      stagingDirectory = Directory(
        p.join(appDirectory.path, '.restore_staging_$restoreId'),
      );
      rollbackDirectory = Directory(
        p.join(appDirectory.path, '.restore_rollback_$restoreId'),
      );
      await stagingDirectory.create(recursive: true);
      await rollbackDirectory.create(recursive: true);

      onProgress?.call('Restoring database...', 0.15);
      final stagedDatabase = File(
        p.join(stagingDirectory.path, AppDatabaseFiles.backupEntryName),
      );
      await _streamEntryToFile(decoded, decoded.databaseEntry, stagedDatabase);
      await _rewriteMediaPaths(stagedDatabase.path, appDirectory.path);
      final stagedValidation = _validateDatabaseFile(stagedDatabase.path);
      if (!stagedValidation.isValid) {
        throw DatabaseFailure(
          kind: DatabaseFailureKind.restoreValidation,
          operationCode: 'restore_staged_database_invalid',
          safeMessage:
              stagedValidation.error ??
              'The restored database could not be verified safely.',
          retryable: false,
        );
      }
      await _checkpoint(RestoreFaultPoint.afterStagedDatabaseValidation);

      final stagedPhotosDirectory = Directory(
        p.join(stagingDirectory.path, BackupArchivePolicy.photosDirectory),
      );
      final stagedThumbnailsDirectory = Directory(
        p.join(stagingDirectory.path, BackupArchivePolicy.thumbnailsDirectory),
      );
      await stagedPhotosDirectory.create(recursive: true);
      await stagedThumbnailsDirectory.create(recursive: true);

      var photosRestored = 0;
      for (final entry in decoded.photoEntries) {
        photosRestored += 1;
        onProgress?.call(
          'Restoring photos ($photosRestored/${decoded.photoEntries.length})...',
          0.2 +
              (0.4 *
                  photosRestored /
                  decoded.photoEntries.length.clamp(1, 1 << 30)),
        );
        await _writeMediaEntry(decoded, entry, stagedPhotosDirectory);
      }

      var thumbnailsRestored = 0;
      for (final entry in decoded.thumbnailEntries) {
        thumbnailsRestored += 1;
        onProgress?.call(
          'Restoring thumbnails ($thumbnailsRestored/${decoded.thumbnailEntries.length})...',
          0.6 +
              (0.25 *
                  thumbnailsRestored /
                  decoded.thumbnailEntries.length.clamp(1, 1 << 30)),
        );
        await _writeMediaEntry(decoded, entry, stagedThumbnailsDirectory);
      }
      await _checkpoint(RestoreFaultPoint.afterMediaStaged);

      onProgress?.call('Finalizing...', 0.9);
      final currentDatabase = await AppDatabaseFiles.resolveExistingOrPreferred(
        appDirectory,
      );
      // Persist the tiny recovery marker before any live multi-file mutation.
      // Clean launches skip broad restore scans unless this marker exists.
      await RecoveryMarker.write('restore');

      final journal = await _swapRestoredFiles(
        currentDatabasePath: currentDatabase.path,
        appDirectoryPath: appDirectory.path,
        stagedDatabase: stagedDatabase,
        stagedPhotosDirectory: stagedPhotosDirectory,
        stagedThumbnailsDirectory: stagedThumbnailsDirectory,
        rollbackDirectory: rollbackDirectory,
        checkpoint: _checkpoint,
      );

      await _checkpoint(RestoreFaultPoint.beforeLiveValidation);
      final liveValidation = _validateDatabaseFile(currentDatabase.path);
      if (!liveValidation.isValid) {
        throw DatabaseFailure(
          kind: DatabaseFailureKind.replacement,
          operationCode: 'restore_live_database_verification_failed',
          safeMessage: 'The restored database could not be activated safely.',
          retryable: true,
        );
      }
      await journal.markLiveValidated();
      await _checkpoint(RestoreFaultPoint.afterLiveValidation);
      await _checkpoint(RestoreFaultPoint.beforeCommit);
      await journal.markCommitted();
      await _checkpoint(RestoreFaultPoint.afterCommit);
      await importHistory.markCompleted(decoded.archiveFingerprint);

      await _checkpoint(RestoreFaultPoint.beforeCleanup);
      await stagingDirectory.delete(recursive: true);
      stagingDirectory = null;
      await rollbackDirectory.delete(recursive: true);
      rollbackDirectory = null;
      await RecoveryMarker.clear();

      onProgress?.call('Restore complete!', 1.0);
      return RestoreResult(
        success: true,
        outcome: RestoreOutcome.completed,
        photosRestored: photosRestored,
        thumbsRestored: thumbnailsRestored,
      );
    } on RestoreSimulatedProcessInterruption {
      // Intentionally retain staging and rollback state. A real process death
      // would skip catch/finally work entirely; a fresh startup must repair
      // this state from the persisted journal.
      return const RestoreResult(
        success: false,
        outcome: RestoreOutcome.recoveryRequired,
        error: 'Restore was interrupted and needs startup recovery.',
      );
    } on DatabaseFailure catch (error) {
      _debugFailure('restore_failed', error);
      final rollbackFailure = await _rollbackAndCleanup(
        rollbackDirectory,
        stagingDirectory,
      );
      return RestoreResult(
        success: false,
        outcome: RestoreOutcome.validationFailed,
        error: rollbackFailure?.safeMessage ?? error.safeMessage,
      );
    } on FileSystemException catch (error, stackTrace) {
      final failure = DatabaseFailure(
        kind: DatabaseFailureKind.storage,
        operationCode: 'restore_filesystem_failed',
        safeMessage: 'The backup could not be restored to local storage.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
      _debugFailure('restore_failed', failure);
      final rollbackFailure = await _rollbackAndCleanup(
        rollbackDirectory,
        stagingDirectory,
      );
      return RestoreResult(
        success: false,
        outcome: RestoreOutcome.failedSafely,
        error: rollbackFailure?.safeMessage ?? failure.safeMessage,
      );
    } catch (error, stackTrace) {
      final failure = DatabaseFailure(
        kind: DatabaseFailureKind.unknown,
        operationCode: 'restore_unexpected_failure',
        safeMessage: 'The backup could not be restored safely.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
      _debugFailure('restore_failed', failure);
      final rollbackFailure = await _rollbackAndCleanup(
        rollbackDirectory,
        stagingDirectory,
      );
      return RestoreResult(
        success: false,
        outcome: RestoreOutcome.failedSafely,
        error: rollbackFailure?.safeMessage ?? failure.safeMessage,
      );
    } finally {
      if (decoded != null) await decoded.close();
      if (acquired && appDirectory != null) {
        _activeDocumentDirectories.remove(appDirectory.path);
      }
    }
  }

  Future<_DecodedBackup> _readValidatedBackup(File file) async {
    if (!await file.exists()) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.restoreValidation,
        operationCode: 'restore_backup_missing',
        safeMessage: 'The selected backup file could not be found.',
        retryable: false,
      );
    }

    final compressedLength = await file.length();
    final report = await _archivePolicy.inspectZipFile(file);
    try {
      final metadataEntries = report.entries
          .where((entry) => entry.name == BackupArchivePolicy.metadataEntryName)
          .toList(growable: false);
      if (metadataEntries.length != 1) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.restoreValidation,
          operationCode: 'restore_metadata_missing',
          safeMessage: 'The backup metadata is missing.',
          retryable: false,
        );
      }

      final metadata = _decodeMetadataBytes(
        await _readBoundedEntry(file, metadataEntries.single),
      );
      if (!_archivePolicy.isSupportedFormatVersion(metadata['version'])) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.restoreValidation,
          operationCode: 'restore_format_version_unsupported',
          safeMessage: 'The backup format version is not supported.',
          retryable: false,
        );
      }
      final metadataSchemaVersion = _readSchemaVersion(metadata);
      if (metadataSchemaVersion != AppDatabase.currentSchemaVersion) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.restoreValidation,
          operationCode: 'restore_schema_version_unsupported',
          safeMessage: 'The backup database version is not supported.',
          retryable: false,
        );
      }

      final databaseEntry = report.entries.singleWhere(
        (entry) => entry.name == BackupArchivePolicy.databaseEntryName,
      );
      final photoEntries = <ZipPreflightEntry>[];
      final thumbnailEntries = <ZipPreflightEntry>[];
      for (final entry in report.entries) {
        final normalized = entry.name;
        if (normalized.startsWith('${BackupArchivePolicy.photosDirectory}/')) {
          photoEntries.add(entry);
        } else if (normalized.startsWith(
          '${BackupArchivePolicy.thumbnailsDirectory}/',
        )) {
          thumbnailEntries.add(entry);
        }
      }

      if (!_metadataCountMatches(metadata['photoCount'], photoEntries.length) ||
          !_metadataCountMatches(
            metadata['thumbCount'],
            thumbnailEntries.length,
          )) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.restoreValidation,
          operationCode: 'restore_metadata_count_mismatch',
          safeMessage: 'The backup metadata does not match its media files.',
          retryable: false,
        );
      }

      return _DecodedBackup(
        metadata: metadata,
        databaseEntry: databaseEntry,
        photoEntries: List.unmodifiable(photoEntries),
        thumbnailEntries: List.unmodifiable(thumbnailEntries),
        compressedSizeBytes: compressedLength,
        archiveFingerprint: (await sha256.bind(file.openRead()).first)
            .toString(),
        archiveFile: file,
      );
    } finally {
      // File streams are opened per entry and closed by their consumers.
    }
  }

  bool _metadataCountMatches(Object? rawValue, int actualCount) {
    final parsed = switch (rawValue) {
      int value => value,
      num value => value.toInt(),
      String value => int.tryParse(value),
      _ => null,
    };
    return parsed == actualCount;
  }

  Map<String, dynamic> _decodeMetadataBytes(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map) throw const FormatException('not a map');
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    } catch (error, stackTrace) {
      throw DatabaseFailure(
        kind: DatabaseFailureKind.restoreValidation,
        operationCode: 'restore_metadata_invalid',
        safeMessage: 'The backup metadata is invalid.',
        retryable: false,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
    }
  }

  Future<List<int>> _readBoundedEntry(
    File file,
    ZipPreflightEntry entry,
  ) async {
    if (entry.uncompressedBytes > _archivePolicy.maxMetadataBytes) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.restoreValidation,
        operationCode: 'restore_metadata_too_large',
        safeMessage: 'The backup metadata is invalid.',
        retryable: false,
      );
    }
    final chunks = <int>[];
    await _streamEntry(file, entry, (bytes) {
      chunks.addAll(bytes);
    });
    return chunks;
  }

  Future<void> _streamEntryToFile(
    _DecodedBackup backup,
    ZipPreflightEntry entry,
    File target,
  ) async {
    await target.parent.create(recursive: true);
    final sink = target.openWrite();
    try {
      final digest = await _streamEntry(backup.archiveFile, entry, sink.add);
      await sink.flush();
      _validateEntryIntegrityDigest(
        metadata: backup.metadata,
        entryName: entry.name,
        bytes: entry.uncompressedBytes,
        digest: digest,
      );
    } finally {
      await sink.close();
    }
    if (await target.length() != entry.uncompressedBytes) {
      await target.delete();
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.restoreValidation,
        operationCode: 'restore_entry_length_mismatch',
        safeMessage: 'The backup ZIP file is corrupted.',
        retryable: false,
      );
    }
  }

  Future<String> _streamEntry(
    File archive,
    ZipPreflightEntry entry,
    void Function(List<int>) onChunk,
  ) async {
    final crc = _Crc32Accumulator();
    Digest? digest;
    final hash = sha256.startChunkedConversion(
      _DigestSink((value) => digest = value),
    );
    var length = 0;
    Stream<List<int>> stream = archive.openRead(
      entry.localDataOffset,
      entry.localDataOffset + entry.compressedBytes,
    );
    if (entry.compressionMethod == 8) {
      stream = stream.transform(io.ZLibDecoder(raw: true));
    }
    try {
      await for (final bytes in stream) {
        length += bytes.length;
        if (length > entry.uncompressedBytes) {
          throw const DatabaseFailure(
            kind: DatabaseFailureKind.restoreValidation,
            operationCode: 'restore_entry_size_exceeded',
            safeMessage: 'The backup ZIP file is corrupted.',
            retryable: false,
          );
        }
        crc.add(bytes);
        hash.add(bytes);
        onChunk(bytes);
      }
      hash.close();
      if (length != entry.uncompressedBytes || crc.hash != entry.crc32) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.restoreValidation,
          operationCode: 'restore_entry_crc_mismatch',
          safeMessage: 'The backup ZIP file is corrupted.',
          retryable: false,
        );
      }
      return digest.toString();
    } catch (error, stackTrace) {
      if (error is DatabaseFailure) rethrow;
      throw DatabaseFailure(
        kind: DatabaseFailureKind.restoreValidation,
        operationCode: 'restore_zip_decode_failed',
        safeMessage: 'The backup ZIP file is corrupted.',
        retryable: false,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
    }
  }

  void _validateEntryIntegrityDigest({
    required Map<String, dynamic> metadata,
    required String entryName,
    required int bytes,
    required String digest,
  }) {
    if (!_archivePolicy.requiresEntryIntegrity(metadata['version'])) return;
    final integrity = metadata['integrity'];
    final entries = integrity is Map ? integrity['entries'] : null;
    final expected = entries is Map ? entries[entryName] : null;
    if (integrity is! Map ||
        integrity['algorithm'] != 'sha256' ||
        expected is! Map ||
        expected['bytes'] is! num ||
        expected['sha256'] is! String ||
        (expected['bytes'] as num).toInt() != bytes ||
        expected['sha256'] != digest) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.restoreValidation,
        operationCode: 'restore_integrity_mismatch',
        safeMessage: 'The backup integrity check failed.',
        retryable: false,
      );
    }
  }

  int? _readSchemaVersion(Map<String, dynamic> metadata) {
    final raw = metadata['schemaVersion'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }

  _DatabaseValidationResult _validateDatabaseFile(String databasePath) {
    sqlite.Database? database;
    try {
      database = sqlite.sqlite3.open(
        databasePath,
        mode: sqlite.OpenMode.readOnly,
      );
      database.execute('PRAGMA foreign_keys = ON');
      final integrity = DatabaseIntegrityChecker.checkSqlite(database);
      if (!integrity.quickCheckPassed) {
        return const _DatabaseValidationResult.invalid(
          'The backup database integrity check failed.',
        );
      }
      if (integrity.foreignKeyViolationCount != 0) {
        return const _DatabaseValidationResult.invalid(
          'The backup database has broken foreign keys.',
        );
      }

      final tableRows = database.select(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final tableNames = tableRows
          .map((row) => row['name'] as String?)
          .whereType<String>()
          .toSet();
      final missingTables = _requiredCoreTables.difference(tableNames);
      if (missingTables.isNotEmpty) {
        return const _DatabaseValidationResult.invalid(
          'The backup database is missing required tables.',
        );
      }

      final schemaRows = database.select('PRAGMA user_version');
      final rawVersion = schemaRows.isEmpty
          ? null
          : schemaRows.first.values.first;
      final schemaVersion = switch (rawVersion) {
        int value => value,
        BigInt value => value.toInt(),
        String value => int.tryParse(value),
        _ => null,
      };
      if (schemaVersion == null) {
        return const _DatabaseValidationResult.invalid(
          'The backup database version is missing.',
        );
      }
      final memoryRows = database.select(
        'SELECT COUNT(*) AS count FROM memory_entries',
      );
      final rawMemoryCount = memoryRows.single['count'];
      final memoryCount = switch (rawMemoryCount) {
        int value => value,
        BigInt value => value.toInt(),
        num value => value.toInt(),
        _ => 0,
      };
      return _DatabaseValidationResult.valid(
        schemaVersion: schemaVersion,
        memoryCount: memoryCount,
      );
    } catch (error) {
      final message = error.toString().toLowerCase();
      return _DatabaseValidationResult.invalid(
        message.contains('malformed')
            ? 'The backup database is corrupted.'
            : 'The backup database could not be opened safely.',
      );
    } finally {
      database?.close();
    }
  }

  Future<void> _rewriteMediaPaths(String databasePath, String appPath) async {
    final database = sqlite.sqlite3.open(databasePath);
    var transactionStarted = false;
    try {
      database.execute('PRAGMA foreign_keys = ON');
      database.execute('BEGIN IMMEDIATE');
      transactionStarted = true;
      if (_tableExists(database, 'photos')) {
        _rewritePhotoPaths(database, appPath);
      }
      if (_tableExists(database, 'trips')) {
        _rewriteTripCoverPaths(database, appPath);
      }
      if (_tableExists(database, 'travel_book_pages')) {
        _rewriteTravelBookSpecPaths(database, appPath);
      }
      database.execute('COMMIT');
      transactionStarted = false;
    } catch (error, stackTrace) {
      if (transactionStarted) {
        try {
          database.execute('ROLLBACK');
        } catch (rollbackError) {
          if (kDebugMode) {
            debugPrint(
              'restore_media_path_rollback_failed '
              'type=${rollbackError.runtimeType}',
            );
          }
        }
      }
      Error.throwWithStackTrace(error, stackTrace);
    } finally {
      database.close();
    }
  }

  bool _tableExists(sqlite.Database database, String tableName) =>
      database.select(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ? LIMIT 1",
        <Object?>[tableName],
      ).isNotEmpty;

  void _rewritePhotoPaths(sqlite.Database database, String appPath) {
    final rows = database.select(
      'SELECT id, local_path, thumbnail_path FROM photos',
    );
    final update = database.prepare(
      'UPDATE photos SET local_path = ?, thumbnail_path = ? WHERE id = ?',
    );
    try {
      for (final row in rows) {
        update.execute(<Object?>[
          _portableMediaPath(
            appPath,
            BackupArchivePolicy.photosDirectory,
            row['local_path'] as String?,
          ),
          _portableMediaPath(
            appPath,
            BackupArchivePolicy.thumbnailsDirectory,
            row['thumbnail_path'] as String?,
          ),
          row['id'] as String,
        ]);
      }
    } finally {
      update.close();
    }
  }

  void _rewriteTripCoverPaths(sqlite.Database database, String appPath) {
    final rows = database.select(
      'SELECT id, cover_photo_path FROM trips '
      "WHERE cover_photo_path IS NOT NULL AND cover_photo_path != ''",
    );
    final update = database.prepare(
      'UPDATE trips SET cover_photo_path = ? WHERE id = ?',
    );
    try {
      for (final row in rows) {
        update.execute(<Object?>[
          _portableMediaPath(
            appPath,
            BackupArchivePolicy.photosDirectory,
            row['cover_photo_path'] as String?,
          ),
          row['id'] as String,
        ]);
      }
    } finally {
      update.close();
    }
  }

  void _rewriteTravelBookSpecPaths(sqlite.Database database, String appPath) {
    final rows = database.select('SELECT id, spec_json FROM travel_book_pages');
    final update = database.prepare(
      'UPDATE travel_book_pages SET spec_json = ? WHERE id = ?',
    );
    try {
      for (final row in rows) {
        final decoded = jsonDecode(row['spec_json'] as String);
        update.execute(<Object?>[
          jsonEncode(_rewriteJsonMediaPaths(decoded, appPath)),
          row['id'] as String,
        ]);
      }
    } finally {
      update.close();
    }
  }

  dynamic _rewriteJsonMediaPaths(dynamic value, String appPath) {
    if (value is List) {
      return value
          .map((item) => _rewriteJsonMediaPaths(item, appPath))
          .toList(growable: false);
    }
    if (value is Map) {
      return value.map((key, rawValue) {
        if (key == 'localPath' && rawValue is String) {
          return MapEntry(
            key,
            _portableMediaPath(
              appPath,
              BackupArchivePolicy.photosDirectory,
              rawValue,
            ),
          );
        }
        if (key == 'thumbnailPath' && rawValue is String) {
          return MapEntry(
            key,
            _portableMediaPath(
              appPath,
              BackupArchivePolicy.thumbnailsDirectory,
              rawValue,
            ),
          );
        }
        return MapEntry(key, _rewriteJsonMediaPaths(rawValue, appPath));
      });
    }
    return value;
  }

  String? _portableMediaPath(
    String appPath,
    String childDirectory,
    String? originalPath,
  ) {
    final trimmed = originalPath?.trim();
    if (trimmed == null || trimmed.isEmpty) return originalPath;
    final fileName = p.basename(trimmed);
    if (!_isSafeLeafName(fileName)) return originalPath;
    return p.join(appPath, childDirectory, fileName);
  }

  Future<void> _writeMediaEntry(
    _DecodedBackup backup,
    ZipPreflightEntry entry,
    Directory targetDirectory,
  ) async {
    final normalized = entry.name;
    final segments = normalized.split('/');
    if (segments.length != 2 || !_isSafeLeafName(segments.last)) {
      throw const DatabaseFailure(
        kind: DatabaseFailureKind.restoreValidation,
        operationCode: 'restore_media_filename_invalid',
        safeMessage: 'The backup contains an unsafe media file name.',
        retryable: false,
      );
    }
    final target = File(p.join(targetDirectory.path, segments.last));
    await _streamEntryToFile(backup, entry, target);
    if (_hasCustomRestoredFileWriter) {
      await _restoredFileWriter(target, await target.readAsBytes());
    }
  }

  bool _isSafeLeafName(String value) =>
      value.isNotEmpty &&
      value != '.' &&
      value != '..' &&
      !value.contains('/') &&
      !value.contains('\\');

  Future<_RestoreSwapJournal> _swapRestoredFiles({
    required String currentDatabasePath,
    required String appDirectoryPath,
    required File stagedDatabase,
    required Directory stagedPhotosDirectory,
    required Directory stagedThumbnailsDirectory,
    required Directory rollbackDirectory,
    required Future<void> Function(RestoreFaultPoint point) checkpoint,
  }) async {
    final originalLocations = <String, String?>{
      currentDatabasePath: p.join(rollbackDirectory.path, 'database'),
      '$currentDatabasePath-journal': p.join(
        rollbackDirectory.path,
        'database-journal',
      ),
      '$currentDatabasePath-wal': p.join(
        rollbackDirectory.path,
        'database-wal',
      ),
      '$currentDatabasePath-shm': p.join(
        rollbackDirectory.path,
        'database-shm',
      ),
      p.join(appDirectoryPath, BackupArchivePolicy.photosDirectory): p.join(
        rollbackDirectory.path,
        BackupArchivePolicy.photosDirectory,
      ),
      p.join(appDirectoryPath, BackupArchivePolicy.thumbnailsDirectory): p.join(
        rollbackDirectory.path,
        BackupArchivePolicy.thumbnailsDirectory,
      ),
    };

    for (final entry in originalLocations.entries.toList(growable: false)) {
      final type = await FileSystemEntity.type(entry.key, followLinks: false);
      if (type == FileSystemEntityType.notFound) {
        originalLocations[entry.key] = null;
      } else if (type == FileSystemEntityType.link) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.replacement,
          operationCode: 'restore_live_target_symlink_rejected',
          safeMessage: 'The current storage layout is unsafe for restore.',
          retryable: false,
        );
      } else if (type != FileSystemEntityType.file &&
          type != FileSystemEntityType.directory) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.replacement,
          operationCode: 'restore_live_target_type_invalid',
          safeMessage: 'The current storage layout is not supported.',
          retryable: false,
        );
      }
    }

    final journal = _RestoreSwapJournal(
      rollbackDirectory: rollbackDirectory,
      originalLocations: originalLocations,
    );
    // Persist the complete original-state plan before moving the first live
    // file. This closes the crash window between rename and journal update.
    await journal.persist();
    await checkpoint(RestoreFaultPoint.afterJournalPrepared);

    for (final entry in originalLocations.entries) {
      final rollbackPath = entry.value;
      if (rollbackPath == null) continue;
      await _renameEntity(entry.key, rollbackPath);
    }
    await journal.markLiveMoved();
    await checkpoint(RestoreFaultPoint.afterLiveMoved);

    await stagedDatabase.rename(currentDatabasePath);
    await checkpoint(RestoreFaultPoint.afterCandidateDatabasePromoted);
    await stagedPhotosDirectory.rename(
      p.join(appDirectoryPath, BackupArchivePolicy.photosDirectory),
    );
    await stagedThumbnailsDirectory.rename(
      p.join(appDirectoryPath, BackupArchivePolicy.thumbnailsDirectory),
    );
    await journal.markCandidatePromoted();
    await checkpoint(RestoreFaultPoint.afterCandidateMediaPromoted);
    return journal;
  }

  Future<void> _checkpoint(RestoreFaultPoint point) async {
    final injector = _faultInjector;
    if (injector != null) await injector(point);
  }

  Future<void> _renameEntity(String source, String target) async {
    final type = await FileSystemEntity.type(source, followLinks: false);
    if (type == FileSystemEntityType.file) {
      await File(source).rename(target);
      return;
    }
    if (type == FileSystemEntityType.directory) {
      await Directory(source).rename(target);
      return;
    }
    throw const DatabaseFailure(
      kind: DatabaseFailureKind.replacement,
      operationCode: 'restore_live_target_disappeared',
      safeMessage: 'The current database files changed during restore.',
      retryable: true,
    );
  }

  Future<DatabaseFailure?> _rollbackAndCleanup(
    Directory? rollbackDirectory,
    Directory? stagingDirectory,
  ) async {
    DatabaseFailure? rollbackFailure;
    if (rollbackDirectory != null && await rollbackDirectory.exists()) {
      try {
        final journal = await _RestoreSwapJournal.load(rollbackDirectory);
        if (journal == null) {
          final entries = await rollbackDirectory
              .list(followLinks: false)
              .toList();
          if (entries.isEmpty) {
            await rollbackDirectory.delete();
          } else {
            rollbackFailure = const DatabaseFailure(
              kind: DatabaseFailureKind.replacement,
              operationCode: 'restore_rollback_manifest_invalid',
              safeMessage:
                  'Restore recovery data could not be verified. Existing files were preserved for recovery.',
              retryable: false,
            );
          }
        } else if (!journal.committed) {
          await journal.rollback();
          await rollbackDirectory.delete(recursive: true);
        } else {
          await rollbackDirectory.delete(recursive: true);
        }
      } catch (error, stackTrace) {
        rollbackFailure = DatabaseFailure(
          kind: DatabaseFailureKind.replacement,
          operationCode: 'restore_rollback_failed',
          safeMessage:
              'Restore failed and the previous database could not be reactivated automatically.',
          retryable: false,
          technicalCause: error,
          technicalStackTrace: stackTrace,
        );
        if (kDebugMode) {
          debugPrint('restore_rollback_failed type=${error.runtimeType}');
        }
      }
    }
    if (stagingDirectory != null && await stagingDirectory.exists()) {
      try {
        await stagingDirectory.delete(recursive: true);
      } catch (_) {
        // Staging cleanup is best-effort after live data recovery.
      }
    }
    return rollbackFailure;
  }

  Future<RestoreRecoveryReport> _recoverInterruptedRestores(
    Directory appDirectory,
  ) async {
    var recovered = 0;
    var cleaned = 0;
    await for (final entity in appDirectory.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (entity is Directory && name.startsWith('.restore_staging_')) {
        await entity.delete(recursive: true);
        cleaned += 1;
        continue;
      }
      if (entity is! Directory || !name.startsWith('.restore_rollback_')) {
        continue;
      }
      final journal = await _RestoreSwapJournal.load(entity);
      if (journal == null) {
        // The rollback directory is allocated before a journal can be
        // persisted. A process ending in that narrow pre-journal window has
        // not moved live data, so an empty directory is safe, deterministic
        // cleanup rather than a manual-recovery condition.
        final entries = await entity.list(followLinks: false).toList();
        if (entries.isEmpty) {
          await entity.delete();
          cleaned += 1;
          continue;
        }
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.replacement,
          operationCode: 'restore_recovery_manifest_invalid',
          safeMessage:
              'An interrupted restore needs manual recovery before another restore can start.',
          retryable: false,
        );
      }
      if (journal.phase == _RestoreJournalPhase.liveValidated.name) {
        final live = await AppDatabaseFiles.resolveExistingOrPreferred(
          appDirectory,
        );
        final validation = _validateDatabaseFile(live.path);
        if (validation.isValid) {
          await journal.markCommitted();
          recovered += 1;
        } else {
          await journal.rollback();
          recovered += 1;
        }
      } else if (!journal.committed) {
        await journal.rollback();
        recovered += 1;
      } else {
        // A durable commit is only cleanup permission after the promoted live
        // database still opens cleanly. If it does not, retain the rollback
        // directory as the only known-good evidence and surface recovery.
        final live = await AppDatabaseFiles.resolveExistingOrPreferred(
          appDirectory,
        );
        final validation = _validateDatabaseFile(live.path);
        if (!validation.isValid) {
          throw const DatabaseFailure(
            kind: DatabaseFailureKind.replacement,
            operationCode: 'restore_recovery_committed_live_invalid',
            safeMessage:
                'The restored database could not be verified. Previous data was kept for recovery.',
            retryable: false,
          );
        }
      }
      await entity.delete(recursive: true);
      cleaned += 1;
    }
    final liveDatabase = await AppDatabaseFiles.resolveExistingOrPreferred(
      appDirectory,
    );
    // A normal restore may intentionally replace a damaged local database.  The
    // recovery barrier must validate a database whose state it actually
    // recovered, but must not reject a valid incoming archive solely because
    // the pre-restore live copy is corrupt and no journal exists yet.
    if ((recovered > 0 || cleaned > 0) && await liveDatabase.exists()) {
      final validation = _validateDatabaseFile(liveDatabase.path);
      if (!validation.isValid) {
        throw DatabaseFailure(
          kind: DatabaseFailureKind.replacement,
          operationCode: 'restore_recovery_live_database_invalid',
          safeMessage:
              'Restore recovery could not verify the active local database.',
          retryable: false,
        );
      }
    }
    return RestoreRecoveryReport(recovered: recovered, cleaned: cleaned);
  }

  void _debugFailure(String event, DatabaseFailure failure) {
    if (!kDebugMode) return;
    debugPrint(
      '$event code=${failure.operationCode} '
      'cause=${failure.technicalCause}',
    );
  }
}

class RestoreCoordinator {
  static bool _coordinating = false;
  final AppDatabase _database;
  final RestoreService _restoreService;
  final OperationCoordinator _operationCoordinator;
  final Future<void> Function()? _quiesceDataPlane;
  final Future<void> Function()? _resumeDataPlane;
  final VoidCallback _onDatabaseReplaced;

  RestoreCoordinator({
    required AppDatabase database,
    required RestoreService restoreService,
    OperationCoordinator? operationCoordinator,
    Future<void> Function()? quiesceDataPlane,
    Future<void> Function()? resumeDataPlane,
    required VoidCallback onDatabaseReplaced,
  }) : _database = database,
       _restoreService = restoreService,
       _operationCoordinator = operationCoordinator ?? OperationCoordinator(),
       _quiesceDataPlane = quiesceDataPlane,
       _resumeDataPlane = resumeDataPlane,
       _onDatabaseReplaced = onDatabaseReplaced;

  Future<PreparedBackup> prepareAdditiveImport(
    String backupPath, {
    String? password,
    OperationCancellationToken? cancellationToken,
    void Function(String status, double progress)? onProgress,
  }) => _restoreService.prepareBackup(
    backupPath,
    password: password,
    cancellationToken: cancellationToken,
    onProgress: onProgress,
  );

  Future<void> verifyEncryptedBackupPassword(
    String backupPath, {
    required String password,
    OperationCancellationToken? cancellationToken,
  }) => _restoreService.verifyEncryptedBackupPassword(
    backupPath,
    password: password,
    cancellationToken: cancellationToken,
  );

  Future<RestoreResult> mergePreparedBackup(
    PreparedBackup prepared, {
    OperationCancellationToken? cancellationToken,
    void Function(String status, double progress)? onProgress,
  }) async {
    if (_coordinating) {
      return const RestoreResult(
        success: false,
        outcome: RestoreOutcome.alreadyRunning,
        error: 'A backup operation is already running.',
      );
    }
    _coordinating = true;
    final operationId = IdGenerator.uuid();
    var dataPlaneQuiesced = false;
    try {
      final coordinated = await _operationCoordinator
          .runExclusive<RestoreResult>(
            key: 'backup-additive-import',
            operationId: operationId,
            resources: const <String>['data-plane'],
            drainTimeout: const Duration(seconds: 30),
            cancellationToken: cancellationToken,
            quiesce: () async {
              dataPlaneQuiesced = true;
              await _quiesceDataPlane?.call();
            },
            action: () async => OperationSuccess<RestoreResult>(
              operationId: operationId,
              value: await _restoreService.mergePreparedBackup(
                prepared,
                database: _database,
                cancellationToken: cancellationToken,
                onProgress: onProgress,
              ),
            ),
          );
      return switch (coordinated) {
        OperationSuccess<RestoreResult>(:final value) => value,
        OperationRejected<RestoreResult>() => const RestoreResult(
          success: false,
          outcome: RestoreOutcome.alreadyRunning,
          error: 'Another data operation is still running.',
        ),
        OperationCancelled<RestoreResult>() => const RestoreResult(
          success: false,
          outcome: RestoreOutcome.failedSafely,
          error: 'The backup import was cancelled.',
        ),
        OperationFailed<RestoreResult>(:final safeMessage) => RestoreResult(
          success: false,
          outcome: RestoreOutcome.failedSafely,
          error: safeMessage,
        ),
      };
    } on OperationCancelledException {
      return const RestoreResult(
        success: false,
        outcome: RestoreOutcome.failedSafely,
        error: 'The backup import was cancelled.',
      );
    } catch (error, stackTrace) {
      final failure = DatabaseFailure(
        kind: DatabaseFailureKind.unknown,
        operationCode: 'backup_merge_quiesce_failed',
        safeMessage: 'The app could not pause active data operations safely.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
      _debugFailure('backup_merge_quiesce_failed', failure);
      return RestoreResult(
        success: false,
        outcome: RestoreOutcome.failedSafely,
        error: failure.safeMessage,
      );
    } finally {
      try {
        if (dataPlaneQuiesced) await _resumeDataPlane?.call();
      } finally {
        _coordinating = false;
      }
    }
  }

  Future<RestoreResult> restoreBackup(
    String zipPath, {
    void Function(String status, double progress)? onProgress,
  }) async {
    if (_coordinating) {
      return const RestoreResult(
        success: false,
        outcome: RestoreOutcome.alreadyRunning,
        error: 'A restore operation is already running.',
      );
    }
    _coordinating = true;
    var dataPlaneQuiesced = false;
    var databaseWasClosed = false;
    try {
      final validation = await _restoreService.validateBackup(zipPath);
      if (!validation.isValid) {
        return RestoreResult(
          success: false,
          outcome: RestoreOutcome.validationFailed,
          error: validation.error ?? 'Backup validation failed.',
        );
      }
      final operationId = IdGenerator.uuid();
      final coordinated = await _operationCoordinator
          .runExclusive<RestoreResult>(
            key: 'backup-replace',
            operationId: operationId,
            resources: const <String>['data-plane'],
            quiesce: () async {
              dataPlaneQuiesced = true;
              await _quiesceDataPlane?.call();
            },
            action: () async {
              await _database.customStatement(
                'PRAGMA wal_checkpoint(TRUNCATE)',
              );
              await _database.close();
              databaseWasClosed = true;
              final result = await _restoreService.restoreBackup(
                zipPath,
                onProgress: onProgress,
              );
              return OperationSuccess<RestoreResult>(
                value: result,
                operationId: operationId,
              );
            },
          );
      return switch (coordinated) {
        OperationSuccess<RestoreResult>(:final value) => value,
        OperationRejected<RestoreResult>() => const RestoreResult(
          success: false,
          outcome: RestoreOutcome.alreadyRunning,
          error: 'Another data operation is still running.',
        ),
        OperationCancelled<RestoreResult>() => const RestoreResult(
          success: false,
          outcome: RestoreOutcome.failedSafely,
          error: 'The restore was cancelled.',
        ),
        OperationFailed<RestoreResult>(:final safeMessage) => RestoreResult(
          success: false,
          outcome: RestoreOutcome.failedSafely,
          error: safeMessage,
        ),
      };
    } catch (error, stackTrace) {
      final failure = DatabaseFailure(
        kind: DatabaseFailureKind.unknown,
        operationCode: 'restore_quiesce_failed',
        safeMessage: 'The app could not pause active data operations safely.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
      _debugFailure('restore_quiesce_failed', failure);
      return RestoreResult(
        success: false,
        outcome: RestoreOutcome.failedSafely,
        error: failure.safeMessage,
      );
    } finally {
      if (databaseWasClosed) {
        try {
          _onDatabaseReplaced();
          dataPlaneQuiesced = false;
        } catch (error) {
          if (kDebugMode) {
            debugPrint(
              'restore_database_reopen_failed type=${error.runtimeType}',
            );
          }
        }
      }
      try {
        if (dataPlaneQuiesced) await _resumeDataPlane?.call();
      } finally {
        _coordinating = false;
      }
    }
  }

  void _debugFailure(String event, DatabaseFailure failure) {
    if (!kDebugMode) return;
    debugPrint(
      '$event code=${failure.operationCode} '
      'cause=${failure.technicalCause}',
    );
  }
}

class RestoreValidation {
  final bool isValid;
  final String? error;
  final Map<String, dynamic>? metadata;
  final int photoCount;
  final int memoryCount;
  final int thumbCount;
  final int totalSizeBytes;
  final int? schemaVersion;

  const RestoreValidation({
    required this.isValid,
    this.error,
    this.metadata,
    this.photoCount = 0,
    this.memoryCount = 0,
    this.thumbCount = 0,
    this.totalSizeBytes = 0,
    this.schemaVersion,
  });

  factory RestoreValidation.invalid(String error) =>
      RestoreValidation(isValid: false, error: error);

  String get sizeFormatted {
    if (totalSizeBytes < 1024) return '$totalSizeBytes B';
    if (totalSizeBytes < 1024 * 1024) {
      return '${(totalSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(totalSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String? get exportedAt => metadata?['exportedAt'] as String?;

  String? get appVersion => metadata?['appVersion'] as String?;
}

class RestoreResult {
  final bool success;
  final RestoreOutcome outcome;
  final String? error;
  final int photosRestored;
  final int thumbsRestored;
  final int memoriesImported;
  final int placesImported;
  final int tripsImported;
  final int travelBooksImported;
  final int visitsImported;
  final int duplicatesSkipped;

  const RestoreResult({
    required this.success,
    this.outcome = RestoreOutcome.failedSafely,
    this.error,
    this.photosRestored = 0,
    this.thumbsRestored = 0,
    this.memoriesImported = 0,
    this.placesImported = 0,
    this.tripsImported = 0,
    this.travelBooksImported = 0,
    this.visitsImported = 0,
    this.duplicatesSkipped = 0,
  });
}

class _DecodedBackup {
  final Map<String, dynamic> metadata;
  final ZipPreflightEntry databaseEntry;
  final List<ZipPreflightEntry> photoEntries;
  final List<ZipPreflightEntry> thumbnailEntries;
  final int compressedSizeBytes;
  final String archiveFingerprint;
  final File archiveFile;

  const _DecodedBackup({
    required this.metadata,
    required this.databaseEntry,
    required this.photoEntries,
    required this.thumbnailEntries,
    required this.compressedSizeBytes,
    required this.archiveFingerprint,
    required this.archiveFile,
  });

  Future<void> close() async {}
}

class _DatabaseValidationResult {
  final bool isValid;
  final String? error;
  final int? schemaVersion;
  final int memoryCount;

  const _DatabaseValidationResult.valid({
    required this.schemaVersion,
    required this.memoryCount,
  }) : isValid = true,
       error = null;

  const _DatabaseValidationResult.invalid(this.error)
    : isValid = false,
      schemaVersion = null,
      memoryCount = 0;
}

class _DigestSink implements Sink<Digest> {
  final void Function(Digest) _onValue;
  _DigestSink(this._onValue);
  @override
  void add(Digest data) => _onValue(data);
  @override
  void close() {}
}

class _Crc32Accumulator {
  int _value = 0xffffffff;
  void add(List<int> bytes) {
    for (final byte in bytes) {
      _value ^= byte;
      for (var bit = 0; bit < 8; bit += 1) {
        _value = (_value & 1) == 0 ? _value >> 1 : (_value >> 1) ^ 0xedb88320;
      }
    }
  }

  int get hash => (_value ^ 0xffffffff) & 0xffffffff;
}

/// Stores only an archive digest and a terminal state.  It deliberately never
/// records archive paths, memory text or user-media paths.
class _RestoreImportHistory {
  static const _fileName = '.restore_import_history.json';
  static const _maxEntries = 64;
  final Directory _directory;

  _RestoreImportHistory(this._directory);

  File get _file => File(p.join(_directory.path, _fileName));

  Future<bool> wasCompleted(String fingerprint) async {
    final completed = await _readCompletedFingerprints();
    return completed.containsKey(fingerprint);
  }

  Future<void> markCompleted(String fingerprint) async {
    final completed = await _readCompletedFingerprints();
    completed[fingerprint] = DateTime.now().toUtc().toIso8601String();
    final ordered = completed.entries.toList(growable: false)
      ..sort((a, b) => b.value.compareTo(a.value));
    final bounded = <String, String>{
      for (final entry in ordered.take(_maxEntries)) entry.key: entry.value,
    };

    final temporary = File('${_file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode(<String, Object>{'version': 2, 'completed': bounded}),
      flush: true,
    );
    // Replace in the same directory without an unlink window. A process
    // interruption must leave either the previous history or the new history.
    await temporary.rename(_file.path);
  }

  Future<Map<String, String>> _readCompletedFingerprints() async {
    if (!await _file.exists()) return <String, String>{};
    try {
      final value = jsonDecode(await _file.readAsString());
      if (value is! Map) return <String, String>{};
      if (value['version'] == 1 &&
          value['fingerprint'] is String &&
          value['state'] == 'completed') {
        return <String, String>{
          value['fingerprint'] as String:
              value['completedAt']?.toString() ?? '',
        };
      }
      if (value['version'] != 2 || value['completed'] is! Map) {
        return <String, String>{};
      }
      return <String, String>{
        for (final entry in (value['completed'] as Map).entries)
          if (entry.key.toString().isNotEmpty)
            entry.key.toString(): entry.value.toString(),
      };
    } catch (_) {
      // A malformed record cannot prove idempotency. Entity-level merge
      // fingerprints still prevent multiplication, and a fresh history is
      // rebuilt after the next successful import.
      return <String, String>{};
    }
  }
}

enum _RestoreJournalPhase {
  prepared,
  liveMoved,
  candidatePromoted,
  liveValidated,
  committed,
}

class _RestoreSwapJournal {
  static const _manifestFileName = 'manifest.json';

  final Directory rollbackDirectory;
  final Map<String, String?> originalLocations;
  String phase;

  _RestoreSwapJournal({
    required this.rollbackDirectory,
    required this.originalLocations,
    this.phase = 'prepared',
  });

  bool get committed => phase == _RestoreJournalPhase.committed.name;

  File get _manifest => File(p.join(rollbackDirectory.path, _manifestFileName));

  Future<void> markCommitted() async {
    await _mark(_RestoreJournalPhase.committed);
  }

  Future<void> markLiveMoved() => _mark(_RestoreJournalPhase.liveMoved);

  Future<void> markCandidatePromoted() =>
      _mark(_RestoreJournalPhase.candidatePromoted);

  Future<void> markLiveValidated() => _mark(_RestoreJournalPhase.liveValidated);

  Future<void> _mark(_RestoreJournalPhase next) async {
    phase = next.name;
    await persist();
  }

  Future<void> persist() async {
    await rollbackDirectory.create(recursive: true);
    final temporaryManifest = File('${_manifest.path}.tmp');
    await temporaryManifest.writeAsString(
      jsonEncode(<String, Object?>{
        'version': 3,
        'phase': phase,
        'originalLocations': originalLocations,
      }),
      flush: true,
    );
    // Never unlink the last recovery journal before publishing its successor.
    // Same-directory rename replaces the existing file on Android/iOS; if
    // publication fails, startup can still recover using the previous phase.
    await temporaryManifest.rename(_manifest.path);
  }

  Future<void> rollback() async {
    for (final entry in originalLocations.entries.toList().reversed) {
      final target = entry.key;
      final rollbackPath = entry.value;
      if (rollbackPath == null) {
        // The target did not exist before restore. Remove only the newly
        // installed target, if any.
        await _deleteEntityIfExists(target);
        continue;
      }

      final rollbackType = await FileSystemEntity.type(
        rollbackPath,
        followLinks: false,
      );
      if (rollbackType == FileSystemEntityType.file ||
          rollbackType == FileSystemEntityType.directory) {
        await _deleteEntityIfExists(target);
        await _renameEntity(rollbackPath, target, rollbackType);
        continue;
      }

      final targetType = await FileSystemEntity.type(
        target,
        followLinks: false,
      );
      if (targetType == FileSystemEntityType.notFound) {
        throw const DatabaseFailure(
          kind: DatabaseFailureKind.replacement,
          operationCode: 'restore_rollback_source_missing',
          safeMessage:
              'The previous database files could not be found during recovery.',
          retryable: false,
        );
      }
      // If the rollback source is absent but the target still exists, the
      // planned move likely never happened or was already restored. Preserve
      // the target instead of deleting potentially valid user data.
    }
  }

  static Future<_RestoreSwapJournal?> load(Directory directory) async {
    final manifest = File(p.join(directory.path, _manifestFileName));
    if (!await manifest.exists()) return null;
    try {
      final decoded = jsonDecode(await manifest.readAsString());
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final version = decoded['version'];
      if (version != 2 && version != 3) return null;
      final rawLocations = decoded['originalLocations'];
      if (rawLocations is! Map) return null;
      final locations = <String, String?>{};
      for (final entry in rawLocations.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (key.isEmpty || (value != null && value is! String)) return null;
        locations[key] = value as String?;
      }
      if (locations.isEmpty) return null;
      final phase = version == 2
          ? (decoded['committed'] == true
                ? _RestoreJournalPhase.committed.name
                : _RestoreJournalPhase.prepared.name)
          : decoded['phase'];
      if (phase is! String ||
          !_RestoreJournalPhase.values.any((value) => value.name == phase)) {
        return null;
      }
      return _RestoreSwapJournal(
        rollbackDirectory: directory,
        originalLocations: locations,
        phase: phase,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> _renameEntity(
    String source,
    String target,
    FileSystemEntityType type,
  ) async {
    if (type == FileSystemEntityType.file) {
      await File(source).rename(target);
    } else if (type == FileSystemEntityType.directory) {
      await Directory(source).rename(target);
    }
  }

  static Future<void> _deleteEntityIfExists(String path) async {
    final type = await FileSystemEntity.type(path, followLinks: false);
    if (type == FileSystemEntityType.file ||
        type == FileSystemEntityType.link) {
      await File(path).delete();
    } else if (type == FileSystemEntityType.directory) {
      await Directory(path).delete(recursive: true);
    }
  }
}
