import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../core/services/gallery_service.dart';
import '../../../core/media/photo_image_policy.dart';
import '../../../core/media/photo_viewer_zoom_policy.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/gallery_providers.dart';
import 'gallery_viewer_contract.dart';

class GalleryViewerScreen extends ConsumerStatefulWidget {
  final String photoId;

  /// An optional, ordered viewer universe. When supplied, horizontal paging
  /// remains inside this explicit photo set instead of the global gallery.
  final List<String> scopedPhotoIds;
  final List<PhotoViewerItem> externalPhotos;
  final int initialExternalIndex;
  final bool coordinatesSourceRestore;

  const GalleryViewerScreen({
    super.key,
    required this.photoId,
    this.scopedPhotoIds = const <String>[],
    this.externalPhotos = const <PhotoViewerItem>[],
    this.initialExternalIndex = 0,
    this.coordinatesSourceRestore = false,
  });

  @override
  ConsumerState<GalleryViewerScreen> createState() =>
      _GalleryViewerScreenState();
}

class _GalleryViewerScreenState extends ConsumerState<GalleryViewerScreen>
    with SingleTickerProviderStateMixin {
  static const _sourceRestoreTimeout = Duration(milliseconds: 280);

  late final PageController _pageController;
  late final AnimationController _dismissController;
  late int _currentIndex;
  late String _currentPhotoId;
  bool _infoVisible = false;
  bool _isLoadingTargetPhoto = false;
  bool _didAttemptTargetPhotoLoad = false;
  bool _isDismissing = false;
  bool _didScheduleInitialPreload = false;
  final Set<String> _originalQualityRequested = <String>{};
  final Map<String, String> _externalHighDefinitionPaths = <String, String>{};
  final Set<String> _externalHighDefinitionLoading = <String>{};
  final Set<String> _scheduledDecodePreloads = <String>{};
  late final List<String> _scopedPhotoIds;
  late final List<GalleryPhoto> _externalGalleryPhotos;
  late final Map<String, PhotoViewerItem> _externalPhotoById;
  final Map<String, GalleryPhoto> _loadedScopedPhotos =
      <String, GalleryPhoto>{};
  bool _isLoadingScopedPhotos = false;
  GalleryPhoto? _targetPhoto;
  PhotoViewScaleState _photoScaleState = PhotoViewScaleState.initial;
  final Set<int> _activePointers = <int>{};
  int? _dismissPointer;
  Offset? _dismissOrigin;
  VelocityTracker? _dismissVelocityTracker;
  bool _dismissDragAccepted = false;
  bool _dismissDragRejected = false;

  @override
  void initState() {
    super.initState();
    _externalPhotoById = {
      for (final photo in widget.externalPhotos)
        if (photo.id.trim().isNotEmpty) photo.id: photo,
    };
    _externalGalleryPhotos = _externalPhotoById.values
        .map(_galleryPhotoFromExternal)
        .toList(growable: false);
    _scopedPhotoIds = _normalizedScopedPhotoIds(
      widget.scopedPhotoIds,
      selectedPhotoId: widget.photoId,
    );
    final initialPhotos = ref.read(galleryPhotosProvider);
    final requestedIndex = _usesExternalPhotos
        ? _externalGalleryPhotos.isEmpty
              ? 0
              : widget.initialExternalIndex.clamp(
                  0,
                  _externalGalleryPhotos.length - 1,
                )
        : _hasScopedPhotos
        ? _scopedPhotoIds.indexOf(widget.photoId)
        : initialPhotos.indexWhere((photo) => photo.photoId == widget.photoId);
    _currentIndex = requestedIndex < 0 ? 0 : requestedIndex;
    _currentPhotoId = _usesExternalPhotos && _externalGalleryPhotos.isNotEmpty
        ? _externalGalleryPhotos[_currentIndex].photoId
        : widget.photoId;
    _pageController = PageController(initialPage: _currentIndex);
    _dismissController = AnimationController(
      vsync: this,
      duration: AppMotion.spatialBackCancel,
      value: 0,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_hasScopedPhotos && !_usesExternalPhotos) {
        unawaited(_loadScopedPhotos());
      }
      if (widget.coordinatesSourceRestore) {
        final link = ref.read(galleryViewerLinkProvider);
        if (!link.isOpen || link.activePhotoId != _currentPhotoId) {
          ref.read(galleryViewerLinkProvider.notifier).open(_currentPhotoId);
        }
      }
    });
  }

  @override
  void dispose() {
    _dismissController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  double? _imageLoadProgress(ImageChunkEvent? event) {
    final total = event?.expectedTotalBytes;
    if (event == null || total == null || total <= 0) return null;
    return (event.cumulativeBytesLoaded / total).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final reduceMotion = AppMotion.reduceMotionOf(context);
    final pagedPhotos = ref.watch(galleryPhotosProvider);
    final paginationState = ref.watch(galleryPaginationProvider);
    final viewerLink = ref.watch(galleryViewerLinkProvider);
    final targetIndexInPage = _hasScopedPhotos || _usesExternalPhotos
        ? -1
        : pagedPhotos.indexWhere((photo) => photo.photoId == widget.photoId);
    if (!_hasScopedPhotos &&
        !_usesExternalPhotos &&
        targetIndexInPage < 0 &&
        !_didAttemptTargetPhotoLoad &&
        !paginationState.isInitialLoading) {
      _scheduleTargetPhotoLoad();
    }

    final photos = _usesExternalPhotos
        ? _externalGalleryPhotos
        : _hasScopedPhotos
        ? _photosInScope(pagedPhotos)
        : targetIndexInPage >= 0
        ? pagedPhotos
        : [
            ?_targetPhoto,
            for (final photo in pagedPhotos)
              if (photo.photoId != widget.photoId) photo,
          ];

    if (!_usesExternalPhotos &&
        photos.isEmpty &&
        (paginationState.isInitialLoading ||
            _isLoadingTargetPhoto ||
            _isLoadingScopedPhotos)) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: _ViewerLoadingState(label: context.l10n.commonLoading),
      );
    }

    final initialIndex = _usesExternalPhotos
        ? photos.isEmpty
              ? -1
              : _currentIndex
        : photos.indexWhere((photo) => photo.photoId == widget.photoId);
    if (initialIndex < 0 && _isLoadingTargetPhoto) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: _ViewerLoadingState(label: context.l10n.commonLoading),
      );
    }
    if (initialIndex < 0) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _ViewerChromeButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: () =>
                        _requestDismiss(reduceMotion: reduceMotion),
                  ),
                ),
                const Spacer(),
                EditorialCard(
                  elevated: false,
                  backgroundColor: colors.surfaceGlassLike,
                  child: Text(
                    context.l10n.galleryViewerNotFound,
                    textAlign: TextAlign.center,
                    style: AppTypography.body(colors.textPrimary),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      );
    }

    final currentIndex = _synchronizeSelection(photos, initialIndex);
    final currentPhoto = photos[currentIndex];
    final l10n = context.l10n;
    _scheduleInitialPreload(photos, currentIndex);

    return PopScope(
      canPop:
          !_infoVisible &&
          !_isDismissing &&
          (!widget.coordinatesSourceRestore ||
              viewerLink.sourceReadyPhotoId == currentPhoto.photoId),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_infoVisible) {
          setState(() => _infoVisible = false);
          return;
        }
        unawaited(_requestDismiss(reduceMotion: reduceMotion));
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: AnimatedBuilder(
          animation: _dismissController,
          builder: (context, _) {
            final dismissProgress = reduceMotion
                ? 0.0
                : _dismissController.value;
            final viewport = MediaQuery.sizeOf(context);
            final translateY = dismissProgress * viewport.height * 0.22;
            final scale = 1 - dismissProgress * 0.08;
            final cornerRadius = dismissProgress * 24;

            return ColoredBox(
              color: Colors.black.withValues(alpha: 1 - dismissProgress * 0.46),
              child: Stack(
                children: [
                  Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (event) =>
                        _handlePointerDown(event, reduceMotion: reduceMotion),
                    onPointerMove: (event) => _handlePointerMove(
                      event,
                      viewportHeight: viewport.height,
                    ),
                    onPointerUp: (event) =>
                        _handlePointerEnd(event, reduceMotion: reduceMotion),
                    onPointerCancel: (event) => _handlePointerCancel(event),
                    child: Padding(
                      padding: EdgeInsets.only(
                        right:
                            _infoVisible &&
                                viewport.width >= 600 &&
                                viewport.height < 500
                            ? viewport.width * 0.46
                            : 0,
                      ),
                      child: Transform.translate(
                        key: const ValueKey('gallery-dismiss-surface'),
                        offset: Offset(0, translateY),
                        child: Transform.scale(
                          scale: scale,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(cornerRadius),
                            child: PhotoViewGallery.builder(
                              pageController: _pageController,
                              itemCount: photos.length,
                              scrollPhysics: const PageScrollPhysics(),
                              backgroundDecoration: const BoxDecoration(
                                color: Colors.black,
                              ),
                              loadingBuilder: (_, event) => _ViewerLoadingState(
                                label: l10n.commonLoading,
                                progress: _imageLoadProgress(event),
                                previewPath:
                                    photos[_currentIndex].thumbnailPath,
                              ),
                              scaleStateChangedCallback: (scaleState) {
                                _photoScaleState = scaleState;
                                if (scaleState != PhotoViewScaleState.initial) {
                                  final photo = photos[_currentIndex];
                                  if (!_usesExternalPhotos &&
                                      _originalQualityRequested.add(
                                        photo.photoId,
                                      )) {
                                    setState(() {});
                                  }
                                  _cancelDismissGesture();
                                }
                              },
                              onPageChanged: (index) {
                                final photoId = photos[index].photoId;
                                setState(() {
                                  _currentIndex = index;
                                  _currentPhotoId = photoId;
                                  _photoScaleState =
                                      PhotoViewScaleState.initial;
                                });
                                if (widget.coordinatesSourceRestore) {
                                  ref
                                      .read(galleryViewerLinkProvider.notifier)
                                      .select(photoId);
                                }
                                if (!_hasScopedPhotos && !_usesExternalPhotos) {
                                  ref
                                      .read(galleryPaginationProvider.notifier)
                                      .preloadAround(index);
                                }
                                _scheduleDecodePreload(photos, index);
                                _cancelDismissGesture();
                              },
                              builder: (context, index) {
                                final photo = photos[index];
                                return PhotoViewGalleryPageOptions(
                                  imageProvider:
                                      PhotoImagePolicy.viewerProvider(
                                        path: _displayPathFor(photo),
                                        requestOriginal:
                                            !_usesExternalPhotos &&
                                            _originalQualityRequested.contains(
                                              photo.photoId,
                                            ),
                                      ),
                                  errorBuilder: (_, _, _) => _ViewerMediaError(
                                    message: l10n.galleryViewerNotFound,
                                  ),
                                  initialScale:
                                      PhotoViewComputedScale.contained,
                                  minScale: PhotoViewComputedScale.contained,
                                  maxScale:
                                      PhotoViewComputedScale.contained *
                                      PhotoViewerZoomPolicy
                                          .maximumFitMultiplier,
                                  heroAttributes:
                                      reduceMotion ||
                                          index != currentIndex ||
                                          _heroTagFor(photo) == null
                                      ? null
                                      : PhotoViewHeroAttributes(
                                          tag: _heroTagFor(photo)!,
                                          transitionOnUserGestures: true,
                                          createRectTween: (begin, end) =>
                                              MaterialRectCenterArcTween(
                                                begin: begin,
                                                end: end,
                                              ),
                                        ),
                                  onTapUp: (context, details, controllerValue) {
                                    if (_dismissController.value > 0) return;
                                    if (!_usesExternalPhotos) {
                                      setState(
                                        () => _infoVisible = !_infoVisible,
                                      );
                                    }
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    ignoring: dismissProgress > 0,
                    child: Opacity(
                      opacity: (1 - dismissProgress * 2.2).clamp(0, 1),
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                          child: Row(
                            children: [
                              _ViewerChromeButton(
                                onPressed: () => _handleBackButton(
                                  reduceMotion: reduceMotion,
                                ),
                                icon: Icons.arrow_back_rounded,
                                tooltip: MaterialLocalizations.of(
                                  context,
                                ).backButtonTooltip,
                              ),
                              const Spacer(),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colors.surfaceGlassLike,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(color: colors.outlineSoft),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xs,
                                  ),
                                  child: Text(
                                    '${currentIndex + 1} / ${photos.length}',
                                    style: AppTypography.caption(
                                      colors.textPrimary,
                                    ).copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (_highDefinitionLoaderFor(currentPhoto) !=
                                  null) ...[
                                _ViewerHdButton(
                                  loading: _externalHighDefinitionLoading
                                      .contains(currentPhoto.photoId),
                                  loaded: _externalHighDefinitionPaths
                                      .containsKey(currentPhoto.photoId),
                                  onPressed: () => unawaited(
                                    _loadHighDefinition(currentPhoto),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                              ],
                              _ViewerChromeButton(
                                onPressed: () => _showPhotoInfo(currentPhoto),
                                icon: _infoVisible
                                    ? Icons.info_rounded
                                    : Icons.info_outline_rounded,
                                tooltip: l10n.galleryViewerInfo,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!_usesExternalPhotos)
                    _GalleryInfoPanel(
                      visible: _infoVisible,
                      reduceMotion: reduceMotion,
                      photo: currentPhoto,
                      onOpenTrip: currentPhoto.tripId == null
                          ? null
                          : () => context.push(
                              '/trip/${Uri.encodeComponent(currentPhoto.tripId!)}',
                            ),
                      onOpenMemory: () => context.push(
                        '/memory/${Uri.encodeComponent(currentPhoto.memoryId)}',
                      ),
                      onOpenMap: _hasInAppMapRoute(currentPhoto)
                          ? () => _openMap(context, currentPhoto)
                          : null,
                      onClose: () => setState(() => _infoVisible = false),
                    ),
                  if (!_infoVisible && dismissProgress == 0)
                    _GalleryInfoPeek(
                      onTap: () => _showPhotoInfo(currentPhoto),
                      onSwipeUp: () => _showPhotoInfo(currentPhoto),
                    ),
                  if (!_hasScopedPhotos &&
                      !_usesExternalPhotos &&
                      paginationState.isLoadingMore)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 24,
                      child: Center(
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: colors.primaryActionForeground,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  int _synchronizeSelection(List<GalleryPhoto> photos, int initialIndex) {
    var resolvedIndex = photos.indexWhere(
      (photo) => photo.photoId == _currentPhotoId,
    );
    if (resolvedIndex < 0) resolvedIndex = initialIndex;
    if (resolvedIndex < 0) resolvedIndex = 0;
    resolvedIndex = resolvedIndex.clamp(0, photos.length - 1);

    if (_currentIndex != resolvedIndex) {
      _currentIndex = resolvedIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        final page = _pageController.page?.round();
        if (page != resolvedIndex) _pageController.jumpToPage(resolvedIndex);
      });
    }
    _currentPhotoId = photos[resolvedIndex].photoId;
    return resolvedIndex;
  }

  void _scheduleInitialPreload(List<GalleryPhoto> photos, int index) {
    if (_didScheduleInitialPreload) return;
    _didScheduleInitialPreload = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_hasScopedPhotos && !_usesExternalPhotos) {
        ref.read(galleryPaginationProvider.notifier).preloadAround(index);
      }
      _scheduleDecodePreload(photos, index);
    });
  }

  void _scheduleDecodePreload(List<GalleryPhoto> photos, int index) {
    for (final candidateIndex in <int>[index - 1, index, index + 1]) {
      if (candidateIndex < 0 || candidateIndex >= photos.length) continue;
      final photo = photos[candidateIndex];
      if (!_scheduledDecodePreloads.add(photo.photoId)) continue;
      unawaited(_precachePhoto(photo));
    }
  }

  Future<void> _precachePhoto(GalleryPhoto photo) async {
    try {
      await precacheImage(
        PhotoImagePolicy.viewerProvider(
          path: _displayPathFor(photo),
          requestOriginal: false,
        ),
        context,
      );
    } catch (_) {
      // The visible page owns the user-facing media error state.
    }
  }

  String _displayPathFor(GalleryPhoto photo) =>
      _externalHighDefinitionPaths[photo.photoId] ?? photo.localPath;

  Future<String?> Function()? _highDefinitionLoaderFor(GalleryPhoto photo) =>
      _externalPhotoById[photo.photoId]?.loadHighDefinitionPath;

  Future<void> _loadHighDefinition(GalleryPhoto photo) async {
    final loader = _highDefinitionLoaderFor(photo);
    if (loader == null ||
        _externalHighDefinitionPaths.containsKey(photo.photoId) ||
        !_externalHighDefinitionLoading.add(photo.photoId)) {
      return;
    }
    setState(() {});
    String? path;
    try {
      path = await loader();
    } catch (_) {
      path = null;
    }
    if (!mounted) return;
    final resolvedPath = path?.trim();
    setState(() {
      _externalHighDefinitionLoading.remove(photo.photoId);
      if (resolvedPath != null && resolvedPath.isNotEmpty) {
        _externalHighDefinitionPaths[photo.photoId] = resolvedPath;
      }
    });
    if (resolvedPath == null || resolvedPath.isEmpty) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.poiPhotoUnavailable,
      );
    }
  }

  void _handlePointerDown(
    PointerDownEvent event, {
    required bool reduceMotion,
  }) {
    _activePointers.add(event.pointer);
    if (_activePointers.length > 1) {
      _cancelDismissGesture();
      return;
    }
    if (reduceMotion ||
        _infoVisible ||
        _photoScaleState != PhotoViewScaleState.initial ||
        _isDismissing) {
      return;
    }

    _dismissPointer = event.pointer;
    _dismissOrigin = event.position;
    _dismissVelocityTracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
    _dismissDragAccepted = false;
    _dismissDragRejected = false;
  }

  void _handlePointerMove(
    PointerMoveEvent event, {
    required double viewportHeight,
  }) {
    if (_dismissPointer != event.pointer || _dismissOrigin == null) return;
    _dismissVelocityTracker?.addPosition(event.timeStamp, event.position);
    final delta = event.position - _dismissOrigin!;

    if (!_dismissDragAccepted && !_dismissDragRejected) {
      if (delta.distance < 8) return;
      final verticalIntent = delta.dy > 0 && delta.dy.abs() > delta.dx.abs();
      if (!verticalIntent) {
        _dismissDragRejected = true;
        return;
      }
      _dismissDragAccepted = true;
    }
    if (!_dismissDragAccepted) return;

    final progress = (delta.dy / (viewportHeight * 0.58)).clamp(0.0, 1.0);
    _dismissController.value = progress;
  }

  void _handlePointerEnd(PointerUpEvent event, {required bool reduceMotion}) {
    _activePointers.remove(event.pointer);
    if (_dismissPointer != event.pointer) return;
    _dismissVelocityTracker?.addPosition(event.timeStamp, event.position);
    final velocity = _dismissVelocityTracker?.getVelocity().pixelsPerSecond.dy;
    final shouldDismiss =
        _dismissDragAccepted &&
        (_dismissController.value >= 0.24 ||
            ((velocity ?? 0) > 700 && _dismissController.value >= 0.06));
    _clearDismissTracking();

    if (shouldDismiss) {
      unawaited(_requestDismiss(reduceMotion: reduceMotion, fromGesture: true));
    } else {
      unawaited(_settleDismissToStart());
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    _activePointers.remove(event.pointer);
    if (_dismissPointer != event.pointer) return;
    _clearDismissTracking();
    unawaited(_settleDismissToStart());
  }

  void _cancelDismissGesture() {
    _clearDismissTracking();
    if (_dismissController.value > 0 && !_isDismissing) {
      unawaited(_settleDismissToStart());
    }
  }

  void _clearDismissTracking() {
    _dismissPointer = null;
    _dismissOrigin = null;
    _dismissVelocityTracker = null;
    _dismissDragAccepted = false;
    _dismissDragRejected = false;
  }

  Future<void> _settleDismissToStart() async {
    if (!_dismissController.isAnimating && _dismissController.value == 0) {
      return;
    }
    try {
      await _dismissController.animateWith(
        AppMotion.springSimulation(
          spring: AppMotion.smoothSpring,
          start: _dismissController.value,
          end: 0,
        ),
      );
    } on TickerCanceled {
      // A new gesture superseded this cancellation settle.
    }
  }

  Future<void> _requestDismiss({
    required bool reduceMotion,
    bool fromGesture = false,
  }) async {
    if (_isDismissing) return;
    _isDismissing = true;
    _clearDismissTracking();

    if (widget.coordinatesSourceRestore) {
      ref.read(galleryViewerLinkProvider.notifier).select(_currentPhotoId);
    }
    if (fromGesture && !reduceMotion) {
      await _dismissController.animateTo(
        1,
        duration: AppMotion.instant,
        curve: AppMotion.gestureCommitCurve,
      );
    }
    if (widget.coordinatesSourceRestore) {
      await _waitForSourceRestore(_currentPhotoId);
    }
    if (!mounted) return;
    Navigator.of(context).pop(_currentPhotoId);
  }

  Future<void> _waitForSourceRestore(String photoId) async {
    final initialLink = ref.read(galleryViewerLinkProvider);
    if (!initialLink.isOpen || initialLink.sourceReadyPhotoId == photoId) {
      return;
    }

    final ready = Completer<void>();
    late final ProviderSubscription<GalleryViewerLinkState> subscription;
    subscription = ref.listenManual<GalleryViewerLinkState>(
      galleryViewerLinkProvider,
      (_, next) {
        if (!next.isOpen || next.sourceReadyPhotoId == photoId) {
          if (!ready.isCompleted) ready.complete();
        }
      },
      fireImmediately: true,
    );
    try {
      await ready.future.timeout(_sourceRestoreTimeout, onTimeout: () {});
    } finally {
      subscription.close();
    }
  }

  void _handleBackButton({required bool reduceMotion}) {
    if (_infoVisible) {
      setState(() => _infoVisible = false);
      return;
    }
    unawaited(_requestDismiss(reduceMotion: reduceMotion));
  }

  void _scheduleTargetPhotoLoad() {
    _didAttemptTargetPhotoLoad = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadTargetPhoto();
      }
    });
  }

  Future<void> _loadTargetPhoto() async {
    if (_isLoadingTargetPhoto) return;
    setState(() => _isLoadingTargetPhoto = true);
    try {
      final photo = await ref
          .read(galleryServiceProvider)
          .getPhotoById(widget.photoId);
      if (!mounted) return;
      setState(() {
        _targetPhoto = photo;
        _isLoadingTargetPhoto = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingTargetPhoto = false);
    }
  }

  bool get _hasScopedPhotos => _scopedPhotoIds.isNotEmpty;
  bool get _usesExternalPhotos =>
      widget.externalPhotos.isNotEmpty ||
      (widget.photoId.isEmpty && widget.scopedPhotoIds.isEmpty);

  GalleryPhoto _galleryPhotoFromExternal(PhotoViewerItem photo) {
    return GalleryPhoto(
      photoId: photo.id,
      memoryId: '',
      localPath: photo.localPath,
      thumbnailPath: null,
      photoCreatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      memoryDate: DateTime.fromMillisecondsSinceEpoch(0),
      memoryTitle: photo.attribution?.displayFileName,
      poiId: null,
      poiName: null,
      poiLat: null,
      poiLon: null,
      placeId: null,
      placeName: null,
      countryId: null,
      countryName: null,
      tripId: null,
      tripTitle: null,
    );
  }

  String? _heroTagFor(GalleryPhoto photo) {
    if (_usesExternalPhotos) {
      return _externalPhotoById[photo.photoId]?.heroTag;
    }
    return widget.coordinatesSourceRestore
        ? 'gallery_photo_${photo.photoId}'
        : null;
  }

  void _showPhotoInfo(GalleryPhoto photo) {
    if (!_usesExternalPhotos) {
      setState(() => _infoVisible = !_infoVisible);
      return;
    }
    final attribution = _externalPhotoById[photo.photoId]?.attribution;
    if (attribution == null) return;
    unawaited(
      PhotoAttributionSheet.show(context: context, attribution: attribution),
    );
  }

  List<GalleryPhoto> _photosInScope(List<GalleryPhoto> pagedPhotos) {
    final byId = <String, GalleryPhoto>{
      ..._loadedScopedPhotos,
      for (final photo in pagedPhotos)
        if (_scopedPhotoIds.contains(photo.photoId)) photo.photoId: photo,
    };
    return <GalleryPhoto>[
      for (final photoId in _scopedPhotoIds) ?byId[photoId],
    ];
  }

  Future<void> _loadScopedPhotos() async {
    if (_isLoadingScopedPhotos) return;
    setState(() => _isLoadingScopedPhotos = true);
    try {
      final gallery = ref.read(galleryServiceProvider);
      final loaded = await Future.wait<GalleryPhoto?>(
        _scopedPhotoIds.map(gallery.getPhotoById),
      );
      if (!mounted) return;
      setState(() {
        for (final photo in loaded) {
          if (photo != null) _loadedScopedPhotos[photo.photoId] = photo;
        }
        _isLoadingScopedPhotos = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingScopedPhotos = false);
    }
  }

  static List<String> _normalizedScopedPhotoIds(
    List<String> photoIds, {
    required String selectedPhotoId,
  }) {
    final normalized = <String>[];
    final seen = <String>{};
    for (final photoId in photoIds) {
      final value = photoId.trim();
      if (value.isNotEmpty && seen.add(value)) normalized.add(value);
    }
    final selected = selectedPhotoId.trim();
    if (normalized.isNotEmpty && selected.isNotEmpty && seen.add(selected)) {
      normalized.add(selected);
    }
    return List<String>.unmodifiable(normalized);
  }

  bool _hasInAppMapRoute(GalleryPhoto photo) {
    return photo.countryId?.trim().isNotEmpty == true &&
        photo.placeId?.trim().isNotEmpty == true &&
        photo.poiId?.trim().isNotEmpty == true;
  }

  void _openMap(BuildContext context, GalleryPhoto photo) {
    final countryId = photo.countryId?.trim();
    final placeId = photo.placeId?.trim();
    final poiId = photo.poiId?.trim();
    if (countryId == null ||
        countryId.isEmpty ||
        placeId == null ||
        placeId.isEmpty ||
        poiId == null ||
        poiId.isEmpty) {
      return;
    }

    context.push(
      '/country/${Uri.encodeComponent(countryId)}'
      '/destination/${Uri.encodeComponent(placeId)}'
      '/map?poiId=${Uri.encodeQueryComponent(poiId)}',
    );
  }
}

class _ViewerChromeButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  const _ViewerChromeButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return PressableScale(
      pressedScale: 0.94,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceGlassLike,
          shape: BoxShape.circle,
          border: Border.all(color: colors.outlineSoft),
          boxShadow: AppShadows.softCard,
        ),
        child: IconButton(
          onPressed: onPressed,
          icon: Icon(icon, size: 20),
          color: colors.iconPrimary,
          tooltip: tooltip,
        ),
      ),
    );
  }
}

class _ViewerHdButton extends StatelessWidget {
  final bool loading;
  final bool loaded;
  final VoidCallback onPressed;

  const _ViewerHdButton({
    required this.loading,
    required this.loaded,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return PressableScale(
      pressedScale: 0.94,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceGlassLike,
          shape: BoxShape.circle,
          border: Border.all(color: colors.outlineSoft),
          boxShadow: AppShadows.softCard,
        ),
        child: IconButton(
          onPressed: loading ? null : onPressed,
          tooltip: 'HD',
          icon: loading
              ? SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.iconPrimary,
                  ),
                )
              : Icon(
                  Icons.hd_rounded,
                  size: 22,
                  color: loaded ? colors.accentWarm : colors.iconPrimary,
                ),
        ),
      ),
    );
  }
}

class _GalleryInfoPeek extends StatelessWidget {
  final VoidCallback onTap;
  final VoidCallback onSwipeUp;

  const _GalleryInfoPeek({required this.onTap, required this.onSwipeUp});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) < -120) onSwipeUp();
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 18),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceGlassLike,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: colors.outlineSoft),
                  boxShadow: AppShadows.softCard,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.keyboard_arrow_up_rounded,
                      color: colors.iconMuted,
                      size: 18,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(
                      context.l10n.galleryViewerInfo,
                      style: AppTypography.caption(
                        colors.textSecondary,
                      ).copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GalleryInfoPanel extends StatelessWidget {
  final bool visible;
  final bool reduceMotion;
  final GalleryPhoto photo;
  final VoidCallback? onOpenTrip;
  final VoidCallback onOpenMemory;
  final VoidCallback? onOpenMap;
  final VoidCallback onClose;

  const _GalleryInfoPanel({
    required this.visible,
    required this.reduceMotion,
    required this.photo,
    required this.onOpenTrip,
    required this.onOpenMemory,
    required this.onOpenMap,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final formattedDate = DateFormat.yMMMd(locale).format(photo.memoryDate);
    final title = _displayTitle(context);
    final location = _locationLabel;
    var downwardDragDistance = 0.0;
    final viewport = MediaQuery.sizeOf(context);
    final landscape = viewport.width >= 600 && viewport.height < 500;

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        duration: reduceMotion ? Duration.zero : MotionDurations.card,
        curve: MotionCurves.entrance,
        offset: visible ? Offset.zero : const Offset(0, 1.05),
        child: AnimatedOpacity(
          duration: reduceMotion ? Duration.zero : MotionDurations.card,
          curve: MotionCurves.entrance,
          opacity: visible ? 1 : 0,
          child: Align(
            alignment: landscape
                ? Alignment.centerRight
                : Alignment.bottomCenter,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: (_) => downwardDragDistance = 0,
              onVerticalDragUpdate: (details) {
                downwardDragDistance = math.max(
                  0,
                  downwardDragDistance + (details.primaryDelta ?? 0),
                );
              },
              onVerticalDragEnd: (details) {
                if (downwardDragDistance >= 48 ||
                    (details.primaryVelocity ?? 0) > 450) {
                  onClose();
                }
              },
              onVerticalDragCancel: () => downwardDragDistance = 0,
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: landscape ? viewport.width * 0.46 : double.infinity,
                  maxHeight:
                      viewport.height -
                      MediaQuery.paddingOf(context).vertical -
                      24,
                ),
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.surfaceGlassLike,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  border: Border.all(color: colors.outlineSoft),
                  boxShadow: AppShadows.raisedPanel,
                ),
                child: SafeArea(
                  top: false,
                  child: Stack(
                    children: [
                      SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: AppTypography.sectionTitle(
                                          colors.textPrimary,
                                        ),
                                      ),
                                      if (location.isNotEmpty) ...[
                                        const SizedBox(height: AppSpacing.xxs),
                                        Text(
                                          location,
                                          style:
                                              AppTypography.bodySmall(
                                                colors.textSecondary,
                                              ).copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.xxs),
                                      Text(
                                        formattedDate,
                                        style: AppTypography.caption(
                                          colors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (landscape)
                                  const SizedBox(width: 48)
                                else
                                  EditorialIconButton(
                                    onPressed: onClose,
                                    icon: Icons.close_rounded,
                                    tooltip: MaterialLocalizations.of(
                                      context,
                                    ).closeButtonTooltip,
                                    size: 40,
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (photo.tripTitle?.trim().isNotEmpty == true)
                              _InfoActionRow(
                                icon: Icons.luggage_rounded,
                                label: l10n.tripLabel,
                                value: photo.tripTitle!.trim(),
                                onTap: onOpenTrip,
                              ),
                            _InfoActionRow(
                              icon: Icons.auto_stories_rounded,
                              label: l10n.galleryViewerMemory,
                              value: title,
                              onTap: onOpenMemory,
                            ),
                            if (onOpenMap != null)
                              _InfoActionRow(
                                icon: Icons.map_rounded,
                                label: l10n.galleryViewerShowOnMap,
                                value: l10n.galleryViewerMapAction,
                                onTap: onOpenMap,
                              ),
                          ],
                        ),
                      ),
                      if (landscape)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: EditorialIconButton(
                            onPressed: onClose,
                            icon: Icons.close_rounded,
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).closeButtonTooltip,
                            size: 48,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _displayTitle(BuildContext context) {
    final memoryTitle = photo.memoryTitle?.trim();
    if (memoryTitle != null && memoryTitle.isNotEmpty) {
      return memoryTitle;
    }
    final poiName = photo.poiName?.trim();
    if (poiName != null && poiName.isNotEmpty) {
      return poiName;
    }
    return context.l10n.quickAddDefaultTitle;
  }

  String get _locationLabel {
    final parts = <String>[
      if (photo.poiName?.trim().isNotEmpty == true) photo.poiName!.trim(),
      if (photo.placeName?.trim().isNotEmpty == true) photo.placeName!.trim(),
      if (photo.countryName?.trim().isNotEmpty == true)
        photo.countryName!.trim(),
    ];
    return parts.join(' • ');
  }
}

class PhotoAttributionSheet extends StatelessWidget {
  final PhotoViewerAttribution attribution;

  const PhotoAttributionSheet({super.key, required this.attribution});

  static Future<void> show({
    required BuildContext context,
    required PhotoViewerAttribution attribution,
  }) {
    return showAppModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => PhotoAttributionSheet(attribution: attribution),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final facts = <(String, String)>[
      (context.l10n.photoAttributionFile, attribution.displayFileName),
      (context.l10n.photoAttributionSource, attribution.sourceLabel),
      if (_nonEmpty(attribution.author) case final value?)
        (context.l10n.photoAttributionCreator, value),
      if (_nonEmpty(attribution.credit) case final value?)
        (context.l10n.photoAttributionCredit, value),
      if (_nonEmpty(attribution.licenseName) case final value?)
        (context.l10n.photoAttributionLicense, value),
    ];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.photoAttributionDetails,
              style: AppTypography.cardTitle(colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final fact in facts) ...[
              Text(
                fact.$1,
                style: AppTypography.caption(
                  colors.textMuted,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(fact.$2, style: AppTypography.body(colors.textPrimary)),
              const SizedBox(height: AppSpacing.md),
            ],
            OutlinedButton.icon(
              onPressed: () => _openExternal(attribution.sourcePageUrl),
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(
                context.l10n.photoAttributionOpenSource(
                  attribution.sourceLabel,
                ),
              ),
            ),
            if (_nonEmpty(attribution.licenseUrl) case final licenseUrl?) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton.icon(
                onPressed: () => _openExternal(licenseUrl),
                icon: const Icon(Icons.policy_outlined),
                label: Text(context.l10n.photoAttributionOpenLicense),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String? _nonEmpty(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  static Future<void> _openExternal(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _ViewerLoadingState extends StatelessWidget {
  final String label;
  final double? progress;
  final String? previewPath;

  const _ViewerLoadingState({
    required this.label,
    this.progress,
    this.previewPath,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      label: label,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (previewPath?.trim().isNotEmpty == true)
            Image.file(
              File(previewPath!),
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  color: const Color(0xFFF7F1E8),
                  backgroundColor: Colors.black38,
                  value: progress,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  label,
                  style: AppTypography.body(
                    const Color(0xFFF7F1E8),
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewerMediaError extends StatelessWidget {
  final String message;

  const _ViewerMediaError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: message,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.broken_image_outlined,
                color: Colors.white70,
                size: 48,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.body(const Color(0xFFF7F1E8)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _InfoActionRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: PressableScale(
        enabled: onTap != null,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Ink(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceSoft.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: colors.outlineSoft),
              ),
              child: Row(
                children: [
                  Icon(icon, color: colors.iconMuted, size: 18),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: AppTypography.caption(
                            colors.textMuted,
                          ).copyWith(fontSize: 11),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall(
                            colors.textPrimary,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colors.iconMuted,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
