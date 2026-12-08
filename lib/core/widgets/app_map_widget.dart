import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../map_engine/adapter/maplibre_adapter.dart';
import '../map_engine/runtime/map_runtime_state.dart';
import '../map_engine/style/map_collision_policy.dart';
import '../map_engine/viewport/map_ornament_layout.dart';
import '../services/map_style_config.dart';
import '../services/provider_log_sanitizer.dart';

typedef AppMapDetailedClickCallback = void Function(AppMapClickDetails details);

typedef AppMapRuntimeStateCallback = void Function(MapRuntimeState state);
typedef AppMapSurfaceBuilder =
    Widget Function(BuildContext context, AppMapWidget configuration);

class AppMapClickDetails {
  final math.Point<double> point;
  final mgl.LatLng latLng;

  const AppMapClickDetails({required this.point, required this.latLng});

  mgl.LatLng get coordinates => latLng;

  @override
  bool operator ==(Object other) {
    return other is AppMapClickDetails &&
        other.point == point &&
        other.latLng == latLng;
  }

  @override
  int get hashCode => Object.hash(point, latLng);

  @override
  String toString() => 'AppMapClickDetails(point: $point, latLng: $latLng)';
}

@visibleForTesting
void dispatchAppMapClickCallbacks({
  required math.Point<double> point,
  required mgl.LatLng coordinates,
  mgl.OnMapClickCallback? onMapClick,
  AppMapDetailedClickCallback? onMapClickDetailed,
}) {
  onMapClick?.call(point, coordinates);
  onMapClickDetailed?.call(
    AppMapClickDetails(point: point, latLng: coordinates),
  );
}

enum AppMapSetupNoteCode {
  controllerUnavailable,
  styleInspectionFailed,
  styleJsonInvalid,
  building3DLayerUnavailable,
  building3DVisibilityUpdateFailed,
  basePoiLayerSuppressionFailed,
  basePoiCompanionLayerUnavailable,
  basePoiCompanionLayerAddFailed,
  nativeCommandFailed,
}

enum AppMapBasePoiLabelMode { normal, hidden, collisionCompanion }

abstract final class AppMapBasePoiPolicyTransition {
  static bool requiresReconcile(AppMapWidget previous, AppMapWidget next) =>
      previous.effectiveBasePoiLabelMode != next.effectiveBasePoiLabelMode ||
      previous.basePoiLabelLocale != next.basePoiLabelLocale ||
      previous.suppressBasePoiLabels != next.suppressBasePoiLabels;
}

class AppMapSetupNote {
  final AppMapSetupNoteCode code;
  final String message;

  const AppMapSetupNote({required this.code, required this.message});

  @override
  bool operator ==(Object other) {
    return other is AppMapSetupNote &&
        other.code == code &&
        other.message == message;
  }

  @override
  int get hashCode => Object.hash(code, message);

  @override
  String toString() => 'AppMapSetupNote(code: $code, message: $message)';
}

class AppMapBuilding3DAuditResult {
  final bool isVerified;
  final AppMapSetupNote? note;

  const AppMapBuilding3DAuditResult._({
    required this.isVerified,
    required this.note,
  });

  const AppMapBuilding3DAuditResult.verified()
    : this._(isVerified: true, note: null);

  const AppMapBuilding3DAuditResult.passWithNotes(AppMapSetupNote note)
    : this._(isVerified: false, note: note);
}

abstract final class AppMapBuilding3DAudit {
  static const sourceId = MapStyleConfig.openMapTilesSourceId;
  static const layerId = MapStyleConfig.buildingLayerId;
  static const sourceLayer = MapStyleConfig.buildingSourceLayer;
  static const layerType = 'fill-extrusion';

  static AppMapBuilding3DAuditResult auditStyleJson(
    Map<String, dynamic> styleJson,
  ) {
    final sources = styleJson['sources'];
    if (sources is! Map || !sources.containsKey(sourceId)) {
      return passWithNotes('missing source "$sourceId".');
    }

    final layers = styleJson['layers'];
    if (layers is! List) {
      return passWithNotes('style layers are unavailable.');
    }

    Map<String, dynamic>? buildingLayer;
    for (final layer in layers) {
      if (layer is! Map) continue;
      if (layer['id'] != layerId) continue;
      buildingLayer = _copyStringKeyedMap(layer);
      break;
    }

    if (buildingLayer == null) {
      return passWithNotes('missing layer "$layerId".');
    }

    if (buildingLayer['type'] != layerType) {
      return passWithNotes('layer "$layerId" is not type "$layerType".');
    }

    if (buildingLayer['source'] != sourceId) {
      return passWithNotes('layer "$layerId" does not use source "$sourceId".');
    }

    if (buildingLayer['source-layer'] != sourceLayer) {
      return passWithNotes(
        'layer "$layerId" does not use source-layer "$sourceLayer".',
      );
    }

    return const AppMapBuilding3DAuditResult.verified();
  }

