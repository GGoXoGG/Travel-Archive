import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/map_engine/native_annotations/native_annotation_layer_service.dart';
import '../../../../core/offline_map/offline_map_models.dart';
import '../../../../core/services/osm_identity_resolver.dart';
import '../../../../core/map_engine/camera/map_camera_intent.dart';
import '../../../../core/map_engine/scene/map_scene.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_modal_sheet.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../place_map/application/place_map_actions_controller.dart';
import '../../../place_map/domain/place_map_view_state.dart';
import '../../../place_map/domain/poi_display.dart';
import 'travel_place_map_add_poi_flow.dart';
import 'travel_place_map_actions.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_camera_runtime.dart';
import 'travel_place_map_host.dart';
import 'travel_place_map_lifecycle_runtime.dart';
import 'travel_place_map_native_runtime.dart';
import '../../application/travel_map_poi_discovery.dart';
import 'travel_place_map_native_tap.dart';
import 'travel_place_map_tap_runtime.dart';

/// Long-press, add-POI, online-preview, and offline-coverage interactions.
extension TravelMapInteractionRuntime on TravelPlaceMapScreenState {
  String mapCategoryLabel(BuildContext context, String? type) {
    if (type == null) return context.l10n.travelPlaceFilterAll;
    if (type == 'park') return context.l10n.poiTypeLabel('natural_site');
    return context.l10n.poiTypeLabel(type);
  }

  Future<void> mapHandleMapLongClick(
    TravelDestination place,
    mgl.LatLng coordinates, {
    math.Point<double>? screenPoint,
  }) async {
    if (!mounted) return;
    final suggestions = await mapMapPoiSuggestionsAtLongPress(
      coordinates,
      screenPoint: screenPoint,
    );
    if (!mounted) return;
    if (suggestions.isEmpty) {
      await mapShowAddPoiSheet(place, coordinates);
      return;
    }
    // Suggestions are a short choice list, so keep this first decision in a
    // dialog. The shared dialog boundary does not return until its reverse
    // transition is fully gone, so the subsequent editor sheet cannot race
    // the map's persistent draggable surface.
    final choice = await showAppDialog<TravelMapPoiSuggestionChoice>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColorTokens.of(context).surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: TravelMapPoiSuggestionSheet(suggestions: suggestions),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    final suggestion = choice.suggestion;
    await mapShowAddPoiSheet(
      place,
      suggestion == null
          ? coordinates
          : travelMapLatLngFromCoordinates(
              lat: suggestion.latitude,
              lon: suggestion.longitude,
            ),
      tileOsmIdentity: suggestion?.osmIdentity,
      initialName: suggestion?.title,
      initialType: suggestion?.type,
    );
  }

  /// The pin-mode confirmation does not originate from a native long-click,
  /// so it has no callback pixel. Project its centre through the live map
  /// before sharing the exact same suggestion flow. This lets rendered tile
  /// POIs participate in the choice instead of always falling through to the
  /// manual form.
  Future<void> mapHandlePinnedPlaceConfirmation(
    TravelDestination place,
    mgl.LatLng coordinates,
  ) async {
    final screenPoint = await mapProjectedNativeTapPointForLatLng(coordinates);
    if (!mounted) return;
    await mapHandleMapLongClick(place, coordinates, screenPoint: screenPoint);
  }

  Future<List<TravelMapPoiSuggestion>> mapMapPoiSuggestionsAtLongPress(
    mgl.LatLng coordinates, {
    math.Point<double>? screenPoint,
  }) async {
    final controller = mapMapController;
    if (controller == null || !mapIsMapControllerActive(controller)) {
      return const <TravelMapPoiSuggestion>[];
    }
    final languageCode = Localizations.localeOf(context).languageCode;
    final queryGeneration = ++mapPoiSuggestionQueryGeneration;
    final sw = Stopwatch()..start();
    try {
      mapMapPerformanceMonitor.recordQueryRenderedFeaturesTap();

      final sourceStopwatch = Stopwatch()..start();
      final discovery = await discoverTravelMapPoiFeatures(
        runtime: mapNativeRuntime,
        coordinates: coordinates,
        queryGeneration: queryGeneration,
        isCurrent: (generation) =>
            mounted &&
            mapIsMapControllerActive(controller) &&
            generation == mapPoiSuggestionQueryGeneration,
      );
      final sourceMs = sourceStopwatch.elapsedMilliseconds;
      if (!mapIsMapControllerActive(controller) ||
          queryGeneration != mapPoiSuggestionQueryGeneration) {
        return const <TravelMapPoiSuggestion>[];
      }

      final rankingStopwatch = Stopwatch()..start();
      final ranked = travelMapPoiSuggestionsFromFeatures(
        discovery.features,
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
        languageCode: languageCode,
        limit: 24,
      );
      final existingPois = (mapLastCanonicalViewState?.pois ?? const [])
          .map(
            (poi) => TravelMapExistingPoi(
              names: <String>{
                poi.canonicalName,
                poi.displayName,
                poi.poi.name,
              }.toList(growable: false),
              latitude: poi.lat,
              longitude: poi.lon,
            ),
          )
          .toList(growable: false);
      final eligible = travelMapExcludeExistingPoiSuggestions(
        ranked,
        existingPois,
        limit: 24,
      );
      final rankingMs = rankingStopwatch.elapsedMilliseconds;
      mapLogTravelPlaceMap(
        'City POI suggestion query strategy=${discovery.strategy} '
        'nativeCandidates=${discovery.features.length} ranked=${ranked.length} '
        'dbExistingExcluded=${ranked.length - eligible.length} '
        'suggestions=${eligible.take(3).length} '
        'nativeMs=$sourceMs rankingMs=$rankingMs totalMs=${sw.elapsedMilliseconds}.',
      );
      return List<TravelMapPoiSuggestion>.unmodifiable(eligible.take(3));
    } catch (error) {
      if (!nativeAnnotationIsMapLifecycleError(error)) {
        mapEmitPassWithNotes(
          'city-poi-suggestions',
          'PASS WITH NOTES: City POI suggestion query failed: $error',
        );
      }
      return const <TravelMapPoiSuggestion>[];
    }
  }

