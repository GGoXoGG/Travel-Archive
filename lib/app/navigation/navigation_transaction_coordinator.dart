import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// The result of attempting to start a navigation transaction.
///
/// [executed] is false when another navigation mutation already owns the
/// coordinator. Callers should treat that as an intentional duplicate-input
/// suppression rather than an error.
@immutable
class NavigationTransactionResult<T> {
  const NavigationTransactionResult._({required this.executed, this.value});

  const NavigationTransactionResult.executed([T? value])
    : this._(executed: true, value: value);

  const NavigationTransactionResult.ignored() : this._(executed: false);

  final bool executed;
  final T? value;
}

/// Serializes route, overlay, and branch mutations.
///
/// Flutter can have several navigation owners at once: the root Navigator,
/// the parallel branch Navigators of StatefulShellRoute, and transient overlay
/// routes. Re-entering a mutation can double-pop, submit the same destination
/// twice, or attempt to mount a second shell match whose branch GlobalKeys are
/// already reserved. Travel Archive therefore gives user-initiated navigation
/// mutations one short-lived transaction owner.
///
/// The coordinator is deliberately independent from a specific router so it
/// can also protect modal sheets and StatefulShellRoute branch changes.
class NavigationTransactionCoordinator extends ChangeNotifier {
  Object? _activeKey;
  int _generation = 0;
  bool _disposed = false;

  Object? get activeKey => _activeKey;
  bool get isBusy => _activeKey != null;

  bool isActive(Object key) => _activeKey == key;

  /// Runs [operation] only when no other navigation transaction is active.
  ///
  /// The lock is always released, including when [operation] throws. The error
  /// is rethrown so feature-level error handling remains intact.
  Future<NavigationTransactionResult<T>> runExclusive<T>({
    required Object key,
    required Future<T> Function() operation,
  }) async {
    if (_disposed || _activeKey != null) {
      return const NavigationTransactionResult.ignored();
    }

    final generation = ++_generation;
    _activeKey = key;
    notifyListeners();

    try {
      final value = await operation();
      return NavigationTransactionResult<T>.executed(value);
    } finally {
      if (!_disposed && generation == _generation) {
        _activeKey = null;
        notifyListeners();
      }
    }
  }

  /// Waits until a synchronous router mutation has crossed a frame boundary.
  ///
  /// `GoRouter.push` returns a Future that completes when the pushed route is
  /// eventually popped, so awaiting that Future is not a route-entry barrier.
  /// A frame boundary is sufficient for Navigator to finish registering the
  /// new route and release its internal mutation lock.
  Future<void> settleMutation() async {
    await Future<void>.microtask(() {});
    await WidgetsBinding.instance.endOfFrame;
  }

  /// Pushes one destination and releases ownership after Navigator has
  /// registered the new route. The returned route Future is intentionally not
  /// awaited because it completes when that route is later popped.
  Future<NavigationTransactionResult<void>> pushOnce(
    BuildContext context,
    String location, {
    Object? extra,
    Object? transactionKey,
  }) {
    final key = transactionKey ?? ('push', location);
    return runExclusive<void>(
      key: key,
      operation: () async {
        if (!context.mounted) return;
        final router = GoRouter.of(context);
        unawaited(router.push<void>(location, extra: extra));
        await settleMutation();
      },
    );
  }

  /// Replaces the declarative location once. Use this for moving from a
  /// root-level overlay flow back into a StatefulShellRoute branch; pushing a
  /// second shell match can mount the same branch navigator keys twice.
  Future<NavigationTransactionResult<void>> goOnce(
    BuildContext context,
    String location, {
    Object? extra,
    Object? transactionKey,
  }) {
    final key = transactionKey ?? ('go', location);
    return runExclusive<void>(
      key: key,
      operation: () async {
        if (!context.mounted) return;
        GoRouter.of(context).go(location, extra: extra);
        await settleMutation();
      },
    );
  }

  /// Requests at most one user-initiated pop.
  ///
  /// [NavigatorState.maybePop] is intentional here: unlike `canPop` followed
  /// by `pop`, it consults the current route's [Route.popDisposition] and all
  /// registered [PopScope] / [Form] pop entries. This preserves unsaved-change
  /// protection and predictive-back contracts for the visible leading button.
  /// [fallbackLocation] is used only when the pop bubbles because the current
  /// navigator has no route to remove (for example, a directly opened deep
  /// link). A vetoed pop counts as handled and never triggers the fallback.
  Future<NavigationTransactionResult<void>> popOnce<T extends Object?>(
    BuildContext context, {
    T? result,
    String? fallbackLocation,
    Object? transactionKey,
  }) {
    final navigator = Navigator.maybeOf(context);
    final router = GoRouter.maybeOf(context);
    return popOnceResolved<T>(
      navigator: navigator,
      router: router,
      result: result,
      fallbackLocation: fallbackLocation,
      transactionKey: transactionKey ?? navigator ?? context,
    );
  }

  /// Requests at most one pop using dependencies that were resolved while the
  /// caller's element was active.
  ///
  /// Route widgets can be deactivated before a delayed pointer-up or Android
  /// predictive-back callback is delivered. Looking up Navigator/GoRouter from
  /// that old BuildContext then throws even though `context.mounted` may still
  /// be true. Callers with lifecycle-sensitive callbacks should resolve the
  /// handles during build/didChangeDependencies and use this method.
  Future<NavigationTransactionResult<void>> popOnceResolved<T extends Object?>({
    required NavigatorState? navigator,
    required GoRouter? router,
    T? result,
    String? fallbackLocation,
    Object? transactionKey,
  }) {
    final key =
        transactionKey ??
        navigator ??
        router ??
        ('resolved-pop', fallbackLocation);

    return runExclusive<void>(
      key: key,
      operation: () async {
        final handled = navigator == null
            ? false
            : await navigator.maybePop<T>(result);
        if (!handled && fallbackLocation != null && router != null) {
          router.go(fallbackLocation);
        }
        await settleMutation();
      },
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _activeKey = null;
    super.dispose();
  }
}

/// Makes one app-owned navigation transaction coordinator available below
/// [MaterialApp.router], including to route widgets and custom leading buttons.
class AppNavigationTransactionScope
    extends InheritedNotifier<NavigationTransactionCoordinator> {
  const AppNavigationTransactionScope({
    super.key,
    required NavigationTransactionCoordinator coordinator,
    required super.child,
  }) : super(notifier: coordinator);

  static NavigationTransactionCoordinator of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppNavigationTransactionScope>();
    assert(scope != null, 'No AppNavigationTransactionScope found in context.');
    return scope!.notifier!;
  }

  static NavigationTransactionCoordinator? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppNavigationTransactionScope>()
        ?.notifier;
  }
}
