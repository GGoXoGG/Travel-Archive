import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('country-wide POIs are materialized only while searching', () {
    final source = File(
      'lib/features/country/presentation/country_screen.dart',
    ).readAsStringSync();

    expect(source, contains("_searchQuery.trim().isEmpty"));
    expect(
      source,
      contains('ref.watch(poisByCountryProvider(widget.countryId))'),
    );
    expect(source, contains('const AsyncData<List<Poi>>(<Poi>[])'));
  });

  test('country cards share one manual-visit query', () {
    final source = File(
      'lib/features/country/presentation/country_screen.dart',
    ).readAsStringSync();

    expect(
      source,
      contains('manualVisitIdsProvider(Patch5VisitSubject.place)'),
    );
    expect(source, isNot(contains('manualVisitActiveProvider((')));
  });
}
