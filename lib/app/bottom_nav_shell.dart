import 'design/app_display_regions.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/services/app_haptics.dart';
import '../core/map_engine/performance/map_engine_prewarmer.dart';
import '../core/motion/motion_transaction.dart';
import '../core/widgets/motion_widgets.dart';
import '../features/memory/application/create_memory_entry_flow.dart';
import '../features/memory/presentation/create_memory_sheet.dart';
import '../l10n/app_localizations.dart';
import 'design/app_design.dart';
import 'navigation/navigation_transaction_coordinator.dart';
import 'providers/settings_providers.dart';
import 'shell_bottom_chrome_metrics.dart';

class BottomNavShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const BottomNavShell({super.key, required this.navigationShell});

  @override
  ConsumerState<BottomNavShell> createState() => _BottomNavShellState();
}

class _BottomNavShellState extends ConsumerState<BottomNavShell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _tabNames = ['home', 'globe', 'memories', 'nearby'];
  // The shell's observer is allowed to own platform-back only while one of
  // its actual branch roots is visible. A pushed map/detail route can still
  // leave this widget's ModalRoute current in GoRouter's shell topology, so
  // ModalRoute.isCurrent alone is not a sufficient ownership boundary.
  static const _shellRootPaths = {'/home', '/globe', '/memories', '/nearby'};
  static const Object _branchTransactionKey = 'shell-branch-navigation';
  static const CreateMemoryEntryFlow _createMemoryEntryFlow =
      CreateMemoryEntryFlow();

  late final AnimationController _tabBackController;
  bool _handlingPredictiveTabBack = false;
  NavigationTransactionCoordinator? _transactions;
  GoRouter? _router;
  ModalRoute<dynamic>? _modalRoute;
  bool _reduceMotion = false;
  double _viewInsetBottom = 0;
  bool _elementActive = false;
  MotionTransaction? _backTransaction;

  @override
  void initState() {
    super.initState();
    _elementActive = true;
    WidgetsBinding.instance.addObserver(this);
    _tabBackController = AnimationController(
      vsync: this,
      value: 0,
      duration: AppMotion.predictiveBackCancel,
    );
    _scheduleCurrentTabSync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Resolve inherited dependencies only while this element is active. Android
    // predictive-back and delayed pointer-up callbacks may arrive after
    // deactivate() but before dispose(), where `mounted` is still true and an
    // inherited lookup would throw.
    _elementActive = true;
    _transactions = AppNavigationTransactionScope.maybeOf(context);
    _router = GoRouter.maybeOf(context);
    _modalRoute = ModalRoute.of(context);
    _reduceMotion = AppMotion.reduceMotionOf(context);
    _viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
  }

  @override
  void deactivate() {
    _elementActive = false;
    _handlingPredictiveTabBack = false;
    // Updating an animation value here notifies AnimatedBuilder listeners
    // while Flutter is removing this element, which can request a rebuild in
    // the middle of the ancestor's build pass. Stopping is safe; a later
    // gesture or activation owns the visual reset.
    _tabBackController.stop();
    _finishBackTransaction(MotionTransactionOutcome.interrupted);
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _elementActive = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_elementActive || _handlingPredictiveTabBack) return;
      _tabBackController.value = 0;
    });
  }

  @override
  void didUpdateWidget(covariant BottomNavShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigationShell.currentIndex !=
        widget.navigationShell.currentIndex) {
      _scheduleCurrentTabSync();
    }
  }

  @override
  void dispose() {
    _elementActive = false;
    WidgetsBinding.instance.removeObserver(this);
    _tabBackController.dispose();
    _finishBackTransaction(MotionTransactionOutcome.interrupted);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _saveCurrentSession();
    }
  }

  /// Handles the one real branch mutation. Both an ordinary back invocation
  /// and a committed predictive gesture may reach this method in the same
  /// frame; the shared transaction keeps that handoff idempotent without
  /// taking ownership away from pushed detail routes.
  Future<bool> _switchToHomeBranch() async {
    final transactions = _transactions;
    if (!_elementActive || transactions == null) return false;
    final result = await transactions.runExclusive<bool>(
      key: _branchTransactionKey,
      operation: () async {
        if (!mounted ||
            !_elementActive ||
            widget.navigationShell.currentIndex == 0) {
          return false;
        }
        widget.navigationShell.goBranch(0);
        await transactions.settleMutation();
        return true;
      },
    );
    return result.value ?? false;
  }

  /// This observer owns only the visible non-Home tab root. A route-location
  /// check is required in addition to [ModalRoute.isCurrent]: a pushed route
  /// (such as Country Map) can share the shell's current modal route under
  /// GoRouter's shell topology.
  bool _canOwnPredictiveTabBack() {
    final activePath = _router?.routeInformationProvider.value.uri.path;
    if (!mounted ||
        !_elementActive ||
        _handlingPredictiveTabBack ||
        widget.navigationShell.currentIndex == 0 ||
        !_shellRootPaths.contains(activePath) ||
        _viewInsetBottom > 0 ||
        _modalRoute?.isCurrent != true) {
      return false;
    }
    return !(_transactions?.isBusy ?? false);
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (!_canOwnPredictiveTabBack()) return false;

    _handlingPredictiveTabBack = true;
    _finishBackTransaction(MotionTransactionOutcome.interrupted);
    _backTransaction = MotionTransactionRegistry.begin(
      name: 'shell_predictive_back',
      source: _tabNames[widget.navigationShell.currentIndex],
      target: _tabNames.first,
      ownership: AppMotionOwnership.gesture,
    );
    _tabBackController
      ..stop()
      ..value = _reduceMotion
          ? 0
          : backEvent.progress.clamp(0.0, 1.0).toDouble();
    _backTransaction?.updateProgress(_tabBackController.value);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!_handlingPredictiveTabBack || !mounted || !_elementActive) return;
    if (_reduceMotion) return;
    _tabBackController.value = backEvent.progress.clamp(0.0, 1.0).toDouble();
    _backTransaction?.updateProgress(_tabBackController.value);
  }

  @override
  void handleCommitBackGesture() {
    if (!_handlingPredictiveTabBack) return;
    unawaited(_commitPredictiveTabBack());
  }

  Future<void> _commitPredictiveTabBack() async {
    try {
      if (!_reduceMotion && _tabBackController.value < 1) {
        final remaining = 1 - _tabBackController.value;
        await _tabBackController.animateTo(
          1,
          duration: AppMotion.predictiveBackCommit * remaining,
          curve: AppMotion.gestureCommitCurve,
        );
      }
      if (!mounted || !_elementActive) return;

      // The haptic is tied to a successful branch handoff, never to a
      // cancelled/duplicate system callback.
      final switched = await _switchToHomeBranch();
      if (switched && mounted) {
        _backTransaction?.updateProgress(1);
        _finishBackTransaction(MotionTransactionOutcome.committed);
        unawaited(AppHaptics.selection());
      } else {
        _finishBackTransaction(MotionTransactionOutcome.interrupted);
      }
    } finally {
      if (mounted && _elementActive) {
        _handlingPredictiveTabBack = false;
        _tabBackController.value = 0;
      }
    }
  }

  @override
  void handleCancelBackGesture() {
    if (!_handlingPredictiveTabBack) return;
    _handlingPredictiveTabBack = false;
    _finishBackTransaction(MotionTransactionOutcome.cancelled);
    final progress = _tabBackController.value;
    if (progress == 0 || _reduceMotion || !_elementActive) {
      _tabBackController.value = 0;
      return;
    }
    unawaited(
      _tabBackController.animateTo(
        0,
        duration: AppMotion.predictiveBackCancel * progress,
        curve: AppMotion.gestureCancelCurve,
      ),
    );
  }

  void _finishBackTransaction(MotionTransactionOutcome outcome) {
    final transaction = _backTransaction;
    _backTransaction = null;
    transaction?.finish(outcome);
  }

  void _saveCurrentSession() {
    try {
      final index = widget.navigationShell.currentIndex;
      if (index < 0 || index >= _tabNames.length) return;
      final tabName = _tabNames[index];
      ref.read(sessionServiceProvider).updateTab(tabName, force: true);
      debugPrint('Session auto-saved (tab: $tabName, lifecycle)');
    } catch (e) {
      debugPrint('Session save error: $e');
    }
  }

  void _scheduleCurrentTabSync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final index = widget.navigationShell.currentIndex;
      if (index < 0 || index >= _tabNames.length) return;
      final nextTab = _tabNames[index];
      if (ref.read(currentTabProvider) != nextTab) {
        ref.read(currentTabProvider.notifier).update(nextTab);
      }
    });
  }

  void _selectBranch(int index) {
    unawaited(_selectBranchTransaction(index));
  }

  Future<void> _selectBranchTransaction(int index) async {
    final transactions = _transactions;
    if (!_elementActive || transactions == null) return;
    await transactions.runExclusive<void>(
      key: _branchTransactionKey,
      operation: () async {
        if (!mounted || index < 0 || index >= _tabNames.length) return;
        final currentIndex = widget.navigationShell.currentIndex;
        if (index == 3 && currentIndex != index) {
          // The user has committed to the MapLibre-backed Nearby surface.
          // Do not await: engine startup should overlap branch navigation and
          // the independent location fix.
          unawaited(MapEnginePrewarmer.request(reason: 'nearby_tab_selected'));
        }
        if (index == currentIndex) {
          unawaited(AppHaptics.confirm());
        } else {
          unawaited(AppHaptics.selection());
        }
        if (!mounted) return;
        widget.navigationShell.goBranch(
          index,
          initialLocation: index == currentIndex,
        );
        ref.read(sessionServiceProvider).updateTab(_tabNames[index]);
        ref.read(currentTabProvider.notifier).update(_tabNames[index]);
        await transactions.settleMutation();
      },
    );
  }

  Future<void> _showCreateSheet() async {
    final transactions = _transactions;
    if (!_elementActive || transactions == null) return;
    await _createMemoryEntryFlow.launch(
      context: context,
      transactions: transactions,
      showChooser: (context) {
        unawaited(AppHaptics.confirm());
        return showCreateMemorySheet(context);
      },
      startRoute: (context, location) {
        if (location == '/nearby') {
          unawaited(
            MapEnginePrewarmer.request(reason: 'nearby_create_flow_selected'),
          );
        }
        if (location == '/nearby' || location == '/globe') {
          GoRouter.of(context).go(location);
        } else {
          unawaited(GoRouter.of(context).push<void>(location));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentIndex = widget.navigationShell.currentIndex;
    final isHomeBranch = currentIndex == 0;
    final isAtlasBranch = currentIndex == 1;
    final chromeMetrics = ShellChromeMetrics.fromMediaQuery(
      MediaQuery.of(context),
    );

    final transactions = AppNavigationTransactionScope.of(context);
    final createFlowBusy = transactions.isActive(
      CreateMemoryEntryFlow.transactionKey,
    );

    final destinations = <_ShellDestination>[
      _ShellDestination(
        label: l10n.navHome,
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
      ),
      _ShellDestination(
        label: l10n.navAtlas,
        icon: Icons.public_outlined,
        selectedIcon: Icons.public_rounded,
      ),
      _ShellDestination(
        label: l10n.navMemories,
        icon: Icons.collections_bookmark_outlined,
        selectedIcon: Icons.collections_bookmark_rounded,
      ),
      _ShellDestination(
        label: l10n.navNearby,
        icon: Icons.location_on_outlined,
        selectedIcon: Icons.location_on_rounded,
      ),
    ];
    final usesRail = chromeMetrics.navigationMode == AppNavigationMode.sideRail;
    return ShellChromeScope(
      metrics: chromeMetrics,
      child: PopScope<void>(
        canPop: isHomeBranch,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop ||
              widget.navigationShell.currentIndex == 0 ||
              _handlingPredictiveTabBack) {
            return;
          }
          unawaited(_switchToHomeBranch());
        },
        child: Scaffold(
          extendBody: true,
          // The retained Atlas WebView is a hardware platform surface, not a
          // text editor. Some Android WebView builds briefly request IME focus
          // during attach; resizing the shell for that transient inset can
          // leave the native surface permanently clipped. Other branches keep
          // the ordinary keyboard-resize behavior for their actual inputs.
          resizeToAvoidBottomInset: !isAtlasBranch,
          body: AppRegionShell(
            supportsMultipleRegions: currentIndex == 0 || currentIndex == 3,
            navigationWidth: usesRail
                ? chromeMetrics.leadingNavigationExtent
                : 0,
            navigation: usesRail
                ? _EditorialSideRail(
                    selectedIndex: currentIndex,
                    onDestinationSelected: _selectBranch,
                    onCreatePressed: createFlowBusy ? null : _showCreateSheet,
                    destinations: destinations,
                  )
                : const SizedBox.shrink(),
            content: _PredictiveTabBackSurface(
              animation: _tabBackController,
              currentIndex: currentIndex,
              child: widget.navigationShell,
            ),
          ),
          bottomNavigationBar: usesRail
              ? null
              : _EditorialBottomNav(
                  metrics: chromeMetrics,
                  selectedIndex: currentIndex,
                  onDestinationSelected: _selectBranch,
                  onCreatePressed: createFlowBusy ? null : _showCreateSheet,
                  destinations: destinations,
                ),
        ),
      ),
    );
  }
}

