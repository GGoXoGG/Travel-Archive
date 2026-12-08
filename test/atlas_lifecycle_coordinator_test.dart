import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/globe/application/atlas_lifecycle_coordinator.dart';

void main() {
  group('AtlasLifecycleCoordinator', () {
    test('prewarms once, then resumes the same stable renderer', () {
      final coordinator = AtlasLifecycleCoordinator();

      coordinator.requestMount(shouldBeActive: false);
      final mount = coordinator.mountGeneration;
      final viewport = coordinator.updateViewport(width: 384, height: 832)!;
      coordinator.markRendererReady(mountGeneration: mount);
      coordinator.markInitialSyncComplete(mountGeneration: mount);
      coordinator.markFirstStableFrame(
        mountGeneration: mount,
        viewportRevision: viewport.revision,
      );

      expect(coordinator.value.phase, AtlasLifecyclePhase.suspended);
      coordinator.setDesiredActivity(true);
      expect(coordinator.value.phase, AtlasLifecyclePhase.interactive);
      expect(coordinator.mountGeneration, mount);
    });

    test('ignores stale renderer and viewport callbacks', () {
      final coordinator = AtlasLifecycleCoordinator();
      coordinator.requestMount(shouldBeActive: true);
      final firstMount = coordinator.mountGeneration;
      final firstViewport = coordinator.updateViewport(
        width: 384,
        height: 832,
      )!;
      coordinator.markRendererReady(mountGeneration: firstMount);
      coordinator.retry(shouldBeActive: true);
      final secondMount = coordinator.mountGeneration;
      final secondViewport = coordinator.updateViewport(
        width: 384,
        height: 483,
      )!;
      coordinator.markRendererReady(mountGeneration: secondMount);
      coordinator.markInitialSyncComplete(mountGeneration: secondMount);

      coordinator.markFirstStableFrame(
        mountGeneration: firstMount,
        viewportRevision: firstViewport.revision,
      );
      coordinator.markFirstStableFrame(
        mountGeneration: secondMount,
        viewportRevision: firstViewport.revision,
      );

      expect(coordinator.value.firstFrameReported, isFalse);
      coordinator.markFirstStableFrame(
        mountGeneration: secondMount,
        viewportRevision: secondViewport.revision,
      );
      expect(coordinator.value.phase, AtlasLifecyclePhase.interactive);
    });

    test(
      'allows one automatic recovery and leaves subsequent failure visible',
      () {
        final coordinator = AtlasLifecycleCoordinator();
        coordinator.requestMount(shouldBeActive: true);

        expect(coordinator.recoverOnce(shouldBeActive: true), isTrue);
        final recoveryMount = coordinator.mountGeneration;
        expect(coordinator.recoverOnce(shouldBeActive: true), isFalse);

        coordinator.fail(mountGeneration: recoveryMount);
        coordinator.setDesiredActivity(false);
        expect(coordinator.value.phase, AtlasLifecyclePhase.failed);
      },
    );

    test('keeps a stable viewport until Flutter reports a real resize', () {
      final coordinator = AtlasLifecycleCoordinator();
      final initial = coordinator.updateViewport(width: 384.4, height: 832.2)!;

      expect(coordinator.updateViewport(width: 384.49, height: 832.49), isNull);
      final resized = coordinator.updateViewport(width: 384, height: 483)!;

      expect(initial.revision, 1);
      expect(resized.revision, 2);
    });
  });
}
