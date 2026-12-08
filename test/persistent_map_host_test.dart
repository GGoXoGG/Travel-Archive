import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/scene/persistent_map_host.dart';

void main() {
  test(
    'style readiness belongs to the currently bound controller identity',
    () {
      final readiness = PersistentStyleReadiness();
      final controllerA = Object();
      final controllerB = Object();

      readiness.bind(controllerA);
      readiness.markLoaded(controllerA);
      expect(readiness.isReadyFor(controllerA), isTrue);

      readiness.release(controllerA);
      readiness.bind(controllerB);
      expect(readiness.isReadyFor(controllerB), isFalse);
      readiness.markLoaded(controllerB);
      expect(readiness.isReadyFor(controllerB), isTrue);
    },
  );

  group('PersistentMapHost', () {
    final host = PersistentMapHost.instance;

    setUp(host.resetForTest);

    test('country → city → city keeps one host lifecycle state', () {
      final initial = host.state;
      final firstTransaction = host.beginCityTransaction();

      expect(host.state.hostId, initial.hostId);
      expect(host.state.mapCreatedCount, initial.mapCreatedCount);
      expect(host.state.styleLoadedCount, initial.styleLoadedCount);
      expect(host.state.transitionInFlight, isTrue);
      expect(host.state.cameraTransactionId, firstTransaction);

      host.commitCityTransaction(
        transactionId: firstTransaction,
        threeDimensional: true,
      );
      final firstCommit = host.state;

      final secondTransaction = host.beginCityTransaction();
      host.commitCityTransaction(
        transactionId: secondTransaction,
        threeDimensional: false,
      );

      expect(host.state.hostId, firstCommit.hostId);
      expect(host.state.mapCreatedCount, firstCommit.mapCreatedCount);
      expect(host.state.styleLoadedCount, firstCommit.styleLoadedCount);
      expect(host.state.styleGeneration, firstCommit.styleGeneration);
      expect(host.state.scene, PersistentMapHostScene.city);
      expect(host.state.cityThreeDimensional, isFalse);
    });

    test('failed city transaction returns the existing host to country', () {
      final transaction = host.beginCityTransaction();
      host.cancelCityTransaction(transaction);

      expect(host.state.scene, PersistentMapHostScene.country);
      expect(host.state.transitionInFlight, isFalse);
      expect(host.state.mapCreatedCount, 0);
      expect(host.state.styleLoadedCount, 0);
    });

    test(
      'new country route invalidates stale city ownership before map creation',
      () {
        final transaction = host.beginCityTransaction();
        host.commitCityTransaction(
          transactionId: transaction,
          threeDimensional: true,
        );
        final cityGeneration = host.state.sceneGeneration;

        host.beginCountryRoute('ru');

        expect(host.state.countryId, 'RU');
        expect(host.state.scene, PersistentMapHostScene.country);
        expect(host.state.transitionInFlight, isFalse);
        expect(host.state.cityThreeDimensional, isFalse);
        expect(host.state.sceneGeneration, greaterThan(cityGeneration));
        expect(host.runtime.desiredCamera, isNull);
      },
    );

    test('city commit completer completes only at scene commit', () async {
      final transaction = host.beginCityTransaction();
      final commit = CitySceneCommit(transactionId: transaction);
      expect(commit.isCompleted, isFalse);

      host.commitCityTransaction(
        transactionId: transaction,
        threeDimensional: true,
      );
      commit.succeed();
      await commit.completed;

      expect(commit.isCompleted, isTrue);
      expect(host.state.transitionInFlight, isFalse);
    });

    test('camera idle is delivered only to the active city scene', () {
      var idleCalls = 0;
      var mapIdleCalls = 0;
      host.attachCityHandlers(
        owner: Object(),
        onClick: (_) {},
        onLongClick: (_) {},
        onCameraMove: (_) {},
        onCameraIdle: () => idleCalls++,
        onMapIdle: () => mapIdleCalls++,
      );

      host.dispatchCameraIdle();
      expect(idleCalls, 0);
      host.dispatchMapIdle();
      expect(mapIdleCalls, 0);

      host.beginCityTransaction();
      host.dispatchCameraIdle();
      expect(idleCalls, 1);
      host.dispatchMapIdle();
      expect(mapIdleCalls, 1);

      host.returnToCountry();
      host.dispatchCameraIdle();
      expect(idleCalls, 1);
      host.dispatchMapIdle();
      expect(mapIdleCalls, 1);
    });
  });
}
