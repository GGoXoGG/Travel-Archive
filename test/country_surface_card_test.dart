import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/country/presentation/country_ui.dart';

void main() {
  testWidgets('long city and province labels never overflow a country card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: CountrySurfaceCard(
            icon: Icons.location_city_rounded,
            title: 'Afyonkarahisar',
            subtitle: 'Afyonkarahisar Province',
            statusColor: Colors.grey,
            onTap: () {},
            onStatusTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Afyonkarahisar'), findsOneWidget);
    expect(find.text('Afyonkarahisar Province'), findsOneWidget);
  });
}
