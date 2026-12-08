import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Patch5OperationStore post-commit transition guard', () {
    late AppDatabase database;
    late Patch5OperationStore store;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      store = Patch5OperationStore(database, now: () => 1000);
    });

    tearDown(() => database.close());

    Future<String> stateOf(String id) async {
      final row = await database
          .customSelect(
            'SELECT state FROM patch5_operation_journal WHERE id = ?',
            variables: [Variable.withString(id)],
          )
          .getSingle();
      return row.read<String>('state');
    }

    test('databaseCommitted cannot be downgraded to failed', () async {
      await store.prepare(
        id: 'op',
        kind: 'test',
        idempotencyKey: 'test:op',
        payload: const <String, Object?>{},
      );
      await store.mark('op', Patch5OperationState.databaseCommitted);
      await store.mark(
        'op',
        Patch5OperationState.failed,
        errorCode: 'late_helper_failure',
      );

      expect(await stateOf('op'), 'databaseCommitted');
      expect(
        (await store.loadRecoverable()).map((record) => record.id),
        contains('op'),
      );
    });

    test(
      'committed state rejects rollback and cancellation downgrades',
      () async {
        for (final target in <Patch5OperationState>[
          Patch5OperationState.rolledBack,
          Patch5OperationState.cancelled,
        ]) {
          final id = 'op-${target.name}';
          await store.prepare(
            id: id,
            kind: 'test',
            idempotencyKey: 'test:$id',
            payload: const <String, Object?>{},
          );
          await store.mark(id, Patch5OperationState.committed);
          await store.mark(id, target);
          expect(await stateOf(id), 'committed');
        }
      },
    );

    test('recoveryRequired cannot be hidden by a terminal failure', () async {
      await store.prepare(
        id: 'recovery',
        kind: 'test',
        idempotencyKey: 'test:recovery',
        payload: const <String, Object?>{},
      );
      await store.mark('recovery', Patch5OperationState.recoveryRequired);
      await store.mark('recovery', Patch5OperationState.failed);

      expect(await stateOf('recovery'), 'recoveryRequired');
      expect(
        (await store.loadRecoverable()).map((record) => record.id),
        contains('recovery'),
      );
    });

    test(
      'completed operation remains completed after a late failure',
      () async {
        await store.prepare(
          id: 'done',
          kind: 'test',
          idempotencyKey: 'test:done',
          payload: const <String, Object?>{},
        );
        await store.mark('done', Patch5OperationState.completed);
        await store.mark('done', Patch5OperationState.failed);

        expect(await stateOf('done'), 'completed');
        expect(
          (await store.loadRecoverable()).map((record) => record.id),
          isNot(contains('done')),
        );
      },
    );

    test('pre-commit failures still become terminal failed', () async {
      await store.prepare(
        id: 'precommit',
        kind: 'test',
        idempotencyKey: 'test:precommit',
        payload: const <String, Object?>{},
      );
      await store.mark('precommit', Patch5OperationState.failed);

      expect(await stateOf('precommit'), 'failed');
      expect(
        (await store.loadRecoverable()).map((record) => record.id),
        isNot(contains('precommit')),
      );
    });
  });
}
