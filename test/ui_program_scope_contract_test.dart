import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/navigation/app_destination_registry.dart';

void main() {
  test('the reviewed screenshot matrix retains all 51 supplied screens', () {
    final lines = File(
      'test/fixtures/layout/review_matrix.csv',
    ).readAsLinesSync();
    final screenshotRows = lines
        .where((line) => RegExp(r'^"S\d{2}"').hasMatch(line))
        .toList(growable: false);
    expect(screenshotRows, hasLength(51));
    expect(
      screenshotRows
          .map((line) => RegExp(r'^"(S\d{2})"').firstMatch(line)!.group(1))
          .toSet(),
      hasLength(51),
    );
    for (var index = 1; index <= 51; index++) {
      expect(
        screenshotRows.any(
          (line) => line.startsWith('"S${index.toString().padLeft(2, '0')}"'),
        ),
        isTrue,
        reason: 'Missing supplied screen S${index.toString().padLeft(2, '0')}',
      );
    }
  });

  test('every production router path has one destination definition', () {
    final router = File('lib/app/router.dart').readAsStringSync();
    final routePaths =
        RegExp(
            r"\bpath:\s*'([^']+)'",
          ).allMatches(router).map((match) => match.group(1)!).toSet()
          ..remove('/debug/db');
    final registered = AppDestinationRegistry.definitions
        .map((definition) => definition.pattern)
        .toSet();

    expect(routePaths.difference(registered), isEmpty);
    expect(registered.difference(routePaths), isEmpty);
    expect(registered, hasLength(AppDestinationRegistry.definitions.length));
  });

  test('all production route rows remain explicit in the review matrix', () {
    final lines = File(
      'test/fixtures/layout/review_matrix.csv',
    ).readAsLinesSync();
    final productionRows = lines
        .where((line) => RegExp(r'^"P\d{2}"').hasMatch(line))
        .toList(growable: false);
    expect(productionRows.length, greaterThanOrEqualTo(45));
  });
}
