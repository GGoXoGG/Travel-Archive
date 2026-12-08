import '../../../core/database/database_failure.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/services/encrypted_backup_container.dart';
import '../../../core/services/restore_service.dart';
import '../../../l10n/app_localizations.dart';

enum BackupFailureStage { create, restore }

/// Converts backup-domain failures into user-safe localized copy.
///
/// Service messages deliberately remain locale-neutral for diagnostics and
/// tests. They must never be rendered directly by the presentation layer.
String localizedBackupFailure(
  AppLocalizations l10n, {
  required BackupFailureStage stage,
  Object? error,
  String? errorCode,
  String? safeMessage,
  BackupOutcome? backupOutcome,
  RestoreOutcome? restoreOutcome,
}) {
  final resolvedCode = switch (error) {
    DatabaseFailure(:final operationCode) => operationCode,
    EncryptedBackupException(:final code) => code,
    _ => errorCode,
  };
  final resolvedMessage = switch (error) {
    DatabaseFailure(:final safeMessage) => safeMessage,
    _ => safeMessage,
  };
  final failureKind = switch (error) {
    DatabaseFailure(:final kind) => kind.name,
    _ => '',
  };
  final signature =
      '${resolvedCode ?? ''} ${resolvedMessage ?? ''} $failureKind'
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  if (backupOutcome == BackupOutcome.cancelled) {
    return l10n.backupCancelledBody;
  }
  if (backupOutcome == BackupOutcome.alreadyRunning ||
      backupOutcome == BackupOutcome.dataPlaneBusy ||
      backupOutcome == BackupOutcome.restoreInProgress ||
      restoreOutcome == RestoreOutcome.alreadyRunning) {
    return l10n.backupErrorBusy;
  }
  if (restoreOutcome == RestoreOutcome.validationFailed) {
    return l10n.backupErrorCorrupted;
  }

  if (_containsAny(signature, const [
    'space_',
    '_space',
    'capacity',
    'disk_full',
  ])) {
    return l10n.backupErrorStorage;
  }
  if (_containsAny(signature, const [
    'storage',
    'filesystem',
    'write_failed',
    'read_failed',
    'file_access',
    'copy_verification_failed',
  ])) {
    return l10n.backupErrorFileAccess;
  }

  // Import-oriented errors such as "missing backup" or "corrupt archive"
  // are misleading during export. Creation failures intentionally use their
  // own neutral fallback unless storage is the known cause.
  if (stage == BackupFailureStage.create) {
    return l10n.backupErrorCreateGeneric;
  }

  if (_containsAny(signature, const ['password', 'authentication_failed'])) {
    return l10n.backupErrorPassword;
  }
  if (_containsAny(signature, const [
    'unsupported',
    'version_not_supported',
    'version_unsupported',
    'incompatible',
  ])) {
    return l10n.backupErrorUnsupported;
  }
  if (_containsAny(signature, const [
    'backup_missing',
    'file_missing',
    'source_missing',
    'not_found',
    'does_not_exist',
    'no_longer_available',
  ])) {
    return l10n.backupErrorMissing;
  }
  if (_containsAny(signature, const [
    'malformed',
    'corrupt',
    'integrity',
    'checksum',
    'crc_',
    '_crc',
    'mismatch',
    'archive_',
    'zip_',
    'metadata_',
    'entry_',
    'unsafe',
    'traversal',
    'symlink',
    'quick_check',
    'foreign_key',
    'database_invalid',
    'validation',
  ])) {
    return l10n.backupErrorCorrupted;
  }

  return l10n.backupErrorGeneric;
}

bool _containsAny(String value, List<String> needles) =>
    needles.any(value.contains);
