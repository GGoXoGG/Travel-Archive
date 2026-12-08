import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../../app/design/app_design.dart';
import '../../../../app/providers/location_providers.dart';
import '../../../../app/providers/offline_map_providers.dart';
import '../../../../app/providers/operations_providers.dart';
import '../../../../core/offline_map/offline_map_models.dart';
import '../../../../core/utils/city_surface_v2_debug.dart';
import '../../../../core/widgets/app_map_widget.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/widgets/editorial_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../poi/presentation/poi_screen.dart';
import '../../../place_map/domain/place_map_view_state.dart';
import '../../../place_map/domain/poi_display.dart';
import 'travel_place_map_actions.dart';
import 'travel_place_map_basics.dart';
import 'travel_place_map_camera_runtime.dart';
import 'travel_place_map_city_chrome.dart';
import 'travel_place_map_host.dart';
import 'travel_place_map_interactions.dart';
import 'travel_place_map_lifecycle_runtime.dart';
import 'travel_place_map_native_annotation_plan.dart';
import 'travel_place_map_native_runtime.dart';
import 'travel_place_map_native_tap.dart';
import 'travel_place_map_poi_sheet.dart';
import 'travel_place_map_viewport.dart';
import '../../../../core/map_engine/selection/memory_preview/selected_poi_memory_preview_widget.dart';
import '../../../../core/map_engine/selection/memory_preview/selected_poi_memory_preview_models.dart';

