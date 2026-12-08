import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/scene/persistent_map_host.dart';
import 'package:travel_archive/features/place_map/application/place_map_view_state_provider.dart';

void main() {
  test('disposed route registry is bounded and expires old identities', () {
    var now = DateTime.utc(2026, 7, 28, 10);
    final registry = DisposedPlaceMapRouteRegistry(
      maxEntries: 2,
      ttl: const Duration(minutes: 5),
      clock: () => now,
    );

    registry.markDisposed('one');
    registry.markDisposed('two');
    registry.markDisposed('three');
    expect(registry.length, 2);
    expect(registry.contains('one'), isFalse);
    expect(registry.contains('three'), isTrue);

    now = now.add(const Duration(minutes: 6));
    expect(registry.length, 0);
  });

  test('stale map handler owner cannot detach the active city owner', () {
    final host = PersistentMapHost.instance..resetForTest();
    final firstOwner = Object();
    final secondOwner = Object();
    var mapIdleCalls = 0;

    void attach(Object owner) {
      host.attachCityHandlers(
        owner: owner,
        onClick: (_) {},
        onLongClick: (_) {},
        onCameraMove: (_) {},
        onCameraIdle: () {},
        onMapIdle: () => mapIdleCalls += 1,
      );
    }

    attach(firstOwner);
    attach(secondOwner);

    host.detachCityHandlers(firstOwner);
    final transaction = host.beginCityTransaction();
    host.commitCityTransaction(
      transactionId: transaction,
      threeDimensional: true,
    );
    host.dispatchMapIdle();
    expect(mapIdleCalls, 1);

    host.detachCityHandlers(secondOwner);
    host.dispatchMapIdle();
    expect(mapIdleCalls, 1);
    host.resetForTest();
  });

  test('map and Atlas owners use generation and bounded lifecycle contracts', () {
    final host = File(
      'lib/core/map_engine/scene/persistent_map_host.dart',
    ).readAsStringSync();
    final layers = File(
      'lib/core/map_engine/native_annotations/native_annotation_layer_service.dart',
    ).readAsStringSync();
    final atlas = File(
      'lib/features/globe/presentation/globe3d_screen.dart',
    ).readAsStringSync();

    expect(host, contains('ownerGeneration'));
    expect(host, contains('styleGeneration'));
    expect(host, contains('isGenerationCurrent'));
    expect(host, contains('releaseController'));
    expect(layers, contains('ownerGeneration'));
    expect(layers, contains('styleGeneration'));
    expect(atlas, contains('loadGeoJsonFromUrl'));
    expect(atlas, contains('didHaveMemoryPressure'));
    expect(
      atlas,
      isNot(contains("rootBundle.loadString('assets/countries.geo.json')")),
    );
  });
}
