import '../../../app/design/app_display_regions.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/location_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/shell_bottom_chrome_metrics.dart';
import '../../../core/map_engine/scene/map_scene_restoration.dart';
import '../../../core/map_engine/camera/map_camera_intent.dart';
import '../../../core/performance/performance_diagnostics.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/map_place_creation_controls.dart';
import '../../../core/services/app_haptics.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/location_subscription_owner.dart';
import '../../../core/services/app_settings_service.dart';
import '../../../l10n/app_localizations.dart';
import '../application/nearby_discovery_provider.dart';
import '../application/nearby_radius_policy.dart';
import 'nearby_radius_selector.dart';
import '../../place_map/application/place_map_actions_controller.dart';
import '../../travel_place/presentation/map/travel_place_map_add_poi_flow.dart';
import '../../travel_place/presentation/map/travel_place_map_basics.dart';
import 'nearby_map_widget.dart';
import 'nearby_list_sheet.dart';
import 'nearby_pane_geometry.dart';
import 'nearby_ui.dart';

// Intentional breathing room between the persistent navigation bar and the
// Nearby result dock. It is independent of a particular device's height.
const _nearbyResultsToNavigationGap = 24.0;
const _nearbyBootstrapPositionMaxAge = Duration(hours: 2);

@visibleForTesting
bool nearbyPositionCanBootstrap(Position position, {DateTime? now}) {
  if (!position.latitude.isFinite ||
      !position.longitude.isFinite ||
      position.latitude < -90 ||
      position.latitude > 90 ||
      position.longitude < -180 ||
      position.longitude > 180 ||
      !position.accuracy.isFinite ||
      position.accuracy < 0 ||
      position.accuracy > 5000) {
    return false;
  }
  final age = (now ?? DateTime.now()).difference(position.timestamp);
  return age >= const Duration(minutes: -5) &&
      age <= _nearbyBootstrapPositionMaxAge;
}

void _logNearbyPerf(String message) {
  if (kDebugMode || kProfileMode) {
    debugPrint('[NearbyPerf] $message');
  }
}

/// Nearby screen — shows an adaptive MapLibre 2D/3D map with nearby POIs.
///
/// Lifecycle: RouteAware + WidgetsBindingObserver
///   - Pauses location on app background / route hidden
///   - Resumes on foreground / route shown
///   - Stops completely on dispose
class NearbyScreen extends ConsumerStatefulWidget {
  const NearbyScreen({super.key});

