import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Country entry exposes the real map without a blank handoff cover', () {
    final source = File(
      'lib/features/country/presentation/country_map_screen.dart',
    ).readAsStringSync();

    expect(source, contains('_mapHost.runtime.readiness.cameraCommitted'));
    expect(
      source,
      contains('_mapHost.runtime.markFirstAppCommittedFrame(lease)'),
    );
    expect(source, contains("_logCountryEntryTiming('first-style-frame')"));
    expect(source, contains('animate: _countrySceneReady'));
    expect(source, contains('_countryInteractive && _canPersistCountryCamera'));
    expect(source, contains('targetOutsideCountry'));
    expect(source, isNot(contains('_showAtlasHandoff')));
    expect(source, isNot(contains('_AtlasCountryFallback')));
    expect(source, isNot(contains('_atlasHandoffTimedOut')));
  });

  test('Atlas prewarms real Country data without renderer readback', () {
    final source = File(
      'lib/features/globe/presentation/globe3d_screen.dart',
    ).readAsStringSync();

    expect(source, contains('_prepareCountryEntry(iso2)'));
    expect(source, contains('destinationsByCountryProvider(countryId).future'));
    expect(
      source,
      contains('countryBoundaryViewportProvider(countryId).future'),
    );
    expect(
      source,
      contains('countryVisibleSurfaceProvider(surfaceArgs).future'),
    );
    expect(source, isNot(contains('takeScreenshot')));
    expect(source, isNot(contains('precacheImage')));
  });
}
