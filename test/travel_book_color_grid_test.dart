import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_cover_color_picker.dart';

void main() {
  test('both book creation paths use the shared adaptive palette grid', () {
    final studio = File(
      'lib/features/travel_book_v2/presentation/travel_book_studio_wizard.dart',
    ).readAsStringSync();
    final compatibilityWizard = File(
      'lib/features/travel_book_v2/presentation/travel_book_wizard_screen.dart',
    ).readAsStringSync();

    expect(
      'TravelBookColorGrid'.allMatches(studio).length,
      greaterThanOrEqualTo(2),
    );
    expect(
      'TravelBookColorGrid'.allMatches(compatibilityWizard).length,
      greaterThanOrEqualTo(3),
    );
    expect(studio, isNot(contains('class _BookColorDot')));
    expect(studio, isNot(contains('travelBookWizardMinPhotosReady(')));
    expect(studio, contains('travelBookMemoriesSelectedCount(memoryCount)'));
  });

  testWidgets('travel book color palettes keep four equal columns', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 340,
              child: TravelBookColorGrid(
                itemCount: 8,
                itemBuilder: (context, index, size) => SizedBox(
                  key: ValueKey('swatch-$index'),
                  width: size,
                  height: size,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final firstRowY = tester
        .getCenter(find.byKey(const ValueKey('swatch-0')))
        .dy;
    final secondRowY = tester
        .getCenter(find.byKey(const ValueKey('swatch-4')))
        .dy;

    for (var index = 0; index < 4; index++) {
      expect(
        tester.getCenter(find.byKey(ValueKey('swatch-$index'))).dy,
        firstRowY,
      );
      expect(
        tester.getCenter(find.byKey(ValueKey('swatch-${index + 4}'))).dy,
        secondRowY,
      );
    }
    expect(secondRowY, greaterThan(firstRowY));

    final firstRowXs = List.generate(
      4,
      (index) => tester.getCenter(find.byKey(ValueKey('swatch-$index'))).dx,
    );
    final secondRowXs = List.generate(
      4,
      (index) =>
          tester.getCenter(find.byKey(ValueKey('swatch-${index + 4}'))).dx,
    );
    expect(secondRowXs, firstRowXs);
    expect(
      tester.getSize(find.byKey(const ValueKey('swatch-0'))).width,
      greaterThan(56),
    );
  });

  testWidgets('nine color choices use five columns and stay within two rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 312,
              child: TravelBookColorGrid(
                itemCount: 9,
                itemBuilder: (context, index, size) => SizedBox(
                  key: ValueKey('adaptive-swatch-$index'),
                  width: size,
                  height: size,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final rows = <double>{
      for (var index = 0; index < 9; index++)
        tester.getCenter(find.byKey(ValueKey('adaptive-swatch-$index'))).dy,
    };
    expect(rows, hasLength(2));
    final firstRowY = tester
        .getCenter(find.byKey(const ValueKey('adaptive-swatch-0')))
        .dy;
    for (var index = 0; index < 5; index++) {
      expect(
        tester.getCenter(find.byKey(ValueKey('adaptive-swatch-$index'))).dy,
        firstRowY,
      );
    }
  });
}