  @visibleForTesting
  static AppMapBuilding3DAuditResult passWithNotes(String detail) {
    return AppMapBuilding3DAuditResult.passWithNotes(
      AppMapSetupNote(
        code: AppMapSetupNoteCode.building3DLayerUnavailable,
        message: 'PASS WITH NOTES: building-3d setup skipped because $detail',
      ),
    );
  }

  static Map<String, dynamic>? _copyStringKeyedMap(Map<dynamic, dynamic> map) {
    final copy = <String, dynamic>{};
    for (final entry in map.entries) {
      final key = entry.key;
      if (key is! String) return null;
      copy[key] = entry.value;
    }
    return copy;
  }
}

class AppMapWidget extends StatefulWidget {
  @visibleForTesting
  static AppMapSurfaceBuilder? debugSurfaceBuilder;

  final mgl.LatLng initialCenter;
  final double initialZoom;
  final double initialPitch;
  final double initialBearing;
  final double? minZoom;
  final double? maxZoom;
  final bool enable3DBuildings;
  final bool suppressBasePoiLabels;
  final bool suppressBaseSettlementLabels;
  final AppMapBasePoiLabelMode basePoiLabelMode;
  final String? basePoiLabelLocale;
  final MapTheme theme;
  final mgl.MapCreatedCallback? onMapCreated;
  final mgl.OnStyleLoadedCallback? onStyleLoaded;
  final mgl.OnCameraMoveCallback? onCameraMove;
  final VoidCallback? onGestureStarted;
  final mgl.OnCameraIdleCallback? onCameraIdle;

  /// Fired by MapLibre only when there is no outstanding camera, tile or
  /// style-fade work. This is intentionally distinct from [onCameraIdle].
  final mgl.OnMapIdleCallback? onMapIdle;
  final mgl.OnMapClickCallback? onMapClick;
  final AppMapDetailedClickCallback? onMapClickDetailed;
  final mgl.OnMapClickCallback? onMapLongClick;
  final AppMapDetailedClickCallback? onMapLongClickDetailed;
  final ValueChanged<AppMapSetupNote>? onSetupNote;
  final AppMapRuntimeStateCallback? onRuntimeStateChanged;
  final bool translucentTextureSurface;
  final bool featureTapsTriggersMapClick;
  final bool compassEnabled;
  final bool rotateGesturesEnabled;
  final bool scrollGesturesEnabled;
  final bool zoomGesturesEnabled;
  final bool tiltGesturesEnabled;
  final bool myLocationEnabled;
  final mgl.LocationSource locationSource;
  final mgl.MyLocationTrackingMode myLocationTrackingMode;
  final mgl.MyLocationRenderMode myLocationRenderMode;
  final mgl.OnCameraTrackingDismissedCallback? onCameraTrackingDismissed;
  final int? maximumFps;
  final String? mapLanguage;

  const AppMapWidget({
    super.key,
    required this.initialCenter,
    required this.initialZoom,
    this.initialPitch = 0,
    this.initialBearing = 0,
    this.minZoom,
    this.maxZoom,
    this.enable3DBuildings = false,
    this.suppressBasePoiLabels = false,
    this.suppressBaseSettlementLabels = false,
    this.basePoiLabelMode = AppMapBasePoiLabelMode.normal,
    this.basePoiLabelLocale,
    this.theme = MapTheme.light,
    this.onMapCreated,
    this.onStyleLoaded,
    this.onCameraMove,
    this.onGestureStarted,
    this.onCameraIdle,
    this.onMapIdle,
    this.onMapClick,
    this.onMapClickDetailed,
    this.onMapLongClick,
    this.onMapLongClickDetailed,
    this.onSetupNote,
    this.onRuntimeStateChanged,
    this.translucentTextureSurface = true,
    this.featureTapsTriggersMapClick = false,
    // Every product surface supplies its own conditional orientation control.
    // MapLibre's permanent compass overlaps that chrome and exposes a second,
    // inconsistent reset action.
    this.compassEnabled = false,
    this.rotateGesturesEnabled = true,
    this.scrollGesturesEnabled = true,
    this.zoomGesturesEnabled = true,
    this.tiltGesturesEnabled = true,
    this.myLocationEnabled = false,
    this.locationSource = const mgl.PlatformLocationSource(),
    this.myLocationTrackingMode = mgl.MyLocationTrackingMode.none,
    this.myLocationRenderMode = mgl.MyLocationRenderMode.normal,
    this.onCameraTrackingDismissed,
    this.maximumFps,
    this.mapLanguage,
  }) : assert(
         minZoom == null || maxZoom == null || minZoom <= maxZoom,
         'minZoom must be less than or equal to maxZoom.',
       );

