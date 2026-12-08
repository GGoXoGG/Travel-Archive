import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../services/recovery_marker.dart';

enum Patch5OperationState {
  created,
  prepared,
  executing,
  filesStaged,
  databaseCommitted,
  committed,
  undoPending,
  undoing,
  rolledBack,
  cancelled,
  completed,
  undone,
  recoveryRequired,
  recovered,
  purged,
  failed,
}

extension Patch5OperationStateX on Patch5OperationState {
  bool get isTerminal => switch (this) {
    Patch5OperationState.rolledBack ||
    Patch5OperationState.cancelled ||
    Patch5OperationState.completed ||
    Patch5OperationState.undone ||
    Patch5OperationState.failed ||
    Patch5OperationState.recovered ||
    Patch5OperationState.purged => true,
    _ => false,
  };

  bool get requiresRecovery => switch (this) {
    Patch5OperationState.prepared ||
    Patch5OperationState.executing ||
    Patch5OperationState.filesStaged ||
    Patch5OperationState.databaseCommitted ||
    Patch5OperationState.committed ||
    Patch5OperationState.undoing ||
    Patch5OperationState.recoveryRequired => true,
    _ => false,
  };
}

class Patch5OperationRecord {
  final String id;
  final String kind;
  final Patch5OperationState state;
  final String idempotencyKey;
  final Map<String, Object?> payload;
  final Map<String, Object?>? inverse;

  const Patch5OperationRecord({
    required this.id,
    required this.kind,
    required this.state,
    required this.idempotencyKey,
    required this.payload,
    required this.inverse,
  });
}

/// Persists operations that span SQLite and application files. The journal
/// tables use raw SQL so their schema can evolve independently of generated
/// Drift feature tables while sharing their transactions.
class Patch5OperationStore {
  final AppDatabase _db;
  final int Function() _now;

  Patch5OperationStore(AppDatabase database, {int Function()? now})
    : _db = database,
      _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  Future<void> prepare({
    required String id,
    required String kind,
    required String idempotencyKey,
    required Map<String, Object?> payload,
    Map<String, Object?>? inverse,
  }) async {
    // Durability ordering matters: process death after this write but before
    // the SQLite insert is a safe false positive. The reverse ordering could
    // hide a recoverable journal row from the next clean-start fast path.
    //
    // The marker intentionally stays set after a normally completed operation.
    // The next process start asks SQLite once, proves the journal clean, then
    // clears it. That conservative one-start tax avoids clearing a marker from
    // inside an outer Drift transaction that might still roll back later.
    await OperationRecoveryMarker.markRequired();
    final now = _now();
    await _db.customStatement(
      '''
      INSERT INTO patch5_operation_journal (
        id, kind, state, idempotency_key, payload_json, inverse_json,
        created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        id,
        kind,
        Patch5OperationState.prepared.name,
        idempotencyKey,
        jsonEncode(payload),
        inverse == null ? null : jsonEncode(inverse),
        now,
        now,
      ],
    );
  }

  Future<void> mark(
    String id,
    Patch5OperationState state, {
    String? errorCode,
  }) {
    final now = _now();
    final target = state.name;
    return _db.customStatement(
      '''
      UPDATE patch5_operation_journal
      SET state = CASE
            WHEN state IN ('databaseCommitted', 'committed', 'completed',
                           'undone', 'recoveryRequired', 'recovered', 'purged')
             AND ? IN ('failed', 'rolledBack', 'cancelled')
              THEN state
            ELSE ?
          END,
          error_code = CASE
            WHEN state IN ('databaseCommitted', 'committed', 'completed',
                           'undone', 'recoveryRequired', 'recovered', 'purged')
             AND ? IN ('failed', 'rolledBack', 'cancelled')
              THEN error_code
            ELSE ?
          END,
          updated_at = ?,
          completed_at = CASE
            WHEN state IN ('databaseCommitted', 'committed', 'completed',
                           'undone', 'recoveryRequired', 'recovered', 'purged')
             AND ? IN ('failed', 'rolledBack', 'cancelled')
              THEN completed_at
            WHEN ? IN ('completed', 'undone', 'failed', 'rolledBack',
                       'cancelled', 'recovered', 'purged')
              THEN ?
            ELSE completed_at
          END
      WHERE id = ?
      ''',
      [target, target, target, errorCode, now, target, target, now, id],
    );
  }

  Future<void> updatePayload(String id, Map<String, Object?> payload) {
    return _db.customStatement(
      '''UPDATE patch5_operation_journal
         SET payload_json = ?, updated_at = ? WHERE id = ?''',
      [jsonEncode(payload), _now(), id],
    );
  }

  Future<Patch5OperationRecord?> findActiveByKey(String key) async {
    final row = await _db
        .customSelect(
          '''
      SELECT id, kind, state, idempotency_key, payload_json, inverse_json
      FROM patch5_operation_journal
      WHERE idempotency_key = ?
        AND state IN ('created', 'prepared', 'executing', 'filesStaged',
                      'databaseCommitted', 'committed', 'undoPending',
                      'undoing', 'recoveryRequired')
      LIMIT 1
      ''',
          variables: [Variable.withString(key)],
        )
        .getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  Future<List<Patch5OperationRecord>> loadRecoverable() async {
    final rows = await _db.customSelect('''
      SELECT id, kind, state, idempotency_key, payload_json, inverse_json
      FROM patch5_operation_journal
      WHERE state IN ('created', 'prepared', 'executing', 'filesStaged',
                      'databaseCommitted', 'committed', 'undoing',
                      'recoveryRequired')
      ORDER BY updated_at ASC
      ''').get();
    // A journal row is recovery input, not trusted application state. Decode
    // each row independently so one interrupted/corrupt payload cannot stop
    // recovery of unrelated operations or startup maintenance.
    return rows
        .map((row) {
          try {
            return _fromRow(row);
          } catch (_) {
            return Patch5OperationRecord(
              id: row.read<String>('id'),
              kind: 'malformed_journal_record',
              state: Patch5OperationState.recoveryRequired,
              idempotencyKey: row.read<String>('idempotency_key'),
              payload: const {},
              inverse: null,
            );
          }
        })
        .toList(growable: false);
  }

  Patch5OperationRecord _fromRow(QueryRow row) {
    Map<String, Object?> decode(String key) {
      final value = jsonDecode(row.read<String>(key));
      return (value as Map).cast<String, Object?>();
    }

    final inverseRaw = row.readNullable<String>('inverse_json');
    return Patch5OperationRecord(
      id: row.read<String>('id'),
      kind: row.read<String>('kind'),
      state: Patch5OperationState.values.byName(row.read<String>('state')),
      idempotencyKey: row.read<String>('idempotency_key'),
      payload: decode('payload_json'),
      inverse: inverseRaw == null
          ? null
          : (jsonDecode(inverseRaw) as Map).cast<String, Object?>(),
    );
  }
}
