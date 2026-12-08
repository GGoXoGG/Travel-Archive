import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';

void main() {
  test(
    'wait-for-turn preserves action timeout and releases its lease',
    () async {
      final coordinator = OperationCoordinator();
      final failure = TimeoutException(
        'Action timed out, not reservation wait',
      );

      await expectLater(
        coordinator.run<bool>(
          key: 'write',
          operationId: 'retryable',
          conflictPolicy: OperationConflictPolicy.waitForTurn,
          action: () async => throw failure,
        ),
        throwsA(same(failure)),
      );
      expect(coordinator.isIdle, isTrue);
      final retry = await coordinator.run<bool>(
        key: 'write',
        operationId: 'retryable',
        conflictPolicy: OperationConflictPolicy.waitForTurn,
        action: () async =>
            const OperationSuccess<bool>(value: true, operationId: 'retryable'),
      );
      expect(retry, isA<OperationSuccess<bool>>());
    },
  );

  test(
    'parent and child resources conflict while independent roots proceed',
    () async {
      final coordinator = OperationCoordinator();
      final gate = Completer<void>();
      final started = Completer<void>();

      final first = coordinator.run<bool>(
        key: 'memory-write',
        operationId: 'first',
        resources: <String>['data-plane/memory:1'],
        action: () async {
          started.complete();
          await gate.future;
          return const OperationSuccess<bool>(
            value: true,
            operationId: 'first',
          );
        },
      );
      await started.future;

      final child = await coordinator.run<bool>(
        key: 'photo-write',
        operationId: 'child',
        resources: <String>['data-plane/memory:1/photo:2'],
        action: () async =>
            const OperationSuccess<bool>(value: true, operationId: 'child'),
      );
      final independent = await coordinator.run<bool>(
        key: 'memory-write',
        operationId: 'independent',
        resources: <String>['data-plane/memory:9'],
        action: () async => const OperationSuccess<bool>(
          value: true,
          operationId: 'independent',
        ),
      );

      expect(child, isA<OperationRejected<bool>>());
      expect(
        (child as OperationRejected<bool>).failure.code,
        OperationFailureCode.resourceBusy,
      );
      expect(independent, isA<OperationSuccess<bool>>());
      gate.complete();
      expect(await first, isA<OperationSuccess<bool>>());
      expect(coordinator.isIdle, isTrue);
    },
  );

  test('dynamic relationship is revalidated before side effects', () async {
    final coordinator = OperationCoordinator();
    var resolves = 0;
    var validations = 0;
    var sideEffects = 0;

    final result = await coordinator.runWithRevalidatedResources<bool>(
      key: 'photo-detach',
      operationId: 'dynamic',
      resolveResources: () async {
        resolves += 1;
        return <OperationResource>[
          OperationResource.memory(resolves == 1 ? 'old' : 'new'),
          OperationResource.photo('photo-1'),
        ];
      },
      validateResources: (_) async {
        validations += 1;
        return validations > 1;
      },
      action: () async {
        sideEffects += 1;
        return const OperationSuccess<bool>(
          value: true,
          operationId: 'dynamic',
        );
      },
    );

    expect(result, isA<OperationSuccess<bool>>());
    expect(resolves, 2);
    expect(validations, 2);
    expect(sideEffects, 1);
  });

  test('nested lease is rejected with a typed failure', () async {
    final coordinator = OperationCoordinator();
    late OperationResult<bool> nested;

    final outer = await coordinator.run<bool>(
      key: 'outer',
      operationId: 'outer',
      action: () async {
        nested = await coordinator.run<bool>(
          key: 'inner',
          operationId: 'inner',
          action: () async =>
              const OperationSuccess<bool>(value: true, operationId: 'inner'),
        );
        return const OperationSuccess<bool>(value: true, operationId: 'outer');
      },
    );

    expect(outer, isA<OperationSuccess<bool>>());
    expect(nested, isA<OperationFailed<bool>>());
    expect(
      (nested as OperationFailed<bool>).failure.code,
      OperationFailureCode.nestedLease,
    );
  });
}
