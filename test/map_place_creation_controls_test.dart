import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/widgets/map_place_creation_controls.dart';

void main() {
  testWidgets('shared add-place command has a 48dp target', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: MapAddPlaceActionButton(
              label: 'Add place',
              tooltip: 'Add a place',
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    );

    final action = find.byKey(const ValueKey('map-add-place-action'));
    expect(action, findsOneWidget);
    expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
    await tester.tap(action);
    expect(taps, 1);
  });

  testWidgets('shared pin toolbar exposes cancel and continue', (tester) async {
    var cancelled = false;
    var continued = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: MapPinPlacementToolbar(
              semanticsLabel: 'Place pin',
              cancelLabel: 'Cancel',
              continueLabel: 'Continue',
              onCancel: () => cancelled = true,
              onContinue: () => continued = true,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('map-pin-placement-cancel')));
    await tester.tap(find.byKey(const ValueKey('map-pin-placement-confirm')));
    final confirm = tester.widget<FilledButton>(
      find.byKey(const ValueKey('map-pin-placement-confirm')),
    );
    expect(
      confirm.style?.backgroundColor?.resolve(const <WidgetState>{}),
      AppColorTokens.light.accentWarm,
    );
    expect(
      confirm.style?.foregroundColor?.resolve(const <WidgetState>{}),
      AppContentContrastColors.lightForeground,
    );
    expect(cancelled, isTrue);
    expect(continued, isTrue);
  });

  testWidgets('pin toolbar uses dark foreground in dark theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Center(
            child: MapPinPlacementToolbar(
              semanticsLabel: 'Place pin',
              cancelLabel: 'Cancel',
              continueLabel: 'Continue',
              onCancel: () {},
              onContinue: () {},
            ),
          ),
        ),
      ),
    );

    final confirm = tester.widget<FilledButton>(
      find.byKey(const ValueKey('map-pin-placement-confirm')),
    );
    expect(
      confirm.style?.foregroundColor?.resolve(const <WidgetState>{}),
      AppContentContrastColors.darkForeground,
    );
  });

  test('Nearby and City consume the same creation controls', () {
    final nearby = File(
      'lib/features/nearby/presentation/nearby_screen.dart',
    ).readAsStringSync();
    final nearbyChrome = File(
      'lib/features/nearby/presentation/nearby_ui.dart',
    ).readAsStringSync();
    final city = File(
      'lib/features/travel_place/presentation/map/travel_place_map_city_chrome.dart',
    ).readAsStringSync();

    expect(nearbyChrome, contains('MapAddPlaceActionButton('));
    expect(city, contains('MapAddPlaceActionButton('));
    expect(nearby, contains('MapPinPlacementToolbar('));
    expect(city, contains('MapPinPlacementToolbar('));
    expect(city, contains('right: AppSpacing.md + 64 + AppSpacing.sm'));
    expect(city, contains('AppSpacing.md -\n        AppSpacing.sm'));
    expect(city, isNot(contains('city-map-add-place-lowered')));

    final cityControls = city.substring(city.indexOf('key: controlsKey'));
    expect(
      cityControls.indexOf('MapAddPlaceActionButton('),
      greaterThan(cityControls.indexOf('TravelMapChromeButton(')),
    );
  });
}
