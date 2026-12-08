import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';

void main() {
  testWidgets('paired memory actions share height without vertical overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 330,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: EditorialSecondaryButton(
                        label: 'Hızlı Kaydet',
                        icon: Icons.bolt_rounded,
                        expand: true,
                        onPressed: () {},
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: EditorialPrimaryButton(
                        label: 'Anı Ekle',
                        icon: Icons.add_rounded,
                        expand: true,
                        onPressed: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(EditorialSecondaryButton)).height,
      tester.getSize(find.byType(EditorialPrimaryButton)).height,
    );
  });
}
