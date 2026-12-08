import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/design/app_design.dart';
import '../../../core/poi/poi_category_presentation.dart';
import '../../../app/providers/content_providers.dart';
import '../../../core/map_engine/scene/map_scene_restoration.dart';
import '../../../core/map_engine/viewport/map_sheet_padding.dart';
import '../../../core/motion/motion_transaction.dart';
import '../../../core/services/app_haptics.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/poi_match_service.dart'
    show ResolvedPoiSelection;
import '../../../core/utils/locale_formatters.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../poi/application/poi_relationship_operation_service.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../memory/presentation/add_memory_screen.dart';
import '../application/nearby_discovery_provider.dart';
import 'nearby_poi_pagination.dart';
import 'nearby_pane_geometry.dart';

/// Nearby begins as a substantial, readable dock directly above the shell,
/// then grows upward only when the person deliberately drags its handle.
/// The map remains visible until the complete results list is wanted.
const nearbyMapSheetLayoutContract = MapSheetLayoutContract(
  // The compact two/three-place rail has room for names and touch targets;
  // NearbyScreen anchors its bottom directly above the navigation bar.
  collapsedFactor: 0.23,
  // A focused place stays only slightly taller than the compact dock. Its
  // content is packed above navigation rather than reserving a blank stage.
  selectedFactor: 0.27,
  // Nearby has two browse states. The expanded state is deliberately kept at
  // half the map so one normal swipe reaches the vertical list without hiding
  // the map or creating an accidental intermediate dock.
  halfFactor: 0.50,
  expandedFactor: 0.50,
  minimumVisibleMapHeight: 152,
);

/// A low-starting, draggable Nearby list.
///
/// Results use real one/two/three-place pages while collapsed. Dragging up
/// opens an ordinary scrollable list; selecting one place keeps the map focus
/// intentional and grows a single, legible action card upward from the dock.
class NearbyListSheet extends ConsumerStatefulWidget {
  final double? resolvedPaneWidth;
  final double userLat;
  final double userLon;
  final int refreshTick;
  final AsyncValue<List<NearbyPoiItem>> poisAsync;
  final String? selectedPoiXid;
  final ValueChanged<NearbyPoiItem>? onPoiSelected;
  final VoidCallback? onShowAllRequested;
  final Future<void> Function()? onRefreshRequested;
  final ValueChanged<MapSheetDetent>? onDetentChanged;

  const NearbyListSheet({
    super.key,
    this.resolvedPaneWidth,
    required this.userLat,
    required this.userLon,
    required this.refreshTick,
    required this.poisAsync,
    this.selectedPoiXid,
    this.onPoiSelected,
    this.onShowAllRequested,
    this.onRefreshRequested,
    this.onDetentChanged,
  });

  @override
  ConsumerState<NearbyListSheet> createState() => _NearbyListSheetState();
}

