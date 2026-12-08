import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/runtime/map_runtime_state.dart';

void main() {
  test('style load increments generation and style ready preserves it', () {
    final loading = const MapRuntimeState.initial()
        .transition(MapRuntimePhase.controllerReady)
        .transition(MapRuntimePhase.styleLoading);
    final ready = loading.transition(MapRuntimePhase.styleReady);

    expect(loading.generation, 1);
    expect(ready.generation, 1);
    expect(ready.acceptsStyleCalls, isTrue);
  });

  test('disposed runtime rejects all later transitions', () {
    final disposed = const MapRuntimeState.initial().transition(
      MapRuntimePhase.disposed,
    );
    final attempted = disposed.transition(MapRuntimePhase.styleLoading);

    expect(attempted.phase, MapRuntimePhase.disposed);
    expect(attempted.acceptsControllerCalls, isFalse);
    expect(attempted.acceptsStyleCalls, isFalse);
  });

  test('surface coordinator preserves usable data offline and gates retry', () {
    final coordinator = MapRuntimeCoordinator();
    coordinator.beginInitialization();
    coordinator.controllerReady();
    coordinator.beginStyleLoad();
    coordinator.styleReady();
    coordinator.beginSceneLoad();
    coordinator.sceneReady();
    final offline = coordinator.offline(hasUsableData: true);

    expect(offline.phase, MapRuntimePhase.offlineWithData);
    expect(offline.hasUsableMap, isTrue);
    expect(coordinator.beginRetry(), isTrue);
    expect(coordinator.beginRetry(), isFalse);

    coordinator.offline(hasUsableData: false);
    expect(coordinator.beginRetry(), isTrue);
    expect(coordinator.beginRetry(), isFalse);
    expect(coordinator.state.phase, MapRuntimePhase.retrying);
  });

  test('suspend and resume restore the previous usable surface phase', () {
    final coordinator = MapRuntimeCoordinator();
    coordinator.controllerReady();
    coordinator.beginStyleLoad();
    coordinator.styleReady();
    coordinator.sceneReady();

    coordinator.suspend();
    expect(coordinator.state.phase, MapRuntimePhase.suspended);
    expect(coordinator.resume().phase, MapRuntimePhase.ready);
  });
}
