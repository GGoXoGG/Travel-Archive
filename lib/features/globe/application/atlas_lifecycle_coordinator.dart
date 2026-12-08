import 'package:flutter/foundation.dart';

/// The only authority for the Atlas renderer's lifetime. Network state is
/// deliberately not a phase: the Globe is an APK-local renderer and an
/// online/offline transition must never recreate or resize its PlatformView.
enum AtlasLifecyclePhase {
  dormant,
  mounting,
  rendererReady,
  synchronizing,
  firstStableFrame,
  interactive,
  suspended,
  recovering,
  failed,
}

@immutable
class AtlasViewport {
  final int width;
  final int height;
  final int revision;

  const AtlasViewport({
    required this.width,
    required this.height,
    required this.revision,
  });

  bool matches(int otherWidth, int otherHeight) =>
      width == otherWidth && height == otherHeight;
}

@immutable
class AtlasLifecycleSnapshot {
  final AtlasLifecyclePhase phase;
  final int mountGeneration;
  final AtlasViewport? viewport;
  final bool rendererReady;
  final bool initialSyncComplete;
  final bool firstFrameReported;
  final bool desiredActive;
  final bool automaticRecoveryUsed;

  const AtlasLifecycleSnapshot({
    required this.phase,
    required this.mountGeneration,
    required this.viewport,
    required this.rendererReady,
    required this.initialSyncComplete,
    required this.firstFrameReported,
    required this.desiredActive,
    required this.automaticRecoveryUsed,
  });

  bool get hasStableFrame =>
      initialSyncComplete && firstFrameReported && !isFailed;

  bool get isInteractive => phase == AtlasLifecyclePhase.interactive;

  bool get isFailed => phase == AtlasLifecyclePhase.failed;
}

/// Coordinates renderer callbacks with route, tab and application lifecycle.
///
/// Every callback must carry the current [mountGeneration]; first-frame events
/// additionally carry the current viewport revision. This makes late Android
/// PlatformView callbacks harmless after a remount or a resize.
class AtlasLifecycleCoordinator extends ValueNotifier<AtlasLifecycleSnapshot> {
  AtlasLifecycleCoordinator()
    : super(
        const AtlasLifecycleSnapshot(
          phase: AtlasLifecyclePhase.dormant,
          mountGeneration: 0,
          viewport: null,
          rendererReady: false,
          initialSyncComplete: false,
          firstFrameReported: false,
          desiredActive: false,
          automaticRecoveryUsed: false,
        ),
      );

  int get mountGeneration => value.mountGeneration;

  bool get acceptsRendererCommands => value.rendererReady && !value.isFailed;

  void requestMount({required bool shouldBeActive}) {
    if (value.phase == AtlasLifecyclePhase.mounting ||
        value.phase == AtlasLifecyclePhase.recovering ||
        value.phase == AtlasLifecyclePhase.rendererReady ||
        value.phase == AtlasLifecyclePhase.synchronizing ||
        value.phase == AtlasLifecyclePhase.failed ||
        value.hasStableFrame) {
      setDesiredActivity(shouldBeActive);
      return;
    }
    _startNewMount(shouldBeActive: shouldBeActive, recovering: false);
  }

  void setDesiredActivity(bool shouldBeActive) {
    if (value.desiredActive == shouldBeActive) return;
    _emit(desiredActive: shouldBeActive);
  }

  AtlasViewport? updateViewport({
    required double width,
    required double height,
  }) {
    final roundedWidth = width.round();
    final roundedHeight = height.round();
    if (roundedWidth <= 16 || roundedHeight <= 16) return null;
    final current = value.viewport;
    if (current != null && current.matches(roundedWidth, roundedHeight)) {
      return null;
    }
    final next = AtlasViewport(
      width: roundedWidth,
      height: roundedHeight,
      revision: (current?.revision ?? 0) + 1,
    );
    _emit(viewport: next);
    return next;
  }

  void markRendererReady({required int mountGeneration}) {
    if (!_acceptsMount(mountGeneration) || value.isFailed) return;
    _emit(rendererReady: true);
  }

