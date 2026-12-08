import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../adapter/maplibre_adapter.dart';
import '../poi_visuals/semantic_poi_icon_registry.dart';
import '../camera/map_camera_intent.dart';

/// Identity attached to every asynchronous native command.
///
/// A command may execute only while all three generations are still current.
/// This prevents late Country/style/scene work from mutating a newer scene.
@immutable
class MapRuntimeLease {
  final int ownerGeneration;
  final int styleGeneration;
  final int sceneGeneration;

  const MapRuntimeLease({
    required this.ownerGeneration,
    required this.styleGeneration,
    required this.sceneGeneration,
  });
}

@immutable
class MapRuntimeReadiness {
  final bool controllerReady;
  final bool styleReady;
  final bool requiredGraphReady;
  final bool cameraCommitted;

  /// A Flutter frame completed after the desired graph and camera committed.
  /// This deliberately does not claim that MapLibre Native presented a GPU
  /// frame; maplibre_gl 0.27 exposes no reliable per-frame presentation hook.
  final bool firstAppCommittedFrame;

  const MapRuntimeReadiness({
    required this.controllerReady,
    required this.styleReady,
    required this.requiredGraphReady,
    required this.cameraCommitted,
    required this.firstAppCommittedFrame,
  });

  const MapRuntimeReadiness.detached()
    : controllerReady = false,
      styleReady = false,
      requiredGraphReady = false,
      cameraCommitted = false,
      firstAppCommittedFrame = false;

  bool get firstUsefulFrame => firstAppCommittedFrame;

  bool get sceneReady =>
      controllerReady &&
      styleReady &&
      requiredGraphReady &&
      cameraCommitted &&
      firstAppCommittedFrame;

  MapRuntimeReadiness copyWith({
    bool? controllerReady,
    bool? styleReady,
    bool? requiredGraphReady,
    bool? cameraCommitted,
    bool? firstAppCommittedFrame,
  }) => MapRuntimeReadiness(
    controllerReady: controllerReady ?? this.controllerReady,
    styleReady: styleReady ?? this.styleReady,
    requiredGraphReady: requiredGraphReady ?? this.requiredGraphReady,
    cameraCommitted: cameraCommitted ?? this.cameraCommitted,
    firstAppCommittedFrame:
        firstAppCommittedFrame ?? this.firstAppCommittedFrame,
  );
}

/// Authoritative native-command lane for one MapLibre platform instance.
///
/// The runtime is intentionally per native map instance. Persistent Country /
/// City ownership shares one instance; a separate Nearby platform view must
/// own a separate runtime. Commands are serialized and lease-checked both
/// before and after asynchronous plugin work.
class MapRuntime {
  MapLibreAdapter? _adapter;
  Future<void> _commandTail = Future<void>.value();
  int _ownerGeneration = 0;
  int _styleGeneration = 0;
  int _sceneGeneration = 0;
  MapRuntimeReadiness _readiness = const MapRuntimeReadiness.detached();
  MapCameraSnapshot? _desiredCamera;
  int? _desiredCameraSceneGeneration;

  MapLibreAdapter? get adapter =>
      _adapter?.isAvailable == true ? _adapter : null;
  int get ownerGeneration => _ownerGeneration;
  int get styleGeneration => _styleGeneration;
  int get sceneGeneration => _sceneGeneration;
  MapRuntimeReadiness get readiness => _readiness;
  MapCameraSnapshot? get desiredCamera =>
      _desiredCameraSceneGeneration == _sceneGeneration ? _desiredCamera : null;

  MapRuntimeLease bindController(mgl.MapLibreMapController controller) {
    final current = _adapter?.controller;
    if (current == null || !identical(current, controller)) {
      _adapter = MapLibreAdapter(controller);
      _ownerGeneration++;
      _styleGeneration = 0;
      _sceneGeneration++;
      _desiredCamera = null;
      _desiredCameraSceneGeneration = null;
      _readiness = const MapRuntimeReadiness(
        controllerReady: true,
        styleReady: false,
        requiredGraphReady: false,
        cameraCommitted: false,
        firstAppCommittedFrame: false,
      );
    }
    return lease;
  }

  MapRuntimeLease transferOwner() {
    if (adapter == null) return lease;
    _ownerGeneration++;
    return lease;
  }

  MapRuntimeLease beginScene() {
    _sceneGeneration++;
    _desiredCamera = null;
    _desiredCameraSceneGeneration = null;
    _readiness = MapRuntimeReadiness(
      controllerReady: adapter != null,
      styleReady: _readiness.styleReady,
      requiredGraphReady: false,
      cameraCommitted: false,
      firstAppCommittedFrame: false,
    );
    return lease;
  }

  MapRuntimeLease markStyleReady() {
    if (adapter == null) return lease;
    resetCityPoiIconInstallation(adapter!);
    _styleGeneration++;
    _readiness = const MapRuntimeReadiness(
      controllerReady: true,
      styleReady: true,
      requiredGraphReady: false,
      cameraCommitted: false,
      firstAppCommittedFrame: false,
    );
    return lease;
  }

