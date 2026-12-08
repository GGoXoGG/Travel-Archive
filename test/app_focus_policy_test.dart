import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/accessibility/app_focus.dart';

void main() {
  testWidgets('modal focus restoration never reopens an editable field', (
    tester,
  ) async {
    final fieldFocus = FocusNode();
    addTearDown(fieldFocus.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TextField(focusNode: fieldFocus)),
      ),
    );
    fieldFocus.requestFocus();
    await tester.pump();
    expect(fieldFocus.hasFocus, isTrue);

    final restorer = AppFocusRestorer.capture(source: fieldFocus);
    fieldFocus.unfocus();
    await tester.pump();
    restorer.restore();
    await tester.pump();
    await tester.pump();

    expect(fieldFocus.hasFocus, isFalse);
  });

  testWidgets('modal focus restoration still supports non-editable controls', (
    tester,
  ) async {
    final buttonFocus = FocusNode();
    addTearDown(buttonFocus.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextButton(
            focusNode: buttonFocus,
            onPressed: () {},
            child: const Text('Action'),
          ),
        ),
      ),
    );
    final restorer = AppFocusRestorer.capture(source: buttonFocus);
    restorer.restore();
    await tester.pump();
    await tester.pump();

    expect(buttonFocus.hasFocus, isTrue);
  });

  test('embedded country browser does not request keyboard focus', () {
    final source = File(
      'lib/features/globe/presentation/atlas_accessible_browser.dart',
    ).readAsStringSync();

    expect(source, isNot(contains('autofocus: widget.embedded')));
    expect(source, contains('autofocus: false'));
  });
}
