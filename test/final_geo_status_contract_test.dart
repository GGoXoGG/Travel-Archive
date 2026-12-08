import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/widgets/geo_status_control.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  test('only landscape format can be authored and resolved', () {
    expect(TravelBookFormatId.values, [
      TravelBookFormatId.polarstepsLandscape297x210,
    ]);
    expect(TravelBookFormatId.values.single.pageAspectRatio, 297 / 210);
  });
  for (final width in [390.0, 800.0, 1374.0]) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('geographic segmented status bounds $width scale=$scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 1366);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        String? changed;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: GeoStatusControl(
                  selectedStatus: 'visited',
                  onChanged: (value) => changed = value,
                ),
              ),
            ),
          ),
        );
        final taps = find.descendant(
          of: find.byType(GeoStatusControl),
          matching: find.byType(InkWell),
        );
        expect(taps, findsNWidgets(3));
        for (var i = 0; i < 3; i++) {
          final rect = tester.getRect(taps.at(i));
          expect(rect.width, lessThanOrEqualTo(720));
          expect(
            rect.right,
            lessThanOrEqualTo((width < 720 ? width : 720) + 0.001),
          );
          expect(rect.height, greaterThanOrEqualTo(48));
        }
        await tester.tap(taps.at(1));
        expect(changed, 'wishlist');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
