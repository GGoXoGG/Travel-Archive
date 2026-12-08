import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/home/presentation/premium_backup_lock.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  test('closing mapping is clamped and reaches a seated lock', () {
    final open = evaluateClosingFrame(-1);
    final contact = evaluateClosingFrame(.84);
    final locked = evaluateClosingFrame(2);

    expect(open.verticalLift, greaterThan(18));
    expect(open.rotationRadians, lessThan(0));
    expect(contact.contactOpacity, greaterThan(0));
    expect(locked.verticalLift.abs(), lessThan(1));
    expect(locked.rotationRadians.abs(), lessThan(.001));
    _expectFinite(locked);
  });

  test('opening mapping ends in a lifted, outward shackle', () {
    final closed = evaluateOpeningFrame(0);
    final open = evaluateOpeningFrame(1);
    expect(closed.contactOpacity, greaterThan(.9));
    expect(open.verticalLift, greaterThan(18));
    expect(open.rotationRadians, lessThan(-.1));
    _expectFinite(open);
  });

  test('error mapping settles with no displacement', () {
    expect(evaluateErrorFrame(0).vibrationX, 0);
    expect(evaluateErrorFrame(1).vibrationX, 0);
    expect(evaluateErrorFrame(.35).vibrationX.abs(), greaterThan(0));
  });

  testWidgets(
    'verified restore waits for the unlock animation before closing',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showDialog<String>(
                    context: context,
                    builder: (_) => PremiumBackupLockDialog(
                      confirm: false,
                      verifyRestorePassword: (_) async => true,
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'correct password');
      await tester.tap(find.text('Continue'));
      await tester.pump();

      expect(find.byType(PremiumBackupLockDialog), findsOneWidget);
      expect(
        tester
            .widget<PremiumBackupLockVisual>(
              find.byType(PremiumBackupLockVisual),
            )
            .state,
        BackupLockVisualState.opening,
      );

      await tester.pump(const Duration(milliseconds: 220));
      expect(find.byType(PremiumBackupLockDialog), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(PremiumBackupLockDialog), findsNothing);
    },
  );
}

void _expectFinite(LockMotionFrame frame) {
  for (final value in <double>[
    frame.rotationRadians,
    frame.verticalLift,
    frame.compression,
    frame.contactOpacity,
    frame.socketDepthOpacity,
    frame.gleamProgress,
    frame.emblemProgress,
  ]) {
    expect(value.isFinite, isTrue);
    expect(value.isNaN, isFalse);
    expect(value.abs(), lessThan(double.maxFinite));
  }
  expect(math.pi.isFinite, isTrue);
}