/// Route-preserving map surface and its stateless chrome composition.
extension TravelMapSurfaceRuntime on TravelPlaceMapScreenState {
  void mapScheduleMemoryPreviewGeometry({
    required MediaQueryData media,
    required double sheetHeight,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final overlayObject = mapPreviewOverlayKey.currentContext
          ?.findRenderObject();
      final mapObject = mapPreviewMapRectKey.currentContext?.findRenderObject();
      if (overlayObject is! RenderBox ||
          mapObject is! RenderBox ||
          !overlayObject.hasSize ||
          !mapObject.hasSize) {
        return;
      }
      Rect globalRect(RenderBox box) =>
          box.localToGlobal(Offset.zero) & box.size;
      Rect? overlayLocalRect(GlobalKey key) {
        final object = key.currentContext?.findRenderObject();
        if (object is! RenderBox || !object.hasSize) return null;
        return globalRect(object).shift(-globalRect(overlayObject).topLeft);
      }

      final overlayGlobal = globalRect(overlayObject);
      final overlayViewport = Offset.zero & overlayObject.size;
      final occlusions = <MapOverlayOcclusion>[];
      void addMeasured(MapOverlayOcclusionKind kind, GlobalKey key) {
        final rect = overlayLocalRect(key);
        if (rect != null && !rect.isEmpty) {
          occlusions.add(MapOverlayOcclusion(kind, rect));
        }
      }

      if (media.padding.top > 0) {
        occlusions.add(
          MapOverlayOcclusion(
            MapOverlayOcclusionKind.safeArea,
            Rect.fromLTWH(0, 0, overlayViewport.width, media.padding.top),
          ),
        );
      }
      if (media.padding.bottom > 0) {
        occlusions.add(
          MapOverlayOcclusion(
            MapOverlayOcclusionKind.safeArea,
            Rect.fromLTWH(
              0,
              overlayViewport.bottom - media.padding.bottom,
              overlayViewport.width,
              media.padding.bottom,
            ),
          ),
        );
      }
      addMeasured(MapOverlayOcclusionKind.topChrome, mapPreviewHeaderKey);
      addMeasured(MapOverlayOcclusionKind.mapControl, mapPreviewControlsKey);
      addMeasured(MapOverlayOcclusionKind.selectedPoiPopup, mapPreviewPopupKey);
      final boundedSheetHeight = sheetHeight
          .clamp(0.0, overlayViewport.height)
          .toDouble();
      if (boundedSheetHeight > 0) {
        occlusions.add(
          MapOverlayOcclusion(
            MapOverlayOcclusionKind.bottomSheet,
            Rect.fromLTWH(
              0,
              overlayViewport.bottom - boundedSheetHeight,
              overlayViewport.width,
              boundedSheetHeight,
            ),
          ),
        );
      }
      mapMemoryPreviewController.updateEnvironment(
        coordinateSpace: MapPreviewCoordinateSpace(
          mapRectInGlobal: globalRect(mapObject),
          overlayRectInGlobal: overlayGlobal,
        ),
        occlusionModel: MapOverlayOcclusionModel(
          overlayViewport: overlayViewport,
          occlusions: List<MapOverlayOcclusion>.unmodifiable(occlusions),
        ),
        devicePixelRatio: media.devicePixelRatio,
      );
    });
  }

  /// Both active and preserved city states stay below this same [PopScope].
  /// Keeping the root element stable is essential: a detail-route transition
  /// must not construct a second [DraggableScrollableSheet] before Flutter has
  /// detached [mapSheetController] from the first one.
  Widget mapBuildCityMapPopScope({required Widget child}) {
    return PopScope(
      canPop: !mapUsesPersistentMapHost,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && mapUsesPersistentMapHost) mapLeaveCityScene();
      },
      child: child,
    );
  }

  /// In a country → city handoff the native MapLibre platform view remains
  /// owned by CountryMapScreen.  A full-screen Scaffold above that hybrid
  /// platform view participates in Android hit testing even when transparent,
  /// swallowing pan/pinch/tap gestures before they reach MapLibre.  The
  /// persistent-host variant therefore contributes only its chrome children;
  /// CountryMapScreen already supplies the screen-level Scaffold underneath.
  Widget mapBuildMapScaffold(BuildContext context, {required Widget body}) {
    if (mapUsesPersistentMapHost) return body;
    return Scaffold(
      backgroundColor: AppColorTokens.of(context).appBackground,
      body: body,
    );
  }

  Widget mapBuildPreservedMap(
    BuildContext context,
    AppLocalizations l10n, {
    bool showProgress = false,
  }) {
    final cached = mapLastViewState;
    if (cached == null) {
      return mapBuildPreparingCitySurface(context, l10n);
    }

    return mapBuildMapScaffold(
      context,
      body: mapBuildMapSurface(
        context,
        routeInteractive: false,
        showProgress: showProgress,
        child: mapBuildMapBody(
          context,
          l10n,
          cached,
          isViewLoading: false,
          hasViewError: false,
          routeInteractive: false,
        ),
      ),
    );
  }

  /// Keeps the city scene prepared by the country map visible on the first
  /// frame, while place and POI data load in the background.
  Widget mapBuildPreparingCitySurface(
    BuildContext context,
    AppLocalizations l10n, {
    bool error = false,
    VoidCallback? onRetry,
  }) {
    if (mapUsesPersistentMapHost && !mapHostSceneCommitted) {
      // The ongoing zoom is the transition/loading affordance. Keep the one
      // shared map unobstructed until source + camera readiness commit City.
      return const SizedBox.expand();
    }
    final colors = AppColorTokens.of(context);
    final center =
        mapCurrentCenter ??
        const mgl.LatLng(39.0, 35.0); // Safe geographic fallback, never 0,0.
    return mapBuildMapScaffold(
      context,
      body: Stack(
        children: [
          if (!mapUsesPersistentMapHost)
            Semantics(
              container: true,
              label: l10n.a11yMapView,
              hint: l10n.a11yMapViewHint,
              child: MediaQuery.of(context).accessibleNavigation
                  ? ExcludeSemantics(
                      child: AppMapWidget(
                        key: mapMapWidgetKey,
                        initialCenter: center,
                        initialZoom: mapCurrentZoom,
                        initialPitch:
                            AppMotion.reduceMotionOf(context) ||
                                !mapIsThreeDimensional
                            ? 0
                            : mapCurrentPitch,
                        initialBearing: mapCurrentBearing,
                        minZoom: mapTravelMapMinZoom,
                        maxZoom: mapTravelMapMaxZoom,
                        enable3DBuildings:
                            mapIsThreeDimensional &&
                            !AppMotion.reduceMotionOf(context),
                        basePoiLabelMode: AppMapBasePoiLabelMode.hidden,
                        suppressBaseSettlementLabels: true,
                        mapLanguage: Localizations.localeOf(
                          context,
                        ).languageCode,
                        onMapCreated: mapHandleMapCreated,
                        onGestureStarted: mapHandleMapGestureStarted,
                        onStyleLoaded: mapHandleStyleLoaded,
                        onSetupNote: mapHandleMapSetupNote,
                        theme: TravelPlaceMapScreenState.mapCityMapTheme,
                      ),
                    )
                  : AppMapWidget(
                      key: mapMapWidgetKey,
                      initialCenter: center,
                      initialZoom: mapCurrentZoom,
                      initialPitch:
                          AppMotion.reduceMotionOf(context) ||
                              !mapIsThreeDimensional
                          ? 0
                          : mapCurrentPitch,
                      initialBearing: mapCurrentBearing,
                      minZoom: mapTravelMapMinZoom,
                      maxZoom: mapTravelMapMaxZoom,
                      enable3DBuildings:
                          mapIsThreeDimensional &&
                          !AppMotion.reduceMotionOf(context),
                      basePoiLabelMode: AppMapBasePoiLabelMode.hidden,
                      suppressBaseSettlementLabels: true,
                      mapLanguage: Localizations.localeOf(context).languageCode,
                      onMapCreated: mapHandleMapCreated,
                      onGestureStarted: mapHandleMapGestureStarted,
                      onStyleLoaded: mapHandleStyleLoaded,
                      onSetupNote: mapHandleMapSetupNote,
                      theme: TravelPlaceMapScreenState.mapCityMapTheme,
                    ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Semantics(
                  liveRegion: true,
                  label: error
                      ? l10n.commonSomethingWentWrong
                      : l10n.travelMapLoadingPois,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 330),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceGlassLike,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: colors.outlineSoft),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            SizedBox.square(
                              dimension: 18,
                              child: error
                                  ? Icon(
                                      Icons.cloud_off_rounded,
                                      color: colors.error,
                                    )
                                  : CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: colors.visited,
                                    ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    error
                                        ? l10n.commonSomethingWentWrong
                                        : l10n.travelMapLoadingPois,
                                    style: AppTypography.cardTitle(
                                      colors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    error
                                        ? l10n.commonTryAgainLater
                                        : l10n.destinationLoadingPlacesSubtitle,
                                    style: AppTypography.caption(
                                      colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (error && onRetry != null)
                              EditorialIconButton(
                                icon: Icons.refresh_rounded,
                                tooltip: l10n.commonRetry,
                                onPressed: onRetry,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget mapBuildMapSurface(
    BuildContext context, {
    required Widget child,
    bool routeInteractive = true,
    bool showProgress = false,
  }) {
    final colors = AppColorTokens.of(context);
    return TickerMode(
      enabled: routeInteractive,
      child: IgnorePointer(
        ignoring: !routeInteractive,
        child: Stack(
          children: [
            child,
            if (showProgress)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 112,
                left: 0,
                right: 0,
                child: Center(
                  child: SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: colors.visited,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget mapAccessibleMapSurface(
    BuildContext context,
    AppLocalizations l10n,
    Widget map, {
    String? value,
  }) {
    return Semantics(
      container: true,
      label: l10n.a11yMapView,
      value: value,
      hint: l10n.a11yMapViewHint,
      child: MediaQuery.of(context).accessibleNavigation
          ? ExcludeSemantics(child: map)
          : map,
    );
  }

  Widget mapBuildMapBody(
    BuildContext context,
    AppLocalizations l10n,
    PlaceMapViewState viewState, {
    required bool isViewLoading,
    required bool hasViewError,
    bool routeInteractive = true,
  }) {
    final place = viewState.place;
    if (place == null || viewState.isNotFound) {
      return Center(
        child: Text(
          l10n.travelMapPlaceNotFound,
          style: AppTypography.body(AppColorTokens.of(context).textMuted),
        ),
      );
    }

    if (routeInteractive) {
      mapMapPerformanceMonitor.recordRendererBuild();
      mapMapPerformanceMonitor.recordCitySurfaceMapBodyBuild();
    }
    final collapsedPoiSheetSize =
        travelPlacePoiSheetCollapsedSizeForViewportHeight(
          MediaQuery.sizeOf(context).height,
        );
    final selectedPoiSheetSize = travelPlacePoiSheetPeekSizeForViewportHeight(
      MediaQuery.sizeOf(context).height,
      textScale: MediaQuery.textScalerOf(context).scale(1),
    );
    final media = MediaQuery.of(context);
    final sheetHeight = mapSheetController.isAttached
        ? mapSheetController.size * media.size.height
        : (mapSelectedPoi == null
                  ? collapsedPoiSheetSize
                  : selectedPoiSheetSize) *
              media.size.height;
    mapScheduleMemoryPreviewGeometry(media: media, sheetHeight: sheetHeight);
    final basePoiLabelLocale =
        mapLanguageCode ?? Localizations.localeOf(context).languageCode;
    final localDensityPois = mapLocalDensityPois(viewState);
    if (!mapMapGestureActive && localDensityPois.isNotEmpty) {
      mapStableVisiblePois = localDensityPois;
    }
    final effectiveVisiblePois =
        mapMapGestureActive && mapStableVisiblePois.isNotEmpty
        ? mapStableVisiblePois
        : localDensityPois;
    final filteredPois = viewState.filteredPois;
    final mapCategories = travelMapAvailableCategories(
      viewState.surfacePois.map((poi) => poi.type),
      labelFor: l10n.poiTypeLabel,
    );
    final offline = ref
        .watch(connectivityStatusProvider)
        .maybeWhen(data: (value) => value, orElse: () => false);
    final downloadedDestination = mapCompletedOfflineDestinationFor(
      place.id,
      ref
          .watch(offlineDestinationsProvider)
          .maybeWhen(
            data: (destinations) => destinations,
            orElse: () => const <OfflineDestinationRecord>[],
          ),
    );
    final outsideDownloadedCoverage = travelMapShouldShowOfflineCoveragePrompt(
      isOffline: offline,
      hasCompletedDownload: downloadedDestination != null,
      isInsideDownloadedCoverage:
          downloadedDestination == null ||
          mapIsInsideOfflineCoverage(downloadedDestination),
    );
    if (routeInteractive) {
      mapLogHotThrottled(
        'city-surface-v2-map-body',
        (suppressed) =>
            'map body place=${place.id} densityTier=$mapCurrentZoomTier '
            'visible=${effectiveVisiblePois.length} filtered=${filteredPois.length} '
            'surface=${viewState.surfacePois.length} '
            'loading=$isViewLoading error=$hasViewError'
            '${mapTravelMapSuppressedSuffix(suppressed)}',
        stateKey:
            'place=${place.id}|tier=$mapCurrentZoomTier|loading=$isViewLoading|'
            'error=$hasViewError',
        emit: citySurfaceV2Log,
      );
    }
    if (routeInteractive) {
      // Initial framing is derived from the same immutable, repository-ordered
      // catalog used by Country prefetch. Filters/disclosure must not silently
      // change the semantic City frame for direct or restored entry.
      mapScheduleInitialCameraFit(place, viewState.pois);
    }
    final mapInitialCenter =
        mapCurrentCenter ??
        travelMapLatLngFromCoordinates(lat: place.lat, lon: place.lon);
    // Reference/base input is density/reference state only. Selection is a
    // separate 0/1 channel and must never be injected back into this list,
    // even when the selected POI currently falls outside the density set.
    final nativeAnnotationPois = hasViewError
        ? const <PoiDisplay>[]
        : viewState.surfacePois;
    if (routeInteractive) {
      mapLogHotThrottled(
        'travel-place-city-engine-v2-visible',
        (suppressed) =>
            '[TravelPlaceRenderer] mode=nativeSemanticScene '
            'labels=city-engine-v2 clusters=overview-native temp=true '
            'selected=true${mapTravelMapSuppressedSuffix(suppressed)}',
        stateKey:
            'style=$mapMapStyleGeneration|tier=$mapCurrentZoomTier|'
            'selected=${mapSelectedPoi?.id.trim() ?? '<none>'}',
      );
      mapLogHotThrottled(
        'travel-place-r1-native-poi-source-candidates',
        (suppressed) =>
            'PASS WITH NOTES: Travel Place R1 native POI source candidates '
            'count=${nativeAnnotationPois.length} cap=$travelPlaceNativePoiSourceCap '
            'densityVisible=${effectiveVisiblePois.length} '
            'filtered=${filteredPois.length} surface=${viewState.surfacePois.length}'
            '${mapTravelMapSuppressedSuffix(suppressed)}.',
        stateKey:
            'style=$mapMapStyleGeneration|tier=$mapCurrentZoomTier|'
            'count=${nativeAnnotationPois.length}|cap=$travelPlaceNativePoiSourceCap|'
            'labelEnabled=${mapDisclosureZoom.isFinite && mapDisclosureZoom >= travelPlaceNativePoiLabelsVisibleFromZoom}',
      );
    }

    if (routeInteractive) {
      final nativePlanSignature = mapNativePlanInputSignature(
        nativeAnnotationPois,
        enableLabels: true,
        sourceCap: travelPlaceNativePoiSourceCap,
      );
      if (mapShouldSkipNativePlan(nativePlanSignature)) {
        mapMapPerformanceMonitor.recordNativePlanSkipped();
        mapMapPerformanceMonitor.recordLabelPlanSkipped();
      } else {
        final previousSignature = mapLastNativePlanSignature;
        final previousPlan = mapLastNativePlan;
        final selectedChanged =
            previousSignature != null &&
            (previousSignature.selectedPoiId !=
                    nativePlanSignature.selectedPoiId ||
                previousSignature.memoryPreviewActive !=
                    nativePlanSignature.memoryPreviewActive);
        final selectionOnly =
            selectedChanged &&
            previousPlan != null &&
            previousPlan.channelized &&
            previousSignature.equivalentExceptSelection(nativePlanSignature);
        final nativePlan = selectionOnly
            ? updateTravelMapNativeSelectionChannel(
                currentPlan: previousPlan,
                selectedPoi: mapSelectedPoi,
                selectedMemoryPreviewActive: mapMemoryPreviewActive,
              )
            : buildTravelMapCityEngineV2AnnotationPlan(
                pois: nativeAnnotationPois,
                selectedPoi: mapSelectedPoi,
                zoom: mapDisclosureZoom,
                selectedCategory: mapSelectedCategory,
                limit: travelPlaceNativePoiSourceCap,
                selectedMemoryPreviewActive: mapMemoryPreviewActive,
              );
        if (selectionOnly) {
          // A -> B only rebuilds the 0/1 selected source; reference label and
          // cluster planning is deliberately reused.
          mapMapPerformanceMonitor.recordNativePlanSkipped();
          mapMapPerformanceMonitor.recordLabelPlanSkipped();
        } else {
          mapMapPerformanceMonitor.recordNativePlanComputed();
          mapMapPerformanceMonitor.recordLabelPlanComputed();
        }
        mapLastNativePlanSignature = nativePlanSignature;
        mapLastNativePlan = nativePlan;
        mapLastNativePlanRuntimeGeneration =
            mapNativeAnnotationRuntimeGeneration;
        mapScheduleNativeAnnotations(
          nativePlan,
          forceImmediate: selectedChanged,
        );
      }
    }

    // The country platform view remains visible until the same style has a
    // healthy City annotation payload and the one camera command completes.
    // This avoids exposing City chrome over country data or a blank map.
    if (mapUsesPersistentMapHost && !mapHostSceneCommitted) {
      return const SizedBox.expand();
    }

    final poiSummary = mapPoiCountSummary(
      l10n,
      totalCount: filteredPois.length,
      visibleCount: effectiveVisiblePois.length,
    );
    final mapSurface = mapUsesPersistentMapHost
        ? const SizedBox.expand()
        : mapAccessibleMapSurface(
            context,
            l10n,
            AppMapWidget(
              key: mapMapWidgetKey,
              initialCenter: mapInitialCenter,
              initialZoom: mapCurrentCenter == null
                  ? mapInitialZoomFor(place)
                  : mapCurrentZoom,
              initialPitch: mapIsThreeDimensional
                  ? (mapCurrentCenter == null
                        ? travelPlaceMapCityPitch
                        : mapCurrentPitch)
                  : 0,
              initialBearing: mapCurrentBearing,
              minZoom: mapTravelMapMinZoom,
              maxZoom: mapTravelMapMaxZoom,
              enable3DBuildings: mapIsThreeDimensional,
              // City labels are intentionally user-library-only. Normal POIs
              // remain discoverable as tappable markers without provider text.
              basePoiLabelMode: AppMapBasePoiLabelMode.hidden,
              suppressBaseSettlementLabels: true,
              basePoiLabelLocale: basePoiLabelLocale,
              mapLanguage: basePoiLabelLocale,
              theme: TravelPlaceMapScreenState.mapCityMapTheme,
              onMapCreated: mapHandleMapCreated,
              onGestureStarted: mapHandleMapGestureStarted,
              onStyleLoaded: mapHandleStyleLoaded,
              onSetupNote: mapHandleMapSetupNote,
              onCameraMove: mapHandleCameraMove,
              onCameraIdle: mapHandleCameraIdle,
              onMapIdle: mapHandleMapIdle,
              onMapClickDetailed: (details) =>
                  unawaited(mapHandleMapClick(details)),
              onMapLongClickDetailed: (details) => unawaited(
                mapHandleMapLongClick(
                  place,
                  details.coordinates,
                  screenPoint: details.point,
                ),
              ),
              featureTapsTriggersMapClick: true,
            ),
            value: poiSummary,
          );
    final sheetSettleDuration = AppMotion.durationOf(
      context,
      AppMotion.sheetSettle,
    );
    final poiSheet = TravelMapPoiSheet(
      sheetKey: mapPoiSheetKey,
      controller: mapSheetController,
      searchController: mapSearchCtrl,
      searchFocusNode: mapSearchFocusNode,
      pois: filteredPois,
      totalPoiCount: filteredPois.length,
      visiblePoiCount: effectiveVisiblePois.length,
      hasViewError: hasViewError,
      poiCountSummary: (totalCount, visibleCount) => mapPoiCountSummary(
        l10n,
        totalCount: totalCount,
        visibleCount: visibleCount,
      ),
      onSearchChanged: (value) => mapUpdate(() => mapSearchQuery = value),
      onDrag: mapDragPoiSheetBy,
      onDragEnd: mapSettlePoiSheet,
      onPoiSelected: (poi) {
        unawaited(() async {
          mapSuspendSearchFocus();
          if (mapSheetController.isAttached &&
              mapSheetController.size > selectedPoiSheetSize + 0.005) {
            await mapSheetController.animateTo(
              selectedPoiSheetSize,
              duration: sheetSettleDuration,
              curve: AppMotion.standardExitCurve,
            );
          }
          if (!mounted || !mapShouldApplySelectedPoi(poi.id)) return;
          final selectedUpdateStopwatch = Stopwatch()..start();
          mapUpdate(() => mapSelectedPoi = poi);
          mapSelectMemoryPreviewForPoi(poi, cameraStable: false);
          AppHaptics.selection();
          selectedUpdateStopwatch.stop();
          mapMarkSelectedPoiApplied(poi.id, selectedUpdateStopwatch.elapsed);
          mapUserMovedCamera = true;
          unawaited(mapFocusPoi(poi));
        }());
      },
      onMarkPoiVisited: (poi) {
        unawaited(
          ref
              .read(poiRelationshipOperationServiceProvider)
              .toggleStatus(poiId: poi.id, status: 'visited'),
        );
      },
      selectedPoi: mapSelectedPoi,
      onCloseSelectedPoi: () {
        unawaited(() async {
          if (!mapShouldApplySelectedPoi(null)) return;
          final selectedUpdateStopwatch = Stopwatch()..start();
          mapUpdate(() => mapSelectedPoi = null);
          mapRestoreSearchFocusEligibility();
          mapClearMemoryPreview();
          selectedUpdateStopwatch.stop();
          mapMarkSelectedPoiApplied(null, selectedUpdateStopwatch.elapsed);
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted || !mapSheetController.isAttached) return;
          mapSheetController.jumpTo(collapsedPoiSheetSize);
          if (mounted) mapUpdate(() {});
        }());
      },
      onOpenSelectedPoi: () {
        final selectedPoi = mapSelectedPoi;
        if (selectedPoi == null) return;
        mapSuspendSearchFocus();
        unawaited(
          context
              .push(
                '/poi/${Uri.encodeComponent(selectedPoi.id)}',
                extra: PoiDetailRouteArgs(
                  name: selectedPoi.displayName,
                  type: selectedPoi.type,
                  lat: selectedPoi.lat,
                  lon: selectedPoi.lon,
                  isUserCreated: selectedPoi.isUserCreated,
                  imageUrl: selectedPoi.poi.imageUrl,
                ),
              )
              .whenComplete(() {
                if (!mounted) return;
                // Navigator focus restoration can run after the detail route
                // pops. Keep the hidden search field ineligible while the POI
                // card remains selected, then clear any stale platform IME.
                mapSearchFocusNode.unfocus(
                  disposition: UnfocusDisposition.scope,
                );
                mapSearchFocusNode.canRequestFocus = mapSelectedPoi == null;
              }),
        );
      },
      onAddMemoryForSelectedPoi: () => context.push(
        '/poi/${Uri.encodeComponent(mapSelectedPoi!.id)}/memory/new',
      ),
      onDirectionsForSelectedPoi: () =>
          unawaited(mapOpenPoiDirections(mapSelectedPoi!)),
      onShareSelectedPoi: () => unawaited(mapSharePoi(mapSelectedPoi!)),
    );
    return TravelMapCityChrome(
      mapSurface: mapSurface,
      poiSheet: poiSheet,
      place: place,
      poiSummary: poiSummary,
      poiLoadingLabel: mapPoiLoadingLabel(l10n, filteredPois.length),
      categories: mapCategories,
      selectedCategory: mapSelectedCategory,
      isViewLoading: isViewLoading,
      outsideDownloadedCoverage: outsideDownloadedCoverage,
      offlineCoverageMessage: l10n.offlineMapOutsideCoverage,
      offlineCoverageActionLabel: l10n.offlineMapReturnToCoverage,
      canReturnToOfflineCoverage: downloadedDestination != null,
      isThreeDimensional: mapIsThreeDimensional,
      currentBearing: mapCurrentBearing,
      selectedPoi: mapSelectedPoi,
      memoryPreview: SelectedPoiMemoryPreviewOverlay(
        controller: mapMemoryPreviewController,
        semanticsLabel: (data) =>
            l10n.mapMemoryPreviewSemantics(data.poiName, data.photoCount),
        semanticsHint: l10n.mapMemoryPreviewOpenMemories,
        onTap: () {
          final data = mapMemoryPreviewController.state.data;
          if (data == null) return;
          context.push(
            Uri(
              path: '/gallery/view',
              queryParameters: <String, String>{
                'photoId': data.coverPhotoId,
                'photoIds': data.scopedPhotoIds.join(','),
              },
            ).toString(),
          );
        },
      ),
      overlayPlaneKey: mapPreviewOverlayKey,
      mapRectKey: mapPreviewMapRectKey,
      headerKey: mapPreviewHeaderKey,
      controlsKey: mapPreviewControlsKey,
      popupKey: mapPreviewPopupKey,
      sheetKey: mapPreviewSheetKey,
      isAddingPlace: mapIsAddingPlace,
      onBack: mapLeaveCityScene,
      onBrowseList: () {
        if (widget.openedFromList) {
          mapLeaveCityScene();
          return;
        }
        context.push(
          '/country/${widget.countryId}/destination/${Uri.encodeComponent(widget.placeId)}?from=map',
        );
      },
      onCategoryTap: (category) => mapUpdate(() {
        mapSelectedCategory = mapSelectedCategory == category ? null : category;
      }),
      categoryLabel: mapCategoryLabel,
      onReturnToOfflineCoverage: downloadedDestination == null
          ? () {}
          : () => unawaited(mapReturnToOfflineCoverage(downloadedDestination)),
      onToggleDimension: () => unawaited(mapToggleMapDimension()),
      onResetOrientation: () => unawaited(mapResetCityOrientation()),
      onFocusCurrentLocation: () => unawaited(mapFocusCurrentLocation()),
      onStartAdd: () => mapUpdate(() => mapIsAddingPlace = true),
      onCancelAdd: () => mapUpdate(() => mapIsAddingPlace = false),
      onConfirmAdd: () {
        final point =
            mapCurrentCenter ??
            travelMapLatLngFromCoordinates(lat: place.lat, lon: place.lon);
        mapUpdate(() => mapIsAddingPlace = false);
        unawaited(mapHandlePinnedPlaceConfirmation(place, point));
      },
    );
  }
}
