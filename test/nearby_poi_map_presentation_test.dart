import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_poi_map_presentation.dart';

void main() {
  test('keeps every POI in the stable base input across selection', () {
    const all = <String>['museum', 'park', 'monument'];

    expect(
      NearbyPoiMapPresentation.visibleItems(items: all, selected: null),
      all,
    );
    expect(
      NearbyPoiMapPresentation.visibleItems(items: all, selected: 'park'),
      all,
    );
  });

  test(
    'Nearby keeps native clustering and semantic cluster camera routing',
    () {
      final source = File(
        'lib/features/nearby/presentation/nearby_map_widget.dart',
      ).readAsStringSync();

      expect(source, isNot(contains('clusteringEnabled: false')));
      expect(source, contains('getClusterExpansionZoom('));
      expect(source, contains('MapCameraIntentKind.focusCluster'));
    },
  );
}
