import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/editorial_widgets.dart';
import 'navigation_transaction_coordinator.dart';

enum AppRouteKind { rootTab, pushedPage, fullscreenModal, standalone }

@immutable
class AppRouteContract {
  const AppRouteContract({required this.kind, this.fallbackLocation});

  const AppRouteContract.rootTab()
    : kind = AppRouteKind.rootTab,
      fallbackLocation = null;

  const AppRouteContract.pushed({this.fallbackLocation})
    : kind = AppRouteKind.pushedPage;

  const AppRouteContract.fullscreenModal({this.fallbackLocation})
    : kind = AppRouteKind.fullscreenModal;

  const AppRouteContract.standalone()
    : kind = AppRouteKind.standalone,
      fallbackLocation = null;

  final AppRouteKind kind;
  final String? fallbackLocation;

  bool get expectsVisibleLeading =>
      kind == AppRouteKind.pushedPage || kind == AppRouteKind.fullscreenModal;

  bool get usesCloseAffordance => kind == AppRouteKind.fullscreenModal;
}

class AppRouteContractScope extends InheritedWidget {
  const AppRouteContractScope({
    super.key,
    required this.contract,
    required super.child,
  });

  final AppRouteContract contract;

  static AppRouteContract of(BuildContext context) {
    return maybeOf(context) ?? const AppRouteContract.pushed();
  }

  static AppRouteContract? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppRouteContractScope>()
        ?.contract;
  }

  @override
  bool updateShouldNotify(AppRouteContractScope oldWidget) =>
      contract != oldWidget.contract;
}

/// Standard route-owned back/close control.
///
/// The button uses the same transaction coordinator as system-driven flows, so
/// rapid taps cannot submit two pops. A fallback location keeps a directly
/// opened deep link from becoming a dead-end.
class AppRouteLeadingButton extends StatefulWidget {
  const AppRouteLeadingButton({
    super.key,
    this.close = false,
    this.fallbackLocation,
  });

  final bool close;
  final String? fallbackLocation;

  @override
  State<AppRouteLeadingButton> createState() => _AppRouteLeadingButtonState();
}

class _AppRouteLeadingButtonState extends State<AppRouteLeadingButton> {
  AppRouteContract _contract = const AppRouteContract.pushed();
  NavigationTransactionCoordinator? _coordinator;
  NavigatorState? _navigator;
  GoRouter? _router;
  bool _elementActive = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _elementActive = true;
    // Resolve inherited dependencies only while the element is active. A
    // pointer-up callback can arrive after route deactivation but before
    // dispose(), when `mounted` is still true and ancestor lookup is unsafe.
    _contract = AppRouteContractScope.of(context);
    _coordinator = AppNavigationTransactionScope.maybeOf(context);
    _navigator = Navigator.maybeOf(context);
    _router = GoRouter.maybeOf(context);
  }

  @override
  void activate() {
    super.activate();
    _elementActive = true;
  }

  @override
  void deactivate() {
    _elementActive = false;
    super.deactivate();
  }

  @override
  void dispose() {
    _elementActive = false;
    super.dispose();
  }

  void _handlePressed() {
    if (!mounted || !_elementActive) return;
    final coordinator = _coordinator;
    final fallbackLocation =
        widget.fallbackLocation ?? _contract.fallbackLocation;
    if (coordinator != null) {
      unawaited(
        coordinator.popOnceResolved<void>(
          navigator: _navigator,
          router: _router,
          fallbackLocation: fallbackLocation,
          transactionKey: const _VisibleBackTransactionKey(),
        ),
      );
      return;
    }

    unawaited(
      _requestFallbackPopResolved(
        navigator: _navigator,
        router: _router,
        fallbackLocation: fallbackLocation,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final useClose = widget.close || _contract.usesCloseAffordance;
    final tooltip = useClose
        ? MaterialLocalizations.of(context).closeButtonTooltip
        : MaterialLocalizations.of(context).backButtonTooltip;

    return EditorialIconButton(
      icon: useClose ? Icons.close_rounded : Icons.arrow_back_rounded,
      tooltip: tooltip,
      onPressed: _handlePressed,
    );
  }
}

Future<void> _requestFallbackPopResolved({
  required NavigatorState? navigator,
  required GoRouter? router,
  required String? fallbackLocation,
}) async {
  final handled = navigator == null ? false : await navigator.maybePop<void>();
  if (handled) return;
  if (fallbackLocation != null && router != null) {
    router.go(fallbackLocation);
  }
}

class _VisibleBackTransactionKey {
  const _VisibleBackTransactionKey();

  @override
  bool operator ==(Object other) => other is _VisibleBackTransactionKey;

  @override
  int get hashCode => 0x4d4d424b;
}
