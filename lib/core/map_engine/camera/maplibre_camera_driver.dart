import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../adapter/maplibre_adapter.dart';

import 'map_camera_command_arbiter.dart';
import 'map_camera_intent.dart';

/// Applies planned camera commands to one active MapLibre controller.
///
/// The driver deliberately owns no widget state. Callers remain responsible
/// for translating rendered camera callbacks into domain state and storage.
class MapLibreCameraDriver {
  final MapCameraCommandArbiter arbiter;

  const MapLibreCameraDriver({required this.arbiter});

  Future<MapCameraCommandOutcome> execute({
    required MapLibreAdapter adapter,
    required MapCameraCommandPlan plan,
  }) async {
    final decision = arbiter.submit(plan);
    final token = decision.token;
    if (!decision.accepted || token == null) return decision.outcome;
    if (!adapter.isAvailable) {
      arbiter.cancelForLifecycle();
      return MapCameraCommandOutcome.cancelledByLifecycle;
    }

    final semanticBounds = plan.intent.bounds;
    final screenScrollDelta = plan.intent.screenScrollDelta;
    final update = screenScrollDelta != null
        ? mgl.CameraUpdate.scrollBy(screenScrollDelta.dx, screenScrollDelta.dy)
        : semanticBounds == null
        ? mgl.CameraUpdate.newCameraPosition(
            mgl.CameraPosition(
              target: mgl.LatLng(
                plan.target.center.latitude,
                plan.target.center.longitude,
              ),
              zoom: plan.target.zoom,
              tilt: plan.target.pitch,
              bearing: plan.target.bearing,
            ),
          )
        : mgl.CameraUpdate.newLatLngBounds(
            mgl.LatLngBounds(
              southwest: mgl.LatLng(
                semanticBounds.southwest.latitude,
                semanticBounds.southwest.longitude,
              ),
              northeast: mgl.LatLng(
                semanticBounds.northeast.latitude,
                semanticBounds.northeast.longitude,
              ),
            ),
            left: plan.target.insets.left,
            top: plan.target.insets.top,
            right: plan.target.insets.right,
            bottom: plan.target.insets.bottom,
          );
    try {
      // MapLibre 0.27 exposes per-edge padding atomically on bounds updates.
      // Other camera shapes still require the plugin's separate content-inset
      // operation, but remain serialized under this one arbiter transaction.
      if (semanticBounds == null && screenScrollDelta == null) {
        await _applyInsets(adapter, plan.target.insets);
      }
      if (!plan.changesCamera) {
        return arbiter.complete(token).outcome;
      }

      if (!arbiter.isCurrent(token) || !adapter.isAvailable) {
        return MapCameraCommandOutcome.stale;
      }
      if (plan.animated) {
        // Keep the City descent on the same native primitive as Country
        // return and POI focus. The former `easeCamera` flight was visibly
        // less smooth on Android while City tiles were becoming available.
        // The shared arbiter still owns cancellation and stale rejection, so
        // this stays one continuous camera command.
        await adapter.animateCamera(update, duration: plan.duration);
      } else {
        await adapter.moveCamera(update);
      }
      return arbiter.complete(token).outcome;
    } catch (_) {
      if (!arbiter.isCurrent(token) || !adapter.isAvailable) {
        return MapCameraCommandOutcome.stale;
      }
      try {
        await adapter.moveCamera(update);
        return arbiter.complete(token).outcome;
      } catch (_) {
        arbiter.cancelForLifecycle();
        return MapCameraCommandOutcome.cancelledByLifecycle;
      }
    }
  }

  Future<void> updateInsets({
    required MapLibreAdapter adapter,
    required MapViewportInsets insets,
  }) {
    return _applyInsets(adapter, insets);
  }

  Future<void> _applyInsets(
    MapLibreAdapter adapter,
    MapViewportInsets insets,
  ) async {
    if (!adapter.isAvailable) return;
    final safe = insets.sanitized();
    await adapter.updateContentInsets(
      EdgeInsets.fromLTRB(safe.left, safe.top, safe.right, safe.bottom),
      false,
    );
  }
}
