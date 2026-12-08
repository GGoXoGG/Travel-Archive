import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/utils/file_manager.dart';
import 'package:travel_archive/core/widgets/app_dialog.dart';
import 'package:travel_archive/core/widgets/app_modal_sheet.dart';

void main() {
  test('media staging paths preserve the output extension', () {
    expect(
      FileManager.stagingPathFor(
        '/data/user/0/app/files/thumbs/photo-1.jpg',
        nonce: 42,
      ),
      '/data/user/0/app/files/thumbs/photo-1.staging-42.jpg',
    );
    expect(
      FileManager.stagingPathFor('/tmp/photo-2.heic', nonce: 7),
      '/tmp/photo-2.staging-7.heic',
    );
  });

  testWidgets('modal result waits for its reverse route teardown', (
    tester,
  ) async {
    var completed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                await showAppModalBottomSheet<void>(
                  context: context,
                  builder: (sheetContext) => TextButton(
                    key: const ValueKey<String>('close-sheet'),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Close sheet'),
                  ),
                );
                completed = true;
              },
              child: const Text('Open sheet'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('close-sheet')));
    await tester.pump();

    expect(completed, isFalse);
    // Route-owned completion is the accessibility boundary: it must not rely
    // on a fixed duration because Predictive Back and Reduced Motion differ.
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dialog result waits for its reverse route teardown', (
    tester,
  ) async {
    var completed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                await showAppDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    actions: [
                      TextButton(
                        key: const ValueKey<String>('close-dialog'),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: const Text('Close dialog'),
                      ),
                    ],
                  ),
                );
                completed = true;
              },
              child: const Text('Open dialog'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('close-dialog')));
    await tester.pump();

    expect(completed, isFalse);
    // See the modal assertion above: wait for the actual route teardown.
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(tester.takeException(), isNull);
  });
}
