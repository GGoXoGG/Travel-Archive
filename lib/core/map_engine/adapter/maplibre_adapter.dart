import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../camera/map_camera_intent.dart';

enum MapProjectionPlatform { android, ios, web, other }

abstract final class MapProjectionCoordinates {
  static MapProjectionPlatform get currentPlatform {
    if (kIsWeb) return MapProjectionPlatform.web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => MapProjectionPlatform.android,
      TargetPlatform.iOS => MapProjectionPlatform.ios,
      _ => MapProjectionPlatform.other,
    };
  }

  /// MapLibre Android exposes native `PointF` physical pixels. UIKit and web
  /// expose points/CSS pixels, already matching Flutter logical units.
  static Offset nativeScreenPointToFlutterLogical({
    required Point<num> nativePoint,
    required double devicePixelRatio,
    required MapProjectionPlatform platform,
  }) {
    final scale = platform == MapProjectionPlatform.android
        ? _validDevicePixelRatio(devicePixelRatio)
        : 1.0;
    return Offset(nativePoint.x / scale, nativePoint.y / scale);
  }

  static Point<double> flutterLogicalToNativeScreenPoint({
    required Offset logicalPoint,
    required double devicePixelRatio,
    required MapProjectionPlatform platform,
  }) {
    final scale = platform == MapProjectionPlatform.android
        ? _validDevicePixelRatio(devicePixelRatio)
        : 1.0;
    return Point<double>(logicalPoint.dx * scale, logicalPoint.dy * scale);
  }

  static double _validDevicePixelRatio(double value) =>
      value.isFinite && value > 0 ? value : 1;
}

/// Narrow plugin boundary for native MapLibre operations.
///
/// Higher-level map runtime/surface code should depend on this adapter rather
/// than issuing controller commands directly. Source/layer installation is
/// already abstracted by [MapLibreNativeAnnotationLayerController]; this
/// adapter closes the corresponding camera/style/query boundary incrementally.
class MapLibreAdapter {
  // Scoped adapters share one native controller. Publish successful inset
  // changes to its widget so ornaments can stay anchored independently.
  static final _contentInsets = Expando<ValueNotifier<EdgeInsets?>>();

  ValueNotifier<EdgeInsets?> get _contentInsetsNotifier =>
      _contentInsets[controller] ??= ValueNotifier<EdgeInsets?>(null);

  ValueListenable<EdgeInsets?> get contentInsets => _contentInsetsNotifier;

  final mgl.MapLibreMapController controller;
  final bool Function()? _commandIsCurrent;

  const MapLibreAdapter(this.controller, {bool Function()? commandIsCurrent})
    : _commandIsCurrent = commandIsCurrent;

  bool get isAvailable =>
      !controller.isDisposed && (_commandIsCurrent?.call() ?? true);

  /// Creates a command-scoped view of this adapter. A runtime generation
  /// change immediately makes every subsequent plugin operation unavailable,
  /// even if it occurs inside a multi-step async command that already started.
  MapLibreAdapter scoped(bool Function() commandIsCurrent) =>
      MapLibreAdapter(controller, commandIsCurrent: commandIsCurrent);

  Future<void> moveCamera(mgl.CameraUpdate update) {
    if (!isAvailable) return Future<void>.value();
    return controller.moveCamera(update);
  }

  Future<void> animateCamera(mgl.CameraUpdate update, {Duration? duration}) {
    if (!isAvailable) return Future<void>.value();
    return controller.animateCamera(update, duration: duration);
  }

  Future<mgl.CameraPosition?> queryCameraPosition() {
    if (!isAvailable) return Future<mgl.CameraPosition?>.value();
    return controller.queryCameraPosition();
  }

  Future<mgl.LatLngBounds> getVisibleRegion() {
    if (!isAvailable) {
      return Future<mgl.LatLngBounds>.error(
        const MapLibreAdapterUnavailableException(),
      );
    }
    return controller.getVisibleRegion();
  }

