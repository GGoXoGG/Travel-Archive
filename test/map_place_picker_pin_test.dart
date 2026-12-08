import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/core/widgets/map_place_picker_pin.dart';

void main() {
  testWidgets('place picker pin renders the shared Nearby and City marker', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppColorTokens.light]),
        home: const Scaffold(
          body: Center(
            child: MapPlacePickerPin(semanticsLabel: 'Place the pin'),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.add_location_alt_rounded), findsOneWidget);
    expect(find.bySemanticsLabel('Place the pin'), findsOneWidget);
    final icon = tester.widget<Icon>(
      find.byIcon(Icons.add_location_alt_rounded),
    );
    expect(icon.color, AppContentContrastColors.lightForeground);
    final pin = tester.widget<DecoratedBox>(find.byType(DecoratedBox).first);
    expect(
      (pin.decoration as BoxDecoration).color,
      AppColorTokens.light.accentWarm,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          brightness: Brightness.dark,
          extensions: const [AppColorTokens.dark],
        ),
        home: const Scaffold(
          body: Center(
            child: MapPlacePickerPin(semanticsLabel: 'Place the pin'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final darkIcon = tester.widget<Icon>(
      find.byIcon(Icons.add_location_alt_rounded),
    );
    expect(darkIcon.color, AppContentContrastColors.darkForeground);
    final darkPin = tester.widget<DecoratedBox>(
      find.byType(DecoratedBox).first,
    );
    expect(
      (darkPin.decoration as BoxDecoration).color,
      AppColorTokens.dark.accentWarm,
    );
  });
}