class _NearbyListSheetState extends ConsumerState<NearbyListSheet>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final Set<String> _busyPoiKeys = <String>{};

  List<NearbyPoiItem> _pois = const <NearbyPoiItem>[];
  Map<String, _NearbyPoiLocalState> _poiStates =
      const <String, _NearbyPoiLocalState>{};
  String _languageCode = 'en';
  String? _snapshotKey;
  String? _locallySelectedPoiKey;
  int _pageIndex = 0;
  double _sheetExtent = nearbyMapSheetLayoutContract.collapsedFactor;
  bool? _browseExpansionIntent;
  double? _pendingSheetExtent;
  bool _sheetExtentUpdateScheduled = false;
  bool _isDisposed = false;
  double? _sheetAnimationTarget;
  final _landscapeScrollController = ScrollController();
  ScrollController? _activeSheetScrollController;
  double _collapsedDragExtent = nearbyMapSheetLayoutContract.collapsedFactor;
  bool _isCompactDragActive = false;
  bool _hasActiveCompactVerticalDrag = false;
  late final AnimationController _sheetSpringController;
  double _compactDragParentHeight = 1;
  MotionTransaction? _sheetMotionTransaction;
  // Keep the child scrollable stable while the sheet is travelling. Swapping
  // a compact, non-scrollable rail for the expanded list at an intermediate
  // extent was the source of the Android rebound/blank-footer bug: the sheet
  // lost its scroll client halfway through the same downward pointer gesture.
  bool _browsePresentationExpanded = false;
  int _browseTransitionGeneration = 0;
  int? _expandedCollapsePointer;
  double? _expandedCollapseStartY;
  bool _expandedCollapseStartedAtTop = false;

  // This threshold is used only to identify the physical sheet detent. The
  // result-content tree itself changes exclusively after a stable detent.
  static const _listExpansionThreshold = 0.40;
  // Compact rail gestures have a deliberately lower release threshold than
  // the visual-list switch: a normal short swipe should feel decisive, while
  // a small adjustment still returns to the dock.
  static const _compactDragExpansionThreshold = 0.28;
  // The expanded panel only collapses after a clear downward pull from the
  // list's top edge. This is normalized against the live list viewport rather
  // than tied to a particular phone's pixels.
  static const _expandedCollapseDragThreshold = 0.08;
  static const _detentTolerance = 0.012;

  double get _selectedSheetFactor {
    // Keep the compact focus dock from overflowing under accessibility text
    // scaling while preserving the tight, content-led height at normal scale.
    return MediaQuery.textScalerOf(context).scale(1) >= 1.6
        ? 0.35
        : nearbyMapSheetLayoutContract.selectedFactor;
  }

  String? get _effectiveSelectedKey {
    final requested = widget.selectedPoiXid ?? _locallySelectedPoiKey;
    if (requested == null || requested.isEmpty) return null;
    for (final poi in _pois) {
      if (poi.key == requested) return poi.key;
    }
    return null;
  }

  NearbyPoiItem? get _selectedPoi {
    final selectedKey = _effectiveSelectedKey;
    if (selectedKey == null) return null;
    for (final poi in _pois) {
      if (poi.key == selectedKey) return poi;
    }
    return null;
  }

  List<List<NearbyPoiItem>> get _pages => NearbyPoiPagination.pagesOf(_pois);

  @override
  void initState() {
    super.initState();
    _sheetSpringController = AnimationController.unbounded(vsync: this)
      ..addListener(_applySpringExtent);
    _sheetController.addListener(_handleSheetExtentChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onDetentChanged?.call(MapSheetDetent.collapsed);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final languageCode = Localizations.localeOf(context).languageCode;
    final languageChanged = _languageCode != languageCode;
    _languageCode = languageCode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyPoisAsync(force: languageChanged);
    });
  }

  @override
  void didUpdateWidget(covariant NearbyListSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    // didUpdateWidget is immediately followed by build. Updating these
    // fields without a redundant setState prevents a map/list replacement
    // from marking the element dirty while Flutter is already rebuilding it.
    if (oldWidget.poisAsync != widget.poisAsync) {
      _applyPoisAsync(rebuild: false);
    }
    if (oldWidget.selectedPoiXid != widget.selectedPoiXid) {
      _locallySelectedPoiKey = widget.selectedPoiXid;
      _browseExpansionIntent = null;
      _browseTransitionGeneration++;
      _browsePresentationExpanded = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _isDisposed) return;
        _animateSheetTo(
          widget.selectedPoiXid == null
              ? nearbyMapSheetLayoutContract.collapsedFactor
              : _selectedSheetFactor,
        );
        widget.onDetentChanged?.call(
          widget.selectedPoiXid == null
              ? MapSheetDetent.collapsed
              : MapSheetDetent.selected,
        );
      });
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sheetMotionTransaction?.finish(MotionTransactionOutcome.interrupted);
    _sheetSpringController
      ..removeListener(_applySpringExtent)
      ..dispose();
    _sheetController
      ..removeListener(_handleSheetExtentChanged)
      ..dispose();
    _pageController.dispose();
    _landscapeScrollController.dispose();
    super.dispose();
  }

  void _applySpringExtent() {
    if (_isDisposed || !_sheetController.isAttached) return;
    final extent = _sheetSpringController.value
        .clamp(
          nearbyMapSheetLayoutContract.collapsedFactor,
          nearbyMapSheetLayoutContract.expandedFactor,
        )
        .toDouble();
    _sheetController.jumpTo(extent);
    final start = nearbyMapSheetLayoutContract.collapsedFactor;
    final travel = nearbyMapSheetLayoutContract.expandedFactor - start;
    if (travel > 0) {
      _sheetMotionTransaction?.updateProgress((extent - start) / travel);
    }
  }

  void _handleSheetExtentChanged() {
    if (!_sheetController.isAttached || !mounted || _isDisposed) return;
    _pendingSheetExtent = _sheetController.size;
    if (_sheetExtentUpdateScheduled) return;
    _sheetExtentUpdateScheduled = true;
    // DraggableScrollableSheet can notify while it is laying out its initial
    // extent. Defer the layout-state update until that build pass is complete.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sheetExtentUpdateScheduled = false;
      if (!mounted || _isDisposed || _pendingSheetExtent == null) return;
      final nextExtent = _pendingSheetExtent!;
      _pendingSheetExtent = null;
      _commitSheetExtent(nextExtent);
    });
  }

  void _commitSheetExtent(double nextExtent) {
    if ((nextExtent - _sheetExtent).abs() < 0.012) return;
    setState(() => _sheetExtent = nextExtent);
    // Do not let a stale completed animation erase a newer target. A direct
    // user drag may update the desired state only after there is no explicit
    // animation travelling.
    if (_sheetAnimationTarget == null) {
      if ((nextExtent - nearbyMapSheetLayoutContract.collapsedFactor).abs() <
          0.012) {
        _browseExpansionIntent = false;
      } else if ((nextExtent - nearbyMapSheetLayoutContract.expandedFactor)
              .abs() <
          0.012) {
        _browseExpansionIntent = true;
      }
    }
  }

  void _animateSheetTo(double target) {
    if (_isDisposed || !mounted) return;
    _sheetSpringController.stop();
    if (!_sheetController.isAttached) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isDisposed) _animateSheetTo(target);
      });
      return;
    }
    final boundedTarget = target
        .clamp(
          nearbyMapSheetLayoutContract.collapsedFactor,
          nearbyMapSheetLayoutContract.expandedFactor,
        )
        .toDouble();
    final samePendingTarget =
        _sheetAnimationTarget != null &&
        (_sheetAnimationTarget! - boundedTarget).abs() < 0.001;
    // A reversal can occur before the first animation has rendered its first
    // extent. In that case `size` still equals the destination, but a new
    // animateTo is still required to cancel the in-flight opposing activity.
    if ((_sheetController.size - boundedTarget).abs() < 0.01 &&
        (samePendingTarget || _sheetAnimationTarget == null)) {
      return;
    }
    _sheetAnimationTarget = boundedTarget;
    unawaited(_runSheetAnimation(boundedTarget));
  }

  Future<void> _runSheetAnimation(double target) async {
    try {
      await _sheetController.animateTo(
        target,
        duration: AppMotion.medium,
        curve: AppMotion.componentCurve,
      );
    } finally {
      if (mounted && _sheetAnimationTarget == target) {
        _sheetAnimationTarget = null;
      }
    }
  }

  /// Moves the physical sheet first, then swaps the compact rail/list only
  /// after that exact endpoint is reached. Keeping the supplied scrollable
  /// unchanged during travel avoids fighting DraggableScrollableSheet's own
  /// drag and snap activity on Android.
  Future<void> _animateBrowseTo(bool expanded) async {
    if (_isDisposed || !mounted || _selectedPoi != null || _pois.isEmpty) {
      return;
    }
    final generation = ++_browseTransitionGeneration;
    _sheetSpringController.stop();
    final target = expanded
        ? nearbyMapSheetLayoutContract.expandedFactor
        : nearbyMapSheetLayoutContract.collapsedFactor;
    _browseExpansionIntent = expanded;

    if (!_sheetController.isAttached) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            !_isDisposed &&
            generation == _browseTransitionGeneration) {
          unawaited(_animateBrowseTo(expanded));
        }
      });
      return;
    }

    final needsAnimation =
        (_sheetController.size - target).abs() > _detentTolerance ||
        (_sheetAnimationTarget != null &&
            (_sheetAnimationTarget! - target).abs() > 0.001);
    if (needsAnimation) {
      _sheetAnimationTarget = target;
      await _runSheetAnimation(target);
    }

    if (!mounted ||
        _isDisposed ||
        generation != _browseTransitionGeneration ||
        !_sheetController.isAttached ||
        (_sheetController.size - target).abs() > _detentTolerance) {
      return;
    }

    final changed = _browsePresentationExpanded != expanded;
    setState(() {
      _browsePresentationExpanded = expanded;
      _isCompactDragActive = false;
    });
    if (!changed) return;

    if (expanded) {
      // A compact PageView can retain a tiny carried offset when its sheet
      // reaches the full list detent. Start the vertical list at its top.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final controller = _activeSheetScrollController;
        if (!mounted || controller == null || !controller.hasClients) return;
        if (controller.offset != 0) controller.jumpTo(0);
      });
    }
    unawaited(AppHaptics.sheetDetent());
    SemanticsService.sendAnnouncement(
      View.of(context),
      expanded
          ? context.l10n.nearbySheetExpand
          : context.l10n.nearbySheetCollapse,
      Directionality.of(context),
    );
    widget.onDetentChanged?.call(
      expanded ? MapSheetDetent.expanded : MapSheetDetent.collapsed,
    );
  }

  void _toggleBrowsePanel() {
    if (_selectedPoi != null || _pois.isEmpty) return;
    // A second tap while the first animation is travelling reverses the
    // target instead of starting a competing controller animation.
    // The animation target takes precedence while a previous tap/drag is
    // still travelling. Reading only the current extent here made a rapid
    // second tap interpret an in-flight expansion as still collapsed.
    final expanded = _sheetAnimationTarget != null
        ? _sheetAnimationTarget! >= _listExpansionThreshold
        : (_browseExpansionIntent ?? _browsePresentationExpanded);
    final nextExpanded = !expanded;
    unawaited(AppHaptics.selection());
    unawaited(_animateBrowseTo(nextExpanded));
  }

  void _beginCollapsedBrowseDrag(DragStartDetails _, double parentHeight) {
    if (parentHeight <= 0 || !parentHeight.isFinite) return;
    // A new compact drag is an explicit reversal of an in-flight transition.
    // Its later completion must not replace the direct manipulation.
    _browseTransitionGeneration++;
    _sheetSpringController.stop();
    _sheetMotionTransaction?.finish(MotionTransactionOutcome.interrupted);
    _sheetMotionTransaction = null;
    _hasActiveCompactVerticalDrag = true;
    _compactDragParentHeight = parentHeight;
    _sheetAnimationTarget = null;
    _collapsedDragExtent = _sheetController.isAttached
        ? _sheetController.size
        : _sheetExtent;
    if (!_isCompactDragActive) {
      setState(() => _isCompactDragActive = true);
    }
  }

  void _updateCollapsedBrowseDrag(
    DragUpdateDetails details,
    double parentHeight,
  ) {
    if (parentHeight <= 0 || !parentHeight.isFinite) return;
    // Convert the finger delta to the DraggableScrollableSheet's normalized
    // extent. The sheet controller remains the sole owner of its size; this
    // only gives compact mode the same direct manipulation that its expanded
    // supplied scrollable already has.
    final nextExtent = (_collapsedDragExtent - details.delta.dy / parentHeight)
        .clamp(
          nearbyMapSheetLayoutContract.collapsedFactor,
          nearbyMapSheetLayoutContract.expandedFactor,
        )
        .toDouble();
    _collapsedDragExtent = nextExtent;
    if (_sheetController.isAttached) _sheetController.jumpTo(nextExtent);
  }

  void _endCollapsedBrowseDrag(DragEndDetails details) {
    if (!_hasActiveCompactVerticalDrag ||
        _selectedPoi != null ||
        _pois.isEmpty) {
      return;
    }
    _hasActiveCompactVerticalDrag = false;
    final velocity = details.primaryVelocity ?? 0;
    final shouldExpand =
        velocity < -550 ||
        (velocity <= 550 &&
            _collapsedDragExtent >= _compactDragExpansionThreshold);
    _browseExpansionIntent = shouldExpand;
    unawaited(
      _settleCompactDrag(
        shouldExpand
            ? nearbyMapSheetLayoutContract.expandedFactor
            : nearbyMapSheetLayoutContract.collapsedFactor,
        extentVelocity: -velocity / _compactDragParentHeight,
      ),
    );
  }

  void _cancelCollapsedBrowseDrag() {
    // A horizontal PageView drag rejects this vertical recognizer and invokes
    // cancel without ever having started a vertical sheet gesture. It must not
    // overwrite a concurrent expand/collapse animation with a compact target.
    if (!_hasActiveCompactVerticalDrag ||
        _selectedPoi != null ||
        _pois.isEmpty) {
      return;
    }
    _hasActiveCompactVerticalDrag = false;
    final shouldExpand = _collapsedDragExtent >= _compactDragExpansionThreshold;
    _browseExpansionIntent = shouldExpand;
    unawaited(
      _settleCompactDrag(
        shouldExpand
            ? nearbyMapSheetLayoutContract.expandedFactor
            : nearbyMapSheetLayoutContract.collapsedFactor,
        extentVelocity: 0,
      ),
    );
  }

  Future<void> _settleCompactDrag(
    double target, {
    required double extentVelocity,
  }) async {
    if (_isDisposed || !_sheetController.isAttached) return;
    final expanded = target >= _listExpansionThreshold;
    final generation = ++_browseTransitionGeneration;
    _sheetAnimationTarget = target;
    _sheetMotionTransaction?.finish(MotionTransactionOutcome.interrupted);
    final transaction = MotionTransactionRegistry.begin(
      name: 'nearby_sheet_settle',
      source: expanded ? 'compact' : 'expanded',
      target: expanded ? 'expanded' : 'compact',
      ownership: AppMotionOwnership.gesture,
    );
    _sheetMotionTransaction = transaction;
    final start = _sheetController.size;
    _sheetSpringController.value = start;
    try {
      if (AppMotion.reduceMotionOf(context)) {
        _sheetController.jumpTo(target);
      } else {
        await _sheetSpringController
            .animateWith(
              AppMotion.springSimulation(
                spring: AppMotion.sheetSpring,
                start: start,
                end: target,
                velocity: extentVelocity.clamp(-4.0, 4.0).toDouble(),
              ),
            )
            .orCancel;
      }
      if (!mounted ||
          _isDisposed ||
          generation != _browseTransitionGeneration) {
        transaction.finish(MotionTransactionOutcome.interrupted);
        return;
      }
      transaction.updateProgress(expanded ? 1 : 0);
      transaction.finish(
        MotionTransactionOutcome.committed,
        releaseVelocity: extentVelocity,
      );
      _sheetMotionTransaction = null;
      _sheetAnimationTarget = null;
      await _animateBrowseTo(expanded);
    } on TickerCanceled {
      transaction.finish(MotionTransactionOutcome.interrupted);
    } finally {
      if (identical(_sheetMotionTransaction, transaction)) {
        _sheetMotionTransaction = null;
      }
      if (_sheetAnimationTarget == target) _sheetAnimationTarget = null;
    }
  }

  bool get _isExpandedBrowseMode =>
      _selectedPoi == null &&
      _pois.isNotEmpty &&
      !_isCompactDragActive &&
      _browsePresentationExpanded;

  bool _isExpandedListAtTop() {
    final controller = _activeSheetScrollController;
    if (controller == null || !controller.hasClients) return false;
    final position = controller.position;
    return position.pixels <= position.minScrollExtent + 0.5;
  }

  double? _expandedSheetViewportHeight() {
    final controller = _activeSheetScrollController;
    if (controller == null || !controller.hasClients) return null;
    final height = controller.position.viewportDimension;
    return height.isFinite && height > 0 ? height : null;
  }

  void _beginExpandedCollapseDrag(PointerDownEvent event) {
    if (!_isExpandedBrowseMode || _sheetAnimationTarget != null) return;
    _expandedCollapsePointer = event.pointer;
    _expandedCollapseStartY = event.position.dy;
    _expandedCollapseStartedAtTop = _isExpandedListAtTop();
  }

  void _trackExpandedCollapseDrag(PointerMoveEvent event) {
    if (event.pointer != _expandedCollapsePointer ||
        _sheetAnimationTarget != null) {
      return;
    }

    final sheetHasStartedCollapsing =
        _sheetController.isAttached &&
        _sheetController.size < _listExpansionThreshold;
    if (sheetHasStartedCollapsing) {
      // On Android the native scrollable can transfer a downward drag to the
      // sheet before its ScrollPosition reports the new top value. The sheet
      // itself crossing the list threshold is definitive evidence of that
      // handoff, so retain the accepted gesture through pointer-up.
      _expandedCollapseStartedAtTop = true;
    }

    // A reading scroll may return to its top during this same drag. Start the
    // collapse measurement at that handoff point instead of including the
    // list's earlier scroll distance.
    if (!_expandedCollapseStartedAtTop && _isExpandedListAtTop()) {
      _expandedCollapseStartedAtTop = true;
      _expandedCollapseStartY = event.position.dy;
      return;
    }

    final startY = _expandedCollapseStartY;
    if (startY != null && event.position.dy < startY) {
      // Reversing upward belongs to the results list. A later downward pull
      // must begin a new collapse measurement from the current position.
      _expandedCollapseStartY = event.position.dy;
    }
  }

  void _endExpandedCollapseDrag(PointerUpEvent event) {
    if (event.pointer != _expandedCollapsePointer) return;
    final startY = _expandedCollapseStartY;
    final viewportHeight = _expandedSheetViewportHeight();
    final sheetHasStartedCollapsing =
        _sheetController.isAttached &&
        _sheetController.size < _listExpansionThreshold;
    final shouldCollapse =
        (_expandedCollapseStartedAtTop || sheetHasStartedCollapsing) &&
        startY != null &&
        viewportHeight != null &&
        (event.position.dy - startY) / viewportHeight >=
            _expandedCollapseDragThreshold;
    _clearExpandedCollapseDrag();
    if (!shouldCollapse) return;

    _completeExpandedCollapseAfterScroll();
  }

  void _completeExpandedCollapseAfterScroll() {
    // Let the supplied scrollable finish delivering pointer-up, then cancel
    // its native snap with one controller animation. The expanded list stays
    // mounted until that animation reaches .25, so this cannot leave the
    // sheet at a half-open height with a compact rail below it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isDisposed) return;
      unawaited(_animateBrowseTo(false));
    });
  }

  void _cancelExpandedCollapseDrag(PointerCancelEvent event) {
    if (event.pointer == _expandedCollapsePointer) {
      _clearExpandedCollapseDrag();
    }
  }

  void _clearExpandedCollapseDrag() {
    _expandedCollapsePointer = null;
    _expandedCollapseStartY = null;
    _expandedCollapseStartedAtTop = false;
  }

  void _applyPoisAsync({bool force = false, bool rebuild = true}) {
    final pois = widget.poisAsync.asData?.value;
    if (pois == null) return;
    final snapshot =
        '$_languageCode:${pois.map((poi) => '${poi.key}:${poi.status}:${poi.isWishlisted}:${poi.memoryCount}:${poi.resolvedName}').join('|')}';
    if (!force && snapshot == _snapshotKey) return;
    _snapshotKey = snapshot;

    void apply() {
      _pois = List<NearbyPoiItem>.unmodifiable(pois);
      _poiStates = <String, _NearbyPoiLocalState>{
        for (final poi in pois)
          poi.key: _NearbyPoiLocalState.fromNearbyItem(poi),
      };
      _pageIndex = _pageIndex.clamp(0, (_pages.length - 1).clamp(0, 999));
    }

    if (rebuild && mounted && !_isDisposed) {
      setState(apply);
    } else {
      apply();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isDisposed && _pageController.hasClients) {
        _pageController.jumpToPage(_pageIndex);
      }
      // On a restored route, the selected key can arrive before the POI data.
      // DraggableScrollableSheet keeps its first compact extent in that case,
      // so move the focus dock to its intended height once the matching POI is
      // actually available.
      if (mounted && !_isDisposed && _effectiveSelectedKey != null) {
        _animateSheetTo(_selectedSheetFactor);
      }
    });
  }

  void _selectPoi(NearbyPoiItem poi) {
    if (_effectiveSelectedKey == poi.key) return;
    setState(() {
      _locallySelectedPoiKey = poi.key;
      _browseExpansionIntent = null;
      _browseTransitionGeneration++;
      _browsePresentationExpanded = false;
    });
    unawaited(AppHaptics.selection());
    widget.onDetentChanged?.call(MapSheetDetent.selected);
    _animateSheetTo(_selectedSheetFactor);
    widget.onPoiSelected?.call(poi);
  }

  void _showAll() {
    setState(() {
      _locallySelectedPoiKey = null;
      _browseExpansionIntent = false;
      _browseTransitionGeneration++;
      _browsePresentationExpanded = false;
    });
    unawaited(AppHaptics.selection());
    widget.onDetentChanged?.call(MapSheetDetent.collapsed);
    _animateSheetTo(nearbyMapSheetLayoutContract.collapsedFactor);
    widget.onShowAllRequested?.call();
  }

  Future<ResolvedPoiSelection> _ensureLocalPoi(NearbyPoiItem poi) async {
    // VNext Nearby results already have a stable reference/user identity.
    // Never materialize immutable reference POIs into mutable user storage.
    return ResolvedPoiSelection(
      poiId: poi.localPoiId ?? poi.key,
      poiName: poi.resolvedName,
      poiType: poi.type,
      placeId: poi.destinationStableId,
    );
  }

  Future<String> _displayName(NearbyPoiItem poi, {String? poiId}) async {
    if (poiId == null || poiId.isEmpty) return poi.resolvedName;
    return ref
        .read(localizedContentServiceProvider)
        .resolvePoiDisplayNameById(
          poiId,
          Locale(_languageCode),
          fallbackName: poi.resolvedName,
        );
  }

  Future<void> _runPoiAction(
    NearbyPoiItem poi,
    Future<void> Function() action,
  ) async {
    if (_busyPoiKeys.contains(poi.key)) return;
    setState(() => _busyPoiKeys.add(poi.key));
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busyPoiKeys.remove(poi.key));
    }
  }

  Future<void> _viewDetails(NearbyPoiItem poi) async {
    try {
      final resolved = await _ensureLocalPoi(poi);
      if (mounted) context.push('/poi/${Uri.encodeComponent(resolved.poiId)}');
    } catch (_) {
      _showUnexpectedError();
    }
  }

  Future<void> _wishlist(NearbyPoiItem poi) async {
    try {
      final resolved = await _ensureLocalPoi(poi);
      final resolvedName = await _displayName(poi, poiId: resolved.poiId);
      final result = await ref
          .read(poiRelationshipOperationServiceProvider)
          .addToWishlist(poiId: resolved.poiId);
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: result is! OperationSuccess<PoiRelationshipChange>
              ? AppFeedbackKind.blocked
              : AppFeedbackKind.wishlist,
          title: result is OperationSuccess<PoiRelationshipChange>
              ? result.value.previouslySelected == true
                    ? context.l10n.nearbySheetAlreadyWishlisted(resolvedName)
                    : context.l10n.nearbySheetWishlisted(resolvedName)
              : context.l10n.poiVisitUpdateFailed,
        );
      }
    } catch (_) {
      _showUnexpectedError();
    }
  }

  Future<void> _addMemory(NearbyPoiItem poi) async {
    try {
      final resolved = await _ensureLocalPoi(poi);
      final name = await _displayName(poi, poiId: resolved.poiId);
      if (!mounted) return;
      await context.push<bool>(
        '/poi/${Uri.encodeComponent(resolved.poiId)}/memory/new',
        extra: AddMemoryScreenArgs(
          prefillPoiName: name,
          prefillPlaceName: resolved.placeName,
          prefillTitle: name,
        ),
      );
    } catch (_) {
      _showUnexpectedError();
    }
  }

  Future<void> _directions(NearbyPoiItem poi) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=${widget.userLat},${widget.userLon}'
      '&destination=${poi.lat},${poi.lng}'
      '&travelmode=walking',
    );
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.nearbySheetNoMapsApp,
        );
      }
    } catch (_) {
      _showUnexpectedError();
    }
  }

  void _showUnexpectedError() {
    if (!mounted) return;
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.error,
      title: context.l10n.commonSomethingWentWrong,
    );
  }

  Future<void> _refresh() async => widget.onRefreshRequested?.call();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final selected = _selectedPoi;
        final selectedMode = selected != null;
        // A restored selection is known before the asynchronous POI snapshot
        // has populated `_pois`. Reserve the focus height from the very first
        // frame so the eventual detail dock never briefly lays out at the
        // compact browse height.
        final selectionRequested =
            selectedMode || widget.selectedPoiXid != null;
        final parentHeight = constraints.maxHeight;
        final paneWidth =
            widget.resolvedPaneWidth ??
            nearbyResultsPaneWidth(
              constraints.biggest,
              shortWindow: context.adaptiveCapabilities.isShortWindow,
            );
        if (paneWidth > 0) {
          _activeSheetScrollController = _landscapeScrollController;
          return Align(
            alignment: Alignment.centerLeft,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: SizedBox(
                  key: const ValueKey('nearby-landscape-panel'),
                  width: paneWidth,
                  height: double.infinity,
                  child: _NearbyDock(
                    selected: selectedMode,
                    expanded: true,
                    child: _buildDockBody(
                      selected,
                      scrollController: _landscapeScrollController,
                      listExpanded: true,
                      landscape: true,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return DraggableScrollableSheet(
          key: const ValueKey('nearby-results-dock'),
          controller: _sheetController,
          initialChildSize: selectionRequested
              ? _selectedSheetFactor
              : nearbyMapSheetLayoutContract.collapsedFactor,
          minChildSize: nearbyMapSheetLayoutContract.collapsedFactor,
          // Keep the physical max stable while a map tap changes selection. A
          // dynamic max below the current drag extent can make Android's sheet
          // controller jump or assert mid-gesture.
          maxChildSize: nearbyMapSheetLayoutContract.expandedFactor,
          // A focused place is intentionally a fixed compact detail card.
          // Browse retains its two snap states.
          snap: !selectedMode,
          snapSizes: selectedMode
              ? null
              : <double>[
                  nearbyMapSheetLayoutContract.collapsedFactor,
                  nearbyMapSheetLayoutContract.expandedFactor,
                ],
          builder: (context, scrollController) {
            _activeSheetScrollController = scrollController;
            final listExpanded =
                !selectedMode &&
                !_isCompactDragActive &&
                _browsePresentationExpanded;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Listener(
                // The map is a platform view below this stack. An opaque
                // listener makes every painted/padded part of the panel a
                // terminal Flutter hit-test target, while the map stays
                // interactive outside it.
                behavior: HitTestBehavior.opaque,
                // This observer only records an intentional top-edge pull.
                // Its single collapse request is sent after pointer-up; the
                // expanded scrollable remains mounted until the .25 detent.
                onPointerDown: _beginExpandedCollapseDrag,
                onPointerMove: _trackExpandedCollapseDrag,
                onPointerUp: _endExpandedCollapseDrag,
                onPointerCancel: _cancelExpandedCollapseDrag,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // Compact content includes a horizontal PageView, so it
                  // needs one directional vertical recognizer that drives the
                  // same sheet controller continuously. The expanded
                  // CustomScrollView is the sole vertical owner once it is
                  // visible.  DraggableScrollableSheet then performs the
                  // native list-at-top to sheet-collapse handoff; no second
                  // pointer observer is allowed to compete with that drag.
                  onVerticalDragStart: !selectedMode && !listExpanded
                      ? (details) =>
                            _beginCollapsedBrowseDrag(details, parentHeight)
                      : null,
                  onVerticalDragUpdate: !selectedMode && !listExpanded
                      ? (details) =>
                            _updateCollapsedBrowseDrag(details, parentHeight)
                      : null,
                  onVerticalDragEnd: !selectedMode && !listExpanded
                      ? _endCollapsedBrowseDrag
                      : null,
                  onVerticalDragCancel: !selectedMode && !listExpanded
                      ? _cancelCollapsedBrowseDrag
                      : null,
                  child: _NearbyDock(
                    selected: selectedMode,
                    expanded: listExpanded,
                    child: _buildDockBody(
                      selected,
                      scrollController: scrollController,
                      listExpanded: listExpanded,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDockBody(
    NearbyPoiItem? selected, {
    required ScrollController scrollController,
    required bool listExpanded,
    bool landscape = false,
  }) {
    if (widget.poisAsync.isLoading && _pois.isEmpty) {
      return _NearbySheetStateScrollView(
        controller: scrollController,
        child: _NearbyDockState(
          key: const ValueKey('nearby-sheet-loading'),
          icon: Icons.radar_rounded,
          title: context.l10n.commonLoading,
          subtitle: context.l10n.nearbyTitle,
          busy: true,
        ),
      );
    }
    if (widget.poisAsync.hasError && _pois.isEmpty) {
      return _NearbySheetStateScrollView(
        controller: scrollController,
        child: _NearbyDockState(
          key: const ValueKey('nearby-sheet-error'),
          icon: Icons.location_searching_rounded,
          title: context.l10n.commonSomethingWentWrong,
          subtitle: context.l10n.commonTryAgainLater,
          actionLabel: context.l10n.nearbySheetRetry,
          onAction: _refresh,
        ),
      );
    }
    if (_pois.isEmpty) {
      return _NearbySheetStateScrollView(
        controller: scrollController,
        child: _NearbyDockState(
          key: const ValueKey('nearby-sheet-empty'),
          icon: Icons.explore_off_rounded,
          title: context.l10n.nearbySheetEmpty,
          subtitle: context.l10n.nearbyTitle,
          actionLabel: context.l10n.nearbySheetRetry,
          onAction: _refresh,
        ),
      );
    }
    if (selected != null) {
      return _NearbySheetStateScrollView(
        controller: scrollController,
        fillViewport: true,
        minimumContentHeight: landscape
            ? 240 * MediaQuery.textScalerOf(context).scale(1)
            : 0,
        child: _NearbyFocusDock(
          key: const ValueKey('nearby-poi-focus-stage'),
          poi: selected,
          distance: LocaleFormatters.distance(
            context,
            LocationService.distanceBetween(
              widget.userLat,
              widget.userLon,
              selected.lat,
              selected.lng,
            ),
          ),
          state: _poiStates[selected.key] ?? const _NearbyPoiLocalState(),
          busy: _busyPoiKeys.contains(selected.key),
          onBack: _showAll,
          onMemory: () => _runPoiAction(selected, () => _addMemory(selected)),
          onDetails: () =>
              _runPoiAction(selected, () => _viewDetails(selected)),
          onDirections: () =>
              _runPoiAction(selected, () => _directions(selected)),
          onWishlist: () => _runPoiAction(selected, () => _wishlist(selected)),
        ),
      );
    }

    return _NearbyBrowseSheet(
      controller: scrollController,
      count: _pois.length,
      pois: _pois,
      expanded: listExpanded,
      pages: _pages,
      pageController: _pageController,
      pageIndex: _pageIndex,
      refreshing: widget.poisAsync.isLoading && _pois.isNotEmpty,
      onRefresh: _refresh,
      onToggleExpanded: landscape ? null : _toggleBrowsePanel,
      onPageChanged: (index) => setState(() => _pageIndex = index),
      userLat: widget.userLat,
      userLon: widget.userLon,
      onPoiSelected: _selectPoi,
    );
  }
}

class _NearbyDock extends StatelessWidget {
  final bool selected;
  final bool expanded;
  final Widget child;

  const _NearbyDock({
    required this.selected,
    required this.expanded,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      key: const ValueKey('nearby-results-dock-surface'),
      container: true,
      label: context.l10n.nearbySheetTitle,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.surfaceRaised, colors.surfaceGlassLike],
          ),
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: selected
                ? colors.accentWarm.withValues(alpha: 0.52)
                : colors.outlineSoft,
          ),
          boxShadow: AppShadows.raisedPanel,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          // DraggableScrollableSheet gives one controller to exactly one
          // scrollable. Retaining an outgoing child would attach it twice.
          child: KeyedSubtree(
            key: ValueKey('nearby-dock-$selected-$expanded'),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _NearbySheetStateScrollView extends StatelessWidget {
  final bool fillViewport;
  final double minimumContentHeight;
  final ScrollController controller;
  final Widget child;

  const _NearbySheetStateScrollView({
    this.fillViewport = false,
    this.minimumContentHeight = 0,
    required this.controller,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        controller: controller,
        // State content often has no natural scroll extent. Keep its supplied
        // controller always scrollable so the sheet can still receive a drag
        // and settle cleanly instead of leaving a vertical gesture dead zone.
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        padding: EdgeInsets.zero,
        children: [
          if (fillViewport)
            SizedBox(
              height: constraints.maxHeight < minimumContentHeight
                  ? minimumContentHeight
                  : constraints.maxHeight,
              child: child,
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: child,
            ),
        ],
      ),
    );
  }
}

/// One scrollable owns the sheet controller in both browse states.  Keeping
/// that controller attached to one CustomScrollView prevents the gesture
/// handoff from being interrupted by a ListView/CustomScrollView replacement.
class _NearbyBrowseSheet extends StatelessWidget {
  final ScrollController controller;
  final int count;
  final List<NearbyPoiItem> pois;
  final bool expanded;
  final List<List<NearbyPoiItem>> pages;
  final PageController pageController;
  final int pageIndex;
  final bool refreshing;
  final Future<void> Function() onRefresh;
  final VoidCallback? onToggleExpanded;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<NearbyPoiItem> onPoiSelected;
  final double userLat;
  final double userLon;

  const _NearbyBrowseSheet({
    required this.controller,
    required this.count,
    required this.pois,
    required this.expanded,
    required this.pages,
    required this.pageController,
    required this.pageIndex,
    required this.refreshing,
    required this.onRefresh,
    required this.onToggleExpanded,
    required this.onPageChanged,
    required this.onPoiSelected,
    required this.userLat,
    required this.userLon,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      // The compact rail contains a horizontal PageView. Its parent handles
      // the distinct vertical drag and drives the same sheet controller with
      // normalized extent updates, so this viewport must not enter the
      // vertical gesture arena. Expanded mode restores an always-scrollable
      // viewport for reliable top-edge downward handoff, even with 1–5 rows.
      physics: expanded
          ? const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics())
          : const NeverScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
              expanded ? AppSpacing.sm : AppSpacing.xxs,
            ),
            child: _NearbySheetHeader(
              count: count,
              refreshing: refreshing,
              onRefresh: onRefresh,
              expanded: expanded,
              onToggleExpanded: onToggleExpanded,
            ),
          ),
        ),
        if (expanded)
          SliverPadding(
            key: const ValueKey('nearby-expanded-list'),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.sm,
              0,
              AppSpacing.sm,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
            ),
            sliver: SliverList.separated(
              itemCount: pois.length,
              itemBuilder: (context, index) {
                final poi = pois[index];
                return _NearbyExpandedPoiTile(
                  poi: poi,
                  distance: LocaleFormatters.distance(
                    context,
                    LocationService.distanceBetween(
                      userLat,
                      userLon,
                      poi.lat,
                      poi.lng,
                    ),
                  ),
                  onTap: () => onPoiSelected(poi),
                );
              },
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            ),
          )
        else
          SliverFillRemaining(
            // PageView requires a bounded scroll-body viewport; the
            // non-scroll-body form asks it for an unsupported intrinsic size.
            hasScrollBody: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                0,
                AppSpacing.sm,
                AppSpacing.md,
              ),
              child: _NearbyPageRail(
                pages: pages,
                controller: pageController,
                pageIndex: pageIndex,
                userLat: userLat,
                userLon: userLon,
                onPageChanged: onPageChanged,
                onPoiSelected: onPoiSelected,
              ),
            ),
          ),
      ],
    );
  }
}

class _NearbySheetHeader extends StatelessWidget {
  final int count;
  final bool refreshing;
  final Future<void> Function() onRefresh;
  final bool expanded;
  final VoidCallback? onToggleExpanded;

  const _NearbySheetHeader({
    required this.count,
    required this.refreshing,
    required this.onRefresh,
    required this.expanded,
    this.onToggleExpanded,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.6;
    // The compact sheet spends its vertical budget on place names, not its
    // count label. Text scaling gets a modestly taller header without making
    // the rail collapse into icon-only cards.
    final headerHeight = largeText ? 52.0 : 36.0;
    final actionLabel = expanded
        ? context.l10n.nearbySheetCollapse
        : context.l10n.nearbySheetExpand;
    return Semantics(
      button: onToggleExpanded != null,
      label: context.l10n.nearbySheetTitle,
      value: onToggleExpanded == null ? null : actionLabel,
      onTap: onToggleExpanded,
      child: GestureDetector(
        key: const ValueKey('nearby-sheet-toggle'),
        behavior: HitTestBehavior.opaque,
        onTap: onToggleExpanded,
        child: SizedBox(
          height: largeText ? 58 : 44,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: AnimatedContainer(
                  duration: AppMotion.fast,
                  width: expanded ? 42 : 34,
                  height: 4,
                  decoration: BoxDecoration(
                    color: expanded ? colors.accentWarm : colors.outlineStrong,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                height: headerHeight,
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.accentWarm.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Icon(
                        Icons.explore_rounded,
                        size: 17,
                        color: colors.accentWarm,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        context.l10n.nearbySheetFound(count),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle(
                          colors.textPrimary,
                        ).copyWith(fontSize: expanded ? 17 : 15),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints.tightFor(
                        width: 44,
                        height: headerHeight,
                      ),
                      tooltip: context.l10n.nearbySheetRefreshTooltip,
                      onPressed: refreshing
                          ? null
                          : () => unawaited(onRefresh()),
                      icon: refreshing
                          ? SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.accentWarm,
                              ),
                            )
                          : Icon(
                              Icons.refresh_rounded,
                              size: 20,
                              color: colors.iconPrimary,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NearbyPageRail extends StatelessWidget {
  final List<List<NearbyPoiItem>> pages;
  final PageController controller;
  final int pageIndex;
  final double userLat;
  final double userLon;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<NearbyPoiItem> onPoiSelected;

  const _NearbyPageRail({
    required this.pages,
    required this.controller,
    required this.pageIndex,
    required this.userLat,
    required this.userLon,
    required this.onPageChanged,
    required this.onPoiSelected,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Landscape and sheet transitions can leave only a few pixels below
        // the header. Reveal the rail only when a readable row fits.
        if (constraints.maxHeight < 24) return const SizedBox.shrink();
        return Column(
          children: [
            Expanded(
              child: PageView.builder(
                key: const ValueKey('nearby-compact-explorer'),
                controller: controller,
                itemCount: pages.length,
                onPageChanged: onPageChanged,
                itemBuilder: (context, index) => _NearbyCompactPage(
                  pois: pages[index],
                  userLat: userLat,
                  userLon: userLon,
                  onPoiSelected: onPoiSelected,
                ),
              ),
            ),
            if (pages.length > 1 && constraints.maxHeight >= 53) ...[
              const SizedBox(height: 4),
              _NearbyPageIndicator(count: pages.length, index: pageIndex),
            ],
          ],
        );
      },
    );
  }
}

class _NearbyCompactPage extends StatelessWidget {
  final List<NearbyPoiItem> pois;
  final double userLat;
  final double userLon;
  final ValueChanged<NearbyPoiItem> onPoiSelected;

  const _NearbyCompactPage({
    required this.pois,
    required this.userLat,
    required this.userLon,
    required this.onPoiSelected,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The compact rail should fit its content, not stretch a three-place
        // card into a tall, mostly empty tile. The available height remains
        // the hard ceiling for short/landscape viewports.
        // One and two results use wider cards, not taller ones. One stable
        // card height keeps the colored rail and its white dock balanced.
        // Three-column pages need enough vertical room for long destination
        // names (for example, “Feza Gürsey Bilim Merkezi”) without making
        // the typography feel crushed.
        const preferredCardHeight = 102.0;
        final cardHeight = constraints.maxHeight < preferredCardHeight
            ? constraints.maxHeight
            : preferredCardHeight;
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: cardHeight,
            child: Row(
              children: [
                for (var index = 0; index < pois.length; index++) ...[
                  Expanded(
                    child: _NearbyCompactCard(
                      poi: pois[index],
                      compact: pois.length == 3,
                      distance: LocaleFormatters.distance(
                        context,
                        LocationService.distanceBetween(
                          userLat,
                          userLon,
                          pois[index].lat,
                          pois[index].lng,
                        ),
                      ),
                      onTap: () => onPoiSelected(pois[index]),
                    ),
                  ),
                  if (index != pois.length - 1)
                    const SizedBox(width: AppSpacing.xs),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NearbyCompactCard extends StatelessWidget {
  final NearbyPoiItem poi;
  final bool compact;
  final String distance;
  final VoidCallback onTap;

  const _NearbyCompactCard({
    required this.poi,
    required this.compact,
    required this.distance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final icon = _iconForPoiType(poi.type);
    final tone = _toneForPoiType(context, poi.type);
    return Semantics(
      key: ValueKey('nearby-compact-poi-${poi.key}'),
      button: true,
      label: poi.resolvedName,
      child: Material(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Keep the POI name present even on compact landscape/small
              // viewports. It may use fewer visible lines, but it should
              // never degrade into an unexplained icon-only destination.
              if (constraints.maxHeight < 60) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Icon(icon, size: 15, color: tone),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          poi.resolvedName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption(colors.textPrimary)
                              .copyWith(
                                fontSize: 10.8,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  8,
                  compact ? 7 : 8,
                  8,
                  compact ? 6 : 8,
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: compact ? 22 : 28,
                      child: Row(
                        children: [
                          Container(
                            width: compact ? 22 : 28,
                            height: compact ? 22 : 28,
                            decoration: BoxDecoration(
                              color: tone.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Icon(
                              icon,
                              size: compact ? 14 : 17,
                              color: tone,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              distance,
                              maxLines: 1,
                              textAlign: TextAlign.right,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption(
                                colors.textMuted,
                              ).copyWith(fontSize: compact ? 9.5 : 10.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 4 : 5),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          poi.resolvedName,
                          maxLines: compact ? 3 : 4,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption(colors.textPrimary)
                              .copyWith(
                                fontSize: compact ? 12.4 : 13.4,
                                fontWeight: FontWeight.w700,
                                height: compact ? 1.08 : 1.15,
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
      ),
    );
  }
}

class _NearbyPageIndicator extends StatelessWidget {
  final int count;
  final int index;

  const _NearbyPageIndicator({required this.count, required this.index});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      label: '${index + 1} / $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var page = 0; page < count; page++)
            Container(
              width: page == index ? 14 : 5,
              height: 5,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: page == index
                    ? colors.primaryActionDark
                    : colors.outlineStrong,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
        ],
      ),
    );
  }
}

class _NearbyExpandedPoiTile extends StatelessWidget {
  final NearbyPoiItem poi;
  final String distance;
  final VoidCallback onTap;

  const _NearbyExpandedPoiTile({
    required this.poi,
    required this.distance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final tone = _toneForPoiType(context, poi.type);
    return Semantics(
      button: true,
      label: poi.resolvedName,
      child: Material(
        color: tone.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(_iconForPoiType(poi.type), color: tone),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poi.resolvedName,
                        // The full, vertical list is the readability mode:
                        // never turn a long POI name back into a mystery.
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle(colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Icon(
                            Icons.near_me_rounded,
                            size: 14,
                            color: colors.iconMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            distance,
                            style: AppTypography.caption(colors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(Icons.arrow_forward_ios_rounded, size: 15, color: tone),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NearbyFocusDock extends StatelessWidget {
  final NearbyPoiItem poi;
  final String distance;
  final _NearbyPoiLocalState state;
  final bool busy;
  final VoidCallback onBack;
  final VoidCallback onMemory;
  final VoidCallback onDetails;
  final VoidCallback onDirections;
  final VoidCallback onWishlist;

  const _NearbyFocusDock({
    super.key,
    required this.poi,
    required this.distance,
    required this.state,
    required this.busy,
    required this.onBack,
    required this.onMemory,
    required this.onDetails,
    required this.onDirections,
    required this.onWishlist,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final tone = _toneForPoiType(context, poi.type);
    return LayoutBuilder(
      builder: (context, constraints) {
        // A selection can be made while the dock is still travelling from its
        // compact three-card size to its focus size. Do not force four action
        // buttons into that transient height; reveal them once the panel has
        // intentionally grown, rather than overflowing during the animation.
        final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.6;
        // Include the title/header and both 42dp action rows in the admission
        // threshold. A fractional animated height just above 160 previously
        // admitted 162dp of content and produced a sub-pixel overflow.
        final showActions = constraints.maxHeight >= (largeText ? 228 : 164);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: tone,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 42,
                    height: 42,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: onBack,
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: colors.iconPrimary,
                      ),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tone.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(_iconForPoiType(poi.type), color: tone),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          poi.resolvedName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.cardTitle(
                            colors.textPrimary,
                          ).copyWith(fontSize: 17, height: 1.12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          distance,
                          style: AppTypography.caption(colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (showActions) ...[
                // Keep the title anchored to the top while centering the
                // action grid in the remaining height of the focus card.
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _NearbyFocusAction(
                                icon: Icons.add_a_photo_rounded,
                                label: context.l10n.nearbySheetAddMemory,
                                onPressed: busy ? null : onMemory,
                                tone: tone,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: _NearbyFocusAction(
                                icon: Icons.article_outlined,
                                label: context.l10n.travelMapDetails,
                                onPressed: busy ? null : onDetails,
                                tone: tone,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Expanded(
                              child: _NearbyFocusAction(
                                icon: Icons.directions_walk_rounded,
                                label: context.l10n.nearbySheetDirections,
                                onPressed: busy ? null : onDirections,
                                tone: tone,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: _NearbyFocusAction(
                                icon: state.isWishlisted
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_add_outlined,
                                label: state.isWishlisted
                                    ? context.l10n.nearbySheetWishlistedAction
                                    : context.l10n.nearbySheetWishlist,
                                onPressed: busy ? null : onWishlist,
                                tone: tone,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _NearbyFocusAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color tone;

  const _NearbyFocusAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            height: 42,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: tone, size: 18),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(
                        colors.textPrimary,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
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

class _NearbyDockState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool busy;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  const _NearbyDockState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.busy = false,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          if (busy)
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colors.accentWarm,
              ),
            )
          else
            Icon(icon, color: colors.iconPrimary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.buttonLabel(colors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(colors.textSecondary),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: () => unawaited(onAction!()),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class _NearbyPoiLocalState {
  final String? poiId;
  final bool isWishlisted;

  const _NearbyPoiLocalState({this.poiId, this.isWishlisted = false});

  factory _NearbyPoiLocalState.fromNearbyItem(NearbyPoiItem item) {
    return _NearbyPoiLocalState(
      poiId: item.localPoiId,
      isWishlisted: item.isWishlisted,
    );
  }
}

IconData _iconForPoiType(String type) {
  return poiCategoryIcon(type, outlined: true);
}

Color _toneForPoiType(BuildContext context, String type) {
  return poiCategoryColor(context, type);
}
