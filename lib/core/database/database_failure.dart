enum DatabaseFailureKind {
  mainDatabaseOpen,
  referenceAssetMissing,
  referenceInstall,
  referenceCorrupt,
  referenceIncompatible,
  integrityCheck,
  storage,
  backupValidation,
  restoreValidation,
  replacement,
  query,
  unknown,
}

/// A typed, privacy-safe database error.
///
/// [technicalCause] is retained for debug logging and tests, but user-facing
/// code should render [safeMessage] instead of `toString()` on the cause.
class DatabaseFailure implements Exception {
  final DatabaseFailureKind kind;
  final String operationCode;
  final String safeMessage;
  final bool retryable;
  final Object? technicalCause;
  final StackTrace? technicalStackTrace;

  const DatabaseFailure({
    required this.kind,
    required this.operationCode,
    required this.safeMessage,
    required this.retryable,
    this.technicalCause,
    this.technicalStackTrace,
  });

  DatabaseFailure withCause(Object cause, [StackTrace? stackTrace]) {
    return DatabaseFailure(
      kind: kind,
      operationCode: operationCode,
      safeMessage: safeMessage,
      retryable: retryable,
      technicalCause: cause,
      technicalStackTrace: stackTrace,
    );
  }

  @override
  String toString() =>
      'DatabaseFailure(kind: $kind, operationCode: $operationCode, retryable: $retryable)';
}