  @override
  ConsumerState<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends ConsumerState<NearbyScreen>
    with WidgetsBindingObserver {
  Position? _currentPosition;
  StreamSubscription<Position>? _positionSub;
  LocationSubscriptionHandle? _locationHandle;
  ProviderSubscription<String>? _tabSubscription;
  Timer? _initialFixTimeout;
  bool _followUser = true;
  bool _headingMode = false;
  bool _loading = true;
  bool _refreshingLocation = false;
  String? _error;
  LocationServiceErrorKind _locationErrorKind = LocationServiceErrorKind.none;
  int _refreshTick = 0;
  double _selectedRadiusMeters = NearbyRadiusPolicy.defaultDenseRadiusMeters;
  bool _isAppVisible = true;
  bool _isNearbyTabActive = false;
  String? _selectedPoiXid;
  MapSheetDetent _sheetDetent = MapSheetDetent.collapsed;
  bool _mapInteractive = false;
  bool? _effectiveMapTwoDimensional;
  bool _isAddingPoi = false;
  bool _poiAddFlowOpen = false;
  final GlobalKey _headerKey = GlobalKey(debugLabel: 'nearby-map-header');
  final GlobalKey<NearbyMapWidgetState> _mapKey =
      GlobalKey<NearbyMapWidgetState>(debugLabel: 'nearby-map-canvas');
  double? _mapControlTop;
  List<NearbyPoiItem>? _lastSuccessfulPoiItems;

  // Rebuild guard: only re-fetch if moved > 150m
  Position? _lastFetchPosition;
  static const double _refetchDistanceM = 150;

  String _localizedLocationMessage(LocationService service) {
    switch (service.lastErrorKind) {
      case LocationServiceErrorKind.permissionDenied:
      case LocationServiceErrorKind.permissionDeniedForever:
        return context.l10n.homeNearbyDeniedForever;
      case LocationServiceErrorKind.timeout:
        return context.l10n.nearbyGpsTimeout;
      case LocationServiceErrorKind.servicesDisabled:
      case LocationServiceErrorKind.liveFixFailed:
      case LocationServiceErrorKind.none:
        return context.l10n.nearbyRefreshLocationFailed;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Nearby is a live "around me" scene, not a detail-route restoration.
    // Restoring a previous POI target here made a fresh entry open away from
    // the user and look as if an arbitrary result had been selected.
    _followUser = true;
    _headingMode = false;
    _sheetDetent = MapSheetDetent.collapsed;
    _selectedPoiXid = null;
    _isNearbyTabActive = ref.read(currentTabProvider) == 'nearby';
    _tabSubscription = ref.listenManual<String>(currentTabProvider, (
      previous,
      next,
    ) {
      final isNearbyTabActive = next == 'nearby';
      if (_isNearbyTabActive == isNearbyTabActive) return;
      _isNearbyTabActive = isNearbyTabActive;
      unawaited(_syncTrackingState());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_syncTrackingState(forceRestart: true));
    });
  }

  @override
  void dispose() {
    _stopTracking();
    _tabSubscription?.close();
    _initialFixTimeout?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    debugPrint('[Nearby] disposed');
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppVisible = state == AppLifecycleState.resumed;
    unawaited(_syncTrackingState());
  }

  bool _isTracking = false;
  int _trackingGeneration = 0;

  Future<void> _syncTrackingState({bool forceRestart = false}) async {
    final shouldTrack = _isAppVisible && _isNearbyTabActive;
    if (!shouldTrack) {
      _stopTracking();
      return;
    }

    if (forceRestart && _positionSub != null) {
      _stopTracking();
    }

    if (_positionSub == null) {
      await _startTracking();
      return;
    }

    _resumeTracking();
  }

  Future<void> _startTracking() async {
    // Guard: prevent multiple simultaneous subscriptions
    if (_isTracking) {
      debugPrint('[Nearby] already tracking — skipping duplicate start');
      return;
    }
    _isTracking = true;
    final trackingSpan = PerformanceDiagnostics.begin(
      'screen_data',
      'nearby_tracking_start',
    );
    final trackingGeneration = _trackingGeneration;
    final startupWatch = Stopwatch()..start();
    debugPrint('[Nearby] stream starting...');

    final locService = ref.read(locationServiceProvider);

    // Show a recent OS-cached fix immediately when permission already exists.
    // The live fix below remains authoritative and continues independently.
    final cachedPosition = await PerformanceDiagnostics.traceAsync(
      'location',
      'last_known_bootstrap',
      locService.getLastKnownPosition,
      resultFields: (position) => <String, Object?>{
        'outcome': position == null ? 'none' : 'candidate',
      },
    );
    if (!mounted ||
        trackingGeneration != _trackingGeneration ||
        !_isAppVisible ||
        !_isNearbyTabActive) {
      _isTracking = false;
      trackingSpan.finish(fields: const <String, Object?>{'outcome': 'stale'});
      return;
    }
    if (cachedPosition != null && nearbyPositionCanBootstrap(cachedPosition)) {
      setState(() {
        _currentPosition = cachedPosition;
        _lastFetchPosition = cachedPosition;
        // Keep the chrome honest: the map can render from this provisional
        // fix while the authoritative live fix is still in flight.
        _loading = true;
        _error = null;
        _locationErrorKind = LocationServiceErrorKind.none;
      });
      _logNearbyPerf('last_known_bootstrap result=accepted');
    } else {
      _logNearbyPerf(
        'last_known_bootstrap result=${cachedPosition == null ? 'none' : 'rejected'}',
      );
    }

    // Get the authoritative initial position. This is intentionally measured
    // separately from the local VNext query so GPS/permission latency cannot
    // be mistaken for SQLite latency in device traces.
    final locationWatch = Stopwatch()..start();
    final pos = await PerformanceDiagnostics.traceAsync(
      'location',
      'initial_fix',
      locService.getCurrentPosition,
      resultFields: (position) => <String, Object?>{
        'outcome': position == null ? 'none' : 'fix',
        'errorKind': locService.lastErrorKind.name,
      },
    );
    locationWatch.stop();
    _logNearbyPerf(
      'initial_location durationMs=${locationWatch.elapsedMilliseconds} '
      'result=${pos == null ? 'none' : 'fix'} '
      'error=${locService.lastErrorKind.name}',
    );
    if (!mounted ||
        trackingGeneration != _trackingGeneration ||
        !_isAppVisible ||
        !_isNearbyTabActive) {
      _isTracking = false;
      trackingSpan.finish(fields: const <String, Object?>{'outcome': 'stale'});
      return;
    }

    if (pos == null && locService.lastErrorWasPermissionIssue) {
      _isTracking = false;
      setState(() {
        _loading = false;
        _error = _localizedLocationMessage(locService);
        _locationErrorKind = locService.lastErrorKind;
      });
      trackingSpan.finish(
        fields: <String, Object?>{
          'outcome': 'permission_issue',
          'errorKind': locService.lastErrorKind.name,
        },
      );
      return;
    }

    if (pos != null) {
      setState(() {
        _currentPosition = pos;
        _lastFetchPosition = pos;
        _loading = false;
        _error = null;
        _locationErrorKind = LocationServiceErrorKind.none;
      });
    }

    // Attach to the app-scoped authoritative native subscription. The route
    // owns only its subscriber handle and local listener.
    await _positionSub?.cancel();
    await _locationHandle?.close();
    _locationHandle = ref
        .read(locationSubscriptionOwnerProvider)
        .attach(
          'nearby:${identityHashCode(this)}',
          intent: const LocationSubscriberIntent(distanceFilter: 30),
        );
    _positionSub = _locationHandle!.positions.listen(
      _onPositionUpdate,
      onError: (Object _, StackTrace _) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = context.l10n.nearbyRefreshLocationFailed;
          _locationErrorKind = LocationServiceErrorKind.liveFixFailed;
        });
      },
    );

    if (pos == null && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
      _armInitialFixTimeout();
    } else {
      _initialFixTimeout?.cancel();
    }

    startupWatch.stop();
    _logNearbyPerf(
      'tracking_ready durationMs=${startupWatch.elapsedMilliseconds} '
      'hasInitialFix=${pos != null}',
    );
    trackingSpan.finish(
      fields: <String, Object?>{
        'outcome': 'ready',
        'hasInitialFix': pos != null,
      },
    );
    debugPrint('[Nearby] stream started');
  }

  void _onPositionUpdate(Position pos) {
    if (!mounted) return;
    _initialFixTimeout?.cancel();
    setState(() {
      _currentPosition = pos;
      _loading = false;
      _error = null;
      _locationErrorKind = LocationServiceErrorKind.none;
    });

    // Rebuild guard: only re-fetch POIs if moved > 150m
    if (_lastFetchPosition != null) {
      final dist = LocationService.distanceBetween(
        _lastFetchPosition!.latitude,
        _lastFetchPosition!.longitude,
        pos.latitude,
        pos.longitude,
      );
      if (dist < _refetchDistanceM) return;
    }

    _lastFetchPosition = pos;
    setState(() => _refreshTick++);
  }

  void _armInitialFixTimeout() {
    _initialFixTimeout?.cancel();
    _initialFixTimeout = Timer(const Duration(seconds: 12), () {
      if (!mounted || _currentPosition != null) return;
      final message = _localizedLocationMessage(
        ref.read(locationServiceProvider),
      );
      setState(() {
        _loading = false;
        _error = message;
        _locationErrorKind = ref.read(locationServiceProvider).lastErrorKind;
      });
    });
  }

  void _resumeTracking() {
    if (_positionSub?.isPaused ?? false) {
      debugPrint('[Nearby] resumed');
      _positionSub?.resume();
    } else if (_positionSub == null) {
      _isTracking = false; // Reset guard so _startTracking works
      unawaited(_startTracking());
    }
  }

  Future<void> _recenterAndRefresh() async {
    if (_refreshingLocation) return;
    setState(() => _refreshingLocation = true);

    try {
      final locService = ref.read(locationServiceProvider);
      final pos = await locService.getCurrentPosition();
      if (!mounted) return;

      if (pos == null) {
        _showNearbyStatus(
          kind: AppFeedbackKind.error,
          title: _localizedLocationMessage(locService),
        );
        return;
      }

      setState(() {
        _currentPosition = pos;
        _lastFetchPosition = pos;
        _followUser = true;
        _error = null;
        _locationErrorKind = LocationServiceErrorKind.none;
        _refreshTick++;
      });
    } catch (e) {
      if (!mounted) return;
      _showNearbyStatus(
        kind: AppFeedbackKind.error,
        title: context.l10n.nearbyRefreshLocationFailed,
      );
    } finally {
      if (mounted) {
        setState(() => _refreshingLocation = false);
      }
    }
  }

  void _stopTracking() {
    debugPrint('[Nearby] stream stopped');
    _trackingGeneration += 1;
    _initialFixTimeout?.cancel();
    final subscription = _positionSub;
    final handle = _locationHandle;
    _positionSub = null;
    _locationHandle = null;
    _isTracking = false;
    if (subscription != null) unawaited(subscription.cancel());
    if (handle != null) unawaited(handle.close());
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final isOffline = ref
        .watch(connectivityStatusProvider)
        .maybeWhen(data: (value) => value, orElse: () => false);

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.appBackgroundAlt, colors.appBackground],
          ),
        ),
        child: SizedBox.expand(
          key: const ValueKey('nearby-screen-viewport'),
          child: _buildBody(isOffline: isOffline),
        ),
      ),
    );
  }

  Widget _buildBody({required bool isOffline}) {
    if (_error != null) {
      final permissionProblem =
          _locationErrorKind == LocationServiceErrorKind.permissionDenied ||
          _locationErrorKind ==
              LocationServiceErrorKind.permissionDeniedForever;
      return _NearbyStateShell(
        key: const ValueKey('nearby-error'),
        header: _buildHeader(subtitle: _error!),
        child: NearbyLocationState(
          icon: Icons.location_off_rounded,
          title: permissionProblem
              ? context.l10n.nearbyPermissionUnavailable
              : context.l10n.nearbyRefreshLocationFailed,
          subtitle: _error,
          accentColor: AppColorTokens.of(context).error,
          action: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EditorialPrimaryButton(
                label: context.l10n.commonRetry,
                icon: Icons.refresh_rounded,
                onPressed: () {
                  setState(() {
                    _loading = true;
                    _error = null;
                  });
                  unawaited(_syncTrackingState(forceRestart: true));
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              EditorialSecondaryButton(
                label: context.l10n.nearbyOpenLocationSettings,
                icon: Icons.settings_rounded,
                onPressed: permissionProblem
                    ? Geolocator.openAppSettings
                    : Geolocator.openLocationSettings,
              ),
            ],
          ),
        ),
      );
    }

    final pos = _currentPosition;
    AsyncValue<List<NearbyPoiItem>> presentationPoisAsync =
        const AsyncValue<List<NearbyPoiItem>>.data(<NearbyPoiItem>[]);
    List<NearbyPoiItem>? presentedPois;
    var showRadiusSelector = false;
    if (pos != null) {
      final fetchPos = _lastFetchPosition ?? pos;
      final discoveryRequest = NearbyDiscoveryRequest.fromPosition(
        lat: fetchPos.latitude,
        lon: fetchPos.longitude,
        refreshTick: _refreshTick,
        languageCode: Localizations.localeOf(context).languageCode,
      );
      final poisAsync = ref.watch(nearbyDiscoveryProvider(discoveryRequest));
      final loadedPois = poisAsync.asData?.value;
      if (loadedPois != null) {
        _lastSuccessfulPoiItems = List<NearbyPoiItem>.unmodifiable(loadedPois);
      }
      final broadPois = loadedPois ?? _lastSuccessfulPoiItems;
      showRadiusSelector = NearbyRadiusPolicy.showsSelector(
        broadItems: broadPois ?? const [],
        latitude: fetchPos.latitude,
        longitude: fetchPos.longitude,
      );
      presentedPois = broadPois == null
          ? null
          : NearbyRadiusPolicy.visibleItems(
              broadItems: broadPois,
              latitude: fetchPos.latitude,
              longitude: fetchPos.longitude,
              selectedRadiusMeters: _selectedRadiusMeters,
            );
      _clearSelectionWhenMissing(presentedPois);
      // Map, header and sheet receive this one immutable data generation. A
      // refresh retains the previous success instead of flashing `0 bulundu`
      // while old markers are still rendered.
      presentationPoisAsync = presentedPois == null
          ? poisAsync
          : AsyncValue<List<NearbyPoiItem>>.data(presentedPois);
    }
    // Result presentation is independent from the native map lifecycle.
    // Waiting for a style-ready callback here produced a blank sheet while
    // the exact same snapshot was already available to the map.
    final sheetPoisAsync = presentationPoisAsync;
    // The result count belongs to the bottom dock beside its drag handle.
    // Keeping it out of the header removes duplicated, competing chrome.
    final headerSubtitle = _loading
        ? context.l10n.nearbyLoadingLocation
        : presentedPois == null
        ? context.l10n.commonLoading
        : '';

    final mediaQuery = MediaQuery.of(context);
    final mapDimension = ref.watch(nearbyMapDimensionProvider);
    // Connectivity alone is not a map failure. MapLibre can render the
    // already-cached scene without a network connection, so keep the map
    // unobstructed once its own readiness contract says it is interactive.
    // The notice remains available only while an offline map has not become
    // usable yet.
    final shouldShowOfflineMapNotice = isOffline && !_mapInteractive;
    // BottomNavShell extends over the body.  This is the shell's measured
    // footprint, not a Nearby-specific approximation.
    final shellChrome = ShellChromeScope.of(context);
    final protectedBottomInset = shellChrome.protectedBottomInset;
    // `extendBody` places this map behind the navigation. Dock against the
    // visible surface's top edge (rather than the shell's full protected
    // footprint) so the panel sits immediately above the bar, with only the
    // intentional breathing room between them. The navigation surface casts
    // a soft shadow above its measured bounds, so 24dp preserves a visible
    // gap instead of letting the two rounded surfaces appear joined.
    final nearbyDockBottomInset =
        shellChrome.navigationSurfaceBottomInset +
        _nearbyResultsToNavigationGap;
    return LayoutBuilder(
      builder: (context, constraints) {
        final regions = AppRegionScope.of(context);
        final book =
            regions.length == 2 &&
            regions.first.width >= 280 &&
            regions.last.width >= 320;
        final paneWidth = book
            ? regions.first.width
            : nearbyResultsPaneWidth(
                constraints.biggest,
                shortWindow: context.adaptiveCapabilities.isShortWindow,
              );
        final mapInsets =
            paneWidth > 0 && pos != null && !_isAddingPoi && !_poiAddFlowOpen
            ? MapViewportInsets(
                left: (book ? 0 : paneWidth) + mediaQuery.padding.left + 24,
                top: mediaQuery.padding.top + 16,
                right: mediaQuery.padding.right + 64,
                bottom: protectedBottomInset + 16,
              )
            : nearbyMapSheetLayoutContract.insetsFor(
                detent: _sheetDetent,
                viewportHeight: constraints.maxHeight,
                topSafeArea: mediaQuery.padding.top,
                bottomSafeArea: protectedBottomInset,
                keyboardInset: mediaQuery.viewInsets.bottom,
                headerHeight:
                    (_mapControlTop ?? mediaQuery.padding.top) -
                    mediaQuery.padding.top,
              );

        final results = pos != null && !_isAddingPoi && !_poiAddFlowOpen
            ? NearbyListSheet(
                key: const ValueKey('nearby-results-sheet'),
                resolvedPaneWidth: paneWidth,
                userLat: pos.latitude,
                userLon: pos.longitude,
                refreshTick: _refreshTick,
                poisAsync: sheetPoisAsync,
                selectedPoiXid: _selectedPoiXid,
                onPoiSelected: _selectPoi,
                onShowAllRequested: _clearSelectedPoi,
                onRefreshRequested: _recenterAndRefresh,
                onDetentChanged: (detent) {
                  if (_sheetDetent == detent) return;
                  setState(() => _sheetDetent = detent);
                },
              )
            : null;
        return AppMultiRegionContent(
          overlaySupportingWhenFlat: true,
          supporting: results == null
              ? null
              : Padding(
                  padding: EdgeInsets.only(bottom: nearbyDockBottomInset),
                  child: results,
                ),
          primary: Stack(
            key: const ValueKey('nearby-map-data'),
            fit: StackFit.expand,
            children: [
              // Map
              Positioned.fill(
                key: const ValueKey('nearby-map-canvas'),
                child: NearbyMapWidget(
                  key: _mapKey,
                  userLat: pos?.latitude,
                  userLon: pos?.longitude,
                  userAccuracyMeters: pos?.accuracy,
                  followUser: _followUser,
                  headingMode: _headingMode,
                  refreshTick: _refreshTick,
                  onStopFollowing: () => setState(() {
                    _followUser = false;
                    _headingMode = false;
                  }),
                  poisAsync: presentationPoisAsync,
                  selectedPoiXid: _selectedPoiXid,
                  sheetDetent: _sheetDetent,
                  viewportInsets: mapInsets,
                  mapControlTop: _mapControlTop,
                  showDimensionControl: false,
                  onInteractiveChanged: (interactive) {
                    if (!mounted || _mapInteractive == interactive) return;
                    setState(() => _mapInteractive = interactive);
                  },
                  onEffectiveDimensionChanged: (twoDimensional) {
                    if (!mounted ||
                        _effectiveMapTwoDimensional == twoDimensional) {
                      return;
                    }
                    setState(
                      () => _effectiveMapTwoDimensional = twoDimensional,
                    );
                  },
                  onPoiSelected: _selectPoi,
                  onMapBackgroundTapped: _clearSelectedPoi,
                  showingAddPin: _isAddingPoi,
                  onPoiAddLongPressed: pos == null || _loading
                      ? null
                      : _handleMapPoiLongPress,
                ),
              ),

              // The compact dock stays low; it grows upward only from its handle.
              // In pin-placement mode it disappears completely, leaving a clean
              // map and one clear confirmation surface.
              if (_isAddingPoi)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: shellChrome.protectedBottomInset + AppSpacing.xs,
                  child: Center(
                    child: MapPinPlacementToolbar(
                      semanticsLabel: context.l10n.addPoiTitle,
                      cancelLabel: context.l10n.commonCancel,
                      continueLabel: context.l10n.commonContinue,
                      onCancel: _cancelPoiPinPlacement,
                      onContinue: () => unawaited(_confirmPoiPinPlacement()),
                    ),
                  ),
                ),
              if (pos == null)
                Positioned.fill(
                  top: (_mapControlTop ?? mediaQuery.padding.top) + 52,
                  bottom: protectedBottomInset,
                  child: NearbyLocationState(
                    icon: Icons.my_location_rounded,
                    title: context.l10n.nearbyTitle,
                    subtitle: context.l10n.nearbyLoadingLocation,
                    busy: true,
                  ),
                ),
              SafeArea(
                bottom: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildHeader(
                      subtitle: headerSubtitle,
                      // Creation is a stable Nearby command, not a GPS status
                      // indicator. Keep it present from the first frame; the
                      // action already reports the loading state when a coordinate
                      // is not available yet.
                      allowAddPoi: true,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.xs,
                        left: AppSpacing.md,
                        right: AppSpacing.md,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: NearbyMapControlStack(
                          radiusControl:
                              showRadiusSelector &&
                                  !_isAddingPoi &&
                                  !_poiAddFlowOpen
                              ? NearbyRadiusSelector(
                                  selectedRadiusMeters: _selectedRadiusMeters,
                                  onChanged: (radius) {
                                    if (_selectedRadiusMeters == radius) return;
                                    AppHaptics.selection();
                                    setState(
                                      () => _selectedRadiusMeters = radius,
                                    );
                                  },
                                )
                              : null,
                          twoDimensional:
                              _effectiveMapTwoDimensional ??
                              (mapDimension ==
                                  NearbyMapDimensionPreference.twoDimensional),
                          followingUser: pos != null && _followUser,
                          isBusy: _refreshingLocation,
                          // The preference is safe to queue before MapLibre reaches
                          // its final idle event; the map widget applies it as soon
                          // as the active controller is ready. Gating this button
                          // on map-idle made 2D/3D look intermittently broken.
                          onToggleDimension: () => unawaited(
                            _mapKey.currentState?.toggleDimension(),
                          ),
                          onRecenter: pos == null ? null : _recenterAndRefresh,
                          dimensionTooltip:
                              mapDimension ==
                                  NearbyMapDimensionPreference.twoDimensional
                              ? '3D'
                              : '2D',
                          recenterTooltip: context.l10n.nearbyRecenterTooltip,
                        ),
                      ),
                    ),
                    if (shouldShowOfflineMapNotice)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          0,
                        ),
                        child: AppStateBanner(
                          kind: AppStateKind.offline,
                          message: context.l10n.connectivityOfflineBanner,
                          actionLabel: context.l10n.commonRetry,
                          onAction: () =>
                              ref.read(connectivityServiceProvider).refresh(),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader({required String subtitle, bool allowAddPoi = true}) {
    final l10n = context.l10n;
    final routeContract = AppRouteContractScope.maybeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureHeader());
    return Container(
      key: _headerKey,
      child: NearbyTopChrome(
        title: l10n.nearbyTitle,
        subtitle: subtitle,
        // Nearby is a root tab. `canPop` may still be true because another
        // retained shell branch has history, which used to make a stray back
        // button appear intermittently on this tab.
        onBack: routeContract?.expectsVisibleLeading == true && context.canPop()
            ? () => context.pop()
            : null,
        onAddPoi: !allowAddPoi || _isAddingPoi ? null : _startPoiPinPlacement,
        addPoiLabel: l10n.nearbyAddPlace,
        addPoiTooltip: l10n.addPoiTitle,
      ),
    );
  }

  void _measureHeader() {
    if (!mounted) return;
    final headerContext = _headerKey.currentContext;
    if (headerContext == null || !headerContext.mounted) return;
    final renderObject = headerContext.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      return;
    }
    final nextTop =
        renderObject.localToGlobal(Offset.zero).dy +
        renderObject.size.height +
        AppSpacing.xs;
    if (_mapControlTop != null && (nextTop - _mapControlTop!).abs() < 0.5) {
      return;
    }
    setState(() => _mapControlTop = nextTop);
  }

  void _selectPoi(NearbyPoiItem poi) {
    if (_selectedPoiXid == poi.key) return;
    AppHaptics.selection();
    setState(() {
      _selectedPoiXid = poi.key;
      _followUser = false;
      _headingMode = false;
    });
  }

  void _clearSelectedPoi() {
    if (_selectedPoiXid == null || !mounted) return;
    AppHaptics.selection();
    setState(() => _selectedPoiXid = null);
  }

  void _startPoiPinPlacement() {
    if (_isAddingPoi || _poiAddFlowOpen) return;
    final position = _currentPosition;
    if (position == null) {
      _showNearbyStatus(
        kind: AppFeedbackKind.blocked,
        title: context.l10n.nearbyLoadingLocation,
      );
      return;
    }
    AppHaptics.selection();
    setState(() {
      _isAddingPoi = true;
      _selectedPoiXid = null;
      _followUser = false;
      _headingMode = false;
    });
  }

  void _cancelPoiPinPlacement() {
    if (!_isAddingPoi || !mounted) return;
    AppHaptics.selection();
    setState(() => _isAddingPoi = false);
  }

  Future<void> _confirmPoiPinPlacement() async {
    if (!_isAddingPoi || _poiAddFlowOpen) return;
    final position = _currentPosition;
    final point =
        _mapKey.currentState?.cameraCenter ??
        (position == null
            ? null
            : mgl.LatLng(position.latitude, position.longitude));
    if (point == null) return;
    // Keep the results dock out of the tree throughout the handoff from the
    // pin confirmation to the suggestion/editor flow. Reintroducing it for
    // one frame made the temporary empty state flash before the correct
    // editor appeared.
    _poiAddFlowOpen = true;
    setState(() => _isAddingPoi = false);
    try {
      final suggestions =
          await _mapKey.currentState?.poiSuggestionsAt(point) ??
          const <TravelMapPoiSuggestion>[];
      if (!mounted) return;
      await _openPoiSuggestionFlow(
        point,
        suggestions: suggestions,
        flowAlreadyReserved: true,
      );
    } finally {
      _finishPoiAddFlow();
    }
  }

  Future<void> _handleMapPoiLongPress(NearbyMapPoiAddTarget target) async {
    if (_poiAddFlowOpen) return;
    if (_isAddingPoi) setState(() => _isAddingPoi = false);
    await _openPoiSuggestionFlow(
      target.coordinates,
      suggestions: target.suggestions,
    );
  }

  Future<void> _openPoiSuggestionFlow(
    mgl.LatLng point, {
    required List<TravelMapPoiSuggestion> suggestions,
    bool flowAlreadyReserved = false,
  }) async {
    if (!flowAlreadyReserved) {
      if (_poiAddFlowOpen) return;
      _poiAddFlowOpen = true;
      if (mounted) setState(() {});
    }
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final nearestPlace = await repository.nearestDestination(
        point.latitude,
        point.longitude,
        maxMeters: 75000,
      );
      if (!mounted) return;
      if (nearestPlace == null) {
        _showNearbyStatus(
          kind: AppFeedbackKind.blocked,
          title: context.l10n.importChoosePlace,
        );
        return;
      }

      TravelMapPoiSuggestion? choice;
      if (suggestions.isNotEmpty) {
        final result = await showAppDialog<TravelMapPoiSuggestionChoice>(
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
        if (!mounted || result == null) return;
        choice = result.suggestion;
      }

      final editorPoint = choice == null
          ? point
          : mgl.LatLng(choice.latitude, choice.longitude);
      final result = await showAppModalBottomSheet<TravelMapAddPoiResult>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColorTokens.of(context).surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (_) => TravelMapAddPoiSheet(
          place: nearestPlace,
          initialPoint: editorPoint,
          tileOsmIdentity: choice?.osmIdentity,
          initialName: choice?.title,
          initialType: choice?.type,
        ),
      );
      if (!mounted || result == null) return;
      if (result.action == PlaceMapPoiCreateAction.addMemory) {
        await context.push(
          '/poi/${Uri.encodeComponent(result.poiId)}/memory/new',
        );
        return;
      }
      _showNearbyStatus(
        kind: AppFeedbackKind.saved,
        title: context.l10n.addPoiAdded,
      );
    } finally {
      if (!flowAlreadyReserved) _finishPoiAddFlow();
    }
  }

  void _finishPoiAddFlow() {
    _poiAddFlowOpen = false;
    if (mounted) setState(() {});
  }

  void _showNearbyStatus({
    required AppFeedbackKind kind,
    required String title,
  }) {
    AppFeedback.showStatus(context, kind: kind, title: title);
  }

  void _clearSelectionWhenMissing(List<NearbyPoiItem>? pois) {
    final selectedKey = _selectedPoiXid;
    if (selectedKey == null || pois == null) return;
    final stillPresent = pois.any((poi) => poi.key == selectedKey);
    if (stillPresent) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selectedPoiXid != selectedKey) return;
      _clearSelectedPoi();
    });
  }
}

class _NearbyStateShell extends StatelessWidget {
  final Widget header;
  final Widget child;

  const _NearbyStateShell({
    super.key,
    required this.header,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          header,
          Expanded(child: child),
        ],
      ),
    );
  }
}
