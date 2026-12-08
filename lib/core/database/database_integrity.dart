import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'database_failure.dart';

class DatabaseIntegrityReport {
  final bool foreignKeysEnabled;
  final String quickCheckResult;
  final int foreignKeyViolationCount;

  const DatabaseIntegrityReport({
    required this.foreignKeysEnabled,
    required this.quickCheckResult,
    required this.foreignKeyViolationCount,
  });

  bool get quickCheckPassed => quickCheckResult.toLowerCase() == 'ok';

  bool get isHealthy =>
      foreignKeysEnabled && quickCheckPassed && foreignKeyViolationCount == 0;
}

abstract final class DatabaseIntegrityChecker {
  static Future<DatabaseIntegrityReport> checkDrift(
    GeneratedDatabase database,
  ) async {
    try {
      final foreignKeysRow = await database
          .customSelect('PRAGMA foreign_keys')
          .getSingle();
      final quickRows = await database
          .customSelect('PRAGMA quick_check(1)')
          .get();
      final foreignKeyRows = await database
          .customSelect('PRAGMA foreign_key_check')
          .get();

      final foreignKeyValue = foreignKeysRow.data.values.isEmpty
          ? null
          : foreignKeysRow.data.values.first;
      final foreignKeysEnabled =
          foreignKeyValue is num && foreignKeyValue.toInt() == 1;
      final quickCheckResult = quickRows.isEmpty
          ? 'missing-result'
          : quickRows.first.data.values.first.toString();

      return DatabaseIntegrityReport(
        foreignKeysEnabled: foreignKeysEnabled,
        quickCheckResult: quickCheckResult,
        foreignKeyViolationCount: foreignKeyRows.length,
      );
    } catch (error, stackTrace) {
      throw DatabaseFailure(
        kind: DatabaseFailureKind.integrityCheck,
        operationCode: 'main_db_integrity_check_failed',
        safeMessage: 'The local database could not be verified safely.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
    }
  }

  static DatabaseIntegrityReport checkSqlite(sqlite.Database database) {
    try {
      final foreignKeyRows = database.select('PRAGMA foreign_keys');
      final quickRows = database.select('PRAGMA quick_check(1)');
      final violations = database.select('PRAGMA foreign_key_check');

      final foreignKeysEnabled =
          foreignKeyRows.isNotEmpty &&
          (foreignKeyRows.first.values.first as num).toInt() == 1;
      final quickCheckResult = quickRows.isEmpty
          ? 'missing-result'
          : quickRows.first.values.first.toString();

      return DatabaseIntegrityReport(
        foreignKeysEnabled: foreignKeysEnabled,
        quickCheckResult: quickCheckResult,
        foreignKeyViolationCount: violations.length,
      );
    } catch (error, stackTrace) {
      throw DatabaseFailure(
        kind: DatabaseFailureKind.integrityCheck,
        operationCode: 'sqlite_integrity_check_failed',
        safeMessage: 'The database file could not be verified safely.',
        retryable: true,
        technicalCause: error,
        technicalStackTrace: stackTrace,
      );
    }
  }
}
