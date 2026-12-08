import 'package:flutter/foundation.dart';

import '../map_engine/scene/persistent_map_host.dart';
import '../map_engine/scene/map_scene_transition_coordinator.dart';

/// A one-shot scene-transaction contract passed from Country to City.
///
/// This is deliberately *not* a visual handoff: a country → city transition
/// keeps the one mounted platform map and changes its scene in-place. The
/// completer is used only to keep the initiating CTA busy until the city
/// annotations, chrome and one camera command have committed.
@immutable
class CityMapHandoff {
  /// Country that owns the already-mounted persistent map canvas.
  /// Usually this matches the City data country; contextual micro-countries
  /// can keep their surrounding/neighboring Country canvas instead.
  final String? hostCountryId;
  final double latitude;
  final double longitude;
  final double zoom;
  final double pitch;
  final double bearing;

  /// Generation-bound visual readiness of this one Country -> City scene.
  /// Camera movement must not start until the City source has reported ready;
  /// `onMapIdle` then decides when the City chrome may become visible.
  final MapSceneTransitionTicket readinessTicket;
  final CitySceneCommit sceneCommit;

  const CityMapHandoff({
    this.hostCountryId,
    required this.latitude,
    required this.longitude,
    required this.zoom,
    required this.pitch,
    required this.bearing,
    required this.readinessTicket,
    required this.sceneCommit,
  });
}

/// A City request rendered above the still-mounted Country map.
///
/// Android takes platform views offstage when a second Navigator route is
/// pushed, even when the route is transparent. Keeping the request in the
/// Country route preserves the one MapLibre view during the scene handoff.
@immutable
class CityMapOverlayRequest {
  final String countryId;
  final String placeId;
  final CityMapHandoff handoff;

  const CityMapOverlayRequest({
    required this.countryId,
    required this.placeId,
    required this.handoff,
  });

  String get hostCountryId => handoff.hostCountryId ?? countryId;
}

class CityMapOverlayController extends ValueNotifier<CityMapOverlayRequest?> {
  CityMapOverlayController._() : super(null);

  static final CityMapOverlayController instance = CityMapOverlayController._();

  void show(CityMapOverlayRequest request) => value = request;

  void dismiss(CityMapOverlayRequest request) {
    if (identical(value, request)) value = null;
  }

  /// Clears a pending City overlay only when it belongs to the Country route
  /// that is leaving. This prevents a stale handoff from being rebuilt above
  /// the next Country route during Navigator replacement animations.
  void dismissForHost(String countryId) {
    final request = value;
    if (request != null && request.hostCountryId == countryId) value = null;
  }
}
