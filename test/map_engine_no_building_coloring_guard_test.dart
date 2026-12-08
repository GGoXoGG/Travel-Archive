import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('production lib has no building coloring runtime strings', () {
    final libFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList(growable: false);

    final forbidden = <String>[
      'SemanticBuilding',
      'semantic_building',
      'semantic_building_matches',
      'memorymap-building',
      'memorymap-poi-building-source',
      'owned-footprint',
      'updateSemanticPoiBuildingVectorFilters',
      '_schedulePoiBuildingColors',
      'SEMANTIC_BUILDING_VISUAL_PROBE',
      'SEMANTIC_BUILDING_RENDERED_FEATURE_PROBE',
      'MapFeatureHighlightService',
    ];

    final violations = <String>[];
    for (final file in libFiles) {
      final source = file.readAsStringSync();
      for (final token in forbidden) {
        if (source.contains(token)) violations.add('${file.path}:$token');
      }
    }

    expect(violations, isEmpty);
  });

  test(
    'TravelPlace remains a semantic native scene without Flutter marker overlay',
    () {
      final source = Directory('lib/features/travel_place/presentation/map')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .map((file) => file.readAsStringSync())
          .join('\n');

      expect(
        source,
        contains('TravelPlaceMapRendererMode.nativeSemanticScene'),
      );
      expect(source, contains('buildTravelMapCityEngineV2AnnotationPlan'));
      expect(source, isNot(contains('MapMarkerOverlay')));
    },
  );
}