  void markInitialSyncComplete({required int mountGeneration}) {
    if (!_acceptsMount(mountGeneration) || !value.rendererReady) return;
    _emit(initialSyncComplete: true);
  }

  void markFirstStableFrame({
    required int mountGeneration,
    required int viewportRevision,
  }) {
    if (!_acceptsMount(mountGeneration) ||
        !value.rendererReady ||
        value.viewport?.revision != viewportRevision) {
      return;
    }
    _emit(firstFrameReported: true);
  }

  void fail({required int mountGeneration}) {
    if (!_acceptsMount(mountGeneration)) return;
    _emit(phase: AtlasLifecyclePhase.failed);
  }

  /// Returns false once for each mount lifecycle so a broken resume cannot
  /// loop through unbounded WebView recreations.
  bool recoverOnce({required bool shouldBeActive}) {
    if (value.automaticRecoveryUsed) return false;
    _startNewMount(
      shouldBeActive: shouldBeActive,
      recovering: true,
      automaticRecoveryUsed: true,
    );
    return true;
  }

  void retry({required bool shouldBeActive}) {
    _startNewMount(shouldBeActive: shouldBeActive, recovering: false);
  }

  void releaseForMemoryPressure() {
    if (value.phase == AtlasLifecyclePhase.dormant) return;
    value = AtlasLifecycleSnapshot(
      phase: AtlasLifecyclePhase.dormant,
      mountGeneration: value.mountGeneration + 1,
      viewport: value.viewport,
      rendererReady: false,
      initialSyncComplete: false,
      firstFrameReported: false,
      desiredActive: false,
      automaticRecoveryUsed: false,
    );
  }

  void _startNewMount({
    required bool shouldBeActive,
    required bool recovering,
    bool automaticRecoveryUsed = false,
  }) {
    value = AtlasLifecycleSnapshot(
      phase: recovering
          ? AtlasLifecyclePhase.recovering
          : AtlasLifecyclePhase.mounting,
      mountGeneration: value.mountGeneration + 1,
      viewport: value.viewport,
      rendererReady: false,
      initialSyncComplete: false,
      firstFrameReported: false,
      desiredActive: shouldBeActive,
      automaticRecoveryUsed: automaticRecoveryUsed,
    );
  }

  bool _acceptsMount(int mountGeneration) =>
      mountGeneration == value.mountGeneration;

  void _emit({
    AtlasLifecyclePhase? phase,
    AtlasViewport? viewport,
    bool? rendererReady,
    bool? initialSyncComplete,
    bool? firstFrameReported,
    bool? desiredActive,
  }) {
    final nextRendererReady = rendererReady ?? value.rendererReady;
    final nextInitialSyncComplete =
        initialSyncComplete ?? value.initialSyncComplete;
    final nextFirstFrameReported =
        firstFrameReported ?? value.firstFrameReported;
    final nextDesiredActive = desiredActive ?? value.desiredActive;
    final nextPhase =
        phase ??
        (value.isFailed
            ? AtlasLifecyclePhase.failed
            : _phaseFor(
                rendererReady: nextRendererReady,
                initialSyncComplete: nextInitialSyncComplete,
                firstFrameReported: nextFirstFrameReported,
                desiredActive: nextDesiredActive,
              ));
    value = AtlasLifecycleSnapshot(
      phase: nextPhase,
      mountGeneration: value.mountGeneration,
      viewport: viewport ?? value.viewport,
      rendererReady: nextRendererReady,
      initialSyncComplete: nextInitialSyncComplete,
      firstFrameReported: nextFirstFrameReported,
      desiredActive: nextDesiredActive,
      automaticRecoveryUsed: value.automaticRecoveryUsed,
    );
  }

  AtlasLifecyclePhase _phaseFor({
    required bool rendererReady,
    required bool initialSyncComplete,
    required bool firstFrameReported,
    required bool desiredActive,
  }) {
    if (!rendererReady) return AtlasLifecyclePhase.mounting;
    if (!initialSyncComplete) return AtlasLifecyclePhase.rendererReady;
    if (!firstFrameReported) return AtlasLifecyclePhase.synchronizing;
    if (!desiredActive) return AtlasLifecyclePhase.suspended;
    return AtlasLifecyclePhase.interactive;
  }
}
