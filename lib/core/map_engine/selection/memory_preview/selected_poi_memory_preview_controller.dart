import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../../../app/design/app_component_motion_specs.dart';
import '../../runtime/map_runtime.dart';
import 'selected_poi_memory_preview_models.dart';
import 'selected_poi_memory_preview_positioner.dart';
import 'selected_poi_memory_preview_repository.dart';

typedef SelectedPoiPreviewProject =
    Future<Offset?> Function(
      double latitude,
      double longitude,
      MapRuntimeLease lease,
      double devicePixelRatio,
    );
typedef SelectedPoiPreviewPrepareImage =
    Future<bool> Function(SelectedPoiMemoryPreviewData data, int targetPixels);
typedef SelectedPoiPreviewRequestTopCorrection =
    Future<bool> Function(Offset logicalScrollDelta);

class SelectedPoiMemoryPreviewController extends ChangeNotifier {
  SelectedPoiMemoryPreviewController({
    required SelectedPoiMemoryPreviewRepository repository,
    required SelectedPoiPreviewProject project,
    required SelectedPoiPreviewPrepareImage prepareImage,
    required SelectedPoiPreviewRequestTopCorrection requestTopCorrection,
    this.surface = 'city',
  }) : _repository = repository,
       _project = project,
       _prepareImage = prepareImage,
       _requestTopCorrection = requestTopCorrection;

  final SelectedPoiMemoryPreviewRepository _repository;
  final SelectedPoiPreviewProject _project;
  final SelectedPoiPreviewPrepareImage _prepareImage;
  final SelectedPoiPreviewRequestTopCorrection _requestTopCorrection;
  final String surface;
  SelectedPoiMemoryPreviewState _state = const SelectedPoiMemoryPreviewState();
  int _requestGeneration = 0;
  String? _selectedPoiId;
  String? _selectedPoiName;
  double? _latitude;
  double? _longitude;
  MapRuntimeLease? _lease;
  MapPreviewCoordinateSpace? _coordinateSpace;
  MapOverlayOcclusionModel _occlusionModel = const MapOverlayOcclusionModel(
    overlayViewport: Rect.zero,
  );
  double _devicePixelRatio = 1;
  bool _cameraStable = false;
  bool _foreground = true;
  bool _disposed = false;
  Timer? _dismissTimer;
  int projectionCount = 0;
  int staleRequestDiscarded = 0;
  int gestureHideCount = 0;
  int thumbnailPrepared = 0;
  int thumbnailPrepareFailed = 0;
  int? selectionToReadyMs;

  SelectedPoiMemoryPreviewState get state => _state;

  Map<String, num> get debugTelemetry => <String, num>{
    'memoryPreviewSelectionToReadyMs': selectionToReadyMs ?? -1,
    'memoryPreviewThumbnailPrepared': thumbnailPrepared,
    'memoryPreviewThumbnailPrepareFailed': thumbnailPrepareFailed,
    'memoryPreviewStaleRequestDiscarded': staleRequestDiscarded,
    'memoryPreviewProjectionCount': projectionCount,
    'memoryPreviewGestureHideCount': gestureHideCount,
  };

  void updateEnvironment({
    Rect? usableViewport,
    MapPreviewCoordinateSpace? coordinateSpace,
    MapOverlayOcclusionModel? occlusionModel,
    required double devicePixelRatio,
  }) {
    final fallbackViewport = usableViewport ?? Rect.zero;
    final nextCoordinates =
        coordinateSpace ??
        MapPreviewCoordinateSpace(
          mapRectInGlobal: fallbackViewport,
          overlayRectInGlobal: fallbackViewport,
        );
    final nextOcclusion =
        occlusionModel ??
        MapOverlayOcclusionModel(overlayViewport: fallbackViewport);
    final changed =
        nextCoordinates.mapRectInGlobal != _coordinateSpace?.mapRectInGlobal ||
        nextCoordinates.overlayRectInGlobal !=
            _coordinateSpace?.overlayRectInGlobal ||
        nextOcclusion.overlayViewport != _occlusionModel.overlayViewport ||
        !listEquals(nextOcclusion.occlusions, _occlusionModel.occlusions);
    _coordinateSpace = nextCoordinates;
    _occlusionModel = nextOcclusion;
    _devicePixelRatio = devicePixelRatio;
    if (changed && _state.data != null && _cameraStable && _foreground) {
      unawaited(_anchorAndShow(reappear: true));
    }
  }