  String get resolvedStyleString => MapStyleConfig.styleUrlFor(theme);

  AppMapBasePoiLabelMode get effectiveBasePoiLabelMode {
    if (suppressBasePoiLabels) return AppMapBasePoiLabelMode.hidden;
    return basePoiLabelMode;
  }

  mgl.CameraPosition get resolvedInitialCameraPosition => mgl.CameraPosition(
    target: initialCenter,
    zoom: initialZoom,
    tilt: initialPitch,
    bearing: initialBearing,
  );

  mgl.MinMaxZoomPreference get resolvedMinMaxZoomPreference {
    if (minZoom == null && maxZoom == null) {
      return mgl.MinMaxZoomPreference.unbounded;
    }
    return mgl.MinMaxZoomPreference(minZoom, maxZoom);
  }

  @override
  State<AppMapWidget> createState() => _AppMapWidgetState();
}

class _AppMapWidgetState extends State<AppMapWidget> {
  mgl.MapLibreMapController? _controller;
  MapLibreAdapter? _adapter;
  final MapRuntimeCoordinator _runtime = MapRuntimeCoordinator();
  late String _creationStyleString;

  @override
  void initState() {
    super.initState();
    _creationStyleString = widget.resolvedStyleString;
  }

  @override
  Widget build(BuildContext context) {
    final debugBuilder = AppMapWidget.debugSurfaceBuilder;
    if (debugBuilder != null) return debugBuilder(context, widget);

    final map = mgl.MapLibreMap(
      // After creation, theme switches use MapLibre's typed setStyle API.
      // Re-sending the platform-view option was not reliable on all installed
      // plugin/platform combinations and could leave the light style visible.
      styleString: _creationStyleString,
      initialCameraPosition: widget.resolvedInitialCameraPosition,
      minMaxZoomPreference: widget.resolvedMinMaxZoomPreference,
      attributionButtonPosition: mgl.AttributionButtonPosition.topRight,
      attributionButtonMargins: MapOrnamentLayout.attributionMargins(
        isIOS:
            MapProjectionCoordinates.currentPlatform ==
            MapProjectionPlatform.ios,
        safeArea: MediaQuery.maybeOf(context)?.viewPadding ?? EdgeInsets.zero,
        contentInsets: _adapter?.contentInsets.value,
      ),
      onMapCreated: _handleMapCreated,
      onStyleLoadedCallback: _handleStyleLoaded,
      onCameraMove: widget.onCameraMove,
      onCameraIdle: widget.onCameraIdle,
      onMapIdle: widget.onMapIdle,
      onMapClick: _handleMapClick,
      onMapLongClick: _handleMapLongClick,
      trackCameraPosition: true,
      translucentTextureSurface: widget.translucentTextureSurface,
      featureTapsTriggersMapClick: widget.featureTapsTriggersMapClick,
      compassEnabled: widget.compassEnabled,
      rotateGesturesEnabled: widget.rotateGesturesEnabled,
      scrollGesturesEnabled: widget.scrollGesturesEnabled,
      zoomGesturesEnabled: widget.zoomGesturesEnabled,
      tiltGesturesEnabled: widget.tiltGesturesEnabled,
      myLocationEnabled: widget.myLocationEnabled,
      locationSource: widget.locationSource,
      myLocationTrackingMode: widget.myLocationTrackingMode,
      myLocationRenderMode: widget.myLocationRenderMode,
      onCameraTrackingDismissed: widget.onCameraTrackingDismissed,
    );
    final onGestureStarted = widget.onGestureStarted;
    if (onGestureStarted == null) return map;
    return Listener(onPointerDown: (_) => onGestureStarted(), child: map);
  }

