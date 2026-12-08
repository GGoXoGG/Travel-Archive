import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/utils/city_map_navigation.dart';
import 'package:travel_archive/features/poi/presentation/poi_ui.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  test('destination map location carries an encoded selected POI', () {
    final location = CityMapNavigation.location(
      countryId: 'TR',
      destinationId: 'city:ankara center',
      initialPoiId: 'poi:museum/1',
    );
    final uri = Uri.parse(location);

    expect(uri.pathSegments, [
      'country',
      'TR',
      'destination',
      'city:ankara center',
      'map',
    ]);
    expect(uri.queryParameters['poiId'], 'poi:museum/1');
  });

  testWidgets('POI hero exposes a localized map action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
        supportedLocales: MemoryMapLocalizations.supportedLocales,
        home: Scaffold(
          body: PoiHeroCard(
            title: 'Museum',
            typeLabel: 'Museum',
            typeIcon: Icons.museum_outlined,
            typeColor: Colors.blue,
            onShowMap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.byTooltip('Show on map'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.map_outlined));
    expect(tapped, isTrue);
  });
}