  void select({
    required String poiStableId,
    required String poiName,
    required double latitude,
    required double longitude,
    required MapRuntimeLease lease,
    required bool cameraStable,
    int mediaRevision = 0,
  }) {
    final generation = ++_requestGeneration;
    final readyStopwatch = Stopwatch()..start();
    _dismissTimer?.cancel();
    final switchBarrier = _state.canRender
        ? Future<void>.delayed(AppComponentMotionSpecs.mapPreviewDismiss)
        : Future<void>.value();
    _selectedPoiId = poiStableId;
    _selectedPoiName = poiName;
    _latitude = latitude;
    _longitude = longitude;
    _lease = lease;
    _cameraStable = cameraStable;
    _state = SelectedPoiMemoryPreviewState(
      data: _state.data,
      placement: _state.placement,
      motion: SelectedPoiMemoryPreviewMotion.dismiss,
    );
    notifyListeners();
    unawaited(
      _load(
        generation,
        poiStableId,
        poiName,
        lease,
        switchBarrier,
        readyStopwatch,
        mediaRevision,
      ),
    );
  }

  Future<void> _load(
    int generation,
    String poiStableId,
    String poiName,
    MapRuntimeLease lease,
    Future<void> switchBarrier,
    Stopwatch readyStopwatch,
    int mediaRevision,
  ) async {
    try {
      final data = await _repository.load(
        poiStableId: poiStableId,
        poiName: poiName,
        mediaRevision: mediaRevision,
      );
      await switchBarrier;
      if (!_isCurrent(generation, poiStableId, lease)) {
        staleRequestDiscarded++;
        return;
      }
      if (data == null) {
        _retireCurrentPreview();
        return;
      }
      final prepared = await _prepareImage(
        data,
        data.targetDecodeLongSide(_devicePixelRatio),
      );
      if (!_isCurrent(generation, poiStableId, lease)) {
        staleRequestDiscarded++;
        return;
      }
      if (!prepared) {
        thumbnailPrepareFailed++;
        _retireCurrentPreview();
        return;
      }
      thumbnailPrepared++;
      readyStopwatch.stop();
      selectionToReadyMs = readyStopwatch.elapsedMilliseconds;
      _state = SelectedPoiMemoryPreviewState(data: data);
      notifyListeners();
      if (_cameraStable && _foreground) await _anchorAndShow();
    } catch (_) {
      // Enhancement-only: normal native selection remains authoritative.
      if (_isCurrent(generation, poiStableId, lease)) {
        thumbnailPrepareFailed++;
        _retireCurrentPreview();
      }
    }
  }

  void _retireCurrentPreview() {
    _state = const SelectedPoiMemoryPreviewState();
    notifyListeners();
  }

  void clear() {
    _requestGeneration++;
    _selectedPoiId = null;
    _selectedPoiName = null;
    _latitude = null;
    _longitude = null;
    _lease = null;
    _cameraStable = false;
    _dismissTimer?.cancel();
    final retired = _state;
    _state = SelectedPoiMemoryPreviewState(
      data: retired.data,
      placement: retired.placement,
      motion: SelectedPoiMemoryPreviewMotion.dismiss,
    );
    notifyListeners();
    _dismissTimer = Timer(AppComponentMotionSpecs.mapPreviewDismiss, () {
      if (_disposed || _selectedPoiId != null) return;
      _state = const SelectedPoiMemoryPreviewState();
      notifyListeners();
    });
  }

  void refreshSelected({required int mediaRevision}) {
    final id = _selectedPoiId;
    final data = _state.data;
    final latitude = _latitude;
    final longitude = _longitude;
    final lease = _lease;
    if (id == null || latitude == null || longitude == null || lease == null) {
      return;
    }
    select(
      poiStableId: id,
      poiName: _selectedPoiName ?? data?.poiName ?? id,
      latitude: latitude,
      longitude: longitude,
      lease: lease,
      cameraStable: _cameraStable,
      mediaRevision: mediaRevision,
    );
  }

  void onCameraGestureStarted() {
    _cameraStable = false;
    gestureHideCount++;
    if (!_state.canRender && !_state.visible) return;
    _state = SelectedPoiMemoryPreviewState(
      data: _state.data,
      placement: _state.placement,
      motion: SelectedPoiMemoryPreviewMotion.gestureHide,
    );
    notifyListeners();
  }