  MapRuntimeLease get lease => MapRuntimeLease(
    ownerGeneration: _ownerGeneration,
    styleGeneration: _styleGeneration,
    sceneGeneration: _sceneGeneration,
  );

  bool isCurrent(MapRuntimeLease candidate) =>
      adapter != null &&
      candidate.ownerGeneration == _ownerGeneration &&
      candidate.styleGeneration == _styleGeneration &&
      candidate.sceneGeneration == _sceneGeneration;

  /// Lifecycle renderer commands belong to the mounted native owner, not to a
  /// semantic scene or style generation. Country/City/Nearby scene changes
  /// must therefore not invalidate an already-requested pause. Controller
  /// replacement and disposal still invalidate the command through the owner
  /// generation and [MapLibreAdapter.isAvailable].
  bool isCurrentOwner(MapRuntimeLease candidate) =>
      adapter != null && candidate.ownerGeneration == _ownerGeneration;

  /// Pure ownership contract used by lifecycle orchestration and tests.
  /// Scene/style changes deliberately do not affect native-instance identity.
  bool hasCurrentOwnerGeneration(MapRuntimeLease candidate) =>
      candidate.ownerGeneration == _ownerGeneration;

  void markRequiredGraphReady(MapRuntimeLease candidate) {
    if (!isCurrent(candidate)) return;
    _readiness = _readiness.copyWith(requiredGraphReady: true);
  }

  void markCameraCommitted(MapRuntimeLease candidate) {
    if (!isCurrent(candidate)) return;
    _readiness = _readiness.copyWith(cameraCommitted: true);
  }

  void markFirstAppCommittedFrame(MapRuntimeLease candidate) {
    if (!isCurrent(candidate)) return;
    _readiness = _readiness.copyWith(firstAppCommittedFrame: true);
  }

  /// Records the semantic camera target for the current scene. It survives a
  /// style-generation change but is discarded whenever scene ownership moves.
  void rememberDesiredCamera(
    MapRuntimeLease candidate,
    MapCameraSnapshot camera,
  ) {
    if (!isCurrent(candidate)) return;
    _desiredCamera = camera;
    _desiredCameraSceneGeneration = candidate.sceneGeneration;
  }

  /// Replays the current scene's desired camera after style reconstruction.
  /// The replay itself uses the same serialized native lane as every command.
  Future<bool> reconcileDesiredCamera(MapRuntimeLease candidate) async {
    final camera = desiredCamera;
    if (camera == null || !isCurrent(candidate)) return false;
    final applied = await run<bool>(candidate, (adapter) async {
      await adapter.applyCameraSnapshot(camera);
      return true;
    });
    if (applied != true || !isCurrent(candidate)) return false;
    markCameraCommitted(candidate);
    return true;
  }

  Future<T?> run<T>(
    MapRuntimeLease candidate,
    Future<T> Function(MapLibreAdapter adapter) command,
  ) {
    final scheduled = _commandTail.then<T?>((_) async {
      final active = adapter;
      if (active == null || !isCurrent(candidate)) return null;
      final scopedAdapter = active.scoped(() => isCurrent(candidate));
      try {
        final value = await command(scopedAdapter);
        if (!isCurrent(candidate)) return null;
        return value;
      } catch (_) {
        // A scene/style/owner transition may invalidate a multi-step command
        // between awaits. Treat that completion as stale rather than surfacing
        // a lifecycle error from the old native owner. Current-generation
        // failures still propagate to their caller normally.
        if (!isCurrent(candidate)) return null;
        rethrow;
      }
    });
    _commandTail = scheduled.then<void>((_) {}, onError: (_, _) {});
    return scheduled;
  }

  Future<T?> runForOwner<T>(
    MapRuntimeLease candidate,
    Future<T> Function(MapLibreAdapter adapter) command,
  ) {
    final scheduled = _commandTail.then<T?>((_) async {
      final active = adapter;
      if (active == null || !isCurrentOwner(candidate)) return null;
      final scopedAdapter = active.scoped(() => isCurrentOwner(candidate));
      try {
        final value = await command(scopedAdapter);
        if (!isCurrentOwner(candidate)) return null;
        return value;
      } catch (_) {
        if (!isCurrentOwner(candidate)) return null;
        rethrow;
      }
    });
    _commandTail = scheduled.then<void>((_) {}, onError: (_, _) {});
    return scheduled;
  }

  void resetForTest() {
    _adapter = null;
    _commandTail = Future<void>.value();
    _ownerGeneration = 0;
    _styleGeneration = 0;
    _sceneGeneration = 0;
    _desiredCamera = null;
    _desiredCameraSceneGeneration = null;
    _readiness = const MapRuntimeReadiness.detached();
  }

  void detach({mgl.MapLibreMapController? expectedController}) {
    final current = _adapter?.controller;
    if (expectedController != null && !identical(expectedController, current)) {
      return;
    }
    _adapter = null;
    _ownerGeneration++;
    _styleGeneration = 0;
    _sceneGeneration++;
    _desiredCamera = null;
    _desiredCameraSceneGeneration = null;
    _readiness = const MapRuntimeReadiness.detached();
  }
}
