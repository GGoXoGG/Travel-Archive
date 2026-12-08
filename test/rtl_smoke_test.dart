import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/widgets/motion_widgets.dart';

void main() {
  testWidgets('directional helpers flip safely in RTL', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Material(
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: 16, end: 8),
              child: Row(
                children: [
                  DirectionalChevronIcon(rounded: true),
                  SizedBox(width: 8),
                  DirectionalForwardIcon(ios: true),
                  SizedBox(width: 8),
                  DirectionalForwardIcon(),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('directional helpers stay forward in LTR', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.ltr,
          child: Material(
            child: Row(
              children: [
                DirectionalChevronIcon(rounded: true),
                SizedBox(width: 8),
                DirectionalForwardIcon(ios: true),
                SizedBox(width: 8),
                DirectionalForwardIcon(),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
