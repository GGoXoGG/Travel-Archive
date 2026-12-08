import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Country Map visit tick belongs only to the selected city', () {
    final source = File(
      'lib/features/country/presentation/country_map_screen.dart',
    ).readAsStringSync();

    expect(source, contains('if (_selectedNode != null &&'));
    expect(source, contains('Future<void> _toggleSelectedNodeVisited() async'));
    expect(source, contains('setManualPlaceVisited('));
    expect(source, isNot(contains('setManualCountryVisited(')));
    expect(source, isNot(contains('manualCountryVisit')));
  });
}
