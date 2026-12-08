import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('long-press discovery is spatially bounded and never source-wide', () {
    final city = File(
      'lib/features/travel_place/presentation/map/travel_place_map_interactions.dart',
    ).readAsStringSync();
    final nearby = File(
      'lib/features/nearby/presentation/nearby_map_widget.dart',
    ).readAsStringSync();
    final basics = File(
      'lib/features/travel_place/presentation/map/travel_place_map_basics.dart',
    ).readAsStringSync();
    final discovery = File(
      'lib/features/travel_place/application/travel_map_poi_discovery.dart',
    ).readAsStringSync();
    final tileDiscovery = File(
      'lib/features/travel_place/application/travel_map_poi_tile_discovery.dart',
    ).readAsStringSync();
    final mapWidget = File(
      'lib/core/widgets/app_map_widget.dart',
    ).readAsStringSync();

    expect(city, contains('discoverTravelMapPoiFeatures('));
    expect(nearby, contains('discoverTravelMapPoiFeatures('));
    expect(discovery, contains('TravelMapPoiTileDiscoveryService.instance'));
    expect(discovery, contains("strategy: 'tile-neighborhood-z14'"));
    expect(tileDiscovery, contains('const int _poiTileZoom = 14'));
    expect(tileDiscovery, contains('travelMapPoiSourceQueryRadiusMeters'));
    expect(tileDiscovery, contains('compute(decodeTravelMapPoiVectorTiles'));
    expect(tileDiscovery, contains("if (name != 'poi'"));
    expect(discovery, contains('queryRenderedFeaturesInRect('));
    expect(basics, contains("<Object>['distance', point]"));
    // The rendered query exists only as a bounded fallback; the old giant
    // source-wide null-filter scan must never return to this hot path.
    expect(
      discovery,
      isNot(contains('openMapTilesPoiSourceLayer,\n      null')),
    );
    expect(discovery, isNot(contains('querySourceFeatures(')));
    expect(discovery, isNot(contains('addCircleLayer(')));
    // Do not pay a permanent frame cost for an invisible POI hit-test layer.
    expect(mapWidget, isNot(contains('memorymap-base-poi-hit-target')));
  });

  test('Country to City interaction is not gated by MapLibre idle', () {
    final runtime = File(
      'lib/features/travel_place/presentation/map/travel_place_map_lifecycle_runtime.dart',
    ).readAsStringSync();
    final camera = File(
      'lib/features/travel_place/presentation/map/travel_place_map_camera_runtime.dart',
    ).readAsStringSync();
    expect(runtime, contains('WidgetsBinding.instance.endOfFrame'));
    expect(runtime, contains('markFirstVisualFrame()'));
    expect(runtime, isNot(contains('firstStableFrame.timeout')));
    expect(camera, contains('promoteFirstStableFrame: false'));
  });

  test(
    'POI state refresh preserves content and state cards have natural height',
    () {
      final source = File(
        'lib/features/poi/presentation/poi_screen.dart',
      ).readAsStringSync();
      expect(source, contains('skipLoadingOnReload: true'));
      expect(source, contains('skipLoadingOnRefresh: true'));
      expect(source, isNot(contains('SliverFillRemaining(')));
      expect(source, contains('SliverToBoxAdapter('));
    },
  );

  test(
    'Globe bridge is lazy, localized generation-bound and payload deduped',
    () {
      final source = File(
        'lib/features/globe/presentation/globe3d_screen.dart',
      ).readAsStringSync();
      final html = File('assets/globe/index.html').readAsStringSync();
      expect(source, contains('_countryDataDeliveryQueue'));
      expect(source, contains('_pendingStatusesPayload'));
      expect(source, contains('_pendingCountryNamesPayload'));
      expect(source, contains('_beginLocalizedCountryDataDeliveryGeneration'));
      expect(source, isNot(contains('_prewarmTimer')));
      expect(html, contains('href="data:,"'));
    },
  );

  test('Nearby metrics distinguish location from local candidate work', () {
    final screen = File(
      'lib/features/nearby/presentation/nearby_screen.dart',
    ).readAsStringSync();
    final provider = File(
      'lib/features/nearby/application/nearby_discovery_provider.dart',
    ).readAsStringSync();
    expect(screen, contains('initial_location durationMs='));
    expect(provider, contains('local_candidates immutableMs='));
    expect(provider, contains('overlay_and_rank durationMs='));
  });
}