  void _handleMapCreated(mgl.MapLibreMapController controller) {
    _adapter?.contentInsets.removeListener(_handleContentInsetsChanged);
    _controller = controller;
    _adapter = MapLibreAdapter(controller);
    _adapter!.contentInsets.addListener(_handleContentInsetsChanged);
    _emitRuntimeState(_runtime.controllerReady());
    _emitRuntimeState(_runtime.beginStyleLoad());
    final maximumFps = widget.maximumFps;
    if (maximumFps != null && maximumFps > 0) {
      unawaited(
        _observeNativeCommand(
          'maximum_fps',
          _adapter!.setMaximumFps(maximumFps),
        ),
      );
    }
    widget.onMapCreated?.call(controller);
  }

  void _handleContentInsetsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant AppMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final styleChanged =
        widget.resolvedStyleString != oldWidget.resolvedStyleString;
    if (styleChanged) {
      _emitRuntimeState(_runtime.beginStyleLoad());
    }
    final controller = _controller;
    if (controller == null || controller.isDisposed) {
      if (styleChanged) _creationStyleString = widget.resolvedStyleString;
      return;
    }

    if (styleChanged) {
      // Keep the persistent native host, camera and annotations intact while
      // explicitly switching Android/iOS MapLibre to the requested Light or
      // Dark OpenFreeMap document.
      unawaited(_changeStyle(widget.resolvedStyleString));
    }

