import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/performance/motion_performance_monitor.dart';
import '../core/performance/performance_lifecycle_scope.dart';
import '../core/services/provider_log_sanitizer.dart';
import '../l10n/app_localizations.dart';
import 'critical_operation_overlay.dart';
import 'navigation/navigation_transaction_coordinator.dart';
import 'providers/critical_operation_provider.dart';
import 'providers/notification_providers.dart';
import 'providers/settings_providers.dart';
import 'providers/trash_providers.dart';
import 'router.dart';
import 'theme.dart';

class MemoryMapApp extends ConsumerStatefulWidget {
  final bool showOnboarding;

  const MemoryMapApp({super.key, this.showOnboarding = false});

  @override
  ConsumerState<MemoryMapApp> createState() => _MemoryMapAppState();
}

class _MemoryMapAppState extends ConsumerState<MemoryMapApp>
    with WidgetsBindingObserver {
  late final NavigationTransactionCoordinator _navigationTransactions;
  @override
  void initState() {
    super.initState();
    _navigationTransactions = NavigationTransactionCoordinator();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeNotifications());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _navigationTransactions.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_reconcileNotifications());
      unawaited(_purgeExpiredTrash());
    }
  }

  Future<void> _purgeExpiredTrash() async {
    try {
      await ref.read(trashServiceProvider).purgeExpired();
      ref.invalidate(trashItemsProvider);
    } catch (error, stackTrace) {
      // Expired content is retried at the next foreground transition. A
      // cleanup failure must never block normal navigation or local data.
      PrivacyDiagnostics.error(
        'foreground_trash_purge_failed',
        error,
        stackTrace,
        lifecyclePhase: 'foreground',
      );
    }
  }

  Future<void> _initializeNotifications() async {
    try {
      await ref
          .read(localNotificationServiceProvider)
          .initialize(
            locale: ref.read(resolvedAppLocaleProvider),
            onTap: (payload) {
              if (widget.showOnboarding) return;
              final date = payload.replaceFirst('on-this-day:', '');
              if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
                routerProvider.go('/on-this-day?date=$date');
              }
            },
          );
      if (mounted) await _reconcileNotifications();
    } catch (error, stackTrace) {
      // Local reminders are opt-in and best-effort. An unavailable OS
      // scheduler must not block startup, maps, or private memory access.
      PrivacyDiagnostics.error(
        'notification_initialization_failed',
        error,
        stackTrace,
        lifecyclePhase: 'startup',
      );
    }
  }

  Future<void> _reconcileNotifications() async {
    try {
      final result = await ref
          .read(onThisDayNotificationCoordinatorProvider)
          .reconcile(locale: ref.read(resolvedAppLocaleProvider));
      if (!mounted) return;
      ref
          .read(onThisDayReminderEffectiveStateProvider.notifier)
          .synchronize(result.effectiveState);
    } catch (error, stackTrace) {
      // Desired preference and pending native action are durable. The next
      // foreground transition retries reconciliation without claiming a
      // native state that could not be verified.
      PrivacyDiagnostics.error(
        'notification_reconciliation_failed',
        error,
        stackTrace,
        lifecyclePhase: 'foreground',
      );
      // Reconciliation is retried when the app returns to the foreground.
    }
  }

  @override
  Widget build(BuildContext context) {
    final appLocale = ref.watch(appLocaleProvider);
    final typographyLocale = ref.watch(resolvedAppLocaleProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    final criticalOperation = ref.watch(appCriticalOperationProvider);

    return PerformanceLifecycleScope(
      child: MotionPerformanceScope(
        child: MaterialApp.router(
          restorationScopeId: 'memory_map_app',
          onGenerateTitle: (context) => context.l10n.appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightThemeFor(typographyLocale),
          darkTheme: AppTheme.darkThemeFor(typographyLocale),
          themeMode: themeMode.themeMode,
          locale: appLocale,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          localizationsDelegates: const [
            MemoryMapLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value:
                  (isDark
                          ? SystemUiOverlayStyle.light
                          : SystemUiOverlayStyle.dark)
                      .copyWith(
                        statusBarColor: Colors.transparent,
                        systemNavigationBarColor: Colors.transparent,
                      ),
              child: AppCriticalOperationOverlay(
                operation: criticalOperation,
                child: AppNavigationTransactionScope(
                  coordinator: _navigationTransactions,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            );
          },
          routerConfig: widget.showOnboarding
              ? onboardingRouterProvider
              : routerProvider,
        ),
      ),
    );
  }
}
