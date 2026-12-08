import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/critical_operation_overlay.dart';
import 'package:travel_archive/app/providers/critical_operation_provider.dart';

void main() {
  test('critical-operation lease cannot close a newer operation', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(appCriticalOperationProvider.notifier);

    final first = controller.begin(
      kind: AppCriticalOperationKind.backup,
      title: 'Backup',
      detail: 'Preparing',
    );
    first.update(detail: 'Archiving', progress: 0.5);
    expect(container.read(appCriticalOperationProvider)?.detail, 'Archiving');
    expect(container.read(appCriticalOperationProvider)?.progress, 0.5);
    first.close();
    expect(container.read(appCriticalOperationProvider), isNull);

    final second = controller.begin(
      kind: AppCriticalOperationKind.restore,
      title: 'Restore',
      detail: 'Merging',
    );
    first.close();
    expect(
      container.read(appCriticalOperationProvider)?.kind,
      AppCriticalOperationKind.restore,
    );
    second.close();
  });

  testWidgets(
    'critical-operation overlay absorbs app input and exposes cancel',
    (tester) async {
      var underlyingTaps = 0;
      var cancellationRequests = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: AppCriticalOperationOverlay(
            operation: AppCriticalOperation(
              id: 1,
              kind: AppCriticalOperationKind.travelBookExport,
              title: 'Exporting PDF',
              detail: 'Preparing document',
              progress: 0.5,
              onCancel: () => cancellationRequests += 1,
            ),
            child: Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => underlyingTaps += 1,
                  child: const Text('Underlying action'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Underlying action'), warnIfMissed: false);
      expect(underlyingTaps, 0);
      expect(find.text('50%'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(cancellationRequests, 1);
    },
  );
}
