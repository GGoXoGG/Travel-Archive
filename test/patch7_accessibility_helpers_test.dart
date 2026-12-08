import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/accessibility/app_semantics.dart';
import 'package:travel_archive/core/widgets/app_dialog.dart';

void main() {
  testWidgets(
    'erişilebilir ikon düğmesi 48dp hedef ve anlamlı etikete sahiptir',
    (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppAccessibleIconButton(
              label: 'Kapat',
              icon: Icons.close,
              onPressed: () {},
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Kapat'), findsOneWidget);
      expect(tester.getSize(find.byType(IconButton)), const Size(48, 48));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semanticsHandle.dispose();
    },
  );

  testWidgets('uygulama iletişim kutusu ilk odağı alır ve kaynak odağa döner', (
    tester,
  ) async {
    final source = FocusNode(debugLabel: 'source');
    final dialogFocus = FocusNode(debugLabel: 'dialog');
    addTearDown(source.dispose);
    addTearDown(dialogFocus.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              focusNode: source,
              onPressed: () async {
                await showAppDialog<void>(
                  context: context,
                  focusSource: source,
                  initialFocus: dialogFocus,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Başlık'),
                    content: TextField(focusNode: dialogFocus),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: const Text('Kapat'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Aç'),
            ),
          ),
        ),
      ),
    );
    source.requestFocus();
    await tester.pump();
    await tester.tap(find.text('Aç'));
    await tester.pump();
    await tester.pump();
    expect(dialogFocus.hasFocus, isTrue);

    await tester.tap(find.text('Kapat'));
    await tester.pumpAndSettle();
    expect(source.hasFocus, isTrue);
  });

  testWidgets(
    'sabit erişilebilir yüzey Flutter metin kontrast kılavuzunu geçer',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ColoredBox(
              color: Colors.white,
              child: Center(
                child: Text(
                  'Erişilebilir metin',
                  style: TextStyle(color: Colors.black),
                ),
              ),
            ),
          ),
        ),
      );

      await expectLater(tester, meetsGuideline(textContrastGuideline));
    },
  );
}