  Future<void> mapShowAddPoiSheet(
    TravelDestination place,
    mgl.LatLng initialPoint, {
    OsmIdentity? tileOsmIdentity,
    String? initialName,
    String? initialType,
  }) async {
    if (mapIsAddPoiSheetOpen) return;
    // This is an interaction guard only. Do not rebuild the map to remove its
    // persistent DraggableScrollableSheet while a modal route is mounting or
    // unmounting; tearing that inherited subtree down during a route
    // transition is what produced the framework descendant/dependent asserts.
    mapIsAddPoiSheetOpen = true;
    TravelMapAddPoiResult? result;
    try {
      result = await showAppModalBottomSheet<TravelMapAddPoiResult>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColorTokens.of(context).surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (sheetContext) {
          return TravelMapAddPoiSheet(
            place: place,
            initialPoint: initialPoint,
            tileOsmIdentity: tileOsmIdentity,
            initialName: initialName,
            initialType: initialType,
          );
        },
      );
    } finally {
      mapIsAddPoiSheetOpen = false;
    }

    if (!mounted || result == null) return;
    if (result.action == PlaceMapPoiCreateAction.addMemory) {
      context.push('/poi/${Uri.encodeComponent(result.poiId)}/memory/new');
      return;
    }
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.saved,
      title: context.l10n.addPoiAdded,
    );
  }

  OfflineDestinationRecord? mapCompletedOfflineDestinationFor(
    String destinationId,
    Iterable<OfflineDestinationRecord> cities,
  ) {
    for (final city in cities) {
      if (city.destinationId == destinationId &&
          city.state == OfflineDestinationState.completed) {
        return city;
      }
    }
    return null;
  }

  bool mapIsInsideOfflineCoverage(OfflineDestinationRecord city) {
    final center = mapCurrentCenter;
    if (center == null) return true;
    final bounds = city.bounds;
    return center.latitude >= bounds.south &&
        center.latitude <= bounds.north &&
        center.longitude >= bounds.west &&
        center.longitude <= bounds.east;
  }

  Future<void> mapReturnToOfflineCoverage(OfflineDestinationRecord city) async {
    await mapExecuteCameraIntentFailSoft(
      MapCameraIntent(
        kind: MapCameraIntentKind.fitCity,
        scene: MapSceneKind.city,
        origin: MapCameraOrigin.programmaticNavigation,
        bounds: MapGeoBounds(
          southwest: MapGeoPoint(city.bounds.south, city.bounds.west),
          northeast: MapGeoPoint(city.bounds.north, city.bounds.east),
        ),
        pitch: mapIsThreeDimensional ? travelPlaceMapCityPitch : 0,
        insets: const MapViewportInsets(
          left: 46,
          top: 132,
          right: 46,
          bottom: 168,
        ),
      ),
      noteKey: 'offline-coverage-return:${city.destinationId}',
      noteContext: 'offline city coverage return',
    );
  }

  void mapShowDuplicatePoiMessage() {
    if (!mounted) return;
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.saved,
      title: context.l10n.travelMapPoiAlreadySaved,
    );
  }

  void mapScheduleRestoredSelection(PlaceMapViewState viewState) {
    final restoredId = mapRestoredSelectedPoiId;
    if (restoredId == null || mapSelectedPoi != null) return;
    final selectionEpoch = mapSelectionEpoch;
    final selectionCountryId = widget.countryId;
    final selectionPlaceId = widget.placeId;
    PoiDisplay? match;
    for (final poi in viewState.pois) {
      if (poi.id == restoredId) {
        match = poi;
        break;
      }
    }
    final restoredPoi = match;
    if (restoredPoi == null) return;
    mapRestoredSelectedPoiId = null;
    final shouldFocus = mapFocusRestoredPoiOnSelection;
    mapFocusRestoredPoiOnSelection = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mapIsSelectionRequestCurrent(
            epoch: selectionEpoch,
            countryId: selectionCountryId,
            placeId: selectionPlaceId,
          ) ||
          mapSelectedPoi != null) {
        return;
      }
      mapSuspendSearchFocus();
      mapUpdate(() => mapSelectedPoi = restoredPoi);
      mapSelectMemoryPreviewForPoi(restoredPoi, cameraStable: !shouldFocus);
      if (shouldFocus) {
        unawaited(mapFocusDeepLinkedPoiWhenReady(restoredPoi));
      }
    });
  }

  Future<void> mapFocusDeepLinkedPoiWhenReady(PoiDisplay poi) async {
    // Provider data can resolve before the native style/controller. Wait for
    // that explicit readiness instead of spending the one-shot focus on a
    // controller-null frame and leaving the user at the City overview.
    for (var attempt = 0; attempt < 40; attempt++) {
      if (!mounted || mapSelectedPoi?.id != poi.id) return;
      final controller = mapMapController;
      if (mapStyleReady &&
          controller != null &&
          mapIsMapControllerActive(controller)) {
        await mapFocusPoi(
          poi,
          preferredZoom: travelPlaceMapPoiDeepLinkFocusZoom,
        );
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    mapEmitPassWithNotes(
      'poi-deep-link-focus:${poi.id}',
      'PASS WITH NOTES: POI deep-link focus timed out waiting for the City map.',
    );
  }
}