    if (widget.maximumFps != oldWidget.maximumFps &&
        widget.maximumFps != null &&
        widget.maximumFps! > 0) {
      unawaited(
        _observeNativeCommand(
          'maximum_fps',
          _adapter!.setMaximumFps(widget.maximumFps!),
        ),
      );
    }
    if (widget.mapLanguage != oldWidget.mapLanguage &&
        widget.mapLanguage != null) {
      unawaited(
        _observeNativeCommand(
          'map_language',
          _adapter!.setMapLanguage(
            MapStyleConfig.normalizeLabelLocale(widget.mapLanguage),
          ),
        ),
      );
    }
    if (widget.myLocationTrackingMode != oldWidget.myLocationTrackingMode) {
      unawaited(
        _observeNativeCommand(
          'location_tracking',
          _adapter!.updateMyLocationTrackingMode(widget.myLocationTrackingMode),
        ),
      );
    }
    if (widget.enable3DBuildings != oldWidget.enable3DBuildings) {
      _setBuilding3DPresentation(widget.enable3DBuildings);
    }
    if (!styleChanged &&
        AppMapBasePoiPolicyTransition.requiresReconcile(oldWidget, widget)) {
      unawaited(_reconcileBasePoiPolicyForCurrentStyle());
    }
  }

  Future<void> _changeStyle(String style) async {
    final generation = _runtime.state.generation;
    final adapter = _adapter;
    if (adapter == null) return;
    try {
      await adapter.setStyle(style);
    } catch (error, stack) {
      if (!mounted || generation != _runtime.state.generation) return;
      PrivacyDiagnostics.error('map_style_change_failed', error, stack);
      _emitRuntimeState(_runtime.fail('style_change'));
      _emitSetupNote(
        AppMapSetupNote(
          code: AppMapSetupNoteCode.nativeCommandFailed,
          message: 'Map style change failed (${error.runtimeType}).',
        ),
      );
    }
  }

  Future<void> _observeNativeCommand(
    String operation,
    Future<void> command,
  ) async {
    final generation = _runtime.state.generation;
    try {
      await command;
    } catch (error, stack) {
      if (!mounted || generation != _runtime.state.generation) return;
      PrivacyDiagnostics.error('map_${operation}_failed', error, stack);
    }
  }

  @override
  void dispose() {
    _emitRuntimeState(_runtime.dispose());
    _adapter?.contentInsets.removeListener(_handleContentInsetsChanged);
    _adapter = null;
    _controller = null;
    super.dispose();
  }

  void _handleMapClick(math.Point<double> point, mgl.LatLng coordinates) {
    dispatchAppMapClickCallbacks(
      point: point,
      coordinates: coordinates,
      onMapClick: widget.onMapClick,
      onMapClickDetailed: widget.onMapClickDetailed,
    );
  }

  void _handleMapLongClick(math.Point<double> point, mgl.LatLng coordinates) {
    dispatchAppMapClickCallbacks(
      point: point,
      coordinates: coordinates,
      onMapClick: widget.onMapLongClick,
      onMapClickDetailed: widget.onMapLongClickDetailed,
    );
  }

  Future<void> _handleStyleLoaded() async {
    final styleGeneration = _runtime.state.generation;
    _emitRuntimeState(_runtime.styleReady());
    try {
      final decodedStyle = await _loadDecodedStyleJson();
      if (!_isCurrentStyleGeneration(styleGeneration)) return;

      if (decodedStyle != null) {
        await _configureBuilding3DLayer(decodedStyle);
        if (!_isCurrentStyleGeneration(styleGeneration)) return;

        final adapter = _adapter;
        final language = widget.mapLanguage ?? widget.basePoiLabelLocale;
        if (adapter != null && language != null) {
          try {
            await adapter.setMapLanguage(
              MapStyleConfig.normalizeLabelLocale(language),
            );
          } catch (error, stack) {
            if (_isCurrentStyleGeneration(styleGeneration)) {
              PrivacyDiagnostics.error('map_language_failed', error, stack);
            }
          }
        }
        if (!_isCurrentStyleGeneration(styleGeneration)) return;

        await _reconcileBasePoiPolicy(decodedStyle);
        if (!_isCurrentStyleGeneration(styleGeneration)) return;
        if (widget.suppressBaseSettlementLabels) {
          await _suppressBaseSettlementLabelLayers(decodedStyle);
        }
        if (!_isCurrentStyleGeneration(styleGeneration)) return;
      }
      widget.onStyleLoaded?.call();
    } catch (error) {
      if (_isCurrentStyleGeneration(styleGeneration)) {
        _emitRuntimeState(_runtime.fail('style_setup'));
      }
      _emitSetupNote(
        AppMapSetupNote(
          code: AppMapSetupNoteCode.styleInspectionFailed,
          message: 'PASS WITH NOTES: map style setup failed: $error',
        ),
      );
    }
  }

  Future<void> _reconcileBasePoiPolicyForCurrentStyle() async {
    final generation = _runtime.state.generation;
    if (!_isCurrentStyleGeneration(generation)) return;
    final decodedStyle = await _loadDecodedStyleJson();
    if (decodedStyle == null || !_isCurrentStyleGeneration(generation)) return;
    await _reconcileBasePoiPolicy(decodedStyle);
  }

  Future<void> _reconcileBasePoiPolicy(
    Map<String, dynamic> decodedStyle,
  ) async {
    // Companion layers are application-owned and can survive ordinary widget
    // updates. Always remove them before compiling the desired mode.
    await _removeBasePoiCompanionLayers();
    switch (widget.effectiveBasePoiLabelMode) {
      case AppMapBasePoiLabelMode.normal:
        await _setBasePoiLabelLayersVisibility(decodedStyle, true);
        break;
      case AppMapBasePoiLabelMode.hidden:
        await _suppressBasePoiLabelLayers(decodedStyle);
        break;
      case AppMapBasePoiLabelMode.collisionCompanion:
        await _configureBasePoiCollisionCompanion(decodedStyle);
        break;
    }
  }

  Future<void> _removeBasePoiCompanionLayers() async {
    final adapter = _adapter;
    if (adapter == null || !adapter.isAvailable) return;
    Set<String> currentIds;
    try {
      currentIds = (await adapter.getLayerIds()).whereType<String>().toSet();
    } catch (_) {
      return;
    }
    for (final layerId in MapStyleConfig.basePoiCompanionLayerIds) {
      if (!currentIds.contains(layerId)) continue;
      try {
        await adapter.removeLayer(layerId);
      } catch (_) {
        // A concurrent style generation may already have removed it.
      }
    }
  }

  Future<void> _setBasePoiLabelLayersVisibility(
    Map<String, dynamic> decodedStyle,
    bool visible,
  ) async {
    final adapter = _adapter;
    if (adapter == null || !adapter.isAvailable) return;
    final detectedLayerIds = MapStyleConfig.basePoiSymbolLayerIds(decodedStyle);
    final layerIds = detectedLayerIds.isEmpty
        ? MapStyleConfig.knownOpenFreeMapBasePoiSymbolLayerIds
        : detectedLayerIds.toSet();
    for (final layerId in layerIds) {
      try {
        await adapter.setLayerVisibility(layerId, visible);
      } catch (_) {
        // Provider style variants may omit individual known layers.
      }
    }
  }

  bool _isCurrentStyleGeneration(int generation) {
    return mounted &&
        _runtime.state.generation == generation &&
        _runtime.state.acceptsStyleCalls;
  }

  void _emitRuntimeState(MapRuntimeState state) {
    widget.onRuntimeStateChanged?.call(state);
  }

  Future<void> _configureBuilding3DLayer(
    Map<String, dynamic> decodedStyle,
  ) async {
    final adapter = _adapter;
    if (adapter == null) return;
    final auditResult = AppMapBuilding3DAudit.auditStyleJson(decodedStyle);
    if (!auditResult.isVerified) {
      if (widget.enable3DBuildings) {
        final note = auditResult.note;
        if (note != null) _emitSetupNote(note);
      }
      return;
    }

    try {
      await adapter.setLayerVisibility(
        AppMapBuilding3DAudit.layerId,
        widget.enable3DBuildings,
      );
    } catch (error) {
      _emitSetupNote(
        AppMapSetupNote(
          code: AppMapSetupNoteCode.building3DVisibilityUpdateFailed,
          message:
              'PASS WITH NOTES: building-3d visibility could not be set: '
              '$error',
        ),
      );
    }
  }

  Future<void> _setBuilding3DPresentation(bool enabled) async {
    final adapter = _adapter;
    if (adapter == null) return;
    try {
      await adapter.setLayerVisibility(AppMapBuilding3DAudit.layerId, enabled);
    } catch (_) {
      // Style generation changes can race a widget update. Style-loaded setup
      // will reapply the same presentation on the current generation.
    }
  }

  Future<void> _configureBasePoiCollisionCompanion(
    Map<String, dynamic> decodedStyle,
  ) async {
    final adapter = _adapter;
    if (adapter == null) {
      _emitSetupNote(
        const AppMapSetupNote(
          code: AppMapSetupNoteCode.controllerUnavailable,
          message:
              'PASS WITH NOTES: base POI companion setup skipped because the '
              'MapLibre controller is unavailable.',
        ),
      );
      return;
    }

    if (!_styleHasOpenMapTilesPoiSource(decodedStyle)) {
      _emitSetupNote(
        const AppMapSetupNote(
          code: AppMapSetupNoteCode.basePoiCompanionLayerUnavailable,
          message:
              'PASS WITH NOTES: base POI companion setup skipped because '
              'openmaptiles/poi is unavailable in the loaded style.',
        ),
      );
      return;
    }

    await _suppressBasePoiLabelLayers(decodedStyle);

    final layerIds = await _readLayerIdsForBasePoiCompanion(adapter);
    if (layerIds == null) return;

    final insertionAnchor = _basePoiCompanionInsertionAnchorFor(layerIds);
    final properties = _basePoiCompanionSymbolProperties();
    for (final definition in _basePoiCompanionLayerDefinitions) {
      if (layerIds.contains(definition.layerId)) continue;

      try {
        await adapter.addSymbolLayer(
          MapStyleConfig.openMapTilesSourceId,
          definition.layerId,
          properties,
          belowLayerId: insertionAnchor,
          sourceLayer: MapStyleConfig.openMapTilesPoiSourceLayer,
          minzoom: definition.minZoom,
          maxzoom: definition.maxZoom,
          filter: definition.filter,
          enableInteraction: false,
        );
        layerIds.add(definition.layerId);
      } catch (error) {
        _emitSetupNote(
          AppMapSetupNote(
            code: AppMapSetupNoteCode.basePoiCompanionLayerAddFailed,
            message:
                'PASS WITH NOTES: base POI companion layer '
                '${definition.layerId} could not be added: $error',
          ),
        );
      }
    }
  }

  Future<void> _suppressBasePoiLabelLayers(
    Map<String, dynamic> decodedStyle,
  ) async {
    final adapter = _adapter;
    if (adapter == null) {
      _emitSetupNote(
        const AppMapSetupNote(
          code: AppMapSetupNoteCode.controllerUnavailable,
          message:
              'PASS WITH NOTES: base POI label suppression skipped because '
              'the MapLibre controller is unavailable.',
        ),
      );
      return;
    }

    final detectedLayerIds = MapStyleConfig.basePoiSymbolLayerIds(decodedStyle);
    final layerIds = detectedLayerIds.isEmpty
        ? MapStyleConfig.knownOpenFreeMapBasePoiSymbolLayerIds
        : detectedLayerIds.toSet();
    for (final layerId in layerIds) {
      try {
        await adapter.setLayerVisibility(layerId, false);
      } catch (error) {
        _emitSetupNote(
          AppMapSetupNote(
            code: AppMapSetupNoteCode.basePoiLayerSuppressionFailed,
            message:
                'PASS WITH NOTES: base POI label layer $layerId could not be '
                'hidden: $error',
          ),
        );
      }
    }
  }

  Future<void> _suppressBaseSettlementLabelLayers(
    Map<String, dynamic> decodedStyle,
  ) async {
    final adapter = _adapter;
    if (adapter == null) return;
    final detected = MapStyleConfig.settlementLabelLayerIds(decodedStyle);
    final layerIds = detected.isEmpty
        ? MapStyleConfig.knownOpenFreeMapSettlementLabelLayerIds
        : detected.toSet();
    for (final layerId in layerIds) {
      try {
        await adapter.setLayerVisibility(layerId, false);
      } catch (_) {
        // Styles can omit individual settlement layers; this is non-fatal.
      }
    }
  }

  Future<Map<String, dynamic>?> _loadDecodedStyleJson() async {
    final adapter = _adapter;
    if (adapter == null) {
      _emitSetupNote(
        const AppMapSetupNote(
          code: AppMapSetupNoteCode.controllerUnavailable,
          message:
              'PASS WITH NOTES: map style setup skipped because the '
              'MapLibre controller is unavailable.',
        ),
      );
      return null;
    }

    // Inspect the same app-owned document passed to setStyle. The iOS
    // MapLibre implementation does not return JSON from getStyle().
    final rawStyle = await _getStyleJson(widget.resolvedStyleString);
    if (rawStyle == null) return null;
    return _decodeStyleJson(rawStyle);
  }

  Future<String?> _getStyleJson(String styleAsset) async {
    try {
      final rawStyle = await rootBundle.loadString(styleAsset);
      if (rawStyle.trim().isEmpty) {
        _emitSetupNote(
          const AppMapSetupNote(
            code: AppMapSetupNoteCode.styleInspectionFailed,
            message:
                'PASS WITH NOTES: map style setup skipped because the '
                'loaded style JSON is unavailable.',
          ),
        );
        return null;
      }
      return rawStyle;
    } catch (error) {
      _emitSetupNote(
        AppMapSetupNote(
          code: AppMapSetupNoteCode.styleInspectionFailed,
          message:
              'PASS WITH NOTES: map style setup skipped because style '
              'inspection failed: $error',
        ),
      );
      return null;
    }
  }

  Map<String, dynamic>? _decodeStyleJson(String rawStyle) {
    try {
      final decoded = jsonDecode(rawStyle);
      if (decoded is Map<String, dynamic>) return decoded;
      _emitInvalidStyleNote('decoded style JSON is not an object.');
    } catch (error) {
      _emitInvalidStyleNote(error.toString());
    }
    return null;
  }

  void _emitInvalidStyleNote(String detail) {
    _emitSetupNote(
      AppMapSetupNote(
        code: AppMapSetupNoteCode.styleJsonInvalid,
        message:
            'PASS WITH NOTES: map style setup skipped because style JSON '
            'could not be decoded: $detail',
      ),
    );
  }

  void _emitSetupNote(AppMapSetupNote note) {
    widget.onSetupNote?.call(note);
  }

  bool _styleHasOpenMapTilesPoiSource(Map<String, dynamic> decodedStyle) {
    final sources = decodedStyle['sources'];
    if (sources is! Map ||
        !sources.containsKey(MapStyleConfig.openMapTilesSourceId)) {
      return false;
    }

    final layers = decodedStyle['layers'];
    if (layers is! List) return false;
    return layers.any((layer) {
      if (layer is! Map) return false;
      return layer['source'] == MapStyleConfig.openMapTilesSourceId &&
          layer['source-layer'] == MapStyleConfig.openMapTilesPoiSourceLayer;
    });
  }

  Future<Set<String>?> _readLayerIdsForBasePoiCompanion(
    MapLibreAdapter adapter,
  ) async {
    try {
      return (await adapter.getLayerIds()).whereType<String>().toSet();
    } catch (error) {
      _emitSetupNote(
        AppMapSetupNote(
          code: AppMapSetupNoteCode.basePoiCompanionLayerUnavailable,
          message:
              'PASS WITH NOTES: base POI companion setup skipped because '
              'MapLibre layer ids could not be read: $error',
        ),
      );
      return null;
    }
  }

  String? _basePoiCompanionInsertionAnchorFor(Set<String> layerIds) {
    if (layerIds.contains(MapStyleConfig.roadLabelAnchorLayerId)) {
      return MapStyleConfig.roadLabelAnchorLayerId;
    }
    if (layerIds.contains(MapStyleConfig.fallbackLabelAnchorLayerId)) {
      return MapStyleConfig.fallbackLabelAnchorLayerId;
    }
    return null;
  }

  mgl.SymbolLayerProperties _basePoiCompanionSymbolProperties() {
    return mgl.SymbolLayerProperties(
      textFont: const <String>['Noto Sans Regular'],
      textField: MapStyleConfig.localizedLabelExpressionFor(
        widget.basePoiLabelLocale,
      ),
      symbolSortKey: const <Object>['get', 'rank'],
      symbolZOrder: 'auto',
      textAllowOverlap: MapCollisionPolicy.providerPoi.textAllowOverlap,
      iconAllowOverlap: MapCollisionPolicy.providerPoi.iconAllowOverlap,
      textIgnorePlacement: MapCollisionPolicy.providerPoi.textIgnorePlacement,
      iconIgnorePlacement: MapCollisionPolicy.providerPoi.iconIgnorePlacement,
      textOptional: true,
      textVariableAnchor: const <String>[
        'top',
        'bottom',
        'right',
        'left',
        'top-right',
        'top-left',
        'bottom-right',
        'bottom-left',
      ],
      textJustify: 'auto',
      textRadialOffset: 0.86,
      textPadding: 3,
      textSize: const <Object>[
        'interpolate',
        <Object>['linear'],
        <Object>['zoom'],
        12.0,
        10.8,
        15.0,
        12.2,
        17.0,
        12.8,
      ],
      textMaxWidth: 14,
      textColor: widget.theme == MapTheme.dark ? '#DCE8EA' : '#40545A',
      textHaloColor: widget.theme == MapTheme.dark ? '#0B1518' : '#FFFFFF',
      textHaloWidth: 1.2,
      textHaloBlur: 0.2,
    );
  }
}