  Future<void> onCameraSettled() async {
    _cameraStable = true;
    if (_foreground && _state.data != null) {
      await _anchorAndShow(reappear: true);
    }
  }

  void onBackground() {
    _foreground = false;
    _cameraStable = false;
    if (_state.visible) {
      _state = SelectedPoiMemoryPreviewState(
        data: _state.data,
        placement: _state.placement,
        motion: SelectedPoiMemoryPreviewMotion.gestureHide,
      );
      notifyListeners();
    }
  }

  void onResume() {
    _foreground = true;
    // Old absolute coordinates are deliberately not restored. The existing
    // camera trailing-idle signal will call onCameraSettled and project once.
  }

  Future<void> _anchorAndShow({bool reappear = false}) async {
    final data = _state.data;
    final lease = _lease;
    final latitude = _latitude;
    final longitude = _longitude;
    final selectedId = _selectedPoiId;
    final generation = _requestGeneration;
    final coordinateSpace = _coordinateSpace;
    if (data == null ||
        lease == null ||
        latitude == null ||
        longitude == null ||
        selectedId == null ||
        coordinateSpace == null ||
        _occlusionModel.overlayViewport == Rect.zero ||
        !_cameraStable ||
        !_foreground) {
      return;
    }
    projectionCount++;
    final mapLocalAnchor = await _project(
      latitude,
      longitude,
      lease,
      _devicePixelRatio,
    );
    if (mapLocalAnchor == null || !_isCurrent(generation, selectedId, lease)) {
      return;
    }
    final anchor = coordinateSpace.mapLocalToOverlayLocal(mapLocalAnchor);
    var placement = SelectedPoiMemoryPreviewPositioner.position(
      markerAnchor: anchor,
      cardSize: data.cardSize,
      occlusionModel: _occlusionModel,
    );
    if (placement == null || !_isCurrent(generation, selectedId, lease)) return;
    if (SelectedPoiMemoryPreviewPositioner.allowsSemanticTopCorrection(
      correction: placement.requiredTopCorrection,
      usableViewportHeight: _occlusionModel.overlayViewport.height,
    )) {
      _cameraStable = false;
      final accepted = await _requestTopCorrection(
        Offset(0, -placement.requiredTopCorrection),
      );
      if (accepted) return;
      _cameraStable = true;
      placement = SelectedPoiMemoryPreviewPositioner.position(
        markerAnchor: anchor,
        cardSize: data.cardSize,
        occlusionModel: _occlusionModel,
        allowTopCorrection: false,
      );
      if (placement == null) return;
    }
    _state = SelectedPoiMemoryPreviewState(
      data: data,
      placement: placement,
      visible: true,
      interactive: true,
      motion: reappear
          ? SelectedPoiMemoryPreviewMotion.reappear
          : SelectedPoiMemoryPreviewMotion.initial,
    );
    if (kDebugMode) {
      debugPrint(
        '[MemoryPreviewGeometry] surface=$surface selectedPoiId=$selectedId '
        'devicePixelRatio=$_devicePixelRatio '
        'mapLocalPoint=$mapLocalAnchor overlayLocalPoint=$anchor '
        'usableViewport=${_occlusionModel.overlayViewport} '
        'occlusions=${_occlusionModel.occlusions.map((value) => '${value.kind.name}:${value.rect}').join('|')} '
        'cardRect=${placement.cardRect} tailPoint=${placement.tailTip} '
        'markerPoint=${placement.markerAnchor} placementMode=${placement.side.name} '
        'cameraCorrectionPx=${placement.requiredTopCorrection}',
      );
    }
    notifyListeners();
  }

  bool _isCurrent(int generation, String poiStableId, MapRuntimeLease lease) =>
      !_disposed &&
      generation == _requestGeneration &&
      poiStableId == _selectedPoiId &&
      _lease?.ownerGeneration == lease.ownerGeneration &&
      _lease?.styleGeneration == lease.styleGeneration &&
      _lease?.sceneGeneration == lease.sceneGeneration;

  @override
  void dispose() {
    _disposed = true;
    _requestGeneration++;
    _dismissTimer?.cancel();
    super.dispose();
  }
}
