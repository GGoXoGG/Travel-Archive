import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/database_failure.dart';
import 'package:travel_archive/core/services/backup_service.dart';
import 'package:travel_archive/core/services/encrypted_backup_container.dart';
import 'package:travel_archive/core/services/restore_service.dart';
import 'package:travel_archive/features/home/presentation/backup_error_localizer.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  test(
    'backup failures are localized from typed codes, never safeMessage',
    () async {
      final tr = await MemoryMapLocalizations.delegate.load(const Locale('tr'));
      const englishTechnicalMessage =
          'The raw service error must stay private.';

      final cases = <(Object, String)>[
        (
          const EncryptedBackupException.passwordInvalid(),
          'Bu parola yedekle eşleşmiyor.',
        ),
        (
          const EncryptedBackupException.authenticationFailed(),
          'Bu parola yedekle eşleşmiyor.',
        ),
        (
          const EncryptedBackupException.unsupported(),
          'Bu yedek sürümü desteklenmiyor.',
        ),
        (
          const EncryptedBackupException.malformed(),
          'Bu yedek bozuk veya eksik.',
        ),
        (
          const EncryptedBackupException.readFailed(),
          'Dosyaya erişilemedi. Depolama erişimini kontrol et.',
        ),
        (
          const DatabaseFailure(
            kind: DatabaseFailureKind.restoreValidation,
            operationCode: 'restore_backup_missing',
            safeMessage: englishTechnicalMessage,
            retryable: false,
          ),
          'Seçilen yedek dosyası bulunamadı.',
        ),
        (
          const DatabaseFailure(
            kind: DatabaseFailureKind.backupValidation,
            operationCode: 'backup_archive_entry_crc_mismatch',
            safeMessage: englishTechnicalMessage,
            retryable: false,
          ),
          'Bu yedek bozuk veya eksik.',
        ),
        (
          const DatabaseFailure(
            kind: DatabaseFailureKind.storage,
            operationCode: 'backup_staging_space_insufficient',
            safeMessage: englishTechnicalMessage,
            retryable: true,
          ),
          'Bu işlem için yeterli boş alan yok.',
        ),
      ];

      for (final (error, expected) in cases) {
        final actual = localizedBackupFailure(
          tr,
          stage: BackupFailureStage.restore,
          error: error,
        );
        expect(actual, expected);
        expect(actual, isNot(contains(englishTechnicalMessage)));
      }
    },
  );

  test(
    'result-only failures use localized stage and outcome fallbacks',
    () async {
      final tr = await MemoryMapLocalizations.delegate.load(const Locale('tr'));

      expect(
        localizedBackupFailure(
          tr,
          stage: BackupFailureStage.create,
          safeMessage: 'An opaque service failure.',
        ),
        'Yedek oluşturulamadı. Tekrar dene.',
      );
      expect(
        localizedBackupFailure(
          tr,
          stage: BackupFailureStage.create,
          errorCode: 'backup_snapshot_integrity_failed',
        ),
        'Yedek oluşturulamadı. Tekrar dene.',
      );
      expect(
        localizedBackupFailure(
          tr,
          stage: BackupFailureStage.create,
          backupOutcome: BackupOutcome.dataPlaneBusy,
        ),
        'Başka bir yedekleme işlemi sürüyor. Bitince tekrar dene.',
      );
      expect(
        localizedBackupFailure(
          tr,
          stage: BackupFailureStage.restore,
          restoreOutcome: RestoreOutcome.validationFailed,
        ),
        'Bu yedek bozuk veya eksik.',
      );
      expect(
        localizedBackupFailure(
          tr,
          stage: BackupFailureStage.restore,
          safeMessage: 'Unknown English service failure.',
        ),
        'Bu yedek güvenle açılamadı. Başka bir kopyayı deneyin.',
      );
    },
  );
}