  Future<void> updateContentInsets(EdgeInsets insets, bool animated) async {
    if (!isAvailable) return;
    await controller.updateContentInsets(insets, animated);
    if (isAvailable) _contentInsetsNotifier.value = insets;
  }

  Future<void> applyCameraSnapshot(MapCameraSnapshot snapshot) async {
    if (!isAvailable) return;
    final insets = snapshot.insets.sanitized();
    await updateContentInsets(
      EdgeInsets.fromLTRB(insets.left, insets.top, insets.right, insets.bottom),
      false,
    );
    if (!isAvailable) return;
    await moveCamera(
      mgl.CameraUpdate.newCameraPosition(
        mgl.CameraPosition(
          target: mgl.LatLng(
            snapshot.center.latitude,
            snapshot.center.longitude,
          ),
          zoom: snapshot.zoom,
          tilt: snapshot.pitch,
          bearing: snapshot.bearing,
        ),
      ),
    );
  }

  Future<List<dynamic>> queryRenderedFeatures(
    Point<double> point,
    List<String> layerIds,
    Object? filter,
  ) {
    if (!isAvailable) return Future<List<dynamic>>.value(const <dynamic>[]);
    return controller.queryRenderedFeatures(
      point,
      layerIds,
      filter as List<Object>?,
    );
  }

  Future<List<dynamic>> queryRenderedFeaturesInRect(
    Rect rect,
    List<String> layerIds,
    Object? filter,
  ) {
    if (!isAvailable) return Future<List<dynamic>>.value(const <dynamic>[]);
    return controller.queryRenderedFeaturesInRect(
      rect,
      layerIds,
      filter as String?,
    );
  }

  Future<Point<double>> toScreenLocation(mgl.LatLng coordinates) async {
    if (!isAvailable) {
      return Future<Point<double>>.error(
        const MapLibreAdapterUnavailableException(),
      );
    }
    final point = await controller.toScreenLocation(coordinates);
    return Point<double>(point.x.toDouble(), point.y.toDouble());
  }

  Future<Offset> projectToFlutterLogicalOffset(
    mgl.LatLng coordinates, {
    required double devicePixelRatio,
    MapProjectionPlatform? platform,
  }) async {
    final nativePoint = await toScreenLocation(coordinates);
    final logical = MapProjectionCoordinates.nativeScreenPointToFlutterLogical(
      nativePoint: nativePoint,
      devicePixelRatio: devicePixelRatio,
      platform: platform ?? MapProjectionCoordinates.currentPlatform,
    );
    if (kDebugMode) {
      debugPrint(
        '[MapProjection] rawNativeScreenPoint=$nativePoint '
        'devicePixelRatio=$devicePixelRatio normalizedLogicalPoint=$logical '
        'platform=${(platform ?? MapProjectionCoordinates.currentPlatform).name}',
      );
    }
    return logical;
  }

  Future<mgl.LatLng> flutterLogicalOffsetToLatLng(
    Offset logicalPoint, {
    required double devicePixelRatio,
    MapProjectionPlatform? platform,
  }) {
    if (!isAvailable) {
      return Future<mgl.LatLng>.error(
        const MapLibreAdapterUnavailableException(),
      );
    }
    final nativePoint =
        MapProjectionCoordinates.flutterLogicalToNativeScreenPoint(
          logicalPoint: logicalPoint,
          devicePixelRatio: devicePixelRatio,
          platform: platform ?? MapProjectionCoordinates.currentPlatform,
        );
    return controller.toLatLng(nativePoint);
  }

  Future<void> setLayerVisibility(String layerId, bool visible) {
    if (!isAvailable) return Future<void>.value();
    return controller.setLayerVisibility(layerId, visible);
  }