/// Publishes branch-back progress to the navigator container. The container
/// reveals the retained Home navigator itself, so predictive back previews the
/// real destination rather than a decorative label or reconstructed mock.
class _PredictiveTabBackSurface extends StatelessWidget {
  final Animation<double> animation;
  final int currentIndex;
  final Widget child;

  const _PredictiveTabBackSurface({
    required this.animation,
    required this.currentIndex,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return _ShellBackPreviewScope(
      animation: animation,
      currentIndex: currentIndex,
      child: child,
    );
  }
}

class _ShellBackPreviewScope extends InheritedWidget {
  final Animation<double> animation;
  final int currentIndex;

  const _ShellBackPreviewScope({
    required this.animation,
    required this.currentIndex,
    required super.child,
  });

  static _ShellBackPreviewScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShellBackPreviewScope>();

  @override
  bool updateShouldNotify(_ShellBackPreviewScope oldWidget) =>
      animation != oldWidget.animation ||
      currentIndex != oldWidget.currentIndex;
}

/// StatefulShellRoute container that keeps every branch mounted and reveals
/// the actual Home branch during predictive back. Hidden branches remain
/// offstage with tickers disabled, matching GoRouter's indexed-stack lifecycle.
Widget appShellNavigatorContainerBuilder(
  BuildContext context,
  StatefulNavigationShell navigationShell,
  List<Widget> children,
) {
  final preview = _ShellBackPreviewScope.maybeOf(context);
  final animation = preview?.animation ?? const AlwaysStoppedAnimation(0);
  return AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final currentIndex = navigationShell.currentIndex;
      final reduceMotion = AppMotion.reduceMotionOf(context);
      final progress = reduceMotion || currentIndex == 0
          ? 0.0
          : animation.value.clamp(0.0, 1.0).toDouble();

      Widget retainedBranch(int index, {required bool active}) {
        return Offstage(
          offstage: !active,
          child: TickerMode(enabled: active, child: children[index]),
        );
      }

      final layers = <Widget>[
        for (var index = 1; index < children.length; index++)
          retainedBranch(index, active: currentIndex == index),
      ];
      final homeIsCurrent = currentIndex == 0;
      layers.add(
        Positioned.fill(
          child: Offstage(
            offstage: !homeIsCurrent && progress == 0,
            child: TickerMode(
              enabled: homeIsCurrent,
              child: IgnorePointer(
                ignoring: !homeIsCurrent,
                child: ExcludeSemantics(
                  excluding: !homeIsCurrent,
                  child: ClipRect(
                    clipper: _HorizontalProgressClipper(
                      homeIsCurrent ? 1 : progress,
                    ),
                    child: RepaintBoundary(child: children.first),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return Stack(fit: StackFit.expand, children: layers);
    },
  );
}

class _HorizontalProgressClipper extends CustomClipper<Rect> {
  final double progress;

  const _HorizontalProgressClipper(this.progress);

  @override
  Rect getClip(Size size) => Rect.fromLTWH(
    0,
    0,
    size.width * Curves.easeOutCubic.transform(progress),
    size.height,
  );

  @override
  bool shouldReclip(_HorizontalProgressClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _ShellDestination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _ShellDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

class _EditorialBottomNav extends StatelessWidget {
  final ShellChromeMetrics metrics;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback? onCreatePressed;
  final List<_ShellDestination> destinations;

  const _EditorialBottomNav({
    required this.metrics,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onCreatePressed,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final compactLandscape = metrics.compactLandscape;
    final nearbyEmbedded = selectedIndex == 3;
    final embeddedCreate = compactLandscape || nearbyEmbedded;
    final spatialDuration = AppMotion.schemeOf(
      context,
    ).resolve(kind: AppMotionKind.spatial).duration;
    final totalHeight = metrics.barHeight + metrics.topProjection;
    final barHeight = nearbyEmbedded
        ? math.min(totalHeight, math.max(metrics.barHeight, 76.0))
        : metrics.barHeight;
    final navShadow = dark
        ? <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.38),
              blurRadius: 28,
              offset: const Offset(0, -8),
            ),
          ]
        : AppShadows.raisedPanel;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          compactLandscape ? AppSpacing.xxs : AppSpacing.sm,
        ),
        child: SizedBox(
          height: totalHeight,
          child: Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Builder(
                  builder: (context) {
                    final surface = AnimatedContainer(
                      key: const ValueKey('bottom-navigation-surface'),
                      duration: spatialDuration,
                      curve: AppMotion.componentCurve,
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: colors.surfaceGlassLike,
                        borderRadius: BorderRadius.circular(AppRadius.xxl),
                        border: Border.all(color: colors.outlineSoft),
                        boxShadow: navShadow,
                      ),
                      child: Padding(
                        padding: EdgeInsets.zero,
                        child: Row(
                          children: [
                            Expanded(child: _NavItem(index: 0, owner: this)),
                            Expanded(child: _NavItem(index: 1, owner: this)),
                            SizedBox(width: embeddedCreate ? 60 : 64),
                            Expanded(child: _NavItem(index: 2, owner: this)),
                            Expanded(child: _NavItem(index: 3, owner: this)),
                          ],
                        ),
                      ),
                    );
                    // Nearby embeds the create control in the navigation
                    // surface and therefore has no notch. Clip it explicitly
                    // to the capsule; a null ClipPath clipper falls back to a
                    // rectangular bounds clip and can expose a square backing
                    // over full-bleed maps.
                    if (embeddedCreate) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.xxl),
                        clipBehavior: Clip.antiAlias,
                        child: surface,
                      );
                    }
                    return ClipPath(
                      clipper: const _BottomNavNotchClipper(),
                      child: surface,
                    );
                  },
                ),
              ),
              AnimatedPositioned(
                duration: spatialDuration,
                curve: AppMotion.componentCurve,
                top: embeddedCreate
                    ? totalHeight -
                          barHeight +
                          (barHeight - metrics.createButtonDiameter) / 2
                    : -2,
                child: _NavCreateButton(
                  diameter: metrics.createButtonDiameter,
                  embedded: embeddedCreate,
                  onPressed: onCreatePressed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavNotchClipper extends CustomClipper<Path> {
  const _BottomNavNotchClipper();

  @override
  Path getClip(Size size) {
    final base = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(AppRadius.xxl),
        ),
      );
    final notch = Path()
      ..addOval(Rect.fromCircle(center: Offset(size.width / 2, 0), radius: 30));
    return Path.combine(PathOperation.difference, base, notch);
  }

  @override
  bool shouldReclip(covariant _BottomNavNotchClipper oldClipper) => false;
}

class _NavItem extends StatelessWidget {
  final int index;
  final _EditorialBottomNav owner;

  const _NavItem({required this.index, required this.owner});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final destination = owner.destinations[index];
    final selected = index == owner.selectedIndex;
    final foreground = selected ? colors.textPrimary : colors.textSecondary;
    final iconColor = selected ? colors.primaryActionDark : colors.iconMuted;
    final compactLandscape = owner.metrics.compactLandscape;
    final selectionDuration = AppMotion.schemeOf(
      context,
    ).resolve(kind: AppMotionKind.effects).duration;

    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      excludeSemantics: true,
      sortKey: OrdinalSortKey(index < 2 ? index.toDouble() : index + 1.0),
      child: InkWell(
        onTap: () => owner.onDestinationSelected(index),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: selectionDuration,
                curve: AppMotion.standardEnterCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? colors.primaryActionDark.withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  color: iconColor,
                  size: 22,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                destination.label,
                key: ValueKey('bottom-nav-label-$index'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.caption(foreground).copyWith(
                  fontSize: compactLandscape ? 10 : 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavCreateButton extends StatelessWidget {
  final double diameter;
  final bool embedded;
  final VoidCallback? onPressed;

  const _NavCreateButton({
    required this.diameter,
    required this.embedded,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Semantics(
      button: true,
      label: context.l10n.createMemorySheetTitle,
      excludeSemantics: true,
      sortKey: const OrdinalSortKey(2),
      child: PressableScale(
        pressedScale: 0.92,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.primaryActionDark,
            boxShadow: embedded ? null : AppShadows.floatingAction,
            border: embedded
                ? Border.all(
                    color: colors.primaryActionForeground.withValues(
                      alpha: 0.28,
                    ),
                  )
                : null,
          ),
          child: SizedBox.square(
            dimension: diameter,
            child: IconButton(
              onPressed: onPressed,
              icon: Icon(
                Icons.add_rounded,
                color: colors.primaryActionForeground,
                size: math.min(34, diameter * 0.56),
              ),
              splashRadius: diameter / 2,
              tooltip: context.l10n.createMemorySheetTitle,
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorialSideRail extends StatelessWidget {
  const _EditorialSideRail({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onCreatePressed,
    required this.destinations,
  });
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback? onCreatePressed;
  final List<_ShellDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Material(
      key: const ValueKey('side-navigation-rail'),
      color: colors.surfaceRaised,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          child: Column(
            children: [
              IconButton.filled(
                tooltip: context.l10n.createMemorySheetTitle,
                onPressed: onCreatePressed,
                constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
                icon: const Icon(Icons.add_rounded),
              ),
              const SizedBox(height: 24),
              for (var i = 0; i < destinations.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Semantics(
                    selected: selectedIndex == i,
                    button: true,
                    label: destinations[i].label,
                    onTap: () => onDestinationSelected(i),
                    child: ExcludeSemantics(
                      child: TextButton(
                        onPressed: () => onDestinationSelected(i),
                        style: TextButton.styleFrom(
                          foregroundColor: colors.textPrimary,
                          backgroundColor: selectedIndex == i
                              ? colors.outlineSoft
                              : Colors.transparent,
                          minimumSize: const Size(80, 72),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 12,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              selectedIndex == i
                                  ? destinations[i].selectedIcon
                                  : destinations[i].icon,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              destinations[i].label,
                              textAlign: TextAlign.center,
                              style: AppTypography.caption(colors.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
