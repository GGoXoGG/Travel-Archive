import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/scene/map_scene_transition_coordinator.dart';

void main() {
  group('MapSceneTransitionCoordinator', () {
    test('interaction does not wait for MapLibre network/tile idle', () async {
      final coordinator = MapSceneTransitionCoordinator();
      final ticket = coordinator.begin(generation: 7);

      expect(ticket.markContainerMounted(), isTrue);
      expect(ticket.markControllerAttached(), isTrue);
      expect(ticket.markStyleReady(), isTrue);
      // Idle is observational and can arrive early without advancing phase.
      expect(ticket.markMapIdle(promoteFirstStableFrame: false), isTrue);
      expect(coordinator.state.phase, MapSceneReadinessPhase.styleReady);
      expect(ticket.markRequiredSourcesReady(), isTrue);
      expect(ticket.markCameraTargetKnown(), isTrue);
      expect(ticket.markCameraSettled(), isTrue);
      expect(ticket.markAnnotationsCommitted(), isTrue);
      expect(ticket.markFirstVisualFrame(), isTrue);
      expect(ticket.markInteractive(), isTrue);

      await ticket.interactive;
      expect(coordinator.state.phase, MapSceneReadinessPhase.interactive);
    });

    test('map idle may arrive after the City is interactive', () async {
      final coordinator = MapSceneTransitionCoordinator();
      final ticket = coordinator.begin(generation: 8);
      expect(ticket.markContainerMounted(), isTrue);
      expect(ticket.markControllerAttached(), isTrue);
      expect(ticket.markStyleReady(), isTrue);
      expect(ticket.markRequiredSourcesReady(), isTrue);
      expect(ticket.markCameraTargetKnown(), isTrue);
      expect(ticket.markCameraSettled(), isTrue);
      expect(ticket.markAnnotationsCommitted(), isTrue);
      expect(ticket.markFirstVisualFrame(), isTrue);
      expect(ticket.markInteractive(), isTrue);
      expect(ticket.markMapIdle(), isTrue);
      await ticket.mapIdle;
    });

    test('legacy idle consumers can still promote the first stable frame', () {
      final coordinator = MapSceneTransitionCoordinator();
      final ticket = coordinator.begin(generation: 9);
      expect(ticket.markContainerMounted(), isTrue);
      expect(ticket.markControllerAttached(), isTrue);
      expect(ticket.markStyleReady(), isTrue);
      expect(ticket.markRequiredSourcesReady(), isTrue);
      expect(ticket.markCameraTargetKnown(), isTrue);
      expect(ticket.markCameraSettled(), isTrue);
      expect(ticket.markAnnotationsCommitted(), isTrue);
      expect(ticket.markMapIdle(), isTrue);
      expect(coordinator.state.phase, MapSceneReadinessPhase.firstStableFrame);
      expect(ticket.markInteractive(), isTrue);
    });

    test('a stale ticket cannot reveal a newer style generation', () {
      final coordinator = MapSceneTransitionCoordinator();
      final oldTicket = coordinator.begin(generation: 2);
      final currentTicket = coordinator.begin(generation: 3);

      expect(oldTicket.markContainerMounted(), isFalse);
      expect(currentTicket.markContainerMounted(), isTrue);
      expect(coordinator.state.generation, 3);
      expect(coordinator.state.phase, MapSceneReadinessPhase.containerMounted);
    });
  });
}
