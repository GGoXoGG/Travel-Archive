import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('country guide uses aggregate metrics without hydrating country POIs', () {
    final source = File(
      'lib/features/geographic_info/presentation/geographic_information_screen.dart',
    ).readAsStringSync();

    expect(
      source,
      contains(
        "kind == GeoEntityKind.country\n"
        "        ? const AsyncValue<List<Poi>>.data(<Poi>[])\n"
        "        : ref.watch(poisByDestinationProvider(destinationId!))",
      ),
    );
    expect(source, isNot(contains('ref.watch(poisByCountryProvider')));
  });
}