const List<Object> _basePoiCompanionNamedFilter = <Object>[
  'any',
  <Object>['has', 'name'],
  <Object>['has', 'name_en'],
  <Object>['has', 'name:en'],
];

const List<Object> _basePoiCompanionRankExpression = <Object>['get', 'rank'];

const List<_BasePoiCompanionLayerDefinition> _basePoiCompanionLayerDefinitions =
    <_BasePoiCompanionLayerDefinition>[
      _BasePoiCompanionLayerDefinition(
        layerId: MapStyleConfig.basePoiCompanionPriorityLayerId,
        minZoom: 12.0,
        maxZoom: 24.0,
        filter: <Object>[
          'all',
          _basePoiCompanionNamedFilter,
          <Object>['has', 'rank'],
          <Object>['<=', _basePoiCompanionRankExpression, 6],
        ],
      ),
      _BasePoiCompanionLayerDefinition(
        layerId: MapStyleConfig.basePoiCompanionLocalLayerId,
        minZoom: 14.5,
        maxZoom: 24.0,
        filter: <Object>[
          'all',
          _basePoiCompanionNamedFilter,
          <Object>['has', 'rank'],
          <Object>['>', _basePoiCompanionRankExpression, 6],
          <Object>['<', _basePoiCompanionRankExpression, 20],
        ],
      ),
      _BasePoiCompanionLayerDefinition(
        layerId: MapStyleConfig.basePoiCompanionDenseLayerId,
        minZoom: 16.5,
        maxZoom: 24.0,
        filter: <Object>[
          'all',
          _basePoiCompanionNamedFilter,
          <Object>['has', 'rank'],
          <Object>['>=', _basePoiCompanionRankExpression, 20],
        ],
      ),
    ];

class _BasePoiCompanionLayerDefinition {
  final String layerId;
  final double minZoom;
  final double maxZoom;
  final List<Object> filter;

  const _BasePoiCompanionLayerDefinition({
    required this.layerId,
    required this.minZoom,
    required this.maxZoom,
    required this.filter,
  });
}
