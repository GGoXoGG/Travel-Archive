import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import 'performance_diagnostics.dart';

/// Measures every Drift executor boundary without retaining SQL or arguments.
/// The short fingerprint identifies a stable query shape across runs, while
/// table classes and counts remain non-personal dimensions.
class PerformanceQueryInterceptor extends QueryInterceptor {
  final Expando<PerformanceSpan> _transactions = Expando<PerformanceSpan>(
    'performance_transactions',
  );

  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      PerformanceDiagnostics.traceAsync<bool>(
        'database',
        'open',
        () => executor.ensureOpen(user),
        resultFields: (opened) => <String, Object?>{'opened': opened},
      );

  @override
  TransactionExecutor beginTransaction(QueryExecutor parent) {
    final transaction = parent.beginTransaction();
    _transactions[transaction] = PerformanceDiagnostics.begin(
      'database',
      'transaction',
    );
    return transaction;
  }

  @override
  Future<void> commitTransaction(TransactionExecutor inner) async {
    final span = _transactions[inner];
    try {
      await inner.send();
      span?.finish(fields: const <String, Object?>{'outcome': 'commit'});
    } catch (error) {
      span?.finish(error: error);
      rethrow;
    }
  }

  @override
  Future<void> rollbackTransaction(TransactionExecutor inner) async {
    final span = _transactions[inner];
    try {
      await inner.rollback();
      span?.finish(fields: const <String, Object?>{'outcome': 'rollback'});
    } catch (error) {
      span?.finish(error: error);
      rethrow;
    }
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => PerformanceDiagnostics.traceAsync<List<Map<String, Object?>>>(
    'database',
    'select',
    () => executor.runSelect(statement, args),
    fields: _shape(statement, args),
    resultFields: (rows) => <String, Object?>{'rowCount': rows.length},
  );

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _write('insert', executor.runInsert, statement, args);

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _write('update', executor.runUpdate, statement, args);

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _write('delete', executor.runDelete, statement, args);

  Future<int> _write(
    String operation,
    Future<int> Function(String, List<Object?>) invoke,
    String statement,
    List<Object?> args,
  ) => PerformanceDiagnostics.traceAsync<int>(
    'database',
    operation,
    () => invoke(statement, args),
    fields: _shape(statement, args),
    resultFields: (affected) => <String, Object?>{'affectedRows': affected},
  );

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => PerformanceDiagnostics.traceAsync<void>(
    'database',
    'custom',
    () => executor.runCustom(statement, args),
    fields: _shape(statement, args),
  );

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) => PerformanceDiagnostics.traceAsync<void>(
    'database',
    'batch',
    () => executor.runBatched(statements),
    fields: <String, Object?>{
      'statementCount': statements.statements.length,
      'argumentSetCount': statements.arguments.length,
    },
  );

  static Map<String, Object?> _shape(String statement, List<Object?> args) {
    final normalized = statement
        .replaceAll(RegExp(r"'(?:''|[^'])*'"), '?')
        .replaceAll(RegExp(r'\b\d+(?:\.\d+)?\b'), '?')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
    final fingerprint = sha256
        .convert(utf8.encode(normalized))
        .toString()
        .substring(0, 12);
    final tables = <String>{
      for (final match in RegExp(
        r'\b(?:from|join|into|update)\s+([a-zA-Z_][a-zA-Z0-9_]*)',
        caseSensitive: false,
      ).allMatches(statement))
        if (match.group(1) case final table?) table.toLowerCase(),
    }.toList()..sort();
    return <String, Object?>{
      'fingerprint': fingerprint,
      'tableClasses': tables.take(6).join('+'),
      'argumentCount': args.length,
    };
  }
}