  Future<List<mgl.Circle>> addCircles(List<mgl.CircleOptions> options) {
    if (!isAvailable) {
      return Future<List<mgl.Circle>>.value(const <mgl.Circle>[]);
    }
    return controller.addCircles(options);
  }

  Future<void> removeCircles(List<mgl.Circle> circles) {
    if (!isAvailable || circles.isEmpty) return Future<void>.value();
    return controller.removeCircles(circles);
  }

  Future<void> setStyle(String style) {
    if (!isAvailable) return Future<void>.value();
    return controller.setStyle(style);
  }

  Future<String?> getStyle() {
    if (!isAvailable) return Future<String?>.value();
    return controller.getStyle();
  }

  Future<List<dynamic>> getLayerIds() {
    if (!isAvailable) return Future<List<dynamic>>.value(const <dynamic>[]);
    return controller.getLayerIds();
  }

  Future<void> removeLayer(String layerId) {
    if (!isAvailable) return Future<void>.value();
    return controller.removeLayer(layerId);
  }

  Future<void> addGeoJsonSource(
    String sourceId,
    Map<String, dynamic> data, {
    String? promoteId,
  }) {
    if (!isAvailable) return Future<void>.value();
    return controller.addGeoJsonSource(sourceId, data, promoteId: promoteId);
  }

  Future<void> setGeoJsonSource(String sourceId, Map<String, dynamic> data) {
    if (!isAvailable) return Future<void>.value();
    return controller.setGeoJsonSource(sourceId, data);
  }

  Future<void> removeSource(String sourceId) {
    if (!isAvailable) return Future<void>.value();
    return controller.removeSource(sourceId);
  }

  Future<void> addSymbolLayer(
    String sourceId,
    String layerId,
    mgl.SymbolLayerProperties properties, {
    String? belowLayerId,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    dynamic filter,
    bool enableInteraction = true,
  }) {
    if (!isAvailable) return Future<void>.value();
    return controller.addSymbolLayer(
      sourceId,
      layerId,
      properties,
      belowLayerId: belowLayerId,
      sourceLayer: sourceLayer,
      minzoom: minzoom,
      maxzoom: maxzoom,
      filter: filter,
      enableInteraction: enableInteraction,
    );
  }

  Future<void> setMaximumFps(int fps) {
    if (!isAvailable) return Future<void>.value();
    return controller.setMaximumFps(fps);
  }

  Future<void> setMapLanguage(String language) {
    if (!isAvailable) return Future<void>.value();
    return controller.setMapLanguage(language);
  }

  Future<void> updateMyLocationTrackingMode(mgl.MyLocationTrackingMode mode) {
    if (!isAvailable) return Future<void>.value();
    return controller.updateMyLocationTrackingMode(mode);
  }

  Future<void> updateManualLocation(mgl.ManualLocationUpdate update) {
    if (!isAvailable) return Future<void>.value();
    return controller.updateManualLocation(update);
  }

  Future<void> addImage(String imageId, Uint8List bytes, {bool sdf = false}) {
    if (!isAvailable) return Future<void>.value();
    return controller.addImage(imageId, bytes, sdf);
  }

  Future<double> getClusterExpansionZoom(String sourceId, int clusterId) async {
    if (!isAvailable) {
      throw const MapLibreAdapterUnavailableException();
    }
    final zoom = await controller.getClusterExpansionZoom(sourceId, clusterId);
    return zoom.toDouble();
  }

  Future<void> pauseMap() {
    if (!isAvailable) return Future<void>.value();
    return controller.pauseMap();
  }

  Future<void> resumeMap() {
    if (!isAvailable) return Future<void>.value();
    return controller.resumeMap();
  }
}

/// Internal sentinel used when a command-scoped adapter has become stale
/// before an operation that cannot return a neutral value. MapRuntime converts
/// this to a discarded result when the lease is no longer current.
class MapLibreAdapterUnavailableException implements Exception {
  const MapLibreAdapterUnavailableException();
}
